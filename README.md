# WorkBuddy AI for Linux

Unofficial Linux build tooling for the macOS x64 WorkBuddy AI desktop app.
It converts an authorized local WorkBuddy DMG into a Linux Electron application
and builds `.deb`, `.rpm`, pacman, or AppImage artifacts.

This project does not redistribute WorkBuddy. You supply your own authorized
DMG; the build happens locally.

## Screenshot

WorkBuddy AI 5.3.11 running from a local Linux build:

![WorkBuddy AI running on Linux](assets/workbuddy-ai-linux-screenshot.png)

## Status

Validated with `WorkBuddy-darwin-x64-5.3.11.35467229-79b170a5.dmg`:

- WorkBuddy AI `5.3.11`
- Electron `37.10.3`
- Linux x86_64
- bundled WorkBuddy CLI, `better-sqlite3`, `node-pty`, and ripgrep staged for
  Linux

The legacy Codex update manager is deliberately not packaged: WorkBuddy does
not provide a compatible public DMG update endpoint, and its own update flow
remains in control.

## Build and run

Install the host tools first: `python3`, `7z`/`7zz`, `curl`, `unzip`, `tar`,
`flock`, `node`, `npm`, `npx`, a C++ compiler, `make`, and `ripgrep`.

```bash
git clone https://github.com/Xboxpig/workbuddy-desktop-linux.git
cd workbuddy-desktop-linux
./install.sh /path/to/WorkBuddy-darwin-x64.dmg
./workbuddy-ai-app/start.sh
```

Or use Make:

```bash
make build-app DMG=/path/to/WorkBuddy-darwin-x64.dmg
make run-app
```

`WorkBuddy.dmg` in the repository root is used when no DMG path is supplied.
The image is ignored by Git.

## Package

Generate the app first, then build the package for your distribution:

```bash
make deb
make rpm
make pacman
make appimage
```

On Arch/Manjaro:

```bash
make pacman PACKAGE_VERSION=5.3.11.2
sudo pacman -U dist/workbuddy-ai-5.3.11.2-1-x86_64.pkg.tar.zst
```

Native packages install the application in `/opt/workbuddy-ai`, create
`/usr/bin/workbuddy-ai`, and add a `workbuddy-ai.desktop` entry.

## Notes

- The current port supports the latest known WorkBuddy macOS x64 layout only.
- WorkBuddy expects `resources/app.asar.unpacked/cli/product.json`; do not move
  the CLI back into `app.asar`.
- The build uses `https://registry.npmmirror.com` for npm dependencies and
  `https://npmmirror.com/mirrors/electron/` for the Linux Electron runtime.
  Electron 37 headers use the official artifacts endpoint because the common
  domestic mirrors return 404 for them.
- If the application does not appear, run `./workbuddy-ai-app/start.sh
  --disable-gpu` and inspect `~/.workbuddy-ai/logs/startup/`.

## License and trademarks

The MIT license covers this repository's wrapper and packaging code only.
WorkBuddy AI, its services, names, and binaries belong to their respective
owners. Use of WorkBuddy remains subject to its applicable terms.
