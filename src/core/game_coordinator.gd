## GameCoordinator — persistent root node that owns the application shell.
##
## [code]main.tscn[/code] is the one scene that is NEVER replaced by
## [method SceneTree.change_scene_to_file]. Instead, [code]GameCoordinator[/code]
## swaps the child scene held by [code]SceneContainer[/code] using
## [code]load().instantiate() + add_child()[/code] / [method Node.queue_free].
##
## [b]Two-condition transition gate:[/b] a scene swap executes only when BOTH
## [member _blot_mid_hold_reached] and [member _save_complete_for_transition]
## are true simultaneously. This prevents a torn blot animation (UI constraint)
## and ensures the save file is written before a scene context is destroyed
## (data-loss constraint, ADR-0002).
##
## [b]Signal wiring:[/b] [code]GameCoordinator._ready()[/code] is the single
## place where all cross-Autoload signal connections are established. No other
## node or Autoload wires signals between systems (ADR-0009 §GameCoordinator).
##
## [b]EC-SAVE-10 cleanup order:[/b] [method _on_load_completed] calls cleanup
## methods in a fixed, non-negotiable order (ADR-0002 / ADR-0003):
## [code]cleanup_expired_show_flags()[/code] →
## [code]validate_slot_ids()[/code] →
## [code]clamp_rotation_indices()[/code] →
## [code]clear_sold_artwork_flags()[/code].
##
## [b]NpcSystem discovery:[/b] [code]NpcSystem[/code] is a scene node, not an
## Autoload. [code]GameCoordinator[/code] discovers it via group lookup after a
## one-frame defer in [method _ready].
##
## Usage example:
##   [codeblock]
##   # Pause all game processes for Settings overlay
##   GameCoordinator.set_settings_paused(true)
##
##   # Unpause when Settings are closed
##   GameCoordinator.set_settings_paused(false)
##   [/codeblock]
##
## Spec: docs/architecture/adr-0009-ui-system-architecture.md §GameCoordinator
class_name GameCoordinator
extends Node


# ── Constants ─────────────────────────────────────────────────────────────────

## Path to the main save file — mirrors [constant SaveSystem.SAVE_PATH].
## Kept here to avoid depending on the SaveSystem class for a single path string.
const _SAVE_PATH: String = "user://save/game.json"


# ── Signals ───────────────────────────────────────────────────────────────────

## Emitted after game state is established at startup.
## [param is_new_game] is [code]true[/code] when no save file existed on disk
## (first launch or after a delete). [code]false[/code] when a valid save was
## loaded successfully.
##
## Usage example:
##   [codeblock]
##   GameCoordinator.game_initialized.connect(func(is_new: bool) -> void:
##       if is_new:
##           _show_intro_sequence()
##       else:
##           _restore_ui_state()
##   )
##   [/codeblock]
signal game_initialized(is_new_game: bool)


# ── @onready ──────────────────────────────────────────────────────────────────

## Container node whose sole child is the current active game scene.
## All scene swaps target this node — [code]GameCoordinator[/code] itself
## and any sibling nodes (e.g. UIManager) are never touched during transitions.
@onready var _scene_container: Node = %SceneContainer


# ── Private state ─────────────────────────────────────────────────────────────

## [code].tscn[/code] path queued for the next scene swap.
## Set by [method _on_transition_requested]; cleared by [method _try_perform_scene_swap]
## on success or by [method _on_save_failed] on abort.
var _pending_scene_path: String = ""

## [code]true[/code] once UIManager signals that the blot animation has reached
## its opaque mid-hold point — safe to swap the scene without a visible glitch.
## Sprint 1 stub: set immediately in [method _on_transition_requested] because
## UIManager is not yet implemented.
## [b]TODO(UI-Sprint):[/b] set to [code]false[/code] here and let
## [code]UIManager.blot_mid_hold[/code] drive it to [code]true[/code].
var _blot_mid_hold_reached: bool = false

## [code]true[/code] once [signal SaveSystem.save_completed] fires for the
## in-flight transition save. Both this and [member _blot_mid_hold_reached]
## must be [code]true[/code] before [method _try_perform_scene_swap] executes.
var _save_complete_for_transition: bool = false

## Reference to the [code]NpcSystem[/code] scene node, discovered via group
## after [code]await get_tree().process_frame[/code] in [method _ready].
## [code]null[/code] until discovery runs; callers must null-check.
## [b]TODO(Core-layer):[/b] not yet read anywhere — reserved for Location/
## Navigation and Dialogue System stories that need direct NpcSystem access.
var _npc_system: Node = null


# ── Built-in virtual methods ──────────────────────────────────────────────────

func _ready() -> void:
	# Wire all cross-system signals from a single authoritative location.
	# Autoloads are guaranteed to be ready before any scene node _ready() fires.
	SceneActManager.scene_transition_requested.connect(_on_transition_requested)
	SceneActManager.scene_transition_complete.connect(_on_scene_transition_complete)

	SaveSystem.save_completed.connect(_on_save_completed)
	SaveSystem.save_failed.connect(_on_save_failed)
	SaveSystem.load_completed.connect(_on_load_completed)

	# TODO(UI-Sprint): UIManager.blot_mid_hold.connect(_on_blot_mid_hold)

	# NpcSystem is a scene node, not an Autoload — defer one frame so its
	# _ready() has fired and it has added itself to the "npc_system" group.
	await get_tree().process_frame
	var npc_nodes: Array[Node] = get_tree().get_nodes_in_group("npc_system")
	if npc_nodes.is_empty():
		push_warning("GameCoordinator: NpcSystem not found in group 'npc_system' — wiring skipped")
	else:
		_npc_system = npc_nodes[0]

	_initialize_game()


# ── Public methods ─────────────────────────────────────────────────────────────

## Pause or unpause all game scene processes.
##
## UIManager nodes must use [code]PROCESS_MODE_ALWAYS[/code] so they remain
## interactive while the game world is paused (Settings menu, Options overlay).
## This method sets the global [SceneTree.paused] flag which halts all nodes
## that inherit the default [code]PROCESS_MODE_INHERIT[/code] behaviour.
##
## Usage example:
##   [codeblock]
##   # Called by SettingsButton.pressed signal handler:
##   GameCoordinator.set_settings_paused(true)
##
##   # Called when the Settings panel emits closed:
##   GameCoordinator.set_settings_paused(false)
##   [/codeblock]
func set_settings_paused(paused: bool) -> void:
	get_tree().paused = paused


# ── Private methods ────────────────────────────────────────────────────────────

## Determine whether this is a first launch or a returning session and branch
## accordingly. Emits [signal game_initialized] in both paths.
func _initialize_game() -> void:
	if not FileAccess.file_exists(_SAVE_PATH):
		# First launch — write an initial save so future sessions load correctly.
		SaveSystem.save_game()
		game_initialized.emit(true)
	else:
		# Returning session — load state; game_initialized(false) emits from
		# _on_load_completed after EC-SAVE-10 cleanup completes.
		SaveSystem.load_game()


## Perform the scene swap if and only if BOTH gate conditions are satisfied.
## Resets both gate flags to [code]false[/code] before executing so a
## subsequent transition starts with a clean state.
func _try_perform_scene_swap() -> void:
	if not (_blot_mid_hold_reached and _save_complete_for_transition):
		return

	_blot_mid_hold_reached = false
	_save_complete_for_transition = false
	var scene_to_load: String = _pending_scene_path
	_pending_scene_path = ""

	# Guard: _scene_container is @onready — null when not in the scene tree (e.g. tests).
	if _scene_container == null:
		push_error("GameCoordinator: _scene_container not ready — node must be in the scene tree")
		return

	# Free the old scene first — queue_free defers until end of frame, which
	# is safe because add_child below runs in the same frame.
	var old_child: Node = _scene_container.get_child(0) \
		if _scene_container.get_child_count() > 0 else null

	var packed: PackedScene = load(scene_to_load)
	if packed == null:
		push_error(
			"GameCoordinator: failed to load scene '%s' — transition aborted" \
			% scene_to_load
		)
		return

	if old_child != null:
		old_child.queue_free()

	_scene_container.add_child(packed.instantiate())


# ── Signal callbacks ───────────────────────────────────────────────────────────

## Called when [code]SceneActManager[/code] authorizes a scene transition.
## Stores the target path, arms the save gate, and requests a save.
## The blot gate is set immediately (Sprint 1 stub — UIManager not yet wired).
func _on_transition_requested(scene_path: String) -> void:
	_pending_scene_path = scene_path
	# Sprint 1 stub: UIManager is not implemented yet — bypass the blot gate.
	# TODO(UI-Sprint): remove this line and instead call
	# _ui_manager.begin_blot_transition(), which will emit blot_mid_hold
	# once the animation reaches its opaque hold point.
	_blot_mid_hold_reached = true
	_save_complete_for_transition = false
	# ADR-0002: always save before destroying the outgoing scene context.
	SaveSystem.save_game()


## Called when [code]SaveSystem[/code] confirms an atomic write completed.
## Arms the save gate and attempts the two-condition scene swap.
func _on_save_completed() -> void:
	_save_complete_for_transition = true
	_try_perform_scene_swap()


## Called when [code]SaveSystem[/code] reports a write failure.
## Aborts the in-flight transition entirely and surfaces the error (EC-UI-09).
func _on_save_failed(_reason: String) -> void:
	_blot_mid_hold_reached = false
	_save_complete_for_transition = false
	_pending_scene_path = ""
	push_error("GameCoordinator: save failed — scene transition aborted (EC-UI-09)")
	# TODO(UI-Sprint): _ui_manager.abort_blot_transition()


## Called when [code]SaveSystem[/code] finishes deserializing all systems.
## Executes EC-SAVE-10 post-load cleanup in FIXED ORDER (ADR-0002 / ADR-0003).
## The order is non-negotiable — cleanup_expired_show_flags must run before
## any index-clamping step reads the world_state flags it depends on.
func _on_load_completed() -> void:
	# EC-SAVE-10 step 1 — implemented: remove expired act-gated show flags.
	SceneActManager.cleanup_expired_show_flags()

	# EC-SAVE-10 step 2 — stub: validate loft wall slot IDs for consistency.
	# TODO(WallArrangement-002): WallArrangementManager.validate_slot_ids()

	# EC-SAVE-10 step 3 — stub: clamp bark rotation indices to array bounds.
	# TODO(Story-002): SceneActManager.clamp_rotation_indices()

	# EC-SAVE-10 step 4 — stub: clear sold artwork flags from the in-memory catalog.
	# TODO(Artwork-002): ArtworkCatalog.clear_sold_artwork_flags()

	game_initialized.emit(false)


## Called when the incoming scene signals it has completed its handshake.
## Triggers UIManager to recede the blot animation (Sprint 1: no-op).
func _on_scene_transition_complete(_location_id: StringName) -> void:
	# TODO(UI-Sprint): _ui_manager.end_blot_transition() — begins blot recede
	pass
