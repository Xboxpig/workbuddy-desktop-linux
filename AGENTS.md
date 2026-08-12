# AGENTS.md

## Purpose

This repository converts an authorized macOS x64 **WorkBuddy AI** DMG into a
runnable Linux Electron application and packages it as `.deb`, `.rpm`, pacman,
or AppImage artifacts. It supports the current WorkBuddy DMG layout only.

The supported build path is:

`install.sh` → extract `WorkBuddy AI.app` → extract and rebuild `app.asar` →
rebuild Linux native modules → stage Linux Electron → keep WorkBuddy's bundled
CLI at `resources/app.asar.unpacked/cli` → package the generated app.

## Scope and boundaries

- The macOS x64 DMG must be supplied by the user or placed at `./WorkBuddy.dmg`.
  Do not add a guessed download URL or unattended upstream download job.
- Keep WorkBuddy's bundled CLI in `app.asar.unpacked/cli/`. Its main process
  reads `cli/product.json` and executable assets from that exact external
  location.
- Build the upstream Electron version detected from the provided DMG. Native
  modules must be rebuilt for that version and host architecture.
- WorkBuddy's bundled Linux ripgrep must come from a system `ripgrep` package,
  preferably `/usr/bin/rg`, and every native package must declare it as a
  runtime dependency.
- The old Codex/ChatGPT update manager, feature framework, Nix configuration,
  browser integrations, and upstream-DMG acceptance routines are out of scope
  for this port. Do not package or invoke them.
- Do not edit `workbuddy-ai-app/` or `dist/` as source; both are generated.
- Do not commit a DMG or rebuilt app/package artifact.

## Main source routing

- Installer: `install.sh`, `scripts/lib/install-helpers.sh`, `scripts/lib/dmg.sh`.
- ASAR/native conversion: `scripts/lib/asar-patch.sh`,
  `scripts/lib/native-modules.sh`.
- Generated app staging: `scripts/lib/workbuddy-install.sh`.
- Launcher: `launcher/workbuddy-start.sh.template`.
- Shared package staging: `scripts/lib/workbuddy-package-common.sh`.
- Package builders: `scripts/build-deb.sh`, `scripts/build-rpm.sh`,
  `scripts/build-pacman.sh`, `scripts/build-appimage.sh`.
- Package metadata: `packaging/linux/`, `packaging/appimage/`.

## Network and build rules

- Prefer Chinese mirrors for ordinary dependency downloads. The Electron 37
  headers endpoint is `https://artifacts.electronjs.org/headers/dist` because
  the common Chinese mirrors do not publish the required headers.
- Before a proxy download larger than 500 MiB, ask the user. The provided DMG
  and cached Electron archive must not be re-downloaded without need.
- Docker images are not to be deleted. Docker build cache may be removed.

## Commands

```bash
./install.sh /path/to/WorkBuddy.dmg
make build-app DMG=/path/to/WorkBuddy.dmg
make run-app
make deb
make rpm
make pacman
make appimage
```

## Validation

Run the narrowest checks matching the change:

```bash
bash -n install.sh launcher/workbuddy-start.sh.template scripts/lib/*.sh
node --test scripts/lib/workbuddy-asar-patches.test.js
git diff --check
PACKAGE_VERSION=5.3.11.2 ./scripts/build-pacman.sh
pacman -Qip dist/workbuddy-ai-*.pkg.tar.zst
```

For a runtime-affecting change, build from the supplied DMG and run the app in
an isolated temporary HOME. Success means the startup log includes both
`configureElectronApp done` and `bootstrap complete - STARTUP COMPLETE`.
