# Changelog

## 1.0.2 — 2026-12-24

A small maintenance release: the *+* tab stopped working after the
first tab of a session.

- **Fixed**: only the first new tab of a Plasma session could be added. The
  dialog still opened and let you browse, but *Open* and *Create new*
  silently did nothing until Plasma was restarted.
- Docs: the readme now leads with the animated theme tour instead of a
  single screenshot.

## 1.0.1 — 2026-12-12

Themes, a preview you can trust, and a calmer rolled-up strip.

- **Theme dropdown** in *Configure → Appearance*: one pick restyles colour,
  background opacity, privacy-mode opacity, bloom, text glow, scanlines,
  corner radius and border width. Font, size and bold are deliberately not
  part of a theme.
- **Eight built-in themes**: Neon Terminal, Bare, Modern Flat, Post-it,
  Amber CRT, Amber Minimal, Terminal Green, High Contrast. Built-ins are
  read-only; saving while one is selected writes `Theme name (copy)`.
- **User themes** are plain YAML in `~/.config/neon-notes/themes`, with
  Save / Rename / Remove / Export / Import. Rename refuses a built-in name;
  removing a theme never touches your Markdown files.
- **New appearance keys** `frameRadius` and `borderWidth` (so a theme can be a
  flat sticky note or a rounded CRT) and `themeName`.
- **Preview rebuilt** to draw the real widget: tab strip with the neon
  underline, radius, border, background colour and transparency, halo bloom,
  scanlines, heading and to-do lines — scrollable, so large fonts are not
  clipped.
- **Fixed**: rolled up, the last used tab no longer stays highlighted.
- **Fixed**: a config-page timer error that repeated in the log when a theme
  listing answered out of order.

## 1.0.0 — 2026-12-11

First release.

- Markdown tabs on the desktop: each tab is a plain `.md` file, rendered in a
  neon terminal style and editable in place.
- Clickable to-dos (`- [ ]` / `- [x]`), inline Markdown formatting, a `>`
  heading on the first line names the tab.
- `+` opens or creates any Markdown file; adding one creates or adopts a git
  repository in its folder and commits it. Right-click a tab to rename it or
  remove it from the widget — the file is never deleted.
- Local git versioning: changed text is committed on a five-minute timer
  (configurable), auto-push is off by default, offline by design.
- Watches for external changes and reloads instead of overwriting.
- Privacy (eye) tab, roll-up to just the tab strip, optional idle auto
  roll-up, remembers the last viewed tab.
- Appearance: font, size, bold, text/accent/background colours, background and
  privacy opacity, bloom, text glow, scanlines.
