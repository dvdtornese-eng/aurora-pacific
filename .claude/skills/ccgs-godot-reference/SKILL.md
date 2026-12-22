---
name: ccgs-godot-reference
description: "Looks up Godot version changes, deprecated APIs and new features; use before writing or reviewing GDScript or settings that may differ between Godot 4 versions."
---

# Godot version reference

> Project rules win: CLAUDE.md, .claude/REGOLE-AGENTI.md and the fixed agents come first; do not stop to ask for confirmations already given.

Look here **before writing or reviewing Godot API calls** that may have changed after your training data.

**Coverage: the files in `references/` go up to Godot 4.7.2** (docs checked October 2026). **They do not cover 4.8**,
the version this project targets. Official docs always win over these files.

## How to look something up

1. `references/VERSION.md` — release timeline and risk per version.
2. `references/breaking-changes.md` (4.2 → 4.7) and `references/deprecated-apis.md`.
3. `references/current-best-practices.md` and `references/modules/<area>.md` (animation, audio, input, navigation,
   networking, physics, rendering, ui). Grep first, read only the section needed.
4. For 4.8, or anything not found: the official docs, https://docs.godotengine.org/en/stable/ (class reference), and the
   4.7 → 4.8 guide: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.8.html
5. Still unsure: test in the installed engine, or mark `[DA VERIFICARE]`.

## 4.7 → 4.8 highlights (from the official guide, read 22/12/2026; open it for the full list)

- `Image.compress()` / `compress_from_channels()`: parameter `astc_format` replaced by `profile` (breaks GDScript).
- `ScriptEditor` now inherits `EditorDock`; main screens are docks (editor plugins).
- Scripts can no longer inherit from their own inner classes.
- Depth buffer is resolved after the transparent pass only when `access_resolved_depth` is true.
- New built-in fullscreen shortcut (`Alt+Enter`, `Ctrl+Cmd+F` on macOS): action `ui_toggle_fullscreen`.
- Gamepad gyro auto-calibration on by default. Android build folder layout changed.
- New projects only: multi-bounce ambient occlusion on, "Balloon" GUI focus strategy, gamepad ignored when unfocused.
