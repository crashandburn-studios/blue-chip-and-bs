# Show Outcome System

> **Status**: In Design
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-05-11
> **Implements Pillar**: Pillar 1 — Everyone Has an Angle / Pillar 3 — Comedy as Skin, Heart as Core

## Overview

The Show Outcome System is the resolution engine at the end of each act — the moment when the Scout → Acquire → Hang → Show loop comes due. It reads three accumulated states: a `WallSnapshot` from the Loft/Wall Arrangement System (which artworks are hung, how they sit relative to each other, the scene's current cultural temperature), `world_state` flags and NPC trust levels from the Dialogue System (which relationships were cultivated, which conversations were had or avoided), and the current reputation score from the Reputation System *(provisional — GDD not yet authored)*. From these it assembles a show-night event: a structured sequence of authored character reactions, a reputation delta written back to the Reputation System, and a financial result written to the Economy System *(provisional)*.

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

*Street pop-up's `word_of_mouth_pool` is authored as a fixed `Array[WalkInEntry]` per act on `ShowDefinition` for MVP. When the Reputation System is live (Vertical Slice), `arrival_probability` is modified by reputation score. The `show_type_id` field makes this upgrade non-breaking.*

**Rule 3 — Preconditions to Host**

"Host a show" action is available when:
- At least `min_artworks_displayed` artworks are in `OWNED_DISPLAYED`
- Player is at the loft location
- No show has been hosted this act (one show per act maximum)

No minimum invites required. Zero invited guests triggers an authored "ghost show" scene — the loft is empty, financial result is zero, reputation delta is a small authored negative, the player gets a specific narrative beat about an empty room.

**Rule 4 — Invitation Mechanic**

Invitations are issued via dialogue: a choice option appears when the player is in a normal or warm-interstitial session with an NPC, a show has not been hosted this act, and the NPC is not `UNAVAILABLE`. Issuing an invitation sets world_state flag `invited.[npc_id]` (optionally `invited_to.[show_type_id].[npc_id]`). These flags are the guest list — the pinboard reads them. One invitation per NPC per act. Invitations persist until the show fires or the act ends.

**Rule 5 — NPC Attendance Decision**

Each invited NPC evaluates independently when the show starts. Factors evaluated against current state:

| Factor | Effect |
|---|---|
| `trust_stored` below authored threshold | Likely to decline |
| Another invited NPC in this NPC's `conflicting_npcs` list | Attendance probability decreases |
| World_state flag `cannot_attend_show.[npc_id]` | Hard block — does not attend |
| World_state flag `must_attend_if_invited.[npc_id]` | Forced attendance |
| Strong negative `session_completed` result this act | May attend in hostile mode |
| Show type not in NPC's `available_for_show_types` | Does not attend |

Resolved attendance mode per NPC: `ACCEPTED` / `ACCEPTED_HOSTILE` / `BAILED_LAST_MINUTE` / `DECLINED`.

Bailing and declining are distinct. Bailing (accepted then didn't show) is a trust event — follow-up authored dialogue available next act.

Attendance results are persisted as world_state flags: `show.attended.[npc_id]`, `show.bailed.[npc_id]`, `show.attendance_mode.[npc_id]`, `show.reaction_quality.[npc_id]` (positive/neutral/negative).

If an NPC's trust state changed significantly between when they were invited and when the show fires (e.g., a betrayal in the interim), the NPC attends in the mode that reflects the current state — `ACCEPTED_HOSTILE` — and the show night is where that tension surfaces, not a silent attendance cancellation.

**Rule 6 — Word-of-Mouth Walk-Ins**

`ShowDefinition` for both show types carries a `word_of_mouth_pool: Array[WalkInEntry]`. Each `WalkInEntry` has: `npc_id`, `arrival_probability: float`, optional `arrival_condition: StringName` (world_state flag check). Walk-ins are evaluated at show-start by rolling against `arrival_probability`. They are not on the pinboard and do not receive invitation flags. Walk-ins may still receive featured beats if their `ShowReactionCondition` is satisfied.

**Rule 7 — Crashers**

An NPC becomes a crasher via one of two authored paths:

- **Traceable crasher**: Authored crash condition references player-created state — invite list conflicts (`invited.[npc_a] AND invited.[npc_b]` where A and B are authored enemies), debt flags, relationship-burn flags. The crash is the consequence of earlier choices; the player can reconstruct it in hindsight.
- **Wild-card crasher**: Authored per act at the scenario level, fires unconditionally or above a notoriety threshold. Maximum 1 wild-card crasher per show.

Crasher arrival is signalled through the ambient layer. **Crashing is a dialogue encounter** — the player can respond. The crasher's `ShowReaction` is authored with a `grievance_type` that determines which resolution approaches are available and how likely each is to succeed:

| Grievance Type | Available Approaches | Notes |
|---|---|---|
| `financial_debt` | Money, Pressure | Loan shark, ex you still owe. Money works if you have it. Pressure is risky — they hold the paper. |
| `artistic_grievance` | Flattery / Emotional Support, Pressure | Artist who felt snubbed or undervalued. Flattery (commission pledge, praise) works if trust is warm. Pressure (representation threat) works only if `represents.[npc_id]` flag is set. |
| `personal_betrayal` | Flattery / Emotional Support, Money (if debt context) | Ex-girlfriend, burned friend. Emotional register is primary. Money may help if it's debt-based. Pressure almost never works. |
| `professional_rivalry` | Pressure, Flattery (very high trust only) | Rival curator, competing dealer. Pressure works with real authored leverage. Cold flattery is risky — they'll read it. |
| `ambient_disruption` | Any | Drunk, general belligerence, no specific grievance. Context-dependent; authored loosely. |

**Resolution approaches:**

- **Offer money** (`resolution_type: "financial"`): Available if player's cash balance ≥ authored `resolution_cost`. On success, `EconomySystem.deduct_cash(resolution_cost, "crasher_payoff")` is called. Cost is authored on the `ShowReaction`.
- **Flattery / Emotional support** (`resolution_type: "relational"`): Effectiveness scales with `trust_stored`. Below an authored threshold, it reads as condescending and backfires. A commission pledge sets world_state flag `commit_to_acquire.[npc_id]` that the Acquisition System can read next act.
- **Pressure / Threat** (`resolution_type: "leverage"`): Requires an authored leverage flag (`represents.[npc_id]`, `owes_favour.[npc_id]`, etc.) present in world_state. Without it, the threat is empty and the crasher escalates.

**Encounter outcomes** (authored per approach per NPC, not formula-computed):

| Outcome | Result |
|---|---|
| **Resolved** | Crasher leaves gracefully or becomes a spectator. Show continues with neutral/positive tone. Trust delta may be positive. |
| **Partial** | Crasher backs off but the room noticed. Ambient tone takes a small hit. Trust delta neutral. |
| **Escalated** | Wrong approach or absent leverage. Crasher causes a scene. Featured beat tone turns negative. Show reputation delta reduced. Trust delta negative. |

**Rule 8 — The Show Night Event**

The show night plays as a hybrid:

1. **Ambient layer**: Always present. Scene-setting narration and overheard fragments. Sets emotional temperature. Does not vary with outcome quality.
2. **Featured beats** (up to `max_featured_beats`): Selection follows authored priority:
   - `fires_once_per_playthrough` reactions whose `ShowReactionCondition` is satisfied — always fire first
   - Condition-gated reactions — fill remaining slots in authored priority order
   - Remaining attendees receive trust-band interstitial barks — no authored beat

   `blocked_by_co_attendees` is evaluated before selection. `fires_after_npc` sets sequencing within the selected set. No circular sequencing allowed.

3. **Resolution**: After featured beats complete, outcome axes compute.

**Rule 9 — Outcome Axes**

| Axis | Mechanism | Downstream Effect |
|---|---|---|
| **Critical reception** | Reputation delta (Formula SO-F2) | `ReputationSystem.add_reputation_delta("show_outcome", delta)` |
| **Commercial result** | Artwork sales (Formula SO-F1) | Sold artworks → `SOLD` state; `EconomySystem.add_cash(market_value, "show_sale")` |
| **Relationship shifts** | Per-NPC trust deltas from `reaction_quality` | `DialogueMemory.set_trust(npc_id, delta)`, capped at `trust_delta_cap = ±20` |
| **World-state flags** | Authored flags from featured beats and crasher outcomes | `SceneActManager.set_flag(flag_event, flag_entity)` |

**Rule 10 — Artwork Sales (Three-Tier)**

1. **Automatic floor** (0–1 artworks): Resolved immediately using Formula SO-F1. One automatic sale fires if any artwork–NPC pairing clears the probability check.
2. **Post-show interest** (0–2 artworks): NPCs who evaluated interest but did not buy on the night have `show.interested.[npc_id].[artwork_id]` flags set. These unlock follow-up dialogue options next act where the player can close (or not).
3. **Scripted negotiation** (0–1 per show): If a high-profile or story-relevant NPC's authored `ShowReaction` includes a negotiation beat, a brief dialogue encounter occurs at show time. Player can accept `asking_price`, push for more (risk the sale), or decline.

**Rule 11 — Financial Presentation**

Financial result is never shown as a summary or total. The player experiences it through: NPC mentions in dialogue, cash balance visible in HUD between acts, follow-up contact from interested buyers next act. A crashed show's suppressed sales are felt through NPC absence and silence — not a financial penalty line.

**Rule 12 — Show History Persistence**

After each show, Show Outcome writes: set of `artwork_id`s displayed and the `act_number` to world_state (or the Save/Load record). This is consumed by the overexposure penalty in Formula SO-F2.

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
| **Dialogue System** | Writes | Trust deltas via `DialogueMemory.set_trust()`; world_state flags via `SceneActManager.set_flag()` |
| **Dialogue System** | Connects | `DialogueManager.session_completed` signal for show-night dialogue encounters (crasher, scripted negotiation) |
| **NPC / Character System** | Reads | `CharacterDefinition` for `conflicting_npcs`, show-type restrictions, `available_for_show_types`; `show_reactions: Array[ShowReaction]` *(X-SO-1 — pending)* |
| **Scene / Act System** | Reads | `current_act`, movement temperature flags |
| **Scene / Act System** | Writes | `SceneActManager.set_flag()` for show outcome events; `act_show_completed(show_type_id, outcome_quality)` to unlock act transition *(X-SO-2 — provisional)* |
| **Artwork System** | Writes | `ownership_state: SOLD` for sold artworks; all artwork data read through `WallSnapshot`, not directly |
| **Reputation System** *(provisional)* | Writes | `ReputationSystem.add_reputation_delta("show_outcome", delta)` |
| **Economy System** *(provisional)* | Writes | `EconomySystem.add_cash(market_value, "show_sale")` per sold artwork; `deduct_cash(resolution_cost, "crasher_payoff")` on financial crasher resolution |
| **Save / Load System** | Registers | `SaveSystem.register("show_outcome", serialize, deserialize)` — serializes invite flags, last show snapshot, show history flags per NPC |
| **UI System** | Consumer | `show_night_started` signal; featured beat content via signal; no summary screen |

*Pending cross-GDD additions:*
- **X-SO-1**: NPC/Character GDD — `show_reactions: Array[ShowReaction]` to be added to `CharacterDefinition` (new layer, analogous to `loft_reactions`)
- **X-SO-2**: Scene/Act GDD — `act_show_completed` signal to be defined or confirmed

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
| `ghost_show_rep_penalty` | `int` | Reputation delta if show hosted with zero attendees. Default: −8 |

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

`ShowReaction` is a typed entry authored per NPC in `CharacterDefinition.show_reactions: Array[ShowReaction]` *(X-SO-1 — pending addition to NPC/Character GDD)*.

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
| `priority` | `int` | Authored sort order for beat selection within the non-mandatory tier. Lower = higher priority |
| `grievance_type` | `StringName` | For `crasher_encounter` only: `&"financial_debt"`, `&"artistic_grievance"`, `&"personal_betrayal"`, `&"professional_rivalry"`, `&"ambient_disruption"` |
| `resolution_cost` | `int` | For financial resolution approach: cash amount deducted on success |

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
| `required_attendance_mode` | `StringName` | NPC's own attendance mode: `&"invited"`, `&"wom"`, `&"crasher"`, `&"any"` |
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

**Boundary conditions:**

| Condition | Result |
|---|---|
| 0 artworks displayed | No pairings — revenue = 0; ghost show path fires |
| All `commercial_appeal = 0`, `controversy_level = 3` | `P_sale` reaches 0 for neutral/hostile NPCs. Love-stance NPCs still have small probability. Very low floor. |
| All attending NPCs have `love` stance on all pieces | Max possible ≈ 0.46 at highest `commercial_appeal`. Cannot reach 1.0 through stacking. Intentional ceiling. |

---

### Formula SO-F2 — Reputation Delta

**Purpose:** Compute the integer reputation delta written to the Reputation System after show resolution.

```gdscript
func compute_reputation_delta(snap: WallSnapshot, show_result: ShowResult) -> int:
    if snap.entries.is_empty():
        return show_definition.ghost_show_rep_penalty

    var quality     := compute_quality_score(snap)
    var controversy := compute_controversy_score(snap)
    var temperature := compute_temperature_alignment(snap)
    var overexposure := compute_overexposure_penalty(snap)
    var attendance  := compute_attendance_modifier(show_result)

    return roundi(
        (quality     * W_QUALITY)
        + (controversy * W_CONTROVERSY)
        + (temperature * W_TEMPERATURE)
        - overexposure
        + attendance
    )
```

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
    return total / max_possible
```

*Controversy score — net provocation signal (positive if scene wants it, negative if hostile):*
```gdscript
func compute_controversy_score(snap: WallSnapshot) -> float:
    var score := 0.0
    for entry in snap.entries:
        var temp: int = snap.movement_temperature.get(entry.artwork.movement, 0)
        score += entry.artwork.controversy_level * temp
    return clamp(score / (snap.entries.size() * float(ARTWORK_CONTROVERSY_MAX) * 3.0), -1.0, 1.0)
```

*Temperature alignment — how well displayed movements match the current scene vibe:*
```gdscript
func compute_temperature_alignment(snap: WallSnapshot) -> float:
    var alignment := 0.0
    for entry in snap.entries:
        alignment += snap.movement_temperature.get(entry.artwork.movement, 0)
    return clamp(alignment / snap.entries.size(), -1.0, 1.0)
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

*Attendance quality modifier:*
- Each `REACTION_POSITIVE` attendee with `trust_stored ≥ WARM_MAINTAIN`: +0.5
- Each `REACTION_NEGATIVE` attendee: −0.5
- Zero attendees: −3.0 (separate from ghost show path)
- Output clamped: [−5.0, +5.0]

**Tuning knobs:**

| Constant | Default | Safe Range |
|---|---|---|
| `W_QUALITY` | `12` | `5–20` |
| `W_CONTROVERSY` | `6` | `3–10` |
| `W_TEMPERATURE` | `5` | `2–8` |
| `OVEREXPOSURE_RATE` | `1.5` | `1.0–3.0` per repeated artwork |

**Output range:** Approximately −20 to +25. Reputation System owns its own bounds — no clamp applied here.

**Boundary conditions:**

| Condition | Result |
|---|---|
| 0 artworks displayed | Returns `ghost_show_rep_penalty`; division-by-zero guard |
| All `street_cred = 0` | `quality_score = 0`; reputation driven by controversy and temperature only |
| All cooling movements | `temperature_alignment = −1.0`; `controversy_score` also negative — the scene noticed you're behind the curve |
| Same artworks as last show (full overexposure) | Penalty up to `slot_count × OVEREXPOSURE_RATE` (≈ 9.0 at 6 slots). Erodes even a strong quality score. |

## Edge Cases

**E1 — Ghost show (zero attendees)**
Player hosts a show having invited no one and the word-of-mouth pool produced no walk-ins. A specific authored scene plays — the loft is empty, the wine is going warm. Financial result = zero. `rep_delta = ghost_show_rep_penalty` (authored negative on `ShowDefinition`). This is not treated as a failed show; it is an authored situation with its own emotional register. No error state.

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
- Reads `CharacterDefinition.show_reactions: Array[ShowReaction]` *(X-SO-1 — cross-GDD addition pending)*
- NPC System does not read Show Outcome state directly

**Scene / Act System** (`design/gdd/scene-act.md`) — Coordinator.
- Reads `SceneActManager.current_act`
- Reads movement temperature world_state flags via `SceneActManager.has_flag()`
- Writes world_state flags via `SceneActManager.set_flag()` for show outcome events
- Emits `act_show_completed(show_type_id, outcome_quality)` to make act transition available *(X-SO-2 — provisional, Scene/Act GDD may need update)*

**Artwork System** (`design/gdd/artwork-system.md`) — All artwork data via WallSnapshot; ownership state writes.
- Does NOT call Artwork System directly — artwork data comes through `WallSnapshot`
- Writes `ownership_state: SOLD` for artworks sold at the show
- Does NOT write `current_location` — artwork sold at a show stays at the loft until collected

### Downstream (this system is depended on by)

**UI System** (#9 — Not Started) — Consumer of show-night event signals and post-show state.

**Art Critics System** (#15 — Not Started) — Reads show outcomes to form critic reactions and reviews.

**Show Organization System** (#18 — Not Started) — Will add modifiers to show outcomes (catering quality, performance artist, champagne level).

### Provisional Dependencies (GDDs not yet authored)

**Reputation System** (#10 — Not Started)
- Show Outcome writes `add_reputation_delta("show_outcome", delta: int)`
- Show Outcome does NOT read the current reputation score in MVP — reputation as input to attendance calculations deferred to when the Reputation GDD defines a read API
- Assumed interface: `ReputationSystem.add_reputation_delta(source: String, amount: int) -> void`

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
| `W_QUALITY` | `12` | `5–20` | Quality component weight in SO-F2. Primary lever for reputation sensitivity to curatorial quality. |
| `W_CONTROVERSY` | `6` | `3–10` | Controversy component weight in SO-F2. Higher = scene reacts more strongly to provocation/conservatism alignment. |
| `W_TEMPERATURE` | `5` | `2–8` | Temperature alignment weight in SO-F2. Higher = stronger reward/penalty for trend alignment. |
| `OVEREXPOSURE_RATE` | `1.5` | `1.0–3.0` | Reputation penalty per artwork repeated from the previous show. Higher = stronger rotation incentive. |
| `ghost_show_rep_penalty` | `−8` | `−15 to −3` | Authored per `ShowDefinition`. Reputation cost of hosting an empty show. |
| `max_featured_beats` | `3 / 2` | `1–4` | Per `ShowDefinition`. Hard cap on authored vignette scenes per show (loft / pop-up). |
| `attendance_quality_cap` | `±5.0` | `±3.0–±7.0` | Clamp on the attendance quality modifier in SO-F2. Prevents a single high-trust room from dominating the reputation score. |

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

- **Pinboard / loft notepad**: A diegetic clickable object in the loft scene. On examine: displays the current invite flag set as character names (not a formal list). No add/remove controls — invitations are issued through dialogue only. Read-only UI.
- **"Host a show" action**: Available as a loft interaction when preconditions are met. Unavailable state should be visually distinct (greyed out) but not labelled with a reason — the player should be able to figure out why from context (not enough art on the walls, already hosted this act).
- **Show night display**: Reuses the dialogue screen layout. Ambient layer text is narration (no speaker portrait). Featured beats use the standard NPC portrait + dialogue text format.
- **No show outcome summary screen**: Financial and reputation results are NOT displayed. Post-show state is communicated through: cash balance in the persistent HUD, NPC dialogue in the following act, and the loft's visual state.
- **Crasher encounter**: Indistinguishable in presentation from any other dialogue encounter — same screen, same layout. The drama is in the content, not in a special UI mode.

---

## Acceptance Criteria

**Show lifecycle:**
- [ ] AC-1: "Host a show" action is unavailable if fewer than `min_artworks_displayed` artworks are in `OWNED_DISPLAYED`
- [ ] AC-2: "Host a show" action is unavailable if a show has already been hosted this act
- [ ] AC-3: The pinboard / loft notepad object reflects the current invite flag set at all times — no delay, no staleness
- [ ] AC-4: Hosting a show with zero invited guests and zero walk-ins triggers the ghost show scene, not the standard show night flow
- [ ] AC-5: Show state machine does not allow backward transitions — once `HOSTING`, cannot return to `INACTIVE`

**Attendance:**
- [ ] AC-6: An NPC who accepted an invitation but whose trust dropped significantly between invite and show fires as `ACCEPTED_HOSTILE`, not `DECLINED`
- [ ] AC-7: An NPC with world_state flag `cannot_attend_show.[npc_id]` does not attend regardless of invitation or trust level
- [ ] AC-8: `BAILED_LAST_MINUTE` and `DECLINED` produce distinct world_state flags — they cannot be treated as the same outcome by authored dialogue
- [ ] AC-9: Word-of-mouth walk-ins are evaluated at show-start, not at invite time
- [ ] AC-10: Walk-ins with a failed `arrival_condition` flag check do not appear regardless of `arrival_probability`

**Crashers:**
- [ ] AC-11: A traceable crasher fires only when its authored crash condition flags are all set in world_state
- [ ] AC-12: A wild-card crasher fires at most once per show (cap enforced)
- [ ] AC-13: A crasher encounter is presented as a dialogue session — no crasher produces a silent outcome modifier
- [ ] AC-14: The `financial` resolution approach is unavailable in the UI when cash balance < `resolution_cost`
- [ ] AC-15: Selecting the `leverage` resolution approach without the required authored leverage flag produces the `Escalated` outcome
- [ ] AC-16: `commit_to_acquire.[npc_id]` flag is set on successful relational resolution — verifiable via world_state inspection

**Featured beats:**
- [ ] AC-17: `fires_once_per_playthrough` beats fire before all condition-gated beats in the selection order
- [ ] AC-18: `blocked_by_co_attendees` suppresses a beat before it is selected — the beat does not appear even if it would otherwise have fired
- [ ] AC-19: `fires_after_npc` positions a beat after the referenced NPC's beat; if the referenced NPC is absent, the beat appears first in its tier
- [ ] AC-20: The total number of featured beats in a show never exceeds `max_featured_beats` for the show type
- [ ] AC-21: A `crasher_encounter` reaction takes priority over a `negotiation` reaction for the same NPC in the same show

**Formulas:**
- [ ] AC-22: `P_resist = 0` for all artworks in Act 1 (multiplier = 1.0) — verified by formula evaluation
- [ ] AC-23: `quality_score` is never computed when `snap.entries.is_empty()` — ghost show path intercepts first
- [ ] AC-24: `overexposure_penalty = 0` on the first show of a playthrough (no prior show data)
- [ ] AC-25: `rep_delta` from a show with all `street_cred = 0` artworks and all cooling movements produces a negative value *(formula integration test)*
- [ ] AC-26: `attendance_quality_modifier` is clamped to `[−5.0, +5.0]` regardless of attendee count

**Financial:**
- [ ] AC-27: Artworks transition to `SOLD` state immediately when sold — they are no longer placeable or invitable to future shows
- [ ] AC-28: The post-show display shows no financial totals, no per-artwork sale price list, no revenue summary line
- [ ] AC-29: `show.interested.[npc_id].[artwork_id]` flags are set correctly — verifiable via world_state after show resolution
- [ ] AC-30: `EconomySystem.deduct_cash(resolution_cost, "crasher_payoff")` is called exactly once per successful financial crasher resolution [MANUAL]

**Persistence:**
- [ ] AC-31: Show history `artwork_id` set and `act_number` are written to Save/Load after every show
- [ ] AC-32: On load, the correct last-show `artwork_id` set is restored and `overexposure_penalty` computes correctly for the next show
- [ ] AC-33: All per-NPC show flags (`show.attended`, `show.bailed`, `show.attendance_mode`, `show.reaction_quality`) survive a save/load round-trip

---

## Open Questions

**OQ-SO-1 — `show_reactions` layer placement in NPC/Character GDD (X-SO-1)**
`CharacterDefinition` needs a new layer for `show_reactions: Array[ShowReaction]`. This parallels `loft_reactions` (Layer G, added 2026-05-10). Should it be Layer H on the same `CharacterDefinition` resource, or a separate authored `ShowReactionSet` resource to keep per-NPC authoring files smaller as content grows? Decision needed before implementation begins.

**OQ-SO-2 — `act_show_completed` signal on Scene/Act System (X-SO-2)**
Show Outcome needs to signal Scene/Act that a show has concluded, making the act transition available. The Scene/Act GDD's current interface does not define this signal. Resolve when Scene/Act GDD is revisited or when Show Outcome is implemented — whichever comes first.

**OQ-SO-3 — Reputation score as input to show attendance (Vertical Slice)**
In MVP, word-of-mouth attendance uses authored fixed `arrival_probability` values. When the Reputation System is designed, these become base probabilities modified by a reputation multiplier. The data model accommodates this with no code change — `WalkInEntry.arrival_probability` is re-evaluated as `base_probability × reputation_modifier` rather than a flat roll.

**OQ-SO-4 — Art Critics System interface (Alpha)**
The Art Critics System (#15) will attend shows and their reactions will shape critical output. Show Outcome may need to provide a persisted `ShowRecord` resource (not the ephemeral `WallSnapshot`) that critics can query after the fact. Defer until Art Critics GDD is authored.

**OQ-SO-5 — Show Organization System modifiers (MVP stub / VS full)**
Show Organization System (#18) will add modifiers to show outcomes — catering quality, performance artist booking, champagne level. Stub design: `ShowDefinition` carries an optional `organization_modifiers: Dictionary[StringName, float]` that Show Outcome reads, initially empty. Populate when Show Organization GDD is authored.
