## Unit tests for SceneActManager: world_state flag API, act advancement,
## bark rotation cursors, expired show flag cleanup, and ActDefinition
## deep-copy independence.
##
## Tests instantiate SceneActManager directly (no Autoload registration) and
## inject state via public fields — no filesystem loading is required.
## All tests are deterministic: no random seeds, no time-dependent assertions.
##
## Coverage areas:
##   - set_flag / has_flag / get_flag_value / clear_flag
##   - Dot-notation composite key round-trip
##   - act_show_completed — increment, cap at 5, flags_on_enter application
##   - act_boundary_entered signal emission
##   - flag_changed signal emission on set and clear
##   - get_next_bark — sequential order, exhaustion, unknown NPC
##   - reset_bark_rotation — cursor resets to zero
##   - cleanup_expired_show_flags — removes past-act keys, retains current
##   - ActDefinition.duplicate_deep — independent FlagAssignment instances
##   - Default state: get_current_act returns 1
##
## Spec: docs/architecture/adr-0003-scene-act-system.md
## Framework: GdUnit4 (install via AssetLib before running)
class_name SceneActManagerTest
extends GdUnitTestSuite

## SceneActManager has no class_name (Autoload conflict in Godot 4 — same
## pattern as ArtworkCatalog). Use preload and construct directly.
const SceneActManagerScript := preload("res://src/core/scene_act_manager.gd")


# ── Helpers ───────────────────────────────────────────────────────────────────

## Build a fresh SceneActManager instance with no filesystem loading side-effects.
## _ready() is not called automatically on .new() — act/scene definitions remain
## empty, which is the correct isolation state for unit tests.
func _make_manager() -> Node:
	return SceneActManagerScript.new()


## Build a minimal ActDefinition with [param act_num] and [param flags] injected.
func _make_act_def(act_num: int, flags: Array[FlagAssignment]) -> ActDefinition:
	var def := ActDefinition.new()
	def.act_number = act_num
	def.flags_on_enter = flags
	return def


## Build a FlagAssignment with [param key] and [param value].
func _make_flag_assignment(key: String, value: Variant) -> FlagAssignment:
	var fa := FlagAssignment.new()
	fa.key = key
	fa.value = value
	return fa


# ── Flag API ──────────────────────────────────────────────────────────────────

func test_set_flag_then_has_flag_returns_true() -> void:
	# Arrange
	var mgr := _make_manager()
	# Act
	mgr.set_flag("test.key", true)
	# Assert
	assert_bool(mgr.has_flag("test.key")).is_true()
	mgr.free()


func test_set_flag_int_then_get_flag_value_returns_int() -> void:
	# Arrange
	var mgr := _make_manager()
	# Act
	mgr.set_flag("test.count", 42)
	# Assert
	assert_int(int(mgr.get_flag_value("test.count"))).is_equal(42)
	mgr.free()


func test_clear_flag_then_has_flag_returns_false() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr.set_flag("test.key", true)
	# Act
	mgr.clear_flag("test.key")
	# Assert
	assert_bool(mgr.has_flag("test.key")).is_false()
	mgr.free()


func test_dot_notation_key_survives_round_trip() -> void:
	# Arrange
	var mgr := _make_manager()
	var composite_key: String = "show.interested.act2.marco.cop_car_1986"
	# Act
	mgr.set_flag(composite_key, true)
	# Assert: the exact composite key is stored and retrievable without path confusion
	assert_bool(mgr.has_flag(composite_key)).is_true()
	mgr.free()


func test_get_flag_value_returns_null_for_unset_key() -> void:
	# Arrange
	var mgr := _make_manager()
	# Act + Assert
	assert_object(mgr.get_flag_value("nonexistent.key")).is_null()
	mgr.free()


func test_clear_flag_on_nonexistent_key_does_not_crash() -> void:
	# Arrange
	var mgr := _make_manager()
	# Act + Assert: no error or crash on clearing a key that does not exist
	mgr.clear_flag("ghost.key")
	assert_bool(mgr.has_flag("ghost.key")).is_false()
	mgr.free()


func test_flag_changed_signal_emitted_on_set_flag() -> void:
	# Arrange
	var mgr := _make_manager()
	var monitor := monitor_signals(mgr)
	# Act
	mgr.set_flag("signal.test", true)
	# Assert: flag_changed emitted with correct key and value
	await assert_signal(monitor).is_emitted("flag_changed", ["signal.test", true])
	mgr.free()


func test_flag_changed_signal_emitted_on_clear_flag() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr.set_flag("signal.clear.test", true)
	var monitor := monitor_signals(mgr)
	# Act
	mgr.clear_flag("signal.clear.test")
	# Assert: flag_changed emitted with null value on clear
	await assert_signal(monitor).is_emitted("flag_changed", ["signal.clear.test", null])
	mgr.free()


# ── Act Advancement ───────────────────────────────────────────────────────────

func test_get_current_act_default_is_1() -> void:
	# Arrange
	var mgr := _make_manager()
	# Assert
	assert_int(mgr.get_current_act()).is_equal(1)
	mgr.free()


func test_act_show_completed_increments_current_act() -> void:
	# Arrange
	var mgr := _make_manager()
	# Act: advance from default act 1 (no act definitions loaded — headless test)
	mgr.act_show_completed()
	# Assert
	assert_int(mgr.get_current_act()).is_equal(2)
	mgr.free()


func test_act_show_completed_at_act_5_does_not_exceed_5() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr._current_act = 5
	# Act
	mgr.act_show_completed()
	# Assert: cap enforced; no overflow beyond 5
	assert_int(mgr.get_current_act()).is_equal(5)
	mgr.free()


func test_act_show_completed_writes_flags_on_enter() -> void:
	# Arrange
	var mgr := _make_manager()
	var fa := _make_flag_assignment("act2_started", true)
	var act_def := _make_act_def(2, [fa])
	mgr._act_definitions[2] = act_def
	# Act: advance from act 1 → act 2
	mgr.act_show_completed()
	# Assert: flag from act 2's flags_on_enter was written to world_state
	assert_bool(mgr.has_flag("act2_started")).is_true()
	mgr.free()


func test_act_boundary_entered_emitted_on_act_show_completed() -> void:
	# Arrange
	var mgr := _make_manager()
	var monitor := monitor_signals(mgr)
	# Act
	mgr.act_show_completed()
	# Assert: act_boundary_entered emitted with the new act (2)
	await assert_signal(monitor).is_emitted("act_boundary_entered", [2])
	mgr.free()


# ── Bark Rotation ─────────────────────────────────────────────────────────────

func test_get_next_bark_returns_sequential_keys() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr._bark_keys["loft/marco"] = BarkKeyList.new(["bark_a", "bark_b", "bark_c"])
	# Act + Assert: keys returned in authored order
	assert_str(mgr.get_next_bark("loft", "marco")).is_equal("bark_a")
	assert_str(mgr.get_next_bark("loft", "marco")).is_equal("bark_b")
	assert_str(mgr.get_next_bark("loft", "marco")).is_equal("bark_c")
	mgr.free()


func test_get_next_bark_returns_empty_when_rotation_exhausted() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr._bark_keys["loft/marco"] = BarkKeyList.new(["bark_a"])
	mgr.get_next_bark("loft", "marco")  # consume the only entry
	# Act + Assert: empty string returned when cursor is past end
	assert_str(mgr.get_next_bark("loft", "marco")).is_empty()
	mgr.free()


func test_get_next_bark_returns_empty_for_unknown_npc() -> void:
	# Arrange
	var mgr := _make_manager()
	# Act + Assert: no bark keys registered for this pair
	assert_str(mgr.get_next_bark("loft", "unknown_npc")).is_empty()
	mgr.free()


func test_reset_bark_rotation_resets_cursor_to_zero() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr._bark_keys["loft/marco"] = BarkKeyList.new(["bark_a", "bark_b"])
	mgr.get_next_bark("loft", "marco")  # advance cursor to 1
	# Act
	mgr.reset_bark_rotation("loft", "marco")
	# Assert: cursor reset; first key returned again
	assert_str(mgr.get_next_bark("loft", "marco")).is_equal("bark_a")
	mgr.free()


# ── Expired Show Flag Cleanup ─────────────────────────────────────────────────

func test_cleanup_expired_show_flags_removes_past_act_keys() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr._current_act = 3
	mgr._world_state["show.interested.act2.marco.cop_car"] = true
	mgr._world_state["show.interested.act3.some_npc.other"] = true
	mgr._world_state["other.unrelated.key"] = true
	# Act
	mgr.cleanup_expired_show_flags()
	# Assert: act2 key removed (2 < current 3)
	assert_bool(mgr.has_flag("show.interested.act2.marco.cop_car")).is_false()
	# Assert: act3 key retained (3 == current 3, not past)
	assert_bool(mgr.has_flag("show.interested.act3.some_npc.other")).is_true()
	# Assert: unrelated key untouched
	assert_bool(mgr.has_flag("other.unrelated.key")).is_true()
	mgr.free()


func test_cleanup_expired_show_flags_no_crash_when_empty() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr._current_act = 2
	# Act + Assert: empty world_state — no crash, no error
	mgr.cleanup_expired_show_flags()
	assert_int(mgr.get_current_act()).is_equal(2)
	mgr.free()


# ── ActDefinition Deep Copy Independence ──────────────────────────────────────

func test_act_definition_duplicate_deep_independent_instances() -> void:
	# Arrange: ActDefinition with one FlagAssignment
	var fa_orig := _make_flag_assignment("original_key", true)
	var act_def := _make_act_def(1, [fa_orig])
	# Act: deep duplicate
	var copy: ActDefinition = act_def.duplicate_deep()
	# Mutate the copy's FlagAssignment key
	copy.flags_on_enter[0].key = "mutated_key"
	# Assert: original FlagAssignment is unchanged — independent instances
	assert_str(act_def.flags_on_enter[0].key).is_equal("original_key")
