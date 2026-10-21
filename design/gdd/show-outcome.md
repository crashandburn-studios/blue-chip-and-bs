# Show Outcome System

> **Status**: Approved — Pass 7 re-review complete (2026-05-23)
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-05-23
> **Implements Pillar**: Pillar 1 — Everyone Has an Angle / Pillar 3 — Comedy as Skin, Heart as Core

## Overview

The Show Outcome System is the resolution engine at the end of each act — the moment when the Scout → Acquire → Hang → Show loop comes due. It reads two accumulated states: a `WallSnapshot` from the Loft/Wall Arrangement System (which artworks are hung, how they sit relative to each other, the scene's current cultural temperature), and `world_state` flags and NPC trust levels from the Dialogue System (which relationships were cultivated, which conversations were had or avoided). From these it assembles a show-night event: a structured sequence of authored character reactions, per-attendee trust changes, and a financial result written to the Economy System *(provisional)*. Show Outcome never writes the Reputation System: the player's hidden standing is derived from NPC trust (`reputation-system.md`), so the trust changes a show produces are what move it, and `GameCoordinator` triggers the reputation recompute after the show resolves.

The system does not generate content — it evaluates authored conditions against accumulated play state and triggers the scenes that match. No arrangement score is displayed, no reputation number is revealed. The player sees characters arriving, saying things they mean, and leaving with opinions formed. A collector who trusted you and found something on your wall that validated that trust says one thing; the same collector who came in neutral and saw the piece they'd been tracking for two years says another. Both are show outcomes. Both are the correct outcome for the player who built that wall. The show is not a test to pass — it is a social reckoning that reflects back the specific texture of how the player played the act.

## Player Fantasy

The show is the verdict you can't take back.

For the whole act you were making bets — the artist nobody uptown was touching yet, the conversation you had to call in a favor to get, the piece you hung next to that other piece for reasons you couldn't fully explain at the time. None of those bets announced themselves as bets. They felt like choices: what do I want on the wall, whose trust is worth having, what does this next act need me to say about the scene? You made them in the loft at 2am and in Bronx stairwells and over bad coffee with people who may or may not show up tonight. And now the door is open.

You don't get a score. You get a night. You watch your decisions walk through the door wearing leather jackets and expensive perfume, and you find out — in the pause before someone says something, in the collector who goes straight to the back wall and stays there, in the phone call tomorrow morning from someone who wasn't there — whether the bet was right. The machinery that produced this is invisible. The player never pulls a lever labeled "reputation" or reads a formula for "show quality." What they read is Marcus's face when he sees what's hanging across from his piece. They read who stays and who leaves early. The resolution engine doesn't need explaining because it's standing in your loft drinking your cheap wine.

**What the player should feel:**
- *"This is the one I can't undo."* — the specific irreversibility of a show opening
- *"I made this happen — now I find out what it means."* — investment in a consequence they set in motion
- *"That's what that conversation was for."* — a beat of recognition when an earlier choice surfaces in someone's reaction
- *"I don't know how this reads to them."* — the productive uncertainty of having made a curatorial argument without knowing if it lands
- *"Tomorrow will be different from yesterday."* — show night as an act boundary, not a verdict

**What the player should NOT feel:**
- *"I should have optimized my wall layout."* — the show is a reading of what the player valued, not a test of strategy
- *"I need to remember this formula for next time."* — each show is specific to the act that produced it; there is no replicable formula
- *"I failed."* — a rough show is a consequence with a story; it is never a game-over

**Design test:** When a show goes badly — a collector leaves unimpressed, a relationship cools, the financial result is weak — the player should feel the sting of recognition, not the frustration of being cheated. The difference is whether the outcome *makes sense* given what they did. A show outcome that the player cannot trace back to their own choices is a system failure. A show outcome they see coming the moment it arrives, with a small shock of "of course" — that's a system working.

## Detailed Design

### Core Rules

**Rule 1 — Show Lifecycle**

A show has four phases:

1. **Invite Phase** (act-length): Player builds a guest list by selecting dialogue options during NPC visits. No dedicated invite screen — invitations happen in conversation. A diegetic object in the loft scene (a pinboard, a notepad by the phone) reflects the current invite list and can be examined at any time.
2. **Host Phase** (player triggers "Host a show"): Available when preconditions are met. Show opens. Attendance is evaluated for all invited NPCs, word-of-mouth pool, and crasher conditions.
3. **Show Night** (event sequence): A hybrid of ambient atmosphere and up to N authored featured vignette beats. Featured beats fire in authored priority order. Player witnesses and occasionally participates (crasher dialogue encounters).
4. **Resolution** (automatic): Outcome axes computed and written. Act transition made available.

**Rule 2 — Show Types**

Two named configuration variants on the same resolution system — not separate code paths.

| Property | Loft Exhibition | Street Art Pop-Up |
|---|---|---|
| `show_type_id` | `&"loft_exhibition"` | `&"street_popup"` |
| Invite control | High — invitations gate attendance | Low — open; invitations optional |
| Word-of-mouth walk-ins | Low — authored pool of 0–2 candidates (poster-on-a-toilet-wall level) | Higher — authored pool of 2–5 candidates |
| Crasher probability | Low — invite-conflict conditions primarily | Higher — open environment |
| `max_featured_beats` | 3 | 2 |
| Minimum artworks to host | 2 | 1 |

*Both show types use `word_of_mouth_pool: Array[WalkInEntry]` on `ShowDefinition`. The loft exhibition pool is small and curated by the author; the pop-up pool is larger. Word-of-mouth for the loft show reflects: you hung a flyer somewhere, someone told someone, the scene heard something. Not promotional, but not silence either.*

*Street pop-up's `word_of_mouth_pool` is authored as a fixed `Array[WalkInEntry]` per act on `ShowDefinition` for MVP. When the Reputation System is live (Vertical Slice), `arrival_probability` is modified by the player's reputation tier, read via `get_reputation_tier()` or the `reputation.tier.*` world_state flags (see OQ-SO-3). The `show_type_id` field makes this upgrade non-breaking.*

**Rule 3 — Preconditions to Host**

"Host a show" action is available when:
- At least `min_artworks_displayed` artworks are in `OWNED_DISPLAYED`
- Player is at the loft location
- No show has been hosted this act (one show per act maximum)

No minimum invites required. Zero invited guests (and no walk-in arrivals) triggers the **ghost show** path — see Rule 13 and Edge Case E1 for the full revised mechanics. Summary: rep delta = `ghost_show_rep_penalty` (default −3), financial result = zero, ambient state = COLD, no `show_value_multiplier` passed to the Economy System (inventory `market_value` is unchanged), `absent_from_show.[npc_id]` flags written for up to 2 highest-trust invited NPCs, a morning-after authored narration beat fires after resolution before the act transition unlocks.

**Rule 4 — Invitation Mechanic**

Invitations are issued via dialogue: a choice option appears when the player is in a normal or warm-interstitial session with an NPC, a show has not been hosted this act, and the NPC is not `UNAVAILABLE`. Issuing an invitation sets world_state flag `invited.[npc_id]` (optionally `invited_to.[show_type_id].[npc_id]`). These flags are the guest list — the pinboard reads them. One invitation per NPC per act. Invitations persist until the show fires or the act ends.

**Rule 5 — NPC Attendance Decision**

Each invited NPC evaluates independently when the show starts. Factors evaluated against current state:

| Factor | Effect |
|---|---|
| `trust_stored` below `decline_trust_threshold` at show-start (post-invite trust collapse) | Attends as `ACCEPTED_HOSTILE` — not `DECLINED`; see Rule 5, paragraph 3 |
| Another invited NPC in this NPC's `conflicting_npcs` list | Attendance probability decreases |
| World_state flag `cannot_attend_show.[npc_id]` | Hard block — does not attend |
| World_state flag `must_attend_if_invited.[npc_id]` | Forced attendance |
| Strong negative `session_completed` result this act | May attend in hostile mode |
| Show type not in NPC's `available_for_show_types` | Does not attend |

Resolved attendance mode per NPC: `ACCEPTED` / `ACCEPTED_HOSTILE` / `BAILED_LAST_MINUTE` / `DECLINED`.

Bailing and declining are distinct. Bailing (accepted then didn't show) is a trust event — follow-up authored dialogue available next act.

Attendance results are persisted as world_state flags: `show.attended.[npc_id]`, `show.bailed.[npc_id]`, `show.attendance_mode.[npc_id]`, `show.reaction_quality.[npc_id]` (positive/neutral/negative).

If an NPC's trust state changed significantly between when they were invited and when the show fires (e.g., a betrayal in the interim), the NPC attends in the mode that reflects the current state — `ACCEPTED_HOSTILE` — and the show night is where that tension surfaces, not a silent attendance cancellation.

**`ACCEPTED_HOSTILE` encounter model:**

`ACCEPTED_HOSTILE` encounters use `reaction_type = &"featured_beat"` — not `&"crasher_encounter"`. The NPC arrived voluntarily; this is intimate confrontation, not a crash. Authors must provide a `ShowReaction` with `condition.required_attendance_mode = &"accepted_hostile"` and `reaction_type = &"featured_beat"` for each NPC who can reach this state before that act ships (per the authoring rule in SO-S3).

**Resolution branches available to the player:**

| Branch | When effective | Notes |
|---|---|---|
| **Acknowledge** (relational) | When the betrayal was emotional — trust burned through act omission, a neglected conversation, a broken social promise | Most NPCs respond to direct acknowledgement. Ineffective if the relationship has no warmth to draw on. |
| **Redirect** (professional) | When the NPC's investment in the scene outweighs the personal grievance | Shift attention to the work and what the show represents. Less effective when the betrayal was personal, not professional. |
| **Financial** *(if applicable)* | Only when `resolution_cost > 0` authored on the `ShowReaction` and cash balance covers it | Appropriate only when the hostility stems from a financial obligation. Authors must set this explicitly — it is not a default option. |

**Encounter outcomes:**

| Result | Trigger | Trust delta | World-state |
|---|---|---|---|
| **Resolved** | Correct branch chosen, authored conditions met | 0 to +5 (authored per NPC on `ShowReaction`) | NPC stays; show continues with normal tone |
| **Unresolved** | Wrong branch or threshold not met | −5 to −10 (authored per NPC on `ShowReaction`) | `show.left_hostile.[npc_id]` flag set; NPC departs before featured beats complete |

**Authoring requirement — Unresolved follow-up:** Authors MUST provide at least one authored dialogue branch triggered by `show.left_hostile.[npc_id]` in the act following the show — this flag must open new dialogue content, not produce silence. A flag that "may" be consumed is a Pillar 4 violation (Unresolved closes content instead of opening a complication). This requirement applies to every NPC who can reach `ACCEPTED_HOSTILE` state; document the required follow-up branch in the act content brief alongside the ACCEPTED_HOSTILE encounter.

**Ambient layer note:** No ambient signal precedes the `ACCEPTED_HOSTILE` beat. The NPC arrived normally; the hostility surfaces in the first exchange, not in the room's atmosphere before the encounter. Authors must not add hostile-arrival ambient fragments.

**Tone:** The `ACCEPTED_HOSTILE` encounter operates outside Pillar 3's comedy skin. The register is intimate discomfort — adjacent to the `personal_betrayal` crasher type (Rule 7), not to the show's social comedy. Authors must be explicitly told this when the act content brief is written.

**Rule 6 — Word-of-Mouth Walk-Ins**

`ShowDefinition` for both show types carries a `word_of_mouth_pool: Array[WalkInEntry]`. Each `WalkInEntry` has: `npc_id`, `arrival_probability: float`, optional `arrival_condition: StringName` (world_state flag check). Walk-ins are evaluated at show-start by rolling against `arrival_probability`. They are not on the pinboard and do not receive invitation flags. Walk-ins may still receive featured beats if their `ShowReactionCondition` is satisfied.

**Authoring rule — traceability for walk-ins with featured beats:** A WOM walk-in whose `ShowReaction` includes `reaction_type = &"featured_beat"` must have `arrival_condition` set to a non-empty world_state flag (not `&""`). Additionally, before any act where this walk-in can fire a featured beat, at least one prior-act authored signal must surface the connection between that flag and a player action — following the same diegetic signal requirement as leverage crashers (Rule 7). A walk-in who arrives bearing no traceable connection to the player's choices and then receives a featured beat is a Pillar 1 violation at the show's most visible moments. Walk-ins who receive only trust-band barks (no `featured_beat` ShowReaction) are exempt from this requirement.

**Rule 7 — Crashers**

An NPC becomes a crasher via one of two authored paths:

- **Traceable crasher**: Authored crash condition references player-created state — invite list conflicts (`invited.[npc_a] AND invited.[npc_b]` where A and B are authored enemies), debt flags, relationship-burn flags. The crash is the consequence of earlier choices; the player can reconstruct it in hindsight.
- **Wild-card crasher**: Authored per act at the scenario level, fires unconditionally or above a notoriety threshold. Maximum 1 wild-card crasher per show.

Crasher arrival is signalled through the ambient layer. **Crashing is a dialogue encounter** — the player can respond. The crasher's `ShowReaction` is authored with a `grievance_type` that determines which resolution approaches are available and how likely each is to succeed:

| Grievance Type | Available Approaches | Notes | Tone (Pillar 3 guidance) |
|---|---|---|---|
| `financial_debt` | Money, Pressure | Loan shark, ex you still owe. Money works if you have it. Pressure is risky — they hold the paper. | Dark comedy with genuine menace underneath. Player laughs first, then feels the ground shift. Resolved = funny relief. Escalated = threat lands, laughter stops. |
| `artistic_grievance` | Flattery / Emotional Support, Pressure | Artist who felt snubbed or undervalued. Flattery (commission pledge, praise) works if trust is warm. Pressure (representation threat) works only if `represents.[npc_id]` flag is set. | Comedy of the wounded ego. A petty grievance that becomes something real if mishandled. Cold praise reads as contempt — flattery only works with genuine warmth. |
| `personal_betrayal` | Flattery / Emotional Support, Money (if debt context) | Ex-girlfriend, burned friend. Emotional register is primary. Money may help if it's debt-based. Pressure almost never works. | Intimate discomfort, not comedy. The situation is too real to laugh at first. The player should feel they're in the wrong conversation at the wrong time. |
| `professional_rivalry` | Pressure, Flattery (very high trust only) | Rival curator, competing dealer. Pressure works with real authored leverage. Cold flattery is risky — they'll read it. | Cold calculation with wit. This person is formidable. The comedy is watching two people play chess at a party. |
| `ambient_disruption` | Any | Drunk, general belligerence, no specific grievance. Context-dependent; authored loosely. | Pure comedy. There's no grievance to resolve, only chaos to manage. |

**Resolution approaches:**

- **Offer money** (`resolution_type: "financial"`): Available in the player's choice list only when `resolution_cost > 0` (authored on the `ShowReaction`) AND cash balance ≥ `resolution_cost`. `resolution_cost = 0` is the sentinel value meaning "Financial approach not authored for this encounter" — it must never produce a visible Financial branch, matching the same gate used in Rule 5 (ACCEPTED_HOSTILE). On success, `EconomySystem.deduct_cash(resolution_cost, "crasher_payoff")` is called.
- **Flattery / Emotional support** (`resolution_type: "relational"`): Effectiveness scales with `trust_stored`. Below an authored threshold, it reads as condescending and backfires. A commission pledge sets world_state flag `commit_to_acquire.[npc_id]` that the Acquisition System can read next act.
- **Pressure / Threat** (`resolution_type: "leverage"`): Available in the player's choice list only when the authored leverage flag (`represents.[npc_id]`, `owes_favour.[npc_id]`, etc.) is present in world_state. When the flag is absent, the leverage approach is visually unavailable — it does not appear as a choice. (Same principle as the financial approach: presenting an option that reliably fails for uninformed players is an affordance failure.) Without it, the threat is empty and the crasher escalates.

  *Progressive disclosure for leverage:* Because leverage options are hidden entirely (not greyed out), a player who has never set a leverage flag cannot discover this approach exists through normal play. Authors must include at least one diegetic signal per act that surfaces the social logic of leverage-based resolution before a leverage-eligible crasher can fire. This signal must not name the mechanic or the flag — it communicates the underlying truth (you need standing over someone to move them) without exposing the system. Acceptable forms: a trusted NPC's ambient remark after a poorly-resolved crasher encounter ("You didn't have anything on him"), an optional dialogue branch during the act's invite phase, or an act-opening ambient fragment referencing the power dynamics of the scene. Required before content ships for any act containing a leverage-eligible crasher.

**Encounter outcomes** (authored per approach per NPC, not formula-computed):

| Outcome | Result |
|---|---|
| **Resolved** | Crasher leaves gracefully or becomes a spectator. Show continues with neutral/positive tone. Trust delta may be positive. |
| **Partial** | Crasher backs off but the room noticed. Ambient tone takes a small hit. Trust delta neutral. |
| **Escalated** | Wrong approach or absent leverage. Crasher causes a scene. Featured beat tone turns negative. Show-quality delta (SO-F2) reduced. Trust delta negative. |

**Rule 8 — The Show Night Event**

The show night plays as a hybrid:

1. **Ambient layer**: Always present. Scene-setting narration and overheard fragments. Sets emotional temperature. **Varies by ambient state** (COLD / WARM / ELECTRIC — see Rule 13). The ambient state is evaluated once at show-start before featured beats fire and remains constant for the show night. Authored ambient content is keyed to `(show_type_id, ambient_state)` pairs.
2. **Featured beats** (up to `max_featured_beats`): Selection follows authored priority:
   - `fires_once_per_playthrough` reactions whose `ShowReactionCondition` is satisfied — always fire first, up to a maximum of `max_featured_beats − 1` slots. This reserves at least one slot for a condition-gated wall-specific reaction. **When more than `max_featured_beats − 1` mandatory beats are simultaneously eligible, they compete for in-show slots using the authored `priority` field (lower integer = higher priority). Beats with higher `priority` integers overflow to the post-show interstitial channel. Authors must assign distinct `priority` integers to `fires_once_per_playthrough` reactions that could co-occur in the same show. A debug `push_warning` fires if two mandatory beats share an equal `priority` value and are simultaneously eligible.**
   - Condition-gated reactions — fill remaining slots in authored priority order
   - Remaining attendees receive trust-band interstitial barks (Schema SO-S6) — no authored beat

   `blocked_by_co_attendees` is evaluated before selection. `fires_after_npc` sets sequencing within the selected set. No circular sequencing allowed.

   **Tonal register sequencing (authoring constraint):** A show night can contain encounters spanning very different registers — `ACCEPTED_HOSTILE` beats and `personal_betrayal` crashers operate in intimate discomfort outside Pillar 3's comedy skin (Rule 5, Rule 7), while `ambient_disruption` crashers are pure comedy. When both are present in the same show, intimate-register encounters must not be sequenced immediately adjacent to pure-comedy encounters without a tonal buffer. Authors use `fires_after_npc` and `priority` to control ordering. Where possible, place intimate encounters last among featured beats — the room's register should move toward seriousness, not back out of it. This is an authoring constraint, not a runtime check; flag violations in act content review.

   **Post-show interstitial channel**: `fires_once_per_playthrough` beats whose conditions are satisfied but whose slot was preempted by the `max_featured_beats − 1` cap overflow to a post-show interstitial sequence. This fires after resolution and before the act transition is made available — alongside the outcome narration beat (Rule 15). The interstitial channel has no slot cap.

   **Interstitial channel tonal restriction:** `ACCEPTED_HOSTILE` encounters and `personal_betrayal` crashers must NOT overflow into the post-show interstitial channel. These beats operate in the intimate-discomfort register — they require in-show context (the room's energy, other guests present, the tension of the live show) to land correctly. Placed after resolution, stripped of show-night atmosphere, they become tonally incoherent. If an `ACCEPTED_HOSTILE` reaction or `personal_betrayal` crasher beat would overflow (preempted by the `max_featured_beats − 1` cap), it is instead silently suppressed for this show and its eligibility is re-evaluated at the next show. Authors responsible for these beats must ensure their `priority` values are low enough integers (higher priority) to secure in-show slots. Flag this condition with a `push_warning` in development builds when suppression occurs.

3. **Resolution**: After featured beats complete, outcome axes compute.

4. **Post-show beats**: After resolution, the post-show interstitial channel fires (overflow mandatory beats, if any), followed by the outcome narration beat (Rule 15). Act transition is made available only after these complete.

**Rule 9 — Outcome Axes**

| Axis | Mechanism | Downstream Effect |
|---|---|---|
| **Critical reception** | Show-quality delta (Formula SO-F2) + result tier classification (Schema SO-S5) | `act_show_completed(show_type_id, outcome_quality)` where `outcome_quality: StringName` is derived from the tier. The delta is not written to the Reputation System; reputation moves through the per-NPC trust deltas below |
| **Commercial result** | Artwork sales (Formula SO-F1) | Sold artworks → `SOLD` state; `EconomySystem.add_cash(market_value, "show_sale")` |
| **Relationship shifts** | Per-NPC trust deltas from `reaction_quality` | `DialogueMemory.set_trust(npc_id, delta)`, capped at `trust_delta_cap = ±20` |
| **World-state flags** | Authored flags from featured beats and crasher outcomes | `SceneActManager.set_flag(flag_event, flag_entity)` |

**Rule 10 — Artwork Sales (Three-Tier)**

1. **Automatic floor** (0–1 artworks): Resolved immediately using Formula SO-F1. One automatic sale fires if any artwork–NPC pairing clears the probability check. Evaluated in prominence-tier-first, attendance-arrival order (see Pairing evaluation order above).
2. **Post-show interest** (0–2 artworks): NPCs who evaluated interest but did not buy on the night have `show.interested.[npc_id].[artwork_id]` flags set. These unlock follow-up dialogue options next act where the player can close (or not).
   - **Flag lifecycle:** Interest flags persist until the end of Act N+1 — the first act boundary after the show. If unclosed by then, the NPC's interest lapses. (One full act to follow up.)
   - **Follow-up price:** If the player closes the follow-up dialogue, the sale price is the artwork's `market_value` captured in the `WallSnapshot` at show night — the price the NPC saw the piece at and expressed interest in. The artwork's `market_value` in the world has moved since then (the `show_value_multiplier` has applied), but the NPC is closing at the old price. This creates real sell-now-vs-defer tension: the player sold nothing on show night; the piece has since appreciated; the NPC is now offering the old price while the piece is worth more. Taking the follow-up is selling at below current market value — certain money at a stale price. Declining is betting you can sell the now-appreciated piece at a future show for more. The player may push for a premium on the follow-up price (same range as scripted negotiation; see Tier 3). *Implementation note:* `show.interested.[npc_id].[artwork_id]` flags must store the `WallSnapshot` `market_value` alongside the NPC and artwork IDs — this is the price used at follow-up close, not `artwork.market_value` at dialogue time.
   - **Stale flag cleanup:** If the artwork transitions to `SOLD` via any route before the follow-up closes, the interest flag is cleared automatically. The NPC's follow-up dialogue acknowledges the sale rather than offering a purchase.
3. **Scripted negotiation** (0–1 per show): If a high-profile or story-relevant NPC's authored `ShowReaction` includes a negotiation beat, a brief dialogue encounter occurs at show time. Player options and formula:
   - **Accept `asking_price`**: Sale at WallSnapshot `market_value`. Guaranteed success.
   - **Push for more**: Player requests `negotiation_premium_multiplier × market_value` (default 1.25×; range 1.1–1.5×, authored per NPC on `ShowReaction`). Success probability: `clamp(trust_stored / 100.0 − 0.3, 0.1, 0.7)`. At trust 70 the NPC has ~40% chance of agreeing. Push-fail: sale does not occur; **trust delta −5 applied** (same as press-fail in Rule 14 — pushing someone who wasn't ready has social cost); `show.interested.[npc_id].[artwork_id]` flag is set for post-show follow-up at base price — not a permanent close-out.
   - **Decline**: Player declines the sale. `show.interested.[npc_id].[artwork_id]` flag is set — tactical deferral, not a permanent close-out.
   - `negotiation_premium_multiplier` is authored on `ShowReaction` and can vary by character and act context.

**Rule 11 — Financial Presentation**

Financial result is never shown as a summary or total. The player experiences it through: NPC mentions in dialogue, cash balance visible in HUD between acts, follow-up contact from interested buyers next act. A crashed show's suppressed sales are felt through NPC absence and silence — not a financial penalty line.

**Sale price timing:** `EconomySystem.add_cash(market_value, "show_sale")` is called with the artwork's `market_value` captured at `WallSnapshot` build time (pre-show). The `show_value_multiplier` from Schema SO-S5 is applied by the Economy System to update `market_value` *after* all sales resolve. This ensures buyers pay the pre-show market value, not a retroactively appreciated one.

**Rule 12 — Show History Persistence**

After each show, Show Outcome writes the following to world_state (or the Save/Load record):
- Set of `artwork_id`s displayed and the `act_number` — consumed by the overexposure penalty in SO-F2
- `last_show_had_controversy: bool` — `true` if any displayed artwork had `controversy_level > 0` for this show (raw presence check — NOT `controversy_score > 0.0`; see SO-F2 entropy rationale) — consumed by `compute_low_controversy_entropy()` in SO-F2. Default when no prior show exists: `true` (one free safe show before entropy penalty engages).

**Dual-write contract for `show.interested.*` flags**: When the Show Outcome System sets a `show.interested.{npc_id}.{artwork_id}` flag, it must perform two writes simultaneously:
1. Write the bool value to `world_state` via `SceneActManager.set_flag("show.interested.{npc_id}.{artwork_id}", true)` — used by Dialogue System `check_flag()` lookups.
2. Write creation-act metadata to `show_interest_state` (the separately registered dictionary): `show_interest_state["{npc_id}.{artwork_id}"] = { "created_act": current_act }` — used by post-load expiry cleanup in Save/Load EC-SAVE-10.

Both writes must happen together. The Save/Load System's post-load cleanup (EC-SAVE-10) removes both entries when a flag expires (created_act + 1 ≤ current_act) or the artwork is sold. The Show Outcome System owns both writes; the Save/Load System owns cleanup.

---

**Rule 13 — Ambient Layer States**

The ambient layer is authored in three named states per `show_type_id`. The ambient state is evaluated once at show-start (before featured beats) from the following conditions — evaluated in priority order:

| State | `ambient_state_id` | Conditions |
|---|---|---|
| **ELECTRIC** | `&"electric"` | Pre-attendance sub-score ≥ `ELECTRIC_THRESHOLD` (default 15) **AND** at least 1 invited NPC (not walk-in) attended the show. Both conditions must be met. |
| **COLD** | `&"cold"` | Show-start attendance proxy: zero invited NPCs arrived OR `temperature_alignment ≤ −0.5` |
| **WARM** | `&"warm"` | Default — neither ELECTRIC nor COLD conditions are met |

ELECTRIC is checked first. COLD is checked second. WARM is the fallback.

*ELECTRIC pre-attendance sub-score:* compute `quality × W_QUALITY + controversy × W_CONTROVERSY + temperature × W_TEMPERATURE − overexposure`. This value must reach `ELECTRIC_THRESHOLD` (default 15) for ELECTRIC to be eligible. The curse penalty is excluded from this projection (see curse interaction note below). The attendance floor (≥1 invited NPC attended) prevents ELECTRIC from firing on a walk-in-only or crasher-only room — if the wall resonated, it resonated with someone you cultivated. A strong wall with zero invited guests reads as WARM or COLD, not ELECTRIC.

*`electric_source` derivation — narration context tag:* When ELECTRIC fires, compute which sub-score was the dominant contributor and write it as `show.electric_source` in world_state. This value is passed as the fourth component of the narration context key for ELECTRIC narration (see Rule 15). Derivation: the dominant contributor is the sub-score term with the largest positive value among `quality × W_QUALITY`, `controversy × W_CONTROVERSY`, and `temperature × W_TEMPERATURE`. Tie-breaking: quality → controversy → temperature. Valid values: `&"quality_driven"`, `&"controversy_driven"`, `&"temperature_driven"`. This tag is only written when ambient_state = `&"electric"` — it is meaningless for WARM/COLD contexts and must not be read for those paths.

*COLD show-start evaluation proxy:* `attendance_modifier` in SO-F2 requires post-featured-beat `reaction_quality` data, which is not available at show-start. Use this proxy for ambient state evaluation: if zero invited NPCs have arrived (all invited NPCs declined or bailed; walk-ins do not count), the projected attendance_modifier is treated as ≤ 0 → COLD applies from the attendance branch. If any invited NPC attended, the attendance branch of COLD does not fire at show-start. `temperature_alignment` is computed from the WallSnapshot (available at show-start) and evaluated normally for the temperature branch.

*Curse interaction — intentional dramatic irony:* Curse penalty is excluded from the ELECTRIC projection by design. A show can fire ELECTRIC ambient even if cursed artworks are suppressing the actual `rep_delta` toward Well-Received or below. The player who hung a cursed piece didn't know it was working against them while the room felt electric. The discrepancy between what the room felt like and what the outcome narration (Rule 15) reveals afterwards IS the mechanic. Authors writing narration for acts where ELECTRIC + low `outcome_quality` can occur should lean into this dissonance — the room felt like something important happened; the morning after tells a different story.

The ambient state determines:
- The authored scene-setting narration at show-start
- The ambient audio texture for the duration of show night
- Background fragment lines during non-featured-beat moments

Ambient state is persisted as `show.ambient_state` in world_state and may be read by the Art Critics System (#15) when authored.

**Ghost show ambient state**: Always COLD regardless of other conditions.

---

**Rule 14 — Commercial Press Opportunity (Featured Beat Branch)**

The press opportunity is not a standalone system phase. It is authored as a **conditional dialogue branch within the relevant NPC's featured beat** — a natural social moment, not a formula-triggered interrupt. This keeps the machinery invisible (the player isn't offered a labeled "Press them / Let it sit" binary mid-show) while preserving player agency over the sale.

**How it works:**

If an NPC qualifies for the press opportunity (`P_sale ≥ PRESS_THRESHOLD (default: 0.35)` evaluated at beat-selection time, and the target artwork's `ownership_state != SOLD`), their featured beat dialogue includes a branch where the player can choose to press them on the piece. The branch arises naturally from the conversation — contextualised by what the NPC has already said, not announced as a sales mechanic.

**The press branch does not depend on or wait for the automatic floor roll.** The floor roll resolves in Resolution (Rule 8, step 3) as currently specified. The press branch self-suppresses when the target artwork is already `SOLD` at beat-selection time — this handles mid-show events (an earlier featured beat sold the piece, a crasher incident transferred it, or any future mechanic that removes the artwork from play). P_sale is re-evaluated at beat-selection time, not pre-computed at show-start, so mid-show trust shifts or world_state changes are reflected.

**Multi-qualifier selection:** When multiple NPCs simultaneously qualify for the press opportunity, the highest-P_sale qualifying NPC's featured beat carries the press branch. If P_sale values are equal, attendance-arrival order determines priority. One press opportunity per show — after a press branch fires (regardless of outcome), no further press branches are authored into remaining beats.

- **Press success** (`trust_stored ≥ authored threshold on the NPC`): the NPC converts to a sale within the featured beat. The artwork transitions to `SOLD`. `EconomySystem.add_cash(market_value, "show_sale")` fires.
- **Press fail** (trust below threshold): the NPC reads the pressure. Trust delta −5 applied. The piece does not sell. An `npc_pressured.[npc_id]` world_state flag is set for authored follow-up.
- **Let it sit** (player chooses not to press, or NPC has no featured beat): standard post-show interest flag (`show.interested.[npc_id].[artwork_id]`) for the highest-P_sale non-buyer.

**If the NPC doesn't receive a featured beat** (no matching `ShowReaction` — they receive a trust-band bark instead), the press opportunity is forfeited. Pressing someone requires a face-to-face moment; a bark is not one.

One press opportunity per show. Scripted negotiation takes priority: if an NPC qualifies for both a scripted negotiation beat and a press branch in the same show, the scripted negotiation is used (it is the authored version of this moment).

*Note:* Without `C_PENALTY`, the `P_sale ≥ PRESS_THRESHOLD (0.35)` check depends only on `commercial_appeal`, NPC stance, and `controversy_level`. Minimum qualifying conditions: `commercial_appeal = 2` + `love` stance + `controversy_level = 0`: P_sale = 0.10 + 0.14 + 0.15 = 0.39 ≥ 0.35. At `controversy_level = 1`, the same artwork falls to P_sale = 0.34 — just below threshold (does not qualify). `commercial_appeal = 3` + `love` stance qualifies up to `controversy_level = 2` (P_sale = 0.36 ≥ 0.35). `commercial_appeal = 3` + `respect` stance qualifies only at `controversy_level = 0` (P_sale = 0.39; controversy_level = 1 → 0.34 < 0.35). Artworks with `commercial_appeal ≤ 1` will not trigger the press opportunity regardless of NPC stance.

---

**Rule 15 — Post-Show Outcome Narration**

After resolution completes and before the act transition is made available, a brief post-show narration beat fires. This is 2–4 authored lines of narration text (no speaker portrait, no player choice — same format as the ambient layer). For WARM and COLD contexts it is keyed to `(outcome_quality, show_type_id, ambient_state)`. For ELECTRIC contexts it is keyed to `(outcome_quality, show_type_id, &"electric", electric_source)` — the `electric_source` value (`&"quality_driven"`, `&"controversy_driven"`, `&"temperature_driven"`) distinguishes the curatorial argument that made the room electric (see Rule 13). It conveys emotional register without revealing any numbers, scores, or deltas.

| `outcome_quality` | Authoring intent |
|---|---|
| `&"critically_acclaimed"` | The room transformed; something shifted that can't be shifted back |
| `&"well_received"` | Not everyone stayed till the end; enough did |
| `&"mediocre"` | You drank too much of your own wine |
| `&"failed"` | Nobody mentioned what was hanging across from the door |

**FAILED tier register guidance:** The Pillar 3 wry register (Comedy as Skin, Heart as Core) does not apply uniformly across all outcome tiers. Applied unchecked to a failed show, wry self-deprecation reads as deflection — the narrator refuses to look at what actually happened. Authors should ground failed-tier narration in physical specificity (the empty room, the unsold pieces, the NPC who didn't come) before reaching for wry observation. The ghost show narration models this: physical specificity first (wine bottles, phone by the door), then self-aware distance. The comedy skin in a failed show is the narrator's awareness of having overestimated something — the heart must be allowed to surface first. Wry observation without prior recognition is evasion.

Authors must provide outcome narration content per `outcome_quality` tier per show type per `ambient_state` per act. This is 4 tiers × 2 show types × 3 ambient states = **24 authored beat contexts per act** (up from 8 prior to this revision). The ghost show morning-after narration (E1) occupies the `&"failed"` tier slot as a variant — the ghost show is authored as the `&"failed"` + `&"cold"` ambient context with extended content and diegetic specificity.

**Authoring scope note:** WARM and COLD contexts: 4 tiers × 2 ambient states × 2 show types = 16 contexts per act. ELECTRIC contexts: 4 tiers × 3 `electric_source` variants × 2 show types = 24 ELECTRIC contexts per act. Total regular contexts: **40 per act**. Plus ghost show variants (B6): **2 ghost show contexts per act** (one per show type, keyed separately from regular failed+cold — see below). **Grand total: 42 authored narration contexts per act.** Not all contexts require maximally distinct prose — WARM and COLD share their basic register within a tier (WARM: warmth lingers; COLD: the silence was its own verdict), and ELECTRIC `controversy_driven` and `temperature_driven` may converge in some tiers where the distinction collapses. Note explicitly in the act content brief when two contexts are intentionally close rather than padding. **Authoring order: write ELECTRIC variants first within each tier** (each `electric_source` has the most specific dramatic premise); then COLD; then WARM.

**ELECTRIC narration curation requirement:** ELECTRIC narration is keyed to `(outcome_quality, show_type_id, &"electric", electric_source)`. Each `electric_source` variant directly names the curatorial argument that produced the electric room — authors receive the specific source in their brief and write to it:

- `&"quality_driven"` — the room's electricity came from the work's cultural substance. The narration should evoke the weight of the wall's accumulated street credibility, the sense that something took years to assemble. At least one line must reference the quality or substance of what was hung — not the room's energy in the abstract, but what made the room earn its energy.
- `&"controversy_driven"` — the room's electricity came from provocation meeting cultural receptiveness. The narration should evoke the charged tension of having hung something the scene wasn't sure how to receive. At least one line must reference the act of provocation — the piece no one quite knew how to stand near.
- `&"temperature_driven"` — the room's electricity came from perfect cultural timing. The narration should evoke the sensation of having called the scene's moment correctly. At least one line must reference the cultural alignment — the feeling that the wall was speaking to exactly what the scene needed to see this month.

This resolves the prior unimplementable requirement ("name the specific movement or placement at authoring time") — authors no longer need runtime knowledge of the exact wall configuration. They write to the known causal category instead. The ELECTRIC + low outcome dissonance mechanic (Rule 13 curse interaction) is preserved: an author can write to `(well_received, electric, controversy_driven)` knowing the room felt charged with provocation, then write the morning-after reveal ("the phone didn't ring") against that specific texture. Writing WARM first and editing toward ELECTRIC produces WARM copy with window-dressing. Write each `electric_source` variant first within its tier, then COLD, then WARM.

**ELECTRIC + low outcome_quality (dramatic irony note):** Because ELECTRIC narration is keyed to `(outcome_quality, show_type_id, &"electric", electric_source)`, every ELECTRIC + lower-tier combination is an explicit authored slot per `electric_source` variant — authors receive the specific premise and can write to the dissonance. The room felt like something important happened. The morning after tells a different story. This is no longer a "lean into it when possible" instruction: it is a required authored piece of content for any act where ELECTRIC + low outcome can co-occur.

**Ghost show narration routing:** The ghost show morning-after narration (E1) is a **distinct authored content entry** from the regular `(failed, cold)` narration beat. It is NOT the same entry with conditional content. The content system disambiguates via an `is_ghost_show: bool` parameter passed alongside the narration context key: regular shows use `(outcome_quality, show_type_id, ambient_state, is_ghost_show = false)`; ghost shows use `(outcome_quality = &"failed", show_type_id, ambient_state = &"cold", is_ghost_show = true)`. Authors write the ghost show morning-after content as a fully separate entry in the act content brief — not as a variant of the failed+cold narration. The ghost show variant has extended content and diegetic specificity (wine bottles, phone by the door, absent NPC names); the regular failed+cold narration operates on the show that happened and failed. These are different scenes and must not share authored text or content routing. Authoring scope accounting: the 2 ghost show contexts (one per show type) are additional to the 40 regular contexts, for a grand total of 42 per act.

**Narrator identity *(resolves OQ-8):*** The show outcome narration voice is the player-character's first-person retrospective — speaking from after the night, looking back. This POV grants access to both how the room felt in the moment (ambient state + electric_source) and what it meant by morning (outcome_quality), without requiring omniscient access. The retrospective voice is consistent with the ghost show morning-after narration and with Pillar 3's wry, knowing comedy register. Authors should write narration as though the player-character is telling the story of the night, the following morning — aware of how it ended, still feeling how it felt at the time. This resolves the ELECTRIC + low outcome diegetic coherence problem: the narrator can say "the room felt like something was happening because of the work" (quality_driven) / "because of what we hung and what the scene needed to hear" (controversy/temperature_driven) — and then "but then the phone didn't ring" — because they experienced both, in sequence.

---

### States and Transitions

**Show state machine:**

| State | Description |
|---|---|
| `INACTIVE` | No show hosted this act. Invite phase active — player can build guest list. |
| `HOSTING` | Player triggered "Host a show." Attendance evaluation complete. Show night in progress. |
| `RESOLVING` | Featured beats complete. Outcome axes computing. |
| `COMPLETED` | Resolution written. History persisted. Act transition unlocked. |

No backward transitions. A show once opened cannot be cancelled.

**Per-NPC attendance resolution:**

| Path | States |
|---|---|
| Invited | `NOT_INVITED → INVITED_PENDING → {ACCEPTED \| ACCEPTED_HOSTILE \| BAILED \| DECLINED}` |
| Word-of-mouth | `WOM_CANDIDATE → {WOM_ARRIVED \| WOM_NO_SHOW}` |
| Crasher | `CRASHER_EVALUATED → {CRASHER_PRESENT \| CRASHER_ABSENT}` |
| Night outcome | `ATTENDED → {REACTION_POSITIVE \| REACTION_NEUTRAL \| REACTION_NEGATIVE}` |

**Artwork sales states (transitions owned by Artwork System):**

| Transition | Trigger |
|---|---|
| `OWNED_DISPLAYED → SOLD` | Automatic sale or scripted negotiation accepted |
| `OWNED_DISPLAYED` + interest flag | Post-show interest expressed; piece stays on wall |

---

### Interactions with Other Systems

| System | Direction | What |
|---|---|---|
| **Loft / Wall Arrangement** | Reads | `WallArrangementManager.build_snapshot()` at show-start; `evaluate_arrangement_unlocks(snap)` at show-start |
| **Dialogue System** | Reads | `world_state` flags for `ShowReactionCondition` evaluation; `DialogueMemory.get_trust(npc_id)` for attendance gates |
| **Dialogue System** | Writes | Trust deltas via `DialogueMemory.set_trust(npc_id, delta)` — Show Outcome clamps each per-NPC delta to `[−trust_delta_cap, +trust_delta_cap]` before calling; `DialogueMemory.set_trust` does not re-clamp; world_state flags via `SceneActManager.set_flag()` |
| **Dialogue System** | Connects | `DialogueManager.session_completed` signal for show-night dialogue encounters (crasher, scripted negotiation) |
| **NPC / Character System** | Reads | `CharacterDefinition` for `conflicting_npcs`, show-type restrictions, `available_for_show_types`; `show_reactions: Array[ShowReaction]` *(X-SO-1 — applied 2026-05-21)* |
| **Scene / Act System** | Reads | `current_act`, movement temperature flags |
| **Scene / Act System** | Writes | `SceneActManager.set_flag()` for show outcome events; `SceneActManager.act_show_completed(show_type_id, outcome_quality)` to unlock act transition *(X-SO-2 — applied 2026-05-22)* |
| **Artwork System** | Writes | `ownership_state: SOLD` for sold artworks; all artwork data read through `WallSnapshot`, not directly |
| **Reputation System** | None (no direct interface) | Show Outcome does not call Reputation. The trust deltas it applies to attendees (`DialogueMemory.set_trust`) are what move the derived reputation score; `GameCoordinator` triggers `ReputationSystem.recompute(&"show")` after resolution and before the act advances *(revised 2026-10-22 — see `reputation-system.md`)* |
| **Economy System** *(provisional)* | Writes | `EconomySystem.add_cash(market_value, "show_sale")` per sold artwork; `deduct_cash(resolution_cost, "crasher_payoff")` on financial crasher resolution |
| **Save / Load System** | Registers | `SaveSystem.register_serializer("show_interest_state", serialize, deserialize)` — serializes per-interest-flag creation metadata only: `{ "{npc_id}.{artwork_id}": { "created_act": int } }`. All other show history flags (`show.attended.*`, `show.outcome_quality.*`, `last_show_had_controversy`, overexposure data, etc.) are written to `world_state` via `SceneActManager.set_flag()` and captured by the `scene_act` serializer — not by this one. |
| **UI System** | Consumer | `show_night_started` signal; featured beat content via signal; no summary screen |

*Cross-GDD additions:*
- **X-SO-1**: ✅ *Applied 2026-05-21* — `show_reactions: Array[ShowReaction]`, `trust_band_barks: Array[TrustBandBark]`, and `decline_trust_threshold: int` added to `CharacterDefinition` as Layer H in NPC/Character GDD.
- **X-SO-2**: ✅ *Applied 2026-05-22* — `act_show_completed(show_type_id: StringName, outcome_quality: StringName)` defined as method on `SceneActManager` in Scene/Act GDD. Show Outcome calls this method; Scene/Act records the outcome and triggers `try_advance_act()`.

## Formulas

### Schema SO-S1 — ShowDefinition (Resource)

`ShowDefinition` is an authored `Resource` subclass. One resource exists per show type per act. All fields are set in the Godot Inspector.

| Field | Type | Notes |
|---|---|---|
| `show_type_id` | `StringName` | `&"loft_exhibition"` or `&"street_popup"` |
| `act` | `int` | The act this definition applies to |
| `max_featured_beats` | `int` | 3 for loft exhibition, 2 for street pop-up |
| `min_artworks_displayed` | `int` | Precondition to host (2 / 1) |
| `word_of_mouth_pool` | `Array[WalkInEntry]` | Fixed authored walk-in candidates; see SO-S2 |
| `authored_crashers` | `Array[ShowCrasherEntry]` | Wild-card crashers authored at the scenario level |
| `ghost_show_rep_penalty` | `int` | Show-quality delta (SO-F2) assigned when a show is hosted with zero attendees. Default: −3. Classifies as `&"failed"` regardless of value; not written to the Reputation System |
| `ghost_show_trust_penalty` | `int` | Trust delta applied (via `DialogueMemory.set_trust`) to each of the up-to-2 highest-trust invited NPCs who did not attend a ghost show. Default: −5. Magnitude must stay within `trust_delta_cap` |

---

### Schema SO-S2 — WalkInEntry and ShowCrasherEntry

**WalkInEntry**

| Field | Type | Notes |
|---|---|---|
| `npc_id` | `StringName` | NPC who might walk in uninvited |
| `arrival_probability` | `float` (0.0–1.0) | Roll against this at show-start |
| `arrival_condition` | `StringName` | Optional world_state flag that must be set for the NPC to qualify. `&""` = always qualifies |

**ShowCrasherEntry**

| Field | Type | Notes |
|---|---|---|
| `npc_id` | `StringName` | NPC who crashes this show |
| `crash_condition` | `StringName` | Optional world_state flag check. `&""` = unconditional wild card |
| `is_wild_card` | `bool` | `true` = authored wild card; `false` = traceable (invite-conflict or debt) |

---

### Schema SO-S3 — ShowReaction

`ShowReaction` is a typed entry authored per NPC in `CharacterDefinition.show_reactions: Array[ShowReaction]` *(X-SO-1 — applied 2026-05-21)*.

| Field | Type | Notes |
|---|---|---|
| `reaction_type` | `StringName` | `&"featured_beat"`, `&"negotiation"`, `&"crasher_encounter"` |
| `condition` | `ShowReactionCondition` | Predicate evaluated at show-start or beat selection time |
| `dialogue_session_id` | `StringName` | Dialogue session to open when this reaction fires |
| `fires_once_per_playthrough` | `bool` | Default: `false`. Set `true` for act-defining moments |
| `fires_once_per_act` | `bool` | Default: `true` |
| `fires_after_npc` | `StringName` | Sequencing hint — this beat fires after the named NPC's beat. `&""` = no constraint |
| `flag_event` | `StringName` | World_state flag to write on fire. `&""` = no flag |
| `flag_entity` | `StringName` | Entity context for the flag |
| `priority` | `int` | Authored sort order for beat selection. In the **non-mandatory tier**: lower integer = higher selection priority among condition-gated beats. In the **mandatory tier** (`fires_once_per_playthrough`): used as tiebreaker when multiple mandatory beats are simultaneously eligible and compete for `max_featured_beats − 1` slots; overflow beats route to the post-show interstitial channel. Authors must assign distinct `priority` integers to all mandatory beats that could co-occur in the same show. |
| `grievance_type` | `StringName` | For `crasher_encounter` only: `&"financial_debt"`, `&"artistic_grievance"`, `&"personal_betrayal"`, `&"professional_rivalry"`, `&"ambient_disruption"` |
| `resolution_cost` | `int` | For financial resolution approach: cash amount deducted on success. `0` = sentinel value meaning Financial approach not authored — Financial branch is absent regardless of cash balance. Both Rule 5 (ACCEPTED_HOSTILE) and Rule 7 (crasher) gate on `resolution_cost > 0`. |

**Authoring rule — wall-specific conditions required for mandatory beats:** All `fires_once_per_playthrough` reactions must include at least one wall-specific condition field (`min_movement_counts`, `requires_focal_movement`, `required_placement_types`, or equivalent). A `fires_once_per_playthrough` reaction that fires on any wall regardless of curatorial choices is a story beat masquerading as a character reaction — a Pillar 1 violation. A debug `push_warning` is recommended when a mandatory beat has no wall-specific constraint in its `ShowReactionCondition`.

**Authoring rule — ACCEPTED_HOSTILE coverage:** Any NPC who can experience trust betrayal between invite and show can reach `ACCEPTED_HOSTILE` attendance mode. Authors must provide at least one `ShowReaction` with `condition.required_attendance_mode = &"accepted_hostile"` for each NPC who can reach this state before that act's content ships. A debug assertion fires in development builds when an NPC arrives `ACCEPTED_HOSTILE` and has no matching hostile-mode reaction — silently falling through to a trust-band bark designed for a neutral attendee is a Pillar 1 violation.

**Authoring rule — ACCEPTED_HOSTILE branch variety:** The primary trigger for `ACCEPTED_HOSTILE` is trust decay from neglect — precisely the condition that makes the Acknowledge branch effective. Without deliberate authorial construction, Acknowledge will be the correct branch in the majority of ACCEPTED_HOSTILE encounters, producing a degenerate resolution pattern where players learn to always Acknowledge hostile NPCs. For each NPC who can reach `ACCEPTED_HOSTILE` state, at least one ShowReaction authored in the same act must make Redirect or Financial the contextually optimal branch — not exclusively Acknowledge. Redirect is appropriate when the NPC's professional stake in the scene outweighs the personal grievance; Financial is appropriate when a specific debt or resource obligation underlies the hostility. Authors must be explicitly briefed on this requirement in the act content brief alongside the ACCEPTED_HOSTILE encounter design.

---

### Schema SO-S4 — ShowReactionCondition

All fields are optional. Omitted fields apply no constraint. All present constraints are AND-joined.

**Carried over from `LoftReactionCondition` (same semantics):**

| Field | Type | Meaning |
|---|---|---|
| `min_displayed_count` | `int` | Minimum total artworks in `OWNED_DISPLAYED` |
| `min_movement_counts` | `Dictionary[StringName, int]` | Minimum displayed pieces per named movement |
| `required_movement_temperature` | `Dictionary[StringName, int]` | Movement name → required temperature (−1, 0, or +1) |
| `requires_fresh_placement` | `bool` | At least one displayed piece has `hung_in_act == current_act` |
| `requires_established` | `bool` | At least one displayed piece has `hung_in_act < current_act` |

**New fields — show-context specific:**

| Field | Type | Meaning |
|---|---|---|
| `required_attendance_mode` | `StringName` | NPC's own attendance mode: `&"invited"`, `&"wom"`, `&"crasher"`, `&"accepted_hostile"`, `&"any"` |
| `required_co_attendees` | `Array[StringName]` | Named NPCs who must also be `ATTENDED` at this show |
| `blocked_by_co_attendees` | `Array[StringName]` | Named NPCs whose presence suppresses this reaction. Evaluated before beat selection. |
| `requires_crasher_present` | `bool` | Any crasher must be present |
| `min_sale_count` | `int` | At least N artworks must have sold before this beat fires |
| `max_sale_count` | `int` | No more than N artworks sold — reaction for a commercially cold show |
| `min_attendance_count` | `int` | Minimum total NPCs present at the show |
| `financial_pressure_flag` | `StringName` | A world_state flag encoding financial pressure (e.g., `&"player_in_debt"`) |
| `show_type` | `StringName` | `&"loft_exhibition"`, `&"street_popup"`, or `&""` (any) |
| `requires_focal_movement` | `StringName` | At least one `focal` prominence-tier piece belongs to this movement |
| `min_controversy_total` | `int` | Sum of `controversy_level` across all displayed artworks must meet this minimum |
| `required_placement_types` | `Dictionary[StringName, int]` | Minimum displayed pieces per placement type: `{ &"wall": 2, &"floor": 1 }` |

---

### Formula SO-F1 — Per-Artwork Sale Probability

**Purpose:** Determine the probability that a specific attending NPC buys a specific displayed artwork at this show.

**Inputs:**
- `artwork: ArtworkItem` — the candidate artwork
- `npc_id: StringName` — the attending NPC
- `act_price_multiplier: float` — current act's market demand multiplier (from `ActDefinition`)

**Formula:**

```gdscript
func sale_probability(artwork: ArtworkItem, npc_id: StringName, act_price_multiplier: float) -> float:
    var t_factor: float = get_stance_bonus(artwork, npc_id)
    var p_resist: float = get_price_resistance(artwork, act_price_multiplier)
    return clamp(
        B_RATE
        + (artwork.commercial_appeal * W_CA)
        - (artwork.controversy_level * W_CV)
        + t_factor
        - p_resist,
        0.0, 1.0
    )
```

*Note on cynically-commercial curation:* The sale formula does not apply a per-artwork cynicism penalty. Curatorial cynicism (high `commercial_appeal`, low `street_cred`, no controversy) is disincentivized on the reputation side: the `cq_disconnect` term in SO-F2 fires when `controversy > 0 AND quality < QUALITY_FLOOR`, and `TIER_RECEIVED_MIN = 6` ensures that a quality=0 wall cannot reach Well-Received through attendance alone. Commercial curation that lacks street credibility is penalised reputationally, not in sale probability — which is the correct system boundary (buyers evaluate work on its commercial merits; the scene evaluates it on critical ones).

**Constants (tuning knobs):**

| Constant | Default | Safe Range | Effect |
|---|---|---|---|
| `B_RATE` | `0.10` | `0.05–0.20` | Base probability before modifiers |
| `W_CA` | `0.07` | `0.05–0.10` | Weight per `commercial_appeal` tier |
| `W_CV` | `0.05` | `0.03–0.08` | Penalty per `controversy_level` tier |

**`T_factor` derivation** (NPC stance on this artwork from `artwork.npc_reactions[]`):

| Stance | T_factor |
|---|---|
| `love` | +0.15 |
| `respect` | +0.08 |
| `neutral` | 0.0 |
| `cool` | −0.08 |
| `hostile` | −0.15 |

No `npc_reactions` entry for this NPC → `T_factor = 0`.

**`P_resist` derivation** — W-1 resolution:

```gdscript
func get_price_resistance(artwork: ArtworkItem, act_price_multiplier: float) -> float:
    var expected_price := artwork.asking_price * act_price_multiplier
    return clamp((artwork.asking_price / expected_price) - 1.0, 0.0, 0.30)
```

*In MVP, `asking_price` never exceeds `asking_price × act_price_multiplier` (since `act_price_multiplier ≥ 1.0` always), so `P_resist = 0` for all pieces. The `act_price_multiplier` is the market context anchor — it raises what buyers expect to pay each act, making earlier-acquired pieces progressively easier to sell. If a future system tracks `market_value` independently, `P_resist` activates with no code change.*

**Sale resolution:**

One roll per artwork–NPC pairing (random float 0.0–1.0). Roll < `P_sale` → sale. The automatic floor fires on the first pairing that clears. Remaining pairings that clear set `show.interested.[npc_id].[artwork_id]` flags for post-show follow-up.

**Pairing evaluation order:** Artwork–NPC pairings are evaluated in prominence-tier order — focal artworks first, then secondary, then peripheral. Within each tier, NPCs are evaluated in attendance-arrival order. This canonical order ensures the artwork the player curated as most prominent is the first candidate to transact, aligning automatic sales with the player's curatorial argument. This order is also required for deterministic E7 and E12 edge case handling.

**Boundary conditions:**

| Condition | Result |
|---|---|
| 0 artworks displayed | No pairings — revenue = 0; ghost show path fires |
| All `commercial_appeal = 0`, `controversy_level = 3` | `P_sale` reaches 0 for neutral/hostile NPCs. Love-stance NPCs still have small probability. Very low floor. |
| All attending NPCs have `love` stance on all pieces | Max possible ≈ 0.46 at highest `commercial_appeal`. Cannot reach 1.0 through stacking. Intentional ceiling. |

---

### Formula SO-F2 — Reputation Delta

**Purpose:** Compute the integer show-quality delta that classifies the result tier (SO-S5) and drives `outcome_quality`. *(Revised 2026-10-22: this value is no longer written to the Reputation System — reputation is derived from NPC trust. The formula keeps its SO-F2 name and "rep_delta" variable for continuity.)*

```gdscript
func compute_reputation_delta(snap: WallSnapshot, show_result: ShowResult) -> int:
    if show_result.total_attendees == 0:
        return show_definition.ghost_show_rep_penalty
    # show_result.total_attendees: count of all arrived NPCs (invited + walk-in + crashers present)
    # Matches the ghost show definition in Rule 3 and E1 (zero attendees, not zero artworks)

    var quality      := compute_quality_score(snap)
    var controversy  := compute_controversy_score(snap)
    var temperature  := compute_temperature_alignment(snap)
    var overexposure := compute_overexposure_penalty(snap)
    var attendance   := compute_attendance_modifier(show_result)
    var curse        := compute_curse_penalty(snap)  # see SO-F3
    var cq_disconnect := get_controversy_quality_disconnect(controversy, quality)  # see below
    var low_controversy_entropy := compute_low_controversy_entropy(snap)   # see below

    return roundi(
        (quality     * W_QUALITY)
        + (controversy * W_CONTROVERSY)
        + (temperature * W_TEMPERATURE)
        - overexposure
        - curse
        - cq_disconnect
        - low_controversy_entropy
        + attendance
    )
```

**Defined constants used in SO-F2 and SO-S6:**

| Constant | Value | Source |
|---|---|---|
| `ARTWORK_STREET_CRED_MAX` | `3` | Artwork System — `street_cred` range 0–3 |
| `ARTWORK_CONTROVERSY_MAX` | `3` | Artwork System — `controversy_level` range 0–3 |
| `WARM_MAINTAIN` | `60` | Dialogue System — `trust_stored` warm threshold; used in SO-F2 attendance modifier and SO-S6 trust_band |
| `COLD_MAINTAIN` | `30` | Dialogue System — `trust_stored` cool (maintain) threshold; used in SO-S6 `trust_band` derivation (`trust_stored < COLD_MAINTAIN` → `&"cool"`). Confirmed from `dialogue-system.md` COLD_MAINTAIN constant. |

**Sub-scores:**

*Quality score — prominence-weighted street cred, normalised to 0.0–1.0:*
```gdscript
func compute_quality_score(snap: WallSnapshot) -> float:
    const WEIGHTS := { &"focal": 3.0, &"secondary": 2.0, &"peripheral": 1.0 }
    var total := 0.0
    var max_possible := 0.0
    for entry in snap.entries:
        var w: float = WEIGHTS.get(entry.prominence_tier, 1.0)
        total += entry.artwork.street_cred * w
        max_possible += ARTWORK_STREET_CRED_MAX * w
    # Local guard: max_possible can only be 0.0 if snap.entries is empty,
    # which the outer assert in compute_reputation_delta prevents at show-start.
    # Guard here catches any caller that bypasses the outer assert (test harness, refactor).
    if max_possible == 0.0:
        push_error("compute_quality_score: called with empty or zero-weight snapshot")
        return 0.0
    return total / max_possible
```
*Unknown tier fallback:* `WEIGHTS.get(entry.prominence_tier, 1.0)` silently defaults to weight `1.0` for unrecognised tier strings. This preserves valid normalisation (max_possible never reaches zero) but suppresses quality contribution by up to 66% without error signal. A debug `push_warning` should fire when the fallback is triggered. Authors must verify tier strings match exactly: `&"focal"`, `&"secondary"`, `&"peripheral"`.

*Cross-system coupling:* `ARTWORK_STREET_CRED_MAX = 3` is sourced from the Artwork System's `street_cred` field range [0–3]. If the Artwork System changes this range, `compute_quality_score` silently miscalibrates. Register this constant in `design/registry/entities.yaml` under `constants` with `source: design/gdd/artwork-system.md` and `referenced_by: [design/gdd/show-outcome.md]`. Same applies to `ARTWORK_CONTROVERSY_MAX = 3` in `compute_controversy_score`.

*Controversy score — net provocation signal (positive if scene wants it, negative if hostile):*
```gdscript
func compute_controversy_score(snap: WallSnapshot) -> float:
    if snap.entries.is_empty():
        push_error("compute_controversy_score: called with empty snapshot")
        return 0.0
    var score := 0.0
    for entry in snap.entries:
        var temp: int = snap.movement_temperature.get(entry.artwork.movement, 0)
        score += entry.artwork.controversy_level * temp
    return clamp(score / (snap.entries.size() * float(ARTWORK_CONTROVERSY_MAX) * 1.0), -1.0, 1.0)
```

*Temperature alignment — how well displayed movements match the current scene vibe:*
```gdscript
func compute_temperature_alignment(snap: WallSnapshot) -> float:
    if snap.entries.is_empty():
        push_error("compute_temperature_alignment: called with empty snapshot")
        return 0.0
    var alignment := 0.0
    for entry in snap.entries:
        alignment += snap.movement_temperature.get(entry.artwork.movement, 0)
    return clamp(alignment / float(snap.entries.size()), -1.0, 1.0)  # explicit float cast — matches compute_controversy_score defensive pattern
```

*Overexposure penalty — disincentive to re-hang the same works without rotation:*
```gdscript
func compute_overexposure_penalty(snap: WallSnapshot) -> float:
    var last_ids: Dictionary = get_last_show_artwork_ids()  # from world_state/save record
    var repeats := 0
    for entry in snap.entries:
        if entry.artwork_id in last_ids:
            repeats += 1
    return repeats * OVEREXPOSURE_RATE
```

*Controversy–quality disconnect penalty — prevents controversy-chasing from substituting for genuine curatorial substance:*
```gdscript
func get_controversy_quality_disconnect(controversy: float, quality: float) -> float:
    if controversy > 0.0 and quality < QUALITY_FLOOR:
        return CQ_DISCONNECT_PENALTY
    return 0.0
```

*Rationale:* Analogous to `C_PENALTY` in SO-F1: the underground scene reads high-controversy, low-quality curation as provocation-for-its-own-sake — generating cultural noise without artistic substance. Critical reception is tempered. Prevents the dominant strategy of stacking controversy + temperature without wall quality: a zero-quality wall with maximum controversy + temperature + attendance maxes at `0 + 6 − 4 + 5 + 5 = 12` (Well-Received), not Critically Acclaimed (≥15). At `quality_score ≥ QUALITY_FLOOR (0.40)` the penalty does not apply — a wall with genuine substance can fully leverage its cultural alignment.*

*Attention — pre-computed inputs:* `get_controversy_quality_disconnect` receives `controversy` and `quality` as already-computed floats (not `snap`), since both are used in the parent `compute_reputation_delta` call and computing them twice is wasteful.

*Consecutive-low-controversy entropy penalty — disincentivizes chronic safe curation:*
```gdscript
func compute_low_controversy_entropy(snap: WallSnapshot) -> float:
    # Fires when the current show AND the previous show both displayed zero controversial artworks.
    # Uses raw artwork controversy presence (any controversy_level > 0), NOT the signed
    # controversy_score — a curator showing controversial work in cold/hostile movement contexts
    # took a genuine artistic risk; using the signed score would penalise risk-taking curators
    # whose work didn't culturally land, which is a Pillar 1 violation.
    # First show (no prior data): get_last_show_had_controversy() returns true by default —
    # one free safe show before the penalty engages.
    var has_raw_controversy := snap.entries.any(func(e): return e.artwork.controversy_level > 0)
    if has_raw_controversy:
        return 0.0
    if get_last_show_had_controversy():
        return 0.0
    return LOW_CONTROVERSY_ENTROPY_PENALTY
```

*Rationale:* Low-controversy + high-temperature-alignment curation faces no other disincentive in SO-F2 — safe, culturally-aligned shows can reach Well-Received or above without any artistic risk. This term imposes a mild reputational cost on consecutive risk-free shows, reflecting the underground scene's expectation that curators take positions, not just follow the temperature. The penalty is modest (default 2) and activates only after two consecutive shows with no controversial artworks displayed — one safe show is unpenalized. Shows displaying any artwork with `controversy_level > 0` completely avoid the penalty, regardless of whether that work's movement temperature was hot or cold. A curator who showed a controversial piece in a scene that wasn't ready for it took the risk; the penalty tracks risk-taking, not risk success. `get_last_show_had_controversy()` reads from the save record (persisted via Rule 12); returns `true` when no prior show data exists.

*Persistence required:* Show Outcome must write `last_show_had_controversy = snap.entries.any(func(e): return e.artwork.controversy_level > 0)` to world_state/save record at the end of every show (alongside `last_show_artwork_ids` per Rule 12). Raw presence check — not the signed `controversy_score`.

*Attendance quality modifier:*
- Each `REACTION_POSITIVE` attendee with `trust_stored ≥ WARM_MAINTAIN`: +0.5
- Each `REACTION_NEGATIVE` attendee: −0.5
- Output clamped: [−5.0, +5.0]

**Tuning knobs:**

| Constant | Default | Safe Range |
|---|---|---|
| `W_QUALITY` | `12` | `5–20` |
| `W_CONTROVERSY` | `6` | `3–10` |
| `W_TEMPERATURE` | `5` | `2–8` |
| `OVEREXPOSURE_RATE` | `1.5` | `1.0–3.0` per repeated artwork |
| `QUALITY_FLOOR` | `0.40` | `0.30–0.55` | Quality threshold (normalised 0.0–1.0) below which the controversy–quality disconnect penalty fires. At 0.40, walls with less than 40% of maximum possible quality trigger the penalty when controversy is also positive. |
| `CQ_DISCONNECT_PENALTY` | `4` | `2–6` | Fixed rep-delta deduction applied when `controversy > 0` and `quality < QUALITY_FLOOR`. Analogous to `C_PENALTY` in SO-F1 — prevents controversy-chasing without artistic credibility from reaching Critically Acclaimed. |
| `LOW_CONTROVERSY_ENTROPY_PENALTY` | `2` | `1–4` | Fixed rep-delta deduction applied when both the current show AND the previous show displayed zero controversial artworks (raw presence check: `controversy_level > 0`). Suppresses chronic safe-curation dominant strategy. Mutually exclusive with `CQ_DISCONNECT_PENALTY` (CQ fires when controversy is present; entropy fires when it is absent). |

**Output range:** Approximately −25 to +28 (before curse; unbounded below with curse). Maximum: quality=1.0×12 + controversy=1.0×6 + temperature=1.0×5 + attendance=+5.0 = 28 (no overexposure, no curse, no CQ disconnect, no entropy — controversial artworks present suppresses entropy). Minimum (no curse, MVP 6-slot loft): quality=0, controversy=−1.0×6=−6, temperature=−1.0×5=−5, overexposure=6×1.5=9, attendance=−5 → **−25**. Note: CQ disconnect (requires controversy_score > 0) and entropy penalty (requires no controversial artworks displayed) are mutually exclusive — the maximum combined penalty from these two terms in any single show is whichever one applies, never both. Post-expansion (9–10 slots, per Loft GDD tuning knob `POST_EXPANSION_SLOT_COUNT`): overexposure reaches up to 15, minimum extends to approximately **−31**. Reputation System owns its own bounds — no clamp applied here.

**Boundary conditions:**

**Guard invariant:** `snap.entries` must be non-empty before sub-scores are computed. The host precondition (Rule 3: `min_artworks_displayed` enforced) guarantees this at show-start. A defensive `assert(!snap.entries.is_empty(), "WallSnapshot is empty at reputation computation — host precondition violated")` should be added in the implementation before entering sub-score functions. (See also AC-23.)

| Condition | Result |
|---|---|
| 0 artworks displayed | Returns `ghost_show_rep_penalty` via early return (total_attendees == 0 fires first when no art is present); division-by-zero guard also required per the invariant above |
| All `street_cred = 0` | `quality_score = 0`; `cq_disconnect` fires if `controversy > 0`; reputation driven by controversy−penalty and temperature |
| All cooling movements | `temperature_alignment = −1.0`; `controversy_score` also negative — the scene noticed you're behind the curve |
| Same artworks as last show (full overexposure) | Penalty up to `slot_count × OVEREXPOSURE_RATE` (≈ 9.0 at 6 slots). Also suppresses ELECTRIC eligibility — full overexposure reduces the ELECTRIC pre-score by up to 9.0, making ELECTRIC unreachable when all artworks repeat. |

---

### Formula SO-F3 — Curse Penalty

**Purpose:** Apply `curse_effects` from cursed artworks in the `WallSnapshot` to the reputation delta. Fires as part of `compute_reputation_delta` (see the `curse` term in SO-F2 above).

```gdscript
func compute_curse_penalty(snap: WallSnapshot) -> float:
    var penalty := 0.0
    for entry in snap.entries:
        if not entry.artwork.cursed:
            continue
        if entry.artwork.curse_triggered:
            continue  # curse fires only once per playthrough; already applied in a prior show
        for effect in entry.artwork.curse_effects:
            match effect.effect_type:
                &"reputation_damage":
                    penalty += effect.magnitude * CURSE_DAMAGE_CONSTANT
                &"show_score_penalty":
                    penalty += float(effect.magnitude)
                # other effect types (forced_break, debt_increase, npc_relationship_damage)
                # are handled by their respective systems, not here
    return penalty
```

**Constant:**

| Constant | Default | Safe Range | Effect |
|---|---|---|---|
| `CURSE_DAMAGE_CONSTANT` | `2.0` | `1.0–4.0` | Scales `reputation_damage` magnitude from curse effects |

**Curse floor enforcement:** The Artwork System guarantees that before delivering `curse_effects` to Show Outcome, the summed magnitude is floored at 1 if multiple effects cancel. Show Outcome applies the penalty additively to the delta — no floor enforcement in this formula. The Reputation System owns the final rep score floor.

**`curse_triggered` write:** After `compute_reputation_delta` returns, Show Outcome writes `curse_triggered = true` on each cursed entry whose effects fired this show. This prevents re-firing on subsequent shows.

**Player feedback requirement *(outcomes traceable to choices):*** After a show where SO-F3 fires, at least one piece of authored content in the following act must provide a diegetic signal that the cursed piece's economic standing was affected — without exposing any numeric value. Acceptable forms: a dealer NPC declining to price the piece or commenting it isn't moving the way it should; a morning-after ambient fragment referencing unease about a specific piece; a conversation branch acknowledging the piece isn't commanding the interest it once did. The signal must be attributable to the curse's effect in hindsight, even if the player doesn't immediately connect cause and effect. This is the responsibility of the act's authored content, not the Show Outcome runtime — document the requirement in the act content brief for any act where a curse effect can fire.

---

### Schema SO-S5 — Show Result Tier Classification

After `compute_reputation_delta` returns the final integer delta, the result is classified into a named tier. The tier drives: `outcome_quality` payload on `act_show_completed`, the `show_value_multiplier` provided to the Economy System, and authored scene content.

```gdscript
func classify_result_tier(rep_delta: int) -> StringName:
    if rep_delta >= TIER_ACCLAIMED_MIN:    return &"critically_acclaimed"
    if rep_delta >= TIER_RECEIVED_MIN:     return &"well_received"
    if rep_delta >= TIER_MEDIOCRE_MIN:     return &"mediocre"
    return &"failed"
```

**Tier thresholds and multipliers:**

| Tier | `outcome_quality` | `rep_delta` range | `show_value_multiplier` |
|---|---|---|---|
| Critically Acclaimed | `&"critically_acclaimed"` | ≥ 15 | 1.4× |
| Well-Received | `&"well_received"` | 6–14 | 1.15× |
| Mediocre / Unremarkable | `&"mediocre"` | −4–5 | 1.0× |
| Failed Show | `&"failed"` | ≤ −5 | 0.75× |

*Ghost show:* classifies as `&"failed"` but does **not** pass a `show_value_multiplier` to the Economy System. Inventory `market_value` is unchanged for ghost shows — the 0.75× Failed tier multiplier applies only when artworks were actually presented and priced at a functional show. A show where nothing transacted has no commercial verdict to render as a price signal.

*Cursed piece modifier:* If any `curse_effects` fired, the Economy System applies an additional `×0.6` stacked on top of the show multiplier when updating `market_value`. This stacking logic lives in the Economy System, not here — Show Outcome provides only the base `show_value_multiplier` and must never compute or apply the ×0.6 itself.

**Rounding note:** `roundi()` in GDScript 4.4+ rounds ties away from zero. The effective pre-rounding boundaries are: Critically Acclaimed ≥ 14.5, Well-Received ≥ 5.5, Mediocre ≥ −4.5, Failed < −4.5. A delta of −4.5 before rounding classifies as Failed (not Mediocre) — the difference is a `show_value_multiplier` of 0.75× vs. 1.0×. A pre-rounding delta of 5.5 classifies as Well-Received; 5.4 classifies as Mediocre.

**Constants:**

| Constant | Value |
|---|---|
| `TIER_ACCLAIMED_MIN` | `15` |
| `TIER_RECEIVED_MIN` | `6` |
| `TIER_MEDIOCRE_MIN` | `−4` |

**Downstream writes:**
- `act_show_completed(show_type_id, outcome_quality)` → Scene/Act System (unlocks act transition)
- `show_value_multiplier` → Economy System via **binding protocol**: (1) all `add_cash` calls fire using the `market_value` captured in the `WallSnapshot` (pre-show prices, not retroactively adjusted); (2) after all sales resolve, Show Outcome calls `EconomySystem.apply_show_multiplier(show_value_multiplier)` as a single batched pass — the Economy System then updates `market_value` for all `OWNED_DISPLAYED` artworks that were not sold. This keeps sold-price vs. future-value distinct. Ghost shows skip this call entirely.

*Market value ceiling (cap stub):* Uncapped compounding of `show_value_multiplier` across acts can produce market values that exceed the game's intended pricing range. At 4 Critically Acclaimed shows, the effective multiplier is 1.4^4 ≈ 3.84× initial — a $15k piece would reach ~$58k, breaking the 1980s underground tone. Show Outcome passes `show_value_multiplier` to the Economy System, which is responsible for clamping the resulting `market_value` to `MARKET_VALUE_CAP`. **Provisional anchor: `MARKET_VALUE_CAP = $25,000`** (see Tuning Knobs) — this value must be confirmed and enforced in the Economy GDD before `apply_show_multiplier` is implemented. If `apply_show_multiplier()` would push any artwork's `market_value` above `MARKET_VALUE_CAP`, the Economy System applies a reduced effective multiplier for that piece only. Show Outcome does not enforce this ceiling — it is Economy System's responsibility. **Implementation gate:** `apply_show_multiplier()` must not be implemented until the Economy GDD formally adopts `MARKET_VALUE_CAP` as a defined and enforced constant. The provisional `$25,000` anchor in Tuning Knobs is a design signal to the Economy GDD author — it is not an enforcement contract until that GDD is written and approved.

---

### Schema SO-S6 — TrustBandBark

`TrustBandBark` is a typed entry authored per NPC in `CharacterDefinition` (Layer H, alongside `show_reactions: Array[ShowReaction]`). Fires for attending NPCs who did not receive a `ShowReaction` featured beat.

| Field | Type | Notes |
|---|---|---|
| `npc_id` | `StringName` | NPC this bark belongs to |
| `trust_band` | `StringName` | `&"warm"` (`trust_stored ≥ WARM_MAINTAIN`), `&"neutral"` (between `COLD_MAINTAIN` and `WARM_MAINTAIN`), `&"cool"` (`trust_stored < COLD_MAINTAIN`) |
| `reaction_quality` | `StringName` | `&"positive"`, `&"neutral"`, `&"negative"` — matches the NPC's resolved `reaction_quality` at the show |
| `bark_text` | `String` | The authored line. Must be character-specific and reference the wall, the relationship, or both. Generic lines that could belong to any NPC are a Pillar 1 violation. |
| `fires_once_per_playthrough` | `bool` | Default `false`. Set `true` to prevent the same bark repeating across acts for this trust/reaction combination. |
| `condition` | `ShowReactionCondition` | Optional additional filter. `null` = always fires for this `trust_band × reaction_quality`. |

**`reaction_quality` derivation for non-featured-beat NPCs:** For attending NPCs who did not receive a `ShowReaction` featured beat, `reaction_quality` is derived from their `trust_band` at show-start: `&"warm"` → `&"positive"`, `&"neutral"` → `&"neutral"`, `&"cool"` → `&"negative"`. This ensures the bark selection matrix has a value for every attending NPC without requiring a separate evaluation pass. Featured-beat NPCs carry their `reaction_quality` from the authored beat outcome as normal.

**Authoring requirement:** Authors must provide at minimum 9 barks per NPC (3 trust bands × 3 reaction qualities). **At least 3 of the 9 barks per NPC must directly reference the specific wall configuration or a specific artwork's movement/quality** — either through a wall-specific `ShowReactionCondition` filter or an explicit wall reference in `bark_text` (e.g., naming a movement, a piece the NPC has seen before, or the feel of the room's curation). The remaining 6 may be relationship-contextualised without wall specificity, provided the trust-band and reaction-quality context gives them character specificity. Generic lines that could apply to any wall, any show, or any NPC are a Pillar 1 and 2 violation.

**Wall-specific bark requirement is per act:** The 3/9 wall-specific minimum applies to each act independently, not once across the game's NPC content. Wall-specific barks reference artworks, movements, or placements by name — which change act to act. A bark written for Act 1 movements is not reusable in Act 3 without revision. Authors must write new wall-specific bark content for each act rather than reusing prior-act content in later shows.

**Authoring scope acknowledgement:** At 6–8 NPCs × 9 bark categories = 54–72 barks per show type per act. This is the largest single authoring surface in the Show Outcome System. This scope is committed to in the full-production spec and must be tracked in the authoring budget per act. Authors should write bark content in parallel with featured beat content — not as an afterthought.

---

### Schema SO-S7 — ShowResult

`ShowResult` is the ephemeral runtime struct passed to `compute_reputation_delta` and `compute_attendance_modifier`. It is assembled by `ShowOutcomeManager` during show night and passed by value to resolution functions.

| Field | Type | Notes |
|---|---|---|
| `total_attendees` | `int` | Count of all arrived NPCs (invited + walk-in + crashers present). When 0, ghost show path fires. |
| `invited_attendees` | `Array[StringName]` | NPC IDs of invited NPCs who attended (ACCEPTED or ACCEPTED_HOSTILE). Walk-ins excluded. Used for ELECTRIC attendance floor check. |
| `attendee_reactions` | `Dictionary[StringName, StringName]` | `npc_id → reaction_quality` (`&"positive"`, `&"neutral"`, `&"negative"`). Populated after featured beats complete; empty during ambient state evaluation. |
| `execution_log` | `Array[StringName]` | Beat execution order — populated in order as each beat's `dialogue_session_id` fires during show night. Used for execution-order assertions in tests (see AC-17b). Empty until the first beat fires. |
| `show_type_id` | `StringName` | Mirrors `ShowDefinition.show_type_id`. |

*`attendee_reactions` is populated progressively:* featured-beat NPCs receive their `reaction_quality` from the authored beat outcome; non-featured-beat NPCs receive their derived value (from trust_band — see SO-S6) at the end of the beat selection phase, before Resolution begins.

---

## Edge Cases

**E1 — Ghost show (zero attendees)**
Player hosts a show having invited no one (or all invitees declined/bailed) and the word-of-mouth pool produced no walk-ins. Resolution:
- Financial result = zero
- `rep_delta = ghost_show_rep_penalty` (default −3; authored on `ShowDefinition`)
- Ambient state = COLD (forced, regardless of other conditions)
- Result tier = `&"failed"` (regardless of rep_delta value)
- **No `show_value_multiplier` applied** — inventory `market_value` is unchanged. The ghost show does not pass a multiplier to the Economy System. A show where nothing transacted has no commercial verdict to render as a price signal.
- If player had invited any NPCs this act: `absent_from_show.[npc_id]` flag written for up to 2 highest-trust (`trust_stored`) invited NPCs. These flags unlock authored follow-up dialogue options in the next act ("You said you'd come."). Each of those same NPCs also receives a trust delta of `ghost_show_trust_penalty` (default −5) via `DialogueMemory.set_trust` — this is how a ghost show registers in the derived reputation score (if those NPCs are weighted); with no invitees there is no reputational effect.
- After resolution, a **morning-after narration beat** fires before the act transition unlocks. This occupies the Rule 15 post-show slot as the ghost show variant of the `&"failed"` outcome narration. It is a brief authored narration — the loft the day after, the wine bottles, the phone by the door. Authors must provide this scene per act.

  **Ghost show morning-after choice:** After the narration text, when at least one NPC was invited but did not attend, the player is presented with a single authored choice:
  - **[Call]** `Call [highest-trust absent NPC]` — opens a brief authored dialogue encounter with that NPC (2–4 authored lines; they may answer or not). On dialogue close: sets world_state flag `show.called_after_ghost.[npc_id]`. Authors must provide this call encounter per absent NPC per act.
  - **[Leave it]** — no additional content; act transition becomes available.

  The `show.called_after_ghost.[npc_id]` flag is available for authored dialogue branches in the next act (NPC acknowledgement of the call or its absence — relationship texture, not a system gate). This is the active choice surface required by Pillar 4: the ghost show is not a passive cutscene but a complication that opens a relational decision.
- **Personalization note:** The narration should reference the highest-trust absent NPC by name via a variable-substitution slot (minimum: one authored line fragment per NPC who appears in `absent_from_show`). **Substitution token format:** Authors write `{absent_npc_0}` for the highest-trust absent NPC and `{absent_npc_1}` for the lower-trust absent NPC (when two are flagged). At runtime, the content system resolves these tokens against the ordered `absent_from_show` flag list before displaying narration text. An "authored line fragment" means authored text containing at least one `{absent_npc_N}` token — not a separate authored line per NPC name. Even one specific line ("The phone by the door is quiet. {absent_npc_0} has your number.") prevents the scene from reading as generic consequence rather than specific loss. **When two NPCs are written to `absent_from_show` (the maximum), the narration must name both.** At minimum, the narration must include a second variable-substitution slot (or a second authored line fragment) for the lower-trust absent NPC. An author shipping ghost show narration with only one variable-substitution slot is writing content that silently erases one of the two flagged relationships — a Pillar 1 violation at the scene specifically designed to prevent generic consequence. Authors must provide at least one line fragment per act that references both absent NPCs when `absent_from_show.size() == 2`.
- **Zero-invites ghost show variant:** When the ghost show fires with zero NPCs invited this act, no `absent_from_show` flags are set (per AC-45c), and the NPC-name personalization requirement above cannot apply. The morning-after choice (call option) is also absent — the phone is present but the player has no one to call. The beat is narration-only; act transition becomes available after the narration completes. Authors must provide a separate morning-after narration variant keyed to `(ghost_show, absent_count = 0)`. This variant describes the empty loft without referencing any absent guest by name — the silence is total, uncomplicated by expectation. One zero-invites variant per show type per act is required. This is a distinct authoring entry from the personalized ghost show variants; the content system must surface it separately to authors in the act content brief.

No error state. The ghost show is a complication with authored consequences, not a failure with a wall of silence. Per Pillar 4: wrong choice → complication + new content, not punishment + nothing.

**E2 — All invitees bail or decline**
Player invited guests, but all declined or bailed last minute. The show runs with word-of-mouth walk-ins only (if any). If those also don't show, E1 applies. If one walk-in shows, the show runs with one attendee. Rule: a show with at least one attendee is never a ghost show.

**E3 — Crasher is a high-trust NPC**
An NPC the player has high trust with crashes the show — loan shark who's developed a fondness for them, a friend acting out. The crasher encounter dialogue must read the current `trust_stored` and surface the correct register (warmer, funnier, more complicated) rather than a flat hostile beat. `grievance_type` and `trust_stored` together determine available approaches and authored beat tone.

**E4 — Two crashers in the same show**
Wild-card crashers are capped at 1 per show. Traceable crashers from invite-list conflicts have no explicit cap — two could theoretically fire. Rule: if more than 1 crasher is present, only the first (by authored priority) receives a featured beat slot. The second crasher is present in the ambient layer with an interstitial bark but no dialogue encounter. The show cannot have two simultaneous crasher featured beats.

**E5 — Scripted negotiation with a buyer who also crashes the show**
An NPC is scheduled for a negotiation beat AND crashes the show (because a condition changed between show-start evaluation and beat selection). Rule: `crasher_encounter` reaction type takes priority over `negotiation` for the same NPC. If the crasher encounter resolves to `Resolved` or `Partial`, the negotiation opportunity is deferred to a post-show interest flag.

**E6 — `fires_after_npc` references an NPC who didn't attend**
Beat B says `fires_after_npc: "sofia"`. Sofia didn't show. Rule: `fires_after_npc` is a sequencing hint, not a gate. If the referenced NPC is absent, Beat B is positioned first in its priority tier. It does NOT inherit `required_co_attendees` from the NPC it references.

**E7 — All artworks sold before scripted negotiation fires**
The scripted negotiation beat targets a specific artwork. By the time the beat fires, the artwork has already sold via the automatic floor. Rule: if the target artwork is `SOLD`, the negotiation beat is suppressed and the NPC receives an authored fallback interstitial ("I heard you already moved it — someone got there first"). The NPC's interest flag is still set for the next piece they show interest in.

**E8 — Show hosted with no `ShowDefinition` for this act/type**
Authors failed to create a `ShowDefinition` resource for Act 2 loft exhibition. Rule: Show Outcome falls back to the most recent authored `ShowDefinition` for this show type (lower act number). If no `ShowDefinition` exists at all for this type, an assert fires in debug; in release, show runs with defaults: `max_featured_beats = 2`, empty pools, no authored crashers.

**E9 — Act boundary fires during a show**
Show Night cannot be interrupted by an act boundary — the show IS the act boundary event. The show must complete and reach `COMPLETED` state before `act_boundary_entered` is processed. If the act boundary signal fires while in `HOSTING` state, it is queued and fires after `COMPLETED` is reached.

**E10 — `commit_to_acquire.[npc_id]` flag set but player never follows through**
A flattery resolution in a crasher encounter sets `commit_to_acquire.[npc_id]`. If the player never acquires that NPC's work in the following act, the NPC carries a `pledge_unfulfilled.[npc_id]` flag at the next act boundary. The pledge is social, not a hard system gate — the NPC may reference it in dialogue. No mechanical penalty; only a relationship consequence.

**E11 — `overexposure_penalty` on first show (no prior show data)**
`get_last_show_artwork_ids()` returns an empty dictionary if no prior show has been hosted. `overexposure_count = 0`; penalty = 0. No special handling needed.

**E12 — Artwork sold at show is the clue-artwork for an active ArrangementClue**
The clue-artwork transitions to `SOLD` and is removed from the wall. Any `arrangement_unlock` conditions requiring it to be `OWNED_DISPLAYED` become permanently unsatisfiable. The linked `fires_once_per_playthrough` reaction remains in the unfired set — it will never fire. Authors must ensure ArrangementClue artworks are either story-protected from show sales or carry authored fallback dialogue for the "clue was sold" case.

## Dependencies

### Upstream (this system depends on)

**Loft / Wall Arrangement System** (`design/gdd/loft-wall.md`) — Primary data input.
- Receives `WallSnapshot` via `WallArrangementManager.build_snapshot()` at show-start
- Calls `WallArrangementManager.evaluate_arrangement_unlocks(snap)` at show-start
- Reads: `SnapshotEntry.artwork`, `hung_in_act`, `placement_type`, `prominence_tier`, `adjacent_artwork_ids`; `WallSnapshot.act_at_show`, `movement_temperature`

**Dialogue System** (`design/gdd/dialogue-system.md`) — Relationship state + flag reads + show-night encounters.
- Reads `world_state` flags via `SceneActManager.has_flag()` for `ShowReactionCondition` evaluation and attendance decisions
- Reads `DialogueMemory.get_trust(npc_id)` for attendance gate evaluation
- Connects to `DialogueManager.session_completed` for crasher and negotiation encounters
- Writes trust deltas via `DialogueMemory.set_trust(npc_id, delta)` (capped at `trust_delta_cap = ±20`)

**NPC / Character System** (`design/gdd/npc-character.md`) — Attendee data and authored reactions.
- Reads `CharacterDefinition` for `conflicting_npcs`, `available_for_show_types`, NPC tier
- Reads `CharacterDefinition.show_reactions: Array[ShowReaction]`, `trust_band_barks: Array[TrustBandBark]`, `decline_trust_threshold` *(X-SO-1 — applied 2026-05-21)*
- NPC System does not read Show Outcome state directly

**Scene / Act System** (`design/gdd/scene-act.md`) — Coordinator.
- Reads `SceneActManager.current_act`
- Reads movement temperature world_state flags via `SceneActManager.has_flag()`
- Writes world_state flags via `SceneActManager.set_flag()` for show outcome events
- Calls `SceneActManager.act_show_completed(show_type_id, outcome_quality)` to make act transition available *(X-SO-2 — applied 2026-05-22; Scene/Act GDD updated)*

**Artwork System** (`design/gdd/artwork-system.md`) — All artwork data via WallSnapshot; ownership state writes.
- Does NOT call Artwork System directly — artwork data comes through `WallSnapshot`
- Writes `ownership_state: SOLD` for artworks sold at the show
- Does NOT write `current_location` — artwork sold at a show stays at the loft until collected

### Downstream (this system is depended on by)

**UI System** (#9 — Not Started) — Consumer of show-night event signals and post-show state.

**Art Critics System** (#15 — Not Started) — Reads show outcomes to form critic reactions and reviews.

**Show Organization System** (#18 — Not Started) — Will add modifiers to show outcomes (catering quality, performance artist, champagne level).

### Provisional Dependencies (GDDs not yet authored)

**Reputation System** (#10 — Designed, In Review; `reputation-system.md`) — *no longer a provisional write dependency (revised 2026-10-22)*
- Show Outcome does NOT write reputation and has no interface to it. The Reputation System derives its score from NPC trust; the per-NPC trust deltas Show Outcome applies via `DialogueMemory.set_trust` are what move it.
- Show Outcome does NOT read the current reputation in MVP. In Vertical Slice, attendance may read the tier via `get_reputation_tier()` or the `reputation.tier.*` flags (OQ-SO-3).
- Ordering requirement: `GameCoordinator` runs `ReputationSystem.recompute(&"show")` after all show-night trust deltas are applied and before `act_show_completed` advances the act.

**Economy System** (#11 — Not Started)
- Show Outcome writes `add_cash(market_value, "show_sale")` per sold artwork
- Show Outcome writes `deduct_cash(resolution_cost, "crasher_payoff")` on successful financial crasher resolution
- Assumed interface: `EconomySystem.add_cash(amount: int, source: String) -> void` and `EconomySystem.deduct_cash(amount: int, source: String) -> void`

---

## Tuning Knobs

| Knob | Default | Safe Range | Effect |
|---|---|---|---|
| `B_RATE` | `0.10` | `0.05–0.20` | Base sale probability before all modifiers. Raise to make shows more financially rewarding overall. |
| `W_CA` | `0.07` | `0.05–0.10` | Weight per `commercial_appeal` tier in SO-F1. Raise to reward commercially accessible curation. |
| `W_CV` | `0.05` | `0.03–0.08` | Penalty per `controversy_level` tier in SO-F1. Raise to make controversial work harder to sell. |
| `W_QUALITY` | `12` | `5–20` | Quality component weight in SO-F2. Primary lever for reputation sensitivity to curatorial quality. *Tuning interaction:* `W_QUALITY` also feeds the ELECTRIC pre-attendance sub-score (`quality × W_QUALITY + controversy × W_CONTROVERSY + temperature × W_TEMPERATURE ≥ ELECTRIC_THRESHOLD`). Raising `W_QUALITY` lowers the quality floor needed to reach ELECTRIC — verify ELECTRIC_THRESHOLD still calibrates correctly after any change. |
| `W_CONTROVERSY` | `6` | `3–10` | Controversy component weight in SO-F2. Higher = scene reacts more strongly to provocation/conservatism alignment. *Tuning interaction:* Also feeds the ELECTRIC sub-score. Raising `W_CONTROVERSY` makes maximally controversial + hot work more likely to trigger ELECTRIC — check the controversy×temperature stacking note below. |
| `W_TEMPERATURE` | `5` | `2–8` | Temperature alignment weight in SO-F2. Higher = stronger reward/penalty for trend alignment. *Tuning interaction:* Also feeds the ELECTRIC sub-score. Adjust together with `W_CONTROVERSY` when rescaling cultural alignment sensitivity (see stacking note below). |
| `OVEREXPOSURE_RATE` | `1.5` | `1.0–3.0` | Reputation penalty per artwork repeated from the previous show. Higher = stronger rotation incentive. |
| `ghost_show_rep_penalty` | `−3` | `−8 to −1` | Authored per `ShowDefinition`. Show-quality delta assigned to an empty show (result tier is `failed` regardless; not written to Reputation). Reduced from prior −8 default; ghost show is a redirect consequence, not a hard punishment. |
| `ghost_show_trust_penalty` | `−5` | `−10 to −2` | Authored per `ShowDefinition`. Trust delta to each of the up-to-2 highest-trust invitees who did not attend a ghost show. The only way a ghost show registers in derived reputation. Stay well inside `trust_delta_cap` (±20): this is a redirect consequence, not a punishment. |
| `max_featured_beats` | `3 / 2` | `1–4` | Per `ShowDefinition`. Hard cap on authored vignette scenes per show (loft / pop-up). |
| `attendance_quality_cap` | `±5.0` | `±3.0–±7.0` | Clamp on the attendance quality modifier in SO-F2. Prevents a single high-trust room from dominating the reputation score. |
| `PRESS_THRESHOLD` | `0.35` | `0.25–0.45` | Minimum `P_sale` for an NPC to qualify the commercial press opportunity (Rule 14 — featured beat branch). Minimum qualifying condition: `commercial_appeal = 2` + `love` stance + `controversy_level = 0` → P_sale = 0.10 + 0.14 + 0.15 = 0.39 ≥ 0.35. CA=2 + love + controversy=1 → P_sale = 0.34 (below threshold). Note: SO-F1 has no per-artwork cynicism penalty — sale probability depends only on commercial_appeal, controversy level, NPC stance, and P_resist. |
| `negotiation_premium_multiplier` | `1.25×` | `1.1–1.5×` | Authored per `ShowReaction` on the NPC. The markup the player requests when pushing for more in a scripted negotiation. |
| `CURSE_DAMAGE_CONSTANT` | `2.0` | `1.0–4.0` | Scales `reputation_damage` magnitude from cursed artwork `curse_effects` in SO-F3. |
| `TIER_ACCLAIMED_MIN` | `15` | `10–20` | Minimum `rep_delta` to classify as Critically Acclaimed. |
| `TIER_RECEIVED_MIN` | `6` | `6–9` | Minimum `rep_delta` to classify as Well-Received. Raised from 5 to close the blank-wall path: quality=0, controversy=0, temperature=0 + max attendance = 5.0 < 6 = Mediocre. Going below 6 re-enables this path and is not a safe tuning range. *Tuning interaction:* raising `TIER_RECEIVED_MIN` within the safe range widens the Mediocre band — at TIER_RECEIVED_MIN=7, the Mediocre band is −4 to 6 (11 points wide, up from 9 at default). Consider whether `TIER_MEDIOCRE_MIN` should also be raised to preserve the band's relative width. |
| `TIER_MEDIOCRE_MIN` | `−4` | `−6 to −2` | Minimum `rep_delta` to avoid Failed tier. |
| `ELECTRIC_THRESHOLD` | `15` | `10–20` | Pre-attendance sub-score required to trigger ELECTRIC ambient state (Rule 13). Shares the default value of `TIER_ACCLAIMED_MIN` but is a distinct constant — ELECTRIC gates the ambient evaluation using an intermediate sub-score, not the final rep-delta. Tune independently: raising `TIER_ACCLAIMED_MIN` does not raise the ELECTRIC threshold without also changing this constant. *Tuning interaction:* widening the gap between `TIER_ACCLAIMED_MIN` and `ELECTRIC_THRESHOLD` increases the frequency of ELECTRIC + sub-acclaimed show combinations — at TIER_ACCLAIMED_MIN=20 with ELECTRIC_THRESHOLD=15, the full ELECTRIC sub-score range (15–28) maps below the Acclaimed threshold, meaning most ELECTRIC shows will not be Acclaimed. This raises authored content pressure: more ELECTRIC + Well-Received/Mediocre narration contexts become reachable and must be written (see Rule 15 required slots). |
| `LOW_CONTROVERSY_ENTROPY_PENALTY` | `2` | `1–4` | Fixed rep-delta deduction applied when both the current show AND the previous show displayed zero artworks with `controversy_level > 0` (raw presence check — NOT `controversy_score > 0.0`; see entropy rationale in SO-F2). Disincentivizes chronic safe curation. The penalty is 0 when any artwork with `controversy_level > 0` was shown in either show — risk taken in a cold/hostile movement still counts as risk. First show of a playthrough: `get_last_show_had_controversy()` returns `true` by default (one free safe show). |
| `MARKET_VALUE_CAP` | `$25,000` *(provisional)* | — | Provisional maximum `market_value` for any single artwork, regardless of `show_value_multiplier` compounding across acts. Without a cap, 4 Critically Acclaimed shows → 3.84× initial price; a $15k piece would reach ~$58k (breaks 1980s underground tone). This value is a design anchor for the Economy GDD author — it must be formally defined and enforced in the Economy GDD before `apply_show_multiplier` is implemented. Show Outcome does not enforce this ceiling. |

**Knob interaction note — controversy × temperature nonlinear stacking:** Both `W_CONTROVERSY` and `W_TEMPERATURE` draw from the same `movement_temperature` source in the WallSnapshot. For work that is both highly controversial and culturally hot (temperature = +1), the controversy term (`controversy_level × temperature × W_CONTROVERSY / normaliser`) and the temperature term (`alignment / entries.size() × W_TEMPERATURE`) both fire positively. The effective cultural alignment weight for maximally controversial, maximally hot work is closer to W_CONTROVERSY + W_TEMPERATURE = 11, not just W_TEMPERATURE = 5. This stacking is intentional: the scene's endorsement of provocative work is the most powerful reputation signal available. Tuners adjusting either knob independently should be aware that the other knob is partially in play. Adjust both together when rescaling cultural alignment sensitivity. Additionally, ELECTRIC requires cultural alignment — it cannot fire on curatorial quality alone (`quality × W_QUALITY` maximum = 12, which does not reach `ELECTRIC_THRESHOLD` (default 15) without positive controversy or temperature contribution).

---

## Visual/Audio Requirements

*Full specification deferred to the Audio System GDD (#14) and UI System GDD (#9). Notes for authoring:*

- Show night ambient layer should carry distinct audio texture per show type: intimate loft exhibition (muted conversation, wine poured, quiet background music) vs. street pop-up (outdoor ambient, passing traffic, louder crowd fragments)
- Featured beat scenes use the standard dialogue screen — no separate UI treatment needed; the show night IS a dialogue context
- Crasher arrival should have a distinct ambient audio cue (a shift in room tone, not a stinger) — the room changes, the player notices before the character speaks
- Post-show transition: no summary screen, no score reveal. A brief authored narration beat or ambient fade is sufficient before the act boundary loads

---

## UI Requirements

*Full specification deferred to the UI System GDD (#9). Notes for authoring:*

- **Pinboard / loft notepad**: A diegetic clickable object in the loft scene. On examine: displays the current invite flag set as character names (not a formal list). No add/remove controls — invitations are issued through dialogue only. Read-only UI. **Ambient visual state (two-state sprite)**: the pinboard must show a visible change without the player clicking it, so the invite list status is readable at a glance from the loft scene. Empty state = bare pinboard; has-names state = pinned notes visible. *The has-names state is a binary visual signal* — the sprite shows "notes visible on board" regardless of invite count. Individual NPC names are not required to be legible on the ambient sprite at EGA resolution; names are readable only via examine interaction. This prevents resolution constraints from capping invite list capacity. This ambient state updates within the same frame as the world_state flag write.
- **"Host a show" action**: Available as a loft interaction when preconditions are met. **Two distinct locked states** must be visually distinguishable: (a) not enough art displayed — the player should be able to read this from the walls themselves; (b) already hosted this act — the label or icon should communicate "done for now," not "broken." Both locked states are greyed out, but the visual treatment differs (e.g. different icon state, different tooltip-on-examine text). No explicit reason label is shown on hover — the player infers context from the loft.
- **Show night display**: Reuses the dialogue screen layout. Ambient layer text is narration (no speaker portrait). Featured beats use the standard NPC portrait + dialogue text format.
- **No show outcome summary screen**: Financial and reputation results are NOT displayed. Post-show state is communicated through: cash balance in the persistent HUD, NPC dialogue in the following act, and the loft's visual state.
- **Crasher encounter**: Indistinguishable in presentation from any other dialogue encounter — same screen, same layout. The drama is in the content, not in a special UI mode.

---

## Acceptance Criteria

**Show lifecycle:**
- [ ] AC-1: "Host a show" action is unavailable if fewer than `min_artworks_displayed` artworks are in `OWNED_DISPLAYED`
- [ ] AC-2: "Host a show" action is unavailable if a show has already been hosted this act
- [ ] AC-2b: "Host a show" action is unavailable when the player is not at the loft location, even when artworks are displayed and no show has been hosted this act. *Verified by: unit test asserting the precondition gate fails when `current_location != loft_location_id`, with artworks displayed and no prior show this act.*
- [ ] AC-3: Issuing an invitation via dialogue sets `invited.[npc_id]` in world_state; the pinboard object's displayed name list updates within the same frame that the dialogue session closes — no scene reload or save/load cycle required. *Verified by: (1) issue invitation, (2) immediately examine pinboard, (3) confirm NPC name appears.*
- [ ] AC-4: When show-start attendance evaluation produces zero attendees (`show_result.total_attendees == 0`), the ghost show resolution path fires: `ghost_show_rep_penalty` is used as `rep_delta`, no featured beats are selected, `show.ambient_state == &"cold"`, no `show_value_multiplier` is passed to the Economy System, and the Rule 15 ghost show morning-after narration fires instead of the standard outcome narration. *Verified by: automated test with a non-empty WallSnapshot (artworks present) and ShowResult.total_attendees = 0 — confirming the guard checks attendees, not artwork count.*
- [ ] AC-5: Show state machine rejects backward transitions. Given the show is in `HOSTING` state; when code attempts to set state `INACTIVE`; then state remains `HOSTING` and a warning is emitted. *Two separate assertions required: (1) state assertion — `show_state == HOSTING` after the attempted transition (direct property check); (2) rejection-capture assertion — the attempted transition is recorded. Test seam: wrap `ShowOutcomeManager._set_state(new_state: StringName)` in a method that appends to `rejected_state_changes: Array[StringName]` when the transition is illegal — assert this array contains the rejected state name. Standard GUT `push_warning` interception is insufficient without a custom logger redirect; use the array-based test seam instead. These cannot be verified by the same test setup.*

**Attendance:**
- [ ] AC-6: An NPC whose `trust_stored` at show-start falls below the authored `decline_trust_threshold` on their `CharacterDefinition`, but who holds a valid `invited.[npc_id]` world_state flag, is resolved as `ACCEPTED_HOSTILE` (not `DECLINED`). *Requires: `decline_trust_threshold` authored field on `CharacterDefinition`. Verified by: unit test with trust_stored = decline_trust_threshold − 1.*
- [ ] AC-7: An NPC with world_state flag `cannot_attend_show.[npc_id]` does not attend regardless of invitation or trust level
- [ ] AC-8: Show Outcome data-contract: when an NPC resolves as `BAILED_LAST_MINUTE`, `show.bailed.[npc_id]` is written to world_state and `show.declined.[npc_id]` is absent; when an NPC resolves as `DECLINED`, `show.declined.[npc_id]` is written and `show.bailed.[npc_id]` is absent. *Verified by: unit test asserting correct flag write per attendance resolution path.* [The requirement that authored bail follow-up dialogue be reachable from `show.bailed.[npc_id]` is the Dialogue System's responsibility and should be filed as an AC in the Dialogue/NPC GDD.]
- [ ] AC-9: If a walk-in's `arrival_condition` flag is set after the invite phase concludes but before "Host a show" is triggered, the walk-in's arrival is evaluated correctly against the flag's current value at show-start. *Verified by: integration test that sets arrival_condition flag post-invite, starts show, confirms walk-in arrives.*
- [ ] AC-10: Walk-ins with a failed `arrival_condition` flag check do not appear regardless of `arrival_probability`

**Crashers:**
- [ ] AC-11: A traceable crasher fires only when its authored crash condition flags are all set in world_state
- [ ] AC-12: A wild-card crasher fires at most once per show instance. When two wild-card crashers' `crash_condition` flags are simultaneously satisfied in a single `ShowDefinition`, only the first (by authored priority in `authored_crashers`) fires its `crasher_encounter` beat; the second is suppressed for this show. *Verified by: integration test with two wild-card entries both eligible in the same show — confirm only one `crasher_encounter` dialogue session opens.*
- [ ] AC-13: For each of the five authored `grievance_type` values — `&"financial_debt"`, `&"artistic_grievance"`, `&"personal_betrayal"`, `&"professional_rivalry"`, `&"ambient_disruption"` — a crasher encounter opens a `DialogueManager` session before any trust delta is applied. *Verified by five separate integration tests, one per grievance_type fixture, each asserting: (1) `DialogueManager.session_completed` signal is received (session opened), and (2) a call-order spy on `DialogueMemory.set_trust` and the mock Economy System confirms zero `set_trust` / Economy calls were recorded at the moment `session_completed` fires — use a call-order spy (e.g., `mock.get_call_count("set_trust") == 0` asserted inside the session_completed handler, before it returns). Separate test infrastructure for assertions (1) and (2) is required. Note (Definition of Ready): mock Economy System infrastructure must be confirmed available before this story is started — verify with the implementing programmer during sprint entry.*
- [ ] AC-14: The `financial` resolution approach is unavailable in the player's choice list when cash balance < `resolution_cost`
- [ ] AC-15: The `leverage` resolution approach is absent from the player's choice list when the required authored leverage flag is absent from world_state — the option element does not appear in the UI (hidden, not disabled/greyed). *Verified by: set up crasher encounter without leverage flag; confirm zero leverage option elements are present in the dialogue choice node tree — not merely disabled or with reduced alpha, but absent or `visible = false`. A greyed-out implementation passes intent but violates the design rule (hidden, not greyed — Rule 7: "presenting an option that reliably fails for uninformed players is an affordance failure").*
- [ ] AC-16: `commit_to_acquire.[npc_id]` flag is set on successful relational resolution — verifiable via world_state inspection

**Featured beats:**
- [ ] AC-17a: In beat selection, `fires_once_per_playthrough` reactions whose conditions are met are placed in the candidate pool before condition-gated reactions, up to `max_featured_beats − 1` slots. *Verified by: unit test with one mandatory and two condition-gated reactions all eligible — mandatory beat is selected first, and one slot remains for condition-gated.*
- [ ] AC-17b: `fires_after_npc` sequencing reorders execution within the selected set but does not affect beat selection itself. *Fixture: loft show (max_featured_beats = 3). NPC-A: `fires_once_per_playthrough = true`, `priority = 1`, `fires_after_npc = &"NPC-B"`. NPC-B: condition-gated, `priority = 2`. Both conditions met; both NPCs attended. Assert separately: (1) SELECTION — `selected_beats` contains both NPC-A (mandatory pool) and NPC-B (condition-gated pool); (2) EXECUTION ORDER — `ShowResult.execution_log` (Schema SO-S7) records `dialogue_session_id`s in the order beats fired. Assert `execution_log.find(npc_b_session_id) < execution_log.find(npc_a_session_id)`, confirming NPC-B fired before NPC-A despite NPC-A's selection priority. These are two assertions requiring different observable outputs — selection-set inspection and execution_log inspection — and must not be combined into a single assertion.*
- [ ] AC-18: `blocked_by_co_attendees` suppresses a beat before it is selected — the beat does not appear even if it would otherwise have fired
- [ ] AC-19: When `fires_after_npc` references an NPC who is not attending, the beat fires first within its priority tier. *Fixture: two condition-gated beats in the same tier — Beat-X (fires_after_npc = &"NPC-absent", priority = 1) and Beat-Y (no fires_after_npc constraint, priority = 1). NPC-absent did not attend. Assert: Beat-X fires before Beat-Y in the execution log — the absent NPC reference does not defer the beat; it positions it first.*
- [ ] AC-20: The total number of featured beats in a show never exceeds `max_featured_beats` for the show type
- [ ] AC-21: When the same NPC has both a `crasher_encounter` reaction and a `negotiation` reaction eligible in the same show, the `crasher_encounter` fires (as a dialogue session) and the `negotiation` reaction is suppressed regardless of which phase it would have fired in. If the crasher encounter resolves to `Resolved` or `Partial`, the negotiation converts to a `show.interested.[npc_id].[artwork_id]` flag for post-show follow-up. *Verified by: integration test.*

**Formulas:**
- [ ] AC-22: `P_resist = 0` for all artworks in Act 1 (multiplier = 1.0) — verified by formula evaluation
- [ ] AC-23: `quality_score`, `controversy_score`, and `temperature_alignment` sub-scores are never computed when `snap.entries.is_empty()`. The host precondition (Rule 3: `min_artworks_displayed`) guarantees a non-empty snapshot at show-start. A defensive `assert(!snap.entries.is_empty())` with `push_error` + early return must be present before sub-score computation. *Verified by: (1) unit test confirming the host precondition rejects a `Host a show` trigger when `OWNED_DISPLAYED` is empty; (2) unit test confirming the defensive assert fires (and no crash/division-by-zero occurs) if `compute_reputation_delta` is somehow called with an empty snapshot. Note: the ghost show guard checks `total_attendees == 0`, which is a different condition — the two guards are not equivalent.*
- [ ] AC-24: `overexposure_penalty = 0` on the first show of a playthrough (no prior show data)
- [ ] AC-25: Formula integration test with explicit fixture: all artworks `street_cred = 0`, `controversy_level = 0`, all `movement_temperature = −1` (cooling), no prior show (overexposure = 0), 1 invited attendee with `REACTION_NEUTRAL` response. Expected sub-scores: `quality_score = 0`, `controversy_score = 0`, `temperature_alignment = −1.0`, `attendance_modifier = 0`. `rep_delta = roundi(0 + 0 + (−1.0 × 5) − 0 + 0) = −5`. Assert `rep_delta == −5` and result tier == `&"failed"`.
- [ ] AC-26: `attendance_quality_modifier` is clamped to `[−5.0, +5.0]` regardless of attendee count
- [ ] AC-58: Show Outcome clamps each per-NPC trust delta to `[−trust_delta_cap, +trust_delta_cap]` before calling `DialogueMemory.set_trust(npc_id, delta)`. *Verified by two separate unit tests: (1) upper bound — summed NPC reaction deltas exceed +20 → assert actual trust change = +20; (2) lower bound — summed NPC reaction deltas fall below −20 → assert actual trust change = −20. Both bounds must be tested independently.*
- [ ] AC-65: *(Removed — C_PENALTY was removed from SO-F1 in Pass 5 revision. Cynicism disincentive is now handled entirely by `CQ_DISCONNECT_PENALTY` in SO-F2 and `TIER_RECEIVED_MIN = 6`. No per-artwork sale penalty test required.)*

**Financial:**
- [ ] AC-27a: An artwork's `ownership_state` transitions to `SOLD` within the same show resolution pass when a sale resolves. *Verified by: unit test confirming state change.*
- [ ] AC-27b *(Artwork System owns)*: An artwork in `SOLD` state is not available in the `OWNED_DISPLAYED` pool for wall placement or invitation eligibility. File this AC in the Artwork System GDD.
- [ ] AC-28: The post-show display shows no financial totals, no per-artwork sale price list, no revenue summary line. *[Manual walkthrough test — enumerate all visible UI elements post-show, confirm none match prohibited types.]*
- [ ] AC-29: `show.interested.[npc_id].[artwork_id]` flags are set correctly — verifiable via world_state after show resolution
- [ ] AC-30: `EconomySystem.deduct_cash(resolution_cost, "crasher_payoff")` is called exactly once when financial crasher resolution succeeds. *[BLOCKED — requires Economy System interface. Resolution plan: (1) Create a stub `EconomySystem` class in `src/economy/economy_system.gd` with `deduct_cash(amount: int, source: String) -> void` as a no-op. (2) Once the stub exists, implement AC-30 as a unit test with a mock Economy System asserting `deduct_cash` is called exactly once with the correct `resolution_cost` argument. The stub creation is a prerequisite for this story — producer should track it as a blocking dependency alongside AC-40's stub. This AC may be implemented against the stub before the full Economy GDD is authored.]*
- [ ] AC-54: Artwork–NPC pairings in the automatic floor are evaluated in prominence-tier-first order (focal before secondary before peripheral), with NPCs evaluated in attendance-arrival order within each tier. *Verified by: unit test with mixed-tier artworks — confirm the focal artwork is evaluated before secondary, and that the automatic floor sale attaches to the focal–first-attendee pairing when both clear.*

**Persistence:**
- [ ] AC-31: Show history `artwork_id` set and `act_number` are written to Save/Load after every show
- [ ] AC-32: On load, the correct last-show `artwork_id` set is restored and `overexposure_penalty` computes correctly for the next show
- [ ] AC-33: All per-NPC show flags (`show.attended`, `show.bailed`, `show.attendance_mode`, `show.reaction_quality`) survive a save/load round-trip

**Ambient layer:**
- [ ] AC-34: When the pre-attendance sub-total of SO-F2 (`quality × W_QUALITY + controversy × W_CONTROVERSY + temperature × W_TEMPERATURE − overexposure`) is ≥ 15 **AND** at least 1 invited NPC attended, `show.ambient_state = &"electric"`. *Verified by: unit test with WallSnapshot fixture producing pre-attendance total ≥ 15, ShowResult with negative attendance_modifier (e.g. 1 invited NPC with REACTION_NEGATIVE), and ShowResult.invited_attendees.size() ≥ 1 — assert `show.ambient_state == &"electric"`.*
- [ ] AC-34b: When the pre-attendance sub-total is ≥ 15 but `ShowResult.invited_attendees` is empty (walk-in-only or zero-attendee show), ambient state is NOT ELECTRIC — it falls through to WARM or COLD. *Verified by: unit test with pre-attendance total ≥ 15 and invited_attendees empty — assert ambient_state != &"electric".*
- [ ] AC-35a: When zero invited NPCs attended (show-start COLD proxy fires) and no ELECTRIC condition is met, `show.ambient_state = &"cold"`. *Verified by: unit test with ShowResult.invited_attendees empty and pre-attendance sub-score < 15 — assert ambient_state == &"cold". Tests the attendance branch of the COLD OR condition.*
- [ ] AC-35b: When `temperature_alignment ≤ −0.5` (WallSnapshot movements cooling) and ≥1 invited NPC attended and no ELECTRIC condition is met, ambient state is COLD. *Verified by: unit test with WallSnapshot fixture producing temperature_alignment = −0.5, positive invited attendance, pre-attendance sub-score < 15 — assert ambient_state == &"cold". Tests the temperature branch independently.*
- [ ] AC-35c: When `temperature_alignment = 0.0` and zero invited NPCs attended and no ELECTRIC condition is met, ambient state is COLD. *Tests the attendance branch only, with neutral temperature — confirms neither branch is required to be exclusively responsible.*
- [ ] AC-35d: When ELECTRIC and COLD conditions are simultaneously met, ELECTRIC takes priority. *Fixture: WallSnapshot with quality_score = 1.0, controversy_score = 1.0, temperature_alignment = −0.5 (ELECTRIC sub-score = 1.0×12 + 1.0×6 + (−0.5×5) = 15.5 ≥ 15; COLD temperature branch fires because temperature_alignment ≤ −0.5). ShowResult with invited_attendees = [npc_a] (ELECTRIC attendance floor met; COLD attendance branch does not fire since ≥1 invited attended). Assert: `show.ambient_state == &"electric"`. This fixture satisfies both ELECTRIC eligibility (sub-score ≥ 15, ≥1 invited) and the COLD temperature branch (temperature_alignment = −0.5 ≤ −0.5 threshold), confirming ELECTRIC wins priority.*
- [ ] AC-36: Ghost show ambient state is always COLD — verified by checking `show.ambient_state` after a zero-attendance show
- [ ] AC-37: Ambient state is written to world_state as `show.ambient_state` before featured beats begin

**Result tiers:**
- [ ] AC-38: `act_show_completed` signal fires with `outcome_quality = &"critically_acclaimed"` when `rep_delta ≥ 15`
- [ ] AC-39a: `act_show_completed` fires with `outcome_quality = &"failed"` when `rep_delta ≤ −5` on a non-ghost show.
- [ ] AC-39b: `act_show_completed` fires with `outcome_quality = &"failed"` for all ghost shows regardless of `ghost_show_rep_penalty` value.
- [ ] AC-72: Mediocre/Failed boundary. `rep_delta = −5` classifies as `&"failed"` (first Failed). `rep_delta = −4` classifies as `&"mediocre"` (last Mediocre). *Boundary value test mirroring AC-63's acclaimed/well_received boundary. Important because `roundi()` rounds ties away from zero — a pre-rounding value of −4.5 classifies as Failed, not Mediocre.*
- [ ] AC-76: Well-Received/Mediocre boundary (updated for `TIER_RECEIVED_MIN = 6`). `rep_delta = 6` classifies as `&"well_received"` (first Well-Received). `rep_delta = 5` classifies as `&"mediocre"` (last Mediocre). *Boundary value test. Note: a pre-rounding value of 5.5 → `roundi(5.5) = 6` → Well-Received; 5.4 → `roundi(5.4) = 5` → Mediocre. Replaces the former Well-Received floor of 5.*
- [ ] AC-40: `show_value_multiplier` per tier: `&"critically_acclaimed"` → 1.4; `&"well_received"` → 1.15; `&"mediocre"` → 1.0; `&"failed"` (non-ghost) → 0.75. Each passed to Economy System via `EconomySystem.apply_show_multiplier(value)`. *[BLOCKED — requires Economy System interface (GDD #11, Vertical Slice). Resolution plan: (1) Create a stub `EconomySystem` class in `src/economy/economy_system.gd` with `apply_show_multiplier(multiplier: float) -> void` as a no-op. (2) Once the stub exists, implement as four unit tests with a mock Economy System asserting the correct float argument per tier. The stub creation is a prerequisite for this story — producer should track it as a blocking dependency in the Show Outcome implementation sprint. This AC may be implemented against the stub before the full Economy GDD is authored.]*
- [ ] AC-63: `rep_delta = 14` classifies as `&"well_received"`, not `&"critically_acclaimed"`. Ambient state = WARM (pre-attendance sub-score = 14 < 15 → ELECTRIC not triggered). *Off-by-one boundary test.*
- [ ] AC-86: Ghost show trust penalty. *Fixture A: ghost show (`total_attendees == 0`) with 3 invited NPCs of `trust_stored` 70 / 60 / 40 who did not attend. Assert: `DialogueMemory.set_trust` is called exactly twice, for the two highest-trust NPCs (70 and 60), each with `ghost_show_trust_penalty` (default −5); no call for the NPC at 40. Fixture B: ghost show with zero invited NPCs — assert zero `set_trust` calls.*
- [ ] AC-66: Ghost shows do not call `EconomySystem.apply_show_multiplier()`. No multiplier is passed. *Verified by: unit test with ghost show fixture — mock Economy System receives zero multiplier calls.*

**Commercial press opportunity (featured beat branch):**
- [ ] AC-59: When an NPC qualifies for the press opportunity (`P_sale ≥ PRESS_THRESHOLD` at beat-selection time AND target artwork `ownership_state != SOLD`) and receives a featured beat, the press dialogue branch is present within that beat. When the NPC does not receive a featured beat (trust-band bark only), the press opportunity is absent. *Verified by: integration test confirming branch presence/absence.* AC-59b: When the target artwork is already `SOLD` at beat-selection time (sold by an earlier beat or mid-show event), the press branch is absent even if P_sale ≥ PRESS_THRESHOLD. *Verified by: unit test setting artwork to SOLD before beat selection fires.*
- [ ] AC-42: Scripted negotiation takes priority over press branch — when an NPC qualifies for both a scripted negotiation beat and a press branch in the same show, scripted negotiation is used and the press branch is absent. *Verified by: integration test with NPC having both eligible conditions.*
- [ ] AC-43: On a successful press (trust ≥ authored threshold), the target artwork transitions to `SOLD` within the same show resolution pass
- [ ] AC-44: On a failed press, `npc_pressured.[npc_id]` world_state flag is set and trust delta of −5 is applied before the press dialogue branch closes

**Ghost show:**
- [ ] AC-45a: Ghost show sets `absent_from_show.[npc_id]` for up to 2 highest-`trust_stored` invited NPCs when at least 2 were invited. *Verified by: world_state inspection post-ghost-show with 2+ invited NPCs.*
- [ ] AC-45b: Ghost show sets `absent_from_show.[npc_id]` for exactly 1 NPC when only 1 NPC was invited.
- [ ] AC-45c: Ghost show sets no `absent_from_show` flags when zero NPCs were invited.
- [ ] AC-45d: Ghost show with at least 1 invited NPC who did not attend presents two choices at the end of the morning-after narration: `[Call highest-trust absent NPC]` and `[Leave it]`. *Verified by: integration test confirming both options are present in the dialogue choice set after the narration beat.*
- [ ] AC-45e: Ghost show with zero NPCs invited (zero-invites variant) presents the morning-after narration only — no call choice is offered. *Verified by: integration test with zero invited NPCs — confirm no dialogue choice is presented after the narration, act transition becomes available immediately.*
- [ ] AC-45f: When the `[Call]` option is taken, a `DialogueManager` session opens for the target NPC and `show.called_after_ghost.[npc_id]` is set in world_state when the session closes. *Verified by: integration test confirming session opens and flag is written.*
- [ ] AC-46: Morning-after narration beat (Rule 15 ghost show variant) fires after ghost show resolution and before the act transition is made available. *[X-SO-2 applied — `act_show_completed` is now defined as `SceneActManager.act_show_completed()` in the Scene/Act GDD. This AC can proceed to implementation.]*
- [ ] AC-47: Ghost show `rep_delta` equals `ghost_show_rep_penalty` (default −3), not a formula-computed value
- [ ] AC-52: Post-show outcome narration beat (Rule 15) fires after resolution for all non-ghost shows, before the act transition is made available. Content is keyed to `(outcome_quality, show_type_id, ambient_state)` for WARM/COLD, and `(outcome_quality, show_type_id, &"electric", electric_source)` for ELECTRIC contexts. *Verified by: 21 integration tests per show type — WARM/COLD: 4 tiers × 2 states = 8; ELECTRIC: 4 tiers × 3 electric_source values = 12; ghost show: 1 context per show type (`is_ghost_show: true` entry, separate from the regular failed+cold already counted in the WARM/COLD 8); total per show type = 20 regular + 1 ghost = **21 per show type** (42 total across both show types — matches Rule 15 grand total). Full matrix required before content authoring begins for any act. Ghost show narration routing test: verify that `(failed, cold, loft, is_ghost_show: true)` routes to the ghost show narration entry and NOT to the regular `(failed, cold, loft, is_ghost_show: false)` entry — these are two distinct authored entries sharing the same `outcome_quality + ambient_state` slot.*

**`electric_source` derivation (Rule 13):**
- [ ] AC-84: `electric_source` derivation — dominant contributor cases. *Three separate unit tests, each with a WallSnapshot fixture where one sub-score term is strictly largest: (1) quality_driven — fixture: quality_score = 1.0, controversy_score = 0.3, temperature_alignment = 0.2; expected contribution values: quality×W_QUALITY = 12, controversy×W_CONTROVERSY = 1.8, temperature×W_TEMPERATURE = 1.0 → assert `show.electric_source == &"quality_driven"`. (2) controversy_driven — fixture: quality_score = 0.2, controversy_score = 1.0, temperature_alignment = 0.8; expected: quality×12 = 2.4, controversy×6 = 6.0, temperature×5 = 4.0 → assert `show.electric_source == &"controversy_driven"`. (3) temperature_driven — fixture: quality_score = 0.1, controversy_score = 0.2, temperature_alignment = 1.0; expected: quality×12 = 1.2, controversy×6 = 1.2, temperature×5 = 5.0 → assert `show.electric_source == &"temperature_driven"`. Each test must also assert that ambient_state == &"electric" and `show.electric_source` is written to world_state before the test closes.*
- [ ] AC-85: `electric_source` tie-break test. *Fixture: quality_score and controversy_score produce equal dominant terms; temperature is lower. Example: quality_score = 0.5, controversy_score = 1.0, temperature_alignment = 0.0; contributions: quality×12 = 6.0, controversy×6 = 6.0, temperature×5 = 0.0. Tie between quality and controversy → assert `show.electric_source == &"quality_driven"` (quality wins tie over controversy per Rule 13 tie-break order: quality → controversy → temperature). Second test: controversy_score and temperature_alignment produce equal dominant terms, quality lower → assert `show.electric_source == &"controversy_driven"` (controversy wins over temperature).*

**Cursed artworks:**
- [ ] AC-48: A cursed artwork whose `curse_triggered = false` contributes its `curse_effects` (types `reputation_damage` and `show_score_penalty`) to SO-F3 when included in a show
- [ ] AC-49: After SO-F3 fires, `curse_triggered = true` is set on the artwork — a subsequent show with the same artwork does not re-apply curse effects
- [ ] AC-50: Multiple cursed artworks in one show apply their penalties additively — verified by formula integration test with two cursed artworks
- [ ] AC-64: Show Outcome passes only the base `show_value_multiplier` to the Economy System for shows with cursed artworks that fired SO-F3. Show Outcome does NOT apply or compose the ×0.6 curse penalty — that multiplication is the Economy System's responsibility. *Verified by: unit test confirming Show Outcome's multiplier output is only one of: 1.4, 1.15, 1.0, 0.75 — never a ×0.6-composed value.*

**Trust-band barks and ACCEPTED_HOSTILE:**
- [ ] AC-67: For each attending NPC who did not receive a featured beat, the `TrustBandBark` matching their `trust_band` and derived `reaction_quality` fires. `reaction_quality` is derived from `trust_band` (warm → positive, neutral → neutral, cool → negative). *Verified by: integration test with an NPC not in the featured beat selection — confirm the bark's authored `bark_text` is delivered to the UI signal subscriber (or equivalent observable output). Assert the specific bark fired matches the NPC's trust_band at show-start and the derived reaction_quality value.*
- [ ] AC-68: When an NPC arrives `ACCEPTED_HOSTILE` and has no `ShowReaction` with `condition.required_attendance_mode = &"accepted_hostile"`, a debug warning is logged. No crash. The NPC falls through to a trust-band bark. *Verified by: unit test with ACCEPTED_HOSTILE NPC and no hostile-mode ShowReaction — assert warning logged, no exception.*

**Overflow and sequencing:**
- [ ] AC-53: When `fires_once_per_playthrough` beats eligible in a show exceed `max_featured_beats − 1`, the overflow beats are placed in the post-show interstitial channel and fire after resolution (before act transition), not during show night. *Verified by: integration test with 3 eligible mandatory beats in a loft show (max_featured_beats = 3) — confirm 2 fire during show night, 1 fires in post-show interstitial.* **Ordering assertion:** When overflow beats fire in the post-show interstitial channel, assert: (1) `compute_reputation_delta()` has already been called before the interstitial beat begins — verified using a hand-rolled call-order spy: wrap `EconomySystem.apply_show_multiplier` (called once the result tier is classified) in a spy class that appends `"apply_show_multiplier"` to a `call_order_log: Array[String]` on each invocation; after the interstitial beat fires (recorded in `ShowResult.execution_log`), assert that `call_order_log` contains `"apply_show_multiplier"` AND that its index in `call_order_log` precedes the first interstitial `dialogue_session_id` entry in `ShowResult.execution_log` — i.e., the result tier was classified before any interstitial content fired. (Reputation recompute ordering is `GameCoordinator`'s responsibility — see `reputation-system.md` AC-15.) Note: GUT's built-in mock API does not provide `assert_called_before()`; use this hand-rolled spy pattern instead; (2) the `act_show_completed` signal has not yet been emitted when the interstitial beat begins — verified using a GUT signal spy (`watch_signals(scene_act_manager)`) asserting `act_show_completed` was not emitted before the interstitial channel completes. Implementation note: both assertions require GUT `SceneRunner` to process frames so signals are dispatched.

**Edge case coverage:**
- [ ] AC-60: When two or more crashers are present at the same show, only one receives a `crasher_encounter` featured beat. Subsequent crashers appear as ambient layer fragments only — no `DialogueManager` session opens for them. *Verified by: integration test with two traceable crasher conditions both satisfied.*
- [ ] AC-61: When a crasher encounter for NPC-X resolves to `Resolved` or `Partial`, and NPC-X also had a `negotiation` reaction eligible in the same show, `show.interested.[npc_id].[artwork_id]` is set for the artwork targeted by the suppressed negotiation. *Verified by: integration test.*
- [ ] AC-62: If an act boundary signal fires while the show is in `HOSTING` or `RESOLVING` state, the transition is deferred until `COMPLETED` is reached. *Verified by: integration test that emits the act boundary signal mid-show — confirm show completes before transition processes.*

**Cursed artwork — ELECTRIC projection exclusion:**
- [ ] AC-69: When a cursed artwork's SO-F3 penalty reduces the final `rep_delta` to below the `critically_acclaimed` threshold, the ELECTRIC ambient state still fires if the pre-attendance sub-score (excluding curse penalty) is ≥ 15 **and** at least 1 invited NPC attended. *Verified by: unit test with WallSnapshot fixture producing pre-curse sub-score ≥ 15, curse penalty reducing final rep_delta to < 15, and invited_attendees.size() ≥ 1 — assert show.ambient_state == &"electric".*

**Mandatory beat cross-act uniqueness:**
- [ ] AC-70: A `ShowReaction` with `fires_once_per_playthrough = true` that was selected and fired in Act N does not re-enter the beat candidate pool in Act N+1 or later acts. *Verified by: integration test that fires a mandatory beat in Act 1, then triggers a show in Act 2 with the same reaction in the candidate pool — confirm the beat is excluded from selection in Act 2 and does not appear in the featured beat sequence.*

**Leverage discovery requirement:**
- ~~AC-71~~: *(Moved to authoring guidelines — this is a content review gate, not a testable acceptance criterion. See Rule 7 authoring rule for the requirement. For a traceable gate: the act content brief for each act containing a leverage-eligible crasher must include a signed reviewer attestation that at least one diegetic leverage signal is present and has been content-reviewed before the act ships. This attestation is the verifiable evidence; it cannot be produced by an automated test.)*

**Controversy–quality disconnect (SO-F2 new term):**
- [ ] AC-73: `CQ_DISCONNECT_PENALTY` is applied to `rep_delta` when `controversy_score > 0` AND `quality_score < QUALITY_FLOOR`. *Verified by: unit test with fixture WallSnapshot producing controversy_score = 0.5 and quality_score = 0.3 (below QUALITY_FLOOR = 0.40) — confirm rep_delta is reduced by exactly CQ_DISCONNECT_PENALTY (default 4) compared to the same fixture without the penalty. Separate unit test: controversy_score = 0.5 and quality_score = 0.45 (above QUALITY_FLOOR) — confirm penalty is 0.*

**Scripted negotiation push-fail trust penalty:**
- [ ] AC-74: On a failed push in a scripted negotiation (trust below authored threshold), trust delta −5 is applied to the NPC before the negotiation beat closes, and `show.interested.[npc_id].[artwork_id]` flag is set for post-show follow-up. *Verified by: integration test with NPC at trust below push-success threshold — assert (1) trust delta of −5 written via `DialogueMemory.set_trust` before beat completes, (2) interest flag set in world_state.*

**ACCEPTED_HOSTILE resolution:**
- [ ] AC-75: When an ACCEPTED_HOSTILE NPC receives a `featured_beat` reaction, Resolved and Unresolved paths produce correct trust deltas and world-state flags. *Fixture (requires X-SO-1 applied to NPC/Character GDD): stub NPC `npc_hostile_stub` with `decline_trust_threshold = 50`, `trust_stored = 40` (below threshold → ACCEPTED_HOSTILE). `ShowReaction`: `condition.required_attendance_mode = &"accepted_hostile"`, `reaction_type = &"featured_beat"`, Resolve branch authored trust delta = +3, Unresolved branch authored trust delta = −7. Verified by two separate integration tests: (1) Resolved — player selects Acknowledge branch, authored conditions met → assert `show.left_hostile.npc_hostile_stub` NOT set in world_state, `DialogueMemory.get_trust("npc_hostile_stub")` delta = +3; (2) Unresolved — player selects wrong branch → assert `show.left_hostile.npc_hostile_stub` IS set, trust delta = −7.*

- [ ] AC-75b-1: ACCEPTED_HOSTILE Financial branch — available when authored. *Fixture: `ShowReaction` with `resolution_cost = 5`, player cash balance ≥ 5 → assert Financial branch node is present in the dialogue choice list before player input is processed.*
- [ ] AC-75b-2: ACCEPTED_HOSTILE Financial branch — hidden when cash insufficient. *Fixture: `ShowReaction` with `resolution_cost = 5`, player cash balance = 4 (below cost) → assert Financial branch node is absent from the dialogue choice list.*
- [ ] AC-75b-3: ACCEPTED_HOSTILE Financial branch — absent when `resolution_cost = 0` (sentinel value). *Fixture: `ShowReaction` with `resolution_cost = 0`, player cash balance = 100 → assert Financial branch node is absent from the dialogue choice list regardless of cash balance. Confirms `resolution_cost = 0` is correctly treated as "not authored", not "free". Same gate as Rule 7 crasher financial resolution.*

*Note on world_state inspection tests (AC-16, AC-29, AC-36, AC-43, AC-45, AC-67, AC-74, AC-75, AC-75b):* These integration tests require a test API exposing world_state flags (e.g., `SceneActManager.get_flags_for_test() -> Dictionary` or GUT helper). Confirm this tool exists before these stories enter implementation. If unavailable, replace with mock-capture unit tests.

**Follow-up sale price (Rule 10):**
- [ ] AC-77a: Interest flag stores WallSnapshot `market_value` at creation time. *Unit test: create a WallSnapshot with `entry.artwork.market_value = 5000`; resolve the show to set a `show.interested.[npc].[artwork]` flag; then directly mutate `artwork.market_value = 8000` in the test fixture (simulating post-show appreciation). Assert that the stored value in the interest flag is `5000` (the snapshot value), not `8000` (the mutated post-show value). This confirms the flag stores a captured value, not a live reference. Implementation note: the interest flag must store `market_value` as a plain int alongside the NPC and artwork IDs — not a reference to the artwork object.*
- [ ] AC-77b: Post-show interest flag dialogue passes stored (not current) market value to Economy System. *Unit test using the same fixture from AC-77a (artwork.market_value mutated to 8000 after flag creation, stored value = 5000): close the interest flag dialogue as a sale — assert `EconomySystem.add_cash()` is called with `5000`, not `8000`. Requires a mock/stub Economy System (see AC-83 prerequisite). These two tests together verify the full flag-to-sale price chain without requiring a second show to run.*

**ArrangementClue artwork sold (E12):**
- [ ] AC-78: When the `ArrangementClue` target artwork transitions to `SOLD` during show resolution (Rule 10 automatic floor or scripted negotiation), its associated `fires_once_per_playthrough` `ShowReaction` is not placed in the mandatory beat candidate pool for any subsequent show. *Verified by: integration test — sell the clue-linked artwork in Act 1's show resolution; confirm the `fires_once_per_playthrough` reaction is absent from the mandatory candidate pool in Act 2's beat selection pass (assert the reaction does not appear in the selected beats list and does not fire during Act 2's show night).*

**Pinboard same-frame synchrony:**
- [ ] AC-79: The pinboard ambient sprite state updates in the same frame as the `invited.[npc_id]` world_state flag write — not via deferred call or on the next `_process` tick. *Test seam: `Pinboard` must expose `get_ambient_state() -> StringName` (returns `&"has_names"` or `&"empty"`) callable without waiting for `_process`. Verified by: GUT `SceneRunner` test — instantiate the `LoftRoom` scene, call `SceneActManager.set_flag("invited.npc_a", true)` directly, then call `Pinboard.get_ambient_state()` WITHOUT advancing frames (no `SceneRunner.simulate_frames()`). Assert return value is `&"has_names"`. A deferred update would fail this assertion, exposing the synchrony violation. `SceneRunner` is required because `Pinboard` is a scene node — the test cannot run headless without it.*

**Show history persistence (Rule 12 — low controversy flag):**
- [ ] AC-80: After each show, `last_show_had_controversy` is written to world_state using a raw presence check (`snap.entries.any(func(e): return e.artwork.controversy_level > 0)`) — NOT derived from `compute_controversy_score(snap) > 0.0`. *Verified by: three unit tests — (1) WallSnapshot with all `controversy_level = 0` → assert `last_show_had_controversy == false`; (2) WallSnapshot with at least one artwork having `controversy_level ≥ 1` and positive `movement_temperature` → assert `last_show_had_controversy == true`; (3) WallSnapshot with at least one artwork having `controversy_level ≥ 1` and negative `movement_temperature` (cold movement — `controversy_score` would be negative/zero) → assert `last_show_had_controversy == true`. Fixture (3) is the critical regression test: it confirms the raw presence check is used, not the signed score — a curator who showed controversial work in a cold movement must not be penalised on the next show.*
- [ ] AC-81: `compute_low_controversy_entropy()` returns `LOW_CONTROVERSY_ENTROPY_PENALTY` when both the current show AND the previous show displayed zero artworks with `controversy_level > 0` (raw presence check — NOT `controversy_score > 0.0`). *Fixture: WallSnapshot with all artworks having `controversy_level = 0`; `get_last_show_had_controversy()` returns `false`. Assert return value = `LOW_CONTROVERSY_ENTROPY_PENALTY` (default 2).*
- [ ] AC-81b: `compute_low_controversy_entropy()` returns 0 when the previous show had at least one controversial artwork. *Fixture: WallSnapshot with `controversy_level = 0` artworks; `get_last_show_had_controversy()` returns `true`. Assert return value = 0.*
- [ ] AC-81c: `compute_low_controversy_entropy()` returns 0 when the current show has at least one artwork with `controversy_level > 0`, even if the previous show did not. *Fixture: WallSnapshot containing one artwork with `controversy_level = 2`; `get_last_show_had_controversy()` returns `false`. Assert return value = 0. Confirms the raw presence check is used (not `controversy_score > 0.0` — a cold-movement controversial work would produce a negative signed score but must still suppress the penalty).*
- [ ] AC-81d: `compute_low_controversy_entropy()` returns 0 on the first show of a playthrough (no prior data). *Fixture: WallSnapshot with all artworks having `controversy_level = 0`; `get_last_show_had_controversy()` returns `true` (default when no prior show record exists). Assert return value = 0. Confirms the "one free safe show" rule — the penalty does not fire on a player's first show even with a risk-free wall.*

**ACCEPTED_HOSTILE branch variety (authoring attestation gate):**
- [ ] AC-82: For each act that ships NPC content, every NPC who can reach `ACCEPTED_HOSTILE` state in that act has at least one authored `ShowReaction` in the same act where Redirect or Financial is the contextually optimal branch — not exclusively Acknowledge. *Verified by: signed reviewer attestation in the act content brief before the act ships (this is a content review gate, not an automated test — matching the pattern of ~~AC-71~~ for leverage signals). The act content brief for each act must include: (1) list of NPCs who can reach ACCEPTED_HOSTILE in that act; (2) for each, identification of which authored ShowReaction makes Redirect or Financial the optimal branch; (3) reviewer sign-off. This attestation is the verifiable evidence. If no such ShowReaction exists, the act is incomplete per Rule 5 authoring requirement.*

**Economy System stub prerequisite:**
- [ ] AC-83: A stub `EconomySystem` class exists at `src/economy/economy_system.gd` with at minimum `add_cash(amount: int, source: String) -> void`, `deduct_cash(amount: int, source: String) -> void`, and `apply_show_multiplier(multiplier: float) -> void` as no-op implementations. *This is an infrastructure prerequisite for AC-30, AC-40, and AC-77. Create the stub before beginning Show Outcome implementation sprint. The stub can be authored against the provisional Economy System interface in the Dependencies section (F. Economy System) — it does not require the full Economy GDD to be written first.*

---

## Open Questions

**OQ-SO-1 — `show_reactions` layer placement in NPC/Character GDD (X-SO-1)** ✅ *Resolved 2026-05-18 (Pass 2)*
`show_reactions: Array[ShowReaction]` and `trust_band_barks: Array[TrustBandBark]` (new SO-S6 schema) are both added as **Layer H on `CharacterDefinition`**, not a separate `ShowReactionSet` resource. Rationale: Pillar 1 compliance is structurally enforced when a character's reactions live alongside their definition — an author writing show content without seeing the character's voice profile is more likely to produce generic reactions. For a small NPC cast, the operational overhead of a separate resource is not justified by the content volume, and character/reaction divergence is a real risk when files are split. Cross-GDD update (X-SO-1) must add both `show_reactions: Array[ShowReaction]` and `trust_band_barks: Array[TrustBandBark]` to `CharacterDefinition` as Layer H.

**OQ-SO-2 — `act_show_completed` method on Scene/Act System (X-SO-2)** ✅ *Resolved 2026-05-18 — Applied 2026-05-22*
`SceneActManager.act_show_completed(show_type_id: StringName, outcome_quality: StringName) -> void` — called by Show Outcome after resolution. `outcome_quality` is a `StringName` derived from the result tier classification in Schema SO-S5. Valid values: `&"critically_acclaimed"`, `&"well_received"`, `&"mediocre"`, `&"failed"`. Scene/Act GDD updated to define this method and list Show Outcome System as a dependent.

**OQ-8 — Narrator identity for outcome narration** ✅ *Resolved 2026-05-20 (Pass 3)*
The show outcome narration voice is the player-character's first-person retrospective — speaking from after the show, looking back on the night. This POV grants access to both how the room felt in the moment (ambient state) and what it meant by morning (outcome_quality), without requiring omniscient narration. Retrospective voice is consistent with the ghost show morning-after design and Pillar 3's wry, knowing register. See Rule 15 for authoring guidance.

**OQ-SO-3 — Reputation tier as input to show attendance (Vertical Slice)**
In MVP, word-of-mouth attendance uses authored fixed `arrival_probability` values. The Reputation System (`reputation-system.md`, revised 2026-10-22) now defines the read interface: `get_reputation_tier()` returning `&"dismissed"`, `&"unknown"`, `&"respected"` or `&"renowned"`, plus the `reputation.tier.*` world_state flags. The raw score is never exposed. In Vertical Slice, `WalkInEntry.arrival_probability` can be re-evaluated as `base_probability × tier_modifier` with no data-model change. **Still open**: the tier → modifier table (design decision for Vertical Slice).

**OQ-SO-4 — Art Critics System interface (Alpha)**
The Art Critics System (#15) will attend shows and their reactions will shape critical output. Show Outcome may need to provide a persisted `ShowRecord` resource (not the ephemeral `WallSnapshot`) that critics can query after the fact. Defer until Art Critics GDD is authored.

**OQ-SO-5 — Show Organization System modifiers (MVP stub / VS full)**
Show Organization System (#18) will add modifiers to show outcomes — catering quality, performance artist booking, champagne level. Stub design: `ShowDefinition` carries an optional `organization_modifiers: Dictionary[StringName, float]` that Show Outcome reads, initially empty. Populate when Show Organization GDD is authored.
