# UI System

> **Status**: In Review (revised 2026-05-24 — 5 blockers resolved)
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-05-24
> **Implements Pillar**: Pillar 4 — Flow Over Friction

## Overview

The UI System governs every information surface that is not the game world itself. It has no game state — it surfaces state owned by other systems, and does so in accordance with Art Bible Section 7's foundational rule: **no persistent HUD**. Information reaches the player through the world (NPC dialogue, diegetic props, environmental cues) or through contextual surfaces that appear only when triggered and disappear when dismissed.

Two UI surfaces are fully specified in prior ADRs and are not re-specified here: `DialogueScreen` (ADR-0001, full-viewport scene at `src/ui/dialogue/`) and the three save/load notification modals — `SAVING`, `SAVE_FAILED`, `LOAD_FAILED` — (ADR-0002, triggered by `SaveSystem` signals). This GDD defines all remaining surfaces.

Surfaces are organized into three categories following Art Bible §7.1:

**Diegetic** — embedded in the world, visible as part of the scene:
- Hotspot outlines (chalk marks on interactive objects)
- Artwork presence in the loft scene

**Semi-diegetic** — anchored to the world but presented as a UI overlay:
- Location nameplate (triggered by scene entry; upper third; 3-second display)
- Bark cards (NPC ambient lines; lower third; small cardstock style)
- Inventory panel (accessed via protagonist's bag/jacket; slides in from left)
- Artwork inspection panel (triggered by examining an artwork; discovery-state gated)

**Non-diegetic** — pure UI with no world anchor:
- Travel screen (location selection; available-only display)
- "Host a Show" trigger confirmation
- Show night screen (show resolution via dialogue-style beats in dialogue panel)
- Act transition (no title card — world-state change expressed through scene)
- Cash/debt display (provisional — Economy GDD undesigned; surface defined here, data contract TBD)
- Title / Main Menu
- Settings menu
- Cursor system (4 states; ink-splash click confirmation)
- Blot transition overlay (setting-change wipe; 24 frames, 4 pre-drawn variants)
- Pan transition (adjacent-room / nearby-location slide; 36 frames, auto-selected by Location coordinates)

## Player Fantasy

The UI System is invisible by design. Players never think "I like this interface" — they think "this world feels real." What they're actually feeling is the UI doing its job: surfacing information through the fabric of the world rather than floating it over the top.

The moment that anchors this system: it's late Act 2 and Marisol is leaning against your kitchen counter. She looks at the new Dominguez on the south wall for a beat too long and says, "You're spending real money now." You did not look at a cash counter to learn you've crossed a financial line. She told you. What told *her* was the wall — a piece she knows the market value of. The information arrived through the world as gossip, not as a number. That is the standard this system is built to.

The second beat: later, someone asks if you can cover a $4k acquisition on the spot. You don't pull up a wallet. You already know the answer — because three scenes ago you paid for transport and noticed the envelope on the desk get thinner, and Vicente mentioned the rent collector came around. The feeling is **standing inside your own life rather than auditing it from above.** That competence isn't a skill tree — it's the reward for having been paying attention. The world kept telling you the truth in the language the world uses.

**Design test:** When evaluating any surface in this system, ask: *Could a real person in this world have produced this information for the player?* A bark card is a passing remark. The inventory is the player checking their own bag. The location nameplate is the felt sensation of arriving somewhere — the way a neighborhood announces itself in the half-second before you start looking around. A floating money counter is nobody's voice. It fails.

## Detailed Design

### Core Rules

1. **No persistent HUD**: No information surface remains visible during normal scene traversal. Every surface appears in response to a specific trigger and dismisses when that trigger resolves or the player explicitly dismisses it. The sole exception is hotspot outlines, which are always rendered as part of the scene.

2. **Design test** (from Player Fantasy): Every surface must satisfy: *Could a real person in this world have produced this information for the player?* If not, the information belongs in NPC dialogue or a transaction context — not a standalone UI element.

3. **Two distinct layering systems:**

   **World-space depth** (node `z_index` — camera-following, within each scene):

   | z_index | World Layer | Examples |
   |---|---|---|
   | 0 | Background | Painted backgrounds, walls, floor |
   | 1 | Ground-level props | Furniture, objects on floor |
   | 2 | Characters | NPCs, protagonist |
   | 3 | Foreground props | Objects in front of characters |
   | 4 | Foreground overlays | Doorframes, window bars passing in front |
   | 5 | Hotspot outlines | Chalk marks on interactive objects |

   World-layer tinting (color temperature per scene) is applied at the Node2D container level — one tint affects everything in that layer without touching individual assets.

   **UI overlay depth** (`CanvasLayer` — camera-independent, fixed to viewport):

   | CanvasLayer | Purpose | Examples |
   |---|---|---|
   | 20 | Semi-diegetic overlays | Bark cards, nameplate, inspection panel, inventory |
   | 30 | Non-diegetic screens | Travel screen, show trigger, title menu |
   | 35 | Blot transition | Scene-change wipe |
   | 40 | Save/load modals | SAVING, SAVE_FAILED, LOAD_FAILED (ADR-0002) |
   | 50 | Cursor | Always topmost |

4. **Scene-change transitions**: Two transition types exist, selected automatically from Location coordinates — no per-link authoring. No direct cuts in either case.

   - **Blot** (setting change — `distance(loc_a, loc_b) > PAN_DISTANCE_THRESHOLD`): ink-blot overlay (CanvasLayer 35) expands on `scene_transition_requested`, holds while save completes (ADR-0002 ordering), then recedes in the new scene.
   - **Pan** (adjacent room / nearby location — `distance(loc_a, loc_b) ≤ PAN_DISTANCE_THRESHOLD`): current scene slides out in the direction of `Vector2(loc_b − loc_a).normalized()`; new scene slides in from the opposite edge simultaneously. Duration 36 frames (1.5s at 24fps). Save fires at pan start; ADR-0002 ordering applies.

   All input is suppressed for the full duration of either transition. `PAN_DISTANCE_THRESHOLD` is a tunable knob; default TBD once 2–3 connected locations exist.

5. **Semi-diegetic exclusivity**: Only one semi-diegetic overlay may be in primary focus at a time. If a trigger fires while one is active, queue it — do not render two overlays at full opacity simultaneously. Exception: bark cards may remain visible at 20% opacity while inventory or inspection panel is open.

6. **Input routing**:
   - CanvasLayer 30 non-diegetic screens: all input consumed; world click-through disabled
   - CanvasLayer 20 overlays: world hotspots remain active except when overlay has primary focus
   - CanvasLayer 35 blot transition: all input suppressed
   - Pan transition (no CanvasLayer — viewport-level animation): all input suppressed for full 36 frames
   - CanvasLayer 40 modals: all input consumed; all layers below suppressed

### Surface Specifications

#### Hotspot Outlines (Diegetic — world-space z_index 5)

Chalk-style outlines, always visible as part of the scene. Never an overlay.

- Rest: 40% opacity, Institutional Grey
- Hover: 100% opacity, Bronx Amber — immediate, no transition
- Cursor shifts to pointed finger+magnifier (examine) or closed fist (grab) on hover
- Suppressed during DIALOGUE, TRANSITION, and MODAL states

#### Location Nameplate (Semi-diegetic — CanvasLayer 20)

The felt sensation of arriving somewhere — not a label, an announcement.

- Trigger: fires after blot recede completes on scene load
- Layout: upper quarter (≤200px from top), horizontally centered; Gallery White, 2× pixel font
- Duration: 3 seconds, then 30-frame fade — not player-dismissable
- Suppression: does not fire when returning to world from dialogue (not an arrival)

#### Bark Cards (Semi-diegetic — CanvasLayer 20)

Ambient NPC lines as small cardstock cards. Fired by `SceneActManager`, not the player.

- Layout: lower third; horizontally offset toward NPC's screen position; NPC name above text; max 2 lines; irregular pixel font
- Duration: 3–5 seconds per card (data-defined); 12-frame fade in/out
- Queue: up to 2 cards visible simultaneously (second at 60% opacity, slightly higher); third queues
- When inventory or inspection panel is open: active barks drop to 20% opacity and pause dismiss timers; resume on panel close
- Suppressed during DIALOGUE, TRANSITION, MODAL, and SHOW_NIGHT states

#### Inventory Panel (Semi-diegetic — CanvasLayer 20)

Accessed by clicking the protagonist's bag/jacket — a permanent hotspot in every scene.

- Access: protagonist bag/jacket hotspot (always present)
- Animation: slides in from left edge, 45% screen width, full height, 8-frame ease-out; 8-frame ease-in to dismiss
- Dismiss: click outside, Escape, or click bag/jacket again
- Layout: per Art Bible §7.3 — 3×5 grid, 90×90px cells; pencil-sketch cell borders; empty cells show chalk placeholder
- Item selected: lifts with painted drop shadow; can be combined, used on world hotspot, or examined (right-click → description in dialogue panel)
- World hotspots remain active while panel is open; a selected item can be applied to a hotspot without closing the panel first

#### Artwork Inspection Panel (Semi-diegetic — CanvasLayer 20)

Triggered by using the examine cursor on an artwork hotspot. Content gated by `discovery_state`.

| discovery_state | Panel content |
|---|---|
| UNKNOWN | Panel does not open; no visible reaction |
| SCOUTED_REMOTE | Short label + artist_id only |
| SCOUTED_IN_PERSON | Title, artist, year, medium — no social metadata numerics, no minimum_price |
| ACQUIRED | Full details + placement verb labels when in loft context (hang / place / suspend) |

- Curse indicator: once `curse_revealed=true`, a subtle ambiguous ink mark appears — no text, no explanation
- Layout: right-side slide-in, ~40% screen width; dismiss on click-outside or Escape
- Suppressed during DIALOGUE state

#### Cash / Transaction Display (Semi-diegetic — contextual)

No persistent counter. Cash appears only within the surface where a transaction is occurring.

- **Travel screen**: player's current cash shown at top of screen; each destination card shows travel cost
- **Acquisition context**: when a price is named (in dialogue or on an artwork panel during a potential deal), a small in-panel line reads "You have: $X" below the stated price
- **Show resolution**: earnings, costs, and net surface as part of the resolution dialogue beats — no stats screen
- **Debt pressure**: NPC dialogue and bark cards only — never a persistent indicator or alert

#### Travel Screen (Non-diegetic — CanvasLayer 30)

Accessed via a scene-specific diegetic object (phone, calendar, front door — defined in scene data, not by the UI System).

- Access: player interacts with the scene's travel hotspot → travel screen opens immediately (no blot)
- Layout: large centered panel or full screen; only available locations shown (unavailable locations absent, not greyed)
- Location cards: name, NPC presence hints (names if present; blank if not), travel cost, serendipity marker if `location.new=true`
- Current location: present on screen but not selectable
- Selection: clicking a card fires `scene_transition_requested(scene_path)` → save → blot → scene change (ADR-0002 ordering)
- Dismiss without traveling: Escape or a close element on the screen

#### Show Trigger (Non-diegetic — CanvasLayer 30)

Accessed via a diegetic loft hotspot (desk / invitation prop) — available only when show pre-conditions are met per Show Outcome GDD.

- Confirmation: a single beat of dialogue-style text + two choices: "Let's do this" / "Not yet." No checklist, no stats.
- On confirm: transitions to SHOW_NIGHT state

#### Show Night (Composite: Semi-diegetic → Dialogue)

Two phases with no UI break between them:

**Phase 1 — Show Scene** (diegetic loft, show-state variant):
- Loft loads as a show-state scene — guests present as characters, ambient guest barks active
- Player moves through the loft; examine hotspots on guests trigger standard `DialogueScreen` sessions
- `ShowOutcomeManager` is in `HOSTING`; saves suppressed (ADR-0002)
- Phase 1 ends when the player triggers the resolution hotspot (a last-call action in the scene) or all key conversations complete

**Phase 2 — Show Resolution** (standard `DialogueScreen`):
- Transition from Phase 1: `DialogueScreen` fades in (alpha 0 → 1 over 8 frames at 24 fps) while the loft show-state scene remains visible underneath — the show is still physically happening around the conversation.
- `ShowOutcomeManager` transitions to `RESOLVING`; resolution plays as standard dialogue beats
- No special overlay, no stats screen — result is expressed entirely through what characters say
- `act_show_completed` fires at sequence end → triggers save

#### Act Transition

No title card. No act-number screen. Act changes are expressed through the scene itself: new location, different time of day, characters who react differently. The appropriate transition (blot or pan, per Location coordinates) is the only visual marker. If disambiguation is needed, a character's opening bark in the new scene carries it.

#### Title / Main Menu (Non-diegetic — CanvasLayer 30)

- Options: New Game / Continue (greyed when `SaveSystem.has_save()` = false) / Settings / Quit
- Visual: single still composition, Bronx EGA palette, title in pixel font — no animated logo, no photorealistic splash

#### Settings Menu (Non-diegetic — CanvasLayer 30)

Accessible from Title and via Escape during WORLD state.

- Contents: audio volume (music / SFX), display scaling (1× / 2× / fullscreen), keyboard remapping (dialogue advance, inventory, examine)
- No manual save option — save is automatic
- Opening Settings sets `get_tree().paused = true`; closing Settings restores `get_tree().paused = false`. All scene processes pause while Settings is open.

#### Cursor System (CanvasLayer 50)

| State | Appearance | When Active |
|---|---|---|
| Open hand | Open palm | Default — no hotspot under cursor |
| Pointed finger + magnifier | Finger with magnifier | Over examine hotspot |
| Closed fist | Clenched hand | Over grab/use hotspot; during drag |
| Hand + X | Hand with X mark | Over hotspot unavailable in current state |

Click confirmation: 5–7px ink-splash, 3-frame, Gallery White, on every successful world click. Does not fire on UI element clicks.

#### Blot Transition Overlay (CanvasLayer 35)

Used for setting changes (`distance(loc_a, loc_b) > PAN_DISTANCE_THRESHOLD`).

- 4 pre-drawn organic variants, selected at random per transition
- Timing: 24 frames — 12 expand → 4 hold (scene change fires at mid-hold, frame 14 per F-UI-3) → 8 recede
- All input suppressed during transition

#### Pan Transition (viewport-level animation)

Used for adjacent rooms and nearby locations (`distance(loc_a, loc_b) ≤ PAN_DISTANCE_THRESHOLD`).

- Duration: 36 frames (1.5s at 24fps)
- Direction: `Vector2(loc_b.x − loc_a.x, loc_b.y − loc_a.y).normalized()` — derived from Location coordinates; no per-link authoring
- Current scene slides out in `pan_dir`; new scene slides in from the opposite edge simultaneously
- All input suppressed for the full 36 frames
- Save fires at pan start; new scene loads during pan; transition completes once save resolves (ADR-0002 ordering)
- If `save_failed` fires during pan: Save/Load Modal (Layer 40) renders; pan holds at mid-point; reverses to originating scene on modal dismiss
- `PAN_DISTANCE_THRESHOLD` tuning knob: TBD once 2–3 connected locations exist

### States and Transitions

| State | Active surfaces | Entry | Exit |
|---|---|---|---|
| WORLD | Hotspot outlines, bark cards, nameplate | Scene load complete | Dialogue start, MODAL open, TRANSITION begin |
| DIALOGUE | DialogueScreen (full viewport) | `session_started` | `session_completed` |
| OVERLAY | One semi-diegetic overlay + world hotspots | Player trigger (bag, examine, etc.) | Dismiss action or Escape |
| MODAL | Non-diegetic screen (travel, title, settings) | Travel hotspot, Escape, launch | Selection or Escape |
| TRANSITION | Blot overlay only | `scene_transition_requested` | Blot recede complete |
| SHOW_NIGHT | Show scene (phase 1) → DialogueScreen (phase 2) | Show trigger confirmed | `act_show_completed` |

### Interactions with Other Systems

| Signal | Source | UI Response |
|---|---|---|
| `scene_ready` | GameCoordinator | Fire location nameplate; activate hotspot outlines |
| `bark_triggered(npc_id, text, duration)` | SceneActManager | Render bark card at NPC screen position |
| `session_started` | DialogueManager | Enter DIALOGUE state; suppress all overlays |
| `session_completed` | DialogueManager | Return to WORLD state; restore hotspot outlines |
| `scene_transition_requested(path)` | SceneActManager / TravelScreen | Begin blot expand; suppress all input |
| `arrangement_changed` | WallArrangementManager | Refresh loft scene artwork presence |
| `save_completed` / `save_failed` / `load_failed` | SaveSystem | Show / dismiss SAVING / SAVE_FAILED / LOAD_FAILED modal (ADR-0002) |
| `act_show_completed` | ShowOutcomeManager | End SHOW_NIGHT phase 2; return to WORLD state |

## Formulas

All animation timings are expressed in **frames at 24 fps** (the game's animation frame rate). The engine renders at 60 fps; sprite animations play at 24 fps to preserve the vintage point-and-click cadence. All layout values are in pixels at the **1024×768** canvas resolution.

**F-UI-1: Bark card horizontal position**

```
card_x = clamp(npc_screen_x - (CARD_WIDTH / 2), CARD_MARGIN, 1024 - CARD_WIDTH - CARD_MARGIN)
```

Where:
- `npc_screen_x` = NPC sprite's screen-space x center
- `CARD_WIDTH` = 380px (tunable)
- `CARD_MARGIN` = 20px minimum margin from screen edges

Card always stays on screen regardless of NPC position.

**F-UI-2: Bark card queue opacity**

| Queue position | Opacity |
|---|---|
| First (foreground) | 100% |
| Second (behind) | 60% |
| Any card while overlay active | 20% |

**F-UI-3: Blot transition timing**

```
total_frames = 12 + 4 + 8 = 24 frames (1.0 s at 24 fps)
scene_change_fires_at_frame = 12 + floor(4 / 2) = 14
```

Scene change fires at frame 14 (mid-hold), giving the blot a moment to fully settle before the new scene loads underneath.

**F-UI-4: Location nameplate fade**

```
fade_start_frame = display_duration_seconds × 24 = 3 × 24 = 72
alpha = 1.0 - ((current_frame - fade_start_frame) / fade_duration_frames)
alpha = clamp(alpha, 0.0, 1.0)
```

Where `fade_duration_frames` = 30 (1.25 s at 24 fps), per Art Bible §7.

**F-UI-5: Dialogue panel layout** (reference — owned by DialogueScreen / ADR-0001)

```
panel_height = floor(768 × 0.28) = 215px
portrait_overlap = floor(portrait_width × 0.15)
```

NPC portrait: left-anchored, bottom of viewport; width determined by portrait aspect ratio; overlaps 15% into panel.

**F-UI-6: Inventory panel width**

```
panel_width = floor(1024 × 0.45) = 460px
```

Cell grid: 3 columns × 5 rows at 90×90px cells (absolute pixel art size, not scaled).

*Note: Art Bible §8 patched 2026-05-24 — canvas resolution updated to 1024×768 throughout. This GDD and the Art Bible are now consistent.*

## Edge Cases

**EC-UI-01: Bark card fires during dialogue session**
`session_started` suppresses bark cards immediately. Any bark that fires while `DialogueManager` is in an active session is silently discarded — it does not queue. Barks are ambient world texture; they do not apply inside a conversation.

**EC-UI-02: Travel hotspot triggered while save is in progress**
The UI System enables the travel hotspot unconditionally. Duplicate-save protection lives in `GameCoordinator`: if `scene_transition_requested` fires while a save is already in progress, `GameCoordinator` queues it and fires it only after `save_completed` emits. The rule is: never begin a second save before the first has resolved. The UI System has no dependency on `SaveSystem` internals.

**EC-UI-03: Inventory open when artwork hotspot is examined**
Inventory panel is open, player clicks an examine hotspot on a world artwork. Inspection panel opens (right-side); inventory panel remains open (left-side). The two co-exist — they do not share a screen edge and do not violate the semi-diegetic exclusivity rule (exclusivity applies to primary focus, not to co-presence).

**EC-UI-04: Two bark cards queued when third arrives**
Third card waits. When the first card dismisses, the third renders immediately as the new second card at 60% opacity. Queue drains first-in, first-out. If SHOW_NIGHT or DIALOGUE state begins while cards are queued, the queue is cleared — queued barks are discarded.

**EC-UI-05: Show trigger hotspot with pre-conditions unmet**
Show trigger hotspot uses the Hand+X cursor when `ShowOutcomeManager` reports pre-conditions unmet. No modal, no generated explanation — if the player examines the desk in this state, an authored bark or dialogue beat provides the diegetic reason. The UI System fires `examine_blocked(hotspot_id)` and the scene handles it.

**EC-UI-06: Location nameplate fires for the loft (home scene)**
The loft Location resource has `suppress_nameplate_on_return: bool = true` (defined in the Location/Navigation System). When the UI System receives a `scene_ready` signal, it checks the incoming location's `suppress_nameplate_on_return` flag. If true and the player has visited this location before this session, the nameplate is suppressed. The UI System remains stateless — it reads the location data, not a session-scoped flag it owns. The Location/Navigation System tracks visit history.

**EC-UI-07: Settings opened in-game then closed**
Settings opened via Escape during WORLD state must return to WORLD state with all scene state intact — no scene reload. Settings is a non-diegetic overlay over the paused world; the world scene does not unload while Settings is open.

**EC-UI-08: `has_save()` changes to true mid-Title-screen**
If `save_completed` fires while Title is displayed (e.g., completing from a prior abrupt exit), the Continue button transitions from greyed to active without a screen reload.

**EC-UI-09: Transition interrupted by `save_failed`**
If `save_failed` fires during a blot transition, the SAVE_FAILED modal (Layer 40) renders over the held blot. On dismissal: blot recedes, returning to the originating scene — the intended scene change does not complete. If `save_failed` fires during a pan transition, the modal renders and the pan holds at mid-point; on dismissal the pan reverses to the originating scene. In both cases, no scene change completes while the game is in an unsaved state.

**EC-UI-10: NPC portrait asset missing**
Dialogue panel renders without a portrait — text panel extends to full width. Warning logged. No crash. No placeholder portrait.

## Dependencies

### Upstream (systems this GDD depends on)

| System | What UI System consumes | GDD |
|---|---|---|
| Dialogue System | `session_started`, `session_completed` signals; `DialogueScreen` scene at `src/ui/dialogue/` (spec'd in ADR-0001; not re-specified here) | design/gdd/dialogue-system.md ✅ |
| Save / Load System | `save_completed`, `save_failed`, `load_failed` signals; `SaveSystem.has_save()`; save modal spec (ADR-0002). Duplicate-save guard is in `GameCoordinator`, not `SaveSystem`. | design/gdd/save-load.md ✅ |
| Scene / Act System | `scene_transition_requested(path)` signal; `bark_triggered(npc_id, text, duration)` signal; act-change events | design/gdd/scene-act.md ✅ |
| Location / Navigation System | `get_available_locations(current_act)` → travel screen card list; `get_current_location()` → nameplate content; `get_characters_at_location()` → travel card NPC hints; `location.new` flag → serendipity marker | design/gdd/location-navigation.md ✅ |
| Loft / Wall Arrangement System | `arrangement_changed` signal; artwork placement state for loft scene refresh; show trigger hotspot availability | design/gdd/loft-wall.md ✅ |
| Show Outcome System | `act_show_completed` signal; show pre-condition state for show trigger hotspot; `ShowOutcomeManager.State.HOSTING` / `RESOLVING` for suppression logic | design/gdd/show-outcome.md ✅ |
| Artwork System | `discovery_state` per artwork for inspection panel gating; `curse_revealed` flag; `asking_price` for acquisition context display | design/gdd/artwork-system.md ✅ |
| NPC / Character System | NPC screen position for bark card placement; NPC identity colors (from Art Bible §5) for dialogue panel text color | design/gdd/npc-character.md ✅ |
| Economy System | Player cash value for transaction displays on travel screen and acquisition context | **Not yet designed** (Vertical Slice) — data contract provisional |

### Downstream (systems that depend on this GDD)

None — the UI System is the Presentation Layer. No other system depends on it.

### Art Bible dependency

Art Bible §7 (UI/HUD Visual Direction) and §8 (Asset Standards) define visual rules this GDD implements. Where the two disagree, this GDD's ruling takes precedence — the Art Bible requires follow-up patches:

1. §7.2 — portrait spec updated 2026-05-24 ✅
2. §8 — canvas resolution patched 2026-05-24 ✅

## Tuning Knobs

| Knob | Default | Safe Range | Affects |
|---|---|---|---|
| `BARK_CARD_WIDTH` | 380px | 280–480px | Bark card readability vs. screen intrusion |
| `BARK_CARD_MARGIN` | 20px | 10–40px | Minimum distance from screen edges |
| `BARK_CARD_DISPLAY_MIN` | 3s | 2–5s | Shortest readable bark duration |
| `BARK_CARD_DISPLAY_MAX` | 5s | 3–8s | Longest bark before it overstays |
| `BARK_QUEUE_SECOND_OPACITY` | 60% | 40–80% | Visual priority of queued second card |
| `BARK_OVERLAY_OPACITY` | 20% | 10–30% | Bark card opacity while inventory/inspect panel open |
| `BARK_QUEUE_VERTICAL_OFFSET` | 24px | 12–40px | Vertical separation between first and second queued bark cards |
| `NAMEPLATE_DISPLAY_SECONDS` | 3.0s | 2.0–5.0s | How long the location name holds before fading |
| `NAMEPLATE_FADE_FRAMES` | 30 | 15–45 | Fade speed (frames at 24 fps); faster = snappier, slower = atmospheric |
| `BLOT_EXPAND_FRAMES` | 12 | 8–16 | Scene exit speed |
| `BLOT_HOLD_FRAMES` | 4 | 2–8 | Mid-transition pause; longer = more weight |
| `BLOT_RECEDE_FRAMES` | 8 | 6–14 | Scene reveal speed; recede slower than expand gives a "breath" feel |
| `PAN_DISTANCE_THRESHOLD` | TBD | — | Location coordinate distance below which pan is used instead of blot; calibrate once 2–3 connected locations exist |
| `PAN_DURATION_FRAMES` | 36 | 24–48 | Pan slide duration; 36 = 1.5s at 24fps |
| `INVENTORY_SLIDE_FRAMES` | 8 | 5–12 | Panel slide animation speed |
| `HOTSPOT_REST_OPACITY` | 40% | 25–55% | Chalk outline visibility at rest; lower = more diegetic, harder to find |
| `CLICK_SPLASH_SIZE_PX` | 5–7px | 3–10px | Ink splash radius (range = slight variation per click) |

## Visual/Audio Requirements

**Visual:**
- All UI assets authored at 1024×768 canvas resolution, PNG-8 256-color, nearest-neighbor scaling only
- Custom pixel font via BMFont resource; `pixel_snapping = true` on all Labels; no engine smoothing
- `StyleBoxTexture` for all nine-patch panel borders (safe from Godot 4.6.2 per engine reference)
- Bark cards, inventory cells, inspection panel: pencil-sketch / chalk / cardstock textures authored as sprites — no programmatically drawn borders
- Blot transition: 4 pre-drawn organic variant sprites; selected at random per transition — not procedurally generated
- Cursor: 4 hand-drawn sprites replacing OS cursor; rendered at native pixel size (no scaling)
- Click confirmation: 3-frame ink-splash sprite, Gallery White; authored per-frame (not a particle system)
- Color palette: UI Palette from Art Bible §7.1 — Ink Black background, Bronx Amber frame, Gallery White text, Institutional Grey inactive, Dealer's Gold money display, Cadmium Loud active/warning

**Audio:**
- UI audio requirements are minimal at MVP — no UI sound effects specified at this stage
- Dialogue advance: no click sound (the advance is silent)
- Bark cards: no arrival sound; they are ambient texture, not notifications
- Blot transition: optional ambient swell handled by Audio System (not specified here)
- Save modal: no alert sound at MVP — revisit if playtesting shows players miss the modal

## UI Requirements

All UI surfaces follow Art Bible §7 rules. Specific requirements not captured elsewhere:

- **No tooltips**: no hover-text, no descriptive popups. If an element needs explanation it is not sufficiently legible as a visual — fix the visual, not with a tooltip.
- **No tutorial overlays**: the game teaches through the world; UI surfaces do not carry tutorial text.
- **Keyboard navigation**: all menus (Title, Settings, travel screen) must be keyboard-navigable. Dialogue advance: spacebar. Inventory open/close: Tab or I. Examine: E on highlighted hotspot. Full remapping available in Settings.
- **Gamepad navigation**: menus and dialogue navigation only (per Technical Preferences — partial gamepad support). World hotspot interaction remains mouse-only.
- **Display scaling**: 1×, 2×, and fullscreen in Settings. All UI assets must render correctly at all three scales via nearest-neighbor; no bilinear smoothing.
- **DialogueScreen**: fully specified in Dialogue System GDD and ADR-0001. Instantiated as a full-viewport layer at `src/ui/dialogue/dialogue_screen.gd`; does not share a CanvasLayer with any other surface.

## Acceptance Criteria

### Layering and State

- **AC-UI-01**: Layering assignments verified: hotspot outlines use world-space z_index 5 (they are diegetic scene nodes, NOT in a CanvasLayer); semi-diegetic overlays = CanvasLayer 20; non-diegetic screens = CanvasLayer 30; blot = CanvasLayer 35; save modals = CanvasLayer 40; cursor = CanvasLayer 50
- **AC-UI-02**: World characters render above world background props (node z_index 2 > z_index 1) and below foreground overlays (z_index 3); confirmed in loft scene and at least one non-loft scene
- **AC-UI-03**: During DIALOGUE state, no semi-diegetic overlay (bark card, nameplate, inventory, inspection panel) is visible or receives input
- **AC-UI-04**: During any scene transition (blot or pan), all input is suppressed — no hotspot, overlay, or menu can be triggered

### Bark Cards

- **AC-UI-05**: Bark card appears within 1 frame of `bark_triggered` signal emission
- **AC-UI-06**: Bark card x-position is always fully within screen bounds regardless of NPC screen position (F-UI-1 verified at screen edges)
- **AC-UI-07**: When two cards are visible, second card renders at 60% opacity and `BARK_QUEUE_VERTICAL_OFFSET` (default 24px) higher than first
- **AC-UI-08**: Third bark card queues and does not render until one of the two active cards dismisses
- **AC-UI-09**: Bark cards drop to 20% opacity and pause dismiss timers when inventory or inspection panel opens; timers resume on panel close
- **AC-UI-10**: Bark card does not appear when `session_started` has fired and `session_completed` has not yet fired

### Scene Transitions

- **AC-UI-11**: Every scene change uses either a blot or pan transition — no direct cuts; transition type is determined automatically from Location coordinates
- **AC-UI-12**: Scene change (`change_scene_to_file`) fires at blot frame 14 (mid-hold), not before expand completes
- **AC-UI-13**: If `save_failed` fires during a blot transition, the SAVE_FAILED modal renders over the held blot; scene change does not complete; blot recedes to originating scene on modal dismiss
- **AC-UI-44**: Pan transition fires for adjacent-room and nearby-location changes; direction matches the spatial relationship between Location coordinates
- **AC-UI-45**: Pan transition duration is 36 frames (1.5s at 24fps); input is suppressed for the full duration
- **AC-UI-46**: If `save_failed` fires during a pan transition, the modal renders; pan holds at mid-point; reverses to originating scene on modal dismiss

### Location Nameplate

- **AC-UI-14**: Nameplate fires after blot recede completes on scene entry, not before
- **AC-UI-15**: Nameplate does not fire when returning to world from a dialogue session exit
- **AC-UI-16**: Nameplate for the loft fires on first entry per session; suppressed on subsequent loft returns within the same session
- **AC-UI-17**: Nameplate fades automatically after 3 seconds over 30 frames — no player dismissal required or possible

### Inventory Panel

- **AC-UI-18**: Inventory panel opens on click of protagonist bag/jacket hotspot in every scene
- **AC-UI-19**: Inventory panel slides in from left edge in 8 frames (ease-out) and dismisses in 8 frames (ease-in)
- **AC-UI-20**: World hotspots remain clickable while inventory panel is open
- **AC-UI-21**: Inventory panel and artwork inspection panel can be open simultaneously without visual overlap (left-side + right-side)

### Artwork Inspection Panel

- **AC-UI-22**: Examination of an UNKNOWN artwork produces no visible reaction — panel does not open, cursor does not change
- **AC-UI-23**: Panel content for SCOUTED_REMOTE shows only short label and artist_id — no year, medium, price, or social metadata
- **AC-UI-24**: Panel content for ACQUIRED artwork in loft context includes hang/place/suspend verb labels
- **AC-UI-25**: `curse_revealed=true` produces a visible ink mark on the inspection panel — no text label or explanation

### Cash / Transaction Display

- **AC-UI-26**: No cash value is visible at any time during normal scene traversal — confirmed across loft, gallery, and street scenes
- **AC-UI-27**: Player cash is visible on the travel screen while the travel screen is open, and disappears when it closes
- **AC-UI-28**: "You have: $X" line appears in acquisition context when a price is named — disappears when the acquisition dialogue ends

### Travel Screen

- **AC-UI-29**: Travel screen shows only currently available locations — unavailable locations are absent, not greyed
- **AC-UI-30**: Selecting a travel destination fires `scene_transition_requested` → save completes → blot or pan transition (per Location coordinates) → `change_scene_to_file` (ADR-0002 ordering verified)
- **AC-UI-31**: Current location card is present on the travel screen but cannot be selected

### Show Night

- **AC-UI-32**: Show trigger hotspot is not selectable (Hand+X cursor) when show pre-conditions are unmet
- **AC-UI-33**: Phase 1 (show scene) loads as a loft show-state variant with guest characters present
- **AC-UI-34**: Phase 2 (resolution) plays as standard dialogue beats in the DialogueScreen — no separate overlay or stats screen

### Cursor and Click Confirmation

- **AC-UI-35**: Cursor changes to the correct state for each hotspot type (examine, grab, unavailable) on hover
- **AC-UI-36**: Click confirmation ink-splash plays on every successful world click; does not play on UI element clicks (buttons, panels)
- **AC-UI-37**: OS cursor is not visible at any time during gameplay — the custom cursor sprite is always active

### Title and Settings

- **AC-UI-38**: Continue option on Title screen is greyed when `SaveSystem.has_save()` returns false; becomes active without screen reload if `save_completed` fires while Title is shown
- **AC-UI-39**: Settings opened via Escape in WORLD state returns to WORLD state with scene intact — no scene reload
- **AC-UI-40**: All three display scaling options (1×, 2×, fullscreen) render all UI assets without bilinear smoothing

### Technical

- **AC-UI-41**: No UI surface uses a tooltip or hover-text element
- **AC-UI-42**: All menus navigable by keyboard; world hotspot interaction requires mouse
- **AC-UI-43**: All Labels using the pixel font have `pixel_snapping = true`; no subpixel smoothing visible

## Open Questions

**OQ-UI-1 (Non-blocking):** Economy System data contract for cash display is provisional — Economy GDD is undesigned (Vertical Slice). When Economy is designed, confirm the signal or query interface the UI System uses to retrieve current cash. Current assumption: `EconomyManager.get_cash() -> int`.

**OQ-UI-2 (Resolved 2026-05-24):** Art Bible §8 canvas resolution patched from 800×600 to 1024×768. All asset dimensions in §8.3–§8.7 updated. ✅

**OQ-UI-3 (Non-blocking):** Debt pressure — the GDD specifies NPC dialogue and bark cards as the channel for debt warnings. The authored content (which NPC says what, at which debt threshold) is not specified here. This is narrative content owned by the Dialogue System and NPC/Character System; it should be captured in per-NPC session design, not in the UI GDD.
