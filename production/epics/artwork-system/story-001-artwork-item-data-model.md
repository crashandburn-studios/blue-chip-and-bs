# Story 001: ArtworkItem Data Model + ArtworkCatalog Load API + Discovery State Gates

> **Epic**: Artwork System
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: ~3-4 hours
> **Manifest Version**: N/A — control manifest not yet created (pre-implementation)
> **Last Updated**: 2026-06-05

## Context

**GDD**: `design/gdd/artwork-system.md`
**Requirement**: `TR-ART-001`, `TR-ART-002`, `TR-ART-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Artwork System Architecture
**ADR Decision Summary**: `ArtworkItem` is a `RefCounted` with three layers — Layer A (permanent identity: immutable after load), Layer B (social metadata: immutable after load), Layer C (runtime state: mutable, serialized). `ArtworkCatalog` is the third Autoload; it loads all artwork from JSON at `_ready()`, exposes a `Dictionary[String, ArtworkItem]`, and enforces discovery-state gates on all field access.

**Engine**: Godot 4.7 (target) | **Risk**: MEDIUM
**Engine Notes**: `Dictionary[String, ArtworkItem]` typed dictionary is post-cutoff (4.4+) — confirmed working per ADR-0005. Inspector display may differ from 4.3 docs; verify in editor before assuming broken. All GDScript 4.x `@export` annotations carry forward unchanged in 4.7.

**Control Manifest Rules (this layer)**:
- Required: Signal-first cross-system communication — no Autoload may call `get_node()` into the active scene tree
- Forbidden: `ArtworkCatalog` calling `get_node()` on any other system — code review failure
- Guardrail: None configured yet (manifest pre-implementation)

---

## Acceptance Criteria

*From GDD `design/gdd/artwork-system.md`, scoped to this story:*

- [ ] **AC-ART-001**: Layer A (permanent identity) and Layer B (social metadata) fields are identical before and after a `process_frame` cycle — no mutation path exists on ArtworkItem
- [ ] **AC-ART-002**: If `minimum_price` in source JSON exceeds `asking_price`, it is clamped to `asking_price` on load; a warning is logged via `push_warning()`
- [ ] **AC-ART-003**: `minimum_price` defaults to `floor(asking_price × 0.65)` when not authored; formula produces a correct integer result for non-round `asking_price` values
- [ ] **AC-ART-004**: `market_value` update: `clamp(current_market_value × multiplier, $10, asking_price × 10.0)` — verified at boundary values ($10 floor, asking_price × 10 cap)
- [ ] **AC-ART-005**: Item with `discovery_state == UNKNOWN` returns `null` for all field access except `artwork_id`; no crash on any getter call
- [ ] **AC-ART-006**: Item with `discovery_state == SCOUTED_REMOTE` exposes only `short_label` and `artist_id`; all other Layer B fields return `null`
- [ ] **AC-ART-007**: Item with `discovery_state == SCOUTED_IN_PERSON` exposes full Layer A + B access and unlocks the acquisition flow
- [ ] `get_artwork(id)` returns a valid `ArtworkItem` for a known ID, `null` for an unknown ID — no crash in either case
- [ ] `get_all_artwork()` returns all loaded items
- [ ] `get_owned_displayed()` returns only items with `ownership_state == OWNED_DISPLAYED`
- [ ] JSON with unknown `artist_id` → artwork loads successfully; `push_warning()` called, no crash

---

## Implementation Notes

*Derived from ADR-0005 Implementation Guidelines:*

- `ArtworkItem` extends `RefCounted` (not `Node`). Zero scene-tree coupling.
- **Layer A + B fields**: set once in `_init()` from the JSON dict. No setter methods. Enforce by declaring all Layer A/B fields as `var` with no `set()` block — never mutate after construction.
- **Layer C fields** (`discovery_state`, `ownership_state`, `wall_slot_id`, `current_location`, `is_cursed`, `curse_magnitude`): mutable via explicit setter methods.
- **Autoload position**: ArtworkCatalog is third in load order: `SaveSystem → SceneActManager → ArtworkCatalog → NpcSystem → LocationManager → WallArrangementManager → ShowOutcomeManager → UIManager`. Register in `project.godot` in this order.
- Load all artwork JSON files from the configured artwork data directory in `ArtworkCatalog._ready()`. Store as `Dictionary[String, ArtworkItem]` keyed by `artwork_id`.
- **`minimum_price` load logic** (in `ArtworkItem._init()`):
  1. If authored `minimum_price` > `asking_price`: set to `asking_price`; call `push_warning()`
  2. If not authored (absent from JSON): set to `floor(asking_price × 0.65)`
- **Discovery state enum values**: `UNKNOWN`, `SCOUTED_REMOTE`, `SCOUTED_IN_PERSON`. These are distinct from ownership state.
- **Gate pattern**: each public getter for Layer A/B fields checks `discovery_state` and returns `null` (or `StringName("")` for StringName fields) if insufficient access. Use `null` returns — not `assert`. Discovery gates must never crash.
- `ArtworkCatalog` must never call `get_node()` on any other Autoload or scene node. Cross-system calls are a code review failure at this layer.

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- [Story 002]: Ownership state transitions (`mark_artwork_sold()`, NEGOTIATING volatile collapse), curse magnitude system, serializer registration, and Layer C round-trip save/load

---

## QA Test Cases

*Extracted from `production/qa/qa-plan-sprint-1-2026-05-29.md` (F1-S01 unit tests, Story 001 subset).*

**AC-ART-001**: Layer A/B immutability snapshot
- Given: ArtworkItem loaded from JSON
- When: All Layer A/B read APIs called; one `process_frame` elapses
- Then: `asking_price`, `title`, `artist_id`, and all other Layer A/B fields are unchanged
- Edge cases: Assign item to a local variable and mutate the var — original item must be unchanged (RefCounted value semantics)

**AC-ART-002**: minimum_price clamped when authored exceeds asking_price
- Given: JSON artwork entry with `minimum_price` > `asking_price`
- When: ArtworkItem constructed
- Then: `item.minimum_price == item.asking_price`; `push_warning` was called
- Edge cases: `minimum_price == asking_price` → no clamp, no warning; `minimum_price < asking_price` → unchanged, no warning

**AC-ART-003**: minimum_price formula (default derivation)
- Given: JSON artwork entry without a `minimum_price` field; `asking_price = 1000`
- When: ArtworkItem constructed
- Then: `item.minimum_price == 650` (`floor(1000 × 0.65)`)
- Edge cases: Non-round `asking_price` (e.g. `999`) → `floor(999 × 0.65) = floor(649.35) = 649`

**AC-ART-004**: market_value formula boundary values
- Given: Various combinations of current market value, multiplier, and asking_price
- When: `update_market_value(multiplier)` called
- Then: Result is `clamp(current × multiplier, 10, asking_price × 10.0)`
- Edge cases: Result below $10 → clamped to 10; result above `asking_price × 10` → clamped to cap; result in normal range → raw formula result

**AC-ART-005**: UNKNOWN discovery gate
- Given: ArtworkItem with `discovery_state == UNKNOWN`
- When: Any Layer A or B field getter called
- Then: Returns `null` (or `StringName("")` for StringName fields); no crash; `artwork_id` accessor still returns the ID
- Edge cases: Exercise all field getters systematically — none may crash

**AC-ART-006**: SCOUTED_REMOTE gate
- Given: ArtworkItem with `discovery_state == SCOUTED_REMOTE`
- When: Field getters called
- Then: `short_label` and `artist_id` return values; all other Layer B fields return `null`

**AC-ART-007**: SCOUTED_IN_PERSON gate
- Given: ArtworkItem with `discovery_state == SCOUTED_IN_PERSON`
- When: Field getters called
- Then: All Layer A + B fields return their authored values; acquisition flow available

**Named test functions (from QA plan — `tests/unit/artwork_catalog/artwork_catalog_test.gd`):**
- `test_get_artwork_valid_id_returns_item` — `get_artwork("marco_cop_car_1986")` returns ArtworkItem with correct Layer A values
- `test_get_artwork_unknown_id_returns_null` — `get_artwork("unknown")` returns null, no crash
- `test_layer_a_b_immutable_after_process` — snapshot all Layer A/B values; confirm unchanged after one frame
- `test_minimum_price_clamped_when_exceeds_asking_price` — authored `minimum_price > asking_price` → clamped + warning
- `test_get_owned_displayed_returns_only_owned_displayed` — filter method returns only `OWNED_DISPLAYED` items
- `test_artist_id_invalid_npc_logs_warning_not_crash` — unknown `artist_id` in JSON → artwork loads; warning logged

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `tests/unit/artwork_catalog/artwork_catalog_test.gd` — must exist and pass

*(Stub already exists with 6 tests against `ArtworkItemStub` inner class. Replace stub import with real `ArtworkItem` once `src/systems/artwork/artwork_item.gd` exists. Delete the inner class stub at that time. Add test functions for ACs 003/004/005/006/007 during implementation.)*

**Status**: [ ] Not yet complete (stub exists; full tests pending implementation)

---

## Dependencies

- Depends on: None
- Unlocks: Story 002 (requires ArtworkItem and ArtworkCatalog to be implemented)

---

## Completion Notes
**Completed**: 2026-06-05
**Criteria**: 11/11 passing (all ACs auto-verified by test suite)
**Deviations**:
- ADVISORY: `DISCOVERY_ACQUIRED` (4th discovery state `"ACQUIRED"`) added to `ArtworkItem` beyond ADR-0005's three-state spec. Semantically correct — owned artworks grant full visibility. Logged as tech debt; ADR-0005 constants block should be updated. Test coverage added (`test_discovery_gate_acquired_exposes_all_layer_ab`).
- ADVISORY: Story AC references `get_all_artwork()` but ADR-0005 and implementation provide `get_all_ids()`. Name mismatch in story text only.
- NOTED: `class_name ArtworkCatalog` not applicable — Godot 4 disallows `class_name` matching an Autoload singleton name. `preload` pattern in tests is the correct Godot idiom.
**Test Evidence**: Logic story — `tests/unit/artwork_catalog/artwork_catalog_test.gd` — 56/56 PASSED (403ms)
**Code Review**: Complete — /code-review run this session; required fixes applied (Variant typing, NpcSystem API, gate getter refactor, asking_price guard, docstring accuracy)
