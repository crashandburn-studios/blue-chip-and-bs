# Loft / Wall Arrangement System

> **Status**: Approved ✅ 2026-05-10
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-05-10
> **Implements Pillar**: Pillar 2 — The Loft Tells Your Story

## Overview

The Loft / Wall Arrangement System is the player's physical record of the life they're living. As a data layer, it maintains a spatial registry of wall slots in the player's loft and tracks which `ArtworkItem` (if any) occupies each slot — managing the `OWNED_STORAGE ↔ OWNED_DISPLAYED` ownership transitions that determine what is hanging and what is not. As player experience, it is the moment the curation becomes real: you have the piece, you have a wall, and you make the choice.

Every slot in the loft has a fixed position and a dimension capacity. Hanging an artwork places it in that slot — the piece's `wall_slot_id` is recorded, its `ownership_state` advances to `OWNED_DISPLAYED`, and any arrival consequences fire (the deniable NPC remark for cursed pieces, the first-hang signal). Removing a piece reverses the transition. The wall can be rearranged at any time between shows — there is no scheduling or preparation cost.

What hangs on the walls at show time is what the Show Outcome System reads. Between shows, what hangs is what visiting NPCs see, comment on, and occasionally try to buy. The loft is not a menu or an inventory screen — it is a room, and the works on the walls are the conversation the room is having.

There is no arrangement score, no optimal configuration, no display that tells the player how well they've curated. Pillar 2 — *The Loft Tells Your Story* — is the system's design constraint and its promise: the wall is a self-portrait, not a puzzle to solve.

## Player Fantasy

The loft is a living argument. Not a self-portrait — arguments are ongoing, portraits are finished. What hangs on your walls at any given moment is where the argument currently stands, and it shifts every time someone walks through the door, every time the scene's temperature moves, every time you come back from a Bronx walkup with something you couldn't leave behind.

**The direct moment — the hang:** It's late. You have two pieces in storage and one open slot, and the choice is not obvious. What you put up is a statement about what you think matters — but it's also a statement about who you've been talking to this week, which movement the scene is currently treating as relevant, and what that piece will look like next to the Dominguez that's been on the left wall since Act 1. You don't see all of this clearly when you make the decision. You see it afterward, when someone walks in.

**The invisible machinery — combination and context:** Pieces talk to each other on a wall. A neo-expressionist piece next to the right graffiti work creates a dialogue neither one holds alone — a visitor reads the pairing as a position on a scene argument they're already having. A fresh hang says "I just decided this matters"; a piece that's been up since Act 1 says "this is who I am." The downtown scene's temperature shifts per act: by the time uptown money is circling in Act 4, the same graffiti piece that felt radical in Act 2 now reads as a commodity play — and someone will say so. The wall is not a static record. It's a live claim about the moment, and the moment keeps moving.

**The serendipity layer:** Sometimes a piece settles into a slot and something clicks — a quality that wasn't visible in storage is suddenly obvious in context, a character notices something they didn't say anything about last time, a thematic conversation that wasn't authored but emerged from adjacency. The 1980s downtown scene ran on this: artists believed in arrangement, in the specific physics of which works shared a room. Your loft does too. You may also find, at some point, a diagram — a scrappy illustration, a photograph of a 1978 Bronx gallery hang, a margin note in a catalogue that reads like a floor plan. Following that arrangement exactly might mean nothing. Or it might unlock something that no other configuration of pieces could have produced. The mystic end of the art world and the pragmatic end meet in your loft at 2am.

**What the player should feel:**
- *"The combination matters."* — two pieces together say something neither says alone
- *"The scene is moving and my wall is either ahead of it or behind it."* — the same wall reading differently act to act without changing it
- *"Something clicked."* — the specific, authored moment of a piece finding its right context
- *"I have to follow this diagram."* — the compulsion to recreate a found arrangement, not knowing what it produces
- *"That's not what I meant — but that's what they heard."* — consequence as meaning you made accidentally

**What the player should NOT feel:**
- *"I'm optimizing slots."* — the wall has no score; the only feedback is social
- *"I need to check what movement is popular this act."* — the scene vibe is a factor, not a checklist
- *"The diagram is a puzzle."* — arrangement discoveries are found by playing, not solved by analysis
- *"This is decoration."* — every placement decision is a claim about the world

**Design test:** When adding a new artwork, a new NPC, or a new act to the game, ask: *does the wall say something new that it wasn't saying before?* If the wall is inert — if the same configuration produces the same reactions regardless of context — the system is not doing its job. The wall should surprise the player with what it's been saying.

## Detailed Design

### Core Rules

**Rule 1 — Placement Registry**
Every displayable position in the loft is an authored `PlacementSlot` resource registered with `WallArrangementManager`. The registry is complete — only registered slots can hold displayed artworks. Each slot has: a unique `slot_id`, a `placement_type` (`wall` / `floor` / `ceiling`), a dimension capacity (`max_width` and `max_height` in slot units), an authored adjacency list (`adjacent_slot_ids`), and an authored `prominence_tier` (`focal` / `secondary` / `peripheral` — used by Show Outcome only, never surfaced to the player).

Dimension semantics vary by placement type:
- **wall**: `max_width` = canvas width, `max_height` = canvas height (visual area on the wall surface)
- **floor**: `max_width` = footprint width, `max_height` = footprint depth (room floor area occupied)
- **ceiling**: `max_width` = suspension span width, `max_height` = suspension span depth (hanging spread)

The loft begins with 6 authored slots in MVP — a mix of wall, floor, and ceiling positions reflecting the character of a working loft. The player can hang paintings, place sculptures and found objects on the floor, and suspend installations from the ceiling.

**Rule 2 — Slot Capacity**
An artwork can be placed in a slot only when: the slot is empty, and `artwork.dimensions.w ≤ slot.max_width` AND `artwork.dimensions.h ≤ slot.max_height`. A slot holds exactly one artwork. Dimension semantics match the placement type — a floor sculpture's `dimensions.h` represents its depth, not its height.

**Rule 3 — Visual Presence of All Artworks**
Every artwork in `OWNED_STORAGE` has a visual position in the loft scene — canvases leaning against walls, sculptures on the floor near a corner, rolled materials stacked by the radiator. The player can examine stored works without placing them. The loft room is the complete curation space; there is no separate storage screen.

**Rule 4 — Placing**
When the player places an artwork in an empty slot:
1. Confirm: `artwork.ownership_state == OWNED_STORAGE`, slot is empty, dimensions fit
2. Set `artwork.wall_slot_id = slot_id`, `artwork.ownership_state = OWNED_DISPLAYED`, `artwork.hung_in_act = SceneActManager.current_act`
3. Set `slot.current_artwork_id = artwork_id`, `slot.hung_in_act = current_act`
4. Fire `artwork_placed(artwork_id: StringName, slot_id: StringName, placement_type: StringName)`
5. If `artwork.cursed == true` AND `artwork.curse_revealed == false` (first-ever display): fire the authored deniable NPC remark for this piece
6. Evaluate loft reactions if any NPC is currently visiting (Rule 8)

The UI verb reflects placement type: *"hang"* for wall slots, *"place"* for floor slots, *"suspend"* for ceiling slots. All three trigger the same mechanics.

**Rule 5 — Removing**
When the player removes a placed artwork:
1. Set `artwork.wall_slot_id = &""`, `artwork.ownership_state = OWNED_STORAGE`, `artwork.hung_in_act = 0`
2. Set `slot.current_artwork_id = &""`, `slot.hung_in_act = 0`
3. Fire `artwork_removed(artwork_id: StringName)`
4. Piece returns to a visual position among stored works in the loft scene

**Rule 6 — No Scheduling Cost**
The loft can be rearranged at any time between shows — no time cost, money cost, or activity cost. The only natural limit is that NPC loft reactions fire at most once per act per NPC per condition (Rule 8). Cycling through arrangements without a visiting NPC produces no feedback; no penalty accrues.

**Rule 7 — The Four Influence Factors**
What the loft says is determined by four factors, all read by NPC loft reactions and the Show Outcome snapshot:

| Factor | What It Means | How It Enters the System |
|---|---|---|
| **Selection** | Which artworks are `OWNED_DISPLAYED` — their movement, thematic_tags, npc_reactions, controversy_level | Read directly from `ArtworkItem` Layer B |
| **Adjacency** | Which artworks share adjacent slots — per the authored adjacency graph (works across all placement types: a floor piece can be adjacent to a wall piece in the same corner) | Pre-computed from `slot.adjacent_slot_ids` at snapshot time |
| **Timing** | Whether each piece is a fresh placement (`hung_in_act == current_act`) or established | `artwork.hung_in_act` and `slot.hung_in_act` |
| **Scene vibe** | Cultural temperature of each movement: −1 (cooling / commodified), 0 (neutral), +1 (heating / rising) | World-state values per movement, set by authored act events via `SceneActManager.set_flag()` |

No single factor dominates. Placement type is part of the authored adjacency and authored NPC reactions — a ceiling suspension adjacent to two wall pieces creates a different authored reaction than a floor sculpture in the same cluster.

**Rule 8 — NPC Loft Reactions**
On every NPC loft visit, WallArrangementManager takes a snapshot of the current placement state at the moment of NPC arrival — the player cannot rearrange mid-visit. Three authored reaction types evaluate against this snapshot:

- **`loft_reaction`** — General observation about the loft as a space. May fire on many visits. No world_state flag. Example: *"You got something new on the ceiling. That's a choice."*
- **`loft_resonance`** — NPC notices a specific quality of the arrangement (adjacency pairing, timing signal, scene vibe context, or the combination of placement types). Fires at most once per act per NPC per condition. Writes a world_state flag, unlocking downstream Dialogue System branches.
- **`arrangement_unlock`** — NPC recognizes a condition matching an active ArrangementClue. Fires exactly once per clue per playthrough. Writes a world_state flag and opens a named dialogue session.

All loft reaction data lives in `CharacterDefinition.loft_reactions: Array[LoftReaction]`. Each `LoftReaction` specifies: a predicate over the snapshot (which may reference `placement_type` as a condition — "only if there is at least one floor piece"), a reaction_type, a dialogue reference, and a `fires_once` flag. No per-artwork adjacency pairs exist — all resonance is authored through specific NPCs.

*Cross-GDD note: Applied 2026-05-10 — NPC/Character GDD Layer G added with `loft_reactions: Array[LoftReaction]` (X-LW-1).*

**Rule 9 — Serendipity Clicks**
A "click" is an authored `loft_resonance` reaction felt through a character saying something they've never said before. No UI signal distinguishes it. The world_state flag it writes creates consequences in future dialogue sessions. The placement type of the triggering piece may be part of the authored condition — a floor sculpture creating an unexpected pairing with a ceiling mobile can produce a reaction neither piece produces on a wall alone.

**Rule 10 — ArrangementClues**
Certain `ArtworkItem` resources carry an optional `arrangement_clue` payload in Layer B. When such a piece is in `OWNED_DISPLAYED` state and the player examines it, the inspect panel reveals a clue embedded in the artwork — a diagram, a floor plan, a photograph of a past arrangement. Clues may specify placement types: *"two canvases on the north wall, one floor piece beneath them."* Following the diagram means placing works in their correct spatial register — a condition requiring a floor piece cannot be satisfied by a wall-hung work of the same movement.

An ArrangementClue is matched by: movement category, dimension range, optional thematic tags, and optional `placement_type`. Subset match applies — the wall may hold more works than the clue requires. Evaluation occurs at NPC visit arrival (Rule 8).

**Rule 11 — Show Outcome Snapshot**
At show time, WallArrangementManager builds a `WallSnapshot` (see Formulas) and delivers it to Show Outcome. The snapshot includes: all `OWNED_DISPLAYED` artworks with social metadata, `hung_in_act`, and `placement_type`; pre-computed adjacency pairs; current movement temperature per movement; slot prominence tiers. Show Outcome may weight placement type differently — a floor sculpture is a different kind of statement than a wall-hung canvas of equal dimensions.

**Rule 12 — Slot Expansion**
The loft begins with 6 authored placement slots. At an authored narrative trigger in Act 3 or later, the slot set expands to 9–10 slots — additional wall space, a new floor area, or a cleared ceiling. This is delivered as an authored loft scene update; no explicit system event.

---

### States and Transitions

The system has no top-level state machine. The loft is always accessible and always in a consistent state. Per-artwork states are managed by the Artwork System; the Loft/Wall system owns slot occupancy.

**Per-slot states:**

| State | Description |
|---|---|
| `EMPTY` | No artwork assigned. `current_artwork_id = &""`, `hung_in_act = 0`. Available for any artwork that fits. |
| `OCCUPIED` | An artwork is displayed. `current_artwork_id` holds the artwork id; `hung_in_act` holds the act when it was placed. |

**Per-artwork display states** (owned by Artwork System, transitioned by Loft/Wall):

| Transition | Trigger | Guard | Side Effects |
|---|---|---|---|
| `OWNED_STORAGE → OWNED_DISPLAYED` | Player places piece | Slot empty; dimensions fit | Sets slot OCCUPIED; sets `hung_in_act`; fires `artwork_placed`; triggers cursed first-display remark if applicable; evaluates loft reactions if NPC present |
| `OWNED_DISPLAYED → OWNED_STORAGE` | Player removes piece | — | Sets slot EMPTY; clears `hung_in_act`; fires `artwork_removed`; piece returns to visual storage position in loft scene |

**NPC visit evaluation:**

| Event | What Happens |
|---|---|
| NPC arrives at loft | Snapshot taken immediately. `loft_reaction`, `loft_resonance`, `arrangement_unlock` evaluated against snapshot. Reactions fire in order. |
| Player rearranges mid-visit | Ignored for reaction evaluation. The snapshot at arrival is the one that counts. |
| Act boundary | `act_boundary_entered` received. All `fires_once_per_act` reaction eligibility resets. NPC reactions authored for the new act become active. |

---

### Interactions with Other Systems

**→ Artwork System (primary dependency, bidirectional)**
- Reads: `dimensions`, `visual_asset`, `thematic_tags`, `npc_reactions`, `movement`, `controversy_level`, `commercial_appeal`, `street_cred`, `cursed`, `curse_effects`, `arrangement_clue` (Layer B); `ownership_state`, `curse_revealed` (Layer C)
- Writes: `wall_slot_id`, `ownership_state` (`OWNED_STORAGE ↔ OWNED_DISPLAYED`), `hung_in_act` (Layer C — added 2026-05-10, X-LW-2)
- Does **NOT** write `current_location`. That field is set by Transport System on delivery and by Scene/Act System on debt collection. An artwork in `OWNED_STORAGE` or `OWNED_DISPLAYED` state remains at the loft regardless of which state — Loft/Wall never needs to update its physical location.

**→ NPC / Character System (read, for visit presence and reaction evaluation)**
- Calls `NPCSystem.get_characters_at_location(&"players_loft", current_act)` to determine who is present when a placement or removal occurs or a visit begins
- Reads `CharacterDefinition.loft_reactions[]` (renamed from `wall_reactions[]` — X-LW-1) to evaluate which reactions apply
- NPC System does not read Loft/Wall state directly — all loft context is passed via the snapshot

**→ Scene / Act System (coordinator)**
- Reads `SceneActManager.current_act` for `hung_in_act` writes and timing evaluation
- Reads movement temperature world_state values via `SceneActManager.has_flag()` per movement
- Calls `SceneActManager.set_flag(flag_event, flag_entity)` when `loft_resonance` or `arrangement_unlock` reactions fire
- Listens to `SceneActManager.act_boundary_entered` to reset per-act reaction eligibility

**→ Show Outcome System** *(GDD not yet authored — interface provisional)*
- Receives `WallSnapshot` at show-start, including `placement_type` per displayed artwork. Show Outcome does not call WallArrangementManager at show time — it consumes the snapshot only.

**→ Dialogue System (indirect, one-way)**
- World_state flags written by `loft_resonance` and `arrangement_unlock` unlock interstitial dialogue branches and advance NPC relationship arcs in future sessions

**→ UI System (consumer)**
- Listens to `artwork_placed` and `artwork_removed` signals to update loft scene rendering
- Calls `WallArrangementManager.get_placement_state()` on loft scene load for initial render
- Drives artwork inspect panel from player interaction with placed and stored works in the loft scene; verb label (`hang` / `place` / `suspend`) driven by target slot's `placement_type`

**WallArrangementManager API (summary)**

| Method | Signature | Returns | Callers |
|---|---|---|---|
| `build_snapshot` | `() -> WallSnapshot` | Ephemeral `WallSnapshot` (RefCounted) | Show Outcome, ArrangementClue evaluation |
| `get_placement_state` | `() -> Dictionary[StringName, StringName]` | slot_id → artwork_id for all occupied slots | UI System (initial render) |
| `get_slot_for_artwork` | `(artwork_id: StringName) -> PlacementSlot` | The `PlacementSlot` the artwork currently occupies, or `null` if not displayed | Formula LW-1 (`matches_condition()`) |
| `evaluate_arrangement_unlocks` | `(snap: WallSnapshot) -> void` | — | Show Outcome at show-start; iterates all NPC `loft_reactions`, runs LW-1 on unfired `arrangement_unlock` reactions, fires matching ones |

*`artwork_placed(artwork_id: StringName, slot_id: StringName, placement_type: StringName)` and `artwork_removed(artwork_id: StringName)` are the system's outbound signals.*

## Formulas

### Schema LW-S1 — PlacementSlot (Resource)

`PlacementSlot` is an authored `Resource` subclass. All Layer A fields are set in the Godot Inspector and committed to the repository. Layer B fields are runtime state managed by `WallArrangementManager`.

**Layer A — Identity and Spatial (authored, immutable at runtime)**

| Field | Type | Notes |
|---|---|---|
| `slot_id` | `StringName` | Unique per loft. e.g. `&"north_wall_a"`, `&"floor_corner_east"` |
| `placement_type` | `StringName` (`@export_enum "wall","floor","ceiling"`) | Determines dimension semantics and UI verb |
| `max_width` | `int` (1–4 slot units) | Canvas width (wall), footprint width (floor), suspension span width (ceiling) |
| `max_height` | `int` (1–4 slot units) | Canvas height (wall), footprint depth (floor), suspension span depth (ceiling) |
| `adjacent_slot_ids` | `Array[StringName]` | Authored adjacency list. Must be symmetric — if A lists B, B must list A. Adjacency crosses placement types (a floor piece can be adjacent to a wall piece in the same corner). |
| `prominence_tier` | `StringName` (`@export_enum "focal","secondary","peripheral"`) | Used by Show Outcome only. Never surfaced to player. |

**Layer B — Runtime State (managed by WallArrangementManager)**

| Field | Type | Initial Value | Notes |
|---|---|---|---|
| `current_artwork_id` | `StringName` | `&""` | Empty string = slot is `EMPTY` |
| `hung_in_act` | `int` | `0` | Act when this slot was last filled. `0` = never filled, or slot is currently empty. |

*`hung_in_act` on the slot records when the slot was last assigned. This is distinct from `artwork.hung_in_act` on `ArtworkItem` Layer C, which records the act when the piece was most recently placed (continuous display tenure from the player's curation perspective).*

---

### Schema LW-S2 — LoftReaction and LoftReactionCondition

`LoftReaction` is a typed entry in `CharacterDefinition.loft_reactions: Array[LoftReaction]`. All reaction data is authored per NPC — no global reaction registry exists. Loft reactions fire only during informal NPC visits to the player's loft, not at shows (handled by Show Outcome System) and not at social events (handled by the Social Events System when designed — see Open Questions).

*Cross-GDD note: Field was authored as `wall_reactions[]` in the NPC/Character GDD. Must be renamed to `loft_reactions[]` — X-LW-1.*

**LoftReaction**

| Field | Type | Notes |
|---|---|---|
| `reaction_type` | `StringName` | `&"loft_reaction"`, `&"loft_resonance"`, or `&"arrangement_unlock"` |
| `condition` | `LoftReactionCondition` | Predicate evaluated against the arrival snapshot |
| `dialogue_session_id` | `StringName` | Dialogue session to open when this reaction fires |
| `reaction_line_id` | `StringName` | Specific line within the session (for `loft_reaction` one-off remarks) |
| `fires_once_per_act` | `bool` | Default: `true`. Eligibility resets at `act_boundary_entered`. |
| `fires_once_per_playthrough` | `bool` | Default: `false`. Set `true` for `arrangement_unlock` reactions. |
| `flag_event` | `StringName` | World_state flag to write on fire. Empty for `loft_reaction` (no flag). |
| `flag_entity` | `StringName` | Entity context for the flag (NPC id, movement name, etc.) |
| `clue_id` | `StringName` | Required for `arrangement_unlock` — the `ArrangementClue.clue_id` this reaction unlocks |

**LoftReactionCondition**

All fields are optional. Omitted fields apply no constraint. All present constraints are AND-joined.

| Field | Type | Meaning |
|---|---|---|
| `min_displayed_count` | `int` | Minimum total artworks in `OWNED_DISPLAYED` |
| `min_movement_counts` | `Dictionary[StringName, int]` | Minimum count of displayed pieces per named movement |
| `required_adjacent_movements` | `Array[Array[StringName]]` | Each inner array is a movement pair that must share at least one adjacency edge. e.g. `[["graffiti", "neo_expressionism"]]` |
| `requires_fresh_placement` | `bool` | At least one displayed piece must have `hung_in_act == current_act` |
| `requires_established` | `bool` | At least one displayed piece must have `hung_in_act < current_act` |
| `required_movement_temperature` | `Dictionary[StringName, int]` | Movement name → required temperature (−1, 0, or +1) |
| `min_floor_pieces` | `int` | Minimum displayed artworks with `placement_type == &"floor"` |
| `min_ceiling_pieces` | `int` | Minimum displayed artworks with `placement_type == &"ceiling"` |
| `min_wall_pieces` | `int` | Minimum displayed artworks with `placement_type == &"wall"` |
| `clue_id` | `StringName` | For `arrangement_unlock`: the `ArrangementClue.clue_id` that must be matched (uses Formula LW-1) |

---

### Schema LW-S3 — ArrangementClue (embedded in ArtworkItem Layer B)

An `ArrangementClue` is an optional payload on `ArtworkItem`. When the clue-artwork is in `OWNED_DISPLAYED` and the player examines it, the inspect panel reveals the embedded clue text. The clue-artwork must itself be displayed for the arrangement condition to evaluate.

*Cross-GDD note: Applied 2026-05-10 — `ArtworkItem` Layer B gained `arrangement_clue: ArrangementClue = null` (X-LW-3).*

**ArrangementClue**

| Field | Type | Notes |
|---|---|---|
| `clue_id` | `StringName` | Matches `LoftReaction.clue_id` on the NPC that fires the unlock |
| `inspect_reveal_text` | `String` | 20–80 words. Written as in-world text (caption, note, diagram label). Revealed in the artwork inspect panel when the piece is displayed and examined. |
| `slot_conditions` | `Array[ClueSlotCondition]` | Conditions that must be satisfied by the displayed set. Subset match — the wall may hold more pieces than the clue requires. |

**ClueSlotCondition**

| Field | Type | Notes |
|---|---|---|
| `required_placement_type` | `StringName` | `&"wall"`, `&"floor"`, `&"ceiling"`, or `&""` (any placement type) |
| `required_movement` | `StringName` | Movement category, or `&""` (any movement) |
| `min_width` | `int` | Minimum `dimensions.w` of the satisfying artwork. `0` = no constraint. |
| `max_width` | `int` | Maximum `dimensions.w`. `0` = no constraint. |
| `min_height` | `int` | Minimum `dimensions.h`. `0` = no constraint. |
| `max_height` | `int` | Maximum `dimensions.h`. `0` = no constraint. |
| `required_tags` | `Array[StringName]` | All listed tags must be present in `artwork.thematic_tags`. Empty = no constraint. |

*All non-empty constraints are AND-joined. See Formula LW-1 for the full matching algorithm.*

---

### Schema LW-S4 — WallSnapshot (RefCounted, ephemeral)

`WallSnapshot` is an ephemeral `RefCounted` object built on demand by `WallArrangementManager.build_snapshot()`. It is never persisted to disk. Consumed by Show Outcome at show-start and by `arrangement_unlock` evaluation at NPC arrival. Garbage-collected after use.

**WallSnapshot**

| Field | Type | Notes |
|---|---|---|
| `act_at_show` | `int` | `SceneActManager.current_act` at snapshot time |
| `movement_temperature` | `Dictionary[StringName, int]` | Movement name → temperature (−1, 0, +1) for all authored movements |
| `entries` | `Array[SnapshotEntry]` | One entry per occupied slot, in no guaranteed order |

**SnapshotEntry (inner class)**

| Field | Type | Notes |
|---|---|---|
| `artwork_id` | `StringName` | `artwork.artwork_id` |
| `artwork` | `ArtworkItem` | Direct reference (not a copy — snapshot is ephemeral, reference is safe) |
| `hung_in_act` | `int` | `artwork.hung_in_act` at snapshot time |
| `placement_type` | `StringName` | `slot.placement_type` for the slot this artwork occupies |
| `prominence_tier` | `StringName` | `slot.prominence_tier` for the slot |
| `adjacent_artwork_ids` | `Array[StringName]` | Pre-computed: `artwork_id` values of all artworks occupying adjacent slots. Empty strings excluded. |

*`adjacent_artwork_ids` is pre-computed at snapshot time (see Formula LW-2) so Show Outcome and reaction evaluation do not re-traverse the slot graph.*

---

### Formula LW-1 — ArrangementClue Match

**Purpose**: Determine whether the currently displayed set satisfies a specific `ArrangementClue`.

**Inputs**:
- `clue: ArrangementClue` — the clue to evaluate
- `clue_artwork_id: StringName` — the `artwork_id` of the artwork carrying this clue (must be in `OWNED_DISPLAYED`)
- `displayed: Array[ArtworkItem]` — all artworks currently in `OWNED_DISPLAYED`

**Algorithm**:

```gdscript
func is_arrangement_matched(clue, clue_artwork_id, displayed) -> bool:
    # Guard: clue-artwork must itself be displayed
    if not displayed.any(func(a): return a.artwork_id == clue_artwork_id):
        return false

    # Subset match: each ClueSlotCondition must be satisfied by a distinct artwork
    var unmatched := clue.slot_conditions.duplicate()
    var used_artwork_ids: Dictionary[StringName, bool] = {}

    for artwork in displayed:
        var i := 0
        while i < unmatched.size():
            var cond := unmatched[i]
            if matches_condition(artwork, cond) and artwork.artwork_id not in used_artwork_ids:
                unmatched.remove_at(i)
                used_artwork_ids[artwork.artwork_id] = true
                break
            i += 1

    return unmatched.is_empty()


func matches_condition(artwork: ArtworkItem, cond: ClueSlotCondition) -> bool:
    if cond.required_placement_type != &"":
        var slot := WallArrangementManager.get_slot_for_artwork(artwork.artwork_id)
        if slot.placement_type != cond.required_placement_type:
            return false
    if cond.required_movement != &"" and artwork.movement != cond.required_movement:
        return false
    if cond.min_width > 0 and artwork.dimensions.w < cond.min_width: return false
    if cond.max_width > 0 and artwork.dimensions.w > cond.max_width: return false
    if cond.min_height > 0 and artwork.dimensions.h < cond.min_height: return false
    if cond.max_height > 0 and artwork.dimensions.h > cond.max_height: return false
    for tag in cond.required_tags:
        if tag not in artwork.thematic_tags: return false
    return true
```

**Properties**:
- **Subset match**: The displayed set may contain more artworks than the clue requires. Any satisfying subset triggers the match.
- **Distinct matching**: Each `ClueSlotCondition` is satisfied by at most one artwork. An artwork satisfying condition A cannot simultaneously satisfy condition B.
- **Clue-artwork may count**: The clue-carrying artwork may satisfy one of its own `slot_conditions` if its attributes match.
- **Commutative**: Result does not depend on the order of `displayed`.
- **Evaluation timing**: Called at NPC visit arrival (via `LoftReactionCondition.clue_id`) and at show-start (for `arrangement_unlock` reactions that have not yet fired).

**Example**: Clue has two `ClueSlotConditions` — one requiring a `graffiti` piece on a `wall`, and one requiring any `floor` piece. The player has three wall paintings (one graffiti) and one floor sculpture displayed. The graffiti wall piece satisfies condition 1; the floor sculpture satisfies condition 2; the match is `true`. Removing the floor sculpture → condition 2 unsatisfied → `false`.

---

### Formula LW-2 — Snapshot Assembly

**Purpose**: Build a `WallSnapshot` from current loft state on demand.

**Inputs**: None. Reads `WallArrangementManager` internal slot registry and `SceneActManager` world_state.

**Algorithm**:

```gdscript
func build_snapshot() -> WallSnapshot:
    var snap := WallSnapshot.new()
    snap.act_at_show = SceneActManager.current_act

    # Movement temperatures — read from world_state flags
    for movement in known_movements:  # authored constant list
        var temp := 0
        if SceneActManager.has_flag(&"scene_temp_positive", movement):
            temp = 1
        elif SceneActManager.has_flag(&"scene_temp_negative", movement):
            temp = -1
        snap.movement_temperature[movement] = temp

    # Build one SnapshotEntry per occupied slot
    for slot in registered_slots:
        if slot.current_artwork_id == &"":
            continue
        var artwork := ArtworkSystem.get_artwork(slot.current_artwork_id)
        var entry := SnapshotEntry.new()
        entry.artwork_id = slot.current_artwork_id
        entry.artwork = artwork
        entry.hung_in_act = artwork.hung_in_act
        entry.placement_type = slot.placement_type
        entry.prominence_tier = slot.prominence_tier

        # Pre-compute adjacency — lookup each adjacent slot's current occupant
        entry.adjacent_artwork_ids = []
        for adjacent_id in slot.adjacent_slot_ids:
            var adj_slot := get_slot(adjacent_id)
            if adj_slot.current_artwork_id != &"":
                entry.adjacent_artwork_ids.append(adj_slot.current_artwork_id)

        snap.entries.append(entry)

    return snap
```

**Complexity**: O(slots × max_adjacency_degree). MVP: 6 slots × adjacency degree ≤ 3 = ≤ 18 adjacency lookups. At 10 slots (post-expansion): ≤ 30. Always computed fresh — no caching.

**World_state flag convention** (for movement temperature reads):
- Heating / rising: `SceneActManager.set_flag(&"scene_temp_positive", movement_name)`
- Cooling / commodified: `SceneActManager.set_flag(&"scene_temp_negative", movement_name)`
- Neutral (default): neither flag set → temperature reads as `0`
- Flags are set by authored act-boundary event scripts via `SceneActManager`. The Loft/Wall system reads these flags but never writes them.

## Edge Cases

**E1 — Dimension mismatch: no gate, no warning**
The only placement check is `artwork.dimensions.w ≤ slot.max_width AND artwork.dimensions.h ≤ slot.max_height`. If no available slot fits, the player cannot place the artwork — UI shows all slots as unavailable. No error is thrown; the piece stays in `OWNED_STORAGE` with its visual position in the loft scene. The slot expansion in Act 3+ may eventually make an oversized piece placeable.

**E2 — Any artwork type can occupy any slot type**
`PlacementSlot.placement_type` constrains dimension semantics and UI verb but does not restrict which artworks can be placed there. A 2D canvas may occupy a floor slot (leaning against a low platform). A small sculpture may occupy a wall slot (mounted on a bracket). The dimension check is the only hard gate. Curatorial strangeness is the player's choice — NPC reactions may reflect it.

**E3 — Cursed piece re-hang after reveal**
Rule 4 fires the deniable NPC remark only when `artwork.cursed == true AND artwork.curse_revealed == false`. If a cursed piece is removed and later re-hung, `curse_revealed` is already `true` (set at first hang) — the remark does not repeat. `hung_in_act` resets on removal and is set fresh on re-hang, so the piece reads as a fresh placement for timing purposes.

**E4 — NPC arrives with empty loft**
If no artworks are in `OWNED_DISPLAYED` at arrival, the snapshot has 0 entries. No `loft_resonance` or `arrangement_unlock` can satisfy their conditions. A `loft_reaction` with no display constraints (`min_displayed_count = 0`) may still fire — an NPC remarking on bare walls is a valid authored case.

**E5 — Two NPCs arrive simultaneously**
Each NPC takes an independent snapshot at their own arrival event. Both snapshots capture the same loft state. Reactions evaluate independently per NPC with no shared state or arbitration. Both can fire in the same visit without conflict.

**E6 — Player rearranges after NPC arrival**
Once an NPC has arrived, the snapshot is fixed for that visit. Placements or removals during the visit have no effect on the current NPC's reaction evaluation. The snapshot at arrival is the authoritative record (Rule 8). This prevents exploitation of mid-visit rearrangement.

**E7 — ArrangementClue with no slot_conditions**
A clue where `slot_conditions` is empty would trivially match whenever the clue-artwork is displayed. Authors must not create zero-condition clues. Authoring guard: `clue.slot_conditions.size() >= 1`. If a zero-condition clue reaches evaluation, it is treated as unmatched and a warning is logged.

**E8 — More slot_conditions than displayed artworks**
If `clue.slot_conditions.size() > displayed.size()`, distinct matching is impossible by pigeonhole. Formula LW-1 returns `false` without full iteration — the loop exhausts displayed artworks before `unmatched` empties.

**E9 — Clue-artwork removed before NPC visit**
Formula LW-1's first guard requires the clue-artwork to be in `OWNED_DISPLAYED`. If the player removes it between discovering the clue and the next NPC visit, the match evaluates to `false`. The player must re-display the clue-artwork. The `arrangement_unlock` does not fire until both the clue-artwork is up and the slot_conditions are satisfied.

**E10 — Act boundary while artworks are displayed**
`hung_in_act` on displayed artworks does not update at act boundaries. It records the act in which the piece was most recently placed and holds that value until the piece is removed. A piece placed in Act 1 and still displayed in Act 3 has `hung_in_act = 1`. The timing factor (`hung_in_act < current_act`) correctly reads as "established" for such pieces.

**E11 — Slot expansion (Act 3+) with full arrangement**
When the narrative trigger fires and new slots are added, existing placements are undisturbed. New slots begin `EMPTY` with `current_artwork_id = &""` and `hung_in_act = 0`. If a stored piece that previously exceeded all slot capacities now fits in a new larger slot, it becomes placeable immediately — no additional player action required.

**E12 — Save/load slot assignment**
On save: `WallArrangementManager` serializes slot assignments (which `artwork_id` occupies which `slot_id`), discovered `clue_id` set, and fired `arrangement_unlock` id set. Adjacency, slot capacities, and `placement_type` are NOT saved — they are re-read from authored `PlacementSlot` resources on load. On load: slot Layer B state is restored from the saved assignment map. Artwork `ownership_state` and `hung_in_act` are restored by the Artwork System. Both systems must complete their restore before loft scene rendering initializes.

**E13 — WallSnapshot is single-use at show time**
Show Outcome receives the `WallSnapshot` once at show-start and holds a reference for show resolution. After resolution, the reference is released and the object is garbage-collected. If Show Outcome needs loft state again (e.g., for a post-show epilogue), it must request a fresh snapshot via `WallArrangementManager.build_snapshot()`.

## Dependencies

### Upstream (this system depends on)

**Artwork System** (`design/gdd/artwork-system.md`) — Primary dependency, bidirectional.
- Reads from Layer A: `artwork_id`, `dimensions`, `visual_asset`, `movement`, `thematic_tags`, `npc_reactions`, `controversy_level`, `commercial_appeal`, `street_cred`, `cursed`, `curse_effects`, `arrangement_clue`
- Reads from Layer B: `asking_price` (not directly, but for display in inspect panel)
- Reads from Layer C: `ownership_state`, `curse_revealed`
- Writes to Layer C: `wall_slot_id`, `ownership_state` (OWNED_STORAGE ↔ OWNED_DISPLAYED), `hung_in_act`
- Cross-GDD additions required: `hung_in_act: int = 0` on Layer C (X-LW-2); `arrangement_clue: ArrangementClue = null` on Layer B (X-LW-3)
- Artwork System does not call WallArrangementManager — the dependency is one-directional at call time (Loft/Wall writes to Artwork state; Artwork is not notified of slot changes)

**NPC / Character System** (`design/gdd/npc-character.md`) — Read-only.
- Calls `NPCSystem.get_characters_at_location(&"players_loft", current_act)` to determine visit presence
- Reads `CharacterDefinition.loft_reactions: Array[LoftReaction]` for reaction evaluation
- NPC System does not read Loft/Wall state directly — all loft context passes via the snapshot
- Cross-GDD field rename required: `wall_reactions[]` → `loft_reactions[]` on CharacterDefinition (X-LW-1)

**Scene / Act System** (`design/gdd/scene-act.md`) — Coordinator.
- Reads `SceneActManager.current_act` for `hung_in_act` writes and timing evaluation
- Reads movement temperature world_state flags via `SceneActManager.has_flag()` per movement
- Calls `SceneActManager.set_flag(flag_event, flag_entity)` when `loft_resonance` or `arrangement_unlock` reactions fire
- Listens to `SceneActManager.act_boundary_entered` to reset per-act reaction eligibility

### Downstream (this system is depended on by)

**Show Outcome System** (`design/gdd/show-outcome.md` ✅ *authored 2026-05-23*) — Consumer.
- Receives `WallSnapshot` at show-start via `WallArrangementManager.build_snapshot()`
- Show Outcome reads snapshot fields but calls no other WallArrangementManager methods at show time
- Interface confirmed in Show Outcome GDD: reads `SnapshotEntry.artwork`, `hung_in_act`, `placement_type`, `prominence_tier`, `adjacent_artwork_ids`; `WallSnapshot.act_at_show`, `movement_temperature`

**UI System** (`design/gdd/ui-system.md` ✅ *authored 2026-05-24*) — Consumer.
- Listens to `artwork_placed` and `artwork_removed` signals for loft scene rendering updates
- Calls `WallArrangementManager.get_placement_state()` on loft scene load for initial render
- Reads `slot.placement_type` to determine UI verb (`hang` / `place` / `suspend`) and placement affordances
- Drives the artwork inspect panel from player interaction with both placed and stored works in the loft scene

**Dialogue System** (`design/gdd/dialogue-system.md`) — Indirect, one-way.
- World_state flags written by `loft_resonance` and `arrangement_unlock` reactions unlock interstitial dialogue branches and advance NPC relationship arcs in future sessions
- Dialogue System reads flags via `SceneActManager.has_flag()` — no direct dependency on WallArrangementManager

### Peer / Infrastructure

**Save / Load System** (`design/gdd/save-load.md` ✅ *authored 2026-05-24*)
- WallArrangementManager must call `SaveSystem.register_serializer("artwork_state", serialize, deserialize)` on init (ADR-0002 pattern)
- Serialization payload: slot assignment map + discovered clue_ids + fired arrangement_unlock ids
- Authored slot data (adjacency, capacity, placement_type, prominence_tier) is not serialized — it is stable authored data re-read on load from `PlacementSlot` resources

## Tuning Knobs

All values below are authored constants or per-authored-resource fields. None are computed at runtime.

| Knob | Current Value | Safe Range | Gameplay Effect |
|---|---|---|---|
| **MVP slot count** | 6 | 4–8 | Fewer slots: tighter editorial tension, every piece counts. More slots: more room to experiment, dilutes consequence per placement. |
| **Post-expansion slot count** | 9–10 | 8–12 | Controls how many simultaneous displayed works the player can maintain in Act 3+. Too many and the wall becomes a gallery rather than a loft. |
| **Expansion trigger act** | Act 3 | Act 2–4 | How long the player lives with the 6-slot constraint. Earlier: more room sooner, less tension. Later: constraint runs deeper into the story. |
| **`prominence_tier` distribution** | 1 focal, 2–3 secondary, 2–3 peripheral (per authored slot set) | Authoring judgment | Only matters to Show Outcome weighting. Does not affect NPC loft reactions. |
| **Movement temperature range** | −1 / 0 / +1 (three states) | Fixed — do not expand | A binary or four-state model either loses nuance or becomes too complex for authored act events to manage. Three states is the ceiling for legible authoring. |
| **`fires_once_per_act` default** | `true` | Fixed for `loft_resonance` and `arrangement_unlock` | Prevents reaction farming. `loft_reaction` type may use `false` for ambient remarks that can repeat. |
| **`inspect_reveal_text` word count** | 20–80 words | 15–100 | Too short: clue feels thin. Too long: breaks the diegetic fiction (a photograph caption is not an essay). |
| **Adjacency degree per slot** | ≤ 3 (authored) | 1–4 | Higher degree: more resonance opportunities, more complex authored combinations. Lower: cleaner but fewer emergent pairings. O(slots × degree) for snapshot assembly — always fast. |
| **`slot_conditions` count per ArrangementClue** | 2–4 recommended | 1–6 | Too few: clue feels vague. Too many: approaches a fetch quest. 2–3 is the sweet spot for "this specific arrangement" without wiki-solving. |

**What should NOT be tuned without a design review:**
- The adjacency graph itself (adds/removes resonance opportunities; requires re-review of all authored NPC reactions that reference specific movement pairings)
- The three loft_reaction types (adding a fourth type touches the Dialogue System interface contract)
- The world_state flag naming convention (`scene_temp_positive.[movement]` / `scene_temp_negative.[movement]`) — changing this breaks all authored act-boundary scripts

## Visual/Audio Requirements

### Visual

**Loft scene layout**
The loft is a persistent authored scene containing all placement slots and all storage positions. Wall slots are visible as lit surface areas. Floor slots are marked by the physical space they occupy (a corner, a pedestal area, a rug zone). Ceiling slots are indicated by a hanging point or beam. All slot markers are diegetic — no UI overlays on empty slots in the default view; slot affordances appear only when the player is in placement mode.

**Stored artwork visual positions**
Every `OWNED_STORAGE` artwork has a fixed authored resting position in the loft scene: canvases lean against walls or radiators; sculptures occupy corners or tabletops; rolled materials are stacked near the door. Visual positions are authored per artwork category (canvas, sculpture, installation, textile). They do not need to be unique per individual artwork — two canvases can share a "leaning against the north wall" visual cluster.

**Placement state rendering**
On `artwork_placed`: the artwork's `visual_asset` appears in the slot at its authored position (wall-mounted, floor-standing, or ceiling-suspended). On `artwork_removed`: the slot returns to empty; the piece reappears in its storage visual position. Both transitions can use a simple fade or appear/disappear — no physics or animation is required for MVP.

**Placement mode affordances**
When the player enters placement mode (selecting a stored piece to hang/place/suspend): available slots highlight with a colored overlay indicating fit (green = fits, red = too large). Slot type verb appears as a label on hover. The player selects the slot to confirm placement. Confirmation shows the piece in position before committing (preview before place).

**Artwork inspect panel**
Player can click any displayed or stored artwork to open an inspect panel: artwork name, movement, dimensions, and a short description. For displayed artworks with an `arrangement_clue` and `artwork.ownership_state == OWNED_DISPLAYED`: the `inspect_reveal_text` appears as an additional panel section (the clue embedded in the work). The reveal is diegetic — formatted as if it is part of the artwork's own label, caption, or physical marking.

### Audio

**Placement sounds**
- Hang (wall): soft thud and settle — canvas or frame meeting wall
- Place (floor): heavier thunk — weight meeting floor surface; distinct from hang
- Suspend (ceiling): light metallic or wood creak — wire or cord taking weight
- Remove (any type): reverse of placement — brief scrape/lift sound

**Loft ambient**
The loft has a persistent ambient audio layer (street noise, building hum, occasional distant siren — period-appropriate 1980s downtown Manhattan). Ambient layer does not change based on wall contents. Scene / Act System controls ambient intensity per act (not this system).

**NPC reaction audio**
No dedicated audio cue for `loft_resonance` or `arrangement_unlock` reactions. These surface as dialogue — the Dialogue System owns audio for conversation. No UI alert sound when a reaction fires. The absence of a dedicated signal is intentional: the reaction should feel like natural conversation, not a notification.

## UI Requirements

### Screens and Surfaces

**Loft Room Scene** (primary surface)
The loft is not a separate "management screen" — it is a room the player is in. Navigation within the loft (moving between wall areas, examining stored pieces) uses the same point-and-click navigation as any other location. There is no modal "loft management UI."

**Placement Mode** (overlay on loft scene)
Triggered when the player selects a stored artwork with the intent to place it.
- Available slots highlight with fit indicator (green = fits; red = too large for slot)
- Each slot shows its placement verb label: `Hang here`, `Place here`, `Suspend here` (matches `slot.placement_type`)
- Player clicks a highlighted slot to confirm placement
- Preview: artwork appears in the slot at reduced opacity before the player confirms (a brief "see how it looks" moment before committing)
- Cancel: clicking away from all slots or pressing Escape exits placement mode without changes

**Artwork Inspect Panel** (overlay on loft scene)
Triggered by clicking any displayed or stored artwork.
- Displayed: artwork name, movement, dimensions, short description
- For displayed artworks with an `arrangement_clue`: an additional section appears below the standard description showing `inspect_reveal_text` — formatted as in-world text (label, caption, margin note). This section is only visible when the piece is `OWNED_DISPLAYED` (not in storage).
- Remove button (displayed artworks only): triggers Rule 5 removal flow
- Close button or click-away dismisses the panel

**No inventory screen**
There is no separate inventory or storage management view. All owned artworks are accessible within the loft scene — stored pieces are visible in their authored resting positions. The player navigates to them in the room and clicks to interact.

**No arrangement score display**
No UI element communicates arrangement quality, slot utilization, or optimal configuration. The only feedback channel is NPC dialogue. Any UI element that could imply scoring would violate Pillar 2 (The Loft Tells Your Story).

**Slot count display**
A small ambient indicator (not a prominent HUD element) showing occupied / total slots may appear in the loft scene during placement mode — e.g., "4 / 6 works displayed" as a soft label near the loft entrance. This is informational only; it communicates that more pieces can be hung, not that more should be.

### Input Requirements

- All loft interactions are mouse-driven (point-and-click)
- Placement mode must have a clear keyboard escape (Esc = cancel)
- Artwork inspect panel must have a clear dismiss affordance (click away, or close button)
- Placement slot selection must have a sufficient click target area — slots are physical surfaces in the scene, not small hitboxes

## Acceptance Criteria

**AC-LW-1 — Slot placement (wall)**
Given an `OWNED_STORAGE` artwork whose `dimensions.w ≤ slot.max_width` AND `dimensions.h ≤ slot.max_height` for an empty wall slot: when the player places it, `artwork.ownership_state == OWNED_DISPLAYED`, `artwork.wall_slot_id == slot.slot_id`, `slot.current_artwork_id == artwork.artwork_id`, and `artwork.hung_in_act == SceneActManager.current_act`. The artwork's `visual_asset` appears on the wall in the loft scene.

**AC-LW-2 — Slot placement (floor and ceiling)**
Same as AC-LW-1 for floor and ceiling `placement_type` slots. Verify that the UI verb label reads `Place here` for floor and `Suspend here` for ceiling, not `Hang here`.

**AC-LW-3 — Dimension gate**
Given an artwork whose `dimensions.w > slot.max_width` OR `dimensions.h > slot.max_height` for a given slot: when the player enters placement mode, that slot shows as unavailable (red highlight). Attempting to select it produces no placement.

**AC-LW-4 — Remove transitions correctly**
Given an `OWNED_DISPLAYED` artwork: when removed, `artwork.ownership_state == OWNED_STORAGE`, `artwork.wall_slot_id == &""`, `artwork.hung_in_act == 0`, `slot.current_artwork_id == &""`. The artwork reappears in its authored storage visual position in the loft scene.

**AC-LW-5 — Stored artworks visible in scene**
Given any artwork in `OWNED_STORAGE`: it has a visual presence in the loft scene at its authored resting position. The player can click it and open the inspect panel.

**AC-LW-6 — Cursed first-hang remark fires once**
Given a cursed artwork (`artwork.cursed == true`, `artwork.curse_revealed == false`): on first placement, the authored deniable NPC remark fires. After removal and re-placement, the remark does not fire again (`artwork.curse_revealed == true`).

**AC-LW-7 — loft_reaction fires on NPC visit**
Given a `CharacterDefinition` with a `loft_reaction` whose condition is satisfied by the current placement state: when that NPC visits the loft, the reaction dialogue fires. The reaction fires at most once per act (if `fires_once_per_act == true`).

**AC-LW-8 — loft_resonance writes world_state flag**
Given a `loft_resonance` reaction whose condition is satisfied: on NPC visit, `SceneActManager.has_flag(flag_event, flag_entity)` returns `true` after the visit. The reaction fires at most once per act (if `fires_once_per_act == true`).

**AC-LW-9 — arrangement_unlock fires once per playthrough**
Given an `arrangement_unlock` reaction with `fires_once_per_playthrough == true` and a matching `ArrangementClue` (Formula LW-1 returns `true`): on first qualifying NPC visit, the reaction fires and the named dialogue session opens. On subsequent NPC visits (same or later acts), the reaction does not fire again.

**AC-LW-10 — Snapshot adjacency is correct**
Given two artworks placed in adjacent slots (A and B are in each other's `adjacent_slot_ids`): `WallArrangementManager.build_snapshot()` produces a snapshot where A's entry lists B's `artwork_id` in `adjacent_artwork_ids` and vice versa. A third artwork in a non-adjacent slot does not appear in either entry's `adjacent_artwork_ids`.

**AC-LW-11 — ArrangementClue inspect reveal**
Given an artwork with a non-null `arrangement_clue` in `OWNED_DISPLAYED`: the artwork inspect panel shows the `inspect_reveal_text` as an additional panel section. Given the same artwork in `OWNED_STORAGE`: the inspect panel does not show the `inspect_reveal_text`.

**AC-LW-12 — No rearrangement during NPC visit**
Given an NPC currently visiting the loft (visit in progress): the player can enter placement mode and move artworks, but the NPC's reaction evaluation uses only the snapshot taken at NPC arrival — not the updated placement state. `[MANUAL]` — verify by placing an artwork during a visit and confirming the NPC does not react to the change.

**AC-LW-13 — Act boundary resets per-act reactions**
Given a `loft_resonance` with `fires_once_per_act == true` that fired in Act N: after `act_boundary_entered` fires for Act N+1, the same reaction is eligible again and fires on the next qualifying NPC visit.

**AC-LW-14 — Save/load preserves placement state**
Given a loft with 3 artworks displayed across wall, floor, and ceiling slots: after save and load, all three artworks are `OWNED_DISPLAYED` in their correct slots, `slot.current_artwork_id` values are restored, and `artwork.hung_in_act` values match pre-save values. The loft scene renders the placement correctly on load without requiring player action.

**AC-LW-15 — No arrangement score surfaced**
No UI element in the loft scene displays a numeric score, quality rating, percentage fill, or optimization indicator related to the current arrangement. `[MANUAL]` — design review confirms absence.

## Open Questions

**OQ-LW-1 — ContextualReaction generalization (defer to Social Events design)**
`loft_reactions: Array[LoftReaction]` is loft-specific: it evaluates against a `WallSnapshot` and fires only during informal NPC visits to the player's loft. When the Social Events System (#13, Vertical Slice) is designed, evaluate whether a unified `ContextualReaction` type (with `trigger_type: StringName` — `&"loft_visit"`, `&"social_event"`, `&"studio_visit"`) is worth the refactor over separate typed arrays on `CharacterDefinition`. The evaluation context (what data goes into the condition predicate) differs substantially between trigger types, so a unified type risks a fat condition object with many optional fields — investigate before committing. Shows are handled by Show Outcome, not by `loft_reactions`.

**OQ-LW-2 — WallArrangementManager API for placement preview**
The UI Requirements call for a "preview before place" moment (artwork appears at reduced opacity before the player commits). This requires `WallArrangementManager` to support a provisional placement state — either a preview method that renders without committing, or UI-layer handling that renders the `visual_asset` before calling the placement method. Resolve during UI System GDD authoring.

**OQ-LW-3 — known_movements list ownership**
Formula LW-2 iterates over a `known_movements` list to read movement temperature flags. This list must be authored somewhere and kept in sync with the set of movements defined across all `ArtworkItem` resources. Resolve during implementation: options include a global constant in the project (GDScript `const` in a shared autoload), a computed list derived from loaded `ArtworkItem` resources at game start, or a curated authored resource. The choice affects maintainability when new movements are added.

**OQ-LW-4 — Slot expansion narrative trigger specifics**
Rule 12 states the loft expands to 9–10 slots at an authored narrative trigger in Act 3 or later. The exact trigger (which scene, which NPC event, which authored flag) is not defined here — it belongs in the narrative design for Act 3. Flag for narrative-director attention when Act 3 content is authored.

**OQ-LW-5 — Visual position system for stored artworks**
Rule 3 states every `OWNED_STORAGE` artwork has a visual position in the loft scene. The authoring mechanism for those positions (authored per artwork, per artwork category, or dynamically placed) is not specified. For MVP, category-level authored positions (all canvases share a "leaning against wall" cluster) are sufficient, but if artwork count grows significantly, a more dynamic placement system may be needed. Resolve before loft scene implementation.
