# Security

## Reporting a vulnerability

Please use GitHub's [private vulnerability reporting](https://github.com/hiroki-abe-58/toggleSleep/security/advisories/new)
instead of a public issue.

## Threat model

ToggleSleep trades one password prompt for a narrowly scoped `NOPASSWD` sudoers rule.

### Assets and trust boundaries

| Component | Runs as | Notes |
| --- | --- | --- |
| `ToggleSleep.app` | your user | No entitlements, no network. Input: Dock clicks, its Dock menu, and its preferences. |
| `togglesleep` | your user | The command-line tool inside the app bundle, linked from `/usr/local/bin`. No network. `run` starts the command you give it, as you. |
| `~/Library/Preferences/io.github.hiroki-abe-58.ToggleSleep.plist` | your user | Safeguard settings and the running timer, shared by the app and the tool. |
| `/usr/bin/sudo` | root (setuid) | Enforces the rule below. |
| `/usr/bin/pmset` | root (via sudo) | On the sealed, SIP-protected system volume. |
| `/etc/sudoers.d/togglesleep` | `root:wheel 0440` | Written by `scripts/install.sh` after `visudo -c`. |

The rule:

```
<user> ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

### Design decisions

- **Exact arguments, no wildcards.** sudoers matches listed arguments exactly. A rule such as
  `NOPASSWD: /usr/bin/pmset` (no arguments) would allow every `pmset` option, including
  schedules and power settings, and is deliberately avoided.
- **Absolute path.** sudo matches the resolved path, so a `pmset` earlier in `PATH` does not match.
- **One user, not `%admin`.** Other accounts are unaffected.
- **Validated before activation.** The file is checked with `visudo -cf`, installed with
  `install -m 0440 -o root -g wheel`, and the full configuration is checked with `visudo -c`;
  the file is removed again if that fails.
- **File name without `.`.** sudo silently ignores files in `sudoers.d` whose name contains a `.`,
  which would make the install look successful while doing nothing.
- **No shell.** The app and the tool start `sudo` through `Process` with a fixed argument array;
  nothing is interpolated.
- **`sudo -n`.** Neither ever prompts for or handles a password. If the rule is missing, sudo fails
  and an error is shown.
- **Same rule for every feature.** The timer, the safeguards and `togglesleep` only ever run the two
  commands above. Nothing they read (preferences, command-line arguments) ends up in a command
  that runs as root.
- **Safeguards are a safety net, not a boundary.** Turning sleep prevention off on a timer, on low
  battery or when the Mac runs hot is done by the app, as you, while it is running. Any process
  running as you can change the limits or quit the app, just as it can run the two commands itself.

### Verification

Run as the user the rule was installed for:

```sh
sudo -k
sudo -n /usr/bin/pmset -a disablesleep 0       # allowed, no password
sudo -n /usr/bin/true                          # "a password is required": no timestamp was created
sudo -n /usr/bin/pmset -a sleep 0              # "a password is required": other options denied
sudo -n /usr/bin/pmset -a disablesleep 0 -g    # "a password is required": extra arguments denied
```

These results were observed on macOS 15.6 (SIP enabled) with sudo 1.9.13p2.

### Residual risk

Any process running as the user can toggle sleep prevention without a password. It cannot gain
code execution as root or read protected data through this rule. The realistic impact is:

- **Physical/availability:** a Mac kept awake in a closed bag can overheat and drain its battery.
  The safeguards lower the odds; they do not remove the risk.
- **Exposure:** an awake Mac stays reachable on the network. Use an immediate screen lock.
- **`/usr/local/bin/togglesleep`** is a root-owned link to a file inside `/Applications/ToggleSleep.app`,
  which your user can modify. That is the same trust as the app itself: it runs as whoever starts it.
  Do not run it with `sudo`.

### Out of scope

- A privileged helper (`SMAppService` daemon + XPC) would avoid sudoers but requires a Developer ID
  signature and notarization. Contributions are welcome if they keep the same narrow scope.
- Prebuilt binaries are not distributed: build from source so you can read what you run.
