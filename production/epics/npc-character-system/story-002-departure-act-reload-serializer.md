# Story 002: Permanent Departure + Act-Boundary Reload + Serializer Registration

> **Epic**: NPC/Character System
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: ~4-5 hours
> **Manifest Version**: N/A — control manifest not yet created (pre-implementation)
> **Last Updated**: 2026-05-29

## Context

**GDD**: `design/gdd/npc-character.md`
**Requirement**: `TR-NPC-003`, `TR-NPC-004`, `TR-NPC-005`, `TR-NPC-006`, `TR-NPC-007`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: NPC/Character System Architecture (primary); ADR-0002: Save/Load System (secondary — serializer registration pattern)
**ADR Decision Summary**: Act-variant files (`[npc_id]_act[N].json`) are applied via shallow merge at act boundaries. `_apply_variant()` must `duplicate()` the base definition before merging — mutating the result must not corrupt the live catalog entry. `is_permanently_departed` is the only runtime-divergent field persisted via the `"npc_state"` serializer. `set_permanently_departed()` is callable only by the deserializer — no gameplay code path calls it directly.

**Engine**: Godot 4.7 (target) | **Risk**: LOW
**Engine Notes**: `await get_tree().process_frame` is required for all subscribers connecting to `character_definition_reloaded` — without it, `get_nodes_in_group("npc_system")` returns an empty array in the same frame the node is added. This is a known Godot scene-tree initialization pattern, not a bug.

**Control Manifest Rules (this layer)**:
- Required: `_apply_variant()` must call `base_def.duplicate()` before merging — mutable result, immutable source
- Forbidden: gameplay code calling `set_permanently_departed()` directly — write path is deserializer-only (ADR-0004 TR-NPC-007)
- Forbidden: `NpcSystem` calling `get_node()` on any Autoload by path

---

## Acceptance Criteria

*From GDD `design/gdd/npc-character.md`, scoped to this story:*

- [ ] **AC-NPC-009**: `get_characters_at_location(location_id, act)` excludes characters where `is_permanently_departed == true`
- [ ] **AC-NPC-011a**: Departed variant with `interstitial_lines` → base lines replaced by variant lines after reload; no base entry appears in any returned band
- [ ] **AC-NPC-011b**: Departed variant with no `interstitial_lines` field → `DEPARTURE_FALLBACK` (`["They're gone."]`) returned; no base lines visible
- [ ] **AC-NPC-011c**: Departed variant with empty `interstitial_lines` → `DEPARTURE_FALLBACK`; no base lines visible (separate fixture from 011b)
- [ ] **AC-NPC-011d**: Departure variant merge is field-level — base optional bands (`warm`, `low`) are absent from the merged result when not present in the variant
- [ ] **AC-NPC-012**: Departure is irreversible — once `is_permanently_departed == true`, no act-variant can set it back to `false`
- [ ] **AC-NPC-015**: `get_characters_by_role(role)` excludes characters with `is_permanently_departed == true`
- [ ] **AC-NPC-016**: Each catalog entry replaced at an act-boundary reload increments `catalog_reload_count` by exactly 1; `character_definition_reloaded(npc_id)` fires once per replaced entry (not once per full reload)
- [ ] **AC-NPC-017**: `_serialize()` payload contains only `npc_id` values where `is_permanently_departed == true`; payload is empty when no NPCs have departed; authored fields (`display_name`, `trust_baseline`, etc.) never appear in the payload
- [ ] After `NpcSystem._ready()`, `SaveSystem.has_serializer("npc_state")` returns `true`
- [ ] `_deserialize()` with a payload containing an `npc_id` → `is_character_departed(npc_id)` returns `true` after deserialization

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- **Shallow merge** (`_apply_variant()`): iterate the variant dict's top-level keys; for each key, replace the base definition's field entirely. Do NOT merge nested structures (e.g., `interstitial_lines.warm` from variant replaces the entire `interstitial_lines` object, not just the `warm` sub-key). Call `base_def.duplicate()` before any mutation — without `duplicate()`, mutating the merged result corrupts the live catalog entry.
- **Departure variant merge for `interstitial_lines`**: if the variant has `is_permanently_departed: true`, the merged `interstitial_lines` is the variant's value (or `DEPARTURE_FALLBACK` if absent/empty). The base character's `interstitial_lines` must NOT bleed through — not even optional bands.
- **`set_permanently_departed(npc_id: String)` is deserializer-only**: this method may only be called from `_deserialize()`. It should be prefixed with a check: `if Engine.is_editor_hint(): push_error("set_permanently_departed may only be called from the deserializer")`. Code review failure if any other call site exists.
- **Departure irreversibility**: once a CharacterDefinition has `is_permanently_departed == true`, subsequent act-variant applications must not clear this flag. Implement as a guard in `_apply_variant()`: if current entry has `is_permanently_departed == true`, skip any variant field that would set it to `false`.
- **`character_definition_reloaded` signal**: defined on `NpcSystem`. Fires once per replaced catalog entry (per `npc_id`) when an act-boundary reload replaces that entry. Fires after the variant is fully merged and the new definition is live in the catalog.
- **Serializer registration pattern** (ADR-0002):
  ```gdscript
  func _ready() -> void:
      SaveSystem.register_serializer("npc_state", _serialize, _deserialize)
  ```
  `_serialize()`: returns `Array[String]` (or `Dictionary[String, bool]`) of `npc_id` values where `is_permanently_departed == true`. No authored fields serialized.
  `_deserialize(data)`: calls `set_permanently_departed(npc_id)` for each ID in the payload.
- `NpcSystem` init order (ADR-0004 TR-NPC-006): as a root scene node (not Autoload), `NpcSystem._ready()` fires after all Autoloads are ready — `SaveSystem.register_serializer()` is safe to call from `_ready()` without ordering guards.

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- [Story 001]: CharacterDefinition schema, catalog load, availability window evaluation
- [Dialogue System epic]: `DialogueMemory`, trust accumulation, interstitial line trust-band selection — NpcSystem provides the authored data; Dialogue System reads it

---

## QA Test Cases

*Extracted from `production/qa/qa-plan-sprint-1-2026-05-29.md` (F1-S02 unit + integration tests, Story 002 subset).*

**AC-NPC-009**: get_characters_at_location excludes departed
- Given: Two characters share a location window for current act; one `is_permanently_departed == true`
- When: `get_characters_at_location(location_id, act)` called
- Then: Only non-departed character's `npc_id` in result; departed character absent

**AC-NPC-011**: Departed variant interstitial_lines handling (three sub-cases)
- Given: Base character with `neutral: ["Base line."]`; act-variant with `is_permanently_departed: true`
- When: Act-boundary reload fires with (a) variant has departure lines, (b) variant has no `interstitial_lines`, (c) variant has empty `interstitial_lines`
- Then: (a) departure lines returned; (b) and (c) `DEPARTURE_FALLBACK` returned; no base lines visible in any case
- Edge cases: Base character has optional `warm` band; variant does not → `warm` absent after reload (AC-NPC-011d)

**AC-NPC-016**: Act-boundary reload counter and signal
- Given: Catalog with 3 entries that have act-variant files for the next act
- When: Act-boundary reload fires
- Then: `catalog_reload_count` increases by exactly 3; `character_definition_reloaded` fires exactly 3 times (once per replaced entry)

**AC-NPC-017**: Serialize omits non-departed NPCs
- Given: Catalog with 5 NPCs, 2 permanently departed
- When: `_serialize()` called
- Then: Payload contains only the 2 departed IDs; no authored fields (`display_name`, etc.) present

**Serializer registration + deserialize**:
- Given: NpcSystem `_ready()` complete
- When: `SaveSystem.has_serializer("npc_state")` queried
- Then: Returns `true`

- Given: `_deserialize()` called with payload containing `"marco_ruiz"`
- When: `is_character_departed("marco_ruiz")` called
- Then: Returns `true`

**Named test functions (from QA plan — unit, `tests/unit/npc_system/npc_system_test.gd`):**
- `test_get_characters_at_location_excludes_departed` — AC-NPC-009
- `test_is_character_departed_unknown_id_returns_false_with_warning` — unknown ID → false + warning
- `test_act_variant_shallow_merge_replaces_top_level_fields` — `interstitial_lines` fully replaced (no recursive merge)
- `test_act_variant_merge_does_not_mutate_base` — pre-merge base definition unchanged after `_apply_variant()`
- `test_catalog_reload_count_increments_by_one_per_replaced_entry` — 3 entries replaced → count increases by 3
- `test_character_definition_reloaded_emitted_once_per_replaced_entry` — signal fires once per NPC, not once per full reload
- `test_serialize_omits_non_departed_npcs` — `_serialize()` payload empty when no NPCs departed
- `test_deserialize_sets_permanently_departed` — payload → `is_character_departed(npc_id)` returns true

**Named test functions (from QA plan — integration, `tests/integration/save_load/npc_system_serializer_test.gd`):**
- `test_serializer_registered_under_npc_state_key` — `SaveSystem.has_serializer("npc_state")` returns true after `_ready()`

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `tests/unit/npc_system/npc_system_test.gd` — 8 test functions added (must pass alongside Story 001 tests)
- `tests/integration/save_load/npc_system_serializer_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 001 must be DONE (CharacterDefinition and NpcSystem catalog must be implemented)
- Unlocks: F1-S03 SceneActManager (act-boundary reload fires a `SceneActManager` signal; wiring is in GameCoordinator but the reload logic lives here)
