#!/usr/bin/env bash
# Build the FFmpeg shared libraries that AUDAX bundles for import and export
# of formats such as MP4, M4A, MOV, WebM and WMA.
#
# Usage: build-ffmpeg.sh <target> [output-dir]
#
# Targets: macos-arm64, macos-x86_64, macos-universal (run on macOS),
#          windows-x64 (cross-compiled with mingw-w64 on Linux), linux-x64.
#
# The build is LGPL-only (no --enable-gpl, no external libraries), so the
# libraries can ship with AUDAX. AUDAX loads libavformat, libavcodec and
# libavutil at runtime; nothing links against them at build time.
# libswresample ships too because the native Opus decoder needs it.
#
# Output: <output-dir>/lib holds the libraries under the names AUDAX looks
# for (libavformat.61.dylib, avformat-61.dll, libavformat.so.61, ...) and
# <output-dir>/FFmpeg-LICENSE.txt holds the LGPL text.
set -euo pipefail

FFMPEG_TAG=n7.1.5
FFMPEG_REPO=https://github.com/FFmpeg/FFmpeg.git

target="${1:?usage: build-ffmpeg.sh <target> [output-dir]}"
repo_root="$(cd "$(dirname "$0")/../../.." && pwd)"
out="${2:-$repo_root/build.ffmpeg/$target}"
work="$repo_root/build.ffmpeg/work"
src="$work/src-$FFMPEG_TAG"

jobs="$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu)"

if [[ ! -f "$src/configure" ]]; then
    rm -rf -- "$src"
    mkdir -p "$work"
    git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$FFMPEG_TAG" "$FFMPEG_REPO" "$src"
fi

# Audio is all AUDAX uses. Keep every decoder and demuxer so imports of any
# container work, but only audio encoders for the FFmpeg export formats.
common=(
    --disable-programs --disable-doc --disable-debug
    --disable-static --enable-shared
    --disable-autodetect --disable-network
    --disable-avdevice --disable-avfilter --disable-swscale
    --disable-hwaccels
    --disable-encoders
    --enable-encoder=aac,ac3,eac3,alac,flac,mp2,opus,vorbis,wmav1,wmav2,pcm_*
)

build_one() {
    local name="$1" prefix="$2"
    shift 2
    local dir="$work/build-$name"
    rm -rf -- "$dir" "$prefix"
    mkdir -p "$dir"
    (
        cd "$dir"
        "$src/configure" --prefix="$prefix" "${common[@]}" "$@"
        make -j"$jobs"
        make install
    )
}

collect() {
    # Copy the libraries under their major-version names, resolving symlinks.
    local prefix="$1" dest="$2"
    mkdir -p "$dest"
    case "$target" in
        macos-*)
            for lib in avformat avcodec avutil swresample; do
                cp -L "$prefix"/lib/lib$lib.[0-9]*.dylib "$dest/" 2>/dev/null || true
            done
            # Keep only the libX.NN.dylib names (drop libX.NN.M.P.dylib).
            find "$dest" -name 'lib*.*.*.*.dylib' -delete
            ;;
        windows-*)
            cp "$prefix"/bin/avformat-*.dll "$prefix"/bin/avcodec-*.dll "$prefix"/bin/avutil-*.dll "$prefix"/bin/swresample-*.dll "$dest/"
            ;;
        linux-*)
            for lib in avformat avcodec avutil swresample; do
                find "$prefix/lib" -maxdepth 1 -name "lib$lib.so.*" ! -name "lib$lib.so.*.*" \
                    -exec cp -L {} "$dest/" \;
            done
            ;;
    esac
}

rm -rf -- "$out"
mkdir -p "$out/lib"

case "$target" in
    macos-arm64 | macos-x86_64)
        arch="${target#macos-}"
        asm=()
        if [[ "$arch" == x86_64 ]] && ! command -v nasm >/dev/null 2>&1; then
            asm=(--disable-x86asm)
        fi
        build_one "$target" "$work/prefix-$target" ${asm[@]+"${asm[@]}"} \
            --arch="$arch" --enable-cross-compile --target-os=darwin \
            --cc="clang -arch $arch" \
            --extra-cflags=-mmacosx-version-min=13.0 \
            --extra-ldflags=-mmacosx-version-min=13.0 \
            --install-name-dir=@loader_path \
            --enable-zlib
        collect "$work/prefix-$target" "$out/lib"
        ;;
    macos-universal)
        "$0" macos-arm64 "$work/out-macos-arm64"
        "$0" macos-x86_64 "$work/out-macos-x86_64"
        for lib in "$work/out-macos-arm64"/lib/*.dylib; do
            name="$(basename "$lib")"
            lipo -create "$lib" "$work/out-macos-x86_64/lib/$name" -output "$out/lib/$name"
        done
        cp "$work/out-macos-arm64/FFmpeg-LICENSE.txt" "$out/"
        exit 0
        ;;
    windows-x64)
        build_one "$target" "$work/prefix-$target" \
            --arch=x86_64 --target-os=mingw32 --enable-cross-compile \
            --cross-prefix=x86_64-w64-mingw32- \
            --enable-w32threads \
            --extra-ldflags=-static-libgcc
        collect "$work/prefix-$target" "$out/lib"
        ;;
    linux-x64)
        build_one "$target" "$work/prefix-$target" --enable-pthreads
        collect "$work/prefix-$target" "$out/lib"
        ;;
    *)
        printf 'Unknown target %s\n' "$target" >&2
        exit 1
        ;;
esac

cp "$src/COPYING.LGPLv2.1" "$out/FFmpeg-LICENSE.txt"
printf 'FFmpeg %s (LGPL build) for %s\nSource: %s\n' "$FFMPEG_TAG" "$target" "$FFMPEG_REPO" > "$out/FFmpeg-VERSION.txt"
ls -l "$out/lib"
