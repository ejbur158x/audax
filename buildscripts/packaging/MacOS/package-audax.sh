#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]]; then
    printf '%s\n' 'Run this packaging script on macOS.' >&2
    exit 1
fi

repo_root="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$repo_root"

build_number="${1:-1}"
stage="$repo_root/build.install"
artifact="$repo_root/build.artifacts/AUDAX-macos-universal.dmg"

cmake -S . -B build.release -G Ninja \
    -DAU4_BUILD_MODE=release -DMUSE_ENABLE_UNIT_TESTS=OFF \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_BUILD_NUMBER="$build_number" \
    -DCMAKE_OSX_ARCHITECTURES='arm64;x86_64' -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 \
    -DCMAKE_INSTALL_PREFIX="$stage"
cmake --build build.release --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-3}"
cmake --install build.release --strip

app="$stage/AUDAX.app"
lipo -verify_arch arm64 x86_64 "$app/Contents/MacOS/AUDAX"
while IFS= read -r -d '' binary; do
    if [[ "$(file -b "$binary")" == *Mach-O* ]]; then
        lipo -verify_arch arm64 x86_64 "$binary"
    fi
done < <(find "$app/Contents/Frameworks" "$app/Contents/PlugIns" -type f -print0)

codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
"$app/Contents/MacOS/AUDAX" --plugin-registration-self-test

dmg_contents="$(mktemp -d)"
trap 'rm -rf -- "$dmg_contents"' EXIT
ditto "$app" "$dmg_contents/AUDAX.app"
ln -s /Applications "$dmg_contents/Applications"
mkdir -p "$(dirname "$artifact")"
hdiutil create -ov -volname AUDAX -srcfolder "$dmg_contents" -format UDZO "$artifact"
hdiutil verify "$artifact"
printf '%s\n' "$artifact"
