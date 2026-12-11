# Neon Notes

A Plasma 6 desktop widget for fast markdown notes and to-do lists, styled as a
dark, semi-transparent neon terminal.

Inspired by the classic sticky-notes plasmoid, but built around plain `.md`
files that are versioned with a local git repository.

## Features

- **Plain files, no database** — the widget edits markdown files you choose;
  anything else can keep editing them too.
- **Automatic git versioning** — when you add a file the widget adopts its
  folder: `git init` if needed, then `git add`/`commit`. Edits are saved
  immediately and committed on an interval (default 5 min) only when the
  content actually changed. Optional auto-push, disabled by default.
- **Tabs per file** — a minimal top bar switches between notes. A tab is named
  from the first line of the file if it is a markdown quote heading
  (`> Work`), otherwise from the file name. Right-click a tab to rename or
  close it (closing never deletes the file).
- **Live markdown rendering** — headings, emphasis, code, blockquotes, tables,
  lists and clickable checkboxes (`- [ ]` / `- [x]`).
- **Zen tab** — the first tab holds an eye icon: it blanks the pane and raises
  transparency so the widget recedes into the desktop.
- **Roll-up** — collapse the widget down to just its tab bar, rolled to the top
  or bottom, animated; the space it occupies stays reserved.
- **Configurable** — font family and size, text/accent/glow colours, background,
  transparency, scanlines, glow strength, commit interval, auto-push, zen tab
  visibility.

## Install

```sh
./install.sh
```

This syncs `src/` into `~/.local/share/plasma/plasmoids/eu.elite-force.neon-notes`
(keeping a timestamped tarball in `backup/`) and restarts `plasmashell` for the
current desktop user. Then: right-click the desktop → *Edit Desktop…* →
*Add Widgets…* → **Neon Notes**.

## Requirements

- KDE Plasma 6 (`org.kde.plasma.plasma5support` for the `executable` data
  engine, which is how all file and git I/O happens — no compiled helper).
- `git`, `base64`, `stat`, `mkdir` on `PATH`.

## Layout

```
src/                      the plasmoid package (installed verbatim)
  contents/ui/main.qml     root: tabs, state, timers, git wiring
  contents/ui/TabBar.qml   tab strip incl. zen and "+" tabs
  contents/ui/NoteView.qml editor + rendered view, todo toggling
  contents/ui/FileStore.qml read/write/poll through the exec engine
  contents/ui/GitCtl.qml   init / add / commit / push
  contents/code/neonmd.js  markdown -> rich text + heading-label helpers
  contents/config/         config schema and configuration pages
probe/                    offscreen QML probes used during development
```

## Development

`probe/run.py` loads a QML file in `QT_QPA_PLATFORM=offscreen` with the system
PyQt6 bindings, which is how the I/O and git layers are tested without a live
session. `probe/lint.py` runs `qmllint`-style checks over the sources.

## License

Apache License 2.0 — see [LICENSE](LICENSE).
