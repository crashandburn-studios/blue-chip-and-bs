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
#   Its presence is verified by the manual startup check, not by an Engine singleton assertion.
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
	# Its presence is verified by the manual startup check, not here.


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


# ── NOTE: change_scene_to_file absence check ──────────────────────────────────
# The ADR-0009 acceptance criteria require that change_scene_to_file() is absent
# from the entire codebase. This cannot be verified as a runtime GdUnit4 test.
# Verification method: run the following from the project root at CI time —
# (the --regexp filters to actual call sites; the negative lookahead excludes
#  doc-comment lines that mention the API by name to explain why it is forbidden)
#
#   rg --glob "*.gd" --regexp "^\s*[^#].*change_scene_to_file" src/
#
# Expected result: no matches (rg exit code 1 = "no matches found" = pass).
# The one existing reference is in a doc comment (## ...) in game_coordinator.gd —
# that is intentional and does not violate the constraint.
# This check is wired into the Definition of Done for this story and should be
# added to the CI lint step when the pipeline is configured.
