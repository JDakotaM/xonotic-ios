#!/bin/bash
# Builds the C libraries Xonotic needs as one static xcframework for iPhone and the simulator.
# Needs a Mac with Xcode and cmake. Output: Vendor/XonoticDeps.xcframework and Vendor/include
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
WORK=$ROOT/.deps
MIN_IOS=15.0
JOBS=$(sysctl -n hw.ncpu)

# name|repository|tag|commit the tag must point to
LIBS="
sdl|https://github.com/libsdl-org/SDL|release-2.32.10|5d249570393f7a37e037abf22cd6012a4cc56a71
jpeg|https://github.com/libjpeg-turbo/libjpeg-turbo|3.1.4.1|9217719d3a58633923b096af4c1d50d304768a64
png|https://github.com/pnggroup/libpng|v1.6.59|cd952f49f95bb27154ae77dbb103032d95f6e580
freetype|https://github.com/freetype/freetype|VER-2-14-3|0a0221a1347e2f1e07c395263540026e9a0aa7c7
ogg|https://github.com/xiph/ogg|v1.3.6|be05b13e98b048f0b5a0f5fa8ce514d56db5f822
vorbis|https://github.com/xiph/vorbis|v1.3.7|0657aee69dec8508a0011f47f3b69d7538e9d262
"
mkdir -p "$WORK/src"
for entry in $LIBS; do
  IFS='|' read -r name url tag commit <<<"$entry"
  [ -d "$WORK/src/$name" ] || git clone -q --depth 1 -b "$tag" "$url" "$WORK/src/$name"
  actual=$(git -C "$WORK/src/$name" rev-parse HEAD)
  [ "$actual" = "$commit" ] || { echo "$name: $tag is $actual, expected $commit" >&2; exit 1; }
done

build() { # <sdk> <arch> <library> [cmake options]
  local sdk=$1 arch=$2 lib=$3; shift 3
  local prefix=$WORK/$sdk-$arch/install
  echo "== $lib ($sdk $arch)"
  cmake -S "$WORK/src/$lib" -B "$WORK/$sdk-$arch/$lib" -G "Unix Makefiles" \
    -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT="$sdk" -DCMAKE_OSX_ARCHITECTURES="$arch" \
    -DCMAKE_SYSTEM_PROCESSOR="$arch" -DCMAKE_OSX_DEPLOYMENT_TARGET=$MIN_IOS \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" -DCMAKE_PREFIX_PATH="$prefix" \
    -DCMAKE_FIND_ROOT_PATH="$prefix" -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DBUILD_SHARED_LIBS=OFF -DCMAKE_MACOSX_BUNDLE=OFF "$@" >"$WORK/$sdk-$arch-$lib.log" 2>&1 \
  && cmake --build "$WORK/$sdk-$arch/$lib" -j "$JOBS" --target install >>"$WORK/$sdk-$arch-$lib.log" 2>&1 \
  || { tail -40 "$WORK/$sdk-$arch-$lib.log"; exit 1; }
}

build_all() { # <sdk> <arch>
  # no HIDAPI: it would ask for Bluetooth permission, and game controllers work without it
  build "$1" "$2" sdl -DSDL_STATIC=ON -DSDL_SHARED=OFF -DSDL_TEST=OFF -DSDL_HIDAPI=OFF
  build "$1" "$2" jpeg -DENABLE_SHARED=OFF -DWITH_TURBOJPEG=OFF -DWITH_SIMD=OFF -DWITH_TOOLS=OFF -DWITH_TESTS=OFF
  build "$1" "$2" png -DPNG_SHARED=OFF -DPNG_FRAMEWORK=OFF -DPNG_TESTS=OFF -DPNG_TOOLS=OFF
  build "$1" "$2" freetype -DFT_DISABLE_PNG=ON -DFT_DISABLE_HARFBUZZ=ON -DFT_DISABLE_BROTLI=ON -DFT_DISABLE_BZIP2=ON
  build "$1" "$2" ogg -DINSTALL_DOCS=OFF -DBUILD_TESTING=OFF -DBUILD_FRAMEWORK=OFF
  build "$1" "$2" vorbis -DBUILD_FRAMEWORK=OFF
  local libs=$WORK/$1-$2/install/lib
  xcrun libtool -static -no_warning_for_no_symbols -o "$WORK/$1-$2/libXonoticDeps.a" \
    "$libs"/{libSDL2,libjpeg,libpng16,libfreetype,libogg,libvorbis,libvorbisfile}.a
}

build_all iphoneos arm64
build_all iphonesimulator arm64
build_all iphonesimulator x86_64
mkdir -p "$WORK/simulator"
xcrun lipo -create "$WORK"/iphonesimulator-{arm64,x86_64}/libXonoticDeps.a -output "$WORK/simulator/libXonoticDeps.a"

rm -rf Vendor
mkdir -p Vendor/include
xcodebuild -create-xcframework -library "$WORK/iphoneos-arm64/libXonoticDeps.a" \
  -library "$WORK/simulator/libXonoticDeps.a" -output Vendor/XonoticDeps.xcframework
headers=$WORK/iphoneos-arm64/install/include
cp -R "$headers/SDL2/" Vendor/include/
cp "$headers"/j*.h Vendor/include/
cp -R "$headers/ogg" "$headers/vorbis" Vendor/include/
echo "Done: Vendor/XonoticDeps.xcframework"
