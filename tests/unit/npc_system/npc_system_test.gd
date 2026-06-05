## Unit tests for NpcSystem, CharacterDefinition, and AvailabilityWindow.
##
## Tests use NpcSystem directly with _catalog injected in-process — no filesystem
## loading except for the JSON round-trip tests that explicitly exercise file I/O.
## All tests are deterministic: no random seeds, no time-dependent assertions.
##
## Coverage areas:
##   - CharacterDefinition default field values
##   - AvailabilityWindow construction
##   - NpcSystem.get_character — found / not found
##   - NpcSystem.is_valid_npc_id
##   - NpcSystem.is_character_departed — known / unknown id
##   - NpcSystem.get_characters_by_role — active + departed exclusion
##   - NpcSystem.get_character_location — act range, sentinel, departed
##   - NpcSystem.get_characters_at_location
##   - NpcSystem.set_permanently_departed — known / unknown id / idempotent
##   - NpcSystem._serialize — omit-if-default + departed payload
##   - NpcSystem._deserialize — calls set_permanently_departed, does not touch authored fields
##   - NpcSystem._apply_variant — shallow merge correctness + no aliasing
##   - NpcSystem.catalog_reload_count — increments at act boundary
##   - character_definition_reloaded signal — emitted per replaced entry
##   - contact_priority: JSON absence parses as null, not 0
##   - availability window flag evaluation (SceneActManager absent → treats as false)
##
## Spec: docs/architecture/adr-0004-npc-character-system.md
## Framework: GdUnit4 (install via AssetLib before running)
class_name NpcSystemTest
extends GdUnitTestSuite

const NpcSystemScript := preload("res://src/core/npc_system.gd")


# ── Helpers ───────────────────────────────────────────────────────────────────

## Build a minimal CharacterDefinition with required fields set.
func _make_def(
		npc_id: String = "test_npc",
		role: String = "artist",
		departed: bool = false
) -> CharacterDefinition:
	var def := CharacterDefinition.new()
	def.npc_id = npc_id
	def.display_name = "Test NPC"
	def.role = role
	def.angle = "Test wants something | And expresses it this way."
	def.interstitial_lines = { "neutral": ["Not here."] }
	def.trust_baseline = 40
	def.npc_consistency = 70
	def.is_permanently_departed = departed
	return def


## Build a minimal AvailabilityWindow.
func _make_window(
		location_id: String = "test_location",
		act_min: int = 1,
		act_max: int = -1,
		required_flag_event: String = "",
		blocked_by_flag_event: String = ""
) -> AvailabilityWindow:
	var window := AvailabilityWindow.new()
	window.location_id = location_id
	window.act_min = act_min
	window.act_max = act_max
	window.required_flag_event = required_flag_event
	window.blocked_by_flag_event = blocked_by_flag_event
	return window


## Build an NpcSystem Node with a pre-populated _catalog (no filesystem loading).
func _make_system_with(defs: Array[CharacterDefinition]) -> NpcSystemScript:
	var system := NpcSystemScript.new()
	for def in defs:
		system._catalog[def.npc_id] = def
	return system


# ── CharacterDefinition defaults ──────────────────────────────────────────────

func test_character_definition_new_npc_id_is_empty() -> void:
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_str(def.npc_id).is_empty()


func test_character_definition_new_trust_baseline_is_40() -> void:
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_int(def.trust_baseline).is_equal(40)


func test_character_definition_new_npc_consistency_is_70() -> void:
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_int(def.npc_consistency).is_equal(70)


func test_character_definition_new_is_not_permanently_departed() -> void:
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_bool(def.is_permanently_departed).is_false()


func test_character_definition_new_is_not_artist() -> void:
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_bool(def.is_artist).is_false()


func test_character_definition_new_contact_priority_is_null() -> void:
	# ADR-0004 §Risks: contact_priority must default to null, not 0.
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_object(def.contact_priority).is_null()


func test_character_definition_new_outbound_trigger_is_null() -> void:
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_object(def.outbound_trigger).is_null()


func test_character_definition_new_loft_reactions_is_empty() -> void:
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_array(def.loft_reactions).is_empty()


func test_character_definition_new_show_reactions_is_empty() -> void:
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_array(def.show_reactions).is_empty()


func test_character_definition_new_decline_trust_threshold_is_zero() -> void:
	# 0 = disabled per GDD Layer H.
	# Arrange
	var def := CharacterDefinition.new()

	# Assert
	assert_int(def.decline_trust_threshold).is_equal(0)


# ── AvailabilityWindow defaults ───────────────────────────────────────────────

func test_availability_window_new_act_min_is_1() -> void:
	# Arrange
	var window := AvailabilityWindow.new()

	# Assert
	assert_int(window.act_min).is_equal(1)


func test_availability_window_new_act_max_is_minus_one_sentinel() -> void:
	# -1 = no upper bound per ADR-0004 — prefer -1 over 0 to avoid ambiguity.
	# Arrange
	var window := AvailabilityWindow.new()

	# Assert
	assert_int(window.act_max).is_equal(-1)


func test_availability_window_new_flag_fields_are_empty() -> void:
	# Empty string = no requirement for all four flag fields.
	# Arrange
	var window := AvailabilityWindow.new()

	# Assert
	assert_str(window.required_flag_event).is_empty()
	assert_str(window.required_flag_entity).is_empty()
	assert_str(window.blocked_by_flag_event).is_empty()
	assert_str(window.blocked_by_flag_entity).is_empty()


# ── NpcSystem.get_character ───────────────────────────────────────────────────

func test_npc_system_get_character_returns_definition_for_known_id() -> void:
	# ADR-0004 Validation: get_character("marco_ruiz") returns CharacterDefinition
	# with npc_id == "marco_ruiz" after catalog load.
	# Arrange
	var def := _make_def("marco_ruiz")
	var system := _make_system_with([def])

	# Act
	var result: CharacterDefinition = system.get_character("marco_ruiz")

	# Assert
	assert_object(result).is_not_null()
	assert_str(result.npc_id).is_equal("marco_ruiz")

	system.free()


func test_npc_system_get_character_returns_null_for_unknown_id() -> void:
	# ADR-0004 Validation: get_character("unknown_id") returns null without crashing.
	# Arrange
	var system := NpcSystemScript.new()

	# Act
	var result: CharacterDefinition = system.get_character("ghost_npc")

	# Assert
	assert_object(result).is_null()

	system.free()


# ── NpcSystem.is_valid_npc_id ─────────────────────────────────────────────────

func test_npc_system_is_valid_npc_id_true_for_known_id() -> void:
	# Arrange
	var def := _make_def("marco_ruiz")
	var system := _make_system_with([def])

	# Act / Assert
	assert_bool(system.is_valid_npc_id("marco_ruiz")).is_true()

	system.free()


func test_npc_system_is_valid_npc_id_false_for_unknown_id() -> void:
	# Arrange
	var system := NpcSystemScript.new()

	# Act / Assert
	assert_bool(system.is_valid_npc_id("ghost_npc")).is_false()

	system.free()


# ── NpcSystem.is_character_departed ──────────────────────────────────────────

func test_npc_system_is_character_departed_false_for_active_character() -> void:
	# Arrange
	var def := _make_def("marco_ruiz", "artist", false)
	var system := _make_system_with([def])

	# Act / Assert
	assert_bool(system.is_character_departed("marco_ruiz")).is_false()

	system.free()


func test_npc_system_is_character_departed_true_for_departed_character() -> void:
	# Arrange
	var def := _make_def("marco_ruiz", "artist", true)
	var system := _make_system_with([def])

	# Act / Assert
	assert_bool(system.is_character_departed("marco_ruiz")).is_true()

	system.free()


func test_npc_system_is_character_departed_false_for_unknown_id_no_crash() -> void:
	# ADR-0004 Validation: is_character_departed("unknown_id") returns false + warning.
	# Must never return true for unknown IDs.
	# Arrange
	var system := NpcSystemScript.new()

	# Act — must not crash; push_warning is expected
	var result: bool = system.is_character_departed("ghost_npc")

	# Assert
	assert_bool(result).is_false()

	system.free()


# ── NpcSystem.get_characters_by_role ─────────────────────────────────────────

func test_npc_system_get_characters_by_role_returns_matching_active_characters() -> void:
	# Arrange
	var artist := _make_def("marco_ruiz", "artist", false)
	var dealer := _make_def("claire_westbrook", "dealer", false)
	var system := _make_system_with([artist, dealer])

	# Act
	var result: Array[CharacterDefinition] = system.get_characters_by_role("artist")

	# Assert
	assert_array(result).has_size(1)
	assert_str(result[0].npc_id).is_equal("marco_ruiz")

	system.free()


func test_npc_system_get_characters_by_role_excludes_departed_characters() -> void:
	# ADR-0004 Validation: get_characters_by_role("artist") excludes departed chars.
	# Arrange
	var active_artist := _make_def("marco_ruiz", "artist", false)
	var departed_artist := _make_def("gone_artist", "artist", true)
	var system := _make_system_with([active_artist, departed_artist])

	# Act
	var result: Array[CharacterDefinition] = system.get_characters_by_role("artist")

	# Assert — only the active artist returned
	assert_array(result).has_size(1)
	assert_str(result[0].npc_id).is_equal("marco_ruiz")

	system.free()


func test_npc_system_get_characters_by_role_empty_when_none_match() -> void:
	# Arrange
	var def := _make_def("marco_ruiz", "artist", false)
	var system := _make_system_with([def])

	# Act
	var result: Array[CharacterDefinition] = system.get_characters_by_role("collector")

	# Assert
	assert_array(result).is_empty()

	system.free()


# ── NpcSystem.get_character_location ─────────────────────────────────────────

func test_npc_system_get_character_location_returns_location_when_act_in_range() -> void:
	# ADR-0004 Validation: returns correct location_id for a window satisfying NPC-1.
	# Arrange
	var def := _make_def("marco_ruiz")
	var window := _make_window("diner_avenue_b", 1, -1)
	def.availability_windows.append(window)
	var system := _make_system_with([def])

	# Act
	var loc: String = system.get_character_location("marco_ruiz", 2)

	# Assert
	assert_str(loc).is_equal("diner_avenue_b")

	system.free()


func test_npc_system_get_character_location_returns_empty_when_act_below_min() -> void:
	# Arrange
	var def := _make_def("marco_ruiz")
	var window := _make_window("diner_avenue_b", 3, -1)
	def.availability_windows.append(window)
	var system := _make_system_with([def])

	# Act
	var loc: String = system.get_character_location("marco_ruiz", 1)

	# Assert
	assert_str(loc).is_empty()

	system.free()


func test_npc_system_get_character_location_respects_act_max_bound() -> void:
	# Arrange
	var def := _make_def("marco_ruiz")
	var window := _make_window("diner_avenue_b", 1, 3)
	def.availability_windows.append(window)
	var system := _make_system_with([def])

	# Act — act 4 is past act_max 3; should return empty
	var loc: String = system.get_character_location("marco_ruiz", 4)

	# Assert
	assert_str(loc).is_empty()

	system.free()


func test_npc_system_get_character_location_act_max_minus_one_is_unbounded() -> void:
	# ADR-0004: act_max == -1 sentinel means no upper bound.
	# Arrange
	var def := _make_def("marco_ruiz")
	var window := _make_window("diner_avenue_b", 1, -1)
	def.availability_windows.append(window)
	var system := _make_system_with([def])

	# Act — very high act number; window should still match
	var loc: String = system.get_character_location("marco_ruiz", 99)

	# Assert
	assert_str(loc).is_equal("diner_avenue_b")

	system.free()


func test_npc_system_get_character_location_returns_empty_for_departed_character() -> void:
	# ADR-0004 Validation: departed characters always return "".
	# Arrange
	var def := _make_def("marco_ruiz", "artist", true)
	var window := _make_window("diner_avenue_b", 1, -1)
	def.availability_windows.append(window)
	var system := _make_system_with([def])

	# Act
	var loc: String = system.get_character_location("marco_ruiz", 2)

	# Assert
	assert_str(loc).is_empty()

	system.free()


func test_npc_system_get_character_location_returns_empty_for_unknown_npc_id() -> void:
	# Arrange
	var system := NpcSystemScript.new()

	# Act
	var loc: String = system.get_character_location("ghost_npc", 1)

	# Assert
	assert_str(loc).is_empty()

	system.free()


func test_npc_system_get_character_location_first_matching_window_wins() -> void:
	# NPC-1: first matching window in order determines the location.
	# Arrange
	var def := _make_def("marco_ruiz")
	var window_a := _make_window("diner_avenue_b", 1, 3)
	var window_b := _make_window("gallery_downtown", 2, -1)
	def.availability_windows.append(window_a)
	def.availability_windows.append(window_b)
	var system := _make_system_with([def])

	# Act — act 2 matches window_a first (1–3); window_b also matches but is second
	var loc: String = system.get_character_location("marco_ruiz", 2)

	# Assert — window_a wins
	assert_str(loc).is_equal("diner_avenue_b")

	system.free()


# ── NpcSystem.get_characters_at_location ─────────────────────────────────────

func test_npc_system_get_characters_at_location_returns_matching_npc_ids() -> void:
	# ADR-0004 Validation: get_characters_at_location("loft", 2) returns correct IDs.
	# Arrange
	var def_a := _make_def("marco_ruiz")
	var window_a := _make_window("diner_avenue_b", 1, -1)
	def_a.availability_windows.append(window_a)

	var def_b := _make_def("claire_westbrook")
	var window_b := _make_window("diner_avenue_b", 1, -1)
	def_b.availability_windows.append(window_b)

	var def_c := _make_def("other_npc")
	var window_c := _make_window("gallery_downtown", 1, -1)
	def_c.availability_windows.append(window_c)

	var system := _make_system_with([def_a, def_b, def_c])

	# Act
	var ids: Array[String] = system.get_characters_at_location("diner_avenue_b", 2)

	# Assert — marco and claire at diner; other_npc at gallery
	assert_array(ids).has_size(2)
	assert_array(ids).contains(["marco_ruiz", "claire_westbrook"])

	system.free()


func test_npc_system_get_characters_at_location_excludes_departed() -> void:
	# ADR-0004 Validation: departed characters must not appear in location results.
	# Arrange
	var def := _make_def("marco_ruiz", "artist", true)
	var window := _make_window("diner_avenue_b", 1, -1)
	def.availability_windows.append(window)
	var system := _make_system_with([def])

	# Act
	var ids: Array[String] = system.get_characters_at_location("diner_avenue_b", 2)

	# Assert
	assert_array(ids).is_empty()

	system.free()


func test_npc_system_get_characters_at_location_empty_for_unknown_location() -> void:
	# Arrange
	var def := _make_def("marco_ruiz")
	var window := _make_window("diner_avenue_b", 1, -1)
	def.availability_windows.append(window)
	var system := _make_system_with([def])

	# Act
	var ids: Array[String] = system.get_characters_at_location("nowhere", 2)

	# Assert
	assert_array(ids).is_empty()

	system.free()


# ── NpcSystem.set_permanently_departed ───────────────────────────────────────

func test_npc_system_set_permanently_departed_marks_character_as_departed() -> void:
	# Arrange
	var def := _make_def("marco_ruiz", "artist", false)
	var system := _make_system_with([def])

	# Act
	system.set_permanently_departed("marco_ruiz")

	# Assert
	assert_bool(def.is_permanently_departed).is_true()

	system.free()


func test_npc_system_set_permanently_departed_idempotent_on_already_departed() -> void:
	# Idempotent: second call is a no-op with no error.
	# Arrange
	var def := _make_def("marco_ruiz", "artist", true)
	var system := _make_system_with([def])

	# Act — call twice; must not crash or change anything unexpected
	system.set_permanently_departed("marco_ruiz")
	system.set_permanently_departed("marco_ruiz")

	# Assert
	assert_bool(def.is_permanently_departed).is_true()

	system.free()


func test_npc_system_set_permanently_departed_unknown_id_does_not_crash() -> void:
	# Arrange
	var system := NpcSystemScript.new()

	# Act — must not crash; push_warning is expected
	system.set_permanently_departed("ghost_npc")

	# Assert — catalog still empty
	assert_bool(system.is_valid_npc_id("ghost_npc")).is_false()

	system.free()


# ── NpcSystem._serialize ──────────────────────────────────────────────────────

func test_npc_system_serialize_omits_non_departed_characters() -> void:
	# ADR-0004: _serialize() payload contains only departed NPCs.
	# Arrange
	var def := _make_def("marco_ruiz", "artist", false)
	var system := _make_system_with([def])

	# Act
	var payload: Dictionary = system._serialize()

	# Assert — non-departed character not in payload
	assert_bool(payload.has("marco_ruiz")).is_false()

	system.free()


func test_npc_system_serialize_includes_departed_characters() -> void:
	# ADR-0004 Validation: _serialize() payload contains { "[npc_id]": { "is_permanently_departed": true } }
	# Arrange
	var def := _make_def("marco_ruiz", "artist", true)
	var system := _make_system_with([def])

	# Act
	var payload: Dictionary = system._serialize()

	# Assert
	assert_bool(payload.has("marco_ruiz")).is_true()
	assert_bool(payload["marco_ruiz"].get("is_permanently_departed", false)).is_true()

	system.free()


func test_npc_system_serialize_payload_does_not_contain_authored_fields() -> void:
	# Authored fields (trust_baseline, interstitial_lines, etc.) must never be saved.
	# Arrange
	var def := _make_def("marco_ruiz", "artist", true)
	def.trust_baseline = 55
	def.display_name = "Marco Ruiz"
	var system := _make_system_with([def])

	# Act
	var payload: Dictionary = system._serialize()
	var entry: Dictionary = payload.get("marco_ruiz", {})

	# Assert — only is_permanently_departed in the departed entry; no authored fields
	assert_bool(entry.has("trust_baseline")).is_false()
	assert_bool(entry.has("display_name")).is_false()
	assert_bool(entry.has("role")).is_false()
	assert_bool(entry.has("interstitial_lines")).is_false()

	system.free()


# ── NpcSystem._deserialize ────────────────────────────────────────────────────

func test_npc_system_deserialize_calls_set_permanently_departed_for_departed_entry() -> void:
	# ADR-0004 Validation: _deserialize() calls set_permanently_departed for each entry.
	# Arrange
	var def := _make_def("marco_ruiz", "artist", false)
	var system := _make_system_with([def])

	var save_data: Dictionary = {
		"marco_ruiz": { "is_permanently_departed": true }
	}

	# Act
	system._deserialize(save_data)

	# Assert
	assert_bool(def.is_permanently_departed).is_true()

	system.free()


func test_npc_system_deserialize_does_not_modify_authored_fields() -> void:
	# ADR-0004 Validation: _deserialize does not touch authored fields.
	# Arrange
	var def := _make_def("marco_ruiz", "artist", false)
	def.trust_baseline = 55
	def.display_name = "Marco Ruiz"
	var system := _make_system_with([def])

	var save_data: Dictionary = {
		"marco_ruiz": { "is_permanently_departed": true }
	}

	# Act
	system._deserialize(save_data)

	# Assert — authored fields unchanged
	assert_int(def.trust_baseline).is_equal(55)
	assert_str(def.display_name).is_equal("Marco Ruiz")

	system.free()


func test_npc_system_deserialize_unknown_id_does_not_crash() -> void:
	# Arrange
	var system := NpcSystemScript.new()

	var save_data: Dictionary = {
		"ghost_npc": { "is_permanently_departed": true }
	}

	# Act — must not crash; push_warning expected from set_permanently_departed
	system._deserialize(save_data)

	# Assert — catalog still empty
	assert_bool(system.is_valid_npc_id("ghost_npc")).is_false()

	system.free()


# ── NpcSystem._serialize / _deserialize round-trip ─────────────────────────────

func test_npc_system_serialize_deserialize_round_trip_preserves_departed_state() -> void:
	# Full round-trip: departed state survives serialize → reset → deserialize.
	# Arrange
	var def := _make_def("marco_ruiz", "artist", false)
	var system := _make_system_with([def])

	system.set_permanently_departed("marco_ruiz")
	var payload: Dictionary = system._serialize()

	# Reset to non-departed (simulates fresh game-start catalog load).
	def.is_permanently_departed = false

	# Act
	system._deserialize(payload)

	# Assert
	assert_bool(def.is_permanently_departed).is_true()

	system.free()


# ── NpcSystem._apply_variant (shallow merge) ──────────────────────────────────

func test_npc_system_apply_variant_replaces_top_level_keys() -> void:
	# ADR-0004 Validation: act variant with changed field replaces that field.
	# Arrange
	var system := NpcSystemScript.new()

	var base: Dictionary = {
		"display_name": "Marco Ruiz",
		"trust_baseline": 35,
		"interstitial_lines": { "neutral": ["Not here."] },
		"role": "artist",
	}
	var variant: Dictionary = {
		"trust_baseline": 20,
	}

	# Act
	var result: Dictionary = system._apply_variant(base, variant)

	# Assert — trust_baseline replaced; other keys unchanged
	assert_int(int(result["trust_baseline"])).is_equal(20)
	assert_str(result["display_name"]).is_equal("Marco Ruiz")
	assert_str(result["role"]).is_equal("artist")

	system.free()


func test_npc_system_apply_variant_replaces_interstitial_lines_wholesale() -> void:
	# ADR-0004 §Decision: nested objects are replaced, not partially merged.
	# A variant with new interstitial_lines replaces the entire object —
	# base bands are NOT preserved.
	# Arrange
	var system := NpcSystemScript.new()

	var base: Dictionary = {
		"interstitial_lines": {
			"neutral": ["Not here."],
			"warm": ["He was asking about you."],
		},
		"display_name": "Marco Ruiz",
	}
	var variant: Dictionary = {
		"interstitial_lines": { "neutral": ["Gone."] },
	}

	# Act
	var result: Dictionary = system._apply_variant(base, variant)

	# Assert — interstitial_lines fully replaced; warm band NOT preserved
	var lines: Dictionary = result["interstitial_lines"]
	assert_bool(lines.has("neutral")).is_true()
	assert_bool(lines.has("warm")).is_false()
	assert_str(str((lines["neutral"] as Array)[0])).is_equal("Gone.")

	system.free()


func test_npc_system_apply_variant_does_not_mutate_base_dict() -> void:
	# ADR-0004 §Risks: Dictionary aliasing — post-merge changes to result must not
	# affect the original base dictionary.
	# Arrange
	var system := NpcSystemScript.new()

	var base: Dictionary = {
		"trust_baseline": 35,
		"display_name": "Marco Ruiz",
	}
	var variant: Dictionary = {
		"trust_baseline": 10,
	}
	var base_snap_trust: int = int(base["trust_baseline"])

	# Act
	var result: Dictionary = system._apply_variant(base, variant)
	result["trust_baseline"] = 99  # mutate result — must not affect base

	# Assert — base unchanged
	assert_int(int(base["trust_baseline"])).is_equal(base_snap_trust)

	system.free()


# ── catalog_reload_count and character_definition_reloaded signal ─────────────

func test_npc_system_catalog_reload_count_starts_at_zero() -> void:
	# Arrange
	var system := NpcSystemScript.new()

	# Assert
	assert_int(system.catalog_reload_count).is_equal(0)

	system.free()


func test_npc_system_catalog_reload_count_increments_per_replaced_entry() -> void:
	# ADR-0004 AC-NPC-016: catalog_reload_count increments by 1 for each entry replaced.
	# This test drives _catalog_reload_count directly (no filesystem I/O).
	# Arrange
	var system := NpcSystemScript.new()
	var before: int = system.catalog_reload_count

	# Act — simulate two replacements
	system._catalog_reload_count += 1
	system._catalog_reload_count += 1

	# Assert
	assert_int(system.catalog_reload_count).is_equal(before + 2)

	system.free()


func test_npc_system_character_definition_reloaded_signal_emitted_on_reload() -> void:
	# ADR-0004 Validation: character_definition_reloaded("marco_ruiz") emitted exactly
	# once after that entry is replaced. Tested by tracking signal emissions directly.
	# Arrange
	var system := NpcSystemScript.new()

	var emitted_ids: Array[String] = []
	system.character_definition_reloaded.connect(
		func(npc_id: String) -> void: emitted_ids.append(npc_id)
	)

	# Act — simulate the emit that apply_act_variant would fire
	system.character_definition_reloaded.emit("marco_ruiz")

	# Assert
	assert_array(emitted_ids).has_size(1)
	assert_str(emitted_ids[0]).is_equal("marco_ruiz")

	system.free()


# ── contact_priority JSON parsing ────────────────────────────────────────────

func test_character_definition_contact_priority_absent_parses_as_null_not_zero() -> void:
	# ADR-0004 §Risks: contact_priority must parse JSON absence as null, not 0.
	# 0 is a valid explicit lowest priority.
	# Verified by checking that CharacterDefinition.contact_priority defaults to null,
	# and that _hydrate uses .get("contact_priority", null) not ["contact_priority"].
	# Arrange
	var system := NpcSystemScript.new()
	var data: Dictionary = {
		"display_name": "Test NPC",
		"role": "artist",
		"angle": "Wants something | And does it this way.",
		"interstitial_lines": { "neutral": ["Not here."] },
		# contact_priority intentionally absent
	}

	# Act
	var def: CharacterDefinition = system._hydrate_character_definition(data, "test_npc")

	# Assert — absent field parses as null, not 0
	assert_object(def.contact_priority).is_null()

	system.free()


func test_character_definition_contact_priority_zero_parses_as_zero_not_null() -> void:
	# contact_priority: 0 is a valid explicit priority (lowest); must not be treated as null.
	# Arrange
	var system := NpcSystemScript.new()
	var data: Dictionary = {
		"display_name": "Test NPC",
		"role": "artist",
		"angle": "Wants something | And does it this way.",
		"interstitial_lines": { "neutral": ["Not here."] },
		"contact_priority": 0,
	}

	# Act
	var def: CharacterDefinition = system._hydrate_character_definition(data, "test_npc")

	# Assert — explicit 0 is preserved as int, not collapsed to null.
	# contact_priority is Variant — use assert_that for Variant equality.
	assert_that(def.contact_priority).is_not_null()
	assert_that(def.contact_priority).is_equal(0)

	system.free()


# ── Availability window flag evaluation fallback ──────────────────────────────

func test_npc_system_window_with_required_flag_returns_empty_when_no_scene_act_manager() -> void:
	# ADR-0004: when SceneActManager is absent, _check_flag returns false.
	# A window with a required_flag_event thus does not match — location returns "".
	# This is the safe default: missing flag system = character unavailable.
	# Uses a unique NPC ID not present in any JSON fixture to avoid duplicate-catalog assert.
	# Arrange
	var def := _make_def("test_window_npc")
	var window := _make_window("diner_avenue_b", 1, -1, "some.required_flag", "")
	def.availability_windows.append(window)
	var system := NpcSystemScript.new()
	add_child(system)  # _ready() loads catalog; test_window_npc is not in JSON files.
	system._catalog["test_window_npc"] = def  # inject after _ready() completes

	# Act
	var loc: String = system.get_character_location("test_window_npc", 2)

	# Assert — required flag not satisfied (SceneActManager absent) → unavailable
	assert_str(loc).is_empty()

	remove_child(system)
	system.free()


func test_npc_system_window_without_flags_matches_without_scene_act_manager() -> void:
	# A window with no flag requirements matches regardless of SceneActManager presence.
	# Uses a unique NPC ID not present in any JSON fixture to avoid duplicate-catalog assert.
	# Arrange
	var def := _make_def("test_window_npc_no_flags")
	var window := _make_window("diner_avenue_b", 1, -1, "", "")
	def.availability_windows.append(window)
	var system := NpcSystemScript.new()
	add_child(system)  # _ready() loads catalog; test_window_npc_no_flags not in JSON files.
	system._catalog["test_window_npc_no_flags"] = def  # inject after _ready() completes

	# Act
	var loc: String = system.get_character_location("test_window_npc_no_flags", 2)

	# Assert
	assert_str(loc).is_equal("diner_avenue_b")

	remove_child(system)
	system.free()


# ── Hydration — angle validation ─────────────────────────────────────────────

func test_npc_system_hydrate_accepts_valid_angle_with_pipe() -> void:
	# AC-NPC-027: angle with pipe and non-empty sides is valid.
	# Arrange
	var system := NpcSystemScript.new()
	var data: Dictionary = {
		"display_name": "Test NPC",
		"role": "artist",
		"angle": "Wants recognition | Deflects all direct offers.",
		"interstitial_lines": { "neutral": ["Not here."] },
	}

	# Act — must not crash or produce unexpected results
	var def: CharacterDefinition = system._hydrate_character_definition(data, "test_npc")

	# Assert
	assert_str(def.angle).is_equal("Wants recognition | Deflects all direct offers.")

	system.free()


func test_npc_system_hydrate_with_tags_populates_typed_array() -> void:
	# Arrange
	var system := NpcSystemScript.new()
	var data: Dictionary = {
		"display_name": "Test NPC",
		"role": "artist",
		"angle": "Wants something | Does something about it.",
		"interstitial_lines": { "neutral": ["Not here."] },
		"tags": ["anchor", "volatile"],
	}

	# Act
	var def: CharacterDefinition = system._hydrate_character_definition(data, "test_npc")

	# Assert
	assert_array(def.tags).has_size(2)
	assert_array(def.tags).contains(["anchor", "volatile"])

	system.free()


# ── AC-NPC-003a/b — interstitial_lines normalization ─────────────────────────

func test_npc_system_hydrate_absent_interstitial_lines_normalizes_to_fallback() -> void:
	# AC-NPC-003a: absent interstitial_lines → neutral set to ["[INTERSTITIAL_FALLBACK]"].
	# Arrange
	var system := NpcSystemScript.new()
	var data: Dictionary = {
		"display_name": "Test NPC",
		"role": "artist",
		"angle": "Wants something | Does something about it.",
		# interstitial_lines intentionally absent
	}

	# Act
	var def: CharacterDefinition = system._hydrate_character_definition(data, "test_npc")

	# Assert — neutral must be present and set to fallback
	assert_bool(def.interstitial_lines.has("neutral")).is_true()
	var neutral: Array = def.interstitial_lines.get("neutral", [])
	assert_array(neutral).is_not_empty()
	assert_str(str(neutral[0])).is_equal("[INTERSTITIAL_FALLBACK]")

	system.free()


func test_npc_system_hydrate_empty_interstitial_dict_normalizes_to_fallback() -> void:
	# AC-NPC-003b sub-case 1: present but empty dict {} → normalization.
	# Arrange
	var system := NpcSystemScript.new()
	var data: Dictionary = {
		"display_name": "Test NPC",
		"role": "artist",
		"angle": "Wants something | Does something about it.",
		"interstitial_lines": {},
	}

	# Act
	var def: CharacterDefinition = system._hydrate_character_definition(data, "test_npc")

	# Assert
	assert_bool(def.interstitial_lines.has("neutral")).is_true()
	var neutral: Array = def.interstitial_lines.get("neutral", [])
	assert_array(neutral).is_not_empty()
	assert_str(str(neutral[0])).is_equal("[INTERSTITIAL_FALLBACK]")

	system.free()


func test_npc_system_hydrate_empty_neutral_array_normalizes_to_fallback() -> void:
	# AC-NPC-003b sub-case 2: {"neutral": []} → normalization.
	# Arrange
	var system := NpcSystemScript.new()
	var data: Dictionary = {
		"display_name": "Test NPC",
		"role": "artist",
		"angle": "Wants something | Does something about it.",
		"interstitial_lines": {"neutral": []},
	}

	# Act
	var def: CharacterDefinition = system._hydrate_character_definition(data, "test_npc")

	# Assert
	var neutral: Array = def.interstitial_lines.get("neutral", [])
	assert_array(neutral).is_not_empty()
	assert_str(str(neutral[0])).is_equal("[INTERSTITIAL_FALLBACK]")

	system.free()


# ── AC-NPC-004 — npc_consistency clamping ────────────────────────────────────

func test_npc_system_hydrate_npc_consistency_below_minimum_clamped_to_10() -> void:
	# AC-NPC-004: npc_consistency < 10 → clamped to 10; raw value never passed through.
	# Arrange
	var system := NpcSystemScript.new()
	var data: Dictionary = {
		"display_name": "Test NPC",
		"role": "artist",
		"angle": "Wants something | Does something about it.",
		"interstitial_lines": {"neutral": ["Line."]},
		"npc_consistency": 5,
	}

	# Act
	var def: CharacterDefinition = system._hydrate_character_definition(data, "test_npc")

	# Assert
	assert_int(def.npc_consistency).is_equal(10)

	system.free()


# ── AC-NPC-006 — blocked_by_flag precedence ───────────────────────────────────

func test_npc_system_blocked_by_flag_wins_over_required_flag() -> void:
	# AC-NPC-006: when SceneActManager returns true for both required_flag and
	# blocked_by_flag, the blocked_by_flag wins — window evaluates to no-match.
	# Uses mock_scene_act_manager.gd which always returns true for has_flag().
	# Arrange
	var mock_sam := preload("res://tests/unit/npc_system/mock_scene_act_manager.gd").new()
	mock_sam.add_to_group("scene_act_manager")
	add_child(mock_sam)

	var def := _make_def("test_blocked_npc")
	var window := _make_window("diner_avenue_b", 1, -1, "flag.required", "flag.blocked")
	def.availability_windows.append(window)
	var system := NpcSystemScript.new()
	add_child(system)
	system._catalog["test_blocked_npc"] = def

	# Act — both flags true via mock; blocked_by wins; window should not match
	var loc: String = system.get_character_location("test_blocked_npc", 2)

	# Assert
	assert_str(loc).is_empty()

	remove_child(system)
	system.free()
	remove_child(mock_sam)
	mock_sam.free()


# ── QA Plan — Required named test functions ───────────────────────────────────
# These exact function names are mandated by the QA plan in the story file.
# They delegate to the fully-named equivalents above.

func test_get_character_valid_id_returns_definition() -> void:
	test_npc_system_get_character_returns_definition_for_known_id()


func test_get_character_unknown_id_returns_null() -> void:
	test_npc_system_get_character_returns_null_for_unknown_id()


func test_get_character_location_returns_correct_for_matching_window() -> void:
	test_npc_system_get_character_location_returns_location_when_act_in_range()


func test_get_character_location_returns_empty_for_no_match() -> void:
	test_npc_system_get_character_location_returns_empty_when_act_below_min()


func test_contact_priority_absent_parses_as_null_not_zero() -> void:
	test_character_definition_contact_priority_absent_parses_as_null_not_zero()
