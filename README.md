# ToggleSleep

[![CI](https://github.com/hiroki-abe-58/toggleSleep/actions/workflows/ci.yml/badge.svg)](https://github.com/hiroki-abe-58/toggleSleep/actions/workflows/ci.yml)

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

While a timer is running, a badge on the icon shows the time left as hours:minutes.

## Why

`caffeinate` and similar tools prevent idle sleep, but closing the lid still puts the Mac to sleep.
`pmset disablesleep 1` stops that too, but it needs `sudo`, so you end up typing your password
every time. ToggleSleep installs a sudoers rule that allows exactly those two commands and
nothing else (see [Security](#security)).

A Mac that never sleeps is also a Mac that can cook in a bag, so ToggleSleep can turn itself
off again: after a set time, on low battery, or when the Mac runs hot (see [Safeguards](#safeguards)).

## Requirements

- macOS 12 Monterey or later (Apple Silicon or Intel)
- Swift 6 to build it: Xcode 16 or later, or just its Command Line Tools (`xcode-select --install`)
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
4. links the `togglesleep` command into `/usr/local/bin`,
5. checks that the rule works without a password.

Then open `/Applications/ToggleSleep.app` and choose **Options > Keep in Dock** from its Dock icon's
right-click menu.

To update, pull and run `./scripts/install.sh` again.

## Usage

- **Click the Dock icon** to toggle. Launching the app also toggles.
- **Right-click the Dock icon** for the current state and the [menu](#dock-menu).
- Keep the app running. It reads the setting again every 10 seconds, so changes made elsewhere
  (`pmset` in a terminal, the `togglesleep` command) show up too. That is also when the timer
  and the safeguards act. When the app is not running the icon is always gray and nothing
  watches over the setting.
- Quitting the app does **not** change the setting.

### Dock menu

| Item | What it does |
| --- | --- |
| **Turn On** / **Turn Off** | Sets the state explicitly. A click on the icon flips whatever the state is. |
| **Turn On For** | 30 minutes to 8 hours, then off again by itself. |
| **Turn Off on Low Battery** | Never, or at 10%, 20% (default), 30% or 50%. |
| **Turn Off When Overheating** | On by default. |
| **Toggle on Launch** | Whether starting the app toggles (default) or only shows the state. |
| **Launch at Login** | macOS 13 or later. |
| **About ToggleSleep** | Shows the version. |

The app speaks English, Japanese, Simplified Chinese and Korean, following your system language.

### Safeguards

While sleep prevention is on, ToggleSleep turns it off again when

- the timer set with **Turn On For** or `togglesleep on --for` runs out,
- the Mac runs on battery and the charge falls to the limit (20% by default), or
- macOS reports that the Mac is running hot (thermal state "serious" or "critical").

A notification tells you so, and the Dock menu keeps showing when and why until you turn it on
again. While the battery or the heat condition holds, turning on is refused with the reason.

Things to know:

- The safeguards only work while ToggleSleep.app is running. It checks every 10 seconds.
- A running timer is stored in the preferences, so it survives a restart of the app. Remember
  that launching toggles unless **Toggle on Launch** is unchecked.
- A long, heavy job can make the Mac hot enough to trip the overheating safeguard, and the Mac
  then sleeps in the middle of it if the lid is closed. Uncheck **Turn Off When Overheating**
  if you would rather keep going.

### Command line

```sh
togglesleep status              # "on", "on until 15:30" or "off"
togglesleep on                  # same as Turn On
togglesleep on --for 1h30m      # with a timer: 45m, 2h, 1h30m, 90s
togglesleep off
togglesleep toggle
togglesleep run -- python train.py   # on while the command runs, then back to the previous state
```

- `run` exits with the command's exit status. Ctrl-C reaches the command, and the previous
  state is restored once it has stopped.
- `on`, `toggle` and `run` start ToggleSleep.app in the background if it is not running,
  because the app is what enforces the timer and the safeguards. `on --for` refuses to work
  without it.
- The safeguards apply here too: `on` fails with the reason while one of them would turn it
  straight off again.

### Launch at login

Check **Launch at Login** in the Dock menu. Launching toggles by default, so uncheck
**Toggle on Launch** as well if login should only show the current state.

On macOS 12, add ToggleSleep under **System Preferences > Users & Groups > Login Items** instead.

## Uninstall

```sh
./scripts/uninstall.sh
```

This sets `disablesleep 0` (normal sleep), then removes the sudoers rule, the `togglesleep` link,
the app and its preferences. If **Launch at Login** was on, also remove ToggleSleep under
**System Settings > General > Login Items**.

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
- The app and the `togglesleep` command have no privileges of their own. They run
  `/usr/bin/sudo -n` with fixed arguments, never go through a shell, never ask for or store
  your password, and have no network access.
- The timer, the safeguards and the command line all work with these same two commands.

These properties were checked on macOS 15 with sudo 1.9.13; see [SECURITY.md](SECURITY.md).

**Remaining risk**

Any program running as your user (including malware) can now disable or enable sleep without
a password. It gains nothing else: no root shell, no file access. The impact is on availability
and hardware:

- A Mac that does not sleep in a closed bag can **overheat** and drain its battery.
  Make sure the icon is gray before you put it away. The safeguards reduce this risk, but they
  are a safety net and not a guarantee: they need the app to be running, and any program running
  as you can change them.
- A Mac that stays awake stays on the network. Require your password right after the display turns
  off (**System Settings > Lock Screen**).

If that trade-off is not acceptable on a shared or managed Mac, do not install it.

## FAQ

**The icon is red, or an alert says "a password is required".**
The sudoers rule is missing or does not match this version. Run `./scripts/install.sh` again;
it tests the rule at the end.

**It turned itself off.**
Right-click the Dock icon: the menu says when and why. The limits are in the same menu.

**No notification appeared.**
Allow notifications for ToggleSleep in **System Settings > Notifications**. The Dock menu shows
the reason either way.

**Does the display stay on too?**
No. `disablesleep` keeps the system awake; the display still turns off on its own schedule and
when the lid is closed.

**`togglesleep: command not found`**
Run `./scripts/install.sh` again (the command arrived in 1.1.0), and check that `/usr/local/bin`
is in your `PATH`.

**Can I download a prebuilt app?**
No. Build it from source, so you can read what you run.

## How it works

| Action | Command |
| --- | --- |
| Read state | `/usr/bin/pmset -g` (the `SleepDisabled` line, no root needed) |
| Turn ON | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1` |
| Turn OFF | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0` |

The settings and the running timer live in the app's preferences
(`defaults read io.github.hiroki-abe-58.ToggleSleep`), which is how the app and the command share them.

Source: [`Sources/`](Sources) (Swift, AppKit, no dependencies).

```sh
./scripts/test.sh     # run the unit tests
./scripts/build.sh    # build build/ToggleSleep.app without installing
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the layout and guidelines, and
[CHANGELOG.md](CHANGELOG.md) for what changed.

## License

[MIT](LICENSE)
