# Change Impact: Reputation System GDD revision

**Date**: 2026-10-22
**GDD**: `design/gdd/reputation-system.md` (previous version: commit `c0cc02b`)
**Trigger**: `/design-review` 2026-10-21 → NEEDS REVISION (`design/gdd/reviews/reputation-system-review-log.md`); user design decisions D1, D4, D5, D8 plus defaults D2/D3/D6/D7.
**Reviewer gate**: TD-CHANGE-IMPACT skipped (lean review mode).

## Change summary

| Section | Change |
|---|---|
| Model | Show-delta accumulator → trust-weighted composite: `score = Σ(wᵢ × trustᵢ) / Σ(wᵢ)` over an authored set of weighted NPCs; unmet NPCs count as `UNMET_TRUST` (50) |
| Write interface | `add_reputation_delta(source, amount)` **removed**. Show Outcome influences reputation only through the per-NPC trust deltas it already applies (`DialogueMemory.set_trust`) |
| Read interface | `get_reputation_tier()` (4 tiers: dismissed < 35 ≤ unknown < 60 ≤ respected < 85 ≤ renowned), `get_reputation_trend()`, and `reputation.tier.*` world_state flags |
| Triggers | `recompute(reason)` after each dialogue session, each show (before the act advances), each load, and on request; `set_act_checkpoint()` on act advance — all wired by `GameCoordinator` |
| Persistence | Saves `history`, `last_tier`, `checkpoint_score`; the score is recomputed after load (new EC-SAVE-10 step 5) |
| Removed | `burned_bridges` flag; anti-tier-skip rule and AC-10 |
| Scope | Vertical Slice (not MVP) |

**Consequence to keep in mind**: a show's quality now reaches reputation only through the trust deltas applied to attendees (±20 cap each, and only weighted NPCs count). A strong wall that few weighted NPCs attend barely moves reputation.

## ADR impact and decisions

| ADR | Status | Decision (2026-10-22) | Edits made |
|---|---|---|---|
| ADR-0001 Dialogue | ✅ Still valid | — | None. Already lists Reputation as a `session_completed` consumer; `DialogueMemory.get_trust(npc_id) -> int` is the read API used |
| ADR-0002 Save/Load | ⚠️ Needs Review | Updated in place | Ninth serializer key `reputation`; EC-SAVE-10 step 5 `ReputationSystem.recompute(&"load")`; `recompute` calls added to the GameCoordinator handler sketches; GDD-requirements row; validation criteria "eight → nine payloads" and "four → five steps" |
| ADR-0003 Scene/Act | ⚠️ Needs Review (minor) | Updated in place | `reputation.tier.*` row in GDD Requirements Addressed; Updated note |
| ADR-0008 Show Outcome | ⚠️ Needs Review | Updated in place | Removed the Reputation stub (`src/reputation/reputation_system.gd`, `add_reputation_delta`) from the directory tree, stub code, Requirements, Constraints, Migration Plan, Validation Criteria and AC-83 row; Economy stub unchanged; SO-F2 retained as the result-tier driver; Updated note; Related Decisions → ADR-0010 |
| ADR-0009 UI / GameCoordinator | ⚠️ Needs Review | Updated in place | Reputation wiring comment block in the GameCoordinator `_ready()` sketch; GDD-requirements row; Updated note |
| ADR-0004, 0005, 0006, 0007 | ✅ Not affected | — | None |

No ADR was superseded.

## Still to do

### New ADR
- **ADR-0010 Reputation System architecture** (`/architecture-decision`): class placement (autoload order — after `DialogueManager`), serializer registration, weights-file loading (`assets/data/reputation/npc_weights.json`), injected-dependency seam for tests (`trust_reader`, `met_checker`, `weights`, flag-writer, `act_provider`), recompute re-entrancy guard.

### Derived documents
- ✅ `docs/architecture/architecture.md` (v3, updated 2026-10-22): layer map and rationale, Autoload #8, ReputationSystem module section, GameCoordinator and Show Outcome rows, dependency diagram, init order, 5-step load path, API boundary block, ADR audit / required-ADR rows, OQ-6 and OQ-7.
- ✅ `docs/architecture/control-manifest.md` (Manifest Version 2026-10-22): Accepted-ADR amendments applied (EC-SAVE-10 step 5, stub rule now Economy-only, `show_resolved` ordering rule). ADR-0010's rules sit in a **Provisional** block under Core Layer, because the ADR is still Proposed. Targeted edit, not a full re-extraction; do a full `/create-control-manifest update` once ADR-0010 is Accepted.
- `docs/architecture/tr-registry.yaml`: no Reputation requirements are registered; add them via `/architecture-review`.
- `GameCoordinator` story/code (`src/core/game_coordinator.gd`): wiring for the four triggers and the act checkpoint; a fifth EC-SAVE-10 step stub in `_on_load_completed()`.

### GDD follow-ups (OQ-REP-5) — APPLIED 2026-10-22
- ✅ `show-outcome.md`: reputation write and "assumed interface" removed; SO-F2 reworded as the result-tier driver; AC-13 and AC-53 spies replaced; OQ-SO-3 now reads the tier or flags (tier→modifier table still open). **Design decision made:** a ghost show applies a new `ghost_show_trust_penalty` (default −5) to the up-to-2 highest-trust invitees who did not attend (new AC-86), so it registers in reputation; with no invitees it has no reputational effect.
- ✅ `dialogue-system.md`: wording aligned (l.291, 526); baseline-offset question closed as "no offset" (l.370, OQ-2).
- ✅ `npc-character.md`: weights ownership confirmed (l.394, 429); OQ-4 closed.
- ✅ `save-load.md`: `reputation` serializer row; EC-SAVE-10 step 5; "all five steps" acceptance check.
- ✅ `scene-act.md`: `reputation.tier.*` rows in the flag-namespace table.
- ✅ `systems-index.md`: Show Outcome no longer depends on Reputation; Reputation's dependencies; the Reputation↔Show Outcome resolution note.

## Noticed in passing (not part of this change)
- ADR-0002's `GameCoordinator` sketch (`_on_scene_transition_requested`) still calls `get_tree().change_scene_to_file(scene_path)`, which ADR-0009 forbids. ADR-0009's SceneContainer pattern governs, and the CI lint only scans `src/`, not ADR text. Worth correcting when ADR-0002 is next touched.
- The Scene/Act GDD (`set_flag(event, entity, value: float)`) and the code/ADR-0003 (`set_flag(key: String, value: Variant)`) disagree on the signature. Pre-existing; tracked separately.
