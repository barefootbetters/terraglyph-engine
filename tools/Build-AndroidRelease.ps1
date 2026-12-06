<#
.SYNOPSIS
    Build, sign, verify and archive a Google Play release App Bundle (.aab) of
    the scummvm fork, ready for a manual upload to a Play testing track.

.DESCRIPTION
    Runs the Android build inside WSL (the build machine the smart-TV guide
    documents), from a throwaway git worktree at an exact fork commit, so no
    checkout is touched. It:

        1. Checks the Windows side: WSL distro, bundletool jar, release folder,
           keystore, and that the version code was never used before (the
           ledger in the release folder).
        2. In WSL: checks the SDK, the pinned NDK, Oboe, libpng and FreeType
           for both ARM ABIs, JDK 17+ and jarsigner, and the app identity in
           the Gradle user properties (WP-085: tvAppId, tvAppLabel,
           tvAppResDir, tvAppAssetsDir); fetches the fork; resolves -Ref to a
           commit and requires it to be on origin/<Branch>.
        3. Creates a detached worktree at that commit and configures a
           release build per ABI: the chosen engines, libpng (the grid
           launcher aborts without it), FreeType (the theme's fonts) and
           --disable-cloud (no cloud saves in the Play build, decided
           2026-11-30). Checks configure enabled each of them.
        4. Sets the version through the fork's tvAppVersionCode and
           tvAppVersionName Gradle properties, passed as environment
           variables. Tracked files are never edited; the script fails if the
           worktree's tracked files differ from the commit after the build.
        5. Builds arm64-v8a's native libraries in a subfolder, then the
           armeabi-v7a build packages both into one bundle
           (make androidbundlerelease). ScummVM's own fat-bundle target can't
           be used: it passes one --with-png-prefix to every ABI.
        6. Signs the bundle with jarsigner (apksigner can't sign an .aab) using
           the upload key, verifies the signature, and checks the signing
           certificate is the upload key's (-ExpectedUploadCertSha256).
        7. Verifies the artifact: bundletool validate; package name, version
           code and version name read back from the bundle's manifest; both
           ABIs present; every LOAD segment of the native libraries 16 KB
           aligned (Google TV rule TV-G6).
        8. Copies it to the release folder as
           <appId>-<versionName>-<versionCode>-<yyyyMMdd>-<sha7>.aab with a
           SHA-256 checksum file, and appends a ledger row (fork commit,
           checksum, upload certificate fingerprint). Never overwrites.
        9. Removes the worktree (kept on failure, for diagnosis).

    It never commits, pushes, tags or uploads anything. The upload to Play
    Console is manual; see docs/reference/play-internal-testing.md.

    Secrets: the keystore password is read from the environment variable
    BB_UPLOAD_STORE_PASS if set (for example from `op read` in the same
    session), otherwise prompted for with no echo. It reaches jarsigner only
    as an environment variable (jarsigner -storepass:env), shared into WSL
    through WSLENV for this process only; it is never put on a command line,
    in a file or in the log. The keystore must be PKCS12, where the key
    password is the store password.

    Compatibility: PowerShell 7 on Windows 11 with WSL 2. Windows PowerShell
    5.1 is not supported (the script requires version 7.0).

.PARAMETER VersionCode
    The Play version code. Must be higher than every code in the ledger, end in
    0 (a = 0: one bundle for all ABIs, in upstream's (y)yy.mm.p.bb.a scheme),
    and be at most 2100000000. Example: 26041100 = ScummVM 2026.4.1 base,
    studio Play build 10 (codes below it went to sideloaded test builds).

.PARAMETER VersionName
    The user-visible version, e.g. "2026.4.1-play.1".

.PARAMETER ExpectedApplicationId
    The package name the bundle must carry. The build fails if the bundle's
    package differs, or if it is an upstream org.scummvm.* id.

.PARAMETER KeystorePath
    Windows path of the PKCS12 upload keystore (kept outside every repo).

.PARAMETER KeyAlias
    Alias of the upload key in the keystore (default: upload).

.PARAMETER ExpectedUploadCertSha256
    SHA-256 fingerprint the signing certificate must have (colons optional).
    Default: the upload key recorded in WP-084 section "Play signing keys"
    (generated 2026-11-30). Guards against signing with any other key,
    including the app signing key. Not checked in a dry run.

.PARAMETER Branch
    The fork branch the commit must be on (default: classics). Since WP-144
    Phase C the TV app lives on classics; scooby-engine holds the engine alone
    and doesn't build the app.

.PARAMETER Ref
    The fork ref to build (default: origin/<Branch>).

.PARAMETER Engines
    Engines to compile in (default: sky,terraglyph).

.PARAMETER ReleaseDir
    Windows folder for release artifacts and the ledger
    (default: C:\pcloud\scooby-engine\releases\android).

.PARAMETER BundletoolPath
    Windows path of bundletool-all-<ver>.jar
    (default: %USERPROFILE%\tools\bundletool\1.18.3\bundletool-all-1.18.3.jar).
    Not under %LOCALAPPDATA%: a copy downloaded from a Claude desktop app
    session lands in the app's virtualized folder, which WSL can't see.

.PARAMETER WslDistro
    WSL distribution with the toolchain (default: Ubuntu).

.PARAMETER WslSourceRepo
    WSL path of the fork clone the worktree is made from (default:
    /opt/build/scummvm). It is fetched, never checked out or edited.

.PARAMETER AndroidSdkRoot
    WSL path of the Android SDK (default: /opt/android-sdk).

.PARAMETER DepsRoot
    WSL folder holding the per-ABI static libraries (default: /opt/build):
    png-v7a and png-arm64 (libpng 1.6.59), ft-v7a and ft-arm64 (FreeType
    2.13.3). See the runbook's build machine setup.

.PARAMETER DryRun
    Prove the build, sign and verify path without the upload key: the package
    id isn't compared (the identity properties still apply if they're set),
    the bundle is signed with a throwaway key
    generated in the worktree, the output goes to a temp folder, and nothing is
    written to the ledger. A dry-run bundle must never be uploaded.

.PARAMETER KeepWorktree
    Keep the WSL worktree after a successful build.

.EXAMPLE
    pwsh tools/Build-AndroidRelease.ps1 -DryRun

    Builds origin/classics with a throwaway key, to check the toolchain.

.EXAMPLE
    $env:BB_UPLOAD_STORE_PASS = op read "op://Private/Play upload key/password"
    pwsh tools/Build-AndroidRelease.ps1 -VersionCode 26041100 -VersionName 2026.4.1-play.1 `
        -ExpectedApplicationId <the app's package id> `
        -KeystorePath <the upload keystore on the build PC>
    Remove-Item Env:BB_UPLOAD_STORE_PASS

    A real release build. Without the variable, the script prompts for the
    password instead.

.NOTES
    Exit code 0 on success; 1 on any failure (a message says which check).
#>
# The Requires line goes after the help block: before it, Get-Help ignores the help.
#Requires -Version 7.0
[CmdletBinding()]
param(
    [long]$VersionCode,
    [string]$VersionName,
    [string]$ExpectedApplicationId,
    [string]$KeystorePath,
    [string]$KeyAlias = 'upload',
    [string]$ExpectedUploadCertSha256 = '61:50:00:95:B9:CD:7C:07:EC:3A:1B:D3:0A:8A:69:05:C0:AC:FF:4D:D6:C4:AE:4F:5B:E8:0A:A3:63:AB:16:09',
    [string]$Branch = 'classics',
    [string]$Ref,
    [string]$Engines = 'sky,terraglyph',
    [string]$ReleaseDir = 'C:\pcloud\scooby-engine\releases\android',
    [string]$BundletoolPath = (Join-Path $env:USERPROFILE 'tools\bundletool\1.18.3\bundletool-all-1.18.3.jar'),
    [string]$WslDistro = 'Ubuntu',
    [string]$WslSourceRepo = '/opt/build/scummvm',
    [string]$AndroidSdkRoot = '/opt/android-sdk',
    [string]$DepsRoot = '/opt/build',
    [switch]$DryRun,
    [switch]$KeepWorktree
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Stop-Build([string]$Message) {
    Write-Host "FAILED: $Message" -ForegroundColor Red
    exit 1
}

function Write-Step([string]$Message) {
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function ConvertTo-WslPath([string]$WindowsPath) {
    $full = [System.IO.Path]::GetFullPath($WindowsPath)
    $out = & wsl.exe -d $WslDistro -- wslpath -a -u ($full -replace '\\', '/')
    if ($LASTEXITCODE -ne 0 -or -not $out) { Stop-Build "wslpath could not convert '$full'" }
    return ($out | Select-Object -First 1).Trim()
}

# ---------------------------------------------------------------- arguments
if (-not $Ref) { $Ref = "origin/$Branch" }
if ($Engines -notmatch '^[a-z0-9_]+(,[a-z0-9_]+)*$') { Stop-Build "-Engines must be a comma-separated list of engine ids" }
if ($KeyAlias -notmatch '^[A-Za-z0-9._-]+$') { Stop-Build "-KeyAlias may contain only letters, digits, '.', '_' and '-'" }
if ($Ref -notmatch '^[A-Za-z0-9._/-]+$') { Stop-Build "-Ref contains characters a git ref can't" }
if ($Branch -notmatch '^[A-Za-z0-9._/-]+$') { Stop-Build "-Branch contains characters a git branch can't" }
$certHex = ($ExpectedUploadCertSha256 -replace ':', '').ToUpperInvariant()
if ($certHex -notmatch '^[0-9A-F]{64}$') { Stop-Build '-ExpectedUploadCertSha256 must be a SHA-256 fingerprint (64 hex digits, colons optional)' }

$ledgerPath = Join-Path $ReleaseDir 'ledger.csv'

if ($DryRun) {
    Write-Host 'DRY RUN: throwaway key, no ledger entry. Never upload this bundle.' -ForegroundColor Yellow
    if (-not $VersionCode) { $VersionCode = 0 }       # 0 = keep the source's code
    if (-not $VersionName) { $VersionName = '' }
    $outDir = Join-Path ([System.IO.Path]::GetTempPath()) "android-dryrun-$(Get-Date -Format yyyyMMdd-HHmmss)"
} else {
    if (-not $VersionCode) { Stop-Build '-VersionCode is required (or pass -DryRun)' }
    if (-not $VersionName) { Stop-Build '-VersionName is required' }
    if (-not $ExpectedApplicationId) { Stop-Build '-ExpectedApplicationId is required' }
    if (-not $KeystorePath) { Stop-Build '-KeystorePath is required' }
    if ($ExpectedApplicationId -notmatch '^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$') { Stop-Build "'$ExpectedApplicationId' is not a valid package name" }
    if ($ExpectedApplicationId -like 'org.scummvm.*') { Stop-Build 'the upstream org.scummvm.* id is not ours to publish' }
    if ($VersionName -notmatch '^[A-Za-z0-9._+-]+$') { Stop-Build "-VersionName may contain only letters, digits and . _ + -" }
    if ($VersionCode -lt 1 -or $VersionCode -gt 2100000000) { Stop-Build 'version code must be 1..2100000000 (Play maximum)' }
    if ($VersionCode % 10 -ne 0) { Stop-Build 'version code must end in 0 (one bundle for all ABIs)' }
    if (-not (Test-Path -LiteralPath $KeystorePath -PathType Leaf)) { Stop-Build "keystore not found: $KeystorePath" }
    $outDir = $ReleaseDir
}

# ---------------------------------------------------------------- Windows-side checks
Write-Step 'Checking the Windows side'
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { Stop-Build 'wsl.exe not found' }
$env:WSL_UTF8 = '1'
$distros = (& wsl.exe -l -q) -replace "`0", '' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
if ($distros -notcontains $WslDistro) { Stop-Build "WSL distro '$WslDistro' not installed (have: $($distros -join ', '))" }
if (-not (Test-Path -LiteralPath $BundletoolPath -PathType Leaf)) { Stop-Build "bundletool not found: $BundletoolPath (docs/reference/play-internal-testing.md, build machine setup)" }
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

if (-not $DryRun) {
    if (Test-Path -LiteralPath $ledgerPath) {
        $ledger = @(Import-Csv -LiteralPath $ledgerPath)
        $used = @($ledger | Where-Object { $_.applicationId -eq $ExpectedApplicationId } | ForEach-Object { [long]$_.versionCode })
        if ($used.Count -gt 0) {
            $max = ($used | Measure-Object -Maximum).Maximum
            if ($VersionCode -le $max) { Stop-Build "version code $VersionCode is not above the highest one built so far ($max, in $ledgerPath)" }
        }
    }
    if (Get-ChildItem -LiteralPath $ReleaseDir -Filter "*-$VersionCode-*.aab" -ErrorAction SilentlyContinue) {
        Stop-Build "an artifact with version code $VersionCode already exists in $ReleaseDir"
    }
}

# ---------------------------------------------------------------- secret
$secretVar = 'BB_UPLOAD_STORE_PASS'
$setSecretHere = $false
if (-not $DryRun) {
    if (-not [Environment]::GetEnvironmentVariable($secretVar, 'Process')) {
        $secure = Read-Host -AsSecureString "Upload keystore password for $([System.IO.Path]::GetFileName($KeystorePath))"
        $plain = [System.Net.NetworkCredential]::new('', $secure).Password
        if (-not $plain) { Stop-Build 'no keystore password given' }
        [Environment]::SetEnvironmentVariable($secretVar, $plain, 'Process')
        Remove-Variable plain
        $setSecretHere = $true
    }
}
$oldWslEnv = $env:WSLENV
$env:WSLENV = (@($oldWslEnv, "$secretVar/u") | Where-Object { $_ }) -join ':'

# ---------------------------------------------------------------- WSL build script
$bash = @'
#!/usr/bin/env bash
set -euo pipefail

SRC="$1"; BRANCH="$2"; REF="$3"; ENGINES="$4"; VCODE="$5"; VNAME="$6"
EXPECT_ID="$7"; KEYSTORE="$8"; ALIAS="$9"; BUNDLETOOL="${10}"; OUTDIR="${11}"
DRYRUN="${12}"; KEEP="${13}"; SDK="${14}"; DEPS="${15}"; WANT_CERT="${16}"
# "-" stands for an empty argument (wsl.exe may drop empty ones).
[ "$VNAME" = "-" ] && VNAME=""
[ "$EXPECT_ID" = "-" ] && EXPECT_ID=""
[ "$KEYSTORE" = "-" ] && KEYSTORE=""

fail() { echo "FAILED: $*" >&2; exit 1; }
step() { echo "==> $*"; }

NDK_VER=23.2.8568313
export ANDROID_SDK_ROOT="$SDK"
export ANDROID_NDK_ROOT="$SDK/ndk/$NDK_VER"
SYSROOT="$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/sysroot"
READELF="$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-readelf"
ABIS="armeabi-v7a arm64-v8a"
# The primary build (in the worktree's root) is armeabi-v7a; arm64-v8a builds
# in a subfolder and its libraries are copied into the Gradle project.
declare -A HOST=([armeabi-v7a]=android-arm-v7a [arm64-v8a]=android-arm64-v8a)
declare -A SFX=([armeabi-v7a]=v7a [arm64-v8a]=arm64)

step "Checking the WSL toolchain"
[ -d "$SDK/platforms" ] || fail "Android SDK not found at $SDK"
[ -f "$ANDROID_NDK_ROOT/source.properties" ] || fail "NDK $NDK_VER not found at $ANDROID_NDK_ROOT"
[ -f "$SYSROOT/usr/lib/aarch64-linux-android/liboboe.a" ] || fail "Oboe missing for arm64-v8a (smart-TV guide, step 2)"
[ -f "$SYSROOT/usr/lib/arm-linux-androideabi/liboboe.a" ] || fail "Oboe missing for armeabi-v7a (smart-TV guide, step 2)"
[ -f "$SYSROOT/usr/include/oboe/Oboe.h" ] || fail "Oboe headers missing from the NDK sysroot"
for abi in $ABIS; do
  s=${SFX[$abi]}
  [ -f "$DEPS/png-$s/lib/libpng16.a" ] || fail "libpng missing for $abi: $DEPS/png-$s (runbook, build machine setup)"
  [ -f "$DEPS/ft-$s/lib/pkgconfig/freetype2.pc" ] || fail "FreeType missing for $abi: $DEPS/ft-$s (runbook, build machine setup)"
done

step "Checking the app identity (Gradle user properties)"
GPROPS="${GRADLE_USER_HOME:-$HOME/.gradle}/gradle.properties"
prop() { sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*//p" "$GPROPS" 2>/dev/null | tail -1; }
if [ "$DRYRUN" != "1" ]; then
  [ -f "$GPROPS" ] || fail "$GPROPS not found: the identity isn't set (WP-085; runbook, build machine setup)"
  for p in tvAppId tvAppLabel tvAppResDir tvAppAssetsDir; do
    [ -n "$(prop $p)" ] || fail "$p is not set in $GPROPS"
  done
  [ -d "$(prop tvAppResDir)" ] || fail "tvAppResDir is not a folder: $(prop tvAppResDir)"
  [ -d "$(prop tvAppAssetsDir)" ] || fail "tvAppAssetsDir is not a folder: $(prop tvAppAssetsDir)"
  for p in tvAppVersionCode tvAppVersionName; do
    [ -z "$(prop $p)" ] || fail "$p is set in $GPROPS; remove it, this script sets the version"
  done
  echo "identity properties set"
fi
command -v jarsigner >/dev/null || fail "jarsigner not found"
command -v keytool >/dev/null || fail "keytool not found"
JAVA_MAJOR=$(java -XshowSettings:properties -version 2>&1 | sed -n 's/^ *java.specification.version = //p')
[ "${JAVA_MAJOR:-0}" -ge 17 ] 2>/dev/null || fail "JDK 17 or newer required (found ${JAVA_MAJOR:-none})"
[ -x "$READELF" ] || fail "llvm-readelf not found in the NDK"
BT() { java -jar "$BUNDLETOOL" "$@"; }
BT version >/dev/null || fail "bundletool does not run"

step "Resolving $REF in $SRC"
[ -d "$SRC/.git" ] || fail "$SRC is not a git clone"
REMOTE=$(git -C "$SRC" remote get-url origin)
case "$REMOTE" in
  *github.com[:/]barefootbetters/scummvm|*github.com[:/]barefootbetters/scummvm.git) ;;
  *) fail "origin of $SRC is '$REMOTE', not barefootbetters/scummvm" ;;
esac
git -C "$SRC" fetch --quiet origin
SHA=$(git -C "$SRC" rev-parse --verify "$REF^{commit}") || fail "cannot resolve $REF"
git -C "$SRC" merge-base --is-ancestor "$SHA" "origin/$BRANCH" || fail "$SHA is not on origin/$BRANCH"
SHA7=${SHA:0:7}
echo "commit $SHA"

WT="/opt/build/wt/android-$(date +%Y%m%d-%H%M%S)-$SHA7"
mkdir -p /opt/build/wt
git -C "$SRC" worktree add --quiet --detach "$WT" "$SHA"
cleanup() {
  rc=$?
  if [ $rc -eq 0 ] && [ "$KEEP" != "1" ]; then
    git -C "$SRC" worktree remove --force "$WT" && echo "worktree removed"
  else
    echo "worktree kept for diagnosis: $WT"
  fi
}
trap cleanup EXIT
cd "$WT"

# One configure per ABI: libpng and FreeType are per-ABI static libraries.
configure_abi() {  # $1 = ABI, $2 = folder to configure in
  local abi=$1 dir=$2 s=${SFX[$1]}
  (cd "$dir" && PKG_CONFIG_LIBDIR="$DEPS/ft-$s/lib/pkgconfig" "$WT/configure" --host="${HOST[$abi]}" \
      --disable-all-engines --enable-engine="$ENGINES" --with-png-prefix="$DEPS/png-$s" \
      --disable-cloud --disable-debug --enable-release > configure.out 2>&1) \
    || { tail -30 "$dir/configure.out"; fail "configure failed for $abi"; }
  for e in ${ENGINES//,/ }; do
    E=$(echo "$e" | tr '[:lower:]' '[:upper:]')
    grep -q "^ENABLE_$E = " "$dir/config.mk" || fail "configure did not enable engine '$e' for $abi"
  done
  grep -q '^#define USE_PNG' "$dir/config.h" || fail "configure found no libpng for $abi (the grid launcher would abort)"
  grep -q '^#define USE_FREETYPE2' "$dir/config.h" || fail "configure found no FreeType for $abi (the theme's fonts would be ignored)"
  ! grep -q '^#define USE_CLOUD' "$dir/config.h" || fail "cloud saves are still enabled for $abi"
  echo "$abi: engines $ENGINES, libpng, FreeType, no cloud"
}

step "Configuring (engines: $ENGINES)"
configure_abi armeabi-v7a "$WT"
mkdir -p "$WT/build-arm64-v8a"
configure_abi arm64-v8a "$WT/build-arm64-v8a"

step "Building arm64-v8a's native libraries"
make -C build-arm64-v8a -j"$(nproc)" libscummvm.so > build-arm64.out 2>&1 \
  && make -C build-arm64-v8a libloader.so >> build-arm64.out 2>&1 \
  || { tail -40 build-arm64.out; fail "arm64-v8a build failed (log: $WT/build-arm64.out)"; }

step "Building the bundle ($ABIS)"
# The fork's tvAppVersionCode / tvAppVersionName properties, as environment
# variables so no file changes. Unset in a dry run that keeps the source's.
[ "$VCODE" = "0" ] || export ORG_GRADLE_PROJECT_tvAppVersionCode="$VCODE"
[ -z "$VNAME" ] || export ORG_GRADLE_PROJECT_tvAppVersionName="$VNAME"
make android_project/build.gradle > /dev/null
mkdir -p android_project/lib/arm64-v8a
cp build-arm64-v8a/libscummvm.so build-arm64-v8a/libloader.so android_project/lib/arm64-v8a/
rm -rf android_project/mainAssets/src/main/assets/assets/games
make -j"$(nproc)" androidbundlerelease > build.out 2>&1 || { tail -40 build.out; fail "build failed (log: $WT/build.out)"; }
[ -f ScummVM-release.aab ] || fail "ScummVM-release.aab was not produced"
git diff --quiet HEAD -- || fail "the build changed tracked files: $(git diff --name-only HEAD | head -5 | tr '\n' ' ')"

step "Signing"
UNSIGNED="$WT/ScummVM-release.aab"
SIGNED="$WT/signed.aab"
if [ "$DRYRUN" = "1" ]; then
  export BB_UPLOAD_STORE_PASS=$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')
  KEYSTORE="$WT/dryrun-throwaway.p12"
  keytool -genkeypair -keystore "$KEYSTORE" -storetype PKCS12 -storepass:env BB_UPLOAD_STORE_PASS \
      -alias "$ALIAS" -keyalg RSA -keysize 2048 -validity 1 -dname "CN=Dry run, O=Throwaway" >/dev/null 2>&1 \
      || fail "could not make the throwaway key"
fi
[ -n "${BB_UPLOAD_STORE_PASS:-}" ] || fail "BB_UPLOAD_STORE_PASS did not reach WSL"
[ -f "$KEYSTORE" ] || fail "keystore not readable from WSL: $KEYSTORE"
jarsigner -keystore "$KEYSTORE" -storetype PKCS12 -storepass:env BB_UPLOAD_STORE_PASS \
    -sigalg SHA256withRSA -digestalg SHA-256 -signedjar "$SIGNED" "$UNSIGNED" "$ALIAS" > sign.out 2>&1 \
    || { grep -v -i pass sign.out | tail -5; fail "jarsigner failed (wrong password or alias?)"; }
unset BB_UPLOAD_STORE_PASS
jarsigner -verify "$SIGNED" > verify.out 2>&1 || { tail -5 verify.out; fail "signature does not verify"; }
grep -q "jar verified" verify.out || { tail -5 verify.out; fail "signature does not verify"; }
CERT_SHA256=$(keytool -printcert -jarfile "$SIGNED" | sed -n 's/^[[:space:]]*SHA256: //p' | head -1)
[ -n "$CERT_SHA256" ] || fail "could not read the signing certificate"
echo "upload certificate SHA-256: $CERT_SHA256"
if [ "$DRYRUN" != "1" ]; then
  [ "$(echo "$CERT_SHA256" | tr -d ':' | tr '[:lower:]' '[:upper:]')" = "$WANT_CERT" ] \
    || fail "signed with a certificate that isn't the upload key ($CERT_SHA256)"
fi

step "Verifying the bundle"
BT validate --bundle="$SIGNED" > validate.out 2>&1 || { tail -10 validate.out; fail "bundletool validate failed"; }
PKG=$(BT dump manifest --bundle="$SIGNED" --xpath=/manifest/@package)
MCODE=$(BT dump manifest --bundle="$SIGNED" --xpath=/manifest/@android:versionCode)
MNAME=$(BT dump manifest --bundle="$SIGNED" --xpath=/manifest/@android:versionName)
echo "package $PKG, versionCode $MCODE, versionName $MNAME"
if [ "$DRYRUN" != "1" ]; then
  [ "$PKG" = "$EXPECT_ID" ] || fail "bundle package is '$PKG', expected '$EXPECT_ID'"
  [ "$MCODE" = "$VCODE" ] || fail "bundle versionCode is $MCODE, expected $VCODE"
  [ "$MNAME" = "$VNAME" ] || fail "bundle versionName is '$MNAME', expected '$VNAME'"
fi
LIBS="$WT/aab-libs"; rm -rf "$LIBS"; mkdir -p "$LIBS"
unzip -q -o "$SIGNED" 'base/lib/*' -d "$LIBS"
for abi in $ABIS; do
  for so in libscummvm.so libloader.so; do
    f="$LIBS/base/lib/$abi/$so"
    [ -f "$f" ] || fail "missing $abi/$so in the bundle"
    BAD=$("$READELF" -lW "$f" | awk '$1=="LOAD" && $NF!="0x4000"' | wc -l)
    [ "$BAD" = "0" ] || fail "$abi/$so has LOAD segments not aligned to 16 KB"
  done
done
EXTRA=$(ls "$LIBS/base/lib" | grep -v -x -e armeabi-v7a -e arm64-v8a || true)
[ -z "$EXTRA" ] || echo "note: extra ABIs in the bundle: $EXTRA"
echo "both ABIs present; native libraries 16 KB aligned"
if [ "$DRYRUN" != "1" ]; then
  unzip -l "$SIGNED" | grep -q 'assets/tvapp.ini$' || fail "the identity assets (tvapp.ini) are not in the bundle"
  echo "identity assets present"
fi

step "Handing the bundle back"
cp "$SIGNED" "$OUTDIR/incoming.aab"
{
  echo "SHA=$SHA"
  echo "PKG=$PKG"
  echo "MCODE=$MCODE"
  echo "MNAME=$MNAME"
  echo "CERT=$CERT_SHA256"
  echo "WT=$WT"
} > "$OUTDIR/incoming.env"
'@

$bashFile = Join-Path ([System.IO.Path]::GetTempPath()) "build-android-release-$PID.sh"
[System.IO.File]::WriteAllText($bashFile, ($bash -replace "`r`n", "`n"), [System.Text.UTF8Encoding]::new($false))

$wslExit = -1
try {
    $wslArgs = @(
        $WslSourceRepo, $Branch, $Ref, $Engines, "$VersionCode",
        $(if ($VersionName) { $VersionName } else { '-' }),
        $(if ($ExpectedApplicationId) { $ExpectedApplicationId } else { '-' }),
        $(if ($DryRun) { '-' } else { ConvertTo-WslPath $KeystorePath }),
        $KeyAlias, (ConvertTo-WslPath $BundletoolPath), (ConvertTo-WslPath $outDir),
        $(if ($DryRun) { '1' } else { '0' }), $(if ($KeepWorktree) { '1' } else { '0' }),
        $AndroidSdkRoot, $DepsRoot, $certHex
    )
    & wsl.exe -d $WslDistro -- bash (ConvertTo-WslPath $bashFile) @wslArgs
    $wslExit = $LASTEXITCODE
}
finally {
    # Runs even on Ctrl+C, so the password never outlives the build in this session.
    $env:WSLENV = $oldWslEnv
    if ($setSecretHere) { [Environment]::SetEnvironmentVariable($secretVar, $null, 'Process') }
    Remove-Item -LiteralPath $bashFile -ErrorAction SilentlyContinue
}
if ($wslExit -ne 0) { Stop-Build "the WSL build stopped (exit $wslExit); see the message above" }

# ---------------------------------------------------------------- archive
$incoming = Join-Path $outDir 'incoming.aab'
$envFile = Join-Path $outDir 'incoming.env'
if (-not (Test-Path -LiteralPath $incoming) -or -not (Test-Path -LiteralPath $envFile)) { Stop-Build 'the WSL build reported success but handed back no bundle' }
$info = @{}
Get-Content -LiteralPath $envFile | ForEach-Object { $k, $v = $_ -split '=', 2; $info[$k] = $v }

$date = Get-Date -Format yyyyMMdd
$sha7 = $info.SHA.Substring(0, 7)
$name = "$($info.PKG)-$($info.MNAME)-$($info.MCODE)-$date-$sha7.aab"
if ($DryRun) { $name = "DRYRUN-$name" }
$final = Join-Path $outDir $name
if (Test-Path -LiteralPath $final) { Stop-Build "refusing to overwrite $final" }
Move-Item -LiteralPath $incoming -Destination $final
Remove-Item -LiteralPath $envFile
$hash = (Get-FileHash -LiteralPath $final -Algorithm SHA256).Hash.ToLower()
"$hash  $name" | Set-Content -LiteralPath "$final.sha256" -Encoding ascii
$size = (Get-Item -LiteralPath $final).Length

if (-not $DryRun) {
    $row = [pscustomobject]@{
        builtAt        = (Get-Date -Format s)
        applicationId  = $info.PKG
        versionCode    = $info.MCODE
        versionName    = $info.MNAME
        forkCommit     = $info.SHA
        ref            = $Ref
        engines        = $Engines
        aab            = $name
        sha256         = $hash
        uploadCertSha256 = $info.CERT
        play           = ''
    }
    $row | Export-Csv -LiteralPath $ledgerPath -Append -NoTypeInformation -Encoding utf8
}

Write-Host ''
Write-Host 'Build summary' -ForegroundColor Green
[pscustomobject]@{
    Artifact        = $final
    Bytes           = $size
    SHA256          = $hash
    Package         = $info.PKG
    VersionCode     = $info.MCODE
    VersionName     = $info.MNAME
    ForkCommit      = $info.SHA
    UploadCertSHA256 = $info.CERT
    Ledger          = $(if ($DryRun) { '(dry run: not recorded)' } else { $ledgerPath })
} | Format-List
if ($DryRun) { Write-Host 'DRY RUN bundle: signed with a throwaway key. Do not upload it.' -ForegroundColor Yellow }
exit 0
