# Contributing

Bug reports, translations and pull requests are welcome. For a security problem, use
[private vulnerability reporting](https://github.com/hiroki-abe-58/toggleSleep/security/advisories/new)
instead of an issue (see [SECURITY.md](SECURITY.md)).

## Setup

You need Swift 6: Xcode 16 or later, or just its Command Line Tools (`xcode-select --install`).
There are no dependencies to install.

```sh
./scripts/test.sh     # unit tests; extra arguments go to `swift test`
./scripts/build.sh    # builds build/ToggleSleep.app, with the togglesleep command inside
```

To try a build without installing it, the sudoers rule from `scripts/install.sh` must be in
place. Remember that this is the real setting: **launching the app toggles it**, and turning
it off with the lid closed puts the Mac to sleep. This starts the build without toggling:

```sh
build/ToggleSleep.app/Contents/MacOS/ToggleSleep -ToggleOnLaunch NO
```

Run it this way rather than with `open`: if an installed copy is already running, `open`
only activates that copy, which counts as a click on its Dock icon.

CI runs the tests, the build and `shellcheck scripts/*.sh` on every pull request.

## Layout

| Path | What lives there |
| --- | --- |
| `Sources/ToggleSleepCore` | The rules: reading and writing the setting through `pmset`, the timer, the safeguards, the preferences. No UI. |
| `Sources/ToggleSleep` | The Dock app: icon, badge, menu, alerts, notifications. |
| `Sources/ToggleSleepCLI` | The `togglesleep` command. |
| `Resources/*.lproj` | The app's text, one folder per language. |
| `Tests/ToggleSleepTests` | Unit tests for all of the above. |
| `scripts/` | Build, test, install, uninstall. |

Rules that decide when sleep prevention goes on or off belong in `ToggleSleepCore`, where the
app and the command share them and where they can be tested with a fake setting
(see `SleepControllerTests`).

## Guidelines

- **Do not widen the sudoers rule.** It allows exactly `/usr/bin/pmset -a disablesleep 0` and
  `... 1`. A feature that needs anything else needs a discussion in an issue first. The command
  lines in `SleepPrevention.swift` and the rule in `scripts/install.sh` must stay identical.
- Keep it dependency-free, and add tests for new rules.
- Text shown to the user goes through `L10n.swift` and into **every** `Localizable.strings`.
  The tests fail if a language misses a key or changes a placeholder. If you cannot translate
  a string, say so in the pull request rather than leaving it out.
- User-visible changes get a line in [CHANGELOG.md](CHANGELOG.md) and, where it applies, in all
  four READMEs.
- Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/)
  (`feat:`, `fix:`, `docs:`, ...).

## Adding a language

1. Copy `Resources/en.lproj` to `Resources/<code>.lproj` (the code as macOS spells it, e.g. `fr`,
   `pt-BR`) and translate the values in `Localizable.strings`. Keep the keys and the `%…`
   placeholders; their order may change.
2. Add the language to the list in `L10nTests.shipsTheDocumentedLanguages`.
3. Run `./scripts/test.sh`.
