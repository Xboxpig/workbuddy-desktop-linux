# Contributing

This repository ports the current WorkBuddy AI macOS x64 DMG layout to Linux.
Keep changes focused on the supported build path described in [AGENTS.md](AGENTS.md).

- Do not commit DMGs, `workbuddy-ai-app/`, or `dist/` artifacts.
- Do not restore Codex/ChatGPT-specific launch, updater, webview, feature, or
  Nix behavior.
- When WorkBuddy changes upstream layout, remove obsolete workarounds instead
  of retaining compatibility branches for old layouts.
- Validate shell changes with `bash -n`, run `git diff --check`, and rebuild
  from an authorized DMG for any runtime-affecting change.

For package changes, build the applicable format and inspect its file list.
