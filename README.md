# Neon Notes

Markdown sticky notes with multiple tabs for the KDE Plasma desktop.

## Features

- Use any plain `.md` file as tab content and GIT repo for history and backups.
- Full markdown support with clickable `- [ ] todo items`
- Customizable fonts, colors and effects.
- Privacy tab that hides your notes.
- Rollup collapses the widget up or down to just a minimal tab selector.
- Auto-rollup after some time for privacy.
- Periodic GIT auto-commit/push.
- Watches and reloads external changes.

![Amber Minimal](docs/screenshot.png)

## Looks

![Theme tour](docs/neon-notes-themes.gif)

Eight built-in themes plus your own YAML themes, all switchable in
*Configure → Appearance*; font, size and bold stay yours.

| Amber Minimal | Neon Terminal |
| --- | --- |
| ![Amber Minimal](docs/screenshots/amber-minimal.png) | ![Neon Terminal](docs/screenshots/neon-terminal.png) |
| Post-it | Modern Flat |
| ![Post-it](docs/screenshots/post-it.png) | ![Modern Flat](docs/screenshots/modern-flat.png) |
| Amber CRT | Terminal Green |
| ![Amber CRT](docs/screenshots/amber-crt.png) | ![Terminal Green](docs/screenshots/terminal-green.png) |

The eye tab drops the panel to near-transparent privacy mode, and roll-up
collapses the whole note down to just the tab strip.

| Privacy mode | Rolled up |
| --- | --- |
| ![Privacy mode](docs/screenshots/privacy-mode.png) | ![Rolled up](docs/screenshots/rolled-up-bottom.png) |


## Requirements

KDE Plasma 6 (built and tested on 6.6) and `git` in `PATH`.

## Install

Grab `neon-notes-<version>.plasmoid` from the
[latest release](https://github.com/niker/neon-notes-plasma6/releases) and run:

```bash
kpackagetool6 -t Plasma/Applet -i neon-notes-1.0.0.plasmoid
```

Or without a terminal: right-click the desktop → **Add Widgets** →
**Add New Widget** → **Install from Local File…** and pick the downloaded file.

Then add it to the desktop: right-click the desktop → **Add Widgets** → search
for **Neon Notes** → drag it onto the desktop. The widget is a normal Plasma
applet, so it can also live in a panel or on a Plasma Mobile/desktop folder.

To update an installed copy, install the newer `.plasmoid` file the same way and
restart the shell (`systemctl --user restart plasma-plasmashell.service`) or log
out and back in. To remove it:
`kpackagetool6 -t Plasma/Applet -r eu.elite-force.neon-notes`.

## First run

The empty widget shows a `+`: click it, choose a folder, then either pick an
existing `.md` file or type a new name. If the folder is already a git
repository the file is committed into it; if it is not, the widget runs
`git init` there and commits the file. Nothing else in that folder is touched.

## Using it

| Action | How |
| --- | --- |
| Edit text | click in the note, type, then click outside / Escape to render |
| Toggle a to-do | click its checkbox |
| Switch file | click a tab; `◎` for the transparent empty view, `+` for another file |
| Rename or remove a tab | right-click the tab |
| Roll up / down | the ▾ / ▴ button at the end of the strip |
| Settings | right-click the widget → **Neon Notes** → *Configure…* |

Automatic commits are authored as `neon-notes <neon-notes@local>` unless you set
your own name and e-mail in the settings; they only run when the text actually
changed.

## Build it yourself

```bash
./package.sh          # -> dist/neon-notes-<version>.plasmoid
```

The repository also carries `install.sh`, a development helper that swaps the
widget straight into `~/.local/share/plasma/plasmoids/` and restarts the shell.

## License

Apache License 2.0 — see [LICENSE](LICENSE). What changed in each version is in
[CHANGELOG](CHANGELOG.md).
