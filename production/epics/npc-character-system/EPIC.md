# Epic: NPC/Character System

> **Layer**: Foundation
> **GDD**: `design/gdd/npc-character.md`
> **Architecture Module**: `NpcSystem` (root scene node — NOT Autoload) + `CharacterDefinition` (RefCounted)
> **Status**: Ready
> **Stories**: 2 stories — see table below

## Overview

Implements the NPC/Character System: a character catalog that provides identity, location availability, and runtime departure state for all named NPCs in the game. `CharacterDefinition` is a `class_name extends RefCounted` data class loaded from per-NPC JSON files. `NpcSystem` is a root scene node (not an Autoload — to avoid SaveSystem initialization ordering hazard) registered in the `"npc_system"` group. Act-boundary variants are applied via shallow merge. The system registers a `npc_state` serializer that persists only `is_permanently_departed` overrides — all authored character data is re-read from JSON on load. Location availability is evaluated against `SceneActManager.has_flag()` — NpcSystem never accesses `world_state` directly.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0004: NPC/Character System Architecture | `CharacterDefinition extends RefCounted`; JSON catalog at `res://assets/data/characters/`; NpcSystem as root scene node in `"npc_system"` group; shallow merge for act variants; `set_permanently_departed()` as deserializer-only write | LOW |
| ADR-0002: Save/Load System | `"npc_state"` serializer registered in NpcSystem `_ready()` after all Autoloads are ready | MEDIUM (FileAccess.store_string() bool return — verified) |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-NPC-001 | `CharacterDefinition` as `class_name extends RefCounted` (EC-15 reference stability at act-boundary reload) | ADR-0004 ✅ |
| TR-NPC-002 | Character catalog at `res://assets/data/characters/[npc_id].json` | ADR-0004 ✅ |
| TR-NPC-003 | Act variant files with shallow merge — `[npc_id]_act[N].json`, top-level key replacement only | ADR-0004 ✅ |
| TR-NPC-004 | `character_definition_reloaded(npc_id: String)` signal after catalog swap; `"npc_system"` group discovery with `await get_tree().process_frame` | ADR-0004 ✅ |
| TR-NPC-005 | `is_permanently_departed` serialized under `npc_state` key; authored fields never persisted | ADR-0004 ✅ + ADR-0002 ✅ |
| TR-NPC-006 | NpcSystem init order vs SaveSystem — avoid Autoload ordering dependency | ADR-0004 ✅ |
| TR-NPC-007 | `set_permanently_departed()` callable only by deserializer; gameplay code must not call it | ADR-0004 ✅ |

## Implementation Notes

- `Array[CharacterDefinition]` requires `class_name CharacterDefinition` to be globally registered — file must be in the project, not a preload dependency
- `contact_priority` absent from JSON must parse as `null` not `0` — use `json_dict.get("contact_priority", null)`, never `json_dict["contact_priority"]`
- `_apply_variant()` must call `base_def.duplicate()` before merging — without it, mutating the result corrupts the live catalog entry
- The `await get_tree().process_frame` subscriber pattern is required for all systems connecting to `character_definition_reloaded`; omitting it produces an empty group array and a hard assert
- `get_characters_at_location()` is O(N × M) — must not be called per-frame; caching is the LocationManager's responsibility

## Definition of Done

This epic is complete when:
- All stories implemented, reviewed, and closed via `/story-done`
- `get_character("valid_id")` returns CharacterDefinition; `get_character("unknown")` returns null
- Availability window evaluation returns correct `location_id` for matching windows; `""` for no match
- Departed NPCs excluded from all collection results
- Shallow merge correctness test passes (base not mutated; `interstitial_lines` fully replaced)
- `catalog_reload_count` increments correctly (AC-NPC-016)
- `contact_priority` absent → `null` (not 0) test passes
- `_serialize()` omits non-departed NPCs; `_deserialize()` restores departed state
- Unit tests in `tests/unit/npc_system/` pass headlessly via GdUnit4
- Integration test in `tests/integration/save_load/` passes

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [CharacterDefinition Schema + Catalog Load + Availability Window Evaluation](story-001-character-definition-and-catalog-load.md) | Logic | Ready | ADR-0004 |
| 002 | [Permanent Departure + Act-Boundary Reload + Serializer Registration](story-002-departure-act-reload-serializer.md) | Integration | Ready | ADR-0004 + ADR-0002 |

## Next Step

Run `/story-readiness production/epics/npc-character-system/story-001-character-definition-and-catalog-load.md` before starting Story 001, then `/dev-story` to begin implementation.
