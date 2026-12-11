# Neon Notes — Plasma 6 desktop widget (prototype)

Sticky-note style markdown scratchpad for the desktop, styled as a dark neon
terminal, backed by plain `.md` files versioned with a local git repo.

## Environment facts that shape the design

Verified on this host (Plasma 6.6.7 / Qt 6.10.2, plasmashell running as `niker`):

| Need | Mechanism | Verified |
|---|---|---|
| Read a file | `XMLHttpRequest` GET `file://…` — needs `QML_XHR_ALLOW_FILE_READ=1`, **already set** in the plasmashell environment. Status 200 + correct UTF-8; missing file → status 0. | yes |
| Read fallback | exec engine `/usr/bin/base64 <file>` + `Qt.atob` — works with no env var at all. | yes |
| Write a file | exec engine: `sh -c 'printf %s <b64> \| base64 -d > <file>'`. No env var needed, UTF-8 and multi-line safe. | yes |
| Write (alt) | XHR PUT works only with `QML_XHR_ALLOW_FILE_WRITE=1` (not set for plasmashell). Kept as an option, not a dependency. | yes |
| Run git | `org.kde.plasma.plasma5support` `DataSource { engine: "executable" }` + `connectSource("<shell command line>")`, results in the `newData(source, data)` signal with keys `stdout`, `stderr`, `exit code`, `exit status`. Runs as the session user. | yes |
| Watch a file | Poll content every 1 s and compare (mtime APIs are unreliable for this). Cheap for note-sized files, also catches `git checkout`. | decided |

Gotchas found while probing (`probe/`):
- `DataSource` has **no** `dataUpdated` handler and `data` is a property, not a function. Use the `newData(source, data)` signal.
- The exec engine keys sources by their exact command string and refuses to re-run a source that is still registered ("already running"). Every command therefore gets a unique shell comment suffix `#neonN` and is disconnected right after it reports.
- `Service.startOperationCall` / `operationNames` are not usable from QML here — the `connectSource` path is the working one.
- No global git identity is configured for `niker`, so every git call carries `-c user.name=… -c user.email=…`.
- QML: function names must start lowercase; a runtime error aborts the rest of the current JS function.

**Architecture: pure QML.** No C++ plugin, no apt install, no plasmashell env change.
Everything (file IO + git) goes through the executable data engine and XHR.

## Package layout

```
src/metadata.json                       Plasma/Applet, id eu.elite-force.neon-notes
src/contents/config/main.xml            kcfg entries (see below)
src/contents/config/config.qml          two config categories: Appearance, Behaviour
src/contents/ui/main.qml                root: neon frame, tab bar, stack, dialogs
src/contents/ui/NoteView.qml            one file: rendered view <-> editor
src/contents/ui/TabBar.qml              zen(eye) tab | file tabs | "+" tab
src/contents/ui/AddFileSheet.qml        folder picker + existing/new file name
src/contents/ui/ConfigAppearance.qml    font, size, colours, transparency
src/contents/ui/ConfigBehaviour.qml     auto-commit, interval, push, zen tab toggle
src/contents/code/neon.js               markdown -> blocks, tab labels, path utils
src/contents/code/io.js                 read/write (XHR + exec fallback), base64
src/contents/ui/Runner.qml              reusable exec-engine command runner
```

## Behaviour contract

- **First run:** no tabs → show empty state with a big `+`; clicking it opens the add sheet.
- **Add sheet:** pick a folder (folder list model) and either select an existing `.md`
  file or type a new name. Then git bootstrap:
  - folder is inside a git work tree → `git add <file>`; if the file was modified, commit the change.
  - folder is not a repo → `git init -b main`, add the file, initial commit.
- **Editing:** typing saves the file immediately (debounced ~400 ms so we do not write on every keystroke burst). A dirty flag drives the auto-commit timer.
- **Auto-commit:** every `commitIntervalMinutes` (default 5) only if content changed since the last commit. Message: `neon: <basename> HH:MM`. Auto-push default off, runs after commit when enabled.
- **External change:** poll each open file every second. If the on-disk text differs from what we hold and the user is not mid-edit, reload; if the user *is* editing, keep the buffer and mark it dirty (last write wins = the widget).
- **Tabs:** tab 1 = zen/eye (raises transparency, empty pane). Last tab = `+`. Label = first line `> heading` if present, else file name without extension. Remember the last selected tab in config; restore on load (fall back to first real tab when the zen tab is hidden).
- **Tab right-click:** `Rename…` (writes/updates the `> heading` first line, never touches the file name) and `Close` with a confirmation dialog — closing only removes the tab, the file stays on disk.

## Configuration surface

| Key | Type | Default | Meaning |
|---|---|---|---|
| `files` | String (JSON array) | `[]` | open files, tab order |
| `activeTab` | Int | `0` | selected tab index (`0` = zen when visible) |
| `hideZenTab` | Bool | `false` | "hide tab transparency": removes the eye tab |
| `fontFamily` | String | `JetBrains Mono` | editor font |
| `fontSize` | Int | `11` | pt |
| `textColor` | String | `#8FF7D4` | body text |
| `accentColor` | String | `#39E6C8` | neon accents, checkboxes, active tab |
| `bgColor` | String | `#060A0F` | panel background |
| `bgOpacity` | Double | `0.72` | normal transparency |
| `zenOpacity` | Double | `0.18` | transparency while the eye tab is active |
| `autoCommit` | Bool | `true` | periodic git commit |
| `commitIntervalMinutes` | Int | `5` | interval |
| `autoPush` | Bool | `false` | push after commit |
| `gitUserName` / `gitUserEmail` | String | `neon-notes` / `neon-notes@local` | identity, used with `-c` so a missing global config cannot break commits |

## Visual language

Near-black translucent panel (`bgColor` @ `bgOpacity`) with a 1 px neon border and a
soft outer glow, square corners (terminal, not paper). Header strip: tab labels in
uppercase monospace with letter spacing, active tab underlined in accent + faint glow.
Body text in the configured mono font, accent-coloured `>`/`-` markers, `#` headings
brighter and wider-spaced, `[ ]` drawn as a neon square, `[x]` filled with a check and
the item text dimmed/struck-through. Faint scanline gradient overlay at low opacity for
the CRT feel; never obscures text. Contrast first: body colour stays light on dark.

## Roadmap (each step committed to this repo)

1. skeleton: metadata, config stub, neon frame — installs and loads in plasmashell
2. IO layer + Runner + editor view + add-file sheet
3. markdown renderer with clickable todos, edit/render toggle
4. tab bar: zen tab, file tabs, `+`, rename/close context menu, remember selection
5. git bootstrap/commit/push + 1 s content watcher + auto-commit timer
6. config pages + styling polish

## Known risks / open questions

- Exec-engine writes spawn a short-lived process per save; fine for notes, but a very
  large paste could feel laggy — mitigate by debouncing writes.
- Command line length: base64 of the file goes through `sh -c`; ARG_MAX is ~2 MB, so
  only pathological files (>1 MB) would hit it.
- The eye tab "raise transparency" only affects the widget itself (Plasma draws the
  desktop behind it); it does not dim other windows.
- Push needs a remote; if none exists, report it in the status line instead of failing silently.
