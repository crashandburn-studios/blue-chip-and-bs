# Reputation System

> **Status**: In Revision (`/design-review` 2026-10-21 → NEEDS REVISION; see `design/gdd/reviews/reputation-system-review-log.md`)
> **Author**: user + agents
> **Last Updated**: 2026-10-21
> **Architecture**: ADR-0010 (Proposed)
> **Scope Tier**: Vertical Slice (not MVP — `game-concept.md` lists reputation tracking as "placeholder reaction only" in MVP)
> **Implements Pillar**: Pillar 1 (Everyone Has an Angle), Pillar 2 (The Loft Tells Your Story), Pillar 4 (Flow Over Friction)

## Overview

The Reputation System maintains a single hidden composite standing: how the people who matter in the underground art scene collectively regard the player. It is *computed*, not accumulated — a weighted average of the trust (`trust_stored`, owned by the Dialogue System) that a small, authored set of key characters (dealers, collectors, mentors, rivals) hold toward the player, with the per-character weights authored and owned by this system. The score is never shown as a number, a bar, or any UI element. Other systems read it only as a named tier (`dismissed` / `unknown` / `respected` / `renowned`), a direction (`rising` / `steady` / `falling`), and a set of `world_state` flags that authored dialogue and show content can branch on. It is recomputed after every dialogue session and every hosted show, so it moves continuously with the player's relationships rather than in a handful of lumps at show time.

The Reputation System never writes trust, generates content, or calls another system. It is the accountant behind the curtain: responsive enough that players sense the shift, never legible enough to be gamed or min-maxed like a stat.

## Player Fantasy

At the felt layer, Reputation is the invisible temperature of a room. The player fantasy is not "I am optimizing a stat" — it's "people are talking about me, and I can tell." A dealer who once brushed the player off starts leaning in. A collector's assistant name-drops the player's last show before they've even said hello. A rival's polite congratulations carry an edge that wasn't there in Act 1. None of this is announced with a number; it is read the way real social standing is read — in tone, in who approaches first, in what gets said and what gets left unsaid. Because the score is the opinion of the people who matter, tending a relationship and burning one both echo through the scene: betray a mentor and the whole room cools. This is Pillar 1 and Pillar 2 in direct action: consequences only, never an optimization puzzle to solve.

Beneath that felt layer sits a single derived value the player never sees, touches, or directly manipulates. The player cannot spend reputation, check a menu for their standing, or min-max toward a target number — the system's job is to disappear into character behavior. Reputation swings should feel like the natural weather of a scene that is paying attention, never like a meter. Consistent with Pillar 4 (Flow Over Friction), the lowest tier (`dismissed`) is never a fail state or a locked door — it changes what NPCs say, never what the player can do, and the player can always climb back out by repairing relationships.

## Detailed Design

### Core Rules

1. **Derived value.** `score` is a float in [0, 100] computed by Formula R-F1 from current NPC trust. No system writes it directly. There is no `add_reputation_delta` interface: Show Outcome influences reputation only through the per-NPC trust deltas it already applies via `DialogueMemory.set_trust`.
2. **Contributing NPCs.** Only characters listed in the authored weights file `assets/data/reputation/npc_weights.json` (`npc_id → weight`) contribute. Unlisted characters are ignored. Weights are positive floats (see Tuning Knobs); mentor-role characters are authored with higher weights. Weights are owned by this system (per `npc-character.md` §"owned elsewhere"), not stored on `CharacterDefinition`.
3. **Per-NPC input.** If the player has met the NPC (the `npc.introduced.<npc_id>` flag is set in `world_state`), the input is `DialogueMemory.get_trust(npc_id)` — `trust_stored`, never `trust_effective`. Otherwise the input is `UNMET_TRUST`. A permanently departed NPC keeps contributing their last trust (the scene remembers them).
4. **Recompute events.** `recompute(reason)` runs (a) after every dialogue session completes (`&"session"`), (b) after every show resolves, after Show Outcome has applied its trust deltas (`&"show"`), (c) after a save has been loaded and Dialogue/NPC state is restored (`&"load"`), (d) when a future system that writes trust outside a session or show asks for it (`&"trust_event"`), and (e) once when a new game starts (`&"init"`). `DialogueManager.trust_changed` only *marks the score dirty* (`mark_dirty()`); a `&"session"` recompute is skipped when no trust has changed since the last recompute, while every other reason always runs. Never per frame, never per read. `GameCoordinator` wires every trigger and injects the system's dependencies through `configure(...)` (ADR-0009, ADR-0010: the single place where cross-system signals are connected); the Reputation System subscribes to no other system's signals.
5. **Show ordering.** `recompute(&"show")` must run before the act advances, so the history entry records the act in which the show took place.
6. **Tier flags.** Exactly one `world_state` flag is true at any time after the first recompute: `reputation.tier.dismissed`, `reputation.tier.unknown`, `reputation.tier.respected`, or `reputation.tier.renowned`. On a tier change the new flag is set first and then the old one cleared, so an observer never sees zero tier flags. Flags are set with `set_flag` and removed with `clear_flag` — **never set to `false`**, because `has_flag` is presence-based. If the tier is unchanged no flag is touched (a `&"load"` or `&"init"` recompute additionally reconciles the flags). Authored dialogue and show content branch on these through the existing `world_state_flag` condition — no new condition type. Flags only *add* content; nothing is ever gated off by them (Pillar 4).
7. **Reads.** `get_reputation_tier() -> StringName` returns a tier per Formula R-F2. `get_reputation_trend() -> StringName` returns a direction per Formula R-F3.
8. **No raw score.** No public method returns the score. The score is materialized only inside this system, in history entries, and in the serializer.
9. **No decay.** The score has no time component. Trust evolves in the Dialogue System under Dialogue's own rules.
10. **History.** Every recompute that runs (a `&"session"` recompute skipped as clean appends nothing) appends one entry `{act: int, reason: StringName, score: float, tier_before: StringName, tier_after: StringName}`. Append-only, never pruned; at roughly 100–200 entries per playthrough this is negligible (revisit if it exceeds 500). `act` is `SceneActManager.get_current_act()` at call time.
11. **Trend checkpoint.** On each act advance, `GameCoordinator` calls `set_act_checkpoint()`, which stores the current score as `checkpoint_score`. The trend compares the current score to that checkpoint ("how has standing moved this act"). Initial checkpoint = the first computed score.
12. **Dialogue baseline offset — resolved: none.** The Dialogue GDD (Formula 1 note, OQ-2) left open whether Reputation offsets `npc_baseline_trust` at first encounter. This design does **not**: reputation derives from trust, so offsetting trust from reputation would create a feedback loop. Dialogue's Formula 1 stands as written.

### States and Transitions

This system has no state machine. It holds three cached values — `score`, the current tier, and `checkpoint_score` — plus the history log, all updated atomically inside `recompute()`. A re-entrancy guard drops a nested `recompute()` that arrives while one is running (same pattern as `SceneActManager`'s `ADVANCING` guard).

### Interactions with Other Systems

| System | Direction | Interface |
|---|---|---|
| Dialogue System | Read | `DialogueMemory.get_trust(npc_id) -> int` (`trust_stored`) for each weighted, met NPC. `trust_changed` triggers `mark_dirty()` and `session_completed` triggers `recompute(&"session")`, both wired by `GameCoordinator`. |
| NPC/Character | Read | `is_valid_npc_id(npc_id)` to validate the weights file at load. Roles are not read — weights are authored explicitly. |
| Scene/Act | Read + Write | Reads the `npc.introduced.<npc_id>` flag and `get_current_act()`. Writes the `reputation.tier.*` flags (set/clear). The act-advance signal triggers `set_act_checkpoint()` via `GameCoordinator`. Call syntax follows the Scene/Act API; the GDD/ADR signature divergence for `set_flag` is tracked separately. |
| Show Outcome | None (trigger only) | Show Outcome no longer calls Reputation. Shows move reputation through the trust deltas Show Outcome applies to attendees; `GameCoordinator` then triggers `recompute(&"show")`. |
| Save/Load | Serializer | Registers key `"reputation"`; persists `history`, `last_tier`, `checkpoint_score`. The score is **not** persisted — it is recomputed on load. |
| GameCoordinator | Orchestrator | Wires all recompute triggers and the act-checkpoint call. Adds a new post-load step to the EC-SAVE-10 sequence, after Dialogue and NPC state are restored: `ReputationSystem.recompute(&"load")`. |
| Social Events / Art Critics / Rival Curator | Future readers | Read tier, trend and flags. Not designed yet. |

## Formulas

### Formula R-F1 — Score Computation

The score formula is defined as:

`score = Σ(wᵢ × inputᵢ) / Σ(wᵢ)`, summed over every valid weighted NPC `i`. If `Σ(wᵢ) == 0` (no valid weights), `score = DEFAULT_SCORE`.

**Variables:**
| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| NPC weight | `wᵢ` | float | `0.5–3.0` (authored) | Importance of NPC `i`'s opinion; from `npc_weights.json` |
| NPC input | `inputᵢ` | float | 0–100 | `trust_stored` if the NPC has been met, else `UNMET_TRUST` |

**Output Range:** 0–100 by construction (a weighted average cannot leave the range of its inputs); clamp defensively only against float error.
**Example:** weights Marco 1.0 / Dealer 1.0 / Mentor 2.0, all met, trust 70 / 40 / 80 → `(70 + 40 + 160) / 4 = 67.5` → tier `respected`.
**Sensitivity:** one NPC with weight share `s` moves the score by `Δtrust × s`. With four equally weighted NPCs, one maximum single-choice trust change of +20 moves the score by +5.
**Start of game:** every weighted NPC is unmet, so `score = UNMET_TRUST = 50` → tier `unknown`. Meeting an NPC replaces their `UNMET_TRUST` contribution with their baseline trust.

### Formula R-F2 — Tier Classification

Tiers are evaluated on the float score at 0.001 resolution (compared as integer thousandths, so float noise cannot flip a tier at an exact boundary such as 60.0):

| Tier (`StringName`) | Score range | Narrative meaning |
|---|---|---|
| `&"dismissed"` | `score < 35` | The scene has written you off — a failed curator, not a newcomer |
| `&"unknown"` | `35 ≤ score < 60` | Starting state (50 lands here) — a nobody to the scene |
| `&"respected"` | `60 ≤ score < 85` | Established; people know the name |
| `&"renowned"` | `score ≥ 85` | Late-game peak; nearly everyone who matters trusts you |

The thresholds are **provisional**: they were fitted to a show-delta accumulator model. Under a trust-weighted average, `renowned` requires almost every weighted NPC near maximum trust, so `TIER_RENOWNED_MIN` will probably need lowering once trust distributions are simulated (OQ-REP-2).

**Output Range:** exactly one of four `StringName` values.

### Formula R-F3 — Trend

`delta = score − checkpoint_score`

- `&"rising"` if `delta ≥ TREND_EPSILON`
- `&"falling"` if `delta ≤ −TREND_EPSILON`
- `&"steady"` otherwise

**Example:** `checkpoint_score = 52.0`, `score = 56.5`, `TREND_EPSILON = 3.0` → `delta = +4.5` → `rising`.
**Purpose:** a player sitting at 59 and climbing is distinguishable from one sitting at 59 and sliding, even though both read `unknown`.

## Edge Cases

- **If the weights file is missing, empty, or contains no valid entries**: `score = DEFAULT_SCORE`, tier `unknown`, trend `steady`; one `push_warning` at load.
- **If a weights entry names an `npc_id` that fails `is_valid_npc_id`**: that entry is skipped with a `push_warning`; the rest still load.
- **If a weight is non-numeric or ≤ 0**: that entry is skipped with a `push_warning`.
- **If a weighted NPC has never been met**: contributes `UNMET_TRUST`. Meeting them replaces that with their `trust_stored`, which can move the score in either direction by `(trust − UNMET_TRUST) × s`.
- **If a weighted NPC is permanently departed**: keeps contributing their last `trust_stored`.
- **If an NPC not in the weights file has extreme trust (0 or 100)**: no effect on the score.
- **If `recompute()` is called while a recompute is already running**: the nested call is dropped; no second history entry, and the score stays marked dirty so the next `&"session"` recompute runs.
- **If a `&"session"` recompute fires with no trust change since the last recompute**: it is skipped (no history entry, no flag touched).
- **If a `&"show"`, `&"load"`, `&"init"` or `&"trust_event"` recompute runs and nothing changed**: a history entry is still appended (it records the recompute); no flag is touched.
- **If `recompute()` is called before `configure()`**: `push_error` and no state change; `get_reputation_tier()` returns `&"unknown"` with a one-time warning. Calling `configure()` again is safe — it re-reads the weights and never clears history, tier or checkpoint.
- **If a save is loaded and the restored `world_state` holds a `reputation.tier.*` flag that disagrees with the recomputed tier**: `recompute(&"load")` clears all four tier flags and sets the correct one, so exactly one is always true.
- **If the `"reputation"` serializer payload is missing entirely** (a save from before this system existed): history empty, `last_tier = null`, `checkpoint_score` = the first computed score; `recompute(&"load")` sets exactly one tier flag and logs the first entry.
- **If the payload is corrupt**: history entries with missing or mistyped fields are dropped; `checkpoint_score` is clamped to [0, 100]; an unknown `last_tier` is treated as `null`.
- **If a system writes trust outside a dialogue session or a show** (e.g. a future acquisition negotiation): reputation stays stale until the next trigger unless that system requests `recompute(&"trust_event")` via `GameCoordinator`.

## Dependencies

**Depends on:**
| System | Hard/Soft | Interface |
|---|---|---|
| Dialogue System | Hard | `DialogueMemory.get_trust(npc_id)`; `session_completed` event (via `GameCoordinator`) |
| Scene/Act | Hard | `npc.introduced.*` flags, `get_current_act()`, tier flag writes, act-advance signal (via `GameCoordinator`) |
| Save/Load | Hard | Registers the `"reputation"` serializer key; participates in the EC-SAVE-10 post-load sequence |
| NPC/Character | Soft | `is_valid_npc_id` for weights-file validation only |
| GameCoordinator | Hard | Wires every trigger; owns the post-load step ordering |

**Depended on by:**
| System | Status | Interface |
|---|---|---|
| Dialogue System | Existing GDD (consistent with this model) | Authored content reads `reputation.tier.*` through `world_state_flag` conditions; no direct call |
| Show Outcome | Approved GDD (edited 2026-10-22) | No longer writes reputation; moves it only through the per-NPC trust deltas it applies, including a small ghost-show penalty to let-down invitees |
| Social Events | Not Started | Future reader of tier/trend/flags |
| Art Critics | Not Started | Future reader — tier will likely feed critic evaluation |
| Rival Curator | Not Started | Future reader — competing standing |

## Tuning Knobs

| Knob | Default | Safe Range | Notes |
|---|---|---|---|
| `UNMET_TRUST` | `50` | `30–60` | Contribution of a weighted NPC the player hasn't met. Must keep the new-game score inside the `unknown` band. Raising it above `TIER_RESPECTED_MIN` would start the player as `respected`. |
| `DEFAULT_SCORE` | `50` | `40–60` | Fallback when no valid weights exist. Same constraint as `UNMET_TRUST`. |
| `TIER_UNKNOWN_MIN` | `35` | `25–45` | Boundary `dismissed → unknown`. Lower = harder to be written off. |
| `TIER_RESPECTED_MIN` | `60` | `50–70` | Boundary `unknown → respected`. |
| `TIER_RENOWNED_MIN` | `85` | `70–92` | Boundary `respected → renowned`. **Provisional** (OQ-REP-2). |
| `TREND_EPSILON` | `3.0` | `1.0–6.0` | Score movement within an act needed to read as rising/falling. Too low = jittery; too high = never rises. |
| NPC weights (data file) | per NPC | `0.5–3.0` each | Mentor-role NPCs ≈ 2.0. Raising one NPC's weight makes that relationship dominate the score. Weights are content, not code. |

**Ordering invariant** (replaces the former anti-tier-skip rule): `TIER_UNKNOWN_MIN < TIER_RESPECTED_MIN < TIER_RENOWNED_MIN`, each at least 10 points apart. A one-step jump of more than one tier is allowed — reputation is a hidden stat, and a dramatic swing is a story beat, not a defect.

Score range (0–100) and the tier count (4) are structural, not tuning knobs — changing them is a design change requiring GDD revision.

## Visual/Audio Requirements

None, by design. Pillar 2 forbids any visible numeric score, meter, or UI element for reputation — it surfaces only through NPC dialogue and behavior, which are the Dialogue and Show Outcome systems' concern. This system produces no visual or audio output of its own.

## UI Requirements

None, by design. See Visual/Audio Requirements above.

## Acceptance Criteria

**Test seam** (ADR-0010). `ReputationSystem` is an Autoload, so tests build it with `.new()` and call `configure(trust_reader, met_checker, id_validator, act_provider, flag_setter, flag_clearer, weights_override)` with `Callable` doubles — `trust_reader: (npc_id) -> int`, `met_checker: (npc_id) -> bool`, `id_validator: (npc_id) -> bool`, `act_provider: () -> int`, `flag_setter` / `flag_clearer: (key: String)` — and a typed `Dictionary[String, float]` weights override. No engine boot is needed. In the criteria below, "`recompute`" means a recompute that actually runs; `&"session"` is skipped when clean.

1. **GIVEN** weights `{a: 1.0, b: 1.0}` and both NPCs unmet, **WHEN** `recompute(&"load")` runs, **THEN** `score == 50.0` and the tier is `&"unknown"`.
2. **GIVEN** weights `{a: 1.0, b: 1.0, m: 2.0}`, all met, trust `a=70, b=40, m=80`, **WHEN** `recompute` runs, **THEN** `score == 67.5` and the tier is `&"respected"`. (R-F1)
3. **GIVEN** `a` met with trust 100 (weight 1.0) and `b` unmet (weight 1.0), **WHEN** `recompute` runs, **THEN** `score == 75.0`.
4. **GIVEN** four equally weighted NPCs all at trust 50, **WHEN** one NPC's trust rises by 20 and `recompute` runs, **THEN** `score == 55.0`. (R-F1 sensitivity)
5. **GIVEN** an NPC `c` with trust 100 that is not in the weights, **WHEN** `recompute` runs, **THEN** the score is unchanged.
6. **GIVEN** an empty weights dictionary, **WHEN** `recompute` runs, **THEN** `score == DEFAULT_SCORE (50.0)`, the tier is `&"unknown"`, the trend is `&"steady"`, and exactly one warning is logged.
7. **GIVEN** weights containing `{a: 1.0, x: -1.0, bogus: 1.0}` where `bogus` fails `is_valid_npc_id`, **WHEN** the weights load, **THEN** only `a` contributes and two warnings are logged.
8. **Tier boundaries (table-driven, R-F2)**: scores `0.0` and `34.99` → `&"dismissed"`; `35.0` and `59.99` → `&"unknown"`; `60.0` and `84.99` → `&"respected"`; `85.0` and `100.0` → `&"renowned"`.
9. **Trend (R-F3)**: **GIVEN** `checkpoint_score = 52.0`, **THEN** `score = 55.0` → `&"rising"` (boundary inclusive), `score = 49.0` → `&"falling"`, `score = 54.99` → `&"steady"`.
10. **GIVEN** a weighted NPC who is permanently departed with trust 80, **WHEN** `recompute` runs, **THEN** that NPC still contributes 80.
11. **GIVEN** the tier is `unknown` (only `reputation.tier.unknown` is set), **WHEN** trust changes move the score into `respected` and `recompute` runs, **THEN** `reputation.tier.respected` is set, `reputation.tier.unknown` is cleared, and exactly one tier flag is true.
12. **GIVEN** the tier is unchanged after a recompute, **THEN** a spy on the flag-writer records zero `set_flag`/`clear_flag` calls.
13. **GIVEN** any `recompute`, **THEN** exactly one history entry `{act, reason, score, tier_before, tier_after}` is appended, earlier entries are untouched, and `act` equals the value from `act_provider` at call time.
14. **GIVEN** a nested `recompute()` request while one is running, **THEN** the nested call is dropped and no second history entry is appended.
15. **Show ordering (integration)**: **GIVEN** a show resolves during act 2, **WHEN** `GameCoordinator` triggers `recompute(&"show")` before the act advances, **THEN** the entry's `act == 2`.
16. **Serializer round trip**: **GIVEN** 3 history entries, `last_tier`, and `checkpoint_score = 52.0`, **WHEN** serialized and deserialized on a fresh instance, **THEN** those three values are equal and the payload contains no score; after `recompute(&"load")` with restored trust, the score equals the pre-save score.
17. **GIVEN** `deserialize({})`, **THEN** history is empty and `last_tier == null`; after `recompute(&"load")` exactly one tier flag is set.
18. **GIVEN** a payload with malformed history entries and `checkpoint_score = 150`, **WHEN** deserialized, **THEN** the malformed entries are dropped and `checkpoint_score == 100.0`.
19. **Load reconciliation**: **GIVEN** restored `world_state` has `reputation.tier.unknown` true but the recomputed tier is `respected`, **WHEN** `recompute(&"load")` runs, **THEN** only `reputation.tier.respected` is true.
20. **API surface (automated reflection test)**: **GIVEN** the `ReputationSystem` script, **THEN** every public (non-underscore) method returns `void`, `StringName`, or `bool`, none returns `int` or `float`, and the serializer methods are underscore-prefixed.

21. **Dirty skip**: **GIVEN** a recompute has just run and no `mark_dirty()` has been called since, **WHEN** `recompute(&"session")` is called, **THEN** no history entry is appended, no flag-setter / flag-clearer call is recorded, and the score is unchanged. **WHEN** `mark_dirty()` is then called and `recompute(&"session")` runs, **THEN** one entry is appended. `recompute(&"show")` with no `mark_dirty()` still appends one entry.
22. **Configure guard and idempotence**: **GIVEN** an unconfigured instance, **WHEN** `recompute(&"init")` is called, **THEN** state is unchanged and an error is logged. **GIVEN** a configured instance with 3 history entries, **WHEN** `configure(...)` is called a second time, **THEN** the 3 entries, the tier and the checkpoint are unchanged.
23. **JSON round trip**: **GIVEN** a history entry with `act = 2`, **WHEN** the payload goes through `JSON.stringify` → `JSON.parse_string` → `_deserialize` (where `2` returns as `2.0`), **THEN** the entry is restored with `act == 2` and re-serializes identically; a payload containing `NaN` or a non-finite checkpoint is rejected (checkpoint treated as absent).
24. **Tier flags are removed, not falsified**: **GIVEN** a tier change from `unknown` to `respected`, **THEN** the flag-clearer was called for `reputation.tier.unknown`, the flag-setter was never called with a `false` value, and no flag-setter call for `reputation.tier.respected` occurred after the flag-clearer call (new flag set first).

**Testability note**: ACs 15–17 and 19 need the Scene/Act serializer (Story-002, currently a stub) and the `GameCoordinator` post-load step for full integration coverage; unit coverage uses doubles for both.

## Open Questions

- **OQ-REP-1**: The game concept names this system's central tuning risk — "must feel responsive without being gameable or opaque", and "can the reputation system be communicated clearly through dialogue alone?" Tier, trend and flags give Dialogue a way to react, but whether it *reads* is unvalidated until authored content branches on them. Test in the Vertical Slice.
- **OQ-REP-2**: Threshold calibration. 35 / 60 / 85 were fitted to a show-delta accumulator. Simulate weighted-trust distributions across a full playthrough and re-fit — most likely `TIER_RENOWNED_MIN` drops. Owner: design, before Vertical Slice content lock.
- **OQ-REP-3**: Weights authoring. Which 5–8 NPCs are weighted, and how much; mentor weights. Owner: narrative / content.
- **OQ-REP-4**: Trust writes outside dialogue sessions and shows (acquisition negotiations, social events) need a `recompute(&"trust_event")` trigger. Each future GDD that writes trust must wire it via `GameCoordinator`.
- **OQ-REP-5 (cross-document propagation — GDD and ADR edits APPLIED 2026-10-22 via `/propagate-design-change`; see `docs/architecture/change-impact-2026-10-22-reputation-system.md`)**:
  - ✅ **Show Outcome GDD**: reputation write and "assumed interface" removed; SO-F2 retained as the result-tier driver; `ghost_show_trust_penalty` (default −5, up to 2 highest-trust invitees) added so a ghost show registers in reputation; AC-13/AC-53 respied; new AC-86; OQ-SO-3 updated.
  - ✅ **ADR-0008**: Reputation stub removed. ✅ **ADR-0002**: ninth serializer key and EC-SAVE-10 step 5. ✅ **ADR-0009**: GameCoordinator wiring. ✅ **ADR-0003**: tier-flag row.
  - ✅ **Dialogue GDD**: OQ-2 closed (no offset, Core Rule 12); wording aligned. ✅ **NPC/Character GDD**: weights ownership confirmed; OQ-4 closed (Core Rule 3). ✅ **Save/Load GDD**, **Scene/Act GDD**, **systems-index**.
  - ✅ **ADR-0010** (Reputation System architecture) written 2026-10-22, status Proposed: Autoload #8, `configure()` injection, `trust_changed` → `mark_dirty()`, wiring contract, serializer, weights file.
  - ⏳ **Still open**: amend ADR-0002's handler sketch (show recompute belongs in a `show_resolved` handler) and ADR-0008 (`show_resolved` emitted before `act_show_completed()`); registry entries; `architecture.md` and `control-manifest.md` regeneration; `tr-registry.yaml` entries; `GameCoordinator` code/story wiring.
- **OQ-REP-6**: Scope. With Show Outcome no longer calling Reputation, the MVP needs no reputation stub at all — confirm when ADR-0008 is amended.

## Design Change Log

- **2026-10-21 (post-review revision)**: Changed from a show-delta accumulator (`add_reputation_delta`, 0–100 clamped, 3 tiers, `burned_bridges` flag) to a trust-weighted composite recomputed on events, with 4 tiers, a trend accessor and tier-change flags. `burned_bridges` removed (the `dismissed` tier carries the meaning). The anti-tier-skip rule and its AC were dropped. The scope tier was corrected to Vertical Slice. API calls were corrected to the real Scene/Act API. Decisions D1/D4/D5/D8 and the Show Outcome integration, recompute timing, and which-NPCs-count choices were made by the user on 2026-10-21.
