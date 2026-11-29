# AUDAX

**Edit audio. Nothing else.**

AUDAX is a personal, independent fork of [Audacity](https://github.com/audacity/audacity), targeting Audacity 4.0.2 as its initial development baseline. It may be released publicly in the future.

## Goals

- Local-first audio editing without accounts, advertisements, promotional prompts, telemetry, automatic update checks or cloud-service dependencies.
- Remove all MuseHub integrations, links, promotions, launch hooks and bundled installers from the shipped application and distribution. Remove Audio.com integrations and remote crash-reporting uploads while preserving useful local diagnostics. Retain required third-party framework code and legal attribution.
- Replace application branding with AUDAX and the supplied project logo.
- Retain existing theme options; no custom dark-mode redesign is required.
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

Initial development. Goals above describe intended behavior, not completed features. No release builds are verified yet.

## License and attribution

AUDAX is derived from Audacity, licensed under GNU GPL v3. Original copyright and license notices remain applicable. Third-party components may have separate licenses. Preserve applicable license terms and provide corresponding source when distributing covered binaries. AUDAX is independent of and not endorsed by the Audacity project or Muse Group.

See the upstream [repository](https://github.com/audacity/audacity) for original development history and attribution.
