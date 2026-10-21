# Godot Engine — Version Reference

| Field | Value |
|-------|-------|
| **Engine Version** | Godot 4.7 (final — released 2026-06) |
| **Previous Pin** | Godot 4.6 (pinned 2026-02-12; superseded by 4.7 final 2026-07-05) |
| **Release Date** | June 2026 (stable) |
| **Last Docs Verified** | 2026-07-05 (4.7 stable docs + migration guide) |
| **LLM Knowledge Cutoff** | May 2025 |

## Knowledge Gap Warning

4.7 is entirely post-cutoff — no training data coverage. This file and the
migration notes below are the source of truth; verify anything not listed
here against official docs before implementing.

## What's New in 4.7 (relevant subset)

Mostly polish/tooling — no changes expected to affect this project's 2D,
data-driven architecture:
- HDR output, `AreaLight3D`, clearcoat materials — 3D rendering, not applicable (2D pixel-art renderer)
- Inline shader editor previews, new Asset Store UI — editor QoL only
- `Tween.tween_await()` — new convenience method, could simplify future tween/signal chains
- `VirtualJoystick` node — not needed for v1 (keyboard/mouse only), but relevant if Android is added later (see below)
- Standalone Android export via GABE (Godot Android Build Environment) — **not in v1 scope, but flagged as a low-effort post-launch target.** PC/Steam is the v1 platform; Android needs no special architecture accommodation now — it's the same engine and codebase, so this is a pure export/input-remap task to revisit after release 1, not a design constraint today.

## Breaking Changes — 4.6 → 4.7 (audited against src/)

Audited the full breaking-changes list from the official migration guide
against `src/`. **No matches found** — none of the following appear in this
codebase: `Object.is_class()` signature change, `RichTextLabel.add_image` /
`update_image` parameter changes, `AudioEffectSpectrumAnalyzer.tap_back_pos`
(removed), `ZIPPacker.start_file()`, `PhysicsServer2D` one-way collision
parameter, `AudioStreamPlayer.area_mask` default change, `LookAtModifier3D.relative`
default change. **No source changes required for this upgrade.**

## Resolved: Nested Typed Collections

`Dictionary[String, Array[String]]` (typed-array-as-dict-value) is **still
not supported** in 4.7 final — confirmed via godot-proposals#12224 (open,
unimplemented). Rather than wait on the engine, `_bark_keys` in
`scene_act_manager.gd` now wraps `Array[String]` in a small `BarkKeyList`
object (`src/core/bark_key_list.gd`), giving a fully typed
`Dictionary[String, BarkKeyList]`. This is the general pattern for this
project going forward: **when a dict value needs to be a typed collection,
wrap it in a plain object instead of waiting for engine support.**
See `docs/tech-debt-register.md` (resolved 2026-07-05).

## Confirmed-Available Features (safe to use in 4.7)

- `Dictionary[K, V]` typed dictionaries (4.4+) — used for `world_state`, catalogs, and now `BarkKeyList`-wrapped bark keys
- `FileAccess.store_string()` returns `bool` (4.4+) — used in ADR-0002
- `@export_group`, `@export_range`, `@export_multiline` — stable since 4.0
- `Array[T]` typed array exports — stable since 4.0
- `randi_range(from, to)` — correct GDScript 4 API
- `Tween.tween_await()` (new in 4.7) — available if needed for signal-gated tweens

## Godot 4.8 Beta Check (2026-10-21)

Reviewed the [4.8 beta 1 snapshot notes](https://godotengine.org/article/dev-snapshot-godot-4-8-beta-1/). **No impact on current design; stay on 4.7 stable, revisit when 4.8 ships.**

- No sign of nested typed collections (`Dictionary[String, Array[String]]`) in 4.8 — `BarkKeyList` wrapper pattern stays.
- Breaking changes (self-inheriting inner classes, string-literal comments, `OS.alert` on Android, `SpinBox` prefix/suffix, export option serialization) — grep of `src/` and `tests/` found no matches. Not greppable: `Variant.to<Type>()` replacing implicit `Variant` conversions (we use `Variant` in `world_state`) — verify with a trial run on 4.8 stable.
- Possibly useful later: smaller text-scene/`.tres` diffs, `Label`/`RichTextLabel` auto font size (bark cards, dialogue), runtime CanvasItem layout editing (loft slots).
- Re-check on upgrade: new default `Control` focus strategy vs. the ADR-0009 dual-focus verification item.

## Verified Sources

- Release notes: https://godotengine.org/releases/4.7/
- Migration guide: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.7.html
- Official docs: https://docs.godotengine.org/en/stable/
- Changelog: https://github.com/godotengine/godot/blob/master/CHANGELOG.md
- Nested typed collections proposal: https://github.com/godotengine/godot-proposals/issues/12224
