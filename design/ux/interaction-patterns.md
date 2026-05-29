# Interaction Pattern Library

> **Status**: Complete
> **Author**: Gregor Rosenauer + ux-designer
> **Last Updated**: 2026-05-29
> **Template**: Interaction Pattern Library

---

## Overview

This library defines the reusable interaction patterns for *Blue Chip and Bullsh\*t*. Every UI surface in the game is composed from patterns defined here. New screens should reuse existing patterns before inventing new ones.

**Governing design rules** (from Art Bible §7.1 and UI System GDD):
- **No persistent HUD.** The screen at rest shows only the world.
- **Diegetic first.** Information is delivered through the world before it appears as UI.
- **Handmade not computed.** Every UI element looks made by a person, not a software company.
- **Semi-diegetic exclusivity.** Only one overlay holds primary focus at a time.
- **Blot transitions only.** No fades, wipes, or dissolves — ever.

**Input context**: Mouse + Keyboard primary; Gamepad partial (menus and dialogue navigation only — world interaction is mouse-only); No touch; Canvas 1024×768; animation cadence 24fps.

---

## Pattern Catalog

| # | Pattern | Category | One-line description |
|---|---|---|---|
| 1 | Cursor System | Input | Protagonist's hand in four states; OS cursor always suppressed |
| 2 | Click Confirmation | Feedback | Ink-splash sprite on every successful world click |
| 3 | Hotspot Outline | Feedback | Pre-drawn chalk outline, always visible, 40% → 100% on hover |
| 4 | Hover / Selected Disambiguation | Feedback | Tick mark (hover) + underline (selected) — never color alone |
| 5 | Bark Card | Feedback | Ambient NPC line as cardstock card in the lower third |
| 6 | Location Nameplate | Feedback | Auto-dismissing scene-entry announcement, upper third, 3 seconds |
| 7 | Blot Transition | Navigation | Ink-blot wipe; the only scene-change transition in the game |
| 8 | Semi-diegetic Overlay | Overlay | Architectural pattern — overlay that co-exists with the world |
| 9 | Inventory Panel | Overlay | Left-side slide-in accessed via protagonist's bag/jacket |
| 10 | Artwork Inspection Panel | Overlay | Right-side slide-in, content gated by discovery_state |
| 11 | Artwork Arrangement | Overlay | Loft-only placement: hang (wall), place (surface), suspend (ceiling) |
| 12 | Dialogue Panel | Overlay | Full-viewport DialogueScreen; primary narrative channel |
| 13 | Travel Screen | Modal | Location selection; only available locations shown |
| 14 | Show Trigger | Modal | Single-beat show-start confirmation |
| 15 | Save / Load Modal | Modal | System save-state notifications; can overlay a held blot |
| 16 | Settings Menu | Modal | System config; pauses game world while open |
| 17 | Contextual Cash Display | Data Display | Cash shown only during transactions — never persistent |
| 18 | Pan Transition | Navigation | Cinematic camera pan for adjacent rooms and nearby locations |

---

## Patterns

---

### 1. Cursor System

**Category**: Input
**Used In**: All scenes

**Description**: The cursor is the protagonist's hand — drawn in character, never a generic software pointer. Four states communicate interaction availability without text labels. The OS cursor is suppressed at all times; the custom sprite is always topmost (CanvasLayer 50).

**Specification**:

| State | Appearance | When Active |
|---|---|---|
| Open Hand | Fingers slightly spread; lines don't meet perfectly | Default — no hotspot under cursor |
| Examine | Pointed finger + small magnifier scratched beside it | Over an examine hotspot |
| Grabbed | Closed fist gripping a miniaturized item below | While an inventory item is held for placement |
| Blocked | Open hand with X scratched through it (Soot Black, 2px) | Over a hotspot unavailable in current state |

- State changes: immediate, no transition animation
- Cursor sprite remains visible during Blot Transition; world interaction is suppressed by the transition, not by the cursor
- Rendered at native pixel size (no scaling); CanvasLayer 50

**When to Use**: Always — all other patterns interact with the Cursor System.
**When NOT to Use**: N/A.
**Accessibility**: States use distinct shape and position, not color alone. The Blocked X mark is readable in monochrome.

---

### 2. Click Confirmation

**Category**: Feedback
**Used In**: All world scenes

**Description**: Every successful world click produces a small ink-splash at the cursor position, giving immediate tactile confirmation that the click was registered. A pre-drawn sprite animation — not a particle system.

**Specification**:
- Trigger: successful left-click on a world hotspot
- Appearance: 5–7px diameter ink-splash; Gallery White; 3-frame animation (expand → hold → fade)
- Position: cursor position at moment of click
- Does NOT fire on: UI element clicks (buttons, panels, menus), Blocked hotspot clicks, during Blot Transition, during DIALOGUE state

**When to Use**: Every successful world interaction click.
**When NOT to Use**: UI element clicks — those have Hover/Selected Disambiguation feedback instead.

---

### 3. Hotspot Outline

**Category**: Feedback
**Used In**: All world scenes

**Description**: Interactive objects in the world are marked with pre-drawn chalk-style outline sprites, always visible as part of the scene — not hover-reveal. Overdrawn corners, faded inner edge, deliberate irregularity. Reads as: someone has already noticed this.

**Specification**:
- Rendered as world-space node (z_index 5); NOT a CanvasLayer overlay
- Always visible: 40% opacity (Institutional Grey) at rest; 100% opacity (Bronx Amber) on hover
- State change: immediate, no fade
- Cursor shifts to Examine or Grabbed state simultaneously with opacity change
- Outlines are pre-drawn sprites per hotspot — not generated from object bounds
- Suppressed (hidden) during: DIALOGUE state, TRANSITION state, MODAL state

**When to Use**: All interactive objects in world scenes.
**When NOT to Use**: UI surfaces — those use Hover/Selected Disambiguation.

---

### 4. Hover / Selected Disambiguation

**Category**: Feedback
**Used In**: Travel Screen, Settings Menu, Title / Main Menu, Inventory Panel, all menu surfaces

**Description**: Two distinct positional marks communicate hover and selection state on UI elements — never color alone. They can coexist on different elements simultaneously without visual collision.

**Specification**:

| State | Color | Mark | Position |
|---|---|---|---|
| Hover | Bronx Amber | 2×4px pencil-tick mark | Left of element |
| Selected | Cadmium Loud | 1px underline with weight variation | Below element |

- Rule: hover mark is always left; selected mark is always below. Never reversed.
- Both states may coexist on screen (one element hovered, a different element selected)
- Keyboard and gamepad navigation moves the hover mark between focusable elements in logical reading order

**When to Use**: All interactive UI elements in menus and overlays.
**When NOT to Use**: World hotspots — those use Hotspot Outline + Cursor System.
**Accessibility**: States use distinct shapes AND distinct colors; not color alone. Full keyboard and partial gamepad navigation supported.

---

### 5. Bark Card

**Category**: Feedback
**Used In**: All world scenes (WORLD state only)

**Description**: Ambient NPC lines surface as small cardstock cards in the lower third of the screen, horizontally offset toward the speaking NPC. World texture, not a notification — bark cards overhear things; they do not announce them.

**Specification**:
- Trigger: `bark_triggered(npc_id, text, duration)` signal from `SceneActManager` — not player-triggered
- Position formula (F-UI-1): `card_x = clamp(npc_screen_x − 190, 20, 624)` — always fully on-screen
- Layout: lower third; NPC name label above text; max 2 lines; irregular pixel font; cardstock texture
- Duration: 3–5 seconds per card (data-defined in scene); 12-frame fade in/out
- Queue: up to 2 cards visible simultaneously
  - Second card: 60% opacity, 24px higher than first
  - Third+: wait in FIFO queue; render as new second when first dismisses
- When an overlay is open: active cards drop to 20% opacity; dismiss timers pause; resume on overlay close
- Queue clears immediately on: DIALOGUE, SHOW\_NIGHT, or TRANSITION state entry
- CanvasLayer 20

**When to Use**: NPC ambient lines, world-state commentary, off-screen character presence.
**When NOT to Use**: Critical narrative information the player must not miss — bark cards are ambient and discardable. Use Dialogue Panel instead.

---

### 6. Location Nameplate

**Category**: Feedback
**Used In**: All world scenes, on scene entry

**Description**: The felt sensation of arriving somewhere — the protagonist internally naming the space as she enters it. Auto-dismissing; never player-triggered or player-dismissable.

**Specification**:
- Trigger: fires after Blot Transition recede completes on scene load
- Layout: upper third (≤200px from top), horizontally centered; Gallery White; 2× pixel font; no background panel
- Duration: 3-second hold (72 frames at 24fps), then 30-frame alpha fade to zero
- Not player-dismissable; not interactive
- Does NOT fire: on return from dialogue or overlay within the same scene visit; when `location.suppress_nameplate_on_return = true` and the player has visited this location before this session
- CanvasLayer 20

**When to Use**: Every new scene entry (first visit or cross-session return to a location).
**When NOT to Use**: Returning from an overlay or dialogue session without a scene change.

---

### 7. Blot Transition

**Category**: Navigation
**Used In**: Setting changes (different building, different neighbourhood)

**Description**: The transition for crossing meaningful spatial distance — a different borough, a different building, a shift in world. Automatically selected when the coordinate distance between two Locations exceeds `PAN_DISTANCE_THRESHOLD`.

**Specification**:
- Timing (F-UI-3): 12 frames expand → 4 frames hold → 8 frames recede = 24 frames total (1.0s at 24fps)
- Scene change (`change_scene_to_file`) fires at frame 14 (mid-hold)
- 4 pre-drawn organic blob variants, Soot Black, randomly selected per transition
- All input suppressed for the full 24 frames (CanvasLayer 35)
- Trigger: `scene_transition_requested(scene_path)` when `distance(loc_a, loc_b) > PAN_DISTANCE_THRESHOLD`
- Save completes before recede (ADR-0002 ordering)
- If `save_failed` fires during transition: Save/Load Modal renders over held blot; scene change does not complete; blot recedes to originating scene on modal dismiss

**When to Use**: Transitions between distinct settings — different neighbourhood, building, or world zone.
**When NOT to Use**: Adjacent rooms or nearby locations → use Pan Transition (pattern 18).

---

### 8. Semi-diegetic Overlay

**Category**: Overlay
**Used In**: Inventory Panel, Artwork Inspection Panel, Artwork Arrangement, Bark Card, Location Nameplate

**Description**: Architectural pattern for surfaces that bridge the world and the interface — justified as the protagonist's mental state or physical action, not as software UI. Overlays co-exist with the world; world hotspots generally remain active while an overlay holds focus.

**Specification**:
- Rendered on CanvasLayer 20
- **Exclusivity rule**: only one overlay may hold primary focus at a time
  - Exception: Bark Cards may remain visible at 20% opacity while another overlay is open
  - Exception: Inventory Panel and Artwork Inspection Panel may co-exist (left + right edges — no spatial conflict)
- World hotspots remain active while overlay is open, except during DIALOGUE state
- Dismiss: click outside the overlay, Escape key, or repeat the trigger action

**When to Use**: Any surface that overlays the world without replacing it, where world interaction should remain possible.
**When NOT to Use**: Surfaces that must consume all input and prevent world interaction → use a Modal pattern instead.

---

### 9. Inventory Panel

**Category**: Overlay
**Used In**: All world scenes

**Description**: Accessed by clicking the protagonist's bag/jacket — a semi-diegetic act of reaching into the world. The panel slides in from the left; the world remains fully active behind it. Items are hand-drawn objects arranged in a notebook-style grid.

**Specification**:
- Trigger: bag/jacket hotspot click (always present in every scene)
- Animation: 8-frame ease-out slide from left edge; 8-frame ease-in to dismiss
- Layout: 45% screen width (460px), full height; CanvasLayer 20
- Grid: 3 columns × 5 rows, 90×90px cells; pencil-sketch borders; empty cells show chalk placeholder
- Items: 80×80px hand-drawn sprite, 5–15° tilt (consistent per item); stacked items show dog-ear peek behind top item
- Selected item: lifts with painted drop shadow; can be combined with another item, used on a world hotspot (without closing panel first), or examined (right-click → Dialogue Panel description)
- Dismiss: click outside, Escape, or click bag/jacket again
- Cannot be opened during: DIALOGUE state, TRANSITION state, SHOW\_NIGHT Phase 2

**When to Use**: Player inventory access in all world contexts.
**When NOT to Use**: During DIALOGUE, TRANSITION, or SHOW\_NIGHT Phase 2.
**Cross-reference**: Selecting an ACQUIRED artwork and applying it to a loft placement hotspot initiates the Artwork Arrangement pattern.

---

### 10. Artwork Inspection Panel

**Category**: Overlay
**Used In**: All world scenes (where artwork hotspots exist)

**Description**: Triggered by examining an artwork hotspot with the Examine cursor. Content strictly gated by `discovery_state` — the panel reveals only what the protagonist could legitimately know at this point in her relationship with the piece.

**Specification**:
- Trigger: Examine cursor click on an artwork hotspot
- Animation: slides in from right edge, ~40% screen width (~410px); dismiss on click-outside or Escape
- CanvasLayer 20

| discovery_state | Panel content |
|---|---|
| UNKNOWN | Panel does not open; no visible reaction |
| SCOUTED_REMOTE | Short label + artist_id only |
| SCOUTED_IN_PERSON | Title, artist, year, medium — no price, no social metadata |
| ACQUIRED | Full details + placement verb labels in loft context (hang / place / suspend) |

- Curse indicator: when `curse_revealed = true`, a subtle ink mark appears — no text label, no explanation
- Cannot be opened during DIALOGUE state

**When to Use**: All artwork examination, across all scenes.
**When NOT to Use**: During DIALOGUE state. Examining an UNKNOWN artwork produces no response — do not open an empty panel.
**Cross-reference**: In loft context, ACQUIRED artwork's placement verbs trigger the Artwork Arrangement pattern. Co-exists spatially with Inventory Panel (left + right sides).

---

### 11. Artwork Arrangement

**Category**: Overlay
**Used In**: Loft scene only

**Description**: The primary creative act of the game. The player places ACQUIRED artwork into loft space across three placement modes that map to real spatial relationships. No arrangement score — consequences arrive through NPC reactions, not metrics.

**Specification**:
- Entry points:
  1. Select ACQUIRED artwork in Inventory Panel → apply to a loft placement hotspot
  2. Tap a placement verb in Artwork Inspection Panel (loft context, ACQUIRED state)
- Placement modes:

| Verb | Mode | Hotspot type |
|---|---|---|
| hang | WALL | Vertical wall surface |
| place | SURFACE | Floor, shelf, or horizontal surface |
| suspend | CEILING | Overhead / ceiling mount |

- Cursor: Grabbed state (closed fist + miniaturized artwork) while a piece is held for placement
- Valid placement: cursor over compatible, empty hotspot → hotspot outline brightens to 100% Bronx Amber; click to place
- Invalid placement: cursor over incompatible or occupied hotspot → Blocked cursor state
- On placement: `arrangement_changed(artwork_id, slot_id)` fires → `WallArrangementManager` updates state → loft scene refreshes
- Removal: examine a placed artwork in loft → Inspection Panel opens → "remove" verb available for placed ACQUIRED pieces
- Arrangement is locked during SHOW\_NIGHT Phase 1 (show is in progress)

**When to Use**: Loft scene only; ACQUIRED artworks only.
**When NOT to Use**: Non-loft scenes; SCOUTED or UNKNOWN artworks; during SHOW\_NIGHT.
**Cross-reference**: Initiated from Inventory Panel or Artwork Inspection Panel.

---

### 12. Dialogue Panel

**Category**: Overlay
**Used In**: All dialogue sessions; Show Night Phase 2

**Description**: Full-viewport dialogue presentation. `DialogueScreen` is a dedicated scene (`src/ui/dialogue/dialogue_screen.gd`) — not a CanvasLayer overlay. The primary channel for all narrative content and character voice.

**Specification**:
- Trigger: `session_started` signal from DialogueManager
- Layout: lower 28% of screen height (215px at 1024×768) as text panel; NPC portrait left-anchored at viewport bottom, 15% horizontal overlap into panel
- Text panel: Bronx Amber ragged-edge border 3–5px; Soot Black 85% opacity background with paint-bleed edges; no clean rectangle
- Typography: custom pixel font; min 23px line height; mixed/all-caps per character voice; irregular weight variation baked into the font
- Speaker ID: text color (character identity color, Art Bible §5) + 2–3 letter margin tag (e.g. "V:", "JM:")
- Max 3 lines per panel; panel clears and resets on advance — no ellipsis
- Advance: left-click or Spacebar; no auto-advance; no typewriter effect — full line appears immediately
- While active (DIALOGUE state): all semi-diegetic overlays suppressed; all world hotspots suppressed
- Dismiss: `session_completed` signal only — player advances through, cannot skip or force-close
- If NPC portrait asset is missing: panel extends to full width; warning logged; no placeholder portrait

**When to Use**: All narrative dialogue; show resolution (Show Night Phase 2).
**When NOT to Use**: Ambient NPC lines → Bark Card. System notifications → Save/Load Modal.

---

### 18. Pan Transition

**Category**: Navigation
**Used In**: Adjacent room or nearby location changes

**Description**: The transition for crossing short spatial distances — the next room, the floor above, the alley around the corner. Feels like a cinematic camera move: the world does not disappear, it slides. Automatically selected when the Location coordinate distance falls within `PAN_DISTANCE_THRESHOLD`.

**Specification**:
- Duration: 36 frames (1.5s at 24fps)
- Direction: derived automatically from the coordinate delta between the two Locations:
  `pan_dir = Vector2(loc_b.x − loc_a.x, loc_b.y − loc_a.y).normalized()`
  - Horizontal pan for rooms on the same floor
  - Vertical pan for upstairs / rooftop / basement
- Behaviour: current scene slides out in `pan_dir`; new scene slides in from the opposite edge simultaneously
- All input suppressed for the full 36 frames
- Trigger: `scene_transition_requested(scene_path)` when `distance(loc_a, loc_b) ≤ PAN_DISTANCE_THRESHOLD`
- Save fires at pan start; new scene loads during the pan; transition completes once save resolves (ADR-0002 ordering)
- If `save_failed` fires during pan: Save/Load Modal renders; pan holds at mid-point; on modal dismiss pan reverses to originating scene

**Tuning Knob**: `PAN_DISTANCE_THRESHOLD` — distance in Location coordinate units below which pan is used instead of blot. Default TBD; calibrate once 2–3 connected locations exist.

**When to Use**: Adjacent rooms, connected floors, doorway-linked spaces within the same building or block.
**When NOT to Use**: Different settings or neighbourhoods → Blot Transition (pattern 7).
**Cross-reference**: Shares ADR-0002 save ordering with Blot Transition. Transition type selected automatically — no per-link authoring required.

---

### 13. Travel Screen

**Category**: Modal
**Used In**: Accessed from the scene-specific travel hotspot (phone, front door, calendar — varies by scene)

**Description**: Location selection surface. Shows only currently available locations — unavailable ones are entirely absent, not greyed. The only surface where the player's current cash is persistently visible while open.

**Specification**:
- Trigger: player interacts with the scene's travel hotspot (diegetic object); opens immediately — no Blot Transition; CanvasLayer 30
- Layout: centered panel or full screen; location cards for available locations only
- Location card content: name, NPC presence hints (names if present; blank if not), travel cost, serendipity marker if `location.new = true`
- Current location: shown on screen but not selectable
- Current cash: shown at top of screen while open; disappears when travel screen closes
- Selection: fires `scene_transition_requested(scene_path)` → save → Blot or Pan Transition → scene change (ADR-0002 ordering)
- Dismiss without traveling: Escape or close element
- All world input consumed while open; keyboard and gamepad navigable

**When to Use**: Location selection only.
**When NOT to Use**: Non-location navigation (settings, inventory — those have their own patterns).

---

### 14. Show Trigger

**Category**: Modal
**Used In**: Loft scene — desk / invitation prop hotspot

**Description**: A single dialogue-style beat confirming the player's intent to host a show. No checklist, no stats — one line of text, two choices. Deliberately minimal: the weight of the decision lives in what the player knows they've hung, not in the interface.

**Specification**:
- Trigger: player interacts with loft desk/invitation prop when show pre-conditions are met (`ShowOutcomeManager` reports ready)
- When pre-conditions are not met: hotspot shows Blocked cursor state; no modal, no generated explanation — an authored bark or dialogue beat provides the diegetic reason
- Content: single dialogue-style text beat + two choices: "Let's do this." / "Not yet."
- On confirm: transitions to SHOW\_NIGHT state
- On decline: dismisses; returns to WORLD state; no state change
- CanvasLayer 30; all input consumed while open

**When to Use**: Show initiation only — once per act.
**When NOT to Use**: Any other confirmation flow → use inline dialogue or Bark Card feedback instead.

---

### 15. Save / Load Modal

**Category**: Modal
**Used In**: System-triggered; can appear over any state including a held Blot or Pan Transition

**Description**: Three system notification modals (SAVING, SAVE\_FAILED, LOAD\_FAILED) that surface SaveSystem state to the player. The only surfaces that can render over an active transition. Always triggered by system signals — never by player action.

**Specification**:
- Trigger: `save_completed`, `save_failed`, `load_failed` signals from SaveSystem
- SAVING: brief modal; auto-dismisses on `save_completed`
- SAVE\_FAILED / LOAD\_FAILED: player-dismissable; requires acknowledgment before the game continues
- CanvasLayer 40 (above Blot Transition at 35 and Pan Transition); all input consumed; all layers below suppressed
- Special case — fired during a Blot or Pan Transition: transition holds at mid-point; scene change does not complete; transition reverses to originating scene on modal dismiss
- No manual save option — save is always automatic; this modal reports state only

**When to Use**: Save/load system events only.
**When NOT to Use**: Gameplay feedback, NPC reactions, show results — use Bark Card or Dialogue Panel instead.

---

### 16. Settings Menu

**Category**: Modal
**Used In**: Title screen; WORLD state (via Escape key)

**Description**: Non-diegetic system configuration overlay. The only surface that sets `get_tree().paused = true`. The world is frozen while settings are open; the scene is not reloaded on close.

**Specification**:
- Trigger: Escape key during WORLD state; Settings option on Title screen
- Sets `get_tree().paused = true` on open; restores `false` on close
- Contents: audio volume (music / SFX sliders), display scaling (1× / 2× / fullscreen), keyboard remapping (dialogue advance, inventory, examine)
- On close: returns to exact prior state (WORLD or TITLE) with scene intact — no scene reload
- CanvasLayer 30; all input consumed while open; keyboard and gamepad navigable
- Cannot be opened during: DIALOGUE, TRANSITION, SHOW\_NIGHT, or MODAL states

**When to Use**: System configuration only.
**When NOT to Use**: Any gameplay surface.

---

### 17. Contextual Cash Display

**Category**: Data Display
**Used In**: Travel Screen; acquisition dialogue context; show resolution

**Description**: The player's financial state is never shown as a persistent counter. Cash appears only inside surfaces where a transaction is actively occurring — as a single contextual line, not a dedicated UI component.

**Specification**:

| Context | What appears | When it disappears |
|---|---|---|
| Travel Screen | Player cash at top; travel cost on each location card | Travel screen closes |
| Acquisition context | "You have: $X" below the stated price in dialogue or inspection panel | Acquisition dialogue ends |
| Show resolution | Earnings, costs, and net as dialogue beats via `ShowOutcomeManager` — no stats screen | Resolution dialogue ends |
| Debt pressure | NPC dialogue and Bark Cards only — never a persistent indicator | N/A |

- Data source: `EconomyManager.get_cash() -> int` (provisional — Economy GDD undesigned; Vertical Slice scope)

**When to Use**: Only within a surface where a transaction is actively occurring.
**When NOT to Use**: Never as a persistent display. Never outside a transaction context.

---

## Gaps & Patterns Needed

- **Show Night Phase 1 (show scene variant)** — the loft in show-state (guests present, arrangement locked, ambient barks active) is a distinct presentation mode but likely composes from existing Bark Card + Dialogue Panel patterns rather than requiring its own entry. Flag for review when Show Night is implemented.
- **Economy System interfaces** — Contextual Cash Display uses a provisional data contract (`EconomyManager.get_cash()`). Update when Economy GDD is authored (Vertical Slice scope).
- **Pan Transition threshold calibration** — `PAN_DISTANCE_THRESHOLD` default value TBD. Calibrate once 2–3 connected locations exist with authored coordinates.

---

## Open Questions

**OQ-IPL-1 (Non-blocking)**: No player journey map exists at `design/player-journey.md`. Patterns were sourced from the UI System GDD and Art Bible. A journey map would allow each pattern to be annotated with the emotional state it serves — consider authoring one before the first screen UX spec is reviewed.

**OQ-IPL-2 (Blocking for gate-check)**: Accessibility tier not yet defined — `design/accessibility-requirements.md` does not exist. Each pattern includes basic accessibility notes but a formal tier commitment (e.g. WCAG-AA baseline) must be established before any screen enters implementation.

**OQ-IPL-3 (Non-blocking)**: Art Bible §7.3 specifies a 5-frame inventory close animation; UI System GDD and ADR-0009 specify 8 frames for both open and close. This library uses 8 frames for consistency. Art Bible §7.3 should be patched to match.

**OQ-IPL-4 (Resolved 2026-05-29)**: UI System GDD §Scene Transitions, §Blot Transition Overlay, §Core Rules 4 and 6, §Act Transition, §EC-UI-09, §AC-UI-04, §AC-UI-11/30, and §Tuning Knobs all updated to reflect the blot/pan split. Three new acceptance criteria added (AC-UI-44/45/46). ✅
