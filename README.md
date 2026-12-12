# ToggleSleep

**English** | [日本語](README_ja.md) | [简体中文](README_zh.md) | [한국어](README_ko.md)

Keep your MacBook awake with the lid closed, then let it sleep again, with one click on the Dock.

ToggleSleep switches `sudo pmset -a disablesleep 1` / `0` without asking for your password.
The Dock icon's color shows the current state.

| Icon | State | Meaning |
| :---: | --- | --- |
| <img src="icon/icon-nosleep-on.png" width="48" alt="green"> | ON | Sleep is disabled. The Mac stays awake even with the lid closed (`disablesleep 1`). |
| <img src="icon/icon-nosleep-off.png" width="48" alt="gray"> | OFF | Normal sleep behavior (`disablesleep 0`). |
| <img src="icon/icon-nosleep-pending.png" width="48" alt="yellow"> | Pending | The setting is being changed. |
| <img src="icon/icon-nosleep-error.png" width="48" alt="red"> | Error | The setting could not be read or changed. An alert explains why. |

## Why

`caffeinate` and similar tools prevent idle sleep, but closing the lid still puts the Mac to sleep.
`pmset disablesleep 1` stops that too, but it needs `sudo`, so you end up typing your password
every time. ToggleSleep installs a sudoers rule that allows exactly those two commands and
nothing else (see [Security](#security)).

## Requirements

- macOS 12 Monterey or later (Apple Silicon or Intel)
- Xcode Command Line Tools: `xcode-select --install`
- An administrator account (to install the sudoers rule once)

## Install

```sh
git clone https://github.com/hiroki-abe-58/toggleSleep.git
cd toggleSleep
./scripts/install.sh
```

The script:

1. builds `ToggleSleep.app` from source (`scripts/build.sh`),
2. copies it to `/Applications`,
3. installs `/etc/sudoers.d/togglesleep` for your user only, after validating it with `visudo`,
4. checks that the rule works without a password.

Then open `/Applications/ToggleSleep.app` and choose **Options > Keep in Dock** from its Dock icon's
right-click menu.

## Usage

- **Click the Dock icon** to toggle. Launching the app also toggles.
- **Right-click the Dock icon** to see the current state as text.
- Keep the app running. It refreshes the icon every 10 seconds, so changes made elsewhere
  (for example `pmset` in a terminal) show up too. When the app is not running the icon is always
  gray and does not reflect the state.
- Quitting the app does **not** change the setting.

### Launch at login

Add ToggleSleep in **System Settings > General > Login Items**. To keep the state unchanged
at login (show it only, no toggle):

```sh
defaults write io.github.hiroki-abe-58.ToggleSleep ToggleOnLaunch -bool false
```

## Uninstall

```sh
./scripts/uninstall.sh
```

This sets `disablesleep 0` (normal sleep), removes the sudoers rule, the app and its preferences.

## Security

Making `sudo` passwordless is a hole by definition, so here is exactly how big it is.

**What is installed** (`/etc/sudoers.d/togglesleep`, owner `root:wheel`, mode `0440`):

```
<your user> ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

**What that allows, and what it does not**

- Only your user, only these two exact command lines. Because the rule lists the arguments,
  sudo requires them to match exactly: `pmset -a sleep 0`, extra arguments or any other command
  still ask for a password.
- `/usr/bin/pmset` lives on the read-only, SIP-protected system volume and cannot be replaced,
  even by root, while SIP is on.
- Running a `NOPASSWD` command does not create a sudo timestamp, so it cannot be used to run
  other `sudo` commands without a password afterwards.
- The app has no privileges of its own. It runs `/usr/bin/sudo -n` with fixed arguments, never
  goes through a shell, never asks for or stores your password, and has no network access.

These properties were checked on macOS 15 with sudo 1.9.13; see [SECURITY.md](SECURITY.md).

**Remaining risk**

Any program running as your user (including malware) can now disable or enable sleep without
a password. It gains nothing else: no root shell, no file access. The impact is on availability
and hardware:

- A Mac that does not sleep in a closed bag can **overheat** and drain its battery.
  Make sure the icon is gray before you put it away.
- A Mac that stays awake stays on the network. Require your password right after the display turns
  off (**System Settings > Lock Screen**).

If that trade-off is not acceptable on a shared or managed Mac, do not install it.

## How it works

| Action | Command |
| --- | --- |
| Read state | `/usr/bin/pmset -g` (the `SleepDisabled` line, no root needed) |
| Turn ON | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1` |
| Turn OFF | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0` |

Source: [`Sources/`](Sources) (Swift, AppKit, no dependencies).
Build without installing: `./scripts/build.sh` creates `build/ToggleSleep.app`.

## License

[MIT](LICENSE)
