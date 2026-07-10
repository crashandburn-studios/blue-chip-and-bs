# Reputation System

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-07-10
> **Implements Pillar**: Pillar 2 (The Loft Tells Your Story), Pillar 4 (Flow Over Friction)

## Overview

The Reputation System maintains a single hidden composite score representing how the underground art scene collectively regards the player — their taste, their character, and how they treat the people in it. The score itself is never shown as a number, a bar, or any UI element; it exists purely as an internal value that shapes how NPCs greet the player, how eagerly people attend the player's shows, and what kind of opportunities and complications surface as acts progress. Other systems write to it — most centrally Show Outcome, which reports a delta after every hosted show reflecting that show's quality and reception — and this system owns how those contributions accumulate, decay, and interact with per-character opinion weight (sourced from NPC/Character). The Reputation System does not generate content or dialogue itself; it is the accountant behind the curtain, and its entire design mandate is to stay invisible while still being felt: responsive enough that players sense the shift, never legible enough to be gamed or min-maxed like a stat.

Because the score is invisible, what the player actually experiences is trust or wariness in a stranger's eyes before a word is spoken — the game concept's core fantasy of being the insider who reads a room before anyone else does, playing out through reputation-inflected NPC behavior rather than a status bar.

## Player Fantasy

At the felt layer, Reputation is the invisible temperature of a room. The player fantasy is not "I am optimizing a stat" — it's "people are talking about me, and I can tell." A dealer who once brushed the player off starts leaning in. A collector's assistant name-drops the player's last show before they've even said hello. A rival's polite congratulations carry an edge that wasn't there in Act 1. None of this is announced with a number; it is read the way real social standing is read — in tone, in who approaches first, in what gets said and what gets left unsaid. This is Pillar 2 in direct action: consequences only, never an optimization puzzle to solve.

Beneath that felt layer sits pure infrastructure: a single accumulating value the player never sees, touches, or directly manipulates. The player cannot "spend" reputation, check a menu for their current standing, or min-max toward a target number — the system's entire job is to make itself disappear into character behavior. This split matters for tone as much as for design: reputation swings should feel like the natural weather of a scene that's paying attention to the player, never like a meter ticking up or down in response to inputs. Consistent with Pillar 4 (Flow Over Friction), a reputation dip is never a fail state or a locked door — it's a complication that changes what NPCs say and how a show plays out, not a wall the player hits.

## Detailed Design

### Core Rules

1. Reputation is a single integer score, range 0–100 inclusive, initialized to 50 on new game.
2. The sole write entry point is `add_reputation_delta(source: String, amount: int)`. For MVP, the only caller is `ShowOutcomeManager`, which calls this once per resolved show with `source = "show_outcome"`.
3. Every delta is applied by clamped addition: `score = clamp(score + amount, 0, 100)`.
4. If the raw result would fall below 0, the score floors at 0 **and** `SceneActManager.set_flag("reputation.burned_bridges", true)` is called (idempotent — no effect if already true). This flag is never cleared automatically; it persists for the rest of the playthrough as a permanent narrative marker.
5. No decay. The score changes only through explicit `add_reputation_delta` calls — it persists unmodified across acts, scenes, and save/load.
6. Every delta is appended to an in-memory history log: `{act: int, source: String, amount: int, resulting_score: int}`, tagged with `SceneActManager.current_act` at the moment the delta is applied. Append-only; never pruned in MVP.
7. Reads happen exclusively through `get_reputation_tier() -> StringName`, mapping the current score to one of three named tiers via fixed thresholds (see Tuning Knobs). No method exposes the raw integer score to any other system — only this system's own internals and its serializer touch the raw value.
8. `reputation_contribution_weight` on `CharacterDefinition` (NPC/Character System) is authored data reserved for Vertical Slice+ systems (Social Events, Art Critics, Rival Curator) that will call `add_reputation_delta` with per-NPC-weighted amounts once those systems are designed. The Reputation System does not read or apply this field in MVP — it is a forward-compatible hook only, not dead scope.

### States and Transitions

This system has no state machine. Reputation is a single persistent value with atomic read/write operations, not a multi-step process with intermediate states — contrast with Dialogue or Show Outcome, which model a session/night as a sequence of explicit states.

### Interactions with Other Systems

| System | Direction | Interface |
|---|---|---|
| Show Outcome | Writes to Reputation | `add_reputation_delta("show_outcome", delta: int)` after every show resolution (already implemented in Show Outcome's SO-F2 formula, calling this locked interface) |
| NPC/Character | Data source (not a runtime call) | `reputation_contribution_weight` authored per character; reserved, unused by this system in MVP |
| Scene/Act | Read | `current_act: int` — tags each history log entry; `set_flag()` called on floor-out |
| Save/Load | Serializer | Registers `"reputation"` key; persists `score: int` and `history: Array[Dictionary]` |

**Note**: `get_reputation_tier()` has no MVP consumer — none of its intended downstream systems (Social Events, Art Critics, Rival Curator) exist yet. This mirrors the systems-index's explicit ordering decision: Reputation is designed and its read interface locked *before* those systems, so they can be built against a stable contract later without a Reputation redesign.

## Formulas

### Formula R-F1 — Delta Application

The delta application formula is defined as:

`new_score = clamp(score + amount, 0, 100)`

**Variables:**
| Variable | Type | Range | Description |
|---|---|---|---|
| `score` | int | 0–100 | Current reputation score before this delta |
| `amount` | int | ≈ −31 to +28 (MVP: −25 to +28) | Delta from `add_reputation_delta`, sourced from Show Outcome's SO-F2 |

**Output Range:** 0–100 (hard clamped both directions)
**Example:** `score=50, amount=+12` (a decent-but-unremarkable show) → `new_score=62`

### Formula R-F2 — Tier Classification

The tier classification formula is defined as:

`tier = classify_tier(score)`

| Tier | Score Range | Narrative Meaning |
|---|---|---|
| `UNKNOWN` | 0–59 | Starting state (50 lands here) — a nobody to the scene |
| `RESPECTED` | 60–89 | Established; people know the name |
| `RENOWNED` | 90–100 | Late-game aspirational peak |

**Rationale for the 60/90 split** (not evenly spaced): with a max single-show delta of +28, an even 3-way split would let a score near the Unknown ceiling jump straight to Renowned in one show, skipping Respected entirely — a spike instead of an arc. Widening Respected to a 30-point band (wider than any single delta) guarantees no tier can be skipped in one show from anywhere in Unknown. Reaching Renowned realistically takes 3–5 genuinely good shows across acts 3–5, consistent with "not reachable by act 2."

**Output Range:** One of the 3 named `StringName` values, returned by `get_reputation_tier()`

## Edge Cases

- **If a delta would push the score below 0**: score floors at 0, and `SceneActManager.set_flag("reputation.burned_bridges", true)` fires (idempotent). The flag is permanent for the rest of the playthrough.
- **If a delta would push the score above 100**: score ceilings at 100. No additional flag is set — there is no "peak reputation" narrative marker in MVP; the Renowned tier (R-F2) already carries that weight.
- **If `add_reputation_delta` is called with `amount = 0`**: the delta is still applied (no-op on score) and still appended to the history log. Zero-delta entries are valid audit records, not filtered out.
- **If `add_reputation_delta` is called with an unrecognized `source` string**: no validation or whitelist is enforced in MVP. `source` is a free-form label for the history log only — any caller may use any string. This is a deliberate MVP simplification, not an oversight; tightening this to an enum is a candidate improvement once more write-sources exist (Social Events, Art Critics, Rival Curator).
- **If save data is loaded with a `score` value outside 0–100** (corrupted save, manual edit, or future format drift): the deserializer clamps defensively to `[0, 100]` on load rather than trusting the stored value, matching the defensive-casting pattern established in Location/Navigation's save restore (ADR-0006).
- **If save data is loaded with the `"reputation"` serializer payload entirely missing** (e.g. a save file created before this system existed): the score initializes to 50 (same as new game) and the history log starts empty, rather than erroring.

## Dependencies

**Depends on:**
| System | Hard/Soft | Interface |
|---|---|---|
| Scene/Act | Hard | Reads `current_act` (history tagging); calls `set_flag("reputation.burned_bridges", true)` on floor-out |
| Save/Load | Hard | Registers `"reputation"` serializer key |
| NPC/Character | Soft, forward-looking only | `reputation_contribution_weight` field exists there for future consumption — no MVP-time API calls from this system to NPC/Character. Listed in systems-index in anticipation of Vertical Slice+ work (Social Events, Art Critics, Rival Curator), not because MVP Reputation logic calls it. |

**Depended on by:**
| System | Status | Interface |
|---|---|---|
| Show Outcome | Approved, MVP | `add_reputation_delta("show_outcome", delta: int)` |
| Social Events | Not Started | Future writer — will call `add_reputation_delta` with per-NPC weighting once designed |
| Art Critics | Not Started | Future reader — `get_reputation_tier()` will likely feed critic evaluation |
| Rival Curator | Not Started | Future reader — competing reputation standing |

## Tuning Knobs

| Knob | Default | Safe Range | Notes |
|---|---|---|---|
| `STARTING_SCORE` | `50` | `30–70` | Player's reputation at new-game start. Must stay comfortably inside the `UNKNOWN` band — setting it near or above `TIER_RESPECTED_MIN` would undercut the "start as a nobody" fantasy. |
| `TIER_RESPECTED_MIN` | `60` | `55–70` | Score at which `UNKNOWN → RESPECTED` fires. Must remain a deliberate margin above `STARTING_SCORE`, or a single early great show could vault the player past Unknown entirely (still fine narratively, but should be an intentional choice, not an accident of tuning drift). |
| `TIER_RENOWNED_MIN` | `90` | `80–95` | Score at which `RESPECTED → RENOWNED` fires. Lowering this makes Renowned reachable earlier/easier; raising it makes it a rarer late-game state. |

**Interaction note**: `TIER_RESPECTED_MIN` and `TIER_RENOWNED_MIN` together must satisfy `TIER_RENOWNED_MIN − TIER_RESPECTED_MIN ≥ max_single_show_delta` (currently 28–31) to preserve the no-tier-skip guarantee from R-F2. Changing either knob without checking this inequality against Show Outcome's current delta range risks reintroducing the tier-skip spike identified during formula design.

Score bounds (`0`–`100`) and the tier count (3) are structural, not tuning knobs — changing them is a design change requiring GDD revision, not a balance pass.

## Visual/Audio Requirements

None, by design. Pillar 2 explicitly forbids any visible numeric score, meter, or UI element for reputation — it must surface only through NPC dialogue and behavior, which are the Dialogue and Show Outcome systems' concern, not this system's. This system produces no visual or audio output of its own.

## UI Requirements

None, by design. See Visual/Audio Requirements above — the same Pillar 2 constraint applies.

## Acceptance Criteria

1. **GIVEN** a new game session, **WHEN** the Reputation system initializes, **THEN** `score == 50`.
2. **GIVEN** any external system, **WHEN** it attempts to modify reputation, **THEN** `add_reputation_delta(source, amount)` is the only public method that mutates `score` — verified by code-review checklist (API surface inspection), not a runtime assertion.
3. **GIVEN** `score = 70`, **WHEN** `add_reputation_delta("show_outcome", 40)` is called, **THEN** `score == 100` (clamped, not 110).
4. **GIVEN** `score = 10`, **WHEN** `add_reputation_delta("show_outcome", -25)` is called, **THEN** `score == 0` AND `SceneActManager.get_flag("reputation.burned_bridges") == true`.
5. **GIVEN** `burned_bridges` already `true`, **WHEN** a second floor-out delta occurs, **THEN** the flag remains `true` with no duplicate event or error (idempotency).
6. **GIVEN** `score = 65` with no deltas applied, **WHEN** the player advances across two acts and a save/load cycle, **THEN** `score` is unchanged at 65.
7. **GIVEN** any delta call, **WHEN** it resolves, **THEN** exactly one entry `{act, source, amount, resulting_score}` is appended to history, tagged with `current_act` at call time, and no prior entries are removed.
8. **GIVEN** any external system, **WHEN** it queries reputation, **THEN** only `get_reputation_tier() -> StringName` is callable — no method returns the raw int (code-review checklist item, not a runtime test).
9. **R-F1**: **GIVEN** `score = 55`, **WHEN** `add_reputation_delta("show_outcome", -60)` is called, **THEN** `score == 0` (not negative).
10. **R-F2 (anti-tier-skip)**: **GIVEN** Show Outcome's maximum single-show delta is bounded at **+28** (SO-F2's stated maximum — cited explicitly here as a cross-system assumption this guarantee depends on), **WHEN** any single `add_reputation_delta` call from Show Outcome is applied from a score anywhere in `UNKNOWN` (0–59), **THEN** the resulting score is always < `TIER_RENOWNED_MIN` (90) — i.e., the tier transitions to at most `RESPECTED`, never skips straight to `RENOWNED`.
11. **GIVEN** `score = 0`, `burned_bridges = false`, **WHEN** a delta drives score below 0, **THEN** the flag flips to `true` exactly once and is logged.
12. **GIVEN** `score = 95`, **WHEN** a delta drives score above 100, **THEN** `score == 100` and no ceiling flag/event fires.
13. **GIVEN** `score = 50`, **WHEN** `add_reputation_delta("show_outcome", 0)` is called, **THEN** `score == 50` and a history entry with `amount: 0` is appended.
14. **GIVEN** `score = 50`, **WHEN** `add_reputation_delta("debug_console", 5)` is called, **THEN** the call succeeds with no validation error and is logged with `source: "debug_console"`.
15. **GIVEN** a save file with `score = 150`, **WHEN** loaded, **THEN** `score == 100` post-load (clamped, not rejected).
16. **GIVEN** a save file with no `"reputation"` key, **WHEN** loaded, **THEN** `score == 50` and history is empty.

**Testability note**: AC-2 and AC-8 are code-review checklist items (API surface inspection), not runtime assertions — flagged explicitly so they aren't mistaken for automatable unit tests. AC-7 requires `SceneActManager` and history-log storage to be available in a test harness without a full engine boot, consistent with this project's dependency-injection testability standard.

## Open Questions

- **OQ-REP-1**: The game concept names this system's central tuning risk explicitly — "must feel responsive without being gameable or opaque" (and separately: "Can the reputation system be communicated clearly through dialogue alone without a visible UI element? Answer with prototype.") This GDD defines the data layer and formulas, but the actual *feel* — whether tier transitions read clearly through NPC dialogue — is unvalidated until dialogue content actually branches on `get_reputation_tier()`. Recommend testing this in the Vertical Slice, not assuming it from the formulas alone.
- **OQ-REP-2**: `reputation_contribution_weight` (NPC/Character) is authored but unused in MVP (Core Rule 8). Whichever future GDD wires it up (Social Events, Art Critics, or Rival Curator) will need to define how per-NPC weight translates into an actual delta amount — that formula work belongs to that system's GDD, not this one, but is flagged here so it isn't forgotten.
- **OQ-REP-3**: No MVP dialogue content currently reads `get_reputation_tier()` at all — Show Outcome writes to Reputation, but nothing reads it back yet. Worth a scoping decision at Vertical Slice planning time: does even a handful of reputation-gated dialogue lines belong in MVP to prove the write side isn't dead code, or is "write-only, read later" an acceptable MVP shape?
