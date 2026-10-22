# Dialogue System

> **Status**: Approved
> **Author**: Gregor Rosenauer + Claude Code agents
> **Last Updated**: 2026-05-04
> **Implements Pillar**: Pillar 1 — Everyone Has an Angle / Pillar 4 — Flow Over Friction

## Overview

The dialogue system is the primary mechanic of *Blue Chip and Bullsh\*t* — every
scene is, at its core, a conversation. The player navigates exchanges with eccentric,
agenda-driven characters by reading what is said (and what isn't), then choosing a
response that reflects how they want to play the relationship. Every exchange has
memory: what the player said in a previous session with a character shapes which
options are available now, which are gated behind a trust threshold, and which have
been permanently closed by an earlier choice. Trust — a hidden numerical value tracked
per NPC — is never shown as a number but is always visible as a consequence: more doors
open when it's high, fewer options appear when it's low. The system enforces one absolute
rule from the game's fourth pillar — wrong choices complicate relationships and create
new situations; they never dead-end the player or lock them out of the game's world.

## Player Fantasy

The player fantasy is being the only sober read in a room full of performers. Every
character in the underground art scene is wearing a version of themselves — protective,
posturing, or performing cool disinterest — and the player's job is not to win arguments
or deploy charm, but to see underneath the performance without embarrassing anyone.
Marcus says the canvas isn't for sale. His eyes go to the empty fridge. The player
picks the line that acknowledges the hunger without naming it, and watches his posture
change. That's the win: a private joke between the player and the writing, conducted
without either party admitting what just happened.

For the game's high-stakes exchanges — deals, favors, debts — this crystallises into
a more specific design test: *can the player close without either party naming the
transaction?* Nobody in this world says what they want out loud. Saying it would be
gauche. The fantasy is navigating the elaborate social theater that scene people use to
protect themselves, and arriving at a mutual "yeah, man" that means everything without
saying anything. Both parties walk away feeling like they got away with something. The
dialogue system is the mechanism that makes this possible — memory, trust, and closed
doors are its vocabulary; subtext is its language.

## Detailed Design

### Core Rules

**1. Sessions**

1.1 A **session** is a named, atomic unit of dialogue between the player and one NPC.
Sessions carry a unique identifier (e.g., `marcus_s1`). Each session is authored
content — not generated.

1.2 A session is composed of one or more **beats**. A beat contains: a speaker (NPC
identifier), body text, and a choice list (zero or more choices). A beat with zero
choices is a narration beat — it advances on player click.

1.3 On normal completion, the system writes a **session result** to the NPC's state:
`{session_id, outcome, trust_at_exit, flags_set}`. This record is read when evaluating
the next session's opener.

1.4 A session exits when: the final beat has no choices and no next beat; or a choice
effect contains `end_session: true`.

1.5 Sessions are played exactly once. If the player initiates dialogue with an NPC
whose current session is complete but whose next session is not yet unlocked, an
**interstitial line** is shown — the next entry from the NPC's authored `interstitial_lines`
rotation (array defined in NPC/Character System GDD, Layer A). Band selection for the
rotation uses `trust_stored`: `≤ 30 → low`, `31–59 → neutral`, `≥ 60 → warm` (thresholds
defined in NPC/Character System GDD Layer A; see that document for the full schema). Note:
the `warm` interstitial threshold (60 = `WARM_MAINTAIN`) is intentionally below
`WARM_ENTER` (65) — a character who peaked warm and fell to 60–64 still serves warm
interstitials while no longer triggering the warm portrait state. The Dialogue System owns
and persists the per-NPC, per-band rotation indices in `DialogueMemory` (one cursor each for
`low`, `neutral` and `warm`); it cycles through the selected band's entries in authoring
order, returning to index 0 after that band's last entry. When a character's definition
is reloaded at an act boundary (including permanent departure), the Dialogue System resets
all of that `npc_id`'s band indices to 0 before serving the next line.

1.6 All NPC state (flags, trust, session results) and the world-state dictionary are
written to disk on session exit, not incrementally. Sessions must be short enough that
replaying from the opener is not punishing — target under 5 minutes per session.

---

**2. Choices and the Two Lock Classes**

2.1 Every choice is evaluated for lock status once per beat render, before display.

2.2 **Path-Exclusive Lock (PEL):** A choice is PEL when its lock condition references
a flag not present in the NPC's flag dictionary. PEL choices are **not rendered at
all** — they do not appear greyed-out, produce no count change, and do not exist from
the player's perspective. Beats are authored knowing which choices will be visible on
each path.

2.3 **Threshold Lock (TL):** A choice is TL when the NPC's `trust_stored` does not
meet its numeric threshold (e.g., `trust_stored >= 60`). TL choices are **not rendered
at all** — they are invisible, identical in rendering behavior to PEL choices. No
`lock_reason` string is authored or displayed. When the threshold is met, the choice
appears as fully available. Beats are authored knowing which choices will be visible
at different trust levels.

2.4 Every beat that contains choices must have at least one available (non-locked)
choice. This is a hard authoring constraint.

2.5 Selecting an available choice triggers its effect block atomically: `trust_delta`
applied, flags written, then the next beat loads.

---

**3. Trust**

3.1 Trust is a per-NPC integer, range `0–100`, never displayed as a number.

3.2 Each NPC has an authored **baseline** trust (e.g., Marcus: 42). Trust initialises
to baseline on first encounter and persists across sessions.

3.3 Individual choice `trust_delta` values are bounded to `[-20, +20]`. Values outside
this range are clamped at load time with a warning.

3.4 Trust is clamped to `[0, 100]` after every delta. There is no automatic recovery —
trust does not decay or drift toward baseline between sessions.

---

**4. Flags**

4.1 Each NPC owns a flag dictionary `{ flag_id: bool }`. Flag IDs are snake_case
strings authored in the dialogue data.

4.2 Flags are set when a choice effect lists them. Setting an already-set flag is a
no-op. Flags are never unset — new narrative states are modeled as new flags
(e.g., `reconciled_after_fight`), not by clearing prior ones.

4.3 Lock conditions may read from the NPC's own flag dictionary **or** from the shared
world-state dictionary (Rule 7). Both are evaluated identically in the condition system.

---

**5. Session Unlock**

5.1 Sessions unlock sequentially: Session N+1 is unavailable until Session N reaches
normal completion.

5.2 A session may additionally require **prerequisite flags** — from this NPC's flags,
from another NPC's flags (via world-state), or from world events — all of which must
be true before the session unlocks.

5.3 Unlock is evaluated at dialogue initiation (pull model), not when the prior session
completes.

5.4 Unlock state is not communicated to the player via UI — the player discovers it by
initiating dialogue.

---

**6. NPC Opener Adaptation**

6.1 Every session defines an **opener block**: a prioritised list of conditional opener
texts. The first condition that evaluates true is used; a default opener (no condition)
is always authored as final fallback.

6.2 Opener condition types:

| Type | Evaluates |
|---|---|
| `prior_trust_gte: N` | Trust at prior session exit ≥ N |
| `prior_trust_lte: N` | Trust at prior session exit ≤ N |
| `prior_flag_set: flag_id` | Flag is set in NPC's dict or world-state |
| `prior_outcome: value` | Prior session exit outcome matches value |
| `world_state_flag: flag_id` | Named flag is set in world-state dict |

Multiple conditions on one opener are AND-joined. First match wins.

`prior_trust_gte` and `prior_trust_lte` compare against `trust_stored` recorded at the prior session's exit — not `trust_effective`, which is session-local and is never persisted.

6.3 The opener is a non-skippable narration beat displayed before the first interactive
beat. It signals the relationship's current temperature without exposition.

6.4 **"You came back." is prohibited as a default opener.** Every NPC must have
distinct opener text for net-positive and net-negative prior sessions, differing in
at least two of: subject matter referenced, emotional register, body language implied,
what the NPC volunteers vs. withholds.

---

**7. World-State Dictionary**

7.1 A single shared flat dictionary `world_state: Dictionary[String, Variant]` is maintained
alongside per-NPC state. It persists for the full playthrough. Values are either `bool`
(`true`) for presence flags or `float` for quantified flags (e.g., debt amounts). The
Dialogue System does **not** read world_state directly — it calls the Scene/Act System API:

- `SceneActManager.has_flag(key: String) -> bool`
- `SceneActManager.get_flag_value(key: String) -> Variant`   (`bool` for presence flags, `float` for quantified flags)

`key` is the composed dot-notation string `domain.event_name[.entity_id]` (e.g. `"npc.introduced.marco"`); the Dialogue System composes it itself. Keys are plain `String`, never `StringName`.

Direct dictionary access (`world_state[key]`) is **forbidden** in dialogue scripts —
the key-based API is the only sanctioned read path.

7.2 World-state flags are written by: game events (act/scene transitions setting market
or story flags), or choice effects explicitly marked as world-event effects.

7.3 Flag ID naming convention — required to prevent collisions:

> **⚠️ DEPRECATED** — the prefix-based convention below (`npc_*`, `market_*`, `scene_*`,
> `player_*`) is superseded by the two-segment `domain.event_name[.entity_id]` convention
> defined in the Scene/Act GDD (Rule 1). **Do not author new flags using the old prefixes.**
> Existing authored content must migrate before content production begins.

**Current convention (`domain.event_name[.entity_id]`):**

| Domain | Use | Example |
|---|---|---|
| `npc` | NPC relationship events | `set_flag("npc.introduced.marco")` → key `"npc.introduced.marco"` |
| `market` | Art market conditions | `set_flag("market.neo_exp_hot")` → key `"market.neo_exp_hot"` |
| `story` | Story/act triggers | `set_flag("story.act2_started")` → key `"story.act2_started"` |
| `economy` | Economy events (may carry a value) | `set_flag("economy.debt.incurred", 500.0)` → key `"economy.debt.incurred"` |
| `player` | Player-state flags | `set_flag("player.in_debt")` → key `"player.in_debt"` |

**Old prefixes (do not use):** `npc_*`, `market_*`, `scene_*`, `player_*`

7.4 The dialogue system reads from `world_state` but does not own it. World-state is
managed by the Scene/Act system (see Interactions with Other Systems).

---

**8. Resolution Sessions (S3)**

8.1 A resolution session presents no choices. The system evaluates trust + flags at
session start and selects from a ranked outcome table — first outcome whose conditions
are fully satisfied is used.

8.2 The outcome plays as authored narration beats in the standard dialogue panel, in
character voice. No stats screen, no numbers. The breakdown of "how you got here" is
authored, not generated.

8.3 Every NPC's resolution session must include a **fallback outcome** with no
conditions. The fallback is never a dead end — it is a complication with a new path
forward.

8.4 **S3 cold-state agency:** If an NPC's trust is in the `cold` range (`trust_stored ≤ 30`)
at the time the resolution session is evaluated, the fallback outcome is likely to fire.
S3 sessions for NPCs who may enter resolution from cold must author a fallback whose
narrated outcome still implies an ongoing relationship — a partial deal, a deferred
conversation, a door left open. Authors must verify this by authoring a second recovery
path in later act sessions that is reachable from cold (see Authoring Standard Rule 6).

---

### States and Transitions

```
States:
  IDLE              No active session.
  EVALUATING        Session entry: opener conditions evaluated.
  NARRATING         Narration beat displaying; awaiting player click.
  AWAITING_CHOICE   Choice beat displaying; awaiting player selection.
  APPLYING_EFFECT   Choice selected; trust delta + flags being written.
  TRANSITIONING     Moving to next beat or session exit marker.
  RESOLVING_S3      Resolution session: outcome table evaluated.
  EXITING           Session result written to NPC state; machine discarded.

Transitions:
  IDLE              → EVALUATING       player initiates dialogue; session unlocked
  IDLE              → NARRATING        session locked/complete → play interstitial
  EVALUATING        → NARRATING        opener selected
  NARRATING         → AWAITING_CHOICE  player clicks; next beat has choices
  NARRATING         → NARRATING        player clicks; next beat is also narration
  NARRATING         → RESOLVING_S3     session is resolution type; last narration beat
  NARRATING         → EXITING          final beat, no choices, no next beat
  AWAITING_CHOICE   → APPLYING_EFFECT  player selects available choice
  APPLYING_EFFECT   → TRANSITIONING    effects written
  TRANSITIONING     → NARRATING        next beat has no choices
  TRANSITIONING     → AWAITING_CHOICE  next beat has choices
  TRANSITIONING     → EXITING          next beat is [session_end] marker
  RESOLVING_S3      → NARRATING        outcome selected; play result beats
  RESOLVING_S3      → EXITING          release error fallback — outcome table has no narration beats (should not occur; log violation)
  NARRATING         → IDLE             interstitial line displayed; player advances; no session active, no result to write
  NARRATING         → EXITING          S3 final result beat complete
  EVALUATING        → IDLE             session prerequisite flags not met and no interstitial to show; return silently
  EXITING           → IDLE             session result written; machine discarded

Invalid (must be guarded):
  APPLYING_EFFECT is not interruptible — input disabled during this state.
```

---

### Interactions with Other Systems

| System | Direction | Interface |
|---|---|---|
| **Scene / Act System** | Upstream → Dialogue | Writes `world_state` flags on act transitions (market shifts, story events). Dialogue reads but does not own `world_state`. |
| **Reputation System** | Dialogue → Downstream | The hidden reputation score is derived from `trust_stored` (read via `DialogueMemory.get_trust(npc_id)`) for a small authored set of weighted NPCs. It is recomputed after every session (`session_completed`, wired by `GameCoordinator`) and after each show. Dialogue does not call Reputation. Authored content can branch on the player's standing through the `reputation.tier.*` world_state flags using the existing `world_state_flag` condition *(revised 2026-10-22 — see `reputation-system.md`)*. |
| **Show Outcome System** | Dialogue → Downstream | World-state flags set during dialogue (artist attendance, deal terms, relationship state) are read by Show Outcome to determine results. |
| **Save / Load System** | Bidirectional | Must persist: per-NPC state dicts (flags, trust, session results) and world-state dict. Dialogue system provides a serialisable snapshot on request; save system owns the write. |

---

### Narrative Authoring Standards

*These rules apply to all writers creating dialogue content for this system.*

**Rule 1 — NPC Voice: Self-Protective, Not Imperious**
Every line that refuses, deflects, or withholds must read as the character protecting
themselves, not evaluating the player. Write toward the character's exposure and
vulnerability. Useful shortcut (not absolute rule): imperious lines use "you" as their
subject ("you don't understand"); self-protective lines use "I" or "this" ("I'm not
sure this is the right moment"). Test: replace the NPC with someone who has rent due.
If the line still fits their mouth, it's self-protective. If it sounds like someone who
could afford to say no, rewrite it.

**Rule 2 — Subtext Seeding: Hint Before the Threshold**
Every trust-gated choice must be preceded by a seed line in prior dialogue that
signals what the player would need to understand to earn it. Since trust-gated choices
are invisible until the threshold is met (Rule 2.3), the seed is the only visible signal
the player has that a deeper path exists. The seed must read as authentic character
texture even without the gate — if it only makes sense as a hint, rewrite it. Seeds may
appear in prior sessions or earlier in the same scene.
*Failure mode:* "I'd trust you more if you knew my history" is a signpost. "My last
show — the collector who bought the big piece never called again" is a seed.

**Rule 3 — Session Opener Adaptation: Two Openers Required**
Every session requires at least two authored openers: one for net-positive prior
sessions (trust above baseline at exit), one for net-negative or unresolved. "You came
back." is prohibited in all forms. The two openers must differ on at least two of:
subject matter referenced, emotional register, body language implied, what the NPC
volunteers vs. withholds.

**Rule 4 — The Transaction Test**
In any exchange involving a deal, favor, debt, or mutual arrangement: neither party
names the transaction. Write the scene twice. Draft 1: characters say what they want.
Draft 2: strip every explicit statement of the transaction and replace with what each
character would say to protect their dignity while getting there. Submit draft 2.

**Rule 5 — Comedy and Heart**
A joke works if the player laughs *with* the character. It has crossed when the player
laughs *at* the character in a way the game endorses. Write the emotional truth first,
then find the comedy in how the character expresses it — not in the truth itself. Every
scene must contain at least one line not played for comedy. This is the load-bearing
emotional beat; do not cut it to tighten the scene.

**Rule 6 — Cold-Recovery Path Required**
Every NPC must have at least one authored session or session path whose openers are
reachable from the `cold` portrait state (`trust_stored ≤ 30`) and whose choice effects
can produce a net-positive trust delta from that state. A character locked in `cold` with
no authored recovery path creates content the player cannot reach — a direct violation of
Pillar 4 (Flow Over Friction). This is an authoring standard, not a code check. Authoring
review must verify this constraint for every NPC before their content is marked complete.
*Test:* Set `trust_stored = 0` for an NPC and attempt to navigate their session tree.
Every content path must remain accessible or openable from this state.

**Rule 7 — No All-Exits-Negative Final Beat**
No session may have all of its exit paths (paths that lead to the final beat) result in
a net-negative trust delta. At least one path through every session must be net-neutral
or net-positive. This prevents a session from functioning as a pure trust sink with no
redemptive path — which would eventually hard-lock `cold` state. Authoring review
enforces this per-session.

## Formulas

### Formula 1 — Trust Initialisation

`trust_init = clamp(baseline, 0, 100)`

| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| Authored baseline | `baseline` | int | 0–100 | Authored per NPC in their state resource |
| Initial trust | `trust_init` | int | 0–100 | Starting trust written to NPC state on first load |

**Output range:** Always [0, 100] by construction (baseline is authored in-range).
**Example:** Marcus, baseline = 40. `trust_init = clamp(40, 0, 100) = 40`.
**Note:** Resolved 2026-10-22 — the Reputation System does **not** offset baseline trust. Reputation is derived from `trust_stored`, so offsetting trust from reputation would create a feedback loop. Formula 1 stands as written.

---

### Formula 2 — Trust Update

`trust_new = clamp(trust_current + delta, 0, 100)`

| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| Current trust | `trust_current` | int | 0–100 | Trust before this choice |
| Choice delta | `delta` | int | -20 to +20 | Authored per choice effect (see Formula 5 for multi-effect composition) |
| Updated trust | `trust_new` | int | 0–100 | Trust after clamp, persisted to NPC state |

**Output range:** Always [0, 100].
**Example:** `trust_current = 5`, `delta = -20`. `clamp(5 + (-20), 0, 100) = 0`.

---

### Formula 3 — Trust Gate Evaluation

`visible = (trust_stored >= threshold)`

| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| Stored trust | `trust_stored` | int | 0–100 | Persisted trust at beat render time — not `trust_effective` |
| Authored threshold | `threshold` | int | 1–100 | Authored per TL choice; non-null enforced at load time |
| Visibility result | `visible` | bool | {true, false} | Whether the choice is rendered (`true`) or invisible (`false`) |

**Output range:** Boolean.
**Example:** `trust_stored = 55`, `threshold = 60`. `55 >= 60 = false` — choice is not rendered (invisible, same as PEL).
**Load-time validation:** If `threshold` is null or absent on a TL choice, emit a load-time error identifying the choice ID; default to `threshold = 100` so the choice is never visible rather than silently always visible.
**Note:** `trust_effective` (Formula 6) is NOT used here. Trust gate evaluation uses only the persisted `trust_stored` value. `trust_effective` is reserved for portrait state evaluation only.
**Open question (→ Edge Cases):** Should a world-state flag bypass a threshold entirely? Deferred — not in scope for this version. Model as a PEL conversion: visible on the bypass path, hidden otherwise.

---

### Formula 4 — S3 Outcome Selection

```
for outcome in outcome_table (ordered by authored rank, ascending index):
    if all conditions in outcome.conditions are satisfied:
        return outcome
return fallback_outcome   # final entry, conditions: [], always matches
```

| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| Outcome table | `outcome_table` | ordered list | 1–N entries | Authored ranked list; index 0 = highest priority |
| Conditions | `outcome.conditions` | list of predicates | 0–N | trust comparisons and/or flag checks; empty = always true |
| Fallback | `fallback_outcome` | outcome | exactly 1 | Final entry with no conditions — invariant guarantee |

**Output range:** Exactly one outcome always returned.
**Tie-breaking:** Cannot occur — first-match-wins on authoring order.
**Example:** Table: rank 0 requires `trust >= 70`; rank 1 requires `trust >= 40`; rank 2 has no conditions. `trust_current = 50`. Rank 0 fails; rank 1 passes → rank 1 returned.
**Authoring invariant:** Every S3 session table must end with an unconditioned fallback entry. The authoring tool must enforce this.
**Combinatorial authoring guidance:** When combining trust and flag conditions on an S3 outcome, the first fully-satisfied outcome wins. Authors should order from most specific (most conditions, highest trust thresholds) to least specific (fewer conditions, lower thresholds) to prevent less-specific outcomes from shadowing more specific ones. If an outcome requires `trust >= 70 AND flag_X = true`, it must appear before any outcome that requires only `trust >= 40` — otherwise the lower-trust outcome will fire first whenever it is satisfied, regardless of flag_X.

---

### Formula 5 — Trust Delta Composition (Multi-Effect Choices)

`delta_composed = clamp(sum(delta_i for i in effects), -20, +20)`

| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| Effect deltas | `delta_i` | int | -20 to +20 each | All delta values authored on a single choice |
| Composed delta | `delta_composed` | int | -20 to +20 | Net delta passed to Formula 2 |

**Output range:** Clamped to [-20, +20] before Formula 2 receives it — preserves the per-choice cap.
**Example:** Two effects: `delta_a = +15`, `delta_b = +10`. Sum = 25. `clamp(25, -20, +20) = +20`.
**Tooling note:** Authors should be warned when composition silently caps a value — a +25 intent resolving to +20 may not be intended.

---

### Formula 6 — Trust Effective Evaluation (npc_consistency noise)

Computed once at session entry (EVALUATING state), cached for the session duration.

```
trust_noise    = (100 - npc_consistency) / 10   [integer division]
trust_effective = clamp(trust_stored + randi_range(-trust_noise, +trust_noise), 0, 100)
```

| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| NPC consistency | `npc_consistency` | int | 10–100 | Authored per NPC |
| Noise range | `trust_noise` | int | 0–9 | Half-width of random noise band |
| Stored trust | `trust_stored` | int | 0–100 | Actual persisted trust value |
| Effective trust | `trust_effective` | int | 0–100 | Trust used for portrait state evaluation this session only |

**Output range:** Always [0, 100].
**Example:** `npc_consistency = 40`, `trust_stored = 55`. `trust_noise = (100-40)/10 = 6`. `randi_range(-6, +6) = -3`. `trust_effective = clamp(55-3, 0, 100) = 52`.
**Character examples:** Marcus (chaotic painter) `consistency = 35` → noise ±6; Sharp dealer `consistency = 90` → noise ±1.
**Scope of trust_effective:** Computed once at session entry (`EVALUATING` state) and cached for the session duration. Used exclusively for portrait state evaluation (warm/cold/neutral thresholds in Visual Requirements). NOT used for trust gate evaluation (Formula 3 uses `trust_stored` only). Never written to `DialogueMemory` or persisted to disk.

**DialogueMemory schema:** `DialogueMemory` must be a named `Resource` subclass (not a plain `Dictionary`) to enable typed serialisation. Required fields:

| Field | GDScript type | Description |
|---|---|---|
| `trust_stored` | `int` | Persisted trust value |
| `interstitial_rotation` | `Dictionary[StringName, int]` | Current position per interstitial band (`low` / `neutral` / `warm`); a missing band means 0 |
| `flag_dict` | `Dictionary` | `{ StringName: bool }` — StringName keys for efficient comparison |
| `session_results` | `Array[SessionResult]` | Ordered list of completed session records |

`SessionResult` is an inner class with fields: `session_id: StringName`, `outcome: StringName`, `trust_at_exit: int`, `flags_set: Array[StringName]`.

## Edge Cases

- **If trust reaches 0:** All TL choices with threshold > 0 are invisible. At least one
  available choice must still exist per beat (authoring constraint Rule 2.4). The player
  cannot be stuck. The S3 fallback outcome covers the minimum deal at any trust level.
  Authoring Rule 6 requires at least one net-positive recovery path from cold state.

- **If trust reaches 100:** No rule change — formulas clamp normally. No special
  "max trust" behaviour is triggered; high trust simply makes more TL choices visible.

- **If a beat has only TL-locked choices and no available choice (authoring error):**
  Violates Rule 2.4. In debug: assert and crash with beat ID logged. In release:
  display the beat's narration text with no choices, auto-advance after 3 seconds,
  exit the session, and log the violation for the author.

- **If a beat is authored with more than 4 choices (authoring error):** In debug: assert and
  crash with the beat ID logged, at session load. In release: after PEL/TL filtering, render the
  first 4 *available* choices in authoring order, drop the rest, and log the violation with the
  beat ID. Locked choices never use up a slot, so a valid path is not cut.

- **If the S3 fallback outcome is missing (authoring error):** In debug: assert and
  crash with session ID. In release: return a hardcoded error outcome ("Something came
  up — come back later") that exits the session cleanly and logs the violation.

- **If a world-state flag bypass is needed (threshold override):** Not in scope for
  this version. Model it as a prerequisite flag that converts the lock to a PEL —
  visible on the bypass path, hidden otherwise. Avoids adding a second evaluation
  path to Formula 3.

- **If two opener conditions match simultaneously:** First-match-wins on authoring
  order. Authors are responsible for ordering from most-specific to least-specific.
  No runtime tiebreaker.

- **If the player quits mid-session:** State writes on session exit only (Rule 1.6).
  On reload, the session replays from the opener. Flags set during the incomplete
  session are not persisted — no partial state leaks.

- **If a choice effect writes a world-state flag that another NPC's session reads in
  the same scene:** The write commits before the next beat loads (Rule 2.5). A
  subsequent NPC session evaluated in the same scene will observe the flag. Scene
  ordering determines observability — document in scene design, not in this system.

- **If a cross-NPC prerequisite creates a circular dependency (A requires B's flag,
  B requires A's flag):** Authoring error with no runtime resolution. Prevented by
  content review. The system does not detect cycles at load time — added complexity
  not justified at this scope.

## Dependencies

| System | Relationship | Nature | Interface |
|---|---|---|---|
| **NPC / Character System** | Upstream (hard) | Cannot function without | Provides `CharacterDefinition` resources: `interstitial_lines` (tiered by band), `npc_consistency`, `trust_baseline`, availability windows, departure state. The Dialogue System must subscribe to `character_definition_reloaded` using the deferred-connection pattern from NPC/Character GDD Rule 7.6: `await get_tree().process_frame` before `get_tree().get_nodes_in_group("npc_system")` lookup, then connect a handler that resets `interstitial_rotation_index` for the reloaded `npc_id` (Rule 1.5). |
| **Scene / Act System** | Upstream (hard) | Cannot function without | Writes `world_state` flags that unlock sessions and satisfy prerequisites. Dialogue reads `world_state` at beat render and session entry. |
| **Save / Load System** | Upstream (hard) | Cannot function without | Persists NPC state dicts (flags, trust, session results) and `world_state` dict. Dialogue provides a serialisable snapshot; save system owns the write. `DialogueMemory` must be a named `Resource` subclass so the save system can register it as a serialisable type (see Formula 6 for schema). |
| **Reputation System** | Downstream (soft) | Reputation enhanced by dialogue, operates independently | Trust values (`trust_stored`) read by Reputation after every session and show to derive the hidden score; tier exposed to authored content as `reputation.tier.*` flags. Dialogue does not call Reputation. |
| **Show Outcome System** | Bidirectional | Reads dialogue state to determine show results; writes market/scene flags that affect future dialogue | *Into dialogue:* show success writes `market_*` and `scene_*` flags to `world_state`, unlocking new NPC sessions and changing option availability. *From dialogue:* world-state flags set during dialogue (artist attendance, deal terms, relationship state) determine show outcome tiers. When the player promotes the right artists successfully, this strengthens styles and shifts the market — surfacing new options in future NPC conversations. |
| **Loft / Wall System** | Downstream (soft) | Optional cross-system influence | Art acquired via dialogue may set flags relevant to loft placement (e.g., `npc_marcus_attended_show`). Flows via `world_state`; no direct coupling. |

**Bidirectionality note:** The Scene/Act system and the Show Outcome system both write to
`world_state`. When those GDDs are authored, they must reference this document's flag
prefix table (Rule 7.3) and must not introduce flag IDs that conflict with the dialogue
system's namespace. The Show Outcome GDD in particular must document which `market_*`
flags it can set and what trust/flag conditions trigger them — those flags will directly
gate NPC dialogue options.

## Tuning Knobs

| Knob | Default | Safe Range | Too High | Too Low | Notes |
|---|---|---|---|---|---|
| `npc_baseline_trust` | 40 | 20–65 | NPCs feel like pushovers; unlocks too fast | NPCs feel impenetrable; first session always frustrating | Authored per NPC, not global |
| `trust_delta_cap` | ±20 | ±10 to ±25 | Single choices feel too consequential; whiplash | Relationship arc feels unresponsive | Hard cap in Formula 5; change requires code edit |
| `tl_threshold_typical` | 55–65 | 45–80 | Most content locked; players feel shut out | Threshold content unlocks too easily | Authoring guideline, not a runtime value |
| `s3_outcome_tiers` | 4 | 3–6 | Writing load high; each tier too thin | Outcomes feel binary | Distinct entries per NPC resolution session |
| `session_target_length` | < 5 min | 2–8 min | Replay on crash punishing | Sessions feel too thin | Soft target enforced by authoring review |
| `npc_consistency` | 80 | 10–100 | NPCs feel mechanical and punishing — every past mistake permanently locked in; hard to recover | NPCs feel chaotic — past choices barely matter; social interaction feels random | Per-NPC int. High = sharp memory, less forgiving, precise TL gates. Low = forgetful, mood-driven, noisy trust evaluation. Introduces Formula 6. |
| `world_state_flag_count` | — | — | Flag namespace collisions; audits unmanageable | — | No runtime limit; flag audits required at each act boundary |

**Knobs that interact:** Raising `npc_baseline_trust` and lowering `tl_threshold_typical` together makes the game frictionless — both pull in the same direction. Lowering `npc_consistency` and raising `npc_baseline_trust` creates a forgiving but chaotic NPC — fun for comedy characters. High `npc_consistency` with low `npc_baseline_trust` creates the harshest NPC archetype: remembers everything, starts cold.

## Visual/Audio Requirements

### Portrait States

Every dialogue-capable NPC requires a minimum of **four portrait states**, each mechanically triggered by a specific condition evaluated at beat render time.

| State ID | Display condition | Visual character |
|---|---|---|
| `neutral` | Default; no other condition satisfied | Controlled presentation — the NPC's social mask. Readable but unrevealing. |
| `warm` | Enter: `trust_effective >= WARM_ENTER (65)`. Maintain: `trust_effective >= WARM_MAINTAIN (60)` | Posture opens. The mask has a gap in it. Not smiling — available. |
| `cold` | Enter: `trust_effective <= COLD_ENTER (25)`. Maintain: `trust_effective <= COLD_MAINTAIN (30)` | Closed posture, face angled slightly away from frame. Still performing, but no longer for the player. |
| `guarded` | Trigger TBD — prior trigger (TL choice visible) removed; see Open Questions | Active self-protection. The NPC senses the player is pushing somewhere. Not hostile — braced. |

Priority order: `guarded` > `warm` > `cold` > `neutral`.

**Hysteresis rule:** Portrait state tracks a previous-state value across beats. A portrait that entered `warm` (trust_effective ≥ 65) remains `warm` as long as trust_effective ≥ 60 (`WARM_MAINTAIN`); it reverts to `neutral` only when trust_effective drops below 60. Likewise, a portrait in `cold` remains `cold` as long as trust_effective ≤ 30 (`COLD_MAINTAIN`). This prevents flickering when trust oscillates near a threshold. The portrait system must maintain an enum or flag for current state across beat renders.

**Transitions:** 4-frame linear cross-fade at 60fps (~67ms), implemented using two overlapping `TextureRect` nodes (`PortraitA` and `PortraitB`) with `Tween.tween_property()` on `modulate.a`. The outgoing state is held on the lower node; the incoming state fades in on the upper node. `AnimationPlayer` is not used for this — alpha tweening between two `TextureRect` nodes is the correct Godot 4 cross-fade approach and avoids frame-count coupling to the animation system. Portrait state is re-evaluated at every beat load, not mid-beat — a portrait never changes while text is advancing.

**Art direction note:** The `guarded` state reads as a coat being pulled closed, not a threat. The tell is in the hands and the neck — not making eye contact, but not looking away either.

**S3 sessions:** Portrait state is evaluated on trust at session entry and held for the duration. A fifth S3-specific state (`resigned`, `relieved`) is flagged for review once resolution beats are authored — not in scope for first-pass production.

**Asset spec:**

| Field | Value |
|---|---|
| Canvas size | 512 × 512 px |
| Format | Lossless WebP, RGBA (transparent background for compositing) |
| Color profile | sRGB |
| Naming | `char_[npc_id]_portrait_[state].webp` |
| Anchor | Center-bottom; character fills bottom 80% of canvas height |

---

### Background / Environment

Each NPC owns one authored **dialogue background** — the specific place they hold their ground. The background communicates the NPC's situation without the NPC narrating it.

**Every background must convey without text:**
- **Class and authenticity register** — Bronx authenticity reads as metabolized industrial space; uptown pretense reads as chosen geometry
- **NPC's current situation** — active NPCs show work in progress; pressured NPCs have disorder at the edges, things that haven't been touched
- **Time-of-day lighting** — one of three states authored per NPC (not clock time — the NPC's rhythm):
  - Morning/workday: cool directional window light
  - Late afternoon: amber raking light
  - Night: single-source artificial, high chiaroscuro

**Animation:** Static at first-pass production. No parallax or ambient movement — background motion competes with the portrait's trust signal. Subtle ambient life flagged for a later pass pending draw-call budget review.

**Asset spec:**

| Field | Value |
|---|---|
| Canvas size | 1920 × 1080 px |
| Format | Lossy WebP, quality ≥ 90, RGB (no alpha required) |
| Color profile | sRGB |
| Naming | `env_[npc_id]_bg_[time_of_day].webp` |
| Focal zone | Centre-left quadrant — keep this area visually quieter; portrait composites here |

---

### Dialogue Panel Composition

**Layout proportions:**

| Zone | Vertical proportion | Content |
|---|---|---|
| Background fill | 100% | NPC environment asset (bottom layer) |
| Portrait slot | 55% height, left-anchored | NPC portrait, composited over background |
| Text field | **≥ 70% vertical height (hard constraint)** | Dialogue body text and choice list |
| Speaker label | Top 8% of text field | NPC name or "???" for unrevealed NPCs |

The text field overlaps the lower portion of the portrait — intentional. The character is *in* the conversation, not pinned beside it.

**Text panel visual:** Semi-transparent panel rendered as torn cardstock or matte paperboard with hand-drawn border and slight texture. Target 88% opacity — legible text, environment still reads as present. Border has 1–2 pixel weight variation at corners per art bible UI rules; never pixel-perfect.

**CanvasLayer stack:**
1. Background (`env_*`) — Z-index 0
2. Portrait (`char_*_portrait_*`) — Z-index 1
3. Text panel — Z-index 2

Portrait sits left-of-center, bottom-anchored to viewport edge, with ~15% horizontal bleed into the text field zone.

**Choice visual language:**

| State | Visual treatment |
|---|---|
| Available | Full opacity · marker indicator (small irregular dash/bracket) · hover triggers SFX |
| TL-locked | Not rendered — list reflows (identical to PEL; trust threshold not met) |
| PEL-locked | Not rendered — list reflows as if the choice was never authored |

**Typography:**

| Element | Min size | Weight |
|---|---|---|
| NPC speech body | 18px at 1080p | Regular |
| Speaker label | 14px | Bold or hand-lettered display |
| Available choice | 16px | Regular |

13px is the absolute accessibility floor — no element may go below it.

**Contrast requirements:** Body copy at full opacity: minimum 4.5:1 against panel background (WCAG AA). Measured against actual rendered panel texture, not a flat colour value.

---

### Audio: Music

| Parameter | Value | Notes |
|---|---|---|
| Duck target | −18 dB relative to full mix | Music remains as ambient texture; not silence |
| Duck fade-in | 400ms | Unnoticeable delay; intentional transition |
| Duck fade-out (restore) | 800ms | Asymmetric — the room opening up, not a switch |
| Duck trigger | On `EVALUATING` state entry | Precedes the conversation; signals the shift in register |
| Restore trigger | On `EXITING` state entry | Music returns slightly early — social pressure releasing |
| S3 sessions | Hold duck for full session duration | Flagged: a separate S3 tension layer is the audio designer's decision |

---

### Audio: SFX Events

| Trigger | State machine condition | Event ID | Character / tone |
|---|---|---|---|
| Session entry | `IDLE → EVALUATING` | `dlg_session_open` | A door not quite closing — cloth, ambient shift. Not a sting. |
| Opener text displays | First beat of `EVALUATING → NARRATING` | `dlg_opener_appear` | A single exhale of presence. Quieter than open. A pen on paper, or a nose breath. |
| Narration beat advance | Player click, `NARRATING → NARRATING` | `dlg_beat_advance` | A page turning in a quiet room. Neutral, consistent — do not vary across the session. |
| Choices appear | `NARRATING → AWAITING_CHOICE` | `dlg_choices_appear` | One frame of ambient cut — the room held its breath. Sub-100ms. |
| Choice hover (available) | Cursor enters available choice hit area | `dlg_choice_hover` | A pen hovering over a word. Small, dry, invitational. |
| Choice selected | `AWAITING_CHOICE → APPLYING_EFFECT` | `dlg_choice_select` | Committed. Pen marks the page — heavier than hover, lighter than a slam. |
| Trust shift up | `APPLYING_EFFECT` with `delta > 0` | `dlg_trust_gain` | Warmth entering a room. A single soft interval (minor third or major second). Interior information — not broadcast. |
| Trust shift down | `APPLYING_EFFECT` with `delta < 0` | `dlg_trust_loss` | A weight placed on a surface. Dissonant by a half-step from ambient music. Not a failure sound — "that cost something." |
| Session exit (normal) | `EXITING → IDLE`, non-S3 | `dlg_session_close` | The door closing properly. Nearly inaudible — music restoration is the primary signal. |
| S3 session open | `IDLE → EVALUATING`, session type = S3 | `dlg_s3_open` | Distinct from `dlg_session_open`. Slower, more deliberate. A chair pulling back. The sound carries that this session cannot be interrupted. |
| S3 outcome reveal | First narration beat of outcome block | `dlg_s3_outcome` | The moment after the verdict. A long single tone, room-pitched, 1.5–2s fading under narration. |

**SFX constraints:**
- All SFX peak at −6 dB LUFS; trust events at −12 dB LUFS (interior feel — not broadcast)
- `dlg_trust_gain` / `dlg_trust_loss` do not fire during S3
- `dlg_beat_advance` is consistent throughout — variation becomes noise, consistency becomes rhythm
- No SFX fires during `APPLYING_EFFECT`; trust event SFX plays on transition to `TRANSITIONING`

---

### Accessibility

- Minimum font size: 13px at 1080p — absolute floor, no exceptions
- Body copy: ≥ 4.5:1 contrast ratio against panel background (WCAG 2.1 AA)
- No information is conveyed by colour alone: available vs. gated choices is communicated by presence or absence (invisible choices leave no trace); trust shifts are communicated by SFX character, not colour
- Portrait state is communicated by painted pose and expression — no runtime colour overlays or tints
- No dialogue element flashes between 3Hz–50Hz. The 67ms portrait cross-fade is a single transition event — within spec. At 30fps fallback it extends to ~133ms — still acceptable

## UI Requirements

### Panel Structure

The dialogue panel is a single full-viewport scene. It is not a floating window, an overlay on gameplay, or a modal — when a session is active, the dialogue scene is the only active scene. No game-world interactivity persists behind it.

**Component hierarchy (top to bottom in node tree):**

```
DialogueScreen (CanvasLayer)
├── Background (TextureRect — fills viewport, Z-index 0)
├── PortraitA (TextureRect — left-anchored, Z-index 1, outgoing portrait)
├── PortraitB (TextureRect — left-anchored, Z-index 2, incoming portrait — alpha tween target)
├── DialoguePanel (PanelContainer — Z-index 3)
│   ├── SpeakerLabel (Label)
│   ├── BodyText (RichTextLabel — no scroll, auto-height)
│   └── ChoiceList (VBoxContainer)
│       └── ChoiceButton × N (Button — up to 4; only available choices instantiated)
└── ClickArea (full-panel Control — narration beat advance target)
```

The `ClickArea` is only active during `NARRATING` state — it catches any click/tap/confirm input to advance the beat. It is deactivated during `AWAITING_CHOICE` so choice buttons receive input normally.

---

### Layout Constraints

| Constraint | Value | Source |
|---|---|---|
| Text field minimum vertical height | ≥ 70% of viewport height | Design Rule 5 (prototype finding) |
| Maximum choices per beat | 4 | Authoring cap; enforced at session load with assert (debug). In release the cap is applied at render time, after lock filtering — see Edge Cases |
| Dialogue text | No scroll — text panel auto-expands upward if needed | Design Rule 5 |
| Choice list | No scroll — all choices must fit within the text field at minimum font sizes | Enforced by 4-choice cap |
| Portrait horizontal bleed into text field | ~15% of text field width | Visual/Audio Requirements |

If the `BodyText` node would overflow the text field at minimum font size, this is an authoring error — the beat's body text is too long. In debug: assert and log the beat ID. In release: truncate with an ellipsis and log the violation. The text field does not scroll.

---

### Choice Rendering Rules

Each choice is rendered as a `Button` node configured for the following states:

**Available choice:**
- Fully interactive — mouse click, touch tap, or gamepad confirm
- Marker indicator displayed as part of button label or as a sibling `TextureRect` left of the label
- Hover state: subtle highlight per art bible UI spec; `dlg_choice_hover` SFX fired on `mouse_entered`
- Focus state (gamepad/keyboard navigation): same visual as hover

**TL-locked choice:**
- Not instantiated — identical to PEL behavior. When `trust_stored < threshold` at beat render, no `ChoiceButton` node is created. `VBoxContainer` reflows naturally; no gap, redaction mark, or placeholder.

**PEL-locked choice:**
- Not instantiated — the `ChoiceButton` node is never created for this beat.
- `VBoxContainer` reflows naturally; no gap or placeholder.

---

### Input Handling

**Mouse / keyboard:**

| Action | State | Handler |
|---|---|---|
| Click anywhere on panel | `NARRATING` | Advance beat (via `ClickArea`) |
| Click available choice | `AWAITING_CHOICE` | Select choice → `APPLYING_EFFECT` |
| `ui_accept` (Enter/Space) | `NARRATING` | Advance beat |
| `ui_accept` | `AWAITING_CHOICE` | Confirm focused choice (if available) |
| `ui_up` / `ui_down` | `AWAITING_CHOICE` | Cycle focus through available choices only |

**Gamepad (full navigation — required):**

| Action | Input | State |
|---|---|---|
| Advance beat | A / Cross | `NARRATING` |
| Move choice focus | D-pad up/down | `AWAITING_CHOICE` |
| Select choice | A / Cross | `AWAITING_CHOICE`, choice focused |

Gamepad focus starts on the first available (non-disabled) choice when `AWAITING_CHOICE` is entered. D-pad navigation wraps — from last choice, down goes to first; from first, up goes to last. Disabled (TL-locked) choices are excluded from the focus cycle.

**Input lock:** All input is disabled during `APPLYING_EFFECT`. `PROCESS_MODE_DISABLED` blocks `_process` and `_physics_process` but does NOT block `_input` or `_gui_input` in Godot 4 — do not rely on it for input suppression. The correct approach: (a) overlay a full-viewport `Control` node with `mouse_filter = MOUSE_FILTER_STOP` during `APPLYING_EFFECT` and re-hide it on `TRANSITIONING`, or (b) check a state guard at the top of all `_input()` and `_gui_input()` handlers and return early when in `APPLYING_EFFECT`. Either approach prevents double-clicks from queuing a second choice selection.

---

### Narration Beat Advance

Narration beats advance on any of: mouse click, touch tap, `ui_accept`, or gamepad A/Cross. There is no auto-advance timer — the player controls pacing entirely. Text is displayed instantly when a beat loads (no text-reveal animation at first pass).

A text-reveal animation is a flagged future requirement — see Open Questions for the target direction (handwritten-scribble style, not typewriter). If implemented, it must: complete fully on any advance input (confirm shows full text before advancing the beat), and must not delay input availability.

---

### Screen Layout at Minimum Supported Resolution

The minimum supported resolution is 1280 × 720 (720p). At 720p, font sizes scale proportionally. The 13px floor applies at 1080p; the equivalent at 720p is approximately 9px rendered — verify legibility with the chosen typeface. If the font is not legible at 9px, raise the minimum supported resolution to 1080p or re-evaluate the font size floor.

---

### Accessibility — Input

- All dialogue interactions must be completable with mouse alone, keyboard alone, or gamepad alone — no mode requires two input devices simultaneously
- Focus indicators must be visible at all times during keyboard/gamepad navigation — never hidden or suppressed
- The `ClickArea` hit area covers the full text panel, not just the text content — players must not need to click precisely on text to advance
- No timed inputs anywhere in the dialogue system — the player always controls pacing

## Acceptance Criteria

### Sessions and State Persistence

1. Verify that initiating dialogue with an NPC whose session has not been started launches that session from its opener beat.
2. Verify that initiating dialogue with an NPC whose current session is complete but next session not yet unlocked displays the next entry from that NPC's `interstitial_lines` rotation (per NPC/Character System GDD Rule 1.5) and does not start any session. Verify the selected band's rotation index increments, and wraps to 0 after that band's last entry.
3. Verify that Session N+1 cannot be initiated until Session N has reached normal completion — with N incomplete, initiating dialogue presents N again.
4. Given a player who completes a session normally, confirm that the session result record (session ID, outcome, trust at exit, flags set) is accessible to the next session's opener evaluation.
5. Given a player who quits mid-session then reloads, confirm the session replays from its opener — no choices from the incomplete session are reflected, no flags are present, and trust is unchanged from pre-session value.
6. Verify that no NPC state changes are written to disk during a session — a save made mid-session reflects pre-session values on reload.
7. Confirm that completing a session that sets flags causes those flags to be present in the NPC's state dictionary on next dialogue initiation.
8. Given a session whose final beat has no choices and no next beat, confirm the system exits normally and writes the session result.
9. Given a choice effect containing `end_session: true`, confirm selecting it exits the session and writes the session result.

### Lock System (PEL and TL)

10. Given a beat with a PEL choice whose required flag is absent, confirm the choice is not rendered — no button, no placeholder, no gap. Remaining choices reflow.
11. Given a beat with a PEL choice whose required flag is present, confirm the choice renders as fully available.
12. Given a TL choice whose `trust_stored` does not meet its authored threshold, confirm the choice is not rendered — no button, no placeholder, no gap in the choice list (identical to PEL behavior).
13. Given the portrait is in `warm` state (was entered at `trust_effective ≥ 65`) and the next beat computes `trust_effective = 62`: confirm the portrait remains `warm` (62 ≥ `WARM_MAINTAIN` = 60).
14. Given the portrait is in `warm` state and the next beat computes `trust_effective = 58`: confirm the portrait reverts to `neutral` (58 < `WARM_MAINTAIN` = 60).
15. Given the portrait is in `cold` state (was entered at `trust_effective ≤ 25`) and the next beat computes `trust_effective = 28`: confirm the portrait remains `cold` (28 ≤ `COLD_MAINTAIN` = 30).
16. Given the portrait is in `cold` state and the next beat computes `trust_effective = 32`: confirm the portrait reverts to `neutral` (32 > `COLD_MAINTAIN` = 30).
17. Given a TL choice whose `trust_stored` exactly equals its authored threshold (e.g., stored = 60, threshold = 60), confirm the choice is rendered as fully available (gate evaluation is `≥`, inclusive).
18. Given a beat with both a PEL-locked choice and a TL-locked choice (both conditions unmet), confirm neither is rendered — only available choices appear in the list, with no gaps or placeholders.
19. Given a TL choice whose `trust_stored` meets the threshold, confirm it renders at full opacity with the marker indicator and is selectable.
20. Given a beat where TL and PEL conditions together leave no available choices, confirm the authoring-error handling fires (Rule 2.4) — not a silent empty beat.

### Trust and npc_consistency

21. Verify trust initialises to the NPC's authored baseline, clamped to [0, 100].
22. Given a choice with positive `trust_delta`, selecting it increases trust by exactly that delta, clamped to 100 max. (Verify at trust=95, delta=+10 → trust=100.)
23. Given a choice with negative `trust_delta`, selecting it decreases trust by that magnitude, clamped to 0 min. (Verify at trust=5, delta=−10 → trust=0.)
24. Verify NPC trust is never displayed as a number anywhere in the dialogue UI.
25. Verify trust does not change between sessions without a choice being made.
26. Given a choice with multiple effect deltas summing outside [−20, +20], confirm the composed delta is clamped before being applied. (+15 + +10 → net delta = +20, not +25.)
27. Given `npc_consistency = 100`, confirm `trust_noise = 0` and `trust_effective` equals `trust_stored` exactly.
28. Given `npc_consistency = 10`, confirm `trust_noise = 9` and `trust_effective` is `trust_stored` offset by rand in [−9, +9], clamped to [0, 100].
29. Confirm `trust_effective` does not change between beats within a session — TL gate states do not flicker mid-session.
30. Confirm `trust_stored` (not `trust_effective`) is used for trust gate evaluation (Formula 3). Verify both directions: `trust_stored` below threshold but `trust_effective` above → choice invisible; `trust_stored` above threshold but `trust_effective` below → choice visible and selectable. Confirm `trust_effective` is used only for portrait state (warm/cold thresholds).

### NPC Opener Adaptation

31. Given a net-positive prior session result (trust above baseline at exit), confirm the opener displayed matches the authored net-positive opener.
32. Given a net-negative or unresolved prior session result, confirm the opener matches the net-negative opener.
33. Verify no opener text in the game contains "You came back." or any functional equivalent — a verbatim greeting that communicates only that the player has returned with no reference to the prior session's events.
34. Given multiple opener conditions simultaneously true, confirm the first matching condition in authoring order is used.
35. Given no matching opener conditions, confirm the default (no-condition) opener is displayed.
36. Confirm the opener beat is non-skippable — advance input does not dismiss it before full text is displayed.
37. Confirm opener condition `prior_trust_gte` uses trust recorded at prior session exit, not current `trust_stored` or `trust_effective`.

### S3 Resolution

38. Verify an S3 session presents no choice buttons — body text only, no choice list rendered.
39. Given an S3 session with a satisfied first-ranked outcome, confirm that outcome's narration beats play.
40. Given an S3 session where the first-ranked outcome fails but the second satisfies, confirm the second plays and the first does not.
41. Given an S3 session where no ranked outcome satisfies, confirm the fallback outcome plays.
42. Confirm the fallback outcome always exits the session cleanly with narration beats — no blank screen or hang.
43. Verify `dlg_trust_gain` and `dlg_trust_loss` do not fire at any point during an S3 session.
44. Verify trust is not modified during an S3 session — trust at exit matches trust at entry.
45. Confirm S3 outcome plays as sequential beats in the standard panel, in NPC voice, with no stats overlay, no numeric summary, and no breakdown text.
46. Confirm the portrait state is evaluated once at S3 session entry and does not change for the session duration.

### UI and Input

47. Verify the text panel occupies ≥ 70% of viewport vertical height at 1920×1080.
48. Verify the text panel occupies ≥ 70% of viewport vertical height at 1280×720.
49. Verify the dialogue text panel has no scrollbar and does not scroll — all body text for a single beat is simultaneously visible.
50. Confirm a beat with 4 choices renders all 4 within the text panel without scrolling or overflow.
51. Given a debug build with a beat authored with 5+ choices, confirm the game asserts, crashes, and logs the beat ID.
52. Given a release build with a beat authored with 5+ choices, confirm the game does not crash, renders at most 4 choices (the first 4 available in authoring order), and writes a violation to the log with the beat ID.
53. Confirm all dialogue interactions can be completed with mouse input alone.
54. Confirm all dialogue interactions can be completed with keyboard alone.
55. Confirm all dialogue interactions can be completed with gamepad alone.
56. Given `AWAITING_CHOICE` with gamepad, confirm initial focus lands on the first available choice (not a locked choice).
57. Given multiple available choices and a gamepad, confirm D-pad down from the last choice wraps to the first.
58. Given multiple available choices and a gamepad, confirm D-pad up from the first choice wraps to the last.
59. During `APPLYING_EFFECT`, confirm mouse clicks, keyboard, and gamepad inputs produce no state transition.
60. Confirm no dialogue interaction has a time limit — beat and choice displays persist indefinitely without auto-advancing.
61. Confirm keyboard focus indicators are visible at all times during keyboard/gamepad navigation.
62. Confirm the full text panel area is a valid click target for advancing narration beats.
63. Given `NARRATING` state, confirm `ui_accept` (Enter/Space) advances the beat.
64. Given `AWAITING_CHOICE` with a choice focused, confirm `ui_accept` selects that choice.

### Visual

65. Given `trust_effective >= 65` at session start (portrait previously `neutral`), confirm the portrait enters `warm` state.
66. Given `trust_effective <= 25` at session start (portrait previously `neutral`), confirm the portrait enters `cold` state.
67. Given the `guarded` portrait state: confirm no beat in the current test suite triggers it — its activation condition is undefined pending redesign (see Open Questions). This AC is a placeholder and will be replaced when the guarded trigger is specified.
68. Given a portrait in `warm` state receiving three consecutive beats with `trust_effective` values of 61, 63, 62: confirm the portrait remains `warm` across all three beats (all ≥ `WARM_MAINTAIN` = 60).
69. Given `trust_effective` between 31–64 with portrait previously in `neutral`, confirm the portrait displays `neutral`.
70. Confirm portrait state is evaluated at beat load and does not change while the beat's text is displaying.
71. Given a portrait state change between two consecutive beats, confirm the transition is a linear cross-fade completing in ~67ms.
72. Confirm a PEL choice leaves no gap, placeholder, or blank space — remaining choices are contiguous.
73. Confirm available choices display the marker indicator (not a redaction mark, padlock, or X).
74. Confirm TL-locked choices leave no redaction mark, padlock, placeholder, or gap — they are invisible and the list reflows as if they were never authored.
75. Confirm the portrait is left-anchored with its bottom edge at the viewport edge and ~15% horizontal overlap into the text panel zone.

### Audio

76. Confirm music volume audibly decreases at session entry.
77. Confirm music volume audibly restores after session exit.
78. Confirm the music duck fade-in takes ~400ms — the decrease is gradual, not instantaneous.
79. Confirm the music restore fade-out takes ~800ms — noticeably slower than the duck.
80. Confirm `dlg_session_open` fires on session entry (`IDLE → EVALUATING`).
81. Confirm `dlg_opener_appear` fires when opener beat text first displays.
82. Confirm `dlg_beat_advance` fires each time a narration beat is advanced.
83. Confirm `dlg_choices_appear` fires when a choice beat loads and the choice list becomes visible.
84. Confirm `dlg_choice_hover` fires when the mouse enters an available choice's hit area.
85. Confirm `dlg_choice_hover` does not fire in the area where a TL-locked or PEL-locked choice would have been — since invisible choices have no hit area, no hover event can occur at their position.
86. Confirm `dlg_choice_select` fires when an available choice is selected.
87. Confirm no `dlg_choice_locked_attempt` SFX exists or fires — this event was removed when TL choices became invisible (Rule 2.3). Verify the event ID is absent from the audio event registry.
88. Confirm `dlg_trust_gain` fires after a positive-delta choice, during transition to `TRANSITIONING` (not during `APPLYING_EFFECT`).
89. Confirm `dlg_trust_loss` fires after a negative-delta choice, during transition to `TRANSITIONING`.
90. Confirm a zero-delta choice triggers neither `dlg_trust_gain` nor `dlg_trust_loss`. For multi-effect choices that compose to zero (e.g., `delta_a = +10`, `delta_b = -10`, composed = 0), confirm the same — the composed delta is evaluated, not each individual effect.
91. Confirm `dlg_session_close` fires on normal session exit (non-S3).
92. Confirm `dlg_s3_open` fires on S3 session entry and is audibly distinct from `dlg_session_open`.
93. Confirm `dlg_s3_outcome` fires at the first narration beat of the S3 outcome block.
94. Confirm `dlg_trust_gain` and `dlg_trust_loss` do not play at any point during an S3 session.
95. Confirm no SFX event fires during `APPLYING_EFFECT` state.

### Authoring Error Handling

96. Given a debug build with a beat having no available choices, confirm the game asserts, crashes, and logs the beat ID.
97. Given a release build with a beat having no available choices, confirm the game does not crash — narration text displays, auto-advances after 3 seconds, session exits cleanly.
98. Given a release build with a beat having no available choices, confirm a violation is written to the game log with the beat ID.
99. Given a debug build with an S3 session having no fallback outcome, confirm the game asserts, crashes, and logs the session ID.
100. Given a release build with an S3 session having no fallback outcome, confirm the game does not crash — a hardcoded error outcome displays and the session exits cleanly.
101. Given a release build with an S3 session having no fallback outcome, confirm a violation is written to the log with the session ID.
102. Given a `trust_delta` of +25 authored on a choice, confirm it is clamped to +20 at load time and does not produce a +25 trust change on selection.
103. Given a `trust_delta` of −25 authored on a choice, confirm it is clamped to −20 at load time.
104. Given any `trust_delta` outside [−20, +20] in a data file, confirm a warning is emitted at load time identifying the choice and authored value.

## Open Questions

**1. Dialogue plugin / implementation approach (→ ADR required before implementation)**
The GDD is deliberately engine-agnostic. nathanhoad's Dialogue Manager is the preferred plugin for Godot 4.6 based on feature alignment (resource-based sessions, condition system, signal architecture). Decision must be formalised in an ADR before implementation begins. The ADR must address whether the plugin's data model maps cleanly to `DialogueSession` / `DialogueMemory` as specified, or whether a custom implementation is warranted.

**2. Reputation system baseline offset — RESOLVED 2026-10-22**
Formula 1 noted the Reputation system might offset `npc_baseline_trust` at init. Resolved: no offset. The Reputation GDD derives reputation from `trust_stored`, so a reputation-driven trust offset would feed back on itself. Formula 1 stands as written.

**3. S3 portrait fifth state (→ review after first resolution beats are authored)**
Visual/Audio Requirements flags a possible fifth portrait state (`resigned`, `relieved`, or equivalent) for S3 resolution sessions. Whether this is needed depends on whether the held entry-state portrait reads correctly across all authored S3 outcomes. Review after Marcus's resolution beats are drafted.

**4. Text-reveal animation style (→ design decision, affects V/A + UI + narrative tone)**
The game's domain is visual art, not writing — a typewriter effect would be a domain mismatch. The target direction is a handwritten-scribble reveal: text appearing as if quickly sketched in ink, in the protagonist's hand — artist's marginalia rather than typed copy. Questions to resolve before implementation:
- Is the scribble-reveal applied to all beats, or only specific types (protagonist interior monologue vs. NPC speech)?
- Is the protagonist's voice physically distinct from NPC speech — e.g., protagonist choices shown in scribble-hand, NPC speech shown as clean type?
- What does "confirm to skip" feel like for a scribble animation — does the ink stop mid-word, or does it complete instantly?
- Technical path: shader-based ink-fill effect on `RichTextLabel` texture, or frame-by-frame sprite? The shader approach is more flexible but requires godot-shader-specialist review.

**5. Background ambient life (→ deferred to a later visual pass)**
Static backgrounds are specified for first-pass production. Subtle ambient animation (curtain edge, window light flicker) is acceptable in a later pass if the draw-call budget allows. Requires technical-artist review before any ambient life is added — must confirm it runs within the 1000 draw-call budget and that motion is confined to the far background layer only.

**6. World-state flag audit process (→ define before Act 2 authoring begins)**
The `world_state` dictionary has no runtime size limit. Flag namespace collisions are prevented by naming convention only. Before Act 2 authoring begins, a flag audit process must be defined: who owns the master flag list, how new flags are registered, and what tooling exists to detect namespace collisions at load time. This is a production and tooling concern, not a system design concern — flagged here to ensure it is addressed before the flag count becomes unmanageable.

**7. `guarded` portrait trigger redesign (→ required before portrait art is commissioned)**
The prior `guarded` trigger — "any TL-locked choice is visible in the current beat" — was removed when TL choices became invisible (Rule 2.3). A replacement trigger must be designed before `guarded` portrait art is commissioned. Options to evaluate: (a) `guarded` fires when the player is in a beat with choices that have authored trust thresholds exceeding `trust_stored` (even though those choices are invisible — the NPC senses the player's want without the player showing it); (b) `guarded` fires based on a session-level authored flag ("this session is high-stakes"); (c) `guarded` is removed entirely — only three portrait states needed. Decision impacts portrait art scope; must be resolved before the art director commissions `char_*_portrait_guarded.webp` assets.

**8. Save-scumming trust_effective re-roll (→ explicit design decision, Pillar 4)**
The Dialogue System writes session state on exit, not entry. A player can save before initiating a session and reload to re-roll `trust_effective` (and therefore which portrait state they see and which choices are visible, since portrait uses trust_effective). Per Pillar 4 (Flow Over Friction), this is intentionally permitted — preventing it would require writing a "session-in-progress" flag on entry, adding complexity for a behavior that is not harmful to the intended experience. This decision is documented here so implementers do not add a guard against it without deliberate design intent.
