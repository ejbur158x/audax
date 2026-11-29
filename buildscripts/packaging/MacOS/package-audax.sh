#!/usr/bin/env bash
# Build, verify and package AUDAX for macOS.
#
# Usage: package-audax.sh [build-number] [arm64|x86_64|universal]
#
# The architecture defaults to arm64 (Apple Silicon). It can also be set with
# AUDAX_MAC_ARCH. A universal build compiles every source twice and takes
# roughly twice as long.
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]]; then
    printf '%s\n' 'Run this packaging script on macOS.' >&2
    exit 1
fi

repo_root="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$repo_root"

build_number="${1:-1}"
arch="${2:-${AUDAX_MAC_ARCH:-arm64}}"
case "$arch" in
    arm64) osx_archs='arm64'; verify_archs=(arm64) ;;
    x86_64) osx_archs='x86_64'; verify_archs=(x86_64) ;;
    universal) osx_archs='arm64;x86_64'; verify_archs=(arm64 x86_64) ;;
    *)
        printf 'Unknown architecture %s. Use arm64, x86_64 or universal.\n' "$arch" >&2
        exit 1
        ;;
esac

version="$(awk -F'"' '/^set\(MUSE_APP_VERSION_(MAJOR|MINOR|PATCH) / { v = v (v ? "." : "") $2 } END { print v }' version.cmake)"
stage="$repo_root/build.install"
artifact="$repo_root/build.artifacts/AUDAX-${version}-macos-${arch}.dmg"

launcher=()
if command -v ccache >/dev/null 2>&1; then
    launcher=(-DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache)
fi

rm -rf -- "$stage"
cmake -S . -B "build.release-$arch" -G Ninja \
    -DAU4_BUILD_MODE=release -DMUSE_ENABLE_UNIT_TESTS=OFF \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_BUILD_NUMBER="$build_number" \
    -DCMAKE_OSX_ARCHITECTURES="$osx_archs" -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 \
    -DCMAKE_INSTALL_PREFIX="$stage" ${launcher[@]+"${launcher[@]}"}
cmake --build "build.release-$arch" --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-$(sysctl -n hw.ncpu)}"
cmake --install "build.release-$arch" --strip

app="$stage/AUDAX.app"

# Bundle FFmpeg so MP4, M4A, MOV, WebM and similar formats import without a
# separate install. Set AUDAX_FFMPEG=0 to skip it.
if [[ "${AUDAX_FFMPEG:-1}" != 0 ]]; then
    ffmpeg_script="$repo_root/buildscripts/packaging/ffmpeg/build-ffmpeg.sh"
    ffmpeg_tag="$(sed -n 's/^FFMPEG_TAG=//p' "$ffmpeg_script")"
    ffmpeg_dir="${AUDAX_FFMPEG_DIR:-$repo_root/build.ffmpeg/macos-$arch}"
    if ! grep -qs "^FFmpeg $ffmpeg_tag " "$ffmpeg_dir/FFmpeg-VERSION.txt"; then
        bash "$ffmpeg_script" "macos-$arch" "$ffmpeg_dir"
    fi
    for lib in "$ffmpeg_dir"/lib/*.dylib; do
        unexpected="$(otool -L "$lib" | tail -n +2 | awk '{print $1}' \
            | grep -Ev '^(@loader_path/|/usr/lib/|/System/Library/)' || true)"
        if [[ -n "$unexpected" ]]; then
            printf 'FFmpeg library %s depends on %s\n' "$lib" "$unexpected" >&2
            exit 1
        fi
    done
    cp "$ffmpeg_dir"/lib/*.dylib "$app/Contents/Frameworks/"
    cp "$ffmpeg_dir/FFmpeg-LICENSE.txt" "$ffmpeg_dir/FFmpeg-VERSION.txt" "$app/Contents/Resources/"
fi

lipo "$app/Contents/MacOS/AUDAX" -verify_arch "${verify_archs[@]}"
while IFS= read -r -d '' binary; do
    if [[ "$(file -b "$binary")" == *Mach-O* ]]; then
        lipo "$binary" -verify_arch "${verify_archs[@]}"
    fi
done < <(find "$app/Contents/Frameworks" "$app/Contents/PlugIns" -type f -print0)

# Ad-hoc signature: enough for Apple Silicon to run the app. It is not a
# Developer ID signature, so Gatekeeper still warns on first launch.
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
"$app/Contents/MacOS/AUDAX" --plugin-registration-self-test
if [[ "${AUDAX_FFMPEG:-1}" != 0 ]] && command -v python3 >/dev/null 2>&1; then
    # Load the bundled libavformat (and through it libavcodec, libavutil and
    # libswresample) from inside the signed bundle.
    python3 -c 'import ctypes, glob, sys
lib = ctypes.CDLL(glob.glob(sys.argv[1] + "/libavformat.*.dylib")[0])
v = lib.avformat_version()
print("Bundled libavformat %d.%d.%d loads" % (v >> 16, (v >> 8) & 255, v & 255))' "$app/Contents/Frameworks"
fi

dmg_contents="$(mktemp -d)"
trap 'rm -rf -- "$dmg_contents"' EXIT
ditto "$app" "$dmg_contents/AUDAX.app"
ln -s /Applications "$dmg_contents/Applications"
mkdir -p "$(dirname "$artifact")"
hdiutil create -ov -volname AUDAX -srcfolder "$dmg_contents" -format UDZO "$artifact"
hdiutil verify "$artifact"
printf '%s\n' "$artifact"
