# MoleBar

A lightweight macOS menu bar companion for [Mole](https://mole.fit) (`mo`), giving you one-click access to all Mole tools, live native system health metrics, and recent cleanup history.

## Features

- **Menu Bar Quick Access**: Launch `Clean`, `Uninstall`, `Optimize`, `Analyze`, `Purge`, `Installers`, `Slim Apps`, `Status`, `Main Menu`, `History`, `Analyze /Volumes`, Whitelists, Touch ID setup, and Mole updates directly from the menu bar.
- **Dry-Run Preview Shortcut**: Hold `⌥ Option` before clicking any supported tool (or click its eye icon) to run with `--dry-run`.
- **Live System Health**: Displays Disk Free, Memory usage, and CPU usage natively, with optional menu bar text readout (`Icon`, `Disk`, or `CPU/RAM`).
- **Recent History**: Shows your latest Mole cleanup sessions via `mo history --json`.
- **Terminal Selection**: Supports Terminal, iTerm, Ghostty, Warp, kitty, WezTerm, and Alacritty without Automation/AppleEvents permission prompts.

## Build & Run

Run tests:

```bash
swift test
```

Build `build/MoleBar.app`:

```bash
./scripts/build_app.sh
open build/MoleBar.app
```

Install into `/Applications` and launch:

```bash
./scripts/install.sh
```
