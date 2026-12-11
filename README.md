# Neon Notes

Markdown sticky notes for the KDE Plasma desktop, styled as a dark neon
terminal. Each tab is a plain `.md` file on disk, and every tab's folder is
kept under git by the widget itself — so a note you scribbled at 2 am can be
diffed, rolled back, or pushed to a remote later.

![Neon Notes in action](docs/screenshot.png)

## What it does

- **Markdown notes with live formatting** — headings, bold/italic, code, links,
  tables and lists are rendered; click anywhere in the text to edit it as raw
  Markdown, click outside (or press Escape) to render again.
- **Clickable to-dos** — `- [ ] buy milk` / `- [x] ship it`; clicking the box
  toggles it and saves.
- **Tabs for several files** — the `+` tab opens or creates a Markdown file in
  any folder. A tab is named after the file, or after its first line if that
  line is a `> quote` heading. Right-click a tab to rename it or remove it from
  the widget (the file itself is never deleted).
- **The eye tab** — the first tab, `◎`, makes the panel nearly transparent and
  shows nothing, so the widget can sit on the desktop as quiet furniture.
- **Roll-up** — the ▾ button folds the note away and leaves only the tab strip;
  it can also fold itself away after a configurable idle period.
- **Versioned by git** — when you add a file the widget creates or adopts a git
  repository in that folder, commits the file, then commits changed text every
  5 minutes (configurable). Push is opt-in.
- **Watches for external changes** — edit the same file in your editor or sync
  it with git and the widget reloads it instead of overwriting you.
- **Per-widget settings** — font, size, bold, text/accent colours, background
  colour and transparency, glow, scanlines, commit interval, auto-push, hide
  the eye tab, roll-up direction and idle auto roll-up.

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

Apache License 2.0 — see [LICENSE](LICENSE).
