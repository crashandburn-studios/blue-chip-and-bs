# ADR-0009: UI System Architecture

## Status
Accepted

## Date
2026-05-25
Updated: 2026-05-26 — CONFLICT-5 fix: eliminated `change_scene_to_file()` (destroys main.tscn including UIManager); replaced with SceneContainer pattern (`load() + instantiate() + add_child()` on a dedicated child Node of GameCoordinator). Architecture Diagram, GameCoordinator code, Constraints, Decision, Migration Plan, and Validation Criteria updated throughout. Also applied godot-specialist Findings S1 (MOUSE_FILTER_IGNORE language) and S2 (`_unhandled_input` / `gui_input` constraint). Resolves CONFLICT-5 from architecture-review-2026-05-25.
Updated: 2026-10-22 — Reputation System GDD revised (`/design-review` 2026-10-21): GameCoordinator also wires the Reputation recompute triggers (dialogue session end, show resolution, post-load) and the act-advance checkpoint call. Additive only; propagated via `/propagate-design-change`; architecture details pending ADR-0010.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | UI / Input |
| **Knowledge Risk** | MEDIUM — Godot 4.4–4.7 post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/modules/ui.md`, `docs/engine-reference/godot/modules/input.md`, `docs/engine-reference/godot/breaking-changes.md`, `docs/engine-reference/godot/deprecated-apis.md` |
| **Post-Cutoff APIs Used** | Dual-focus system (4.6) — `grab_focus()` affects keyboard/gamepad focus only, not mouse hover (intentional for this game's partial gamepad support); Recursive `MOUSE_FILTER_IGNORE` propagation on `Control` nodes (4.5+, applied via root Control inside each CanvasLayer — `CanvasLayer` extends `Node` and does NOT have `mouse_filter`); `StyleBoxTexture` LCD batching flag (4.6.2 fix — no API change, safe to use); `RichTextLabel` drag selection (4.6.2 fix) |
| **Verification Required** | (1) Confirm `mouse_filter = MOUSE_FILTER_IGNORE` set on the root `Control` (SemiDiegeticRoot / NonDiegeticRoot) inside a CanvasLayer suppresses GUI input dispatch to all child Controls in Godot 4.7 beta. Note: `mouse_filter` is a `Control` property only — do NOT set it on the `CanvasLayer` node itself (which extends `Node`). Test: click on InventoryPanel during TRANSITION state; confirm click is suppressed. (2) Confirm `grab_focus()` on first menu item correctly activates d-pad/keyboard navigation without affecting mouse hover state in Godot 4.7 MODAL screens. (3) Confirm SceneContainer pattern in Godot 4.7 beta: `load(path).instantiate()` then `add_child()` on SceneContainer correctly adds the game scene; `queue_free()` on the previous child does not affect GameCoordinator or UIManager. Verify with a loft → gallery → loft round-trip; confirm all UIManager CanvasLayer surfaces are untouched throughout. |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 (DialogueScreen spec, `session_started`/`session_completed` signals); ADR-0002 (save modals, `save_completed`/`save_failed`/`load_failed`, `SaveSystem.has_save()`); ADR-0003 (`scene_transition_requested`, `bark_triggered`, `on_scene_loaded()`, `scene_transition_complete`); ADR-0004 (NPC screen position for bark card placement); ADR-0005 (ArtworkItem `discovery_state`, `curse_revealed`); ADR-0006 (`get_available_locations()`, `get_current_location()`, `suppress_nameplate_on_return`, `location_arrived`); ADR-0007 (`artwork_placed`/`artwork_removed` signals for loft refresh); ADR-0008 (`can_host_show()`, `show_night_started`, `show_resolved`, `act_show_completed`). |
| **Enables** | All Feature-layer ADRs now written — Technical Setup phase complete; sprint planning and story creation can begin |
| **Blocks** | All UI implementation stories; Show Night screen; Travel screen; all semi-diegetic overlay stories; Technical Setup Sprint 1 planning |
| **Ordering Note** | GameCoordinator is formally defined here for the first time. ADR-0003 and ADR-0006 referenced it by convention; this ADR makes its class and protocol explicit with no behavior change to those ADRs. UIManager has no Autoload position — it is a persistent scene child of GameCoordinator, not registered in Project Settings Autoloads. |

## Context

### Problem Statement
No ADR defines UIManager's architecture: its instantiation pattern (Autoload vs persistent scene node), UIState machine (WORLD / DIALOGUE / OVERLAY / MODAL / TRANSITION / SHOW_NIGHT), CanvasLayer hierarchy, input routing per state, Godot 4.7 dual-focus handling for gamepad menu navigation, or the blot+save+scene-change sequencing with GameCoordinator. GameCoordinator — referenced in ADR-0003 and ADR-0006 but never formally defined — also requires definition here as it orchestrates this sequencing. Without this ADR, implementations of input routing and blot transition coordination will diverge.

### Constraints
- Godot 4.7 / GDScript
- UIManager must persist across all game scene swaps — it is a persistent child scene of GameCoordinator in `res://main.tscn`; game scenes load into SceneContainer (a sibling `Node` of UIManager under GameCoordinator) via `load() + instantiate() + add_child()`; `change_scene_to_file()` must NOT be used as it replaces `SceneTree.current_scene` (which is `main.tscn`), destroying GameCoordinator and UIManager; Autoloads cannot be parents of CanvasLayer nodes in the standard scene tree
- Godot 4.6 dual-focus: `grab_focus()` affects keyboard/gamepad focus only; mouse hover focus is an independent system. Must not assume `grab_focus()` sets the mouse-highlighted element.
- Mouse-primary controls; gamepad partial (menus and dialogue navigation only — Technical Preferences)
- No persistent HUD (GDD Rule 1); all surfaces triggered and dismissed
- DialogueScreen (ADR-0001) and save modals (ADR-0002) already fully specified — not re-specified here
- Hotspot outlines are diegetic world-space elements (node z_index 5 within each scene) — NOT owned by UIManager; each scene's HotspotController listens to UIManager's `hotspot_suppression_changed` signal
- `get_tree().paused = true` during Settings menu — all scene processes (except process_mode = PROCESS_MODE_ALWAYS) pause while Settings is open

### Requirements
- Define GameCoordinator as the persistent root node (blot+save+scene-change coordination)
- Define UIManager as a persistent child scene of GameCoordinator with UIState enum
- Specify CanvasLayer hierarchy: 20 (semi-diegetic), 30 (non-diegetic), 35 (blot), 40 (save modals, ADR-0002), 50 (cursor)
- Define input routing per UIState
- Define dual-focus protocol for gamepad menu navigation (MODAL state entry)
- Define blot transition two-condition gate: both `blot_mid_hold` AND `save_completed` required before scene swap via SceneContainer
- Define `hotspot_suppression_changed(bool)` signal for HotspotController consumers

## Decision

**GameCoordinator as persistent root node of `res://main.tscn`. UIManager as persistent child scene of GameCoordinator. CanvasLayer hierarchy (20/30/35/40/50) owned by UIManager, persists across all game scene swaps. Game scenes load into SceneContainer (an empty `Node` child of GameCoordinator, sibling to UIManager) via `load() + instantiate() + add_child()` — `change_scene_to_file()` is NOT used: it replaces `SceneTree.current_scene` (main.tscn), which would destroy GameCoordinator and UIManager. UIState machine on UIManager. Input suppression via `mouse_filter = MOUSE_FILTER_IGNORE` (Godot 4.5+ suppresses GUI input dispatch to the subtree). Gamepad focus via `grab_focus()` on first focusable element on MODAL state entry (Godot 4.6 dual-focus — keyboard/gamepad focus only, intentional).**

All game scenes (loft, gallery, street, etc.) load as children of SceneContainer (a `Node` sibling of UIManager under GameCoordinator) via `load() + instantiate() + add_child()`. UIManager and all CanvasLayer surfaces are never unloaded between scenes.

### Architecture Diagram

```
res://main.tscn
  └── GameCoordinator (src/core/game_coordinator.gd, extends Node)
        ├── UIManager (src/ui/ui_manager.tscn, extends Node)
        │     ├── CanvasLayer 20 — SemiDiegeticLayer
        │     │     └── Control (SemiDiegeticRoot — full-viewport; mouse_filter set here)
        │     │           ├── BarkCardContainer
        │     │           ├── LocationNameplate
        │     │           ├── InventoryPanel
        │     │           └── ArtworkInspectionPanel
        │     ├── CanvasLayer 30 — NonDiegeticLayer
        │     │     └── Control (NonDiegeticRoot — full-viewport; mouse_filter set here)
        │     │           ├── TravelScreen
        │     │           ├── ShowTriggerScreen
        │     │           ├── TitleMenuScreen
        │     │           └── SettingsMenuScreen
        │     ├── CanvasLayer 35 — BlotTransitionLayer
        │     │     └── BlotOverlay
        │     ├── CanvasLayer 40 — ModalLayer      ← save/load modals (ADR-0002)
        │     │     ├── SavingModal
        │     │     ├── SaveFailedModal
        │     │     └── LoadFailedModal
        │     └── CanvasLayer 50 — CursorLayer
        │           └── CursorSprite
        └── SceneContainer (empty Node; game scenes added here at runtime)
              └── [active game scene — loaded via load() + instantiate() + add_child()]
                    └── HotspotController (connects to UIManager.hotspot_suppression_changed)
```

### Key Interfaces — GameCoordinator

```gdscript
# src/core/game_coordinator.gd
class_name GameCoordinator
extends Node

@onready var _ui_manager: UIManager = %UIManager         # typed cached reference (WARN-3 fix)
@onready var _scene_container: Node = %SceneContainer    # empty Node child; game scenes load here

var _pending_scene_path: String = ""   # res:// path (String not StringName — load() takes String)
var _blot_mid_hold_reached: bool = false
var _save_complete_for_transition: bool = false

func _ready() -> void:
    SceneActManager.scene_transition_requested.connect(_on_transition_requested)
    SaveSystem.save_completed.connect(_on_save_completed)
    SaveSystem.save_failed.connect(_on_save_failed)
    SceneActManager.scene_transition_complete.connect(_on_scene_transition_complete)
    _ui_manager.blot_mid_hold.connect(_on_blot_mid_hold)
    # Reputation wiring (Reputation GDD Rules 4, 5, 11; handlers sketched in ADR-0002 §GameCoordinator).
    # GameCoordinator is the single wiring location — ReputationSystem subscribes to no other system's signals:
    #   DialogueManager.session_completed → ReputationSystem.recompute(&"session")
    #   show resolution                   → ReputationSystem.recompute(&"show")   (BEFORE the act advances)
    #   SaveSystem.load_completed         → ReputationSystem.recompute(&"load")   (EC-SAVE-10 step 5)
    #   act-advance signal (act_boundary_entered) → ReputationSystem.set_act_checkpoint()

func _on_transition_requested(scene_path: String) -> void:
    _pending_scene_path = scene_path
    _blot_mid_hold_reached = false
    _save_complete_for_transition = false
    _ui_manager.begin_blot_transition()
    SaveSystem.save_game()   # ADR-0002: save before scene change

# Two-condition gate: both blot mid-hold AND save_completed required
func _on_blot_mid_hold() -> void:
    _blot_mid_hold_reached = true
    _try_complete_transition()

func _on_save_completed() -> void:
    _save_complete_for_transition = true
    _try_complete_transition()

func _try_complete_transition() -> void:
    if not (_blot_mid_hold_reached and _save_complete_for_transition):
        return
    _blot_mid_hold_reached = false
    _save_complete_for_transition = false
    if _scene_container.get_child_count() > 0:
        _scene_container.get_child(0).queue_free()
    var next_scene: PackedScene = load(_pending_scene_path)
    _scene_container.add_child(next_scene.instantiate())
    # SceneActManager.on_scene_loaded() is called from GameScene._ready() in the new scene
    # (see Migration Plan — GameScene base class). UIManager and GameCoordinator remain
    # in the scene tree — SceneContainer's child swaps, not current_scene.

func _on_save_failed() -> void:
    _blot_mid_hold_reached = false
    _save_complete_for_transition = false
    _ui_manager.abort_blot_transition()
    # UIManager holds blot; shows SAVE_FAILED modal (Layer 40); recedes blot on modal dismiss
    # Scene change does NOT complete — player returns to originating scene (EC-UI-09)

func _on_scene_transition_complete(_location_id: StringName) -> void:
    _ui_manager.end_blot_transition()   # begins blot recede animation

func set_settings_paused(paused: bool) -> void:
    get_tree().paused = paused   # pauses scene processes; UIManager uses PROCESS_MODE_ALWAYS
```

### Key Interfaces — UIManager

```gdscript
# src/ui/ui_manager.gd
class_name UIManager
extends Node

enum UIState {
    WORLD,        # normal navigation; hotspots active; bark cards visible
    DIALOGUE,     # DialogueScreen active; all other surfaces suppressed
    OVERLAY,      # one semi-diegetic panel in primary focus
    MODAL,        # non-diegetic screen; input isolated to Layer 30
    TRANSITION,   # blot active; all input suppressed
    SHOW_NIGHT    # show scene phase 1 (active) or phase 2 (DialogueScreen)
}

var _state: UIState = UIState.WORLD

@onready var _semi_diegetic: CanvasLayer = %SemiDiegeticLayer       # 20
@onready var _semi_diegetic_root: Control = %SemiDiegeticRoot       # root Control in layer 20 — mouse_filter set here
@onready var _non_diegetic: CanvasLayer = %NonDiegeticLayer         # 30
@onready var _non_diegetic_root: Control = %NonDiegeticRoot         # root Control in layer 30 — mouse_filter set here
@onready var _blot: CanvasLayer = %BlotTransitionLayer              # 35
@onready var _modals: CanvasLayer = %ModalLayer                     # 40
@onready var _cursor: CanvasLayer = %CursorLayer                    # 50

signal state_changed(new_state: UIState)
signal hotspot_suppression_changed(suppressed: bool)

signal blot_mid_hold()         # frame 14; GameCoordinator listens to fire scene change
signal blot_recede_complete()  # blot fully receded; UIManager transitions to WORLD

func get_state() -> UIState:
    return _state

# ── Blot transition lifecycle ────────────────────────────────────────────────
func begin_blot_transition() -> void   # enter TRANSITION; start blot expand (12 frames)
func end_blot_transition() -> void     # start blot recede (8 frames); emit blot_recede_complete
func abort_blot_transition() -> void   # save_failed path: hold blot; show SAVE_FAILED modal (Layer 40)

# ── MODAL state entry with gamepad focus ────────────────────────────────────
func enter_modal(screen_node: Control) -> void:
    _set_state(UIState.MODAL)
    _set_first_gamepad_focus(screen_node)

func _set_first_gamepad_focus(node: Node) -> void:
    # In Godot 4.6+, grab_focus() sets keyboard/gamepad focus only (not mouse hover).
    # Mouse users will hover naturally. Gamepad users get initial d-pad navigation target.
    for child in node.get_children():
        if child is Control and child.focus_mode != Control.FOCUS_NONE and child.visible:
            child.grab_focus()
            return
        _set_first_gamepad_focus(child)

# ── Input suppression (Godot 4.5+ MOUSE_FILTER_IGNORE subtree suppression) ──
# mouse_filter is a Control property — set on the root Control of each CanvasLayer,
# NOT on the CanvasLayer node itself (which extends Node and has no mouse_filter).
# Godot 4.5+ suppresses GUI input dispatch to the subtree when the root Control has
# MOUSE_FILTER_IGNORE — this is event-routing suppression at dispatch time, not a
# property write-down to children. Note: _input()/_unhandled_input() on child nodes
# are NOT suppressed — see §Risks (Finding S2) for the dismiss-on-click constraint.
func _apply_input_routing(state: UIState) -> void:
    match state:
        UIState.TRANSITION:
            _semi_diegetic_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
            _non_diegetic_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        UIState.MODAL:
            _semi_diegetic_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
            _non_diegetic_root.mouse_filter = Control.MOUSE_FILTER_STOP
        UIState.DIALOGUE:
            _semi_diegetic_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
            _non_diegetic_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _:   # WORLD, OVERLAY, SHOW_NIGHT — semi-diegetic passes through to world
            _semi_diegetic_root.mouse_filter = Control.MOUSE_FILTER_PASS
            _non_diegetic_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var suppress_hotspots: bool = state in [UIState.DIALOGUE, UIState.TRANSITION, UIState.MODAL]
    hotspot_suppression_changed.emit(suppress_hotspots)
```

### Input Routing Table

| UIState | World hotspots | Layer 20 | Layer 30 | Layer 35 | Layer 40 | Notes |
|---|---|---|---|---|---|---|
| WORLD | Active | PASS (non-interactive surfaces) | IGNORE | IGNORE | IGNORE | Bark cards, nameplate: no input needed |
| DIALOGUE | Suppressed | IGNORE | IGNORE | IGNORE | IGNORE | DialogueScreen manages its own input (ADR-0001) |
| OVERLAY | Active | STOP (focused panel) / PASS (others) | IGNORE | IGNORE | IGNORE | Panel + world hotspots co-active |
| MODAL | Suppressed | IGNORE | STOP | IGNORE | IGNORE | Non-diegetic screen captures all input |
| TRANSITION | Suppressed | IGNORE | IGNORE | IGNORE | IGNORE | All input suppressed for blot duration |
| SHOW_NIGHT | P1: Active / P2: Supp. | P1: Active / P2: IGNORE | IGNORE | IGNORE | IGNORE | P2 handled by DialogueScreen (ADR-0001) |

### UIState Transition Map

| From | To | Trigger |
|---|---|---|
| WORLD | DIALOGUE | `DialogueManager.session_started` |
| DIALOGUE | WORLD | `DialogueManager.session_completed` |
| WORLD | OVERLAY | Player opens inventory or inspection panel |
| OVERLAY | WORLD | Panel dismissed (click outside or Escape) |
| WORLD / OVERLAY | MODAL | Travel hotspot; Escape (→ Settings); launch / Title screen |
| MODAL | WORLD | Selection or Escape from modal screen |
| WORLD | TRANSITION | `SceneActManager.scene_transition_requested` |
| TRANSITION | WORLD | `UIManager.blot_recede_complete` |
| WORLD | SHOW_NIGHT | Show trigger confirmed → `ShowOutcomeManager.begin_show()` |
| SHOW_NIGHT | WORLD | `ShowOutcomeManager.act_show_completed` |

### Signal Connections (UIManager subscribes)

| Signal | Source | UIManager response |
|---|---|---|
| `session_started` | DialogueManager | Enter DIALOGUE state; emit `hotspot_suppression_changed(true)` |
| `session_completed` | DialogueManager | Return to WORLD state |
| `bark_triggered(npc_id, text, duration)` | SceneActManager | Enqueue bark card in BarkCardContainer |
| `scene_transition_requested(path)` | SceneActManager | Enter TRANSITION; begin blot expand; emit suppression |
| `location_arrived(location_id)` | LocationManager | Check `suppress_nameplate_on_return`; fire nameplate if needed |
| `artwork_placed` / `artwork_removed` | WallArrangementManager | Refresh loft scene artwork hotspot presence |
| `act_show_completed` | ShowOutcomeManager | Exit SHOW_NIGHT; return to WORLD |
| `save_completed` / `save_failed` / `load_failed` | SaveSystem | Show/dismiss SAVING / SAVE_FAILED / LOAD_FAILED modals (ADR-0002) |
| `has_save()` becoming true | SaveSystem.save_completed | Update Continue button on TitleMenuScreen (EC-UI-08) |

## Alternatives Considered

### Alternative A: UIManager as Autoload
- **Description**: Register UIManager as an Autoload singleton (e.g. Autoload #8). Game surfaces managed from the singleton.
- **Pros**: Consistent reference pattern with other singletons; no group lookup.
- **Cons**: Autoloads are not in the scene tree in the standard sense — they cannot be parents of CanvasLayer nodes that need to survive scene changes in the normal scene tree. CanvasLayer nodes in an Autoload behave differently from CanvasLayer nodes in main.tscn (they lack a proper viewport parent). Testing this in an Autoload context adds engine-specific complexity.
- **Rejection Reason**: CanvasLayer nodes must be in the main scene tree to correctly composite above game scenes. The persistent child scene pattern (main.tscn root) is the canonical Godot approach for persistent UI.

### Alternative B: Distributed UI (no coordinating manager)
- **Description**: Each UI surface owns its own CanvasLayer and manages its own state independently. No UIManager class.
- **Pros**: Maximum decoupling; each surface is independently testable.
- **Cons**: The GDD defines a UIState machine (WORLD/DIALOGUE/OVERLAY/MODAL/TRANSITION/SHOW_NIGHT) that explicitly governs which surfaces are active and how input is routed. Without a central manager, implementing semi-diegetic exclusivity (GDD Rule 5), bark-card opacity during overlay (GDD Rule 5 exception), and blot transition input suppression requires all surfaces to coordinate via shared signals — which recreates a distributed UIManager. The input routing complexity favors a central coordinator.
- **Rejection Reason**: UIState machine requires centralized input routing authority. Distributed approach is harder to maintain and test.

### Alternative C: GameCoordinator owns UIState directly
- **Description**: GameCoordinator holds UIState enum and directly manages UI surfaces.
- **Pros**: Fewer classes; GameCoordinator already exists.
- **Cons**: GameCoordinator's responsibility is scene/save coordination — mixing UI state management increases its scope. UIManager's scene encapsulates the CanvasLayer hierarchy, making it independently testable and replaceable.
- **Rejection Reason**: Separation of concerns: GameCoordinator orchestrates the scene lifecycle; UIManager owns the UI surface state. Clean boundary between the two.

## Consequences

### Positive
- CanvasLayer hierarchy persists across all scene changes — no UI teardown/rebuild on travel
- GameCoordinator's two-condition gate ensures the save-before-scene-change ordering (ADR-0002) is always respected, including edge cases where save takes longer than blot mid-hold
- `_set_first_gamepad_focus()` handles Godot 4.6 dual-focus correctly without any custom focus drawing override — mouse and gamepad focus operate independently, which is exactly the desired behaviour for this game
- Input suppression via `MOUSE_FILTER_IGNORE` recursive propagation avoids manually iterating all Controls to toggle interactivity

### Negative
- GameCoordinator/UIManager as `res://main.tscn` root is a specific Godot scene architecture choice — if `main.tscn` is ever restructured, UIManager persistence must be verified
- Settings `get_tree().paused = true` pauses all scene processes except `PROCESS_MODE_ALWAYS`. UIManager and all CanvasLayer nodes must set `process_mode = Node.PROCESS_MODE_ALWAYS` to remain functional during Settings open. Every new UI surface added to UIManager must inherit this mode or set it explicitly.
- Hotspot outline suppression via signal requires each game scene's `HotspotController` to connect to `UIManager.hotspot_suppression_changed` on `_ready()`. Forgetting this connection in a new scene is a silent bug (hotspots remain active during DIALOGUE/TRANSITION/MODAL). Add a debug assertion in `UIManager._set_state()`: warn if entering DIALOGUE/TRANSITION/MODAL and `hotspot_suppression_changed` has no connections.

### Risks
- **`MOUSE_FILTER_IGNORE` subtree suppression via root Control**: `mouse_filter` is a `Control` property — it does NOT exist on `CanvasLayer` (which extends `Node`). This ADR uses a root `Control` (SemiDiegeticRoot / NonDiegeticRoot) inside each CanvasLayer; `mouse_filter` is set on this root Control. Godot 4.5+ suppresses GUI mouse event dispatch to the Control's subtree (event-routing suppression, not a property write-down to children). If this suppression does not work as expected in Godot 4.7 beta, input routing must fall back to manually iterating all Control children and setting `mouse_filter` individually. Verify (Verification Required item 1) before writing input routing stories. Do NOT attempt to set `mouse_filter` on a `CanvasLayer` node — it will either fail to compile or be silently ignored.
- **`_unhandled_input()` is NOT suppressed by `MOUSE_FILTER_IGNORE`** (Finding S2): `MOUSE_FILTER_IGNORE` suppresses GUI mouse event delivery through the Control propagation chain but does NOT suppress `_input()` or `_unhandled_input()` on child nodes. Any UI panel that uses `_unhandled_input()` for dismiss-on-click-outside logic will still fire during TRANSITION/MODAL/DIALOGUE states. **Constraint**: all dismiss-on-click-outside logic in UI panels must use the `gui_input` signal (which respects `mouse_filter`) rather than `_unhandled_input()` (which does not). Enforce in code review checklist and implementation stories for every dismissible panel.
- **Dual-focus in MODAL screens**: If a game tester uses mouse AND gamepad simultaneously during a modal screen, the mouse-hovered item and the keyboard-focused item will differ visually. This is expected Godot 4.6 behavior (documented in engine reference). The game's partial-gamepad design means this is an edge case, not a primary interaction path. Document in QA test plan.
- **blot_mid_hold / save_completed race condition**: In the normal path, `save_completed` fires before frame 14 (save is fast; blot is 0.58s). If a slow save (large world_state) pushes save_completed past frame 14, the `_blot_mid_hold_reached` flag will be true but `_save_complete_for_transition` will still be false — blot holds at frame 14 (mid-expand / no further animation) until save completes. This looks like a stutter. Performance budget for save must remain well under 0.5s (ADR-0002 target). Flag if exceeded.
- **`abort_blot_transition()` from `save_failed`**: If `save_failed` fires after `blot_mid_hold` but before `_try_complete_transition` completes: the flags are reset, blot holds, SAVE_FAILED modal shows on Layer 40. Blot recedes on modal dismiss. Scene change does not happen. The originating scene is still active underneath the blot. Verify this path in EC-UI-09 test.
- **`process_mode = PROCESS_MODE_ALWAYS` on UIManager subtree**: If any UIManager child is accidentally set to `PROCESS_MODE_INHERIT` while its parent is `PROCESS_MODE_ALWAYS`, and Settings pauses the tree, that child's process/input will also pause. Guard: verify all UIManager CanvasLayer children have `process_mode = PROCESS_MODE_ALWAYS` set explicitly, not inherited from a node above that might not be `PROCESS_MODE_ALWAYS`.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `ui-system.md` | Rule 3 — two layering systems (world z_index + CanvasLayer) | CanvasLayer hierarchy 20/30/35/40/50 on UIManager; hotspot outlines at world z_index 5 per scene |
| `ui-system.md` | Rule 4 — every scene change uses blot overlay | GameCoordinator connects `scene_transition_requested` → UIManager begins blot transition |
| `ui-system.md` | Rule 6 — input routing per layer | `_apply_input_routing()` sets `mouse_filter` per UIState per CanvasLayer |
| `ui-system.md` | States/Transitions table | UIState enum + `_apply_input_routing()` + `hotspot_suppression_changed` signal |
| `ui-system.md` | F-UI-3 — blot timing; scene change at frame 14 | `blot_mid_hold` signal emitted at frame 14; two-condition gate with `save_completed` |
| `ui-system.md` | EC-UI-02 — duplicate save guard | Two-condition gate (`_blot_mid_hold_reached`, `_save_complete_for_transition`) — duplicate `scene_transition_requested` during transition is handled by GameCoordinator pending-path override |
| `ui-system.md` | EC-UI-07 — Settings open/close returns to WORLD | `GameCoordinator.set_settings_paused(bool)` wraps `get_tree().paused`; UIManager returns to prior state on Settings dismiss |
| `ui-system.md` | EC-UI-09 — blot held on save_failed | `_on_save_failed()` calls `abort_blot_transition()`; SAVE_FAILED modal (Layer 40) over held blot |
| `ui-system.md` | UI Requirements — keyboard/gamepad navigation for menus | `enter_modal()` + `_set_first_gamepad_focus()` on MODAL state entry |
| `reputation-system.md` | Rules 4, 5, 11 — recompute triggers and act checkpoint are wired in one place | GameCoordinator wires session/show/load recompute and the act-advance checkpoint; ReputationSystem subscribes to no other system's signals (ADR-0010 pending) |
| `ui-system.md` | UI Requirements — display scaling (1×/2×/fullscreen) | In Settings: `GameCoordinator.set_settings_paused(true)` while scaling changes are applied |
| `dialogue-system.md` | DialogueScreen is the sole presentation surface during dialogue | UIManager enters DIALOGUE state on `session_started`; all other surfaces suppressed |
| `save-load.md` | SAVING/SAVE_FAILED/LOAD_FAILED modals | Layer 40 ModalLayer; UIManager connects `save_completed`/`save_failed`/`load_failed` signals from SaveSystem (ADR-0002) |
| `show-outcome.md` | Show Night phase 1/2 transition | UIManager enters SHOW_NIGHT on show trigger; exits to WORLD on `act_show_completed` |

## Performance Implications
- **CPU**: UIState transitions are event-driven — `_apply_input_routing()` fires only on state changes, not per-frame. `MOUSE_FILTER_IGNORE` recursive propagation is O(UIManager subtree size) = negligible.
- **Memory**: GameCoordinator + UIManager + all CanvasLayer surfaces persistent across sessions. All surfaces visible or hidden via `visible = false` (not freed). Total memory: trivial — UI surfaces are lightweight Control hierarchies with no large textures loaded at startup.
- **Load Time**: `main.tscn` loads once at startup, including UIManager. No incremental load on scene transitions. BarkCardContainer and InventoryPanel are always loaded; TravelScreen / SettingsMenu / etc. remain hidden until triggered — negligible.
- **Network**: N/A — single-player.

## Migration Plan
No existing UIManager code. New implementation in `src/ui/` and `src/core/game_coordinator.gd`. `res://main.tscn` is a new root scene. GameCoordinator explicitly formalizes what was previously an implicit "entry scene" assumption across ADR-0003 and ADR-0006.

**`res://main.tscn` required structure**: GameCoordinator must have an empty `Node` child named `SceneContainer` with unique name `%SceneContainer`. GameCoordinator references it via `@onready var _scene_container: Node = %SceneContainer`. All game scenes (loft, gallery, street, etc.) load and unload as children of this node. **`change_scene_to_file()` must never be called from GameCoordinator** — it replaces `SceneTree.current_scene` (which is `main.tscn`), destroying GameCoordinator and UIManager silently.

**GameScene base class** (required — `on_scene_loaded()` handshake):

```gdscript
# src/core/game_scene.gd
class_name GameScene
extends Node2D

func _ready() -> void:
    # Notify SceneActManager that this scene is fully initialized.
    # Called instead of GameCoordinator awaiting a frame after SceneContainer.add_child()
    # — guarantees on_scene_loaded() fires only when the scene's _ready() tree is complete.
    SceneActManager.on_scene_loaded()
```

All game scenes (loft, gallery, street, etc.) must extend `GameScene` rather than `Node2D` directly. Title screen and Settings screen are CanvasLayer children (not full scenes) — they do not extend `GameScene`. UIManager and GameCoordinator are persistent and do not call `on_scene_loaded()`.

**SemiDiegeticRoot and NonDiegeticRoot Controls**: Each must be a full-viewport `Control` node (size = (1024, 768), anchors = full rect) set as the first and only direct child of its CanvasLayer. All CanvasLayer 20/30 surfaces are children of this root Control. `process_mode = PROCESS_MODE_ALWAYS` must be set on both roots.

## Validation Criteria
- UIManager and all CanvasLayer surfaces persist across game scene swaps — verified by traveling between loft and a gallery scene; bark cards queue on Layer 20 in both scenes without reinitializing (SceneContainer child swaps; GameCoordinator and UIManager are never freed)
- `mouse_filter = MOUSE_FILTER_IGNORE` on CanvasLayer 20 prevents all click events on bark cards and nameplate during TRANSITION state — verified with a click-log test in a TRANSITION frame
- `grab_focus()` in `enter_modal(TravelScreen)` activates keyboard navigation (Tab / arrow keys move focus between location cards) without any visible conflict when mouse also hovers over a card simultaneously (Godot 4.6 dual-focus verification)
- Blot fires on every scene transition — no direct cuts in 5 consecutive travel sequences (AC-UI-11)
- SceneContainer scene swap fires after both blot frame 14 AND `save_completed` — verified via a synthetic slow-save test where `SaveSystem.save_game()` is delayed 1s; confirms blot holds at mid-expand and `_try_complete_transition()` runs only after both conditions are true
- `abort_blot_transition()` holds blot and shows SAVE_FAILED modal when `save_failed` emits at blot frame 10 (before mid-hold) and frame 16 (after mid-hold) — verified in both timing branches
- `get_tree().paused = true` while Settings is open; all game scene processes paused; UIManager continues updating (PROCESS_MODE_ALWAYS confirmed)
- Opening Settings during WORLD state returns to WORLD state with the same scene — no reload (AC-UI-39)
- `hotspot_suppression_changed(true)` emitted when entering DIALOGUE, TRANSITION, MODAL; `hotspot_suppression_changed(false)` on exit — verified via signal-spy in a test scene with HotspotController connected

## Related Decisions
- ADR-0001 — DialogueScreen architecture; `session_started`/`session_completed` signals
- ADR-0002 — SaveSystem; save modals spec; save-before-scene-change ordering
- ADR-0003 — SceneActManager: `scene_transition_requested`, `bark_triggered`, `on_scene_loaded()`, `scene_transition_complete`; GameCoordinator first referenced here
- ADR-0004 — NpcSystem: NPC screen position for bark card horizontal placement (F-UI-1)
- ADR-0005 — ArtworkCatalog: `discovery_state`, `curse_revealed` for inspection panel gating
- ADR-0006 — LocationManager: available locations for travel screen; `suppress_nameplate_on_return`; `location_arrived` signal; GameCoordinator blot protocol second referenced here
- ADR-0007 — WallArrangementManager: `artwork_placed`/`artwork_removed` signals for loft scene hotspot refresh
- ADR-0008 — ShowOutcomeManager: `can_host_show()` for show trigger hotspot; `show_night_started`/`show_resolved` for SHOW_NIGHT state; `act_show_completed` for state exit
- `design/gdd/ui-system.md` — full surface specifications; AC-UI-01 updated (hotspot outlines at world z_index 5, not CanvasLayer)
