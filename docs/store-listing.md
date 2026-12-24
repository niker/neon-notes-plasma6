# KDE Store listing — paste-ready fields

Store: https://store.kde.org (login with your KDE Identity account)
Category must be under **Plasma 6 Extensions** — that is the filter Plasma's
"Get New Widgets" provider sends (`Categories=Plasma 6 Extensions` in
`/usr/share/knsrcfiles/plasmoids.knsrc`).

| Field | Value |
| --- | --- |
| Name | Neon Notes |
| Category | Plasma 6 Extensions → Applets (Widgets) |
| Version | 1.0.2 |
| License | Apache-2.0 |
| File to upload | `dist/neon-notes-1.0.2.plasmoid` (zip, do not re-tar) |
| Screenshots | `docs/screenshots/*.png` (upload all, `amber-minimal.png` first) |
| Homepage / VCS | https://github.com/niker/neon-notes-plasma6 |
| Donations | your KDE Connect / PayPal link, optional |

## Short description (one line)

Markdown sticky notes with tabs, clickable to-dos and automatic git history,
styled as a dark neon terminal.

## Full description

Neon Notes puts Markdown scratchpads on your desktop: every tab is a plain
`.md` file, rendered with neon-terminal styling and editable in place — click
the text to edit raw Markdown, click away (or press Escape) to render again.

- Tabs for several files; the `+` tab opens or creates any Markdown file. Name
  a tab with a `> quote` heading on the first line, right-click a tab to rename
  it or remove it from the widget (the file itself is never deleted).
- Clickable to-dos: `- [ ] buy milk` / `- [x] ship it`. Toggling saves at once.
- Versioned by git: adding a file creates or adopts a git repository in its
  folder and commits it; changed text is committed every 5 minutes
  (configurable), push is opt-in. Nothing leaves your machine unless you
  enable it.
- Watches for external changes — edit the same file in your editor or sync it
  with git and the widget reloads instead of overwriting you.
- The eye tab makes the panel nearly transparent and shows nothing, so the
  widget can sit on the desktop as quiet furniture. Roll-up folds the note
  away to just the tab strip, optionally after an idle period.
- Themes: one dropdown restyles everything — eight built-ins from a flat
  Bare page and a paper Post-it to Amber CRT and Terminal Green. Save your own
  as plain YAML in `~/.config/neon-notes/themes`, export and import them,
  rename or remove them; built-ins are read-only, saving one makes a copy.
  Font, size and bold stay outside the theme so a theme never breaks your text.
- Fully configurable: font, size, text/accent colours, background colour and
  transparency, glow, scanlines, corner radius and border width, commit
  interval, auto-push, hide the eye tab, roll direction and idle auto roll-up.
- Live preview in the config dialog draws the widget exactly as it will look,
  including transparency, halo, scanlines, radius and the tab strip.

Requires a git binary in PATH (used for history) and KDE Plasma 6; tested on
Plasma 6.6. Pure QML/JS — the package contains no compiled binaries.

## Changelog for the version upload (1.0.2)

Only the first new tab of a Plasma session could be added: after adding one,
the *+* tab still opened the dialog and let you browse, but *Open* and *Create
new* silently did nothing until Plasma was restarted. The readme now leads with
the animated theme tour instead of a single screenshot.

### Previous version (1.0.1) — include this too if 1.0.2 is your first submission

Theme system: a Look dropdown with eight built-in themes (Neon Terminal, Bare,
Modern Flat, Post-it, Amber CRT, Amber Minimal, Terminal Green, High Contrast)
and your own themes as plain YAML in `~/.config/neon-notes/themes`, with
save/rename/remove/export/import — built-ins are read-only and saving one
writes a copy. New appearance keys for corner radius and border width, so a
theme can be a flat Post-it or a rounded CRT. The preview now renders the real
chrome (transparency, halo, scanlines, radius, border, tab strip) and scrolls,
so large fonts are no longer clipped. Rolled up, the strip no longer keeps the
last used tab highlighted. Fixed a config-page timer error that could repeat
in the log when a theme listing answered out of order.

## Store search keywords

markdown notes sticky todo checklist tasks terminal neon retro cyberpunk git
privacy journal scratchpad writing themes theme post-it dark mode minimal

## Screenshots for the store page

Upload in this order; the first one is the main thumbnail.

| File | Caption |
| --- | --- |
| `docs/screenshots/amber-minimal.png` | Amber Minimal theme |
| `docs/screenshots/neon-terminal.png` | Neon Terminal theme (default) |
| `docs/screenshots/post-it.png` | Post-it theme |
| `docs/screenshots/amber-crt.png` | Amber CRT theme |
| `docs/screenshots/terminal-green.png` | Terminal Green theme |
| `docs/screenshots/modern-flat.png` | Modern Flat theme |
| `docs/screenshots/privacy-mode.png` | Privacy mode (eye tab) |
| `docs/screenshots/rolled-up-bottom.png` | Rolled up, panel at the bottom |

`docs/neon-notes-themes.gif` (4 s per frame) is for GitHub only — the store
does not preview animated images.

