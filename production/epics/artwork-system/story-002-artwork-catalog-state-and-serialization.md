# Story 002: Ownership State Machine + Curse System + Serializer Registration

> **Epic**: Artwork System
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: ~4-5 hours
> **Manifest Version**: N/A — control manifest not yet created (pre-implementation)
> **Last Updated**: 2026-05-29

## Context

**GDD**: `design/gdd/artwork-system.md`
**Requirement**: `TR-ART-004`, `TR-ART-005`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0005: Artwork System Architecture (primary); ADR-0002: Save/Load System (secondary — serializer registration pattern)
**ADR Decision Summary**: Ownership state progresses through `UNCLAIMED → NEGOTIATING → OWNED_AVAILABLE / OWNED_DISPLAYED → SOLD or LOST_UNREACHABLE`. NEGOTIATING is volatile and collapses to UNCLAIMED on save/load. `ArtworkCatalog` registers its serializer with `SaveSystem` under key `"artwork_catalog"` in `_ready()`. Layer C (runtime state only) is serialized — Layers A and B are re-read from JSON on load, never from save data.

**Engine**: Godot 4.7 (target) | **Risk**: MEDIUM
**Engine Notes**: `FileAccess.store_string()` returns `bool` in 4.4+ (was `void`). This is `SaveSystem`'s responsibility (ADR-0002), not `ArtworkCatalog`'s. However, `_serialize()` output must be a `Dictionary[String, Variant]` containing only JSON-serializable types — verify no `Object` or `RefCounted` references leak into the payload.

**Control Manifest Rules (this layer)**:
- Required: Signal-first cross-system communication — no Autoload may call `get_node()` into the active scene tree
- Forbidden: `ArtworkCatalog` must never own save I/O — register a serializer with `SaveSystem`, do not call `FileAccess` directly
- Forbidden: Only `ArtworkCatalog.mark_artwork_sold()` may set `ownership_state == SOLD`; `ShowOutcomeManager` calls this method, it does NOT set state directly
- Guardrail: None configured yet (manifest pre-implementation)

---

## Acceptance Criteria

*From GDD `design/gdd/artwork-system.md`, scoped to this story:*

- [ ] **AC-ART-008**: An item with `ownership_state == NEGOTIATING` at save time deserializes as `UNCLAIMED` — NEGOTIATING state is never written to the save file
- [ ] **AC-ART-009**: LOST states (`LOST_UNREACHABLE`, `SOLD`) are terminal — no setter accepts a non-LOST/non-SOLD target for an item already in those states; `push_warning()` logged, no crash
- [ ] **AC-ART-011**: `ArtworkCatalog.get_curse_magnitude_sum()` returns the sum of `curse_magnitude` across all `is_cursed == true` items with delivery triggered; minimum returned value when at least one triggered cursed item exists is `1` (floor)
- [ ] **AC-ART-012**: After `ArtworkCatalog._ready()`, `SaveSystem.has_serializer("artwork_catalog")` returns `true`; Layer C state survives a full serialize → write → read → deserialize cycle with all Layer A fields unchanged
- [ ] `mark_artwork_sold(id)` sets `ownership_state == SOLD` for the named item
- [ ] `mark_artwork_sold(id)` is idempotent — second call on already-SOLD item is a no-op; no second signal emitted
- [ ] `mark_artwork_sold("unknown_id")` → `push_error()` called; no exception thrown
- [ ] `mark_artwork_sold(id)` does NOT clear `wall_slot_id` or `current_location`
- [ ] `_serialize()` output contains only Layer C fields — payload has no `title`, `artist_id`, `asking_price`, or any other Layer A/B data
- [ ] ⚠ **AC-ART-010** (cursed artwork deniable NPC remark timing) — **DEFERRED to Feature layer sprint**: requires `NpcSystem` + `ShowOutcomeManager` integration; out of scope for Foundation layer

---

## Implementation Notes

*Derived from ADR-0005 and ADR-0002 Implementation Guidelines:*

- **Ownership state enum** (define in `ArtworkItem` or a shared enum file):
  `UNCLAIMED`, `NEGOTIATING`, `OWNED_AVAILABLE`, `OWNED_DISPLAYED`, `SOLD`, `LOST_UNREACHABLE`
- **NEGOTIATING is volatile**: `_serialize()` must emit `"UNCLAIMED"` for any item currently in `NEGOTIATING`. Do not write `"NEGOTIATING"` to the save payload under any code path.
- **LOST / SOLD states are terminal**: implement as a guard in the ownership-state setter — if `current_state in [SOLD, LOST_UNREACHABLE]`, call `push_warning()` and return without changing state.
- **`mark_artwork_sold(id)` ownership**: this method lives on `ArtworkCatalog`, not `ArtworkItem`. It calls `artwork_item._set_ownership_state(SOLD)` internally. The single-writer invariant: only `ArtworkCatalog.mark_artwork_sold()` may transition an item to `SOLD`. `ShowOutcomeManager` calls this method — it does NOT set state directly.
- **Curse magnitude** (`ArtworkCatalog.get_curse_magnitude_sum()`): iterate all items where `is_cursed == true` and sum `curse_magnitude`. If the sum is 0 but at least one cursed item has delivery triggered, floor the result to 1. The delivery-triggered flag is a separate Layer C field (`curse_delivery_triggered: bool`).
- **Serializer registration pattern** (ADR-0002 §Registration):
  ```gdscript
  func _ready() -> void:
      SaveSystem.register_serializer("artwork_catalog", _serialize, _deserialize)
  ```
  `_serialize()` returns `Dictionary[String, Variant]` — only Layer C data, keyed by `artwork_id`.
  `_deserialize(data)` applies Layer C data to the already-loaded catalog. Layer A/B are NOT in the save file — they are re-read from JSON at startup each time.
- Duplicate `register_serializer` key → asserts in debug builds. Do not call `register_serializer` from more than one location.
- `ArtworkCatalog` must never call `get_node()` on any system except the `SaveSystem` autoload reference (via global name, not path). All signal routing goes through `GameCoordinator`.
- `DirAccess.make_dir_recursive("user://save/")` is `SaveSystem`'s responsibility — do not call it from `ArtworkCatalog`.

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- [Story 001]: ArtworkItem data model, ArtworkCatalog load API, discovery state gates, and pricing formulas
- [Feature layer sprint]: AC-ART-010 — cursed artwork deniable NPC remark timing (requires NpcSystem + ShowOutcomeManager; both are out of scope for Foundation layer)

---

## QA Test Cases

*Extracted from `production/qa/qa-plan-sprint-1-2026-05-29.md` (F1-S01, Story 002 subset).*

**AC-ART-008**: NEGOTIATING collapses to UNCLAIMED on deserialize
- Given: Serializer payload where one item has `ownership_state = "NEGOTIATING"`
- When: `_deserialize(payload)` called on `ArtworkCatalog`
- Then: That item's `ownership_state == UNCLAIMED`
- Edge cases: All other states (`UNCLAIMED`, `OWNED_AVAILABLE`, `OWNED_DISPLAYED`, `SOLD`) round-trip unchanged; `NEGOTIATING` is the only collapsing state

**AC-ART-009**: LOST / SOLD states are terminal
- Given: Item with `ownership_state == LOST_UNREACHABLE`
- When: Setter called with any non-LOST target state
- Then: `ownership_state` unchanged; `push_warning()` logged; no exception thrown
- Edge cases: Verify SOLD is also terminal; verify LOST → LOST (no-op) is valid without warning

**AC-ART-011**: Curse magnitude floor = 1
- Given: Two cursed artworks with `is_cursed = true`, `curse_delivery_triggered = true`, `curse_magnitude = 0`
- When: `ArtworkCatalog.get_curse_magnitude_sum()` called
- Then: Returns `1` (floor applied since triggered cursed items exist)
- Edge cases: Non-zero magnitudes → sum returned (no floor applied unless sum is 0); no cursed artworks → `0`; cursed artworks with `curse_delivery_triggered = false` → excluded from sum

**AC-ART-012a**: Serializer registration
- Given: `ArtworkCatalog._ready()` has completed
- When: `SaveSystem.has_serializer("artwork_catalog")` queried
- Then: Returns `true`

**AC-ART-012b**: Layer C round-trip preserves state, Layer A unchanged
- Given: Catalog loaded; set `discovery_state = SCOUTED_IN_PERSON` and `ownership_state = OWNED_AVAILABLE` on one item
- When: `_serialize()` called, then `_deserialize()` called on a fresh catalog load
- Then: Layer C state (`discovery_state`, `ownership_state`) matches pre-serialize values; `title`, `asking_price`, and all other Layer A fields are unchanged and sourced from JSON

**`_serialize()` omits Layer A/B fields**:
- Given: Any item in the catalog
- When: `_serialize()` called
- Then: Payload dict has no key `"title"`, `"artist_id"`, `"asking_price"`, `"short_label"`, or any other Layer A/B field name

**Named test functions (from QA plan — unit, `tests/unit/artwork_catalog/artwork_catalog_test.gd`):**
- `test_negotiating_collapses_to_unclaimed_on_deserialize` — AC-ART-008
- `test_serialize_omits_layer_a_b_fields` — `_serialize()` payload contains no Layer A/B keys
- `test_curse_magnitude_floor_returns_one_when_sum_zero` — AC-ART-011
- `test_mark_artwork_sold_sets_ownership_sold` — `mark_artwork_sold(id)` → `SOLD`
- `test_mark_artwork_sold_is_idempotent` — second call is no-op; no second signal
- `test_mark_artwork_sold_unknown_id_pushes_error_no_crash` — `push_error()` called; no exception
- `test_mark_artwork_sold_does_not_clear_wall_slot` — `wall_slot_id` and `current_location` unchanged

**Named test functions (from QA plan — integration, `tests/integration/save_load/artwork_catalog_serializer_test.gd`):**
- `test_serializer_registered_under_artwork_catalog_key` — AC-ART-012a
- `test_layer_c_round_trip_preserves_state` — AC-ART-012b

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `tests/unit/artwork_catalog/artwork_catalog_test.gd` — 7 new test functions added to the existing file (must pass alongside Story 001 tests)
- `tests/integration/save_load/artwork_catalog_serializer_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 001 must be DONE (`ArtworkItem` and `ArtworkCatalog` must exist in `src/`)
- Unlocks: F1-S04 SaveLoadManager (confirms serializer registration pattern works end-to-end with a real registrant)
