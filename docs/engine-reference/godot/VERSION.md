# Godot Engine — Version Reference

| Field | Value |
|-------|-------|
| **Engine Version** | Godot 4.7 (target — feature-complete beta as of 2026-05) |
| **Previous Pin** | Godot 4.6 (pinned 2026-02-12; superseded by 4.7 target 2026-05-04) |
| **Expected Release** | ~June 2026 |
| **Last Docs Verified** | 2026-04-20 (4.6 docs; 4.7 migration guide pending final release) |
| **LLM Knowledge Cutoff** | May 2025 |

## Knowledge Gap Warning

The LLM's training data covers Godot up to ~4.3 reliably. Versions 4.4–4.7
are all post-cutoff — knowledge risk increases with each version. **4.7 is
entirely unknown to the model.** Always cross-reference official docs and the
4.7 migration guide before implementing any API calls. When in doubt, test in
the editor before committing to an approach in an ADR.

## Post-Cutoff Version Timeline

| Version | Release | Risk Level | Key Theme |
|---------|---------|------------|-----------|
| 4.4 | ~Mid 2025 | MEDIUM | Jolt physics option, FileAccess return types, typed Dictionary[K,V], shader texture type changes |
| 4.5 | ~Late 2025 | HIGH | Accessibility (AccessKit), variadic args, @abstract, shader baker, SMAA |
| 4.6 | Jan 2026 | HIGH | Jolt default, glow rework, D3D12 default on Windows, IK restored |
| 4.6.1 | Feb 2026 | LOW | Maintenance — no API changes (NodePath hash fix, unique resource fix) |
| 4.6.2 | Apr 2026 | LOW | Maintenance — no API changes (RichTextLabel, AudioStreamWAV, Control fixes) |
| **4.7** | **~Jun 2026** | **LOW** | Stabilization, HDR support, editor features — **no breaking API changes**. All 4.6 GDScript and Resource APIs carry forward unchanged. |

## Confirmed-Available Features (≥ 4.4, safe to use in 4.7)

These features were introduced post-cutoff but are confirmed in the project's
prior GDD work and ADRs — safe to reference in new GDDs:

- `Dictionary[K, V]` typed dictionaries (4.4+) — used for `world_state: Dictionary[StringName, bool]`
- `FileAccess.store_string()` returns `bool` (4.4+) — used in ADR-0002
- `@export_group`, `@export_range`, `@export_multiline` — stable since 4.0
- `Array[T]` typed array exports — stable since 4.0
- `randi_range(from, to)` — correct GDScript 4 API (not `rand_int`)

## What to Verify in 4.7 Before Implementing

- Inspector display for `@export var dict: Dictionary[StringName, bool]` — may be improved with 4.7 editor features
- `SceneTree.change_scene_to_file()` async behavior — no breaking change expected, but verify in beta
- HDR pipeline: not relevant for this project (2D pixel art renderer)

## Verified Sources

- Official docs: https://docs.godotengine.org/en/stable/
- 4.6→4.7 migration: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.7.html (available after final release)
- 4.5→4.6 migration: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.6.html
- Changelog: https://github.com/godotengine/godot/blob/master/CHANGELOG.md
- Release notes: https://godotengine.org/releases/4.7/ (pending)
