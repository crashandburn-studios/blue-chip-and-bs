# Epic: Save/Load System

> **Layer**: Foundation
> **GDD**: `design/gdd/save-load.md`
> **Architecture Module**: `SaveSystem` (Autoload)
> **Status**: Ready
> **Stories**: 1 story — see table below

## Overview

Implements the Save/Load System: the game's persistence infrastructure. `SaveSystem` is the first Autoload to initialize — all other systems call `register_serializer()` in their `_ready()` methods. Save is automatic, triggered by five game events (`session_completed`, `scene_transition_requested`, `act_show_completed`, `arrangement_changed`, `game_initialized(new_game)`). The atomic write pattern (`.tmp` → delete-then-rename) ensures no save corruption on crash. Save trigger suppression is enforced while `ShowOutcomeManager` is in `HOSTING` or `RESOLVING` state. EC-SAVE-10 post-load cleanup runs four methods in a fixed order before any system transitions to IDLE. The save format is human-readable JSON with a version field for future migration support.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0002: Save/Load System | `SaveSystem` as first Autoload; registration-based serializer pattern; atomic `.tmp` write; five auto-save triggers connected by GameCoordinator; EC-SAVE-10 cleanup ordering; JSON format with version field | MEDIUM — `FileAccess.store_string()` returns `bool` in 4.4+ (was `void`; verified) |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-SAVE-001 | Single auto-managed save file at `user://save/game.json` with defined checkpoints | ADR-0002 ✅ |
| TR-SAVE-002 | Atomic write — no corruption on crash or force-quit (`.tmp` → delete-then-rename) | ADR-0002 ✅ |
| TR-SAVE-003 | Extensible serializer registration: future systems register serializers without modifying SaveSystem | ADR-0002 ✅ |
| TR-SAVE-004 | Five auto-save triggers: `session_completed`, `scene_transition_requested`, `act_show_completed`, `arrangement_changed`, `game_initialized(new_game)` | ADR-0002 ✅ |
| TR-SAVE-005 | Scene transitions block on save: `save_completed` must fire before `change_scene_to_file` | ADR-0002 ✅ |
| TR-SAVE-006 | Save trigger suppression while `ShowOutcomeManager` is HOSTING/RESOLVING (defers to `act_show_completed`) | ADR-0002 ✅ |
| TR-SAVE-007 | EC-SAVE-10 post-load cleanup before any system goes IDLE: `cleanup_expired_show_flags`, `validate_slot_ids`, `clamp_rotation_indices`, `clear_sold_artwork_flags` | ADR-0002 ✅ |
| TR-SAVE-008 | Human-readable JSON format that survives Godot version bumps | ADR-0002 ✅ |
| TR-SAVE-009 | Version field with migration support; `load_failed` on version mismatch with descriptive reason | ADR-0002 ✅ |
| TR-SAVE-010 | Authored data is never serialized — character JSON, artwork JSON, session JSON, `.tres` resources re-read from disk on load | ADR-0002 ✅ |

## Implementation Notes

- **`SaveSystem` has no direct reference to any game system** — all connections are via `GameCoordinator`. If `SaveSystem` ever calls `get_node()` on another system, it is an architecture violation. Code review failure.
- `FileAccess.store_string()` returns `bool` in Godot 4.4+ (was `void`). Check return value; if `false`, emit `save_failed` and leave `.tmp` in place.
- `FileAccess.open()` returns `null` on failure — null-check before calling any methods on the result.
- `DirAccess.make_dir_recursive("user://save/")` must be called before first save — the directory may not exist on a fresh install.
- Duplicate `register_serializer(key, ...)` must assert in debug builds — key collision is always an authoring error.
- Registered serializer key set for Foundation sprint: `"scene_act"`, `"artwork_catalog"`, `"npc_state"`. Core and Feature layer systems add more serializers in later sprints.

## Definition of Done

This epic is complete when:
- All stories implemented, reviewed, and closed via `/story-done`
- `save_game()` returns true; `game.json` exists after call
- Round-trip test: serialize → write → read → deserialize preserves all registered payloads
- `.tmp` crash recovery test passes (startup rename logic)
- New-game trigger test: `game_initialized(is_new_game: true)` → save called once; `(is_new_game: false)` → not called
- Duplicate `register_serializer` → assert fires in debug
- `FileAccess.open()` failure → `save_failed` emitted with error code
- `store_string()` false → `save_failed` + `.tmp` left in place
- EC-SAVE-10 cleanup order verified
- Integration tests in `tests/integration/save_load/` pass headlessly via GdUnit4
- Code review confirms: SaveSystem has no `get_node()` call to any game system

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [SaveSystem Autoload + Atomic Write + Serializer Registration Pattern](story-001-save-system-autoload-and-serializer-pattern.md) | Integration | Ready | ADR-0002 |

## Next Step

Run `/story-readiness production/epics/save-load-system/story-001-save-system-autoload-and-serializer-pattern.md` before starting, then `/dev-story` to begin implementation.
