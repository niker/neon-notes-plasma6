# Neon Notes — progress log

Live state of the build. `DESIGN.md` holds the design; this file holds what is
actually done, verified and pending. Source repo: this folder (git, branch main).

## Verified platform facts (probes in `probe/`, run with
`timeout 90 python3 probe/run.py <file>.qml` or `python3 probe/lint.py <files>`)

| Fact | Result |
|---|---|
| QML validator | no `qmllint`/`qml` binary; use `probe/lint.py` (PyQt6 `QQmlComponent.loadUrl`, reports syntax + unresolved types; resolves Plasma types too, so it is a real check) |
| Size hints on `PlasmoidItem` | `preferredWidth`/`preferredHeight` do **not** exist in 6.6 (neither bare nor as `Plasmoid.*`); use **`switchWidth` / `switchHeight`** (as org.kde.plasma.kupapplet does) |
| Attached `Plasmoid.*` API | resolves offscreen: `title`, `backgroundHints`, `status`, `configuration.<key>` all compile |
| JS in `contents/code/` | ES modules (`export`) are **rejected** ("Unexpected token `export`"); use `.pragma library` + classic functions and `import "code/x.js" as X` |
| `QtQuick.Dialogs` | available, `FileDialog` instantiates offscreen (no `org.kde.kfiledialog` module on this system) |
| File read | XHR `GET file:///…` works in plasmashell (`QML_XHR_ALLOW_FILE_READ=1` already set); fallback `/usr/bin/base64 < f` + `Qt.atob` |
| File write | exec engine pipeline `printf %s <b64> \| /usr/bin/base64 -d > 'path'` (no env var needed) |
| Git from QML | `P5.DataSource { engine: "executable" }` + `connectSource("<cmd> #neonN")`, results in `newData(source, data)` keys `stdout`, `stderr`, `exit code`; must `disconnectSource` after; always pass `-c user.name=… -c user.email=…` (niker has no git identity) |
| Programmatic add of a widget | Plasma 6.6 plasmashell exports only `/PlasmaShell`, `/org/kde/plasmashell` (Application/KDBusService) — **no** DBus "add applet"; user adds it from the Add Widgets dialog |
| Mono fonts present | JetBrains Mono, IBM Plex Mono, DM Mono, Hack, Ubuntu Mono, Ubuntu Sans Mono, DejaVu Sans Mono, Liberation Mono, Noto Sans Mono, Andale Mono, Nimbus Mono PS |

## Steps

- [x] **1 — skeleton**: `metadata.json`, `config/main.xml` (19 keys), `config/config.qml`,
  `ConfigAppearance.qml`, `ConfigBehaviour.qml`, `main.qml` (neon frame, glow, scanlines,
  header, empty-state body), `install.sh`. Lint clean, config keys cross-checked against
  main.xml, committed `f50d884`, installed to
  `/home/niker/.local/share/plasma/plasmoids/eu.elite-force.neon-notes` and plasmashell restarted
  (new pid ok). User has not added the widget yet.
- [ ] **2 — io**: `ui/Exec.qml`, `ui/FileStore.qml` (read/write + exists), editor pane,
  persist open files in `Plasmoid.configuration.files`.
- [ ] **3 — markdown**: `code/neonmd.js` renderer (headings, lists, bold/italic/code,
  quotes, links) with clickable `- [ ]` / `- [x]`, edit ⇄ render toggle.
- [ ] **4 — tabs**: `ui/TabBar.qml`: eye/zen tab (raises transparency, empty pane), file
  tabs labelled from first-line `> heading` else filename, trailing `+` tab, right-click →
  rename / close (confirm, never delete), remember `activeTab`.
- [ ] **5 — git + watch**: `ui/GitCtl.qml` (init -b main / add / commit / push / status),
  bootstrap rules on add-file, 1 s content poll, auto-commit every
  `commitIntervalMinutes` when changed, optional auto-push, status line.
- [ ] **6 — polish**: caret/selection colours, hover states, keyboard (Ctrl+S, Tab),
  compact representation, first-run hint.

## How to install / reload

```
./install.sh            # rsync src -> ~/.local/share/plasma/plasmoids/eu.elite-force.neon-notes
                        # atomic swap, chown niker, then restart plasmashell (desktop flashes)
./install.sh --no-restart --dry-run
```

## Verified facts added during steps 2-3

- `Qt.btoa`/`Qt.atob` are UTF-8 based: `Qt.btoa("héllo") == "aMOpbGxv"`, and
  `printf %s <b64> | base64 -d > file` writes correct UTF-8 (checked with `od -An -tx1`).
- XHR GET on `file://` **without** `QML_XHR_ALLOW_FILE_READ` never calls any
  callback (not even onerror) - it hangs silently. FileStore therefore has a
  350 ms guard timer that switches a pending read to the data engine.
- With the env var set, XHR GET returns status 200 and the full text (probed).
- QML parser rejects the identifier `byte` ("Expected token `identifier'");
  PlasmaComponents3.TextArea has no `lineHeight`, QtQuick.Text has no
  `textInteractionFlags` (linkActivated works without it), and rich `Text`
  plain text is the attached property `Text.plainText(item)`, not `item.plainText`.
- markdown converter probes green: 3 todos found, nth toggle both directions,
  nested list indent, rename/rewrite/strip of the "> label" first line.

## step 4 + 5: tabs, add dialog, git bootstrap, autosave commits (DONE)

- main.qml rewritten: TabBar in the header, per-tab labels from the "> heading"
  line (live for the visible file, re-read every 10s for the others), zen/eye tab
  fades the panel to zenOpacity and shows an empty pane, "+" tab and the empty
  state both open AddFileSheet, in-panel rename and close-confirm overlays
  (close never deletes), last tab remembered in Plasmoid.configuration.activeTab.
- add flow: mkdir -p -> seed "> name\n\n- [ ] first task\n" for new files ->
  git.adopt(); existing files go straight to git.adopt().
- autosave commits: repeating timer every commitIntervalMinutes, commits only if
  something was written since the last flush, one commit per folder, optional
  autoPush (default off). Manual writes from rename/seed also mark it dirty.
- runtime smoke test probe/probe_step4.qml (offscreen): read -> adopt -> git log
  verified, repo created in /tmp/neonstep4 with the neon-notes author identity.
- fix: Plasma ScrollView has no `viewport` member (TypeError) and the QQC2
  attached `ScrollView.viewport` name is not in scope through the PC3 alias;
  content width now comes from ScrollView.availableWidth.
- all qml lint clean.
