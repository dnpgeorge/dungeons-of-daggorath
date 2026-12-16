# Dungeons of Daggorath — modern macOS and Windows ports

Fork of [gondur/dungeons-of-daggorath](https://github.com/gondur/dungeons-of-daggorath) (Linux port of Richard Hunerlach's *Dungeons of Daggorath PC-Port*) with modern, native ports of the 1982 game for **macOS** (one universal app for Intel and Apple Silicon) and **Windows** (64-bit).

**[Download page: daggorath.caldersrun.com](https://daggorath.caldersrun.com/)** (Mac: [/download/mac](https://daggorath.caldersrun.com/download/mac) · Windows: [/download/windows](https://daggorath.caldersrun.com/download/windows)) · **[GitHub releases](https://github.com/dnpgeorge/dungeons-of-daggorath/releases/latest)**

## macOS
Universal `DungeonsOfDaggorath.app` (x86_64 + arm64). Unzip and drag the app to Applications. It is ad-hoc signed but not notarized, so on first launch right-click the app → **Open** → **Open**. Install steps, Gatekeeper notes and build-from-source instructions: [README-macOS.md](README-macOS.md). Build script: `macos/build-mac.sh`.

## Windows
64-bit `DungeonsOfDaggorath.exe` with the SDL libraries bundled. **Unzip** the download first, then run `DungeonsOfDaggorath.exe` from the extracted folder. The program is unsigned, so if SmartScreen says "Windows protected your PC", click **More info** → **Run anyway**. Details: [windows/README-Windows.txt](windows/README-Windows.txt). Build script (MinGW-w64 cross-compile on Linux): `windows/build-windows.sh`.

## Changes in these ports
- **Torch lighting fix:** the fade calculation in `viewer.cpp` (`SETFAD`) used a shift with an undefined (negative) count. clang made the torch light only the square you stand in; gcc/MinGW made dim light (the pine torch) too bright. Both ports now compute the intended fade.
- **CPU fix:** the original port busy-waited on the clock and used ~100% CPU; both ports now sleep briefly when idle (~7% CPU on the Mac) with the same game timing.
- **Difficulty levels:** Easy, Normal and Hard, chosen in the in-game Configure menu (Esc, then the right arrow) or with `difficulty=easy|normal|hard` in opts.ini. Normal is the original game and the default. Easy doubles the starting power, makes fatigue build 25% slower, doubles recovery while resting and cuts monster damage by 25%. Hard starts at 80% power, makes fatigue build 25% faster, halves recovery and adds 12.5% monster damage. Old saved games still load.
- **Selectable heartbeat sound:** the original click, or a synthesized low thump. Choose it in the Configure menu or with `heartbeatSound=thump|click` in opts.ini. The click is the default, so the original game is preserved. Use "Save current options" in the Configure menu to keep a choice.
- Both start in a window. Sound, icon, and saved games work as in the PC-Port.

*Dungeons of Daggorath* © 1982 Douglas J. Morgan / DynaMicro, distributed under his [license grant](license/license.txt). The original upstream files (`readme.txt`, `howtoplay.txt`, `license/`, …) are unchanged. Bundled libraries: SDL2 and sdl12-compat (zlib), SDL_mixer 1.2 (LGPL 2.1); see `macos/THIRD-PARTY-NOTICES.txt`.
