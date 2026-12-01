# Exult in the browser (Emscripten): build notes and fixes

An experimental WebAssembly build of Exult: single-threaded, SDL 3 from Emscripten's ports, Asyncify for
Exult's own loops. Both games run: The Black Gate with Forge of Virtue and Serpent Isle with The Silver Seed,
optionally with Exult's audio pack (Roland SFX, OGG music) and with mods such as Keyring or SI Fixes.
Settings, saves and the game in progress live in the browser's IndexedDB.

**No game data is part of this.** `web/package.sh` packages files from *your own* copy of Ultima VII for your
own use; do not put the resulting `bg.data` / `si.data` on a public server.

There is another browser build in the Quest of the Companions fork
(<https://github.com/xcast3d/exult-co-op-mode>, `web/`): it builds through `configure` and lets players pick
their game folder on the page. This branch is independent of it; the fixes below should apply there as well.

## Build

Tested with emsdk 4.0.10 (SDL 3.2.4 port) on Linux.

```sh
source /path/to/emsdk/emsdk_env.sh
sh web/host_data.sh                      # Exult's data files with a native expack (HOST_CXX, default c++)
make -f web/Makefile.emscripten -j8      # -> web/out/exult.js, exult.wasm
sh web/package.sh --bg /path/to/BLACKGATE/STATIC --si /path/to/SERPENT/STATIC \
                  [--audio exult_audio.zip] [--mod-bg Keyring.zip] [--mod-si Sifixes.zip]
cd web/out && python3 -m http.server 8000    # http://localhost:8000/exult.html?game=bg (or ?game=si&mod=sifixes)
```

`web/Makefile.emscripten` takes Exult's object lists from `Makefile.common` (everything before its first rule)
and sets: `-fexceptions` (without it Exult aborts at startup with an uncaught exception), `-sASYNCIFY`,
`-sEXIT_RUNTIME=1` (so the page learns when Exult quits), `USE_FMOPL_MIDI` for MIDI without a sound font.
A run of 2xBR to 4xBR, Hq2x to Hq4x and the other software scalers works.

## Problems found, and the fixes

1. **Mouse and keyboard dead after changing video settings.** `Image_window::resized()` frees the SDL renderer and
   creates a new one; the window stays. Freeing a WebGL context makes Emscripten drop *every* event handler on
   that canvas (`GL.deleteContext` calls `JSEvents.removeAllHandlersOnTarget`, `src/lib/libwebgl.js`), and SDL
   only registers its handlers when the window is created. Measured: 27 handlers before *Apply*, 15 after, all
   canvas handlers gone. The page works around it by keeping handlers on the canvas when that call comes without
   an event type (`web/exult.html`). A proper fix belongs in SDL or Emscripten. `SDL_RENDER_DRIVER=software`
   also avoids it, at the cost of WebGL.
2. **Quitting hangs for 10 seconds, the last sound buffer loops, then a black page.** `LowLevelMidiDriver::destroySoftwareSynth`
   waits in `waitTillNoComMessages()` for the synth to process its exit message. Without threads that happens in the
   audio callback, which the browser only runs when the main thread yields, but `std::this_thread::sleep_for` busy-waits
   until the timeout. The same loop is used by `isSequencePlaying()` (up to 1 s) and `loadTimbreLibrary()` (up to 10 s).
   Fix: `emscripten_sleep(1)` under `__EMSCRIPTEN__` (commit in `audio/midi_drivers/LowLevelMidiDriver.cpp`).
   Quitting now takes about 0.3 s.
3. **Leaving browser fullscreen keeps Exult in fullscreen.** The browser can end fullscreen by itself (Esc); SDL then sends
   `SDL_EVENT_WINDOW_LEAVE_FULLSCREEN` and the canvas shrinks, but Exult keeps its fullscreen surfaces and the picture is
   cropped. Fix under `__EMSCRIPTEN__` in `Handle_event()` (`exult.cc`): switch to windowed mode and store it. Only handled
   in the game loop, not while a menu or gump runs its own loop.
4. **"A SDL error occurred: rect has a negative size" on every frame.** Not an Exult bug: with a logical presentation,
   SDL 3.2.4's `SDL_RenderPresent` restores a viewport whose width is −1 ("whole window") through `SDL_SetRenderViewport`,
   which rejects it (`SDL_render.c`). Harmless; newer SDL versions not checked.
5. Keyboard: SDL 3.2.4 left stale keyboard handlers on the window after the first window re-creation (doubled keys, no
   text input). Setting `SDL_EMSCRIPTEN_KEYBOARD_ELEMENT` to `#canvas` avoids it (`web/exult.html`).

## Not done / open

- No folder picker: game data is packaged ahead of time with `web/package.sh`.
- Tested in headless Chromium (Playwright) and a Chromium-based desktop browser on Windows; not in Firefox or Safari,
  not on phones.
- No CI job.

## How this was made

Built with substantial help from an AI assistant (Claude). It read Exult's and SDL's sources, wrote the build files,
the page and the two patches, and reproduced each problem in a headless browser before and after the fix. I played and
checked the results in my own browser (sound, quitting, fullscreen, video settings). No original game code, decompilation
or similar material was used.
