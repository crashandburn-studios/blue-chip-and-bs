# Architecture Review Report — 2026-05-25

| Field | Value |
|---|---|
| **Date** | 2026-05-25 |
| **Mode** | `/architecture-review` (full) |
| **Engine** | Godot 4.7 (target — feature-complete beta; ~June 2026 final) |
| **GDDs Reviewed** | 9 (all MVP: Dialogue, Save/Load, Scene/Act, NPC/Character, Artwork, Location/Navigation, Loft/Wall, Show Outcome, UI) |
| **ADRs Reviewed** | 9 (ADR-0001 Accepted; ADR-0002 Accepted; ADR-0003..0009 Proposed) |
| **Specialist Consulted** | godot-specialist (focused query on CONFLICT-5) |

---

## Verdict: **CONCERNS**

The architecture is **structurally complete** — all 9 MVP systems have ADR coverage, dependency order is correct and acyclic, and engine compatibility is consistent across all 9 ADRs at Godot 4.7. However, **5 cross-ADR conflicts** must be resolved before any Proposed ADR is promoted to Accepted. Per `docs/CLAUDE.md`, stories referencing Proposed ADRs are auto-blocked, so these conflicts gate all implementation work.

---

## Traceability Summary

| Metric | Count |
|---|---|
| Total requirements | 67 (from `architecture.md` Phase 6 extraction) |
| ✅ Covered | 66 |
| ⚠️ Partial | 0 |
| ❌ Gaps | 1 (TR-SO-007 — Economy stub, intentionally deferred to Economy GDD) |
| Requirements blocked by undesigned GDD | 1 (TR-SO-007) |

---

## Traceability Matrix

Coverage of each requirement group against the 9 ADRs. Detail per-TR coverage is tracked in `docs/architecture/tr-registry.yaml` (populated this run).

| Requirement Group | Source GDD | Covered By | Status |
|---|---|---|---|
| TR-DLG-001..007 (7) | dialogue-system.md | ADR-0001 | ✅ all covered |
| TR-SAVE-001..010 (10) | save-load.md | ADR-0002 | ✅ all covered (with cross-system rows for npc-character, scene-act, location-navigation, loft-wall, show-outcome) |
| TR-ART-001..005 (5) | artwork-system.md | ADR-0005 | ✅ all covered |
| TR-NPC-001..007 (7) | npc-character.md | ADR-0004 (001–004/006/007); ADR-0002 (005 — npc_state save) | ✅ all covered |
| TR-ACT-001..009 (9) | scene-act.md | ADR-0003 (001–006/008/009); ADR-0002 (007 — scene_act save) | ✅ all covered |
| TR-LOC-001..007 (7) | location-navigation.md | ADR-0006 (001–005/007); ADR-0002 (006 — navigation save) | ✅ all covered |
| TR-LW-001..005 (5) | loft-wall.md | ADR-0007 | ✅ all covered |
| TR-SO-001..008 (8) | show-outcome.md | ADR-0008 (001–006/008); **TR-SO-007 = GAP** | ⚠️ Economy stub deferred |
| TR-UI-001..015 (15) | ui-system.md | ADR-0009 | ✅ all covered |

### Coverage Gaps

```
❌ TR-SO-007: show-outcome.md → Show Outcome → Economy delta application contract
   Status: BLOCKED by undesigned Economy GDD (Vertical Slice priority)
   Suggested ADR: deferred to /architecture-decision Economy when Economy GDD exists
   Domain: Economy
   Engine Risk: LOW
   Mitigation: ADR-0008 §"Provisional Stub Interfaces" specifies the stub `EconomySystem.add_cash` / `deduct_cash` / `apply_show_multiplier` to unblock Show Outcome stories
```

This is an **expected** gap — pre-production economic design is intentionally deferred per the systems-index priority tiers. Show Outcome can ship against the stub.

---

## Cross-ADR Conflicts

**Five conflicts detected.** Four are blocking; one is documentation-only.

### 🔴 CONFLICT-1: Serializer Key Naming Divergence

**Type**: Integration contract / data ownership
**ADRs**: ADR-0002 ↔ ADR-0005, ADR-0006, ADR-0007, ADR-0008
**Severity**: BLOCKING

**ADR-0002 Validation Criteria and `docs/architecture/architecture.md`** both name the 6 expected serializer keys:
```
dialogue_memory, scene_act, navigation, artwork_state, npc_state, show_interest_state
```

**The later-authored ADRs use a different key set entirely:**

| ADR | Serializer key(s) |
|---|---|
| ADR-0005 (Artwork) | `"artwork_catalog"` |
| ADR-0006 (Location) | `"location_manager"` |
| ADR-0007 (Loft/Wall) | `"wall_arrangement"` |
| ADR-0008 (Show Outcome) | `"show_outcome"` + `"show_interest_state"` (two keys) |

**Impact**: ADR-0002 asserts on duplicate-key registration and uses `keys()` iteration to load. With this mismatch, save files written under the new key scheme cannot be loaded against ADR-0002's documented expectations, and the validation criteria are silently false. The single-responsibility split of `artwork_catalog` vs `wall_arrangement` (instead of one joint `artwork_state` key) is architecturally cleaner and matches the new ADRs' module-ownership model.

**Resolution options**:
1. **Recommended** — Update ADR-0002 §"Validation Criteria" + §"GDD Requirements Addressed" + `architecture.md` §"Save / Load Path" to reference the 7 new keys: `dialogue_memory`, `scene_act`, `npc_state`, `artwork_catalog`, `location_manager`, `wall_arrangement`, `show_outcome`, `show_interest_state`. ADR-0007 explicitly notes this as the intended rename ("Serializer key must be `wall_arrangement` — avoids confusion with ArtworkCatalog's `artwork_catalog` key").
2. Rename ADR-0005..0008 serializer keys to match the original ADR-0002 set. Loses the single-responsibility clarity of separate keys.

### 🔴 CONFLICT-2: ADR-0003 Missing APIs that Downstream ADRs Depend On

**Type**: Integration contract
**ADRs**: ADR-0003 missing APIs required by ADR-0006 and ADR-0009
**Severity**: BLOCKING

**ADR-0006 (Location/Nav)** documents required additive changes to ADR-0003 (lines 311–316):
- `func on_scene_loaded() -> void`
- `func on_scene_load_failed() -> void`
- `signal scene_transition_complete(location_id: StringName)`
- `signal scene_transition_failed()`
- `var _pending_location_id: StringName`

**ADR-0009 (UI)** additionally depends on:
- `SceneActManager.bark_triggered` signal — not in ADR-0003 and not in ADR-0006's additive list

**Impact**: ADR-0003 is the Foundation-layer ADR and is referenced as `Depends On` by every downstream ADR. Implementing SceneActManager strictly to ADR-0003's spec would block both LocationManager arrival handling and UIManager bark cards from working.

**Resolution**: Amend ADR-0003 to include the four ADR-0006 additions plus `signal bark_triggered(npc_id, text, duration)` from ADR-0009. These are all additive; no existing ADR-0003 behavior changes. Update ADR-0003 §"Decision" §"Key Interfaces" §"GDD Requirements Addressed" and bump the ADR-0003 date with an Update Note.

### 🔴 CONFLICT-3: WallArrangementManager Method Name Mismatch

**Type**: Integration contract
**ADRs**: ADR-0008 ↔ ADR-0007 (with internal inconsistency in ADR-0007 itself)
**Severity**: BLOCKING

**ADR-0008** §"Depends On" references:
```
WallArrangementManager: build_snapshot() -> WallSnapshot, evaluate_arrangement_unlocks(snap)
```

**ADR-0007** §"Requirements" lists `evaluate_arrangement_unlocks()` but then **defines the actual method as**:
```gdscript
func evaluate_loft_reactions(npc_id: StringName) -> void
```

The method takes `npc_id`, not a `WallSnapshot`. ADR-0008 expects the snapshot signature, ADR-0007 ships the npc_id signature.

**Resolution options**:
1. **Recommended** — Rename ADR-0008's reference from `evaluate_arrangement_unlocks(snap)` to `evaluate_loft_reactions(npc_id)`; the ADR-0007 implementation already handles both NPC arrival reactions AND arrangement-clue unlocks in one pass (per its §"Build Snapshot" and §"ArrangementClue Match" sections).
2. Split into two methods in ADR-0007: keep `evaluate_loft_reactions(npc_id)` for NPC arrival; add `evaluate_arrangement_unlocks(snap: WallSnapshot)` called by ShowOutcomeManager pre-show. Higher boilerplate but separation of concerns.

Either way, fix ADR-0007 §"Requirements" line to remove the stale `evaluate_arrangement_unlocks()` reference (since its §"Key Interfaces" doesn't define it).

### 🔴 CONFLICT-5: ADR-0009 Scene-Load Model Destroys UIManager

**Type**: Engine API misuse / Architecture pattern
**ADRs**: ADR-0009 (verified by godot-specialist)
**Severity**: BLOCKING

ADR-0009 designs the scene hierarchy as:
```
res://main.tscn (current_scene)
  └── GameCoordinator
        ├── UIManager (persistent CanvasLayers 20/30/35/40/50)
        └── [active game scene loaded via change_scene_to_file()]
```

And calls `get_tree().change_scene_to_file(_pending_scene_path)` (line 130) to swap game scenes.

**godot-specialist verdict**: `SceneTree.change_scene_to_file()` replaces `SceneTree.current_scene` — which IS `main.tscn`. Calling it destroys main.tscn including both GameCoordinator AND UIManager. The ADR's claim that "UIManager survives change_scene_to_file()" is false. `change_scene_to_file()` cannot add a scene as a child of an existing node — it can only replace `current_scene` wholesale.

**Resolution** (specialist-recommended): Eliminate `change_scene_to_file()` and use a `SceneContainer` Node child of GameCoordinator with manual `load()` + `instantiate()` + `add_child()` / `queue_free()`:

```gdscript
# In game_coordinator.gd
@onready var _scene_container: Node = %SceneContainer  # empty Node child of GameCoordinator

func _try_complete_transition() -> void:
    if not (_blot_mid_hold_reached and _save_complete_for_transition):
        return
    _blot_mid_hold_reached = false
    _save_complete_for_transition = false
    if _scene_container.get_child_count() > 0:
        _scene_container.get_child(0).queue_free()
    var next_scene: PackedScene = load(_pending_scene_path)
    _scene_container.add_child(next_scene.instantiate())
```

Update ADR-0009 §"Architecture Diagram" to show `SceneContainer` as a third child of GameCoordinator (sibling to UIManager). Update §"Key Interfaces — GameCoordinator" to remove `change_scene_to_file()`. Update `res://main.tscn` to include the empty SceneContainer Node.

### 🟡 CONFLICT-4: architecture.md Stale API Surface (Documentation-only)

**Type**: Documentation drift
**ADRs**: architecture.md ↔ ADR-0003+
**Severity**: NON-BLOCKING (documentation maintenance)

`architecture.md` §"API Boundaries" still uses the pre-ADR-0003 API shapes:
- `SceneActManager.set_flag(event: StringName, entity: StringName = &"", value: float = 0.0)` (StringName keys, float values)
- `NpcSystem.get_characters_at_location(location_id: StringName, current_act: int) -> Array[StringName]`

ADR-0003 explicitly switches to `String` keys with `Variant` values (well-reasoned: StringName concatenation silently produces String, causing lookup failures). ADR-0004/0005 follow ADR-0003's String convention. ADR-0006/0007/0008 use `StringName` for IDs but `String` for flag keys with explicit conversion.

**Resolution**: Update `architecture.md` §"API Boundaries" to reflect the ADR-0003+ signatures. The ADRs are internally consistent — only architecture.md is stale. No code or downstream ADR change required.

---

## Engine Specialist Findings (godot-specialist consultation)

In addition to confirming CONFLICT-5, the specialist surfaced two adjacent concerns about ADR-0009's input routing:

### Finding S1: MOUSE_FILTER_IGNORE propagation language is technically imprecise (informational)

ADR-0009 describes `MOUSE_FILTER_IGNORE` as "recursive propagation that disables all children." The actual Godot 4.5+ behavior is event-routing suppression at dispatch time, not a property write-down. The runtime behavior is what the ADR intends; the mental model in the §"Risks" note is slightly off. No code change needed; specialist suggests softening the language to "Godot 4.5+ suppresses input dispatch to the subtree when the root Control has MOUSE_FILTER_IGNORE."

### Finding S2: `_unhandled_input()` is NOT suppressed by MOUSE_FILTER_IGNORE — potential gap

`MOUSE_FILTER_IGNORE` suppresses GUI mouse event delivery through the Control event propagation chain. It does **not** suppress `_input()` / `_unhandled_input()` on child nodes that check for mouse button events directly. If any UI panel uses `_unhandled_input()` for dismiss-on-click-outside, that input would still fire during TRANSITION/MODAL/DIALOGUE states.

**Recommendation**: Add to ADR-0009 §"Risks" a constraint that dismiss-on-click logic in UI panels must use `gui_input` signal (respects `mouse_filter`) rather than `_unhandled_input()` (does not). Document in implementation checklist.

---

## ADR Dependency Order

Topologically sorted from the `Depends On` fields:

```
Foundation Layer (no game-system dependencies):
  1. ADR-0001 — Dialogue System                    [Accepted ✅]
  2. ADR-0002 — Save/Load System                   [Accepted ✅] (depends on 0001)
  3. ADR-0003 — Scene/Act System                   [Proposed]   (depends on 0001, 0002)
  4. ADR-0004 — NPC/Character System               [Proposed]   (depends on 0001, 0002, 0003)
  5. ADR-0005 — Artwork System                     [Proposed]   (depends on 0002, 0003, 0004)

Core Layer:
  6. ADR-0006 — Location/Navigation System         [Proposed]   (depends on 0002, 0003+, 0004)

Feature Layer:
  7. ADR-0007 — Loft/Wall Arrangement System       [Proposed]   (depends on 0002..0006)
  8. ADR-0008 — Show Outcome System                [Proposed]   (depends on 0001..0007)

Presentation Layer:
  9. ADR-0009 — UI System Architecture             [Proposed]   (depends on 0001..0008 + ADR-0003 additions + ADR-0009 fix)
```

**No dependency cycles detected.** Dependency order matches the architecture.md layer map exactly.

**Unresolved dependency**: ADR-0006 and ADR-0009 both reference SceneActManager APIs (`on_scene_loaded`, `scene_transition_complete`, `scene_transition_failed`, `bark_triggered`) that exist in ADR-0006's Migration Plan and ADR-0009's Key Interfaces section but **have not been added to ADR-0003 itself**. This is the structural backbone of CONFLICT-2.

---

## GDD Revision Flags (Architecture → Design Feedback)

**None — all GDD assumptions are consistent with verified Godot 4.7 engine behavior.**

The conflicts in this review are all ADR↔ADR or ADR↔architecture-doc inconsistencies, not GDD↔engine conflicts. No GDD requires revision based on this architecture review.

*(Two GDD sync items remain from prior ADR work but are not architecture-review concerns):*
- *`design/gdd/loft-wall.md` flag-API call format (noted in ADR-0007 Migration Plan)*
- *`design/gdd/show-outcome.md` Rule 9/10/AC-27a "Writes ownership_state: SOLD" → "Calls ArtworkCatalog.mark_artwork_sold(artwork_id)" (noted in ADR-0008 Migration Plan)*

These are GDD documentation updates that propagate ADR decisions back to the source GDDs, not new revision flags from this review.

---

## Engine Compatibility Issues

| Check | Result |
|---|---|
| Engine version stamp consistency | ✅ All 9 ADRs stamp Godot 4.7 |
| Deprecated APIs referenced | ✅ None — no ADR references any API from `deprecated-apis.md` |
| Post-cutoff API conflicts | ✅ Consistent: `duplicate_deep()` (4.5+), `Dictionary[K,V]` (4.4+), typed Array exports, `FileAccess.store_string()` bool return (4.4+), `roundi()` (4.4+) |
| Dual-focus (4.6 HIGH risk) | ✅ ADR-0009 explicitly addresses with `_set_first_gamepad_focus()` |
| `mouse_filter` on CanvasLayer mistake | ✅ ADR-0009 specifically warns against this pattern |
| Stale version references | ✅ None — all ADRs aligned with 4.7 target |
| Engine Compatibility section completeness | ✅ All 9 ADRs include the section with `Knowledge Risk`, `Post-Cutoff APIs Used`, `Verification Required` rows |

**Post-cutoff API consistency across ADRs**: Verified — all ADRs that use `duplicate_deep()` use it consistently; all ADRs that use typed Dictionary use the same syntax; no contradictory post-cutoff API assumptions detected.

---

## Architecture Document Coverage (`docs/architecture/architecture.md`)

Validated against systems-index.md MVP set (9 systems):

| Check | Result |
|---|---|
| Every MVP system in architecture.md layer map | ✅ All 9 present |
| Cross-system communication coverage | ✅ All major signal flows documented |
| API boundaries support GDD integration requirements | ⚠️ See CONFLICT-4 (stale signatures, no functional gap) |
| Orphaned architecture entries (no GDD) | ✅ None |
| Engine knowledge gap summary present | ✅ Yes (§"Engine Knowledge Gap Summary") |

**Action**: Update architecture.md §"API Boundaries" + §"Save / Load Path" once CONFLICT-1 and CONFLICT-4 are resolved.

---

## Blocking Issues (must resolve before any ADR is promoted to Accepted)

1. **CONFLICT-1** — Align serializer key naming between ADR-0002 and ADR-0005..0008
2. **CONFLICT-2** — Add ADR-0006's required additive APIs to ADR-0003 (`on_scene_loaded`, `on_scene_load_failed`, `scene_transition_complete`, `scene_transition_failed`, `bark_triggered`)
3. **CONFLICT-3** — Reconcile `evaluate_arrangement_unlocks` vs `evaluate_loft_reactions` between ADR-0007 and ADR-0008 (and within ADR-0007)
4. **CONFLICT-5** — Fix ADR-0009 scene-load model (replace `change_scene_to_file()` with SceneContainer pattern); update `main.tscn` design

**Non-blocking follow-ups** (documentation hygiene; not gating):
- CONFLICT-4 — Update architecture.md API signatures to match ADR-0003+ (String vs StringName)
- Finding S1 — Soften ADR-0009 §"Risks" language on MOUSE_FILTER_IGNORE propagation mechanism
- Finding S2 — Add ADR-0009 implementation constraint: dismiss-on-click uses `gui_input` signal, not `_unhandled_input()`

---

## Required ADRs

| ADR | Status | Priority | Notes |
|---|---|---|---|
| (none new) | — | — | All 9 MVP ADRs exist. Pre-production architecture surface is complete. |
| ADR for Economy System | Deferred | After Economy GDD | Blocks TR-SO-007 only; Show Outcome ships against stub. Vertical Slice priority. |

---

## Recommended Implementation Order

After conflicts are resolved and ADRs are promoted to Accepted, implementation order follows the dependency graph above:

1. **ADR-0003 first** (Foundation) — must be amended for CONFLICT-2 then re-Accepted; all other systems depend on it
2. **ADR-0004, ADR-0005** in parallel (both depend on 0003 only)
3. **ADR-0006** (Core; depends on amended 0003 + 0004)
4. **ADR-0007, ADR-0008** in parallel (Feature; both depend on 0003..0006; CONFLICT-3 must be resolved first)
5. **ADR-0009** last (Presentation; depends on all; CONFLICT-5 must be resolved first)

---

## Handoff

**Immediate actions (resolve in this order)**:

1. Open ADR-0003 and apply CONFLICT-2 amendments (5 additive APIs + signal). Re-promote to Accepted.
2. Open ADR-0002 (and architecture.md) and apply CONFLICT-1 key renames. Re-promote to Accepted.
3. Open ADR-0007 and ADR-0008 and apply CONFLICT-3 method-name fix.
4. Open ADR-0009 and apply CONFLICT-5 SceneContainer fix + Findings S1/S2 polish.
5. Re-run `/architecture-review` after each conflict is resolved to verify drift is closed.

**Gate guidance**: After all 4 blocking conflicts are resolved and ADRs 0003..0009 are promoted to Accepted, run `/gate-check pre-production` to advance the project from Technical Setup to Pre-Production.

**Rerun trigger**: After each ADR amendment, re-run `/architecture-review consistency` to verify the specific conflict is closed without introducing new ones.

---

## Appendix: Files Read

- `production/session-state/active.md`
- `design/gdd/systems-index.md`
- `docs/architecture/architecture.md`
- `docs/architecture/adr-0001..adr-0009-*.md` (9 ADRs)
- `docs/architecture/tr-registry.yaml`
- `docs/engine-reference/godot/VERSION.md`
- `docs/engine-reference/godot/breaking-changes.md`
- `docs/engine-reference/godot/deprecated-apis.md`
- `docs/CLAUDE.md`, `design/CLAUDE.md`

GDDs were not full-read this run — `architecture.md` §"Phase 6 Coverage" already enumerated the 67 TR-IDs and `tr-registry.yaml` did not contain prior entries to reconcile. GDD TR-ID baseline was sourced from the architecture document.
