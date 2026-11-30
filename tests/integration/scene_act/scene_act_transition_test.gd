## Integration tests for SceneActManager Story-002: transition handshake,
## "scene_act" serializer registration, and save/load round-trip.
##
## Tests construct fresh SceneActManager instances and inject a "loft"
## SceneDefinition directly (no startup loader, no seed .tres, no file I/O).
## The round trip calls _serialize()/_deserialize() directly, not user://save.
## Deterministic: no random seeds, no time-dependent assertions.
##
## Spec: docs/architecture/adr-0003-scene-act-system.md
## Story: production/epics/scene-act-system/story-002-transition-handshake-and-serializer.md
## TRs: TR-ACT-005, TR-ACT-007, TR-ACT-008, TR-ACT-009
class_name SceneActTransitionTest
extends GdUnitTestSuite

const SceneActManagerScript := preload("res://src/core/scene_act_manager.gd")
const LOFT_ID: String = "loft"
const LOFT_SCENE: String = "res://scenes/loft/LoftRoom.tscn"
const SHOW_KEY: String = "show.interested.marco.cop_car"
const EXPIRED_SHOW_KEY: String = "show.interested.act2.marco.cop_car"


# ── Helpers ───────────────────────────────────────────────────────────────────

## Fresh manager (no _ready()) with a "loft" SceneDefinition injected.
func _make_manager() -> Node:
	var mgr: Node = SceneActManagerScript.new()
	var def := SceneDefinition.new()
	def.location_id = LOFT_ID
	def.scene_file = LOFT_SCENE
	mgr._scene_definitions[LOFT_ID] = def
	return mgr


## Fresh manager with the bark catalog needed for cursor round trips.
func _make_manager_with_barks() -> Node:
	var mgr: Node = _make_manager()
	mgr._bark_keys["loft/marco"] = BarkKeyList.new(["a", "b", "c"])
	mgr._bark_keys["loft/ines"] = BarkKeyList.new(["x", "y"])
	return mgr


# ── Transition handshake ──────────────────────────────────────────────────────

func test_request_transition_emits_scene_transition_requested() -> void:
	# Arrange
	var mgr := _make_manager()
	var monitor := monitor_signals(mgr)
	# Act
	mgr.request_transition(LOFT_ID)
	# Assert
	await assert_signal(monitor).is_emitted("scene_transition_requested", [LOFT_SCENE])
	assert_str(mgr._pending_location_id).is_equal(LOFT_ID)
	mgr.free()


func test_request_transition_unknown_location_emits_nothing_and_keeps_pending() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr.request_transition(LOFT_ID)
	var monitor := monitor_signals(mgr)
	# Act: push_error is expected for the unknown id
	await assert_error(func() -> void: mgr.request_transition("unknown_location_id")) \
		.is_push_error("SceneActManager: Unknown location_id: unknown_location_id")
	# Assert
	await assert_signal(monitor).wait_until(200).is_not_emitted("scene_transition_requested")
	assert_str(mgr._pending_location_id).is_equal(LOFT_ID)
	mgr.free()


func test_on_scene_loaded_emits_complete_with_pending_location() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr.request_transition(LOFT_ID)
	var monitor := monitor_signals(mgr)
	# Act
	mgr.on_scene_loaded()
	# Assert
	await assert_signal(monitor).is_emitted("scene_transition_complete", [LOFT_ID])
	assert_str(mgr._pending_location_id).is_equal("")
	mgr.free()


func test_on_scene_load_failed_emits_failed_and_clears_pending() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr.request_transition(LOFT_ID)
	var monitor := monitor_signals(mgr)
	# Act
	mgr.on_scene_load_failed()
	# Assert
	await assert_signal(monitor).is_emitted("scene_transition_failed")
	assert_str(mgr._pending_location_id).is_equal("")
	mgr.free()


# ── Serializer ────────────────────────────────────────────────────────────────

func test_scene_act_serializer_registered_after_ready() -> void:
	# The SceneActManager Autoload has already run _ready() in the test process.
	# (SaveSystem has no has_serializer(); the registry is inspected directly.)
	assert_bool(SaveSystem._serializers.has("scene_act")).is_true()


func test_serialize_deserialize_round_trip_preserves_all_state() -> void:
	# Arrange: 3 flags (one dot-notation show flag), act 2, 2 bark cursors
	var src := _make_manager_with_barks()
	src.set_flag("marco.introduced", true)
	src.set_flag("show.submission.count", 3)
	src.set_flag(SHOW_KEY, true)
	src._current_act = 2
	src.get_next_bark("loft", "marco")
	src.get_next_bark("loft", "marco")
	src.get_next_bark("loft", "ines")
	var payload: Dictionary = JSON.parse_string(JSON.stringify(src._serialize()))
	var dst := _make_manager_with_barks()
	# Act
	dst._deserialize(payload)
	# Assert
	assert_int(dst.get_current_act()).is_equal(2)
	assert_bool(dst.get_flag_value("marco.introduced")).is_true()
	assert_int(typeof(dst.get_flag_value("show.submission.count"))).is_equal(TYPE_INT)
	assert_int(dst.get_flag_value("show.submission.count")).is_equal(3)
	assert_bool(dst.has_flag(SHOW_KEY)).is_true()
	assert_int(dst._world_state.size()).is_equal(3)
	assert_int(dst._bark_rotation["loft/marco"]).is_equal(2)
	assert_int(dst._bark_rotation["loft/ines"]).is_equal(1)
	assert_int(dst._bark_rotation.size()).is_equal(2)
	src.free()
	dst.free()


func test_deserialize_skips_bark_cursor_for_unknown_catalog_entry() -> void:
	# Arrange: payload references an NPC that the catalog does not contain
	var mgr := _make_manager_with_barks()
	var payload: Dictionary = {
		"current_act": 1,
		"world_state": {},
		"bark_cursors": { "loft/marco": 1, "loft/ghost": 4 },
	}
	# Act (push_warning expected)
	mgr._deserialize(payload)
	# Assert
	assert_int(mgr._bark_rotation["loft/marco"]).is_equal(1)
	assert_bool(mgr._bark_rotation.has("loft/ghost")).is_false()
	mgr.free()


func test_cleanup_expired_show_flags_after_round_trip_removes_past_act_keys() -> void:
	# Arrange: act-2 show key is expired once current_act is 3
	var src := _make_manager()
	src.set_flag(EXPIRED_SHOW_KEY, true)
	src.set_flag("marco.introduced", true)
	src._current_act = 3
	var dst := _make_manager()
	dst._deserialize(src._serialize())
	# Act
	dst.cleanup_expired_show_flags()
	# Assert
	assert_bool(dst.has_flag(EXPIRED_SHOW_KEY)).is_false()
	assert_bool(dst.has_flag("marco.introduced")).is_true()
	src.free()
	dst.free()


# ── Deserialize hardening (code review round) ────────────────────────────────

## Round-trip [param payload] through JSON like SaveSystem does.
func _through_json(payload: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(payload))


func test_deserialize_keeps_fractional_float_flags_as_float() -> void:
	# Arrange
	var src := _make_manager()
	src.set_flag("price.a", 50000.4)
	src.set_flag("price.b", 3.000001)
	var dst := _make_manager()
	# Act
	dst._deserialize(_through_json(src._serialize()))
	# Assert
	assert_int(typeof(dst.get_flag_value("price.a"))).is_equal(TYPE_FLOAT)
	assert_float(dst.get_flag_value("price.a")).is_equal(50000.4)
	assert_int(typeof(dst.get_flag_value("price.b"))).is_equal(TYPE_FLOAT)
	assert_float(dst.get_flag_value("price.b")).is_equal(3.000001)
	src.free()
	dst.free()


func test_deserialize_clamps_current_act_above_range_to_five() -> void:
	# Arrange
	var mgr := _make_manager()
	# Act (push_warning expected)
	mgr._deserialize({ "current_act": 99, "world_state": {}, "bark_cursors": {} })
	# Assert
	assert_int(mgr.get_current_act()).is_equal(5)
	mgr.free()


func test_deserialize_clamps_current_act_below_range_to_one() -> void:
	# Arrange
	var mgr := _make_manager()
	# Act
	mgr._deserialize({ "current_act": 0, "world_state": {}, "bark_cursors": {} })
	# Assert
	assert_int(mgr.get_current_act()).is_equal(1)
	mgr.free()


## Manager with known prior state: act 3, one flag, one bark cursor.
func _make_seeded_manager() -> Node:
	var mgr: Node = _make_manager_with_barks()
	mgr._current_act = 3
	mgr.set_flag("marco.introduced", true)
	mgr._bark_rotation["loft/marco"] = 1
	return mgr


## Assert [param mgr] still holds exactly the state built by [method _make_seeded_manager].
func _assert_seeded_state_unchanged(mgr: Node) -> void:
	assert_int(mgr.get_current_act()).is_equal(3)
	assert_int(mgr._world_state.size()).is_equal(1)
	assert_bool(mgr.has_flag("marco.introduced")).is_true()
	assert_int(mgr._bark_rotation.size()).is_equal(1)
	assert_int(mgr._bark_rotation["loft/marco"]).is_equal(1)


func test_deserialize_null_world_state_rejects_payload_and_changes_nothing() -> void:
	# Arrange
	var mgr := _make_seeded_manager()
	# Act (push_warning expected)
	mgr._deserialize({ "current_act": 4, "world_state": null, "bark_cursors": {} })
	# Assert
	_assert_seeded_state_unchanged(mgr)
	mgr.free()


func test_deserialize_array_bark_cursors_rejects_payload_and_changes_nothing() -> void:
	# Arrange
	var mgr := _make_seeded_manager()
	# Act (push_warning expected)
	mgr._deserialize({ "current_act": 4, "world_state": {}, "bark_cursors": [1, 2] })
	# Assert
	_assert_seeded_state_unchanged(mgr)
	mgr.free()


func test_deserialize_null_current_act_rejects_payload_and_changes_nothing() -> void:
	# Arrange
	var mgr := _make_seeded_manager()
	# Act (push_warning expected)
	mgr._deserialize({ "current_act": null, "world_state": {}, "bark_cursors": {} })
	# Assert
	_assert_seeded_state_unchanged(mgr)
	mgr.free()


func test_deserialize_array_current_act_rejects_payload_and_changes_nothing() -> void:
	# Arrange
	var mgr := _make_seeded_manager()
	# Act (push_warning expected)
	mgr._deserialize({ "current_act": [4], "world_state": {}, "bark_cursors": {} })
	# Assert
	_assert_seeded_state_unchanged(mgr)
	mgr.free()


func test_deserialize_string_current_act_rejects_payload_and_changes_nothing() -> void:
	# Arrange
	var mgr := _make_seeded_manager()
	# Act (push_warning expected)
	mgr._deserialize({ "current_act": "4", "world_state": {}, "bark_cursors": {} })
	# Assert
	_assert_seeded_state_unchanged(mgr)
	mgr.free()


func test_deserialize_absent_world_state_restores_empty_flags() -> void:
	# Arrange
	var mgr := _make_seeded_manager()
	# Act (push_warning expected for the absent section)
	mgr._deserialize({ "current_act": 2, "bark_cursors": {} })
	# Assert
	assert_int(mgr.get_current_act()).is_equal(2)
	assert_int(mgr._world_state.size()).is_equal(0)
	mgr.free()


func test_deserialize_skips_non_string_world_state_key_and_restores_rest() -> void:
	# Arrange
	var mgr := _make_manager()
	var payload: Dictionary = { "current_act": 2, "world_state": { 7: true, "marco.introduced": true }, "bark_cursors": {} }
	# Act (push_warning expected)
	mgr._deserialize(payload)
	# Assert
	assert_int(mgr.get_current_act()).is_equal(2)
	assert_int(mgr._world_state.size()).is_equal(1)
	assert_bool(mgr.has_flag("marco.introduced")).is_true()
	mgr.free()


func test_deserialize_float_to_int_boundary_at_nine_e15() -> void:
	# Arrange
	var mgr := _make_manager()
	var payload: Dictionary = { "current_act": 1, "world_state": { "big": 9.0e15, "edge": 8.99e15 }, "bark_cursors": {} }
	# Act
	mgr._deserialize(payload)
	# Assert: at the limit stays float; just below becomes int
	assert_int(typeof(mgr.get_flag_value("big"))).is_equal(TYPE_FLOAT)
	assert_int(typeof(mgr.get_flag_value("edge"))).is_equal(TYPE_INT)
	mgr.free()


func test_deserialize_negative_bark_cursor_loads_as_zero() -> void:
	# Arrange
	var mgr := _make_manager_with_barks()
	# Act
	mgr._deserialize({ "current_act": 1, "world_state": {}, "bark_cursors": { "loft/marco": -1 } })
	# Assert
	assert_int(mgr._bark_rotation["loft/marco"]).is_equal(0)
	assert_str(mgr.get_next_bark("loft", "marco")).is_equal("a")
	mgr.free()


func test_deserialize_skips_non_numeric_bark_cursor() -> void:
	# Arrange
	var mgr := _make_manager_with_barks()
	# Act
	mgr._deserialize({
		"current_act": 1,
		"world_state": {},
		"bark_cursors": { "loft/marco": "oops", "loft/ines": 1 },
	})
	# Assert
	assert_bool(mgr._bark_rotation.has("loft/marco")).is_false()
	assert_int(mgr._bark_rotation["loft/ines"]).is_equal(1)
	mgr.free()


# ── Act-change signal rename ──────────────────────────────────────────────────

func test_act_boundary_entered_carries_new_act_id() -> void:
	# Arrange
	var mgr := _make_manager()
	mgr._current_act = 3
	var monitor := monitor_signals(mgr)
	# Act
	mgr.act_show_completed()
	# Assert
	await assert_signal(monitor).is_emitted("act_boundary_entered", [4])
	assert_bool(mgr.has_signal("act_advanced")).is_false()
	mgr.free()
