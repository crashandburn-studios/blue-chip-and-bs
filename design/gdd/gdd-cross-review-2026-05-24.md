# Cross-GDD Review Report

**Date**: 2026-05-24
**GDDs Reviewed**: 9 (all MVP-tier)
**Systems Covered**: Dialogue, Artwork, NPC/Character, Scene/Act, Location/Navigation, Loft/Wall, Show Outcome, Save/Load, UI System
**Registry pre-loaded**: 2 formulas, 6 constants
**Previous review**: `gdd-cross-review-2026-05-05.md` (covered 4 of 9 GDDs — superseded by this report)

---

## Pre-existing Issues — Confirmed Resolved

All cross-GDD updates from previous sessions and the OQ-SL-4 propagation work are confirmed applied:

| Update | Status |
|---|---|
| X-LOC-1: NPC API table fixed (no `world_state` param) | ✅ Applied |
| X-LOC-2: Location/Navigation added to npc-character.md Dependencies | ✅ Applied |
| X-LOC-3: Location/Navigation added to scene-act.md Dependencies | ✅ Applied |
| X-LOC-4: `available_location_ids` annotated "authoring-reference only" | ✅ Applied |
| X-LW-1: `wall_reactions[]` → `loft_reactions[]` in npc-character.md | ✅ Applied |
| X-LW-2: `hung_in_act: int = 0` added to artwork-system.md Layer C | ✅ Applied |
| X-LW-3: `arrangement_clue: ArrangementClue = null` added to Layer B | ✅ Applied |
| X-SO-1: `show_reactions`, `trust_band_barks`, `decline_trust_threshold` added to NPC Layer H | ✅ Applied |
| X-SO-2: `act_show_completed(show_type_id, outcome_quality)` defined in Scene/Act | ✅ Applied |
| OQ-SL-4: `npc_state`, `artwork_state`, `show_interest_state` serializer keys cross-propagated | ✅ Applied |
| Trust constants (WARM/COLD thresholds) — registry matches all GDD references | ✅ Consistent |
| ARTWORK_STREET_CRED_MAX, ARTWORK_CONTROVERSY_MAX — registry matches SO-F2 denominators | ✅ Consistent |
| **W-1 (asking_price double-application)** | ✅ **RESOLVED BY DESIGN** |

**W-1 resolution**: Show Outcome SO-F1 defines `P_resist = clamp((asking_price / expected_price) − 1.0, 0.0, 0.30)` where `expected_price = asking_price × act_price_multiplier`. Since `act_price_multiplier ≥ 1.0` always in MVP, `P_resist = 0` for all pieces. The formula is live and correct; it activates only if market_value tracking diverges from asking_price in future systems. Documented in AC-22. **W-1 closed — no action required.**

---

## Consistency Issues

### Blocking
*None.*

### Warnings (resolve before implementation)

**⚠️ W-NEW-1 — `suppress_nameplate_on_return` defined in ui-system.md but absent from location-navigation.md**

`ui-system.md` Rule 6 states: "The loft Location resource has `suppress_nameplate_on_return: bool = true` (defined in the Location/Navigation System)." This property does not exist in `location-navigation.md`.

- **Action**: Add `suppress_nameplate_on_return: bool = false` to `LOC-S1 LocationDefinition` schema in `location-navigation.md`, set to `true` on the loft `LocationDefinition`. Add corresponding Acceptance Criterion.
- **Priority**: Before Location/Navigation implementation.

---

**⚠️ W-NEW-2 — `SaveSystem.is_saving()` in ui-system.md Dependencies table contradicts GDD text**

The Dependencies table lists `SaveSystem.is_saving()` but Rule 6 of the same GDD explicitly states the UI System has no dependency on `SaveSystem` internals — the duplicate-save guard moved to `GameCoordinator` during the review session. The Dependencies table was not updated to match.

- **Action**: Remove `SaveSystem.is_saving()` from the ui-system.md Dependencies table. Retain `SaveSystem.has_save()`, `save_completed`, `save_failed`, `load_failed`.
- **Priority**: Before UI implementation. 1-line table edit.

---

**⚠️ W-NEW-3 — Stale "not yet authored" markers in three GDDs**

| GDD | Stale reference |
|---|---|
| `location-navigation.md` | "UI System *(GDD not yet authored)*" |
| `loft-wall.md` downstream | "Show Outcome System (`…show-outcome.md` — not yet authored)" |
| `loft-wall.md` downstream | "UI System (`…ui-system.md` — not yet authored)" |

- **Action**: Update these three annotations to link to the existing GDDs and remove "not yet authored".
- **Priority**: Non-blocking. Cosmetic.

---

**⚠️ W-NEW-4 — ui-system.md Art Bible §8 dependency note still says pending**

`ui-system.md` Art Bible dependency note: "§8 — canvas resolution 800×600 → 1024×768 (pending)". Patch applied 2026-05-24.

- **Action**: Update to "§8 — canvas resolution patched 2026-05-24 ✅".
- **Priority**: Non-blocking. 1-line edit.

---

## Game Design Issues

### Blocking
*None.*

### Warnings
*None.*

### Notes

**Pillar alignment**: All 9 MVP systems have clear, non-competing pillar assignments. Pillar 2 ("The Loft Tells Your Story") is intentionally served primarily by Loft/Wall, with Show Outcome as its consequence engine (WallSnapshot consumption). No pillar drift detected.

**Trust economy**: Sole meaningful resource in MVP. Sources and sinks are balanced — no unbounded accumulation, no dominant strategy. Each NPC opens distinct artwork acquisition paths.

**Cognitive load**: ~2 systems simultaneously active during core play (Dialogue + Loft/Wall). All other systems operate passively or at session boundaries. Well within threshold.

---

## Cross-System Scenario Walkthroughs

**Scenario 1 — Show Night End-to-End**
Chain: UI hotspot → `ShowOutcomeManager` → `WallArrangementManager.build_snapshot()` → Show Outcome formulas → Dialogue sessions → `act_show_completed()` → Save (Trigger 3) → act boundary → NPC reload.

`WallSnapshot` is the well-specified contract between Loft/Wall and Show Outcome. Show Outcome state machine (HOSTING → RESOLVING → IDLE) prevents re-entrant saves. Trust deltas capped at ±20 per `trust_delta_cap`. **No blocking issues.**

**Scenario 2 — Act Advancement**
Chain: `act_show_completed` → `try_advance_act()` → `act_boundary_entered` → NPC reload → Location/Navigation refresh → Save (Trigger 1).

Save fires after reload completes (Save/Load GDD Rule 4). NPC departure persists via `npc_state` serializer. **No blocking issues.**

**Scenario 3 — Show Night Trust Delta**
Show Outcome Rule 9 writes `DialogueMemory.set_trust(npc_id, delta)` → `trust_delta_cap = ±20` applied → `trust_stored` updated for next session. Registry-confirmed cross-system contract (source: dialogue-system.md, referenced_by: show-outcome.md). **No blocking issues.**

---

## GDDs Flagged for Revision

| GDD | Reason | Type | Priority |
|---|---|---|---|
| `location-navigation.md` | Add `suppress_nameplate_on_return: bool` to LOC-S1 schema + AC | Consistency | Before implementation |
| `ui-system.md` | Remove `SaveSystem.is_saving()` from Dependencies table; update Art Bible §8 note | Consistency | Before implementation |
| `loft-wall.md` | Update 2× stale "not yet authored" downstream references | Cosmetic | Non-blocking |

---

## Verdict: PASS

9 of 9 MVP GDDs reviewed. No blocking consistency issues. No blocking design theory issues. All cross-GDD updates from all previous sessions are confirmed applied. Old W-1 resolved by design. Four non-blocking warnings, all addressable in under 10 minutes before implementation begins.

**The MVP design set is coherent and ready for architecture (Technical Setup phase).**
