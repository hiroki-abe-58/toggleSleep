# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## 1.1.0 - 2026-12-19

The sudoers rule is unchanged: everything below works with the same two `pmset` commands.

### Added

- **Timer.** "Turn On For" in the Dock menu (30 minutes to 8 hours) turns sleep prevention off
  again by itself. The time left is shown as a badge on the Dock icon, and a running timer
  survives a restart of the app.
- **Safeguards.** While it is on, sleep prevention is turned off when the Mac runs on battery
  and the charge falls to a limit (20% by default), or when macOS reports that the Mac is
  running hot. A notification and the Dock menu say when and why. Both can be changed or
  disabled from the Dock menu.
- **Dock menu.** Explicit "Turn On" and "Turn Off", the safeguard settings, "Toggle on Launch",
  "Launch at Login" (macOS 13 or later) and "About ToggleSleep".
- **`togglesleep` command**, linked into `/usr/local/bin` by `scripts/install.sh`:
  `status`, `on [--for <time>]`, `off`, `toggle` and `run -- <command>`, which keeps the Mac
  awake while a command runs and then restores the previous state.
- Japanese, Simplified Chinese and Korean translations of the app.
- Unit tests (`scripts/test.sh`) and CI.

### Changed

- The project is now a Swift package with three targets; `scripts/build.sh` builds it with
  `swift build`.
- `scripts/uninstall.sh` also removes the `togglesleep` link.

## 1.0.0 - 2026-12-13

- First release: toggle `pmset -a disablesleep` with a click on the Dock icon, with the state
  shown as the icon's color.
