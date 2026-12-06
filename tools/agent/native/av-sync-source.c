/*
 * av-sync-source: a known sound-and-picture event for measuring the agent's
 * recorder (WP-146).
 *
 * An SDL2 window that, once a second, turns white and starts a 150 ms 1 kHz
 * tone in the same frame, through the same path the engine uses: SDL2 audio
 * (callback, 44.1 kHz, 1,024-sample buffer, WASAPI on Windows) and a window
 * surface. Each flash's wall-clock time (Unix microseconds, taken right after
 * the surface update) goes to the marks file, one per line. An 8x8 corner
 * square changes every frame so window capture keeps getting frames.
 *
 * Usage: av-sync-source <marks-file> <flashes> [lead-ms]
 * Runs until closed (the caller stops its recording first, then closes it).
 */
#include <SDL.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <windows.h>

static SDL_atomic_t toneLeft; /* samples of tone still to play */
static double phase;

static long long unixMicros(void) {
	FILETIME ft;
	GetSystemTimePreciseAsFileTime(&ft);
	ULARGE_INTEGER u;
	u.LowPart = ft.dwLowDateTime;
	u.HighPart = ft.dwHighDateTime;
	return (long long)((u.QuadPart - 116444736000000000ULL) / 10);
}

static void SDLCALL fill(void *user, Uint8 *stream, int len) {
	const int freq = *(int *)user;
	Sint16 *out = (Sint16 *)stream;
	const int frames = len / 4; /* S16 stereo */
	for (int i = 0; i < frames; i++) {
		Sint16 v = 0;
		if (SDL_AtomicGet(&toneLeft) > 0) {
			v = (Sint16)(12000 * sin(phase));
			phase += 2 * M_PI * 1000.0 / freq;
			SDL_AtomicAdd(&toneLeft, -1);
		} else {
			phase = 0;
		}
		out[2 * i] = out[2 * i + 1] = v;
	}
}

int main(int argc, char **argv) {
	if (argc < 3) {
		fprintf(stderr, "usage: av-sync-source <marks-file> <flashes> [lead-ms]\n");
		return 2;
	}
	const char *marksPath = argv[1];
	const int flashes = atoi(argv[2]);
	const Uint32 lead = argc > 3 ? (Uint32)atoi(argv[3]) : 6000;

	if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO) != 0) {
		fprintf(stderr, "SDL_Init: %s\n", SDL_GetError());
		return 3;
	}
	static int freq;
	SDL_AudioSpec want, have;
	SDL_zero(want);
	want.freq = 44100;
	want.format = AUDIO_S16SYS;
	want.channels = 2;
	want.samples = 1024;
	want.callback = fill;
	want.userdata = &freq;
	SDL_AudioDeviceID dev = SDL_OpenAudioDevice(NULL, 0, &want, &have, 0);
	if (!dev) {
		fprintf(stderr, "SDL_OpenAudioDevice: %s\n", SDL_GetError());
		return 4;
	}
	freq = have.freq;
	SDL_PauseAudioDevice(dev, 0);

	SDL_Window *win = SDL_CreateWindow("A/V sync source", 40, 40, 640, 480, SDL_WINDOW_SHOWN);
	if (!win) {
		fprintf(stderr, "SDL_CreateWindow: %s\n", SDL_GetError());
		return 5;
	}
	SDL_Surface *surf = SDL_GetWindowSurface(win);
	FILE *marks = fopen(marksPath, "w");
	if (!marks) {
		fprintf(stderr, "cannot write %s\n", marksPath);
		return 6;
	}
	fprintf(stderr, "audio %d Hz, %d ch, %d samples (%s)\n", have.freq, have.channels, have.samples, SDL_GetCurrentAudioDriver());

	const Uint32 start = SDL_GetTicks();
	int shown = 0, white = 0, tick = 0;
	Uint32 whiteSince = 0;
	for (;;) {
		SDL_Event e;
		while (SDL_PollEvent(&e))
			if (e.type == SDL_QUIT)
				goto done;
		const Uint32 now = SDL_GetTicks() - start;
		int flash = 0;
		if (shown < flashes && now >= lead + (Uint32)shown * 1000) {
			white = 1;
			whiteSince = now;
			flash = 1;
		} else if (white && now - whiteSince >= 500) {
			white = 0;
		}
		SDL_FillRect(surf, NULL, white ? SDL_MapRGB(surf->format, 255, 255, 255) : SDL_MapRGB(surf->format, 0, 0, 0));
		SDL_Rect dot = {0, 0, 8, 8};
		const Uint8 g = (tick++ & 1) ? 128 : 105;
		SDL_FillRect(surf, &dot, SDL_MapRGB(surf->format, g, g, g));
		SDL_UpdateWindowSurface(win);
		if (flash) {
			SDL_AtomicSet(&toneLeft, freq * 150 / 1000);
			fprintf(marks, "%lld\n", unixMicros());
			fflush(marks);
			shown++;
		}
		SDL_Delay(5);
	}
done:
	fclose(marks);
	SDL_CloseAudioDevice(dev);
	SDL_DestroyWindow(win);
	SDL_Quit();
	return 0;
}
