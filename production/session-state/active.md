# Active Session State

**Task**: Cross-GDD updates — COMPLETE
**Status**: dialogue-system.md and npc-character.md updated. Ready for /consistency-check.
**Completed**: 2026-05-04

## Cross-GDD Updates Applied

### dialogue-system.md
- **Rule 7.1**: `world_state { flag_id: bool }` → `Dictionary[String, Variant]`; added prohibition on direct dict access; `has_flag()` / `get_flag_value()` are the only sanctioned read paths
- **Rule 7.3**: Old prefix convention (`npc_*`, `market_*`, `scene_*`, `player_*`) marked **DEPRECATED**; replaced with `domain.event_name[.entity_id]` convention table matching Scene/Act GDD

### npc-character.md
- **AvailabilityWindow struct**: Split `required_flag: String?` → `required_flag_event: StringName?` + `required_flag_entity: StringName?`; split `blocked_by_flag: String?` → `blocked_by_flag_event: StringName?` + `blocked_by_flag_entity: StringName?`
- **Rule 5.3**: Updated prose to reference `SceneActManager.has_flag(event, entity)` instead of direct dict access
- **Rule 5.7**: `get_character_location` signature: removed `world_state: Dictionary` param; function calls `has_flag()` internally
- **NPC-1 formula**: `required_flag_satisfied = (W.required_flag == null) OR (world_state[W.required_flag] == true)` → `SceneActManager.has_flag(W.required_flag_event, W.required_flag_entity ?? &"")`; `blocked_flag_clear` similarly updated
- **JSON example (line ~248)**: `"required_flag": "scene_act3_started"` → `"required_flag_event": "story.act3_started"` + null entity fields
- **Dependencies table — Scene/Act row**: Updated interface description; OQ-7 marked resolved
- **Interface Summary**: `get_character_location(npc_id, act, world_state)` → `(npc_id, act)`; `get_characters_at_location(location_id, act, world_state)` → `(location_id, act)`

## Systems Status

| System | Status |
|---|---|
| Dialogue System | **Approved** ✅ (cross-GDD update applied) |
| Artwork System | **Approved** ✅ |
| NPC / Character System | **Approved** ✅ (cross-GDD update applied) |
| Scene / Act System | **In Review (Revised)** — awaiting re-review |

## Next Steps

1. Run `/consistency-check` — validate entity registry against all 4 GDDs
2. Run `/design-review design/gdd/scene-act.md` — re-review after revision
3. Run `/review-all-gdds` — holistic review across 4 GDDs
