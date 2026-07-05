# Integration tests for GameCoordinator — startup sequence, signal wiring,
# SceneContainer presence, and two-condition transition gate.
#
# Spec:  docs/architecture/adr-0009-ui-system-architecture.md §GameCoordinator
# Story: production/epics/game-coordinator/story-001-main-scene-game-coordinator-scene-container.md
#
# Framework: GdUnit4 (install via AssetLib; runner at tests/gdunit4_runner.gd)
#
# AUTOLOAD NOTE (project.godot state at time of writing):
#   - SaveSystem    → registered Autoload (slot 1)
#   - SceneActManager → registered Autoload (slot 2)
#   - ArtworkCatalog → registered Autoload (slot 3)
# GDScript Autoloads are NOT C++ engine singletons — Engine.has_singleton() returns
# false for them. Check presence via the SceneTree root: get_root().get_node_or_null(name).
#
# NPC SYSTEM NOTE: NpcSystem is a scene node, NOT an Autoload.
#   Engine.has_singleton("NpcSystem") always returns false by design (ADR-0004).
#   It is a child of main.tscn (added alongside SceneContainer) so it is present
#   in the root scene at startup per ADR-0004 — see test_npc_system_node_present_in_main_scene.
#
class_name GameCoordinatorStartupTest
extends GdUnitTestSuite


# ── Test: Autoload presence ────────────────────────────────────────────────────

## Verify that the Autoloads which GameCoordinator depends on are accessible
## before any scene node _ready() fires.
##
## Godot 4 guarantees Autoloads initialize before scene node _ready() methods.
## This test confirms the contract by querying Engine singleton presence.
##
## Checks the three Autoloads registered in project.godot [autoload] section.
## GDScript Autoloads are scene nodes added to the root — check via get_root().get_node_or_null().
func test_all_autoloads_initialized_before_game_coordinator_ready() -> void:
	var root: Window = Engine.get_main_loop().get_root() as Window

	# SaveSystem — slot 1 in project.godot [autoload].
	assert_object(root.get_node_or_null("SaveSystem")).is_not_null()

	# SceneActManager — slot 2 in project.godot [autoload].
	assert_object(root.get_node_or_null("SceneActManager")).is_not_null()

	# ArtworkCatalog — slot 3 in project.godot [autoload].
	assert_object(root.get_node_or_null("ArtworkCatalog")).is_not_null()

	# NpcSystem is a scene NODE — NOT an Autoload. (ADR-0004)
	# Its structural presence in main.tscn is verified separately below —
	# see test_npc_system_node_present_in_main_scene.


# ── Test: NpcSystem present as a child of main.tscn ────────────────────────────

## Verify that [code]NpcSystem[/code] is structurally present as a child of
## [code]main.tscn[/code] (ADR-0004: "must be present in the root game scene
## at startup").
##
## Deliberately does NOT add the instance to the live SceneTree: doing so
## would fire [code]GameCoordinator._ready()[/code], which calls
## [code]_initialize_game()[/code] and touches the real save file at
## [code]user://save/game.json[/code] — the same real-file-I/O risk this test
## suite avoids elsewhere. This checks scene structure only, mirroring
## [method test_scene_container_node_present_in_main_scene]. Group-registration
## behavior (NpcSystem.add_to_group("npc_system") in its own _ready()) is
## exercised directly by npc_system_test.gd, not here.
func test_npc_system_node_present_in_main_scene() -> void:
	# Arrange
	var packed: PackedScene = load("res://main.tscn")
	assert_object(packed).is_not_null()

	# Act
	var instance: Node = packed.instantiate()

	# Assert
	var npc: Node = instance.get_node_or_null("NpcSystem")
	assert_object(npc).is_not_null()
	assert_bool(npc is NpcSystem).is_true()

	# Cleanup
	instance.free()


# ── Test: SceneContainer node present in main.tscn ────────────────────────────

## Load main.tscn and verify that SceneContainer exists as a direct child of
## the root GameCoordinator node.
##
## This confirms the .tscn file structure matches the ADR-0009 §GameCoordinator
## scene tree spec: GameCoordinator (root) → SceneContainer (child Node).
func test_scene_container_node_present_in_main_scene() -> void:
	# Arrange
	var packed: PackedScene = load("res://main.tscn")
	assert_object(packed).is_not_null()

	# Act
	var instance: Node = packed.instantiate()

	# Assert
	var container: Node = instance.get_node_or_null("SceneContainer")
	assert_object(container).is_not_null()

	# Cleanup — must free before next frame to avoid scene tree leaks.
	instance.free()


# ── Test: game_initialized signal declared on GameCoordinator ─────────────────

## Verify that the instantiated GameCoordinator node exposes the
## game_initialized signal required by ADR-0009.
##
## This is a structural contract test — it does not trigger _ready() or
## connect any listeners; it only confirms the signal declaration exists.
func test_game_coordinator_has_game_initialized_signal() -> void:
	# Arrange
	var packed: PackedScene = load("res://main.tscn")
	assert_object(packed).is_not_null()

	# Act
	var instance: Node = packed.instantiate()

	# Assert — signal must exist by name
	assert_bool(instance.has_signal("game_initialized")).is_true()

	# Cleanup
	instance.free()


# ── Test: Two-condition gate — requires both flags ─────────────────────────────

## Verify the two-condition gate logic: a scene swap must NOT execute when
## only one of the two conditions is satisfied.
##
## This is a unit-style logic test on GameCoordinator state. We instantiate the
## node WITHOUT adding it to the tree (no _ready, no Autoload wiring) and
## manipulate internal state directly to probe the gate invariant.
##
## The gate contract from ADR-0009:
##   swap occurs iff (_blot_mid_hold_reached AND _save_complete_for_transition)
##
## Test plan:
##   - blot=true,  save=false → no swap (pending path unchanged)
##   - blot=false, save=true  → no swap (pending path unchanged)
##   - blot=true,  save=true  → swap attempted (pending path cleared)
##     Note: the actual load() call will fail for a fake path, which is expected.
##     We verify the gate released (pending path cleared) rather than scene loaded.
func test_two_condition_gate_requires_both_conditions() -> void:
	var packed: PackedScene = load("res://main.tscn")
	assert_object(packed).is_not_null()

	# ── Case 1: blot reached, save NOT complete ─────────────────────────────
	var instance_a: GameCoordinator = packed.instantiate() as GameCoordinator
	assert_object(instance_a).is_not_null()

	instance_a._pending_scene_path = "res://fake_scene.tscn"
	instance_a._blot_mid_hold_reached = true
	instance_a._save_complete_for_transition = false
	instance_a._try_perform_scene_swap()

	# Gate must NOT release — pending path should be unchanged.
	assert_str(instance_a._pending_scene_path).is_equal("res://fake_scene.tscn")
	instance_a.free()

	# ── Case 2: save complete, blot NOT reached ─────────────────────────────
	var instance_b: GameCoordinator = packed.instantiate() as GameCoordinator
	assert_object(instance_b).is_not_null()

	instance_b._pending_scene_path = "res://fake_scene.tscn"
	instance_b._blot_mid_hold_reached = false
	instance_b._save_complete_for_transition = true
	instance_b._try_perform_scene_swap()

	# Gate must NOT release — pending path should be unchanged.
	assert_str(instance_b._pending_scene_path).is_equal("res://fake_scene.tscn")
	instance_b.free()

	# ── Case 3: both conditions true ────────────────────────────────────────
	var instance_c: GameCoordinator = packed.instantiate() as GameCoordinator
	assert_object(instance_c).is_not_null()

	instance_c._pending_scene_path = "res://fake_scene_that_does_not_exist.tscn"
	instance_c._blot_mid_hold_reached = true
	instance_c._save_complete_for_transition = true
	instance_c._try_perform_scene_swap()

	# Gate released: pending path must be cleared (even though load() failed —
	# the gate itself passed and path was consumed). Both flags also reset.
	assert_str(instance_c._pending_scene_path).is_equal("")
	assert_bool(instance_c._blot_mid_hold_reached).is_false()
	assert_bool(instance_c._save_complete_for_transition).is_false()
	instance_c.free()


# ── Test: EC-SAVE-10 step 1 + game_initialized(false) on load ─────────────────

## Verify that [method GameCoordinator._on_load_completed] actually invokes
## the real [code]SceneActManager.cleanup_expired_show_flags()[/code] (EC-SAVE-10
## step 1) rather than just documenting the call, and emits
## [signal GameCoordinator.game_initialized] with [code]false[/code] afterward.
##
## Steps 2-4 of EC-SAVE-10 are not yet implemented anywhere in the codebase
## (WallArrangementManager, clamp_rotation_indices, clear_sold_artwork_flags
## do not exist — see docs/tech-debt-register.md), so ordering across all four
## steps cannot be tested yet; this covers what is actually implemented today.
##
## Uses the real SceneActManager Autoload (not a fresh instance) because
## GameCoordinator calls it by global name, not by injection — this is an
## Integration-type story/test, so depending on shared Autoload state is
## expected and consistent with the other tests in this file.
func test_on_load_completed_runs_cleanup_expired_show_flags_and_emits_game_initialized_false() -> void:
	# Arrange — seed a show flag tagged for an already-past act (current act
	# defaults to 1, so an act0-tagged flag is expired and must be removed).
	var scene_act: Node = Engine.get_main_loop().get_root().get_node_or_null("SceneActManager")
	assert_object(scene_act).is_not_null()
	scene_act.set_flag("show.interested.act0.marco.cop_car", true)

	var packed: PackedScene = load("res://main.tscn")
	var instance: GameCoordinator = packed.instantiate() as GameCoordinator
	assert_object(instance).is_not_null()
	var monitor := monitor_signals(instance)

	# Act
	instance._on_load_completed()

	# Assert — EC-SAVE-10 step 1 ran for real against the shared Autoload.
	assert_bool(scene_act.has_flag("show.interested.act0.marco.cop_car")).is_false()

	# Assert — game_initialized(false) emitted after cleanup.
	assert_signal(monitor).is_emitted("game_initialized", [false])

	instance.free()


# ── Test: _on_save_failed aborts transition without a scene swap ──────────────

## Verify that [method GameCoordinator._on_save_failed] fully aborts an
## in-flight transition: clears the pending scene path and resets both gate
## flags to false, so a stray later call to [method _try_perform_scene_swap]
## cannot execute a swap for the aborted transition.
func test_on_save_failed_aborts_transition_and_resets_gate() -> void:
	# Arrange — instance not added to the tree; gate flags set as if the
	# transition was fully armed and about to swap.
	var packed: PackedScene = load("res://main.tscn")
	var instance: GameCoordinator = packed.instantiate() as GameCoordinator
	assert_object(instance).is_not_null()

	instance._pending_scene_path = "res://fake_scene.tscn"
	instance._blot_mid_hold_reached = true
	instance._save_complete_for_transition = true

	# Act
	instance._on_save_failed("disk full")

	# Assert — full abort: pending path cleared, both gate flags reset.
	assert_str(instance._pending_scene_path).is_equal("")
	assert_bool(instance._blot_mid_hold_reached).is_false()
	assert_bool(instance._save_complete_for_transition).is_false()

	instance.free()


# ── NOTE: change_scene_to_file absence check ──────────────────────────────────
# The ADR-0009 acceptance criteria require that change_scene_to_file() is absent
# from the entire codebase. This cannot be verified as a runtime GdUnit4 test —
# it is enforced instead as a CI lint step: see the "Lint — change_scene_to_file()
# forbidden" job in .github/workflows/tests.yml, which greps src/ for call sites
# (excluding doc-comment mentions) and fails the build on any match.
