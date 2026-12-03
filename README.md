# AUDAX

**Edit audio. Nothing else.**

AUDAX is a personal, independent fork of [Audacity](https://github.com/audacity/audacity), targeting Audacity 4.0.2 as its initial development baseline. It may be released publicly in the future.

## Goals

- Local-first audio editing without accounts, advertisements, promotional prompts, telemetry, automatic update checks or cloud-service dependencies.
- Remove all MuseHub integrations, links, promotions, launch hooks and bundled installers from the shipped application and distribution. Remove Audio.com integrations and remote crash-reporting uploads while preserving useful local diagnostics. Retain required third-party framework code and legal attribution.
- Replace application branding with AUDAX and the supplied project logo.
- Retain the existing theme system and refine the Dark palette with neutral charcoal surfaces and clearer contrast.
- Preserve recording, multitrack editing, playback, audio processing, effects, supported plugins, import/export, accessibility and project-file compatibility.
- Focus maintenance on security, critical fixes and platform compatibility. Avoid feature creep.

## Desktop release targets

| Platform | Architecture | Package |
| --- | --- | --- |
| macOS | Apple Silicon (ARM64) and Intel (x86-64), subject to build compatibility | Universal DMG preferred |
| Windows | x86-64 | EXE installer |
| Linux | x86-64 | AppImage |

Preserve Intel macOS support wherever the upstream universal build can be retained without disproportionate maintenance. Older Macs must still meet the supported macOS and dependency requirements.

## Future web edition

Investigate an installable PWA for desktop and mobile, using WebAssembly and Web Audio where feasible. Audio should remain on-device without server-side processing or uploads. Browser limitations may prevent full desktop feature parity. Web implementation and touch integration are deferred until after the desktop release.

## Development roadmap

1. Establish a working Audacity 4.0.2 baseline.
2. Disable or remove unnecessary network integrations, promotions and account functionality without breaking core editing.
3. Rebrand the application and integrate the AUDAX logo.
4. Replace inherited CI with targeted desktop build and packaging workflows.
5. Verify recording, editing, effects, plugin compatibility, project compatibility, export and offline operation on all target platforms.

## Status

The development branch is based on the official Audacity 4.0.2 tag at
7472497768314bcd4c641ef6dc91e366d92b2fcc. The desktop shell uses Qt/QML and retains the upstream audio engine and project formats.

Projects save as `.audax` files. An `.audax` file is the same single SQLite database as an Audacity 4 `.aup4`, so renaming one to the other opens it in either app. AUDAX still opens `.aup3` and `.aup4` projects, and Save As turns them into `.audax`. While a project is open, SQLite keeps `-wal` and `-shm` scratch files beside it for crash-safe autosave; they are merged back and removed when the project closes.

The [desktop packaging workflow](.github/workflows/audax-desktop.yml) builds an Apple Silicon (arm64) macOS DMG by default, plus an unsigned Windows x64 EXE installer and a Linux x64 AppImage on request. macOS builds are ad-hoc signed, not notarized. Pushing a `v*` tag, or running the workflow manually with `release_tag` set, builds the macOS arm64 DMG, Windows installer and Linux AppImage and publishes them as a GitHub pre-release under that tag. A manual run can also build a universal or Intel macOS DMG. The plugin-registration self-test does not cover recording, editing, project compatibility or export.

The repository is public, so the workflow's standard GitHub-hosted runners (`ubuntu-*`, `windows-2022`, `macos-26`, `macos-15-intel`) do not use the account's included Actions minutes. Making the repository private, or switching to larger runners, would make every run billable, with macOS minutes at ten times the Linux rate.

### Package on a native machine

Check out `release-4.0.2` and run `git submodule update --init --recursive`. Install CMake 3.25 or newer, Ninja and the Qt 6.10.1 components listed in the workflow. Set `CMAKE_PREFIX_PATH` to the Qt kit if CMake does not discover it.

| Platform | Host setup | Command from the repository root |
| --- | --- | --- |
| macOS | Xcode with the command-line tools selected, `brew install cmake ninja` and the Qt `clang_64` kit | `bash buildscripts/packaging/MacOS/package-audax.sh` (add `1 universal` for a universal DMG) |
| Windows | Visual Studio 2022 C++ tools, the Qt MSVC x64 kit and Inno Setup 6.3 or newer | From an x64 Native Tools prompt, run `powershell -File buildscripts/packaging/Windows/package-audax.ps1` |

The scripts exercise the same packaging paths used by Actions and write the DMG or EXE to `build.artifacts/` on that machine. The macOS build checks the executable and every bundled Mach-O library for the requested architecture slices and writes `AUDAX-<version>-macos-<arch>.dmg`. Both builds run the plugin registration smoke test before packaging.

The macOS and Windows packages bundle FFmpeg 7.1.5 shared libraries (an LGPL-only build with no external codecs), so MP4, M4A, MOV, WebM, WMA and similar files import without a separate install. [`build-ffmpeg.sh`](buildscripts/packaging/ffmpeg/build-ffmpeg.sh) pins the FFmpeg release and records its configuration. The macOS packager builds FFmpeg automatically. On Windows, cross-compile the DLLs on Linux with `bash buildscripts/packaging/ffmpeg/build-ffmpeg.sh windows-x64` and copy `build.ffmpeg/windows-x64` to the same path on the Windows machine before packaging. Without them the installer is built without FFmpeg. A system FFmpeg (for example Homebrew's) is still used when no bundled copy is present.

## License and attribution

AUDAX is derived from Audacity, licensed under GNU GPL v3. Original copyright and license notices remain applicable. Third-party components may have separate licenses. Preserve applicable license terms and provide corresponding source when distributing covered binaries. AUDAX is independent of and not endorsed by the Audacity project or Muse Group.

See the upstream [repository](https://github.com/audacity/audacity) for original development history and attribution.
