#!/bin/bash
# Re-runnable build of Dungeons of Daggorath PC-Port as a universal (x86_64 + arm64) macOS .app.
# No Homebrew, no sudo. Needs only the Xcode Command Line Tools (xcode-select --install) and internet access.
# Run from anywhere:  macos/build-mac.sh
# Everything is built in macos/work/ inside the checkout (git-ignored); completed dependency stages are
# skipped via stamp files. Delete macos/work/deps-universal to force a full dependency rebuild.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$REPO_ROOT"                       # the checkout already contains the macOS-patched sources
DOD="$REPO_ROOT/macos/work"            # build tree
DEPS=$DOD/deps-universal   # universal (x86_64 + arm64) dependency prefix
TOOLS=$DOD/tools
DL=$DOD/downloads
WORK=$DOD/build
OUT=$DOD/DungeonsOfDaggorath.app
ICON="$REPO_ROOT/macos/icon/DungeonsOfDaggorath.icns"
SDL2_VER=2.32.10
COMPAT_VER=1.2.78
MIXER_VER=1.2.12
CMAKE_VER=4.5.1
JOBS=$(sysctl -n hw.ncpu)
# Universal build: x86_64 slice targets macOS 10.13, arm64 slice targets macOS 11.0 (the arm64 minimum).
# Dependencies are built in one pass for both archs with MACOSX_DEPLOYMENT_TARGET=10.13 (the linker raises
# the arm64 slice to 11.0 automatically); the game itself is built per-arch with explicit -target and lipo'd.
export MACOSX_DEPLOYMENT_TARGET=10.13
ARCHS="x86_64 arm64"
ARCHFLAGS="-arch x86_64 -arch arm64"
export PATH="$DEPS/bin:$TOOLS/cmake/CMake.app/Contents/bin:$PATH"
mkdir -p "$DEPS" "$TOOLS" "$DL" "$WORK"
log() { echo; echo "=== $* ==="; }
fetch() { [ -s "$DL/$2" ] || curl -fL --retry 3 -o "$DL/$2" "$1"; }

# ---------- 1. cmake (only needed for sdl12-compat) ----------
if [ ! -x "$TOOLS/cmake/CMake.app/Contents/bin/cmake" ]; then
  log "cmake $CMAKE_VER (prebuilt Kitware tarball, user-local)"
  fetch https://github.com/Kitware/CMake/releases/download/v$CMAKE_VER/cmake-$CMAKE_VER-macos-universal.tar.gz cmake.tgz
  rm -rf "$TOOLS/cmake" "$TOOLS/cmake-x"; mkdir -p "$TOOLS/cmake-x"
  tar -xzf "$DL/cmake.tgz" -C "$TOOLS/cmake-x" --strip-components=1
  mv "$TOOLS/cmake-x" "$TOOLS/cmake"
fi

# ---------- 2. SDL2 (cmake, universal) ----------
if [ ! -f "$DEPS/.sdl2-$SDL2_VER" ]; then
  log "SDL2 $SDL2_VER (universal)"
  fetch https://github.com/libsdl-org/SDL/releases/download/release-$SDL2_VER/SDL2-$SDL2_VER.tar.gz sdl2.tgz
  rm -rf "$WORK/SDL2-$SDL2_VER"; tar -xzf "$DL/sdl2.tgz" -C "$WORK"
  cd "$WORK/SDL2-$SDL2_VER"
  cmake -S . -B b -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$DEPS" \
        -DCMAKE_OSX_ARCHITECTURES="x86_64;arm64" -DCMAKE_OSX_DEPLOYMENT_TARGET=10.13 \
        -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TEST=OFF
  cmake --build b -j"$JOBS"; cmake --install b
  touch "$DEPS/.sdl2-$SDL2_VER"
fi

# ---------- 3. sdl12-compat (SDL 1.2 API on top of SDL2), universal ----------
if [ ! -f "$DEPS/.compat-$COMPAT_VER" ]; then
  log "sdl12-compat $COMPAT_VER (universal)"
  fetch https://github.com/libsdl-org/sdl12-compat/releases/download/release-$COMPAT_VER/sdl12-compat-$COMPAT_VER.tar.gz compat.tgz
  rm -rf "$WORK/sdl12-compat-$COMPAT_VER"; tar -xzf "$DL/compat.tgz" -C "$WORK"
  cd "$WORK/sdl12-compat-$COMPAT_VER"
  cmake -S . -B b -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$DEPS" \
        -DCMAKE_PREFIX_PATH="$DEPS" -DSDL2_DIR="$DEPS/lib/cmake/SDL2" \
        -DCMAKE_OSX_ARCHITECTURES="x86_64;arm64" -DCMAKE_OSX_DEPLOYMENT_TARGET=10.13 \
        -DSDL12TESTS=OFF -DSDL12DEVEL=ON -DCMAKE_INSTALL_RPATH="$DEPS/lib"
  cmake --build b -j"$JOBS"; cmake --install b
  touch "$DEPS/.compat-$COMPAT_VER"
fi

# ---------- 4. SDL_mixer 1.2 (WAV only; the game ships only 8-bit PCM .wav files), universal ----------
if [ ! -f "$DEPS/.mixer-$MIXER_VER" ]; then
  log "SDL_mixer $MIXER_VER (universal)"
  fetch https://www.libsdl.org/projects/SDL_mixer/release/SDL_mixer-$MIXER_VER.tar.gz mixer.tgz
  rm -rf "$WORK/SDL_mixer-$MIXER_VER"; tar -xzf "$DL/mixer.tgz" -C "$WORK"
  cd "$WORK/SDL_mixer-$MIXER_VER"
  CC="clang $ARCHFLAGS" CXX="clang++ $ARCHFLAGS" OBJC="clang $ARCHFLAGS" CPP="clang -E" CXXCPP="clang++ -E" \
  CFLAGS="-O2 -mmacosx-version-min=10.13" LDFLAGS="-mmacosx-version-min=10.13" \
  ./configure --prefix="$DEPS" --with-sdl-prefix="$DEPS" --disable-sdltest --disable-static --disable-dependency-tracking \
     --disable-music-mod --disable-music-midi --disable-music-timidity-midi --disable-music-native-midi \
     --disable-music-native-midi-gpl --disable-music-fluidsynth-midi --disable-music-ogg --disable-music-flac \
     --disable-music-mp3 --disable-music-mp3-mad-gpl
  make -j"$JOBS"; make install
  touch "$DEPS/.mixer-$MIXER_VER"
fi
echo "DEPS OK"

# ---------- 5. compile the game (per-arch, then lipo) ----------
log "compile game (x86_64 @10.13 + arm64 @11.0)"
rm -rf "$WORK/obj"; mkdir -p "$WORK/obj"
for arch in $ARCHS; do
  if [ "$arch" = arm64 ]; then TGT="arm64-apple-macos11.0"; else TGT="x86_64-apple-macos10.13"; fi
  mkdir -p "$WORK/obj/$arch"
  OBJS=""
  for f in creature dod dodgame dungeon enhanced object oslink parser player sched viewer; do
    clang++ -target $TGT -O2 -std=gnu++11 -w -DGL_SILENCE_DEPRECATION -I"$DEPS/include/SDL" \
      -c "$SRC/src/$f.cpp" -o "$WORK/obj/$arch/$f.o"
    OBJS="$OBJS $WORK/obj/$arch/$f.o"
  done
  clang++ -target $TGT -o "$WORK/DungeonsOfDaggorath-$arch" $OBJS \
    -L"$DEPS/lib" -lSDLmain -lSDL -lSDL_mixer -framework OpenGL -framework Cocoa -Wl,-rpath,@executable_path/../Frameworks
done
lipo -create "$WORK"/DungeonsOfDaggorath-x86_64 "$WORK"/DungeonsOfDaggorath-arm64 -output "$WORK/DungeonsOfDaggorath"

# ---------- 6. package the .app ----------
log "package app"
rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources/conf" "$OUT/Contents/Frameworks"
cp "$WORK/DungeonsOfDaggorath" "$OUT/Contents/MacOS/"
cp -R "$SRC/sound" "$OUT/Contents/Resources/sound"
# default options: windowed (the upstream default is fullscreen) -- copied to
# ~/Library/Application Support/DungeonsOfDaggorath/conf/opts.ini on first launch
sed 's/^fullScreen=.*/fullScreen=0/' "$SRC/conf/opts.ini" > "$OUT/Contents/Resources/conf/opts.ini"
cp "$SRC/howtoplay.txt" "$SRC/readme.txt" "$OUT/Contents/Resources/"
cp -R "$SRC/license" "$OUT/Contents/Resources/license"
# third-party notices for the bundled libraries (SDL2, sdl12-compat: zlib license; SDL_mixer 1.2: LGPL 2.1)
{
  echo "Third-party libraries bundled in Contents/Frameworks"
  echo "===================================================="
  echo "SDL2 $SDL2_VER (https://libsdl.org) -- zlib license; source: https://github.com/libsdl-org/SDL/releases/tag/release-$SDL2_VER"
  echo "sdl12-compat $COMPAT_VER (https://github.com/libsdl-org/sdl12-compat) -- zlib license; source: https://github.com/libsdl-org/sdl12-compat/releases/tag/release-$COMPAT_VER"
  echo "SDL_mixer $MIXER_VER (https://libsdl.org/projects/SDL_mixer/) -- GNU LGPL 2.1 (full text: license/SDL_LICENSE.txt); source: https://www.libsdl.org/projects/SDL_mixer/release/SDL_mixer-$MIXER_VER.tar.gz"
  echo "SDL_mixer is a separate shared library (libSDL_mixer-1.2.0.dylib) that you may replace with a modified build."
  echo
  echo "---------- SDL2 LICENSE ----------"; tar -xzOf "$DL/sdl2.tgz" "SDL2-$SDL2_VER/LICENSE.txt"
  echo; echo "---------- sdl12-compat LICENSE ----------"; tar -xzOf "$DL/compat.tgz" "sdl12-compat-$COMPAT_VER/LICENSE.txt"
} > "$OUT/Contents/Resources/THIRD-PARTY-NOTICES.txt"
# app icon (source PNG: ~/dod/icon/dod-icon.png)
if [ -f "$ICON" ]; then cp "$ICON" "$OUT/Contents/Resources/"; fi
cat > "$OUT/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Dungeons of Daggorath</string>
  <key>CFBundleDisplayName</key><string>Dungeons of Daggorath</string>
  <key>CFBundleIdentifier</key><string>com.georgeharrison.daggorath</string>
  <key>CFBundleIconFile</key><string>DungeonsOfDaggorath</string>
  <key>CFBundleExecutable</key><string>DungeonsOfDaggorath</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>0.5.1</string>
  <key>CFBundleShortVersionString</key><string>0.5.1</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>LSMinimumSystemVersion</key><string>10.13</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.games</string>
</dict>
</plist>
PLIST

# bundle dylibs: copy every non-system dylib that lives under $DEPS (recursively) and rewrite install names
FW="$OUT/Contents/Frameworks"
bundle_deps() {  # $1 = mach-o file
  local f="$1" dep base
  for dep in $(otool -L "$f" | tail -n +2 | awk '{print $1}' | grep -E "^($DEPS|@rpath)/" || true); do
    base=$(basename "$dep")
    if [ ! -f "$FW/$base" ]; then
      src="$dep"; [[ "$dep" == @rpath/* ]] && src="$DEPS/lib/$base"
      cp -L "$src" "$FW/$base"; chmod u+w "$FW/$base"
      install_name_tool -id "@executable_path/../Frameworks/$base" "$FW/$base"
      bundle_deps "$FW/$base"
    fi
    install_name_tool -change "$dep" "@executable_path/../Frameworks/$base" "$f"
  done
}
bundle_deps "$OUT/Contents/MacOS/DungeonsOfDaggorath"
# sdl12-compat may load SDL2 at runtime by name; make sure it is present either way
[ -f "$FW/libSDL2-2.0.0.dylib" ] || { cp -L "$DEPS/lib/libSDL2-2.0.0.dylib" "$FW/"; chmod u+w "$FW/libSDL2-2.0.0.dylib"; install_name_tool -id "@executable_path/../Frameworks/libSDL2-2.0.0.dylib" "$FW/libSDL2-2.0.0.dylib"; }
for l in "$FW"/*.dylib; do install_name_tool -delete_rpath "$DEPS/lib" "$l" 2>/dev/null || true; done

# verify nothing points into the dependency prefix
if otool -L "$OUT/Contents/MacOS/DungeonsOfDaggorath" "$FW"/*.dylib | grep -q "$DEPS"; then
  echo "ERROR: bundle still references $DEPS"; otool -L "$OUT/Contents/MacOS/DungeonsOfDaggorath" "$FW"/*.dylib | grep "$DEPS"; exit 1
fi

# verify every Mach-O in the bundle is universal
for m in "$OUT/Contents/MacOS/DungeonsOfDaggorath" "$FW"/*.dylib; do
  lipo -info "$m" | grep -q "x86_64" && lipo -info "$m" | grep -q "arm64" || { echo "ERROR: not universal: $m"; exit 1; }
done

codesign --force --deep -s - "$OUT"
codesign -v --deep --strict "$OUT"
xattr -dr com.apple.quarantine "$OUT" 2>/dev/null || true
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

# ---------- 7. distributable zip ----------
log "zip"
mkdir -p "$DOD/dist-release"
rm -f "$DOD/dist-release/DungeonsOfDaggorath-macOS-universal.zip"
ditto -c -k --sequesterRsrc --keepParent "$OUT" "$DOD/dist-release/DungeonsOfDaggorath-macOS-universal.zip"
( cd "$DOD/dist-release" && shasum -a 256 DungeonsOfDaggorath-macOS-universal.zip | tee DungeonsOfDaggorath-macOS-universal.zip.sha256 )

# ---------- 8. optional: install copies (INSTALL=1; never while the game is running) ----------
if [ "${INSTALL:-0}" != "1" ]; then
  log "DONE: $OUT  (zip in $DOD/dist-release; set INSTALL=1 to also install into ~/Applications)"
  exit 0
fi
if pgrep -f "DungeonsOfDaggorath.app/Contents/MacOS" >/dev/null; then
  echo "NOTE: the game is running; ~/Applications and /Applications copies were NOT updated."
else
  mkdir -p "$HOME/Applications"
  for dest in "$HOME/Applications" /Applications; do
    # /Applications is only touched if an existing copy is there and writable (no sudo is ever used)
    if [ "$dest" = /Applications ] && [ ! -d "$dest/DungeonsOfDaggorath.app" ]; then continue; fi
    if [ -w "$dest" ]; then
      rm -rf "$dest/DungeonsOfDaggorath.app"
      ditto "$OUT" "$dest/DungeonsOfDaggorath.app"
      xattr -dr com.apple.quarantine "$dest/DungeonsOfDaggorath.app" 2>/dev/null || true
      "$LSREG" -f "$dest/DungeonsOfDaggorath.app" 2>/dev/null || true
      echo "installed $dest/DungeonsOfDaggorath.app"
    else
      echo "NOTE: $dest not writable without admin rights; skipped"
    fi
  done
  "$LSREG" -f "$OUT" 2>/dev/null || true
fi
log "DONE: $OUT"
