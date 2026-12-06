// app-audio-capture: records one process's audio output (and its child
// processes') to a WAV file, through Windows' process loopback
// (AUDIOCLIENT_ACTIVATION_TYPE_PROCESS_LOOPBACK, Windows 10 2004 and later).
// Other applications' sound is not captured.
//
// Usage:
//   app-audio-capture.exe --pid N --out game.wav [--stop-file path] [--seconds S]
//
// The WAV is 48 kHz, 16-bit stereo PCM. It starts at the moment capture
// starts; any stretch where the process sent nothing is filled with silence
// from the packets' QPC times, so the file's length follows the wall clock.
// A sidecar <out>.json records the wall-clock time (Unix microseconds) of the
// first sample, which the recorder uses to line the audio up with the video.
//
// Capture stops when the stop file appears, the target process exits, the
// time limit is reached, or the console gets Ctrl+C.
//
// Build (MSYS2 UCRT64): see tools/agent/Build-AppAudioCapture.ps1.

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <initguid.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <propidl.h>
#include <cstdio>
#include <cstdint>
#include <cstring>
#include <string>
#include <vector>

// Not in MinGW-w64's headers: audioclientactivationparams.h.
enum TG_ACTIVATION_TYPE { TG_ACTIVATION_DEFAULT = 0, TG_ACTIVATION_PROCESS_LOOPBACK = 1 };
enum TG_LOOPBACK_MODE { TG_INCLUDE_TARGET_PROCESS_TREE = 0, TG_EXCLUDE_TARGET_PROCESS_TREE = 1 };
struct TG_PROCESS_LOOPBACK_PARAMS { DWORD TargetProcessId; TG_LOOPBACK_MODE ProcessLoopbackMode; };
struct TG_ACTIVATION_PARAMS { TG_ACTIVATION_TYPE ActivationType; TG_PROCESS_LOOPBACK_PARAMS ProcessLoopbackParams; };
static const wchar_t *kProcessLoopbackDevice = L"VAD\\Process_Loopback";

typedef HRESULT (WINAPI *ActivateFn)(LPCWSTR, REFIID, PROPVARIANT *, IActivateAudioInterfaceCompletionHandler *,
                                     IActivateAudioInterfaceAsyncOperation **);

// IAgileObject: the completion handler must be agile.
DEFINE_GUID(TG_IID_IAgileObject, 0x94ea2b94, 0xe9cc, 0x49e0, 0xc0, 0xff, 0xee, 0x64, 0xca, 0x8f, 0x5b, 0x90);

class Completion : public IActivateAudioInterfaceCompletionHandler {
public:
	HANDLE done = CreateEventW(nullptr, TRUE, FALSE, nullptr);
	HRESULT hr = E_FAIL;
	IAudioClient *client = nullptr;
	LONG refs = 1;

	STDMETHODIMP QueryInterface(REFIID riid, void **out) override {
		if (riid == IID_IUnknown || riid == __uuidof(IActivateAudioInterfaceCompletionHandler) || riid == TG_IID_IAgileObject) {
			*out = static_cast<IActivateAudioInterfaceCompletionHandler *>(this);
			AddRef();
			return S_OK;
		}
		*out = nullptr;
		return E_NOINTERFACE;
	}
	STDMETHODIMP_(ULONG) AddRef() override { return InterlockedIncrement(&refs); }
	STDMETHODIMP_(ULONG) Release() override { return InterlockedDecrement(&refs); }
	STDMETHODIMP ActivateCompleted(IActivateAudioInterfaceAsyncOperation *op) override {
		HRESULT activateHr = E_FAIL;
		IUnknown *unk = nullptr;
		hr = op->GetActivateResult(&activateHr, &unk);
		if (SUCCEEDED(hr))
			hr = activateHr;
		if (SUCCEEDED(hr) && unk)
			hr = unk->QueryInterface(__uuidof(IAudioClient), (void **)&client);
		if (unk)
			unk->Release();
		SetEvent(done);
		return S_OK;
	}
};

static volatile LONG g_stop = 0;
static BOOL WINAPI onCtrl(DWORD) { InterlockedExchange(&g_stop, 1); return TRUE; }

static int64_t unixMicrosNow() {
	FILETIME ft;
	GetSystemTimePreciseAsFileTime(&ft);
	ULARGE_INTEGER u;
	u.LowPart = ft.dwLowDateTime;
	u.HighPart = ft.dwHighDateTime;
	return (int64_t)(u.QuadPart / 10) - 11644473600000000LL;
}

static void writeHeader(FILE *f, uint32_t rate, uint16_t ch, uint16_t bits, uint32_t dataBytes) {
	const uint32_t byteRate = rate * ch * bits / 8;
	const uint16_t align = ch * bits / 8;
	const uint32_t riff = 36 + dataBytes, fmtLen = 16;
	const uint16_t pcm = 1;
	fseek(f, 0, SEEK_SET);
	fwrite("RIFF", 1, 4, f); fwrite(&riff, 4, 1, f); fwrite("WAVE", 1, 4, f);
	fwrite("fmt ", 1, 4, f); fwrite(&fmtLen, 4, 1, f); fwrite(&pcm, 2, 1, f); fwrite(&ch, 2, 1, f);
	fwrite(&rate, 4, 1, f); fwrite(&byteRate, 4, 1, f); fwrite(&align, 2, 1, f); fwrite(&bits, 2, 1, f);
	fwrite("data", 1, 4, f); fwrite(&dataBytes, 4, 1, f);
}

int wmain(int argc, wchar_t **argv) {
	DWORD pid = 0;
	std::wstring out, stopFile;
	double seconds = 0;
	for (int i = 1; i + 1 < argc; i += 2) {
		if (!wcscmp(argv[i], L"--pid")) pid = (DWORD)_wtoi(argv[i + 1]);
		else if (!wcscmp(argv[i], L"--out")) out = argv[i + 1];
		else if (!wcscmp(argv[i], L"--stop-file")) stopFile = argv[i + 1];
		else if (!wcscmp(argv[i], L"--seconds")) seconds = _wtof(argv[i + 1]);
	}
	if (!pid || out.empty()) {
		fwprintf(stderr, L"usage: app-audio-capture --pid N --out file.wav [--stop-file path] [--seconds S]\n");
		return 2;
	}
	SetConsoleCtrlHandler(onCtrl, TRUE);
	HANDLE target = OpenProcess(SYNCHRONIZE, FALSE, pid);
	if (!target) {
		fwprintf(stderr, L"no process %lu\n", pid);
		return 3;
	}
	CoInitializeEx(nullptr, COINIT_MULTITHREADED);

	HMODULE mmdev = LoadLibraryW(L"Mmdevapi.dll");
	ActivateFn activate = mmdev ? (ActivateFn)GetProcAddress(mmdev, "ActivateAudioInterfaceAsync") : nullptr;
	if (!activate) {
		fwprintf(stderr, L"ActivateAudioInterfaceAsync not found\n");
		return 4;
	}
	TG_ACTIVATION_PARAMS params = {};
	params.ActivationType = TG_ACTIVATION_PROCESS_LOOPBACK;
	params.ProcessLoopbackParams.TargetProcessId = pid;
	params.ProcessLoopbackParams.ProcessLoopbackMode = TG_INCLUDE_TARGET_PROCESS_TREE;
	PROPVARIANT pv;
	PropVariantInit(&pv);
	pv.vt = VT_BLOB;
	pv.blob.cbSize = sizeof(params);
	pv.blob.pBlobData = (BYTE *)&params;

	Completion *handler = new Completion();
	IActivateAudioInterfaceAsyncOperation *op = nullptr;
	HRESULT hr = activate(kProcessLoopbackDevice, __uuidof(IAudioClient), &pv, handler, &op);
	if (FAILED(hr)) {
		fwprintf(stderr, L"activate failed 0x%08lx\n", hr);
		return 5;
	}
	WaitForSingleObject(handler->done, INFINITE);
	if (FAILED(handler->hr) || !handler->client) {
		fwprintf(stderr, L"activation failed 0x%08lx\n", handler->hr);
		return 6;
	}
	IAudioClient *client = handler->client;

	const uint32_t rate = 48000;
	const uint16_t channels = 2, bits = 16, frameBytes = channels * bits / 8;
	WAVEFORMATEX fmt = {};
	fmt.wFormatTag = WAVE_FORMAT_PCM;
	fmt.nChannels = channels;
	fmt.nSamplesPerSec = rate;
	fmt.wBitsPerSample = bits;
	fmt.nBlockAlign = frameBytes;
	fmt.nAvgBytesPerSec = rate * frameBytes;
	// A one-second buffer rides out stalls in this process.
	hr = client->Initialize(AUDCLNT_SHAREMODE_SHARED,
	                        AUDCLNT_STREAMFLAGS_LOOPBACK | AUDCLNT_STREAMFLAGS_EVENTCALLBACK | AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM,
	                        10000000, 0, &fmt, nullptr);
	if (FAILED(hr)) {
		fwprintf(stderr, L"Initialize failed 0x%08lx\n", hr);
		return 7;
	}
	HANDLE ready = CreateEventW(nullptr, FALSE, FALSE, nullptr);
	client->SetEventHandle(ready);
	IAudioCaptureClient *capture = nullptr;
	hr = client->GetService(__uuidof(IAudioCaptureClient), (void **)&capture);
	if (FAILED(hr)) {
		fwprintf(stderr, L"GetService failed 0x%08lx\n", hr);
		return 8;
	}

	FILE *f = _wfopen(out.c_str(), L"wb");
	if (!f) {
		fwprintf(stderr, L"cannot write %ls\n", out.c_str());
		return 9;
	}
	writeHeader(f, rate, channels, bits, 0);

	LARGE_INTEGER freq, qpc0;
	QueryPerformanceFrequency(&freq);
	hr = client->Start();
	QueryPerformanceCounter(&qpc0);
	const int64_t startUnixUs = unixMicrosNow();
	// Packet QPC positions come in 100 ns units.
	const uint64_t t0 = (uint64_t)((double)qpc0.QuadPart * 1e7 / (double)freq.QuadPart);
	fwprintf(stderr, L"capturing pid %lu to %ls\n", pid, out.c_str());

	uint64_t written = 0, silenceFilled = 0, packets = 0;
	std::vector<uint8_t> zeros;
	const uint64_t slack = rate / 20; // 50 ms before a gap is filled
	auto fillTo = [&](uint64_t frame) {
		if (frame <= written + slack)
			return;
		uint64_t n = frame - written;
		zeros.assign((size_t)(n * frameBytes), 0);
		fwrite(zeros.data(), 1, zeros.size(), f);
		written += n;
		silenceFilled += n;
	};

	while (!g_stop) {
		DWORD w = WaitForSingleObject(ready, 100);
		UINT32 next = 0;
		while (SUCCEEDED(capture->GetNextPacketSize(&next)) && next > 0) {
			BYTE *data = nullptr;
			UINT32 frames = 0;
			DWORD flags = 0;
			UINT64 devPos = 0, qpcPos = 0;
			if (FAILED(capture->GetBuffer(&data, &frames, &flags, &devPos, &qpcPos)))
				break;
			if (qpcPos > t0)
				fillTo((qpcPos - t0) * rate / 10000000ULL);
			if (flags & AUDCLNT_BUFFERFLAGS_SILENT) {
				zeros.assign((size_t)frames * frameBytes, 0);
				fwrite(zeros.data(), 1, zeros.size(), f);
			} else {
				fwrite(data, 1, (size_t)frames * frameBytes, f);
			}
			written += frames;
			packets++;
			capture->ReleaseBuffer(frames);
		}
		(void)w;
		// Keep the timeline going through silence the process didn't send.
		LARGE_INTEGER now;
		QueryPerformanceCounter(&now);
		const uint64_t nowHns = (uint64_t)((double)now.QuadPart * 1e7 / (double)freq.QuadPart);
		// Leave 200 ms for packets still in flight.
		if (nowHns > t0 + 2000000)
			fillTo((nowHns - t0 - 2000000) * rate / 10000000ULL);
		if (!stopFile.empty() && GetFileAttributesW(stopFile.c_str()) != INVALID_FILE_ATTRIBUTES)
			break;
		if (WaitForSingleObject(target, 0) == WAIT_OBJECT_0)
			break;
		if (seconds > 0 && (double)(nowHns - t0) / 1e7 >= seconds)
			break;
	}
	client->Stop();
	const uint64_t dataBytes = written * frameBytes;
	writeHeader(f, rate, channels, bits, dataBytes > 0xFFFFFFF0ULL ? 0xFFFFFFF0U : (uint32_t)dataBytes);
	fclose(f);

	std::wstring side = out + L".json";
	FILE *j = _wfopen(side.c_str(), L"w");
	if (j) {
		fprintf(j, "{\n  \"pid\": %lu,\n  \"sample_rate\": %u,\n  \"channels\": %u,\n  \"bits\": %u,\n"
		           "  \"start_unix_us\": %lld,\n  \"frames\": %llu,\n  \"seconds\": %.3f,\n"
		           "  \"silence_filled_frames\": %llu,\n  \"packets\": %llu\n}\n",
		        pid, rate, channels, bits, (long long)startUnixUs, (unsigned long long)written,
		        (double)written / rate, (unsigned long long)silenceFilled, (unsigned long long)packets);
		fclose(j);
	}
	fwprintf(stderr, L"done: %.3f s, %llu packets, %llu silence frames filled\n", (double)written / rate,
	         (unsigned long long)packets, (unsigned long long)silenceFilled);
	capture->Release();
	client->Release();
	CoUninitialize();
	return 0;
}
