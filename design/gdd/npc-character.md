# NPC / Character System

> **Status**: Review Pending
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-04-24
> **Implements Pillar**: Pillar 1 — Everyone Has an Angle / Pillar 3 — Comedy as Skin, Heart as Core

## Overview

The NPC / Character System is the game's character registry — the authoritative catalog of every named person in the world of *Blue Chip and Bullsh\*t*. It defines who exists, what kind of person they are, where they can be found, and what persistent non-dialogue state follows them through the playthrough. Every other system that refers to a named character — the Dialogue System negotiating with an artist, the Artwork System linking a piece to its maker, the Reputation System tracking whose opinion matters — does so by looking up a character record from this catalog.

The system owns the permanent, authored half of a character: identity, role in the scene, availability windows, authored starting attributes (baseline trust, consistency, portrait and background asset references), and the typed fields that downstream systems read without owning. It does not own the dynamic half — trust values, flags, and session results belong to the Dialogue System's `DialogueMemory`, which lives alongside this catalog but is managed separately. The split is intentional: character identity is design-time data; relationship state is runtime data accumulated through play.

For the player, this system is invisible as infrastructure and visible as everything. Every conversation with Marco, every artwork linked to its artist, every loft visit that changes tone when a specific character is in the room — these are the system working. The cast is the game. The character registry is what makes the cast coherent.

## Player Fantasy

**The system is invisible. The characters are everything.**

The scene existed before you walked into it. This is the foundational design fact behind the NPC / Character System — and it is the structural guarantee that makes the game's core fantasy possible. The player's fantasy is being the insider who sees it coming before anyone else. But that fantasy only has teeth if there is a *scene* that is genuinely moving on its own — a world whose people have their own Tuesdays, their own arguments at 2am, their own buyers they're talking to that you don't know about.

**The anchor moment**: It's Tuesday night. You stop by the diner on Avenue B. Marco's in the back booth, same as every Tuesday, arguing with a guy you've never seen about whether Schnabel sold out. Marco clocks you, doesn't wave, goes back to his argument. Later you find out the guy was a buyer from Zurich with forty grand to spend. You weren't invited. You weren't excluded either — you just weren't on Marco's radar tonight. That's the world working. The scene has its own weather, and you're *in* it, not above it.

**What the player should feel:**
- *When a character is unavailable*: the sense that they have a life that isn't about you. Not frustration — recognition.
- *When a character reacts to your choices*: that their reaction comes from who they already are, not from what you triggered. The character was already that person; your choice revealed it.
- *When a character changes across sessions*: earned intimacy. You know where the shift came from because you were there when it started.

**What the player should NOT feel:**
- That characters are quest-dispensers who activate when approached and go dormant when left.
- That trust values are the point. (They are not the point. They are the mechanism. The point is Marco.)
- That "building a relationship" is a task in a list.

**Negative space test**: If the character registry is designed poorly — if characters only exist when the player is with them, if every person in the scene is defined only by their relationship to the player — the "insider who sees it coming" fantasy collapses. Seeing it first means nothing if the scene isn't moving on its own. The character registry is the system that makes the scene real. Its quality is never visible to the player. Its failure always is.

## Detailed Design

### Core Rules

**1. Character Catalog**

1.1 Every named person in the game world exists as a `CharacterDefinition` in the character catalog — a hand-authored JSON collection loaded at game start. No character is procedurally generated. The catalog is loaded once at `_ready()` and is immutable for the duration of a playthrough.

1.2 The catalog is indexed by `npc_id` (String, snake_case). `npc_id` is the canonical cross-system identifier. Every system that refers to a named character uses this key. `npc_id` values must be unique across the entire catalog. Duplicate `npc_id` at load time: assert in debug, log and discard the second definition in release.

1.3 Content files are stored at `assets/data/characters/[npc_id].json`, matching the pattern established by the Dialogue System (session files) and Artwork System (artwork definitions).

---

**2. CharacterDefinition Schema**

Fields are grouped by function. All fields are permanent authored data — no field in the catalog changes at runtime except where Rule 7 (departure) explicitly permits.

**Layer A — Identity and Voice** *(read by all systems; authoring documentation fields are writer-facing only)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `npc_id` | String | Unique, snake_case | Canonical cross-system identifier. Example: `"marco_ruiz"` |
| `display_name` | String | 1–40 chars | Name shown in dialogue speaker label and UI |
| `role` | String (enum) | See Rule 3 | Primary scene role — one value per character |
| `tags` | String[] | 0–N entries | Secondary narrative function tags — see Rule 3 |
| `angle` | String | Required; 1–3 sentences | Character's core want and the behavioral expression of that want. **This field is mandatory.** A character without a completed `angle` is not a complete character and cannot be implemented. The angle must answer: what does this person want, and how does that want shape every scene they're in? |
| `arc_spine` | String | Authoring doc; not read by systems | Designed arc trajectory — where this character is supposed to go across the full game. One to three sentences. For writer reference only. |
| `voice_notes` | String | Authoring doc; not read by systems | Speaking style, vocabulary, cadence. Three to five sentences. Prevents voice drift across writers and acts. |
| `interstitial_line` | String | 1–120 chars; required | The static authored line shown when the player initiates dialogue but no session is currently unlocked (Dialogue System Rule 1.5). Required — no system fallback for a missing interstitial line. |
| `voice_texture` | String | Authoring doc; not read by systems | 1–3 sentences describing the sonic character of this NPC's presence — not voice-acting direction (the game has no voice acting). Audio director's brief for ambient palette design and per-character trust SFX tuning. Example: *"Interior. The sound of someone who does not raise his voice because he does not need to. The palette is warm but not welcoming."* |

**Layer B — Authored Attributes** *(read by Dialogue System to initialize runtime state)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `trust_baseline` | int | 0–100 | Starting trust value on first encounter. Dialogue System Formula 1 initializes `DialogueMemory.trust_stored` from this value. After initialization, this field is never consulted for trust again — the runtime value is owned by `DialogueMemory`. |
| `npc_consistency` | int | 10–100 | Authored per character. Read by Dialogue System Formula 6 to compute trust noise each session: `trust_noise = (100 - npc_consistency) / 10`. High = predictable, sharp social memory. Low = mood-driven, noisy trust gates. |
| `background_time_of_day` | String (enum) | `morning` / `afternoon` / `night` | Authored per character personality — the character's rhythm, not a clock. Marco is `night`. A Chelsea dealer is `afternoon`. This determines which background asset is loaded for this character's dialogue scene. Not a runtime state — this is who the character is. |

**Layer C — Asset References** *(read by Dialogue System and UI System)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `portrait_asset_root` | String | Asset path prefix | Root path for portrait assets. System constructs: `{portrait_asset_root}_{state}.webp` where state ∈ {`neutral`, `warm`, `cold`, `guarded`}. All four states are required. Example: `"assets/art/characters/marco_ruiz/char_marco_ruiz_portrait"` |
| `background_asset_root` | String | Asset path prefix | Root path for dialogue background asset. System constructs: `{background_asset_root}_{time_of_day}.webp` using `background_time_of_day` from Layer B. Example: `"assets/art/characters/marco_ruiz/char_marco_ruiz_bg"` |
| `ambient_sfx_palette` | String | Named palette identifier | Named reference to the per-character ambient SFX set. Not a file path — a palette name the audio pipeline resolves to 2–4 loopable ambient audio assets (the sonic texture of being in this character's presence). Resolved by the Audio System at session load. |

**Layer D — Availability** *(read by Location/Navigation System)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `home_location_id` | String | Must match a valid location_id | Informational metadata — the character's associated location for UI tooling. Not used in availability evaluation logic. |
| `availability_windows` | AvailabilityWindow[] | 1–N entries | Ordered list of presence windows. First matching window determines the character's current location. If no window matches, the character is unavailable. See Rule 5. |
| `is_permanently_departed` | bool | Default `false` | See Rule 7. |

**Layer E — Artist / Acquisition** *(read by Artwork System and Acquisition System)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `is_artist` | bool | — | `true` if this character creates artworks. If `true`, their `npc_id` should appear as `artist_id` on at least one `ArtworkItem`. Convenience field for reverse lookup — the Artwork System catalog is authoritative for which artworks this character produced. |

---

**3. Role Taxonomy**

3.1 Every character has exactly one `role` and zero or more `tags`.

**Primary Role values:**

| Role | Description | Typical `trust_baseline` |
|---|---|---|
| `artist` | Creates art; primary target of the acquisition loop | 30–55 |
| `dealer` | Brokers art and artist introductions; commercially motivated | 35–60 |
| `collector` | Has money; buys art; opinionated; may approach after shows | 40–65 |
| `critic` | Shapes critical reception; attends shows; writes reviews | 30–50 |
| `connector` | Knows everyone; trades in introductions; no single agenda | 45–70 |
| `operator` | Legally or socially marginal; has access to things the legit scene doesn't (loan sharks, fixers, people who run things) | 25–50 |

3.2 `role` is metadata for authoring clarity and future content routing. It does not gate any system function directly. Systems that need to distinguish artists use the `is_artist` bool, not role matching.

3.3 **Secondary tags** describe narrative function — how this character relates to the player's story. Tags may overlap across roles; a character's role expresses what they are in the world, their tags express what they are in the story.

| Tag | Meaning |
|---|---|
| `networker` | Key source of scene introductions and social information |
| `gatekeeper` | Controls access to something the player needs |
| `pressure` | Applies debt, social, or legal pressure — creates constraint |
| `wildcard` | Unpredictable; mood-driven; trust noise is the point |
| `mentor` | Higher standing; their opinion shapes the player's reputation credibility |
| `rival` | Competing for the same artworks, artists, or social standing |
| `anchor` | The player's personal anchor; higher baseline, more forgiving |

3.4 A character may have multiple tags without conflict. A character with no tags is valid — tags are optional descriptors, not requirements.

---

**4. The `angle` Field**

4.1 Every character in the catalog must have a completed `angle` field before that character can be implemented. This is a production quality gate, not a nice-to-have.

4.2 An `angle` has two required components:
- The want: what this character needs, even if they'd never admit it
- The behavioral expression: how that want shapes every scene they're in, including scenes the writer hasn't yet written

4.3 **Authoring test for a completed angle**: *could this angle produce a scene I haven't written yet?* If yes, the angle is real. If it only describes scenes that have already been authored, it is post-hoc documentation — rewrite it.

4.4 Examples:
- Incomplete: *"Marco wants his art to be taken seriously."* — Generic. Every artist wants this. It produces no scene the writer doesn't already know.
- Complete: *"Marco wants to be taken seriously without asking for it. He will never say what he needs. He would rather starve than appear to need a curator."* — This produces scenes: he deflects direct offers, he makes indirect requests that require reading between the lines, he disappears rather than admitting you disappointed him.

---

**5. Availability — When and Where a Character Can Be Found**

5.1 Character availability is authored as a list of `AvailabilityWindow` entries. The NPC System owns the authored *specification*. The Location/Navigation System evaluates it at runtime against the current act and world state — the NPC System does not read act progression or world state directly.

5.2 `AvailabilityWindow` structure:

```
AvailabilityWindow {
    location_id:    String    // where the character is findable in this window
    act_min:        int       // inclusive lower bound of act range
    act_max:        int       // inclusive upper bound of act range
    required_flag:  String?   // world_state flag that must be SET for this window to apply; null = no requirement
    blocked_by_flag: String?  // world_state flag that, if SET, suppresses this window; null = no suppression
}
```

5.3 A window matches if: (a) the current act is within `[act_min, act_max]`, (b) `required_flag` is null or set in world state, and (c) `blocked_by_flag` is null or not set in world state. All three conditions are AND-joined.

5.4 The NPC System evaluates windows in authoring order. The first matching window determines the character's current `location_id`. No tiebreaker — authoring order is the priority order.

5.5 If no window matches, the character is unavailable. This is a valid authored state, not an error. An unavailable character has no location; the player receives the character's `interstitial_line` if they attempt to initiate dialogue.

5.6 `home_location_id` is informational metadata — used by authoring tools and UI as a default. It is not used by the availability evaluation. A character's home location is where they are most often, but the evaluation uses `availability_windows` exclusively.

5.7 The NPC System query: `get_character_location(npc_id: String, current_act: int, world_state: Dictionary) -> String?` — returns the matching `location_id` or `null`.

**Example `availability_windows` entry (JSON):**
```json
{
  "location_id": "chelsea_gallery",
  "act_min": 3,
  "act_max": 3,
  "required_flag": "scene_act3_started",
  "blocked_by_flag": null
}
```

---

**6. Artwork Acquisition Gate**

6.1 The Artwork System defines `artist_relationship_gate` on `ArtworkItem` as an object: `{npc_id, min_trust?, required_flag?}`. Both `min_trust` and `required_flag` are optional; if both are present, both conditions must be satisfied (AND-joined).

6.2 When the Acquisition System evaluates a gate, it:
- Reads `min_trust` from the artwork's gate specification (if present) and compares against `trust_stored` from `DialogueMemory` for the specified `npc_id` — not `trust_effective`. Acquisition is a high-stakes infrequent event and must reflect the actual accumulated relationship, not a noise-band fluctuation.
- Reads `required_flag` (if present) and checks `DialogueMemory` flags for the specified `npc_id`.
- Returns: gate satisfied if all present conditions pass.

6.3 When an `ArtworkItem` has `artist_relationship_gate: null`, there is no gate — acquisition is gated on discovery state only (per Artwork System rules).

6.4 When a character has `is_permanently_departed = true`, any `artist_relationship_gate` referencing their `npc_id` is treated as satisfied regardless of trust or flag state. The Acquisition System calls `is_character_departed(npc_id)` to check before gate evaluation.

---

**7. Permanent Departure**

7.1 A character who leaves the narrative permanently is marked by setting `is_permanently_departed: true` in their character definition. This field is authored in act-specific definition variants — the character's JSON is updated at act transitions when a departure event is authored, and the catalog reloads the affected character definition at each act boundary.

7.2 The Scene/Act System is responsible for triggering the character catalog reload at act boundaries. The NPC System exposes no runtime write API for departure — the permanent record is updated by swapping the authored definition, not by mutating in-memory state.

7.3 When `is_permanently_departed = true`: the character is removed from all location queries, all `availability_windows` evaluate to no-match, and the `interstitial_line` for the departed variant is shown if the player attempts to initiate dialogue. The `interstitial_line` for a departed character must not be a generic system message — it must be an authored narrative line that contextualizes the absence.

7.4 Save/Load implication: because departure is authored in the definition variant, the NPC System serializer writes nothing — the correct state is present in the loaded JSON for the current act. No runtime flag persists.

---

**8. Read API**

All functions are read-only. No system may write to a CharacterDefinition field except through the act-transition reload mechanism (Rule 7). Functions return `null` or empty array for unresolved queries; they do not throw.

| Function | Signature | Returns | Used By |
|---|---|---|---|
| `get_character(npc_id)` | `String → CharacterDefinition?` | Full definition, or `null` if not found | Dialogue System, Artwork System, all callers |
| `get_character_location(npc_id, act, world_state)` | `String, int, Dict → String?` | Matching `location_id` or `null` | Location/Navigation |
| `get_characters_at_location(location_id, act, world_state)` | `String, int, Dict → String[]` | List of `npc_id` values present at this location | Location/Navigation |
| `is_valid_npc_id(npc_id)` | `String → bool` | `true` if `npc_id` exists in catalog | Artwork System (validating `artist_id` references) |
| `is_character_departed(npc_id)` | `String → bool` | `true` if `is_permanently_departed = true` | Acquisition System (gate evaluation) |
| `get_characters_by_role(role)` | `String → CharacterDefinition[]` | All characters with matching primary role | Future: Social Events, Rival Curator systems |

---

**9. What This System Does NOT Own**

| State | Owned By | Why Not Here |
|---|---|---|
| `trust_stored` (current trust value) | Dialogue System / DialogueMemory | Accumulated through player choices — runtime |
| `trust_effective` (noisy session value) | Dialogue System (computed per session) | Ephemeral; uses `npc_consistency` from here but lives there |
| Per-NPC flags `{flag_id: bool}` | Dialogue System / DialogueMemory | Set by dialogue choices — runtime |
| Session results | Dialogue System / DialogueMemory | Dialogue history — runtime |
| `world_state` (shared flag dictionary) | Scene/Act System | Cross-NPC, cross-system — not character-specific |
| Portrait rendering state | Dialogue System state machine | Portrait state is evaluated by dialogue logic, not character data |
| Character's physical position in a scene | Location/Navigation System | Runtime presence management |
| Reputation contribution weight | Reputation System | How each character's opinion affects the hidden score |

Save contract: `SaveSystem.register_serializer("npc_catalog", serialize, deserialize)` is called at `_ready()`. The serializer payload is empty in a standard playthrough — all CharacterDefinition data is re-loaded from authored JSON at game start and at act boundaries.

---

### States and Transitions

The NPC System does not maintain a per-character state machine. Character availability is a derived state computed on demand from the authored `availability_windows` spec and the caller-provided runtime context.

**Derived availability states** (returned by `get_character_location()`):

| State | Condition | Behaviorally |
|---|---|---|
| `AVAILABLE` | At least one window matches current act + world state | Character is findable at the returned location_id |
| `UNAVAILABLE` | No window matches | Character is not findable; `interstitial_line` is shown on dialogue attempt |
| `DEPARTED` | `is_permanently_departed = true` | Character is gone; departure `interstitial_line` is shown; all artwork gates for this artist evaluate as satisfied |

State transitions are triggered by:
- `AVAILABLE → UNAVAILABLE`: act advances out of all windows, or a `blocked_by_flag` becomes set, or a `required_flag` is cleared (note: flags are never cleared per Dialogue System Rule 4.2 — this case is theoretical)
- `UNAVAILABLE → AVAILABLE`: a `required_flag` becomes set, or a `blocked_by_flag` condition no longer applies
- `* → DEPARTED`: act transition loads a definition variant with `is_permanently_departed: true` (authored, irreversible)

There is no `DEPARTED → *` transition. Departure is terminal.

---

### Interactions with Other Systems

| System | Direction | Interface |
|---|---|---|
| **Dialogue System** | Reads NPC/Character | At session start: reads `trust_baseline`, `npc_consistency`, `interstitial_line`, portrait/background asset paths via `get_character(npc_id)`. Initializes `trust_stored` in DialogueMemory from `trust_baseline` on first encounter only. |
| **Artwork System** | Reads NPC/Character | Validates `artist_id` references via `is_valid_npc_id()`. Reads `is_artist` as a convenience check. The artwork's `npc_reactions[].npc_id` values are references to this catalog; their validity is the artwork authors' responsibility. |
| **Acquisition System** | Reads NPC/Character | Calls `is_character_departed(npc_id)` to evaluate departed-artist gate bypass. Reads `trust_stored` from DialogueMemory (not NPC System) for threshold evaluation. |
| **Location/Navigation** | Reads NPC/Character | Calls `get_characters_at_location(location_id, act, world_state)` to determine which characters are present. Calls `get_character_location(npc_id, act, world_state)` for point lookup. |
| **Reputation System** | Reads NPC/Character | Reads character records by `npc_id` to determine which characters' trust values contribute to the reputation score and with what weight (provisional — Reputation GDD undesigned). |
| **Show Outcome System** | Reads NPC/Character | Uses `npc_id` references from `ArtworkItem.npc_reactions[]` to resolve character records and evaluate stance contributions at show time (provisional — Show Outcome GDD undesigned). |
| **Social Events System** | Reads NPC/Character | Calls `get_characters_by_role(role)` and location queries to determine who attends a given event (provisional — Social Events GDD undesigned). |
| **Save/Load System** | Registers serializer | `register_serializer("npc_catalog", serialize, deserialize)` at `_ready()`. No payload in standard play — all data re-loaded from JSON. |
| **Scene/Act System** | Triggers reload | Triggers character definition reload at act transitions. Provides `world_state` dict to NPC System query functions at runtime. NPC System does not store world state — it reads from the caller-provided dict. |

## Formulas

### NPC-1 — Availability Window Match

Determines whether a single `AvailabilityWindow` applies given the current game state.

```
window_match(W, current_act, world_state) =
    act_in_range(W, current_act)
    AND required_flag_satisfied(W, world_state)
    AND blocked_flag_clear(W, world_state)

where:
    act_in_range             = (current_act >= W.act_min) AND (current_act <= W.act_max)
    required_flag_satisfied  = (W.required_flag == null) OR (world_state[W.required_flag] == true)
    blocked_flag_clear       = (W.blocked_by_flag == null)
                               OR (W.blocked_by_flag NOT IN world_state)
                               OR (world_state[W.blocked_by_flag] == false)
```

**Returns**: `bool` — `true` if the window applies.

**Notes:**
- Missing flags in `world_state` are treated as `false` (not set).
- All three conditions are AND-joined — a window that partially matches is a non-match.

---

### NPC-2 — Character Location Resolution

Determines which location a character is at, given their ordered availability window list and the current game state.

```
resolve_location(windows[], current_act, world_state) =
    if is_permanently_departed: return null
    for W in windows (authoring order):
        if window_match(W, current_act, world_state): return W.location_id
    return null
```

**Returns**: `String?` — the `location_id` of the first matching window, or `null` if no window matches or the character is departed.

**Notes:**
- Authoring order is priority order. The first matching window wins; remaining windows are not evaluated.
- If `is_permanently_departed = true`, all windows are bypassed and `null` is returned immediately.
- A `null` return means the character is unavailable. This is a valid authored state, not an error.

---

### NPC-3 — Acquisition Gate Evaluation

Determines whether an `artist_relationship_gate` on an `ArtworkItem` is satisfied for a given NPC.

```
gate_satisfied(gate, npc_id) =
    if is_character_departed(npc_id): return true
    if gate == null: return true
    trust_ok  = (gate.min_trust == null) OR (trust_stored(npc_id) >= gate.min_trust)
    flag_ok   = (gate.required_flag == null) OR (npc_flags(npc_id)[gate.required_flag] == true)
    return trust_ok AND flag_ok
```

**Returns**: `bool` — `true` if the gate is cleared and acquisition may proceed.

**Inputs:**
- `gate` — the `artist_relationship_gate` object from `ArtworkItem` (may be `null`)
- `npc_id` — the artist's `npc_id`
- `trust_stored(npc_id)` — the accumulated trust value from `DialogueMemory` (not `trust_effective`)
- `npc_flags(npc_id)` — the flag dictionary from `DialogueMemory` for this character
- `is_character_departed(npc_id)` — from the NPC System Read API

**Notes:**
- The gate uses `trust_stored`, not `trust_effective`. Acquisition is a permanent relationship threshold; it must reflect the actual accumulated relationship, not a noise-band fluctuation.
- If both `min_trust` and `required_flag` are present, both must be satisfied (AND-joined).
- A departed artist bypasses the gate entirely — their work becomes available regardless of relationship state. This is authored intent, not a workaround.

## Edge Cases

### Load-Time Validation

**EC-1 — Duplicate `npc_id`**
If two character definition files specify the same `npc_id`, the system asserts in debug (both file paths logged) and discards the second definition in release. First definition wins, consistent with the first-match-wins convention used in availability window evaluation. Duplicate npc_ids are a hard authoring error — all cross-system references use npc_id as the canonical key; a silent duplicate means character data depends on file-load order.

**EC-2 — Missing `interstitial_line`**
There is no system fallback for a missing `interstitial_line` (Dialogue System Rule 1.5). If the field is absent at load time: assert in debug; in release, substitute a hardcoded generic line ("They're not around right now.") and log the character ID and field name. The generic line must be visually distinguishable from authored lines so it is caught in QA review.

**EC-3 — Missing departure `interstitial_line`**
A departed character definition variant without an `interstitial_line` must not fall back to the base character's availability interstitial — showing "I'm busy tonight" for a character who has permanently left the narrative is a tone break. Behavior in release: fall back to the base character's interstitial with an error log. This fallback is recoverable but must be treated as a QA-blocking content error, not a runtime footnote.

**EC-4 — Inverted act range on a window (`act_min > act_max`)**
A window with an inverted range can never match. Assert in debug with character ID and window index; in release, skip the malformed window and log. A character who loses a window silently is preferable to a crash, but the malformed window is always an authoring error.

**EC-5 — Self-conflicting flag condition**
A window where `required_flag` and `blocked_by_flag` are the same flag ID can never match — it requires the flag to be both set and unset simultaneously. Assert in debug; treat as a permanently suppressed window in release with a log. This is a non-obvious authoring error because both fields have plausible values.

**EC-6 — `npc_consistency` value of 0**
`npc_consistency` is used in Dialogue System Formula 6 as: `trust_noise = (100 - npc_consistency) / 10`. A value of 0 is below the authored minimum of 10 and is almost certainly a missing-field default. Assert in debug; clamp to 10 in release with a warning. Similarly, `trust_baseline` outside 0–100 is clamped to the nearest bound with a warning.

**EC-7 — Two windows with identical evaluation conditions but different `location_id`**
If two availability windows have the same `act_min`, `act_max`, `required_flag`, and `blocked_by_flag`, the second window can never be reached — the first always wins. This is almost always an authoring error (the author intended different conditions for each window). Log a warning at load time identifying both window indices and the character ID. The system is behaving correctly; the intent was wrong.

**EC-8 — `angle` field absent or empty**
A character without a completed `angle` field is design-incomplete. Assert in debug with character ID; in release, allow loading but log a warning. The production gate (Rule 4.1) is a pre-ship writer review, not a runtime crash — the GDD's quality guarantee is pre-delivery.

**EC-9 — Un-departure attempt via act variant**
If a later-act variant file sets `is_permanently_departed: false` after a prior act variant set it to `true`, the system ignores the false value and treats the character as still departed. Log an authoring error with character ID and act number. Departure is terminal (Rule 7 / States and Transitions). No mechanism exists to reverse it; a false value in a later variant is always an authoring mistake.

---

### Availability Window Evaluation

**EC-10 — Missing flags treated as unset**
When `required_flag` or `blocked_by_flag` reference a flag that does not exist in the caller-provided `world_state` dictionary, the missing flag is treated as `false` (not set). A missing `required_flag` means the condition is not satisfied (window does not match). A missing `blocked_by_flag` means the blocker is not active (window is not suppressed). This is the explicit evaluation policy — do not throw on missing keys.

**EC-11 — `world_state` passed as null**
If the caller passes `null` rather than an empty dictionary: treat as an empty dictionary (all flag lookups return false), and log a warning. Characters with no `required_flag` conditions remain findable; characters requiring flags are unavailable.

**EC-12 — Blocker wins when both `required_flag` and `blocked_by_flag` are set**
If both `required_flag` and `blocked_by_flag` are non-null and both flags are set in `world_state`, the window evaluates to no-match. The blocker wins. All three conditions of NPC-1 are AND-joined; a set `blocked_by_flag` suppresses the window regardless of the `required_flag` state.

**EC-13 — Window shadow by authoring order**
A high-priority window (earlier in the list) may shadow a more-specific window (later in the list). Example: a window covering acts 1–5 with no flags at index 0 will always win over a window at index 1 covering act 3 with a specific flag — even when the act 3 flag condition is met. The system is behaving correctly; the authoring order is the priority order. Authoring tooling should flag shadowed windows at catalog load time. This is the most likely silent authoring error for complex characters.

---

### Departure

**EC-14 — Location query during act transition**
The Scene/Act System triggers a character definition reload at act boundaries. Location queries from other systems may arrive during this window. The reload mechanism must swap the catalog entry atomically — replace the old definition with the new one as a single operation, not unload-then-load. Queries that arrive during the swap must receive the old definition (not null). A query returning old data for one frame is preferable to a query returning null for a character who exists in the current act.

**EC-15 — In-flight reference stability**
When a character definition is reloaded at an act boundary, any caller holding a reference to the previous `CharacterDefinition` object (e.g., the Dialogue System mid-render) must not have that reference invalidated. The reload replaces the catalog entry with a new object — it does not mutate the existing object in-place. References held by in-flight callers remain valid for the duration of that call. (GDScript is single-threaded; this is a reference-stability contract, not a threading issue.)

**EC-16 — `is_character_departed()` for an unknown `npc_id`**
An npc_id that does not exist in the catalog is not the same as a departed character. `is_character_departed()` returns `false` for unknown npc_ids (with a warning logged), never `true`. Returning `true` for an unknown ID would cause the Acquisition System to bypass all acquisition gates for artworks authored with that npc_id — a typo in an artwork's `artist_relationship_gate.npc_id` field would silently unlock acquisition.

---

### Acquisition Gate

**EC-17 — Gate `required_flag` must be a per-NPC flag, not a world_state flag**
NPC-3 evaluates `required_flag` against `DialogueMemory`'s per-NPC flag dictionary, not `world_state`. An `artist_relationship_gate.required_flag` using a `scene_*` or other world_state-scoped flag ID will never be found in the per-NPC dict — the condition will always evaluate as unsatisfied. Restriction: acquisition gate `required_flag` values must be per-NPC dialogue flags. Authors who want a world_state condition on acquisition must model it as a dialogue path outcome that sets a per-NPC flag.

**EC-18 — Uninitialized `DialogueMemory` (first encounter)**
If the player has never encountered an artist, `DialogueMemory` has no entry for them. For acquisition gate evaluation, an uninitialized character's `trust_stored` is treated as their `trust_baseline` on demand — `DialogueMemory` initializes the entry from `trust_baseline` when first accessed. The Acquisition System must not receive a negative or null trust value for an unencountered character.

**EC-19 — `trust_stored` vs `trust_effective` for gate evaluation**
The acquisition gate uses `trust_stored` — the accumulated relationship score — not `trust_effective` (the noisy session value). Acquisition is a high-stakes permanent event and must reflect the actual relationship, not a session perception fluctuation. Any gate evaluation using `trust_effective` is an implementation error.

---

### Save / Load

**EC-20 — Patched character definitions and existing saves**
If a character definition file is updated in a patch after a player has saved, the NPC System reloads the updated JSON at the next game start and at act boundaries. This may change character availability in existing saves. This is by design — no runtime character state is persisted by this system, so the authored JSON is always authoritative. Patch authors must be aware: changing availability windows or departure state in character JSON files is a save-affecting change.

**EC-21 — Missing act-variant file at act transition**
If the Scene/Act System triggers a reload and the expected variant file does not exist (content pipeline error, missing patch file), the NPC System retains the previously loaded definition and logs an error with the act number and expected file path. Do not crash. The character's availability may not reflect authored intent for that act; this is preferable to a crash at act transition.

**EC-22 — Save event during act transition**
If a save is triggered during the act transition reload window, the NPC System's empty-payload serialization contract ensures correctness — no character state is written to the save file. On the next load, all definitions reload from authored JSON for the correct act. The empty-payload design is robust to this race condition by design.

---

### Open Design Questions for Downstream GDDs

The following questions surface from NPC / Character System boundary analysis and must be resolved in their respective system GDDs — they cannot be answered here:

- **Reputation System GDD**: Do departed characters' trust values contribute to the hidden reputation score? Their `npc_id` is still referenced in the catalog; the Reputation System must specify whether departure removes them from the scoring pool.
- **Show Outcome System GDD**: Do departed characters participate in `npc_reactions` resolution at a show? An artwork's `npc_reactions` list may include an artist who has departed before the show. The Show Outcome GDD must specify whether the departed character's authored reaction stance is applied, ignored, or weighted differently.

## Dependencies

The NPC / Character System sits in the Foundation layer — it has no upstream dependencies. All flow is outbound: every other system reads from this one.

### Upstream Dependencies (this system depends on)

*None.* The NPC / Character System reads authored JSON files loaded at game start and at act boundaries. It does not depend on any other game system at runtime.

**External data dependency**: Character definition files at `assets/data/characters/[npc_id].json` must exist and be valid. This is a content pipeline dependency, not a system dependency.

---

### Downstream Dependents (systems that depend on this one)

| System | What It Reads | Interface Used | Notes |
|---|---|---|---|
| **Dialogue System** | `trust_baseline` to initialize `DialogueMemory.trust_stored` on first encounter; `npc_consistency` for Formula 6 trust noise; `interstitial_line` for no-session display; portrait and background asset paths for scene rendering | `get_character(npc_id)` | Initializes from NPC/Character at session start. After initialization, Dialogue System owns the runtime values — NPC/Character is not consulted again for that session's trust values. |
| **Artwork System** | Validates `artist_id` references against the character catalog; reads `is_artist` as a convenience check | `is_valid_npc_id(npc_id)` | `artist_id` values in `ArtworkItem` must resolve to known `npc_id` entries. Artwork System is authoritative for which artworks an artist produced; NPC/Character is authoritative for whether the artist exists. |
| **Acquisition System** | Checks departure state before evaluating `artist_relationship_gate` | `is_character_departed(npc_id)` | Departed character → gate bypassed. Trust threshold evaluation is between Acquisition System and DialogueMemory; this system contributes only the departure check. |
| **Location / Navigation System** | Character location at runtime for a given act and world state; which characters are at a given location | `get_character_location(npc_id, act, world_state)`, `get_characters_at_location(location_id, act, world_state)` | NPC/Character owns the *availability window spec*. Location/Navigation owns the *runtime spatial presence*. This system evaluates the window; Location/Navigation uses the result. |
| **Reputation System** *(undesigned)* | Character records by `npc_id` to determine which characters' trust values contribute to the score and with what weight | `get_character(npc_id)` (provisional) | Dependency direction and exact interface provisional — Reputation GDD must specify. Open question: does departure remove a character from the scoring pool? (see Edge Cases) |
| **Show Outcome System** *(undesigned)* | Character records referenced in `ArtworkItem.npc_reactions[].npc_id` to resolve stance contributions at show time | `get_character(npc_id)`, `is_character_departed(npc_id)` (provisional) | Provisional — Show Outcome GDD must specify. Open question: do departed NPCs participate in reaction resolution? (see Edge Cases) |
| **Social Events System** *(undesigned)* | Which characters attend a given event — by role and location availability | `get_characters_by_role(role)`, `get_characters_at_location(...)` (provisional) | Provisional — Social Events GDD must specify. |
| **Save / Load System** | Registers serializer at `_ready()` | `SaveSystem.register_serializer("npc_catalog", serialize, deserialize)` | Serializer payload is empty in standard play — all data reloads from JSON. Registration-only dependency; no data flows back from Save/Load to this system. |
| **Scene / Act System** | Triggers character definition reload at act boundaries; provides `world_state` dict to query functions | Act-transition callback (provisional — Scene/Act GDD undesigned) | NPC/Character does not store `world_state` — it reads from the caller-provided dict per query. Act transition mechanism defined by Scene/Act GDD. |

---

### Interface Summary

| Interface Function | Callers |
|---|---|
| `get_character(npc_id)` | Dialogue System, Artwork System, Reputation System, Show Outcome System |
| `get_character_location(npc_id, act, world_state)` | Location / Navigation System |
| `get_characters_at_location(location_id, act, world_state)` | Location / Navigation System, Social Events System |
| `is_valid_npc_id(npc_id)` | Artwork System |
| `is_character_departed(npc_id)` | Acquisition System, Show Outcome System |
| `get_characters_by_role(role)` | Social Events System, Rival Curator System |

## Tuning Knobs

| Knob | Location | Default | Safe Range | Gameplay Effect |
|---|---|---|---|---|
| `trust_baseline` | Per-character authored field in `[npc_id].json` | Varies by role (see Role Taxonomy defaults) | 0–100 | Sets the starting relationship floor with each character. Higher values allow earlier access to trust-gated artworks; lower values require more dialogue investment before acquisition unlocks. |
| `npc_consistency` | Per-character authored field in `[npc_id].json` | Varies by character personality | 10–100 | Controls trust noise in Dialogue System Formula 6: `trust_noise = (100 - npc_consistency) / 10`. High consistency (80–100) → noise ±2; a predictable character whose trust gates are stable. Low consistency (10–30) → noise ±9; a mood-driven character whose trust gates fluctuate session to session. **Do not set below 10.** |
| `availability_windows` count | Per-character authored field | Varies | 1–8 windows | More windows → more complex availability pattern, higher authoring cost, higher risk of EC-7 window shadows. Characters with more than 5 windows should be reviewed for simplification. |
| `act_min` / `act_max` spread | Per window in `[npc_id].json` | Varies | `act_min` ≥ 1; `act_max` ≤ total act count | Wide windows (3+ acts) are permissive; narrow windows (1 act) create tight availability pressure. Narrow windows on key acquisition characters increase puzzle difficulty; widen if playtesting shows the acquisition loop is frustrating. |
| `artist_relationship_gate.min_trust` | Per artwork in `ArtworkItem` | null (no gate) | 0–100; null to disable | Trust threshold for artwork acquisition. Recommended: 40–60 for mid-tier artworks (2–3 positive dialogue sessions), 65–80 for marquee pieces (significant relationship investment). Values above 85 are effectively "completionist only" given typical trust delta caps. |
| Role taxonomy `trust_baseline` bands | Authored convention (not an enforced config field) | See Role Taxonomy table | Artist: 30–55; Dealer: 35–60; Collector: 40–65; Critic: 30–50; Connector: 45–70; Operator: 25–50 | These are authoring conventions, not enforced constraints. Deliberate outliers are permitted for specific character designs but must be documented in the character's `voice_notes`. |
| `background_time_of_day` | Per-character authored enum | `afternoon` (implicit default) | `morning` / `afternoon` / `night` | Affects tone of dialogue scenes through background art variant. An authoring decision about character personality — not a gameplay tuning knob. Listed here because it shapes perceived character and should be chosen intentionally, not left as default. |

---

**Tuning guidance for acquisition pacing:**

The `trust_baseline` + `npc_consistency` + `min_trust` triad controls the relationship investment curve:
- A character with `trust_baseline: 45`, `npc_consistency: 70`, and an artwork at `min_trust: 60` requires approximately 2–3 successful dialogue sessions to reach the threshold (each positive session contributing roughly +5 to +8 to `trust_stored`).
- A character with `trust_baseline: 30`, `npc_consistency: 30`, and the same artwork at `min_trust: 60` requires more sessions AND the volatile trust noise makes the unlock moment unpredictable — the player may satisfy the threshold in session 4 or session 7. This is the intended behavior for `wildcard`-tagged characters.
- Calibrate before shipping: run the acquisition loop against each artist with intended play patterns to verify the threshold is reachable within one act's worth of interactions.

## Visual/Audio Requirements

### Portrait Assets

**Format**: Lossless WebP, RGBA, 320 × 480 px. Imported with `filter: nearest` — no bilinear filtering. Displayed at 2× integer scale (640 × 960 on screen).

**Rendering style**: Painted pixel portrait. High-contrast, deliberately dithered, readable at thumbnail scale and rewarding at full scale. Reference aesthetic: late-1980s LucasArts/Sierra dialogue portraits filtered through the visual world of *Basquiat* (1996) and *Wild Style* (1983). Not photobash, not flat vector — a painterly sensibility operating within pixel construction discipline.

**Palette constraint**: Maximum 8 colors per character drawn from their assigned character palette (a subset of the per-location 16-color palette established in the art bible). Skin tones dithered from 2–3 colors; clothing uses 1–2 dominant colors plus shadow. A character must read as a silhouette and be identifiable by color key alone.

**The four portrait states** (`neutral`, `warm`, `cold`, `guarded`) are four variations of a single composed pose — not four independently drawn expressions. The fundamental character read stays constant; specific visual signals shift.

| State | Trigger | Art direction |
|---|---|---|
| `neutral` | Default / mid-range trust | The character's resting performance. Here, watching, hasn't decided about you. Posture upright but not welcoming. Eye line at or slightly below center. |
| `warm` | `trust_effective >= 65` | The mask has a gap in it. Not smiling — *available*. Posture fractionally toward frame, eye line slightly higher, hands less closed if visible. Palette may shift one highlight value brighter on the face. |
| `cold` | `trust_effective <= 25` | Body angles away from frame. Eye line drops or turns toward frame edge. Not anger — the character has decided you are not worth the performance. Shadow values deepen. |
| `guarded` | TL-locked choice visible in current beat | Watchful. Eye contact more direct than `neutral` — assessing, not withdrawing. The distinction from `cold`: cold is absence, guarded is attention. |

State shifts must be readable without a tooltip. Test: a player describes the change as "Marco seems different" rather than "the portrait changed state."

**Consistency requirements**: Same clothing, same silhouette, same dithering technique across all four states. A state drawn by a second artist must pass consistency review against the primary `neutral` state before integration.

**Mandatory character visual elements**: Every portrait must visually communicate at least two of the following without text — relationship to money (worn / well-kept / performing wealth / indifferent), relationship to the art world (insider / aspirant / commercial / marginal), and the texture of their `angle`. The portrait does not explain the want; it embodies the *texture* of someone who has that want.

---

### Background Assets

**Format**: Lossless WebP, RGB (no alpha), 1280 × 720 px. Imported with `filter: nearest`.

**MVP scope**: Ship only the single authored time-of-day variant per character (`background_time_of_day` from Layer B). The full three-variant set is post-MVP.

**Design intent**: Every background is a specific place held by a specific person. Not "a diner" — Marco's diner, specifically the back booth at 11pm, with the light quality of one overhead fluorescent and a neon sign in the window. The player must be able to describe this place to someone who has never played the game.

| `time_of_day` | Visual treatment |
|---|---|
| `morning` | Cooler palette. Long shadow angles on horizontal surfaces. Things not yet disturbed — ashtrays empty, chairs in. The world before its performers have arrived. |
| `afternoon` | Flattest light. Legitimate or deliberately legible — the kind of person who meets in daylight to signal they have nothing to hide. |
| `night` | Warm artificial light against dark backgrounds. High contrast. Smoke-softened edges, neon or tungsten color contamination on surfaces. The scene's native element. |

If the full three-variant set is produced post-MVP: lighting and palette change only — no set redressing. Same furniture, same objects, same debris. Same place, different hour.

**Focal zone constraint**: The center-left quadrant must be visually quieter — lower contrast, no strong diagonal lines entering from the left frame edge — because the portrait composites there. Test every background with the portrait mask composited before approval.

**Detail requirement**: Every background must contain at least one visual detail that rewards looking — a specific artwork, a meaningful object, a detail that characterizes the NPC without dialogue. Authored jointly by art director and writer; characterization, not easter egg.

---

### Character Visual Identity Rules

**Must-have:**
- **Readable silhouette first.** At sprite scale (~32 × 48 px at 2×), the character must be identifiable by hairstyle, hat, or dominant accessory.
- **One costume per act.** Same clothing across all appearances within an act. Variation between acts is permitted and meaningful.
- **Class signaling through condition, not brand.** No legible logos. What clothing communicates is its state: clean-pressed / worn-functional / deliberately distressed / performing uptown while living downtown.
- **`angle` present in the face.** The character's core want must be legible as a quality of resting expression — not as caricature, as texture.

**Must-avoid:**
- Expressions that name an emotion. Characters have posture, eye direction, and the particular way someone holds their mouth. The `angle` is the emotion; the face is the armor.
- Generic 1980s costuming as shorthand. Period details must be character-specific, not era-shorthand.
- Color overlap between major characters who share a location. Dominant costume palettes must be visually distinct in peripheral vision.

---

### Audio Requirements

The NPC/Character System does not own audio playback — the Dialogue System drives all SFX and music. The character definition owns the authored reference to each character's ambient audio palette.

**`ambient_sfx_palette`** (Layer C field): A named identifier for the per-character ambient SFX set. Not a file path — a palette name the audio pipeline resolves to 2–4 loopable ambient assets. This is the sonic texture of being in this character's presence: the room sound that exists between dialogue beats, after music ducks to −18 dB. Examples: low street ambience and interior silence for Marco; climate-controlled air handling and hardwood footsteps for a Chelsea gallery dealer; authored quiet for an operator. Every palette must be loopable (under 30s loop point) and must not compete with Dialogue System SFX events (`dlg_trust_gain`, etc.).

**`voice_texture`** (Layer A authoring-doc field): A short authored description (1–3 sentences) of the sonic character of this NPC's presence. Not voice-acting direction — the game has no voice acting. This field is the audio director's brief for palette design and for tuning trust SFX events per character. Trust gain sounds different for Marco than for a Chelsea dealer; the difference is authored here. Example for Marco: *"Interior. The sound of someone who does not raise his voice because he does not need to. The palette is warm but not welcoming — ambient heat, not ambient comfort."*

---

### Asset Delivery Spec

| Asset type | Format | Dimensions | Alpha | Filter |
|---|---|---|---|---|
| Portrait | WebP lossless | 320 × 480 px | Yes (RGBA) | nearest |
| Background | WebP lossless | 1280 × 720 px | No (RGB) | nearest |

**Naming convention:**

| Asset | Convention | Example |
|---|---|---|
| Portrait | `char_[npc_id]_portrait_[state].webp` | `char_marco_ruiz_portrait_warm.webp` |
| Background | `char_[npc_id]_bg_[time_of_day].webp` | `char_marco_ruiz_bg_night.webp` |

**Directory structure** (per-character subdirectory):
```
assets/art/characters/
  marco_ruiz/
    char_marco_ruiz_portrait_neutral.webp
    char_marco_ruiz_portrait_warm.webp
    char_marco_ruiz_portrait_cold.webp
    char_marco_ruiz_portrait_guarded.webp
    char_marco_ruiz_bg_night.webp
```

**Asset root field values:**
- `portrait_asset_root`: `"assets/art/characters/marco_ruiz/char_marco_ruiz_portrait"`
- `background_asset_root`: `"assets/art/characters/marco_ruiz/char_marco_ruiz_bg"`

**Import settings**: All assets in `assets/art/characters/` must use a directory-level import preset with `filter: nearest`, `compress: lossless`, and `import as sRGB` color profile.

**Completeness gate**: A character is not content-complete until all four portrait states exist and both asset root fields resolve to existing files. The NPC System validator surfaces missing assets as warnings at load time.

## UI Requirements

The NPC/Character System owns no UI directly — it is infrastructure. All player-facing character surfaces are owned by the systems that call into this one. The requirements here are **contract requirements**: what calling systems must satisfy to correctly surface character data.

---

### Dialogue Scene

**Owner**: Dialogue System

**NPC/Character contributions**:
- `display_name` — rendered in the dialogue speaker label. Must display verbatim; no truncation (max 40 chars by design, well within any label width).
- `portrait_asset_root` + portrait state — Dialogue System selects the correct state variant based on `trust_effective` and beat flags. NPC/Character System does not participate in state selection.
- `background_asset_root` + `background_time_of_day` — Dialogue System loads `{background_asset_root}_{background_time_of_day}.webp`. Fixed per character; not selected at runtime.
- `interstitial_line` — displayed when the player initiates contact but no session is unlocked. Rendered in the dialogue area without a speaker portrait. No special styling — same text rendering as regular dialogue.

**Minimum hit area for dialogue initiation**: Clickable targets for entering a dialogue session must be at least 44 × 44 CSS pixels (WCAG 2.1 AA minimum) regardless of the visual size of the in-scene character sprite.

---

### Location Screen / Scene View

**Owner**: Location / Navigation System

**NPC/Character contributions**: The NPC System provides `get_characters_at_location(location_id, act, world_state)` — the list of `npc_id` values present. The Location/Navigation System renders in-scene presence from this list.

**Character absence rule**: Silent absence is not acceptable for characters the player has previously met. If a met character is unavailable, the `interstitial_line` must be accessible — via a greyed-out interactive element, a location note, or equivalent. Unmet and unavailable characters are not surfaced.

---

### No Standalone Character Catalog UI

The NPC/Character System does not expose a character list, relationship tracker, or status screen. The player never sees a "cast of characters" view. Relationship state surfaces through dialogue outcomes and availability, never as a visible score or tracker. This is a design requirement, not a missing feature.

---

### Accessibility Requirements

- All `display_name` values must be renderable in the game's variable-width dialogue font at minimum text scale (100%) with no truncation.
- Portrait states must not be the *only* signal of attitude shift — the written dialogue must support the emotional register independently. A player who cannot distinguish portrait states must still be able to read the session tone from the text.
- `interstitial_line` text must meet minimum contrast ratio (4.5:1 against the dialogue area background) at all text scale settings.

## Acceptance Criteria

### Catalog Loading

**AC-NPC-001 — Catalog loads all authored character definitions** `BLOCKING`
Given: N character JSON files exist at `assets/data/characters/[npc_id].json`.
When: the game starts and `_ready()` completes.
Then: `is_valid_npc_id()` returns `true` for all N authored npc_ids and `false` for any fabricated ID.
Failure: any authored character returns `false`, or a nonsense ID returns `true`.

**AC-NPC-002 — Duplicate `npc_id` is discarded and logged** `BLOCKING`
Given: two character definition files share the same `npc_id`.
When: the catalog loads.
Then: `get_character(npc_id)` returns only the first-loaded definition's data (verified by a field unique to the first file), and an error is logged naming both file paths.
Failure: the second definition silently wins, no log is produced, or the system crashes.

**AC-NPC-003 — Missing `interstitial_line` produces a generic fallback, not a crash** `BLOCKING`
Given: a character JSON file has no `interstitial_line` field.
When: the Dialogue System requests the interstitial for that character.
Then: the generic fallback string is returned, the character ID and field name are logged, and no exception is thrown.
Failure: `null` is returned to the caller, the fallback is visually indistinguishable from authored text, or the system crashes.

**AC-NPC-004 — `npc_consistency` out-of-range is clamped, not passed through** `ADVISORY`
Given: a character JSON file has `npc_consistency: 0` (below the minimum of 10).
When: the catalog loads.
Then: `get_character(npc_id).npc_consistency` returns `10` and a warning is logged naming the character and original value.
Failure: the raw `0` is passed through to the Dialogue System, where Formula 6 produces `trust_noise = 10` with no warning.

---

### Availability Window Evaluation

**AC-NPC-005 — First-match-wins: earlier window takes precedence** `BLOCKING`
Given: a character has window 0 covering acts 1–5 (no flags) and window 1 covering act 3 with `required_flag: "scene_act3_started"`.
When: `get_character_location(npc_id, act=3, world_state={"scene_act3_started": true})` is called.
Then: the returned `location_id` is window 0's location.
Failure: window 1's location is returned, or null is returned.

**AC-NPC-006 — `blocked_by_flag` wins when both required and blocked flags are set** `BLOCKING`
Given: a window has `required_flag: "flag_a"` and `blocked_by_flag: "flag_b"`, and both are `true` in `world_state`.
When: `get_character_location()` is called.
Then: the window evaluates to no-match; null is returned or the next window is checked.
Failure: the required flag satisfies the window despite the blocker.

**AC-NPC-007 — Missing flag in `world_state` is treated as false, not an error** `BLOCKING`
Given: a window requires `required_flag: "flag_not_yet_set"` and that key is absent from `world_state`.
When: `get_character_location()` is called.
Then: the window evaluates to no-match; no exception is thrown; the next window is evaluated normally.
Failure: the system throws a key-not-found error, or treats the missing flag as `true`.

**AC-NPC-008 — `null` `world_state` is handled gracefully** `BLOCKING`
Given: a caller passes `null` as the `world_state` argument.
When: any location query function is called.
Then: the system treats null as an empty dictionary, logs a warning, and returns results based only on windows where both `required_flag` and `blocked_by_flag` are null.
Failure: null dereference crash, or silent treatment of null as "all flags set."

**AC-NPC-009 — `get_characters_at_location` excludes departed characters** `BLOCKING`
Given: two characters share a location window for the current act; one has `is_permanently_departed: true`.
When: `get_characters_at_location(location_id, act, world_state)` is called.
Then: only the non-departed character's `npc_id` appears in the result.
Failure: the departed character appears and is rendered as present.

---

### Permanent Departure

**AC-NPC-010 — `is_character_departed()` returns `false` for an unknown `npc_id`** `BLOCKING`
Given: an `npc_id` that does not exist in the catalog.
When: `is_character_departed(unknown_npc_id)` is called.
Then: the function returns `false` and logs a warning naming the unknown ID.
Failure: the function returns `true` — the Acquisition System would bypass all gates for artworks referencing that ID.

**AC-NPC-011 — Departed character shows departure `interstitial_line`, not base availability line** `BLOCKING`
Given: a character has `is_permanently_departed: true` in their current-act definition, with a distinct departure `interstitial_line`.
When: the player initiates dialogue with that character.
Then: the departure interstitial from the departed variant is displayed.
Failure: the base availability interstitial is shown — the player receives no narrative signal that the character has permanently left.

**AC-NPC-012 — Departure is irreversible across act variants** `BLOCKING`
Given: act 2's definition has `is_permanently_departed: true`; act 3's definition (authored in error) sets `is_permanently_departed: false`.
When: the act transitions to act 3 and the catalog reloads.
Then: `is_character_departed(npc_id)` still returns `true`, an authoring error is logged, and the character remains absent from all location queries.
Failure: the character reappears in act 3.

---

### Acquisition Gate

**AC-NPC-013 — Departed artist unconditionally satisfies any acquisition gate** `BLOCKING`
Given: an artwork has `artist_relationship_gate: { npc_id: "X", min_trust: 80, required_flag: "trust_moment" }`, character X is permanently departed, and the player has `trust_stored: 30` with the required flag unset.
When: the Acquisition System evaluates the gate.
Then: `gate_satisfied` returns `true`.
Failure: the departed check is skipped — the artwork becomes permanently locked after departure.

**AC-NPC-014 — Gate evaluation uses `trust_stored`, not `trust_effective`** `BLOCKING`
Given: a gate requires `min_trust: 60`. The player has `trust_stored: 62` and `trust_effective: 54` (session noise).
When: the Acquisition System evaluates the gate.
Then: the gate is satisfied (`62 >= 60`).
Failure: the gate uses `trust_effective: 54` and returns unsatisfied — a player who earned the relationship cannot acquire the work due to a session noise fluctuation. This is an explicit NPC-3 implementation constraint, not a tuning decision.

---

### Cross-System Contracts

**AC-NPC-015 — `get_characters_by_role()` excludes departed characters** `ADVISORY`
Given: three characters have `role: "artist"`, one of whom is permanently departed.
When: `get_characters_by_role("artist")` is called.
Then: only the two non-departed characters are returned.
Failure: the departed character appears — downstream systems would process a character no longer in the narrative.

**AC-NPC-016 — Act-boundary reload does not invalidate in-flight references** `BLOCKING`
Given: the Dialogue System holds a reference to a `CharacterDefinition` while rendering. The Scene/Act System triggers a reload (queued signal, same frame).
When: the reload swaps the catalog entry.
Then: the in-flight reference remains valid for that render call. `get_character()` returns the new definition on the next call.
Failure: the in-flight reference returns null or corrupted data mid-render — portrait load fails or `display_name` is null in the speaker label.
*Note: no automated test path exists for this criterion. Requires a documented integration playtest at act transitions.*

---

### Save / Load

**AC-NPC-017 — NPC serializer writes no payload** `ADVISORY`
Given: a save is triggered during normal gameplay.
When: the NPC System's registered serializer is called.
Then: the serializer writes an empty/null payload. On load, `get_character()` returns data sourced from JSON files, not the save file.
Failure: CharacterDefinition data is written to the save file — a later patch would be silently overridden by stale saved data.

**AC-NPC-018 — Missing act-variant file at act transition does not crash** `BLOCKING`
Given: the Scene/Act System triggers an act-boundary reload, but no variant file exists at the expected path.
When: the reload is attempted.
Then: the system logs an error naming the act and expected path, retains the previously loaded definition, and does not throw.
Failure: the catalog entry is cleared (character becomes unfindable) or an unhandled exception crashes the act transition.

---

### Asset Validation

**AC-NPC-019 — Portrait asset paths resolve to existing files** `ADVISORY`
Given: a character definition specifies a `portrait_asset_root`.
When: the catalog loads (or on first Dialogue System access).
Then: all four expected portrait files (`_neutral.webp`, `_warm.webp`, `_cold.webp`, `_guarded.webp`) are confirmed to exist; any missing file generates a named warning log identifying the character ID and missing path.
Failure: a missing portrait file is not detected until the Dialogue System attempts to render it mid-session.

## Open Questions

**OQ-1 — Departure authoring mechanism and tooling**
Rule 7 specifies that departure is authored in act-specific definition variant files triggered by a catalog reload at act boundaries. How are act-variant files structured and identified? Options: (a) naming suffix convention (`marco_ruiz_act3.json` replaces `marco_ruiz.json` at act 3), (b) a single character file with an `act_variants[]` array containing per-act overrides, (c) a separate directory per act (`assets/data/characters/act3/marco_ruiz.json`). The resolution affects content pipeline, tooling, and the reload mechanism. Must be answered before the first character with a narrative departure is authored. *Owner: Technical Director + Narrative pipeline authoring.*

**OQ-2 — `angle` field quality gate enforcement**
The `angle` field is a mandatory production quality gate (Rule 4.1). The test ("could this angle produce a scene I haven't written yet?") is a human editorial judgment, not a machine check. What is the actual gate mechanism? Options: (a) writer peer review before character definition is merged, (b) producer sign-off at content milestones, (c) a structural format convention (e.g., `[want] | [behavioral expression]`) enabling partial automated validation. Without a process answer, the quality gate exists on paper only. *Owner: Narrative Director + Producer.*

**OQ-3 — `ambient_sfx_palette` resolution and audio pipeline**
The character definition owns a palette identifier; the Audio System resolves it to actual audio assets. The Audio System GDD has not been authored. The palette format, registration mechanism, and how the Dialogue System accesses it at session load must be specified in the Audio System GDD. If the Audio System is not in MVP scope, `ambient_sfx_palette` must be nullable for MVP and the Dialogue System must not require it. *Owner: Audio System GDD.*

**OQ-4 — Reputation System: do departed characters contribute to the reputation score?**
A departed character still has a `CharacterDefinition` with authored attributes. The Reputation System GDD must specify: does departure remove a character from the scoring pool, freeze their contribution at the last-known trust value, or apply a departure-event delta? This affects late-game reputation dynamics. *(Flagged from Edge Case EC-CSB-04.)*

**OQ-5 — Show Outcome System: do departed artists participate in `npc_reactions` resolution?**
An artwork's `npc_reactions` list may include a character who departed before the show. The Show Outcome GDD must specify: is the departed character's authored reaction stance applied (their opinion was already formed), ignored (they're not present), or weighted differently (absence is itself a reaction)? This is a meaningful design choice — a patron noticing the artist isn't present changes how the work is received. *(Flagged from Edge Case EC-CSB-05.)*

**OQ-6 — In-scene character sprite asset spec**
The Visual/Audio Requirements section specifies portrait and background assets. In-scene character sprites — the character visible on the location screen before the player initiates dialogue — are referenced in the UI Requirements but their path convention, format, and directory placement are not specified here. Options: (a) covered by the Location/Navigation System GDD, (b) a sub-spec of the character asset delivery spec (path analogous to portraits). Must be resolved before the Location/Navigation System GDD is authored.
