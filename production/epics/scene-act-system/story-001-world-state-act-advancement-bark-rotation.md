# Story 001: world_state Flag API + Act Advancement + Bark Rotation + ActDefinition Resource

> **Epic**: Scene/Act System
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: ~3-4 hours
> **Manifest Version**: N/A — control manifest not yet created (pre-implementation)
> **Last Updated**: 2026-06-05

## Context

**GDD**: `design/gdd/scene-act.md`
**Requirement**: `TR-ACT-001`, `TR-ACT-002`, `TR-ACT-003`, `TR-ACT-004`, `TR-ACT-006`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Scene/Act System Architecture
**ADR Decision Summary**: `SceneActManager` owns `world_state` (a flat `Dictionary[String, Variant]` with String keys — NOT StringName), `current_act` (1–5), and bark rotation cursors keyed by `(scene_id, npc_id)` pairs. `ActDefinition`, `FlagAssignment`, `SceneDefinition`, and `SceneInteractable` are authored Resource subclasses (`.tres`). `ActDefinition.duplicate_deep()` produces independent `FlagAssignment` instances — shallow copy corrupts the source.

**Engine**: Godot 4.7 (target) | **Risk**: LOW
**Engine Notes**: `Dictionary[String, Variant]` typed dict is 4.4+ (confirmed working). String keys (not StringName) are required — dot-notation composite keys like `"show.interested.marco_ruiz.artwork_id"` require string concatenation, not StringName joins. Resource subclasses as `.tres` files: verified stable since Godot 4.0.

**Control Manifest Rules (this layer)**:
- Required: `world_state` uses `String` keys (never `StringName`)
- Forbidden: `SceneActManager` calling `get_node()` into the active scene tree — code review failure
- Guardrail: `ActDefinition.duplicate_deep()` required when copying act definitions — shallow copy produces shared `FlagAssignment` references

---

## Acceptance Criteria

*From GDD `design/gdd/scene-act.md`, scoped to this story:*

- [ ] `set_flag("key", true)` → `has_flag("key")` returns `true`
- [ ] `set_flag("key", 42)` → `get_flag_value("key")` returns `42` (int)
- [ ] `clear_flag("key")` → `has_flag("key")` returns `false`
- [ ] Dot-notation composite key (`"show.interested.marco_ruiz.cop_car_1986"`) stores and retrieves without path confusion
- [ ] `act_show_completed()` increments `current_act` from N to N+1
- [ ] `act_show_completed()` at `current_act == 5` → `current_act` stays at `5` (no overflow)
- [ ] `act_show_completed()` applies `ActDefinition.flags_on_enter` for the new act (flags written to `world_state`)
- [ ] `ActDefinition.duplicate_deep()` produces independent `FlagAssignment` instances — mutating the duplicate does not affect the original
- [ ] `get_next_bark(scene_id, npc_id)` returns bark keys in sequential authored order
- [ ] `get_next_bark(scene_id, npc_id)` returns `""` when all bark entries in the rotation are exhausted
- [ ] `cleanup_expired_show_flags()` removes all `"show.interested.*"` keys from `world_state` whose act metadata refers to past acts; no crash when no show flags exist

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- **`world_state` key type**: use `String`, never `StringName`. Dot-notation composite keys require string concatenation (`"show.interested." + npc_id + "." + artwork_id`). `StringName` concatenation is syntactically awkward and not idiomatic GDScript for this pattern.
- **`act_show_completed()` cap**: guard as `current_act = min(current_act + 1, 5)` before applying `flags_on_enter`. Never raise an error for calling at act 5 — silently no-op the increment but still apply flags (if any are defined for a theoretical "beyond act 5" transition, apply them).
- **`ActDefinition` as Resource**: declare in its own `.gd` file with `class_name ActDefinition extends Resource`. Export fields as `@export var flags_on_enter: Array[FlagAssignment]`. `FlagAssignment` similarly extends `Resource` and stores the key + value pair.
- **`duplicate_deep()` requirement**: when storing act definitions internally (e.g., in an `Array[ActDefinition]`), always call `duplicate_deep()` after loading from `.tres` to ensure in-memory instances are independent. Unit test must verify: mutate a duplicate's `FlagAssignment`; confirm source is unchanged.
- **Bark rotation cursor**: internal structure `Dictionary[String, int]` keyed by `"{scene_id}/{npc_id}"` storing the current index. `get_next_bark(scene_id, npc_id)` returns the bark key at the current index, then increments. When the index equals the bark count, returns `""`.
- **`cleanup_expired_show_flags()`**: iterate `world_state.keys()`. For keys matching `"show.interested.[act_id].*"` where `act_id` < `current_act`, call `world_state.erase(key)`. Safe to call with no show flags — empty iteration, no crash.
- `SceneActManager` must have zero `get_node()` calls into the active scene tree. Code review failure if found.

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- [Story 002]: Scene transition handshake signals (`request_transition()`, `on_scene_loaded()`, `on_scene_load_failed()`), serializer registration, and save/load round-trip

---

## QA Test Cases

*Extracted from `production/qa/qa-plan-sprint-1-2026-05-29.md` (F1-S03 unit tests — all 10 map to this story).*

**Flag API**: set, get, clear, dot-notation
- Given: Fresh `world_state` dict
- When: `set_flag("key", true)` called
- Then: `has_flag("key")` returns `true`
- Edge cases: int value (42) → `get_flag_value("key")` returns 42; `clear_flag` → `has_flag` false; dot-notation key survives round-trip without path confusion

**Act advancement**: increment + cap
- Given: `current_act = 3`
- When: `act_show_completed()` called
- Then: `current_act == 4`

- Given: `current_act = 5`
- When: `act_show_completed()` called
- Then: `current_act == 5` (no overflow)

**flags_on_enter**: act transition flag assignment
- Given: `ActDefinition` for act 4 with `flags_on_enter: [FlagAssignment("act4_started", true)]`
- When: `act_show_completed()` called at `current_act = 3`
- Then: `has_flag("act4_started")` returns `true`

**Bark rotation**: sequential + exhaustion
- Given: NPC "marco" has 3 bark entries for scene "loft"
- When: `get_next_bark("loft", "marco")` called 3 times, then called again
- Then: Returns bark 0, bark 1, bark 2 in order; 4th call returns `""`

**ActDefinition duplicate_deep independence**:
- Given: `ActDefinition` with one `FlagAssignment`
- When: Duplicate created via `duplicate_deep()`, its `FlagAssignment` mutated
- Then: Original `FlagAssignment` unchanged

**cleanup_expired_show_flags**:
- Given: `world_state` contains `"show.interested.act2.marco.cop_car"` and `current_act = 3`
- When: `cleanup_expired_show_flags()` called
- Then: Key removed from `world_state`; current-act and future-act keys untouched; no crash on empty flag set

**Named test functions (from QA plan — `tests/unit/scene_act/scene_act_manager_test.gd`):**
- `test_set_flag_then_has_flag_returns_true`
- `test_set_flag_int_then_get_flag_value_returns_int`
- `test_clear_flag_then_has_flag_returns_false`
- `test_act_show_completed_increments_current_act`
- `test_act_show_completed_at_act_5_does_not_exceed_5`
- `test_act_show_completed_writes_flags_on_enter`
- `test_get_next_bark_returns_sequential_keys`
- `test_get_next_bark_returns_empty_when_rotation_exhausted`
- `test_cleanup_expired_show_flags_removes_past_act_keys`
- `test_act_definition_duplicate_deep_independent_instances`

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `tests/unit/scene_act/scene_act_manager_test.gd` — all 10 named tests must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None (first SceneActManager story)
- Unlocks: Story 002 (transition handshake and serializer require the flag API and act state to exist)

---

## Completion Notes
**Completed**: 2026-06-05
**Criteria**: 11/11 passing — all ACs auto-verified by test suite (20/20 tests)
**Deviations**:
- ADVISORY: Story-002 stubs (`request_transition`, `on_scene_loaded`, `on_scene_load_failed`, `_serialize`, `_deserialize`) present and clearly marked TODO(Story-002) — intentional and correct
- ADVISORY: `get_acts_until_departure` stub added returning -1 — ADR-0003 lists it in Key Interfaces but no story assigned; logged as tech debt
- ADVISORY: `_bark_keys: Dictionary[String, Array]` kept untyped — `Dictionary[String, Array[String]]` not supported in Godot 4.7 beta; logged as tech debt
- NOTED: Code review also fixed `NpcSystem._check_flag` arity mismatch (latent runtime bug) and updated `mock_scene_act_manager.gd` signature — valid cross-system corrections applied this session
**Test Evidence**: Logic story — `tests/unit/scene_act/scene_act_manager_test.gd` — 20/20 PASSED (154ms); all 10 QA-plan named functions present
**Code Review**: Complete — /code-review ran this session; verdict APPROVED after required fixes (signal doc transposition, NpcSystem arity bug, get_acts_until_departure stub, act-5 guard, push_error for corrupt SceneDefinition)
