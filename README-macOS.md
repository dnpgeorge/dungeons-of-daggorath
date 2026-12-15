# Dungeons of Daggorath — macOS port (universal)

A native macOS build (Intel **and** Apple Silicon) of **Dungeons of Daggorath**, the 1982 Radio Shack TRS-80 Color Computer dungeon crawler, based on the free fan-made **Dungeons of Daggorath PC-Port**.

* **Download:** [https://daggorath.caldersrun.com/](https://daggorath.caldersrun.com/) — `DungeonsOfDaggorath-macOS-universal.zip` (also on the [GitHub release page](https://github.com/dnpgeorge/dungeons-of-daggorath/releases/latest))
* Universal binary (x86_64 + arm64), double-clickable `.app`, sound included, no installer, no dependencies.
* This repository is a fork of [gondur/dungeons-of-daggorath](https://github.com/gondur/dungeons-of-daggorath) (the Linux port, v0.5.1). All upstream files are intact; the macOS work is the commits on top plus the `macos/` folder.

## Install

1. Download `DungeonsOfDaggorath-macOS-universal.zip` from the release page and double-click it to unzip.
2. Drag `DungeonsOfDaggorath.app` to your **Applications** folder (or run it from anywhere).
3. First launch — see *Gatekeeper* below.

Optional integrity check (the checksum is also in the release notes):

```
shasum -a 256 DungeonsOfDaggorath-macOS-universal.zip
```

### Requirements

* macOS **10.13 or later** on Intel Macs; macOS **11.0 or later** on Apple Silicon (M1 and newer).
* Universal binary: x86_64 slice built for 10.13, arm64 slice built for 11.0.
* Note: the Intel slice was launch-tested; the Apple Silicon (arm64) slice was cross-compiled on an Intel Mac and has not been run by the author yet — please report any problems in the Issues tab.

### Gatekeeper (first launch)

The app is **ad-hoc signed but not notarized** (notarization needs a paid Apple Developer ID), so macOS will warn that it is from an unidentified developer, or even say it "is damaged" when it came from a browser download. Pick one:

* **Right-click** (or Control-click) the app → **Open** → **Open**; or
* Try to open it once, then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**; or
* In Terminal: `xattr -dr com.apple.quarantine /Applications/DungeonsOfDaggorath.app`

You only need to do this once.

## Playing

See `howtoplay.txt` and `readme.txt` (also inside the app bundle under *Show Package Contents → Contents → Resources*). Press **Esc** for the menu.

* The game starts in a **window** (1024 × 768); switch to full screen from the in-game menu. 
* Settings and saved games live in `~/Library/Application Support/DungeonsOfDaggorath/` (`conf/opts.ini` and `saved/`). Delete that folder to reset.

## What the macOS port changes

On top of the unmodified Linux port (see the commit history / `git diff 4ab53f4..macos-port`):

* Builds against SDL 1.2 API (via **sdl12-compat** on SDL2), SDL_mixer 1.2 and the system OpenGL framework (`GL_SILENCE_DEPRECATION`), `<OpenGL/glu.h>`.
* Path handling: inside the .app the game `chdir`s to `Contents/Resources` for the sounds, and keeps writable files (options, saved games) in Application Support. Path buffers enlarged for long paths.
* `GetTickCount` shim, pointer-initialiser fix for modern clang.
* **CPU fix:** the original busy-waits (spins on `SDL_GetTicks()`) at ~100 % CPU; the macOS build sleeps in 1 ms steps in the scheduler, sound-wait, delay, menu and fade loops. Game timing is unchanged (tick rate verified identical).
* Packaging: `Info.plist`, icon, bundled dylibs with relative install names, universal build, ad-hoc code signing.

Gameplay, graphics and sounds are the original port's. 

## Build from source

Requirements: macOS with the **Xcode Command Line Tools** (`xcode-select --install`) and internet access. No Homebrew, CMake or sudo needed — the script downloads a local CMake and builds everything.

```
git clone https://github.com/dnpgeorge/dungeons-of-daggorath.git
cd dungeons-of-daggorath
macos/build-mac.sh
```

This builds, in `macos/work/` (git-ignored): SDL2 2.32.10, sdl12-compat 1.2.78 and SDL_mixer 1.2.12 as universal dylibs, then the game for x86_64 (target 10.13) and arm64 (target 11.0), assembles and ad-hoc signs `macos/work/DungeonsOfDaggorath.app`, and writes `macos/work/dist-release/DungeonsOfDaggorath-macOS-universal.zip` plus its SHA-256. Set `INSTALL=1` to also copy the app into `~/Applications` (and into `/Applications` if a copy already exists there).

## Credits and copyright

* **Dungeons of Daggorath** © 1982 **Douglas J. Morgan / DynaMicro**. The copyright is still held by Douglas J. Morgan. Original creators: Douglas J. Morgan, **Phillip C. Landmeier** (concept, sounds and realism), **April Landmeier** (artwork), and **Keith Kiyohara** (programming/compression of the game to 8K).
* Mr. Morgan has granted a non-exclusive, permanent, world-wide license to distribute the game "on the sole condition that they exercise every effort to preserve the game insofar as possible in its original and unaltered form." His full grant is in [`license/license.txt`](license/license.txt). This build is distributed under that grant.
* **Dungeons of Daggorath PC-Port** by **Richard (Rick) Hunerlach**, with graphics, sound and cheat enhancements by **Dan Gendreau** and WAV files by **Tim Lindner**; forum hosted by Michael Spencer — <https://mspencer.net/daggorath/>.
* Linux port / repository: [gondur/dungeons-of-daggorath](https://github.com/gondur/dungeons-of-daggorath).
* macOS port (universal build, packaging, CPU fix): **George Harrison**.
* App icon created for this port.
* Third-party libraries bundled in the app: SDL2 and sdl12-compat (zlib license), SDL_mixer 1.2 (GNU LGPL 2.1) — see [`macos/THIRD-PARTY-NOTICES.txt`](macos/THIRD-PARTY-NOTICES.txt) and `license/SDL_LICENSE.txt`.

This is an unofficial fan port, not affiliated with or endorsed by Douglas J. Morgan or Tandy/Radio Shack. 

