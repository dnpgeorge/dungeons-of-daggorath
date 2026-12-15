#!/bin/bash
# Cross-compile Dungeons of Daggorath (PC-Port, with the macOS/Windows CPU fix) for Windows with MinGW-w64.
# Runs on Linux (tested on Debian 13). No Windows machine needed.
#   apt packages: mingw-w64 g++-mingw-w64-x86-64-win32 gcc-mingw-w64-x86-64-win32 (add the i686 ones for 32-bit)
#                 cmake make zip imagemagick|python3-pil curl
# Usage:  windows/build-windows.sh            # 64-bit  -> windows/work/DungeonsOfDaggorath-Windows-x64.zip
#         ARCH=i686 windows/build-windows.sh  # 32-bit  -> windows/work/DungeonsOfDaggorath-Windows-x86.zip
# Dependencies (SDL2 official mingw dev package, sdl12-compat, SDL_mixer 1.2.12) are fetched and built
# under windows/work/ (git-ignored). No sudo is used by this script.
set -euo pipefail
ARCH=${ARCH:-x86_64}
case "$ARCH" in
  x86_64) NAME=x64 ;;
  i686)   NAME=x86 ;;
  *) echo "ARCH must be x86_64 or i686"; exit 1 ;;
esac
TRIPLET=$ARCH-w64-mingw32
CC=$TRIPLET-gcc-win32          # win32 threading model: no libwinpthread dependency
CXX=$TRIPLET-g++-win32
WINDRES=$TRIPLET-windres
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
W="$REPO_ROOT/windows/work"
DL="$W/downloads"
DEPS="$W/deps-$ARCH"
PKG="DungeonsOfDaggorath-Windows-$NAME"
SDL2_VER=2.32.10
COMPAT_VER=1.2.78
MIXER_VER=1.2.12
JOBS=$(nproc)
mkdir -p "$DL" "$DEPS" "$W/obj-$ARCH"
log() { echo; echo "=== $* ==="; }
fetch() { [ -s "$DL/$2" ] || curl -fL --retry 3 -o "$DL/$2" "$1"; }

# ---------- 1. SDL2 (official MinGW development package: SDL2.dll + headers + import libs) ----------
SDL2DEV="$W/SDL2-$SDL2_VER/$TRIPLET"
if [ ! -d "$SDL2DEV" ]; then
  log "SDL2 $SDL2_VER mingw dev package"
  fetch https://github.com/libsdl-org/SDL/releases/download/release-$SDL2_VER/SDL2-devel-$SDL2_VER-mingw.tar.gz sdl2-mingw.tgz
  tar -xzf "$DL/sdl2-mingw.tgz" -C "$W"
fi

# ---------- 2. sdl12-compat (SDL 1.2 API implemented on SDL2; SDL.dll loads SDL2.dll at runtime) ----------
if [ ! -f "$DEPS/.compat-$COMPAT_VER" ]; then
  log "sdl12-compat $COMPAT_VER ($ARCH)"
  fetch https://github.com/libsdl-org/sdl12-compat/releases/download/release-$COMPAT_VER/sdl12-compat-$COMPAT_VER.tar.gz compat.tgz
  rm -rf "$W/sdl12-compat-$COMPAT_VER-$ARCH"; mkdir -p "$W/sdl12-compat-$COMPAT_VER-$ARCH"
  tar -xzf "$DL/compat.tgz" -C "$W/sdl12-compat-$COMPAT_VER-$ARCH" --strip-components=1
  cd "$W/sdl12-compat-$COMPAT_VER-$ARCH"
  cmake -S . -B b -DCMAKE_BUILD_TYPE=Release -DCMAKE_SYSTEM_NAME=Windows \
        -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX -DCMAKE_RC_COMPILER=$WINDRES \
        -DCMAKE_FIND_ROOT_PATH="$SDL2DEV" -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
        -DSDL2_DIR="$SDL2DEV/lib/cmake/SDL2" -DCMAKE_PREFIX_PATH="$SDL2DEV" \
        -DCMAKE_SHARED_LINKER_FLAGS="-static-libgcc" \
        -DCMAKE_INSTALL_PREFIX="$DEPS" -DSDL12TESTS=OFF -DSDL12DEVEL=ON
  cmake --build b -j"$JOBS"; cmake --install b
  touch "$DEPS/.compat-$COMPAT_VER"
fi

# ---------- 3. SDL_mixer 1.2 (WAV only; the game ships only PCM .wav files) ----------
if [ ! -f "$DEPS/.mixer-$MIXER_VER" ]; then
  log "SDL_mixer $MIXER_VER ($ARCH)"
  fetch https://www.libsdl.org/projects/SDL_mixer/release/SDL_mixer-$MIXER_VER.tar.gz mixer.tgz
  fetch "https://raw.githubusercontent.com/gcc-mirror/gcc/master/config.sub" config.sub
  fetch "https://raw.githubusercontent.com/gcc-mirror/gcc/master/config.guess" config.guess
  rm -rf "$W/SDL_mixer-$MIXER_VER-$ARCH"; mkdir -p "$W/SDL_mixer-$MIXER_VER-$ARCH"
  tar -xzf "$DL/mixer.tgz" -C "$W/SDL_mixer-$MIXER_VER-$ARCH" --strip-components=1
  cd "$W/SDL_mixer-$MIXER_VER-$ARCH"
  cp "$DL/config.sub" "$DL/config.guess" . ; chmod +x config.sub config.guess
  CC=$CC CXX=$CXX CFLAGS="-O2" LDFLAGS="-static-libgcc" \
  ./configure --host=$TRIPLET --prefix="$DEPS" --with-sdl-prefix="$DEPS" --disable-sdltest --disable-static \
     --disable-music-mod --disable-music-midi --disable-music-timidity-midi --disable-music-native-midi \
     --disable-music-native-midi-gpl --disable-music-fluidsynth-midi --disable-music-ogg --disable-music-flac \
     --disable-music-mp3 --disable-music-mp3-mad-gpl
  make -j"$JOBS"; make install
  touch "$DEPS/.mixer-$MIXER_VER"
fi
echo "DEPS OK"

# ---------- 4. icon + resources ----------
log "icon (.ico) and resources"
ICON_SRC="$REPO_ROOT/macos/icon/dod-icon.png"
if command -v convert >/dev/null 2>&1; then
  convert "$ICON_SRC" -define icon:auto-resize=256,128,64,48,32,24,16 "$W/dod.ico"
else
  python3 - "$ICON_SRC" "$W/dod.ico" <<'PY'
import sys
from PIL import Image
Image.open(sys.argv[1]).convert("RGBA").save(sys.argv[2], sizes=[(256,256),(128,128),(64,64),(48,48),(32,32),(24,24),(16,16)])
PY
fi
cp "$REPO_ROOT/windows/dod.rc" "$W/dod.rc"
(cd "$W" && $WINDRES -i dod.rc -O coff -o "obj-$ARCH/dod.res.o")

# ---------- 5. compile + link the game ----------
log "compile game ($ARCH)"
CXXFLAGS="-O2 -std=gnu++11 -w -I$DEPS/include/SDL"
OBJS=""
for f in creature dod dodgame dungeon enhanced object oslink parser player sched viewer; do
  $CXX $CXXFLAGS -c "$REPO_ROOT/src/$f.cpp" -o "$W/obj-$ARCH/$f.o"
  OBJS="$OBJS $W/obj-$ARCH/$f.o"
done
$CXX -o "$W/obj-$ARCH/DungeonsOfDaggorath.exe" $OBJS "$W/obj-$ARCH/dod.res.o" \
  -static-libgcc -static-libstdc++ -mwindows -L"$DEPS/lib" \
  -lmingw32 -lSDLmain -lSDL -lSDL_mixer -lopengl32 -lglu32 -lwinmm
$TRIPLET-strip "$W/obj-$ARCH/DungeonsOfDaggorath.exe"

# ---------- 6. package ----------
log "package $PKG.zip"
P="$W/pkg-$ARCH/$PKG"
rm -rf "$W/pkg-$ARCH"; mkdir -p "$P/conf"
cp "$W/obj-$ARCH/DungeonsOfDaggorath.exe" "$P/"
cp "$DEPS/bin/SDL.dll" "$DEPS/bin/SDL_mixer.dll" "$P/"
cp "$SDL2DEV/bin/SDL2.dll" "$P/"
cp -R "$REPO_ROOT/sound" "$P/sound"
sed 's/^fullScreen=.*/fullScreen=0/' "$REPO_ROOT/conf/opts.ini" > "$P/conf/opts.ini"
mkdir -p "$P/saved"; cp "$REPO_ROOT/saved/readme.txt" "$P/saved/readme.txt"
cp "$REPO_ROOT/howtoplay.txt" "$REPO_ROOT/readme.txt" "$P/"
cp -R "$REPO_ROOT/license" "$P/license"
cp "$REPO_ROOT/windows/README-Windows.txt" "$P/README-Windows.txt"
{
  echo "Third-party libraries bundled with this build"
  echo "=============================================="
  echo "SDL2 $SDL2_VER (SDL2.dll) -- zlib license; https://libsdl.org; source: https://github.com/libsdl-org/SDL/releases/tag/release-$SDL2_VER"
  echo "sdl12-compat $COMPAT_VER (SDL.dll) -- zlib license; source: https://github.com/libsdl-org/sdl12-compat/releases/tag/release-$COMPAT_VER"
  echo "SDL_mixer $MIXER_VER (SDL_mixer.dll) -- GNU LGPL 2.1 (full text: license/SDL_LICENSE.txt); source: https://www.libsdl.org/projects/SDL_mixer/release/SDL_mixer-$MIXER_VER.tar.gz"
  echo "SDL_mixer is a separate DLL that you may replace with a modified, interface-compatible build."
  echo "The executable statically links the GCC runtime (libgcc, libstdc++) under the GCC Runtime Library Exception."
  echo
  echo "---------- SDL2 LICENSE ----------"; cat "$W/SDL2-$SDL2_VER/LICENSE.txt"
  echo; echo "---------- sdl12-compat LICENSE ----------"; cat "$W/sdl12-compat-$COMPAT_VER-$ARCH/LICENSE.txt"
} > "$P/THIRD-PARTY-NOTICES.txt"

# every non-system DLL imported by the exe and our DLLs must be in the package
SYS='^(KERNEL32|USER32|GDI32|ADVAPI32|SHELL32|WINMM|OPENGL32|GLU32|MSVCRT|IMM32|OLE32|OLEAUX32|OLEAUT32|VERSION|SETUPAPI|CFGMGR32|WS2_32|DWMAPI|HID|COMDLG32|SHCORE|UCRTBASE|BCRYPT|API-MS-WIN-.*)\.DLL$'
missing=0
for f in "$P"/*.exe "$P"/*.dll; do
  for d in $($TRIPLET-objdump -p "$f" | awk '/DLL Name:/{print $3}'); do
    u=$(echo "$d" | tr a-z A-Z)
    if ! echo "$u" | grep -Eq "$SYS" && [ ! -f "$P/$d" ]; then echo "MISSING DLL: $d (needed by $(basename "$f"))"; missing=1; fi
  done
done
[ $missing = 0 ] || exit 1
(cd "$W/pkg-$ARCH" && rm -f "../$PKG.zip" && zip -qr -X "../$PKG.zip" "$PKG")
(cd "$W" && sha256sum "$PKG.zip" | tee "$PKG.zip.sha256")
log "DONE: $W/$PKG.zip"

