# Architecture Review Report — 2026-05-26

| Field | Value |
|---|---|
| **Date** | 2026-05-26 |
| **Mode** | `/architecture-review consistency` (re-run of 2026-05-25 review to verify conflict resolution) |
| **Engine** | Godot 4.7 (target — feature-complete beta; ~June 2026 final) |
| **GDDs Reviewed** | 9 MVP GDDs — summaries indexed; not full-read in consistency mode |
| **ADRs Reviewed** | 9 (all Accepted: ADR-0001 through ADR-0009) |
| **Specialist Consulted** | None — consistency-mode re-run; no new engine surface area introduced |

---

## Verdict: **CONCERNS**

The four blocking conflicts from `architecture-review-2026-05-25.md` (CONFLICT-1, CONFLICT-2, CONFLICT-3, CONFLICT-5) are all **RESOLVED**. The ADR set is structurally consistent at the surfaces that were amended.

However, the scan surfaced **CONFLICT-6** — a missed amendment of the same pattern as CONFLICT-2. ADR-0008 specifies `ArtworkCatalog.mark_artwork_sold()` as an additive method to ADR-0005, but ADR-0005's Key Interfaces section was not updated when CONFLICT-2 was being resolved. ADR-0008 is now Accepted while depending on an undocumented method in ADR-0005 (also Accepted). This is BLOCKING and must be resolved before implementation.

Two non-blocking findings (CONFLICT-7 untyped `arrangement_clue`; CONFLICT-4 architecture.md API surface drift, now expanded with a duplicate Autoload entry introduced during the CONFLICT-1 fix) are documentation cleanup and do not gate implementation.

---

## Resolution Verification (Prior Conflicts)

### ✅ CONFLICT-1 — Serializer Key Naming Divergence — RESOLVED

ADR-0002 §Date line 8 records the rename. ADR-0002 §Validation Criteria line 281 explicitly enumerates all 8 keys. ADR-0005..0008 use their matching keys without contradiction.

| Key | Owner | Verified |
|---|---|---|
| `dialogue_memory` | ADR-0001 / DialogueMemory | ✅ |
| `scene_act` | ADR-0003 / SceneActManager | ✅ |
| `npc_state` | ADR-0004 / NpcSystem | ✅ |
| `artwork_catalog` | ADR-0005 / ArtworkCatalog | ✅ |
| `location_manager` | ADR-0006 / LocationManager | ✅ |
| `wall_arrangement` | ADR-0007 / WallArrangementManager | ✅ |
| `show_outcome` | ADR-0008 / ShowOutcomeManager | ✅ |
| `show_interest_state` | ADR-0008 / ShowOutcomeManager | ✅ |

architecture.md §"Save / Load Path" (lines 285-298) lists all 8 keys correctly.

### ✅ CONFLICT-2 — ADR-0003 Missing APIs — RESOLVED

ADR-0003 §Date line 8 records the additive update. The five required APIs are present:

| API | ADR-0003 location | Consumer |
|---|---|---|
| `func on_scene_loaded() -> void` | line 154 | ADR-0006 §Migration Plan |
| `func on_scene_load_failed() -> void` | line 155 | ADR-0006 §Migration Plan |
| `signal scene_transition_complete(location_id: StringName)` | line 167 | ADR-0006 |
| `signal scene_transition_failed()` | line 168 | ADR-0006 |
| `signal bark_triggered(npc_id: StringName, text: String, duration: float)` | line 171 | ADR-0009 |

ADR-0003 §Validation Criteria adds rows 275-277 to test the new APIs; §GDD Requirements Addressed adds rows for location-navigation and ui-system; §Related Decisions references the amendment.

### ✅ CONFLICT-3 — WallArrangementManager Method Name Mismatch — RESOLVED

ADR-0007 §Date line 8 records the §Requirements correction (`evaluate_loft_reactions(npc_id)` replaces the stale `evaluate_arrangement_unlocks()`). ADR-0008 §Date line 8 records its reciprocal cleanup — §Depends On now references only `build_snapshot() -> WallSnapshot` and explicitly notes that `evaluate_loft_reactions(npc_id)` is called by the NPC arrival handler, not by ShowOutcomeManager. §Related Decisions line 543 confirms the contract.

### ✅ CONFLICT-5 — ADR-0009 Scene-Load Model — RESOLVED

ADR-0009 §Date line 8 records the SceneContainer pattern adoption. The architecture diagram (lines 62-89) shows `SceneContainer` as an empty `Node` sibling to UIManager under GameCoordinator. §Key Interfaces — GameCoordinator (lines 99, 133-139) replaces `change_scene_to_file()` with `load() + instantiate() + add_child()` on `_scene_container`. §Migration Plan (lines 342-356) specifies the `res://main.tscn` structure and introduces a `GameScene` base class that calls `SceneActManager.on_scene_loaded()` from each game scene's `_ready()`.

Engine specialist Findings S1 (MOUSE_FILTER_IGNORE language) and S2 (`gui_input` vs `_unhandled_input` constraint for dismiss-on-click) are both incorporated — see ADR-0009 §Decision lines 56, §Key Interfaces lines 209-215, §Risks lines 308-309.

---

## New Findings

### 🔴 CONFLICT-6 — ADR-0005 Missing `mark_artwork_sold()` (BLOCKING)

**Type**: Integration contract — identical pattern to resolved CONFLICT-2
**ADRs**: ADR-0008 ↔ ADR-0005
**Severity**: BLOCKING

ADR-0008 §"ArtworkCatalog Additive Update" lines 374-385 defines:

```gdscript
func mark_artwork_sold(artwork_id: String) -> void:
    var artwork: ArtworkItem = get_artwork(artwork_id)
    if artwork == null:
        push_error("ArtworkCatalog.mark_artwork_sold: unknown artwork_id '%s'" % artwork_id)
        return
    if artwork.ownership_state == ArtworkItem.OWNERSHIP_SOLD:
        return   # idempotent
    artwork.ownership_state = ArtworkItem.OWNERSHIP_SOLD
    # wall_slot_id is NOT cleared here — artwork stays on wall until collected
    # current_location is NOT changed — artwork stays at loft
```

ADR-0008 §Migration Plan line 517 explicitly states: "ADR-0005 / ArtworkCatalog: Add `mark_artwork_sold(artwork_id: String) -> void` method." ADR-0008 §Validation Criteria line 531 references it for SO-F2 ownership transitions.

**ADR-0005 §Key Interfaces (lines 138-153)** and **§Validation Criteria (lines 289-300)** do NOT list this method. Only the six read methods plus `get_curse_magnitude_sum` are documented.

**Impact**: Both ADRs are Accepted. ADR-0008 strictly depends on a method that ADR-0005's contract does not advertise. A literal reading of ADR-0005 would not produce `mark_artwork_sold()`, which would block all SOLD-outcome paths in Show Outcome and break the single-writer-for-ownership_state invariant (ADR-0008 line 41: "ownership_state has a single writer (ArtworkCatalog)").

This is the same shape as CONFLICT-2, where ADR-0006 and ADR-0009 depended on APIs not yet declared in ADR-0003. The CONFLICT-2 resolution established the pattern: amend the upstream ADR. That pattern was applied to ADR-0003 but missed for ADR-0005.

**Resolution**:
1. Amend ADR-0005 §"Key Interfaces" §"`ArtworkCatalog` Autoload — public API" block to add `mark_artwork_sold(artwork_id: String)` with the documented behaviour (idempotent; pushes error on unknown ID; does not clear `wall_slot_id` or `current_location`).
2. Add a §Validation Criteria row: `mark_artwork_sold(unknown_id)` pushes error and returns without crashing; `mark_artwork_sold(id)` twice on same artwork is idempotent.
3. Add a §GDD Requirements Addressed row referencing single-writer ownership_state per `show-outcome.md` Rule 9/10.
4. Add a §Date update note pointing to this review and to ADR-0008 Migration Plan §1.
5. Add §Related Decisions reference to ADR-0008.

No code or behaviour change is required — ADR-0008 already specifies the implementation. This is documentation/contract alignment.

### 🟡 CONFLICT-7 — ADR-0005 `arrangement_clue` Still Untyped (NON-BLOCKING)

**Type**: Type-safety deferral
**ADRs**: ADR-0007 ↔ ADR-0005
**Severity**: NON-BLOCKING

ADR-0007 §"ADR-0005 Update Required" (lines 369-378) + §Migration Plan line 456 state the update: `ArtworkItem.arrangement_clue` becomes typed `ArrangementClue` once ADR-0007 defines the class.

ADR-0007 is now Accepted and `ArrangementClue` exists. ADR-0005 line 122 still reads:

```gdscript
var arrangement_clue = null          # ArrangementClue or null — type owned by Loft/Wall GDD
```

ADR-0005 §Risks line 263 (engine specialist WARN) already flags this as expected drift to be cleaned up when ADR-0007 lands. ADR-0007 has landed; the cleanup has not.

**Resolution**: Trivially amend ADR-0005 line 122 to:

```gdscript
var arrangement_clue: ArrangementClue = null   # ArrangementClue defined in ADR-0007
```

No additional engineering. Closes the static-analysis WARN at ADR-0005 line 263.

### 🟡 CONFLICT-4 — architecture.md Stale API Surface (NON-BLOCKING — carried forward + expanded)

The non-blocking documentation drift identified in `architecture-review-2026-05-25.md` is still present. A **new instance** was introduced during the CONFLICT-1 fix on 2026-05-26:

**NEW** — Autoload Load Order has a duplicate ArtworkCatalog entry:

`architecture.md` §"Autoload Load Order" lines 75-86 lists:

```
1. SaveSystem
2. SceneActManager
3. ArtworkCatalog                        ← first appearance
4. DialogueManager
5. ArtworkCatalog (registers artwork_catalog serializer)   ← duplicate
6. LocationManager
7. ShowOutcomeManager
8. WallArrangementManager
```

The canonical order per all ADRs is **7 entries** (ADR-0005 line 27: "ArtworkCatalog must be listed 3rd"; ADR-0006 line 27: "Autoload #5"; ADR-0007 line 28: "Autoload #7"; ADR-0008 line 28: "ShowOutcomeManager#6 → WallArrangementManager#7"):

```
1. SaveSystem
2. SceneActManager
3. ArtworkCatalog
4. DialogueManager
5. LocationManager
6. ShowOutcomeManager
7. WallArrangementManager
```

NpcSystem and GameCoordinator are scene nodes (not Autoloads). architecture.md line 87 correctly notes this; the numbered list above it is wrong.

**Pre-existing items** (unchanged from 2026-05-25 review):

- §"API Boundaries" §SceneActManager (lines 351-358): still shows the two-arg `set_flag(event: StringName, entity: StringName, value: float)` form. ADR-0003 §Key Interfaces (lines 137-140) uses single-key `String` API with `Variant` values.
- §"API Boundaries" §ArtworkCatalog (lines 374-378): lists `set_ownership_state` and `set_discovery_state` as write methods. ADR-0005 §Alternative C (lines 237-240) explicitly **rejected** centralized write methods; the actual write path is direct field mutation via `get_artwork()` (and `mark_artwork_sold` after CONFLICT-6 is closed).
- §"API Boundaries" §WallArrangementManager (line 428): names the snapshot method `get_wall_snapshot()`. ADR-0007 §Key Interfaces line 213 names it `build_snapshot()`.
- §"API Boundaries" §ShowOutcomeManager (line 439): names the entry point `host_show(show_type_id: StringName)`. ADR-0008 §Key Interfaces line 225 names it `begin_show()` (with a separate `can_host_show()` query at line 219).
- §"Module Ownership" §NpcSystem line 127: lists `get_loft_reactions(npc_id) -> Array[LoftReaction]`. ADR-0004 §Key Interfaces (lines 148-155) does not include this method; the canonical path is `get_character(npc_id).loft_reactions`.
- §"ADR Audit" §Quality Check table (lines 467-470): still only lists ADR-0001 and ADR-0002; should now list all 9.
- §"ADR Audit" §Traceability Coverage (lines 477-484): reports "22 covered, 44 gaps". After all 9 ADRs Accepted, coverage is 66/67 (only TR-SO-007 Economy stub remains intentionally deferred).
- §"Required ADRs" (lines 488-528): still lists ADR-0003..0009 as "must write" — they are now written and Accepted.
- §"Open Questions": OQ-1 (4.6→4.7 stamp), OQ-3 (ArtworkItem RefCounted), OQ-5 (EC-UI-02 guard via two-condition gate in ADR-0009 line 324) are all resolved in Accepted ADRs but not marked resolved here.

**Severity**: Non-blocking. Architecture.md is reference documentation; the ADRs are authoritative. Implementation should follow the ADRs. Should be updated for accuracy when convenient.

---

## Cross-ADR Conflict Detection — Other Pairs

Pairwise consistency was re-checked across all ADR pairs after the 2026-05-26 fixes. Beyond the findings above:

- **ADR-0001 ↔ ADR-0002**: Unchanged — no drift.
- **ADR-0002 ↔ ADR-0003..0008**: Serializer key set now consistent (CONFLICT-1 resolved).
- **ADR-0003 ↔ ADR-0006**: All five additive APIs present (CONFLICT-2 resolved).
- **ADR-0003 ↔ ADR-0009**: `bark_triggered` signal exists in ADR-0003; UIManager subscription path consistent.
- **ADR-0004 ↔ ADR-0007**: `CharacterDefinition.loft_reactions: Array[LoftReaction]` consistent across both. JSON-loaded RefCounted base class consistent.
- **ADR-0004 ↔ ADR-0008**: `CharacterDefinition.show_reactions`, `trust_band_barks`, `decline_trust_threshold` referenced by ADR-0008 line 25; declared in ADR-0004 lines 122-125.
- **ADR-0005 ↔ ADR-0007**: `arrangement_clue` field exists but untyped (CONFLICT-7 — non-blocking).
- **ADR-0005 ↔ ADR-0008**: `mark_artwork_sold()` not in ADR-0005 (CONFLICT-6 — blocking).
- **ADR-0006 ↔ ADR-0007/0008/0009**: `current_location_id`, `is_valid_location_id`, `get_available_locations` consistent.
- **ADR-0007 ↔ ADR-0008**: `build_snapshot() -> WallSnapshot` is the only WallArrangementManager surface consumed by ShowOutcomeManager (CONFLICT-3 resolved).
- **ADR-0009 ↔ ADR-0002**: Save modal layer assignment (CanvasLayer 40), `save_completed` / `save_failed` / `load_failed` signals consistent.

No new conflicts beyond CONFLICT-6 and CONFLICT-7 detected.

---

## ADR Dependency Order (unchanged)

```
Foundation:
  1. ADR-0001 — Dialogue System                    [Accepted ✅]
  2. ADR-0002 — Save/Load System                   [Accepted ✅]
  3. ADR-0003 — Scene/Act System                   [Accepted ✅]
  4. ADR-0004 — NPC/Character System               [Accepted ✅]
  5. ADR-0005 — Artwork System                     [Accepted ✅]
Core:
  6. ADR-0006 — Location/Navigation System         [Accepted ✅]
Feature:
  7. ADR-0007 — Loft/Wall Arrangement System       [Accepted ✅]
  8. ADR-0008 — Show Outcome System                [Accepted ✅]
Presentation:
  9. ADR-0009 — UI System Architecture             [Accepted ✅]
```

No dependency cycles. All ADRs Accepted; no Proposed-dependency blocks remain. CONFLICT-6 is an internal-contract drift, not a status-graph issue.

---

## GDD Revision Flags (Architecture → Design Feedback)

**None.** No engine-reality conflicts were re-evaluated in consistency mode. The 2026-05-25 baseline (no GDD revisions required for engine reasons) carries forward.

Two GDD documentation-sync items remain open from prior ADR work (not regressions; not new):
- `design/gdd/loft-wall.md` — flag API call format (single-key String per ADR-0003) — noted in ADR-0007 §Migration Plan line 474
- `design/gdd/show-outcome.md` Rule 9/10/AC-27a — "Writes ownership_state: SOLD" → "Calls ArtworkCatalog.mark_artwork_sold(artwork_id)" — noted in ADR-0008 §Migration Plan line 519. **Note**: this GDD sync becomes accurate only after CONFLICT-6 is closed (the method must exist in ADR-0005 before the GDD can reference it).

---

## Engine Compatibility — Spot-Check

No new post-cutoff API references were introduced in the 2026-05-26 fixes. Specifically:

- ADR-0002 update — no new API surface; only documentation alignment on the 8 serializer keys.
- ADR-0003 update — `on_scene_loaded()`, `on_scene_load_failed()`, two new signals (`scene_transition_complete`, `scene_transition_failed`), `bark_triggered` signal — all standard 4.x patterns; no post-cutoff API.
- ADR-0007 update — §Requirements text correction only; no API surface change.
- ADR-0008 update — §Depends On + §Related Decisions text correction; no API surface change.
- ADR-0009 update — `load() + instantiate() + add_child()` pattern is stable since Godot 3.x; no post-cutoff API. The Finding S1/S2 documentation softening describes existing 4.5+ behavior more precisely; no API change.

Engine compatibility verdict: ✅ All 9 ADRs remain consistently stamped at Godot 4.7; no deprecated APIs referenced.

---

## Blocking Issues (must resolve before implementation)

1. **CONFLICT-6** — Amend ADR-0005 to add `mark_artwork_sold()` to the Key Interfaces, Validation Criteria, GDD Requirements Addressed, Related Decisions, and Date sections.

---

## Non-Blocking Follow-Ups

1. **CONFLICT-7** — Type ADR-0005 line 122: `var arrangement_clue: ArrangementClue = null`.
2. **CONFLICT-4** — Update `docs/architecture/architecture.md`:
   - Fix Autoload Load Order — remove the duplicate ArtworkCatalog at position 5; renumber to 7 entries.
   - Update API Boundaries to match ADR-0003+ signatures (single-key String set_flag with Variant values; remove rejected `set_ownership_state`/`set_discovery_state`; rename `get_wall_snapshot` → `build_snapshot`; rename `host_show` → `begin_show` + add `can_host_show`).
   - Refresh §"ADR Audit" tables for all 9 ADRs.
   - Move §"Required ADRs" to a historical section; all 9 are written.
   - Mark §"Open Questions" OQ-1/OQ-3/OQ-5 resolved.
3. **GDD sync** (carry-overs, not new): loft-wall.md flag API; show-outcome.md Rule 9/10/AC-27a mark_artwork_sold text update (after CONFLICT-6 closes).

---

## Recommended Next Steps

1. Apply the CONFLICT-6 amendment to ADR-0005 (see "Resolution" in the CONFLICT-6 section above for the exact section list).
2. Apply the CONFLICT-7 typing fix to ADR-0005 line 122 in the same edit pass.
3. Re-run `/architecture-review consistency` one more time to verify CONFLICT-6 is closed. After that pass, the ADR set is internally consistent.
4. Schedule a separate cleanup pass for `docs/architecture/architecture.md` (CONFLICT-4) — non-blocking; do this when convenient.
5. Run `/gate-check pre-production` once CONFLICT-6 is closed.

---

## Appendix: Files Read

- `production/session-state/active.md`
- `docs/architecture/architecture-review-2026-05-25.md`
- `docs/architecture/adr-0001..adr-0009-*.md` (all 9 ADRs)
- `docs/architecture/architecture.md`
- `docs/architecture/tr-registry.yaml` (header check only — no requirement changes in consistency mode)
- `docs/engine-reference/godot/VERSION.md`
- `docs/CLAUDE.md`

GDDs were not full-read this run — consistency mode targets ADR↔ADR drift only. No new TR-IDs registered; no `tr-registry.yaml` mutation needed.

---

## Re-Verification 2026-05-26 (post-ADR-0005 amendment)

Same session. After this report's findings, ADR-0005 was amended with six surgical edits (Date update, `mark_artwork_sold()` in Key Interfaces, typed `arrangement_clue`, GDD Requirements Addressed row for `show-outcome.md` single-writer, three Validation Criteria rows, ADR-0007 + ADR-0008 in Related Decisions). `/architecture-review consistency` was then re-run to verify the amendment.

### Verification result

| Conflict | Status |
|---|---|
| CONFLICT-1 | ✅ closed (unchanged from above) |
| CONFLICT-2 | ✅ closed (unchanged from above) |
| CONFLICT-3 | ✅ closed (unchanged from above) |
| CONFLICT-5 | ✅ closed (unchanged from above) |
| **CONFLICT-6** | ✅ **CLOSED** — `mark_artwork_sold(artwork_id: String) -> void` declared in ADR-0005 §Key Interfaces line 154 with all behavioural constraints from ADR-0008 §"ArtworkCatalog Additive Update" (idempotent; pushes error on unknown ID; does not modify `wall_slot_id` or `current_location`). §Validation Criteria lines 309-311 add three test assertions. §GDD Requirements Addressed line 282 adds the `show-outcome.md` Rule 9/10 row. §Related Decisions line 319 cross-links ADR-0008. ADR-0008's Migration Plan §1 + Validation Criteria line 531 are now satisfied. |
| **CONFLICT-7** | ✅ **CLOSED** — ADR-0005 line 121 reads `var arrangement_clue: ArrangementClue = null   # ArrangementClue defined in ADR-0007`. The engine-specialist WARN at §Risks line 263 is now resolved. ADR-0007 §"ADR-0005 Update Required" line 376 is satisfied. |
| CONFLICT-4 | 🟡 unchanged — documentation cleanup pending on `architecture.md` (non-blocking) |

### Full cross-ADR scan (post-amendment)

All ADR pairs re-checked. No new drift introduced by the six edits. All `Depends On` chains resolve to Accepted ADRs. No dependency cycles.

### Revised Verdict: **PASS** (with non-blocking documentation follow-up)

All cross-ADR contract conflicts are resolved. The ADR set is internally consistent and implementation-ready. The only remaining item is CONFLICT-4 documentation drift in `architecture.md` — a reference document, not a contract; ADRs are authoritative. This does not gate implementation.

### Remaining non-blocking items

1. **`docs/architecture/architecture.md` cleanup** — duplicate Autoload entry, stale API surface, stale ADR Audit tables, unresolved Open Questions markers. Pure documentation pass.
2. **GDD documentation sync** — `loft-wall.md` flag API form (per ADR-0007 §Migration Plan); `show-outcome.md` Rule 9/10/AC-27a SOLD-transition language (now safe to apply because `mark_artwork_sold` is documented).

### Gate readiness

ADR surface is gate-ready. Test infrastructure (`tests/unit/`, `tests/integration/`, `.github/workflows/tests.yml`) and UX docs (`design/accessibility-requirements.md`, `design/ux/interaction-patterns.md`) are still missing — run `/test-setup` and `/ux-design` before `/gate-check pre-production`.

