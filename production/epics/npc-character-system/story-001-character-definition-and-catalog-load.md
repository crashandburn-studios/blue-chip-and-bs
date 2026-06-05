# Story 001: CharacterDefinition Schema + Catalog Load + Availability Window Evaluation

> **Epic**: NPC/Character System
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: ~3-4 hours
> **Manifest Version**: N/A — control manifest not yet created (pre-implementation)
> **Last Updated**: 2026-06-05
> **Completed**: 2026-06-05

## Context

**GDD**: `design/gdd/npc-character.md`
**Requirement**: `TR-NPC-001`, `TR-NPC-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: NPC/Character System Architecture
**ADR Decision Summary**: `CharacterDefinition` is a `class_name extends RefCounted` data class loaded from per-NPC JSON at startup. `NpcSystem` is a root scene node (not an Autoload) registered in the `"npc_system"` group. Availability windows are evaluated via `SceneActManager.has_flag()` — NpcSystem never reads `world_state` directly. `contact_priority` absent from JSON must parse as `null`, not `0`.

**Engine**: Godot 4.7 (target) | **Risk**: LOW
**Engine Notes**: `class_name extends RefCounted` is the reference-stability guarantee for act-boundary catalog replacement (EC-15). `Array[CharacterDefinition]` requires the class to be globally registered — the `.gd` file must be in the project's autoload or script list; a preload-only reference is insufficient. `DirAccess.get_files()` returns `.json.import` files — filter to `.json` suffix only before sorting.

**Control Manifest Rules (this layer)**:
- Required: Signal-first cross-system communication
- Forbidden: `NpcSystem` accepting `world_state` as a parameter, or accessing it directly — all flag reads via `SceneActManager.has_flag()`
- Guardrail: `get_characters_at_location()` is O(N × M) — must not be called per-frame; cache at the caller (LocationManager's responsibility)

---

## Acceptance Criteria

*From GDD `design/gdd/npc-character.md`, scoped to this story:*

- [ ] **AC-NPC-001**: All authored character JSON files load at `_ready()`; `is_valid_npc_id()` returns `true` for all N authored IDs and `false` for any fabricated ID
- [ ] **AC-NPC-002**: Duplicate `npc_id` — the first-loaded definition (lexicographic sort on filename) wins; second is discarded and an error is logged naming both filenames; files filtered to `.json` suffix only (not `.json.import`)
- [ ] **AC-NPC-003a**: Absent `interstitial_lines` field → `neutral` set to `[INTERSTITIAL_FALLBACK]` at load time; character ID logged; `[FALLBACK]` prefix in debug builds; no exception
- [ ] **AC-NPC-003b**: Present but empty `interstitial_lines` (`{}` or `{"neutral": []}`) → same normalization as 003a; both sub-cases tested with separate fixtures
- [ ] **AC-NPC-003c** (advisory): `neutral` band with 1–2 entries loads successfully with a warning; not normalized to fallback (shallow, not absent)
- [ ] **AC-NPC-004**: `npc_consistency` below minimum (10) → clamped to 10; warning logged with character ID and original value; raw value never passed through
- [ ] **AC-NPC-005**: First-match-wins: availability window index 0 takes precedence over index 1 even when both match current act + flags
- [ ] **AC-NPC-006**: `blocked_by_flag` wins when both `required_flag` and `blocked_by_flag` are set true in `world_state` — window evaluates to no-match
- [ ] **AC-NPC-007**: Missing flag in `world_state` treated as `false`; no exception; next window evaluated normally
- [ ] **AC-NPC-008**: All flag evaluations go through `SceneActManager.has_flag()` — no direct dictionary access; no `world_state` parameter in any public API
- [ ] **AC-NPC-010**: `is_character_departed("unknown_id")` returns `false` + logs warning; never returns `true` for unknown ID
- [ ] **AC-NPC-021**: `get_character("unknown_id")` returns `null`; no exception thrown
- [ ] **AC-NPC-024**: `get_characters_at_location(location_id, act)` returns `[]` (empty array, not `null`) when no characters are present at that location

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- `CharacterDefinition` must be declared as `class_name CharacterDefinition extends RefCounted` in its own `.gd` file. `extends RefCounted` is the EC-15 reference-stability guarantee — when a catalog entry is replaced at an act boundary, callers holding a reference to the old object continue working safely.
- **JSON loading**: `DirAccess.get_files()` includes `.json.import` files. Filter: `filename.ends_with(".json") and not filename.ends_with(".json.import")`. Then `Array.sort()` the filtered list before processing — catalog order must be deterministic across platforms.
- **`contact_priority` absent from JSON**: use `json_dict.get("contact_priority", null)`, never `json_dict["contact_priority"]`. The absence of this field must produce `null` (not `0`) — `0` is a valid, non-null priority. Code review failure if `0` is used as the sentinel.
- **`interstitial_lines` normalization**: normalise at load time (in `_init()` or the catalog loader), not at read time. A `CharacterDefinition` returned by `get_character()` must always have `interstitial_lines.neutral` as a non-empty array. Optional `low` and `warm` bands may be absent.
- **Availability window evaluation**: iterate windows in index order (first-match-wins). For each window, check: `act_range` covers current act, `required_flag` present (if any) via `SceneActManager.has_flag()`, `blocked_by_flag` absent (if any). The `blocked_by_flag` check takes priority — if both required and blocked flags are set, the window is skipped.
- **`NpcSystem` in `"npc_system"` group**: any system that needs to call NpcSystem methods discovers it via `get_tree().get_nodes_in_group("npc_system")[0]` after `await get_tree().process_frame`. NpcSystem must call `add_to_group("npc_system")` in `_ready()`.
- `NpcSystem` must never call `get_node()` on Autoloads by path. Call `SceneActManager.has_flag()` by global name only.

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- [Story 002]: Permanent departure state, act-boundary reload via act-variant files, `catalog_reload_count` tracking, serializer registration, `set_permanently_departed()` write path

---

## QA Test Cases

*Extracted from `production/qa/qa-plan-sprint-1-2026-05-29.md` (F1-S02 unit tests, Story 001 subset).*

**AC-NPC-001 / AC-NPC-021**: Catalog load and null-safety
- Given: Valid catalog JSON files at `assets/data/characters/`
- When: NpcSystem `_ready()` completes
- Then: `get_character("marco_ruiz")` returns CharacterDefinition with `npc_id == "marco_ruiz"`; `get_character("unknown")` returns null, no crash

**AC-NPC-005 / AC-NPC-006 / AC-NPC-007**: Availability window evaluation
- Given: Character with multiple overlapping availability windows
- When: `get_character_location(npc_id, act)` called with various flag combinations
- Then: First-match-wins respected; blocked_by_flag overrides required_flag; missing flags treated as false

**AC-NPC-010**: is_character_departed unknown ID
- Given: `npc_id` not in catalog
- When: `is_character_departed("unknown")` called
- Then: Returns `false`; warning logged; no exception

**contact_priority null vs zero**:
- Given: Character JSON without `contact_priority` field
- When: CharacterDefinition parsed
- Then: `contact_priority` field is `null`, not `0`

**Named test functions (from QA plan — `tests/unit/npc_system/npc_system_test.gd`):**
- `test_get_character_valid_id_returns_definition` — `get_character("marco_ruiz")` returns CharacterDefinition with correct `npc_id`
- `test_get_character_unknown_id_returns_null` — `get_character("unknown")` returns null, no crash
- `test_get_character_location_returns_correct_for_matching_window` — availability window matches act + time → correct `location_id`
- `test_get_character_location_returns_empty_for_no_match` — no window matches → returns `""`
- `test_contact_priority_absent_parses_as_null_not_zero` — absent `contact_priority` → `null`, not `0`

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `tests/unit/npc_system/npc_system_test.gd` — must exist and pass (5 named test functions from QA plan; additional tests for ACs 003a/b/c, 004, 006, 007, 008, 021, 024 during implementation)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None (can be implemented in parallel with F1-S01, but NpcSystem references ArtworkCatalog for `is_valid_npc_id(artist_id)` call — Story 001 must be done before that validation runs)
- Unlocks: Story 002 (departure + reload requires catalog to exist)

---

## Completion Notes
**Completed**: 2026-06-05
**Criteria**: 13/13 passing (all ACs auto-verified by test suite)
**Deviations**:
- ADVISORY: Story-002 scope items pre-implemented (`apply_act_variant`, `_serialize`, `_deserialize`, `set_permanently_departed` full logic, `catalog_reload_count` increment, `character_definition_reloaded.emit()`). All tested. Story-002 must register the serializer and acknowledge these as pre-implemented. Logged as tech debt.
- ADVISORY: `class_name NpcSystem` added (not in ADR spec; valid for scene node, no Autoload conflict).
- NOTED: `tests/unit/npc_system/mock_scene_act_manager.gd` added as test support for AC-NPC-006.
**Test Evidence**: Logic story — `tests/unit/npc_system/npc_system_test.gd` — 65/65 PASSED (457ms)
**Code Review**: Complete — /code-review ran this session; verdict APPROVED after required fixes (normalization, clamping, test names, AC-NPC-006, typed catalog, RegEx refactor, null guard, Layer A extraction)
