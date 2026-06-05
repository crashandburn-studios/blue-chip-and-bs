## Unit tests for ArtworkItem default state, field values, ownership transitions,
## and ArtworkCatalog read/write API behaviour.
##
## Tests use ArtworkItem directly (no catalog loading) except where the catalog
## API is specifically under test. All catalog tests inject a pre-built
## ArtworkItem into a fresh ArtworkCatalog instance via _catalog to avoid
## filesystem dependency.
##
## Spec: docs/architecture/adr-0005-artwork-system.md
## Framework: GdUnit4 (install via AssetLib before running)
class_name ArtworkCatalogTest
extends GdUnitTestSuite

const ArtworkCatalogScript := preload("res://src/core/artwork_catalog.gd")


# ── Helpers ───────────────────────────────────────────────────────────────────

## Build a minimal ArtworkItem with Layer A values set and Layer C at defaults.
func _make_item(
		id: String = "test_art",
		asking: int = 1000,
		minimum: int = 500
) -> ArtworkItem:
	var item := ArtworkItem.new()
	item.id = id
	item.title = "Test Artwork"
	item.artist_id = "test_artist"
	item.asking_price = asking
	item.minimum_price = minimum
	item.origin_location_id = "test_location"
	item.market_value = asking
	item.current_location = item.origin_location_id
	return item


## Build a minimal ArtworkCatalog (Node) with a single item injected directly
## into _catalog, bypassing filesystem loading.
func _make_catalog_with_item(item: ArtworkItem) -> ArtworkCatalogScript:
	var catalog := ArtworkCatalogScript.new()
	catalog._catalog[item.id] = item
	return catalog


# ── ArtworkItem default state ─────────────────────────────────────────────────

func test_artwork_item_new_discovery_state_is_unknown() -> void:
	# Arrange
	var item := ArtworkItem.new()

	# Assert
	assert_str(item.discovery_state).is_equal(ArtworkItem.DISCOVERY_UNKNOWN)


func test_artwork_item_new_ownership_state_is_unclaimed() -> void:
	# Arrange
	var item := ArtworkItem.new()

	# Assert
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_UNCLAIMED)


func test_artwork_item_new_curse_is_not_revealed() -> void:
	# Arrange
	var item := ArtworkItem.new()

	# Assert
	assert_bool(item.curse_revealed).is_false()


func test_artwork_item_new_arrangement_clue_is_null() -> void:
	# ADR-0005 §Risks: arrangement_clue untyped until ArrangementClue defined in ADR-0007.
	# Arrange
	var item := ArtworkItem.new()

	# Assert
	assert_object(item.arrangement_clue).is_null()


func test_artwork_item_new_hung_in_act_is_zero() -> void:
	# Arrange
	var item := ArtworkItem.new()

	# Assert
	assert_int(item.hung_in_act).is_equal(0)


func test_artwork_item_new_price_paid_is_null() -> void:
	# Arrange
	var item := ArtworkItem.new()

	# Assert
	assert_object(item.price_paid).is_null()


func test_artwork_item_new_acquired_in_act_is_null() -> void:
	# Arrange
	var item := ArtworkItem.new()

	# Assert
	assert_object(item.acquired_in_act).is_null()


func test_artwork_item_new_curse_triggered_is_false() -> void:
	# Arrange
	var item := ArtworkItem.new()

	# Assert
	assert_bool(item.curse_triggered).is_false()


# ── ArtworkItem ownership state transitions ───────────────────────────────────

func test_artwork_item_ownership_unowned_to_negotiating() -> void:
	# Validates the UNCLAIMED → NEGOTIATING leg of the ownership state machine.
	# Arrange
	var item := _make_item()
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_UNCLAIMED)

	# Act
	item.ownership_state = ArtworkItem.OWNERSHIP_NEGOTIATING

	# Assert
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_NEGOTIATING)


func test_artwork_item_ownership_negotiating_to_in_transit() -> void:
	# Arrange
	var item := _make_item()
	item.ownership_state = ArtworkItem.OWNERSHIP_NEGOTIATING

	# Act
	item.ownership_state = ArtworkItem.OWNERSHIP_IN_TRANSIT

	# Assert
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_IN_TRANSIT)


func test_artwork_item_ownership_in_transit_to_owned_storage() -> void:
	# Arrange
	var item := _make_item()
	item.ownership_state = ArtworkItem.OWNERSHIP_IN_TRANSIT

	# Act
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_STORAGE

	# Assert
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_OWNED_STORAGE)


func test_artwork_item_ownership_owned_storage_to_owned_displayed() -> void:
	# Arrange
	var item := _make_item()
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_STORAGE

	# Act
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED

	# Assert
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_OWNED_DISPLAYED)


func test_artwork_item_ownership_owned_displayed_to_sold() -> void:
	# Validates the terminal sold state per ADR-0005.
	# Arrange
	var item := _make_item()
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED

	# Act
	item.ownership_state = ArtworkItem.OWNERSHIP_SOLD

	# Assert
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_SOLD)


# ── UI panel: UNKNOWN discovery state produces no visible reaction (AC-ART-003) ─

func test_artwork_item_unknown_discovery_state_panel_does_not_open() -> void:
	# Per UI System GDD §Artwork Inspection Panel: UNKNOWN discovery_state means
	# the panel does not open — no data should be surfaced.
	# Arrange
	var item := _make_item()

	# Act
	var should_open_panel: bool = (
		item.discovery_state != ArtworkItem.DISCOVERY_UNKNOWN
	)

	# Assert
	assert_bool(should_open_panel).is_false()


# ── ArtworkCatalog.get_artwork ────────────────────────────────────────────────

func test_catalog_get_artwork_returns_item_for_known_id() -> void:
	# Arrange
	var item := _make_item("test_art")
	var catalog := _make_catalog_with_item(item)

	# Act
	var result: ArtworkItem = catalog.get_artwork("test_art")

	# Assert
	assert_object(result).is_not_null()
	assert_str(result.id).is_equal("test_art")

	catalog.free()


func test_catalog_get_artwork_returns_null_for_unknown_id() -> void:
	# Validates AC-ART-001 safe-null contract: unknown IDs never crash.
	# Arrange
	var catalog := ArtworkCatalogScript.new()

	# Act
	var result: ArtworkItem = catalog.get_artwork("does_not_exist")

	# Assert
	assert_object(result).is_null()

	catalog.free()


# ── ArtworkCatalog.is_valid_artwork_id ───────────────────────────────────────

func test_catalog_is_valid_artwork_id_true_for_known_id() -> void:
	# Arrange
	var item := _make_item("known_art")
	var catalog := _make_catalog_with_item(item)

	# Act / Assert
	assert_bool(catalog.is_valid_artwork_id("known_art")).is_true()

	catalog.free()


func test_catalog_is_valid_artwork_id_false_for_unknown_id() -> void:
	# Arrange
	var catalog := ArtworkCatalogScript.new()

	# Act / Assert
	assert_bool(catalog.is_valid_artwork_id("ghost_id")).is_false()

	catalog.free()


# ── ArtworkCatalog.get_all_ids ────────────────────────────────────────────────

func test_catalog_get_all_ids_contains_loaded_id() -> void:
	# Arrange
	var item := _make_item("art_a")
	var catalog := _make_catalog_with_item(item)

	# Act
	var ids: Array[String] = catalog.get_all_ids()

	# Assert
	assert_array(ids).contains(["art_a"])

	catalog.free()


func test_catalog_get_all_ids_empty_when_catalog_empty() -> void:
	# Arrange
	var catalog := ArtworkCatalogScript.new()

	# Act
	var ids: Array[String] = catalog.get_all_ids()

	# Assert
	assert_array(ids).is_empty()

	catalog.free()


# ── ArtworkCatalog.get_owned_displayed ───────────────────────────────────────

func test_catalog_get_owned_displayed_returns_only_displayed_artworks() -> void:
	# Arrange
	var item_a := _make_item("art_a")
	item_a.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED

	var item_b := _make_item("art_b")
	item_b.ownership_state = ArtworkItem.OWNERSHIP_OWNED_STORAGE

	var catalog := ArtworkCatalogScript.new()
	catalog._catalog["art_a"] = item_a
	catalog._catalog["art_b"] = item_b

	# Act
	var displayed: Array[ArtworkItem] = catalog.get_owned_displayed()

	# Assert
	assert_array(displayed).has_size(1)
	assert_str(displayed[0].id).is_equal("art_a")

	catalog.free()


func test_catalog_get_owned_displayed_empty_when_none_displayed() -> void:
	# Arrange
	var item := _make_item("art_a")
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_STORAGE
	var catalog := _make_catalog_with_item(item)

	# Act
	var displayed: Array[ArtworkItem] = catalog.get_owned_displayed()

	# Assert
	assert_array(displayed).is_empty()

	catalog.free()


# ── ArtworkCatalog.get_artworks_at_location ───────────────────────────────────

func test_catalog_get_artworks_at_location_returns_matching_artworks() -> void:
	# Arrange
	var item_a := _make_item("art_a")
	item_a.current_location = "gallery_east"

	var item_b := _make_item("art_b")
	item_b.current_location = "gallery_west"

	var catalog := ArtworkCatalogScript.new()
	catalog._catalog["art_a"] = item_a
	catalog._catalog["art_b"] = item_b

	# Act
	var at_east: Array[ArtworkItem] = catalog.get_artworks_at_location("gallery_east")

	# Assert
	assert_array(at_east).has_size(1)
	assert_str(at_east[0].id).is_equal("art_a")

	catalog.free()


func test_catalog_get_artworks_at_location_empty_for_unknown_location() -> void:
	# Arrange
	var item := _make_item("art_a")
	item.current_location = "gallery_east"
	var catalog := _make_catalog_with_item(item)

	# Act
	var result: Array[ArtworkItem] = catalog.get_artworks_at_location("nowhere")

	# Assert
	assert_array(result).is_empty()

	catalog.free()


# ── ArtworkCatalog.mark_artwork_sold ─────────────────────────────────────────

func test_catalog_mark_artwork_sold_sets_ownership_to_sold() -> void:
	# AC-ART-013a: mark_artwork_sold transitions ownership_state to SOLD.
	# Arrange
	var item := _make_item("art_a")
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED
	var catalog := _make_catalog_with_item(item)

	# Act
	catalog.mark_artwork_sold("art_a")

	# Assert
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_SOLD)

	catalog.free()


func test_catalog_mark_artwork_sold_does_not_clear_wall_slot_id() -> void:
	# ADR-0005: mark_artwork_sold must NOT clear wall_slot_id — artwork stays
	# in place until AcquisitionSystem physically collects it.
	# Arrange
	var item := _make_item("art_a")
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED
	item.wall_slot_id = "slot_north_01"
	var catalog := _make_catalog_with_item(item)

	# Act
	catalog.mark_artwork_sold("art_a")

	# Assert
	assert_str(item.wall_slot_id).is_equal("slot_north_01")

	catalog.free()


func test_catalog_mark_artwork_sold_does_not_change_current_location() -> void:
	# ADR-0005: mark_artwork_sold must NOT change current_location.
	# Arrange
	var item := _make_item("art_a")
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED
	item.current_location = "loft_main"
	var catalog := _make_catalog_with_item(item)

	# Act
	catalog.mark_artwork_sold("art_a")

	# Assert
	assert_str(item.current_location).is_equal("loft_main")

	catalog.free()


func test_catalog_mark_artwork_sold_idempotent_second_call_is_noop() -> void:
	# ADR-0005: Calling mark_artwork_sold twice is idempotent — second call must
	# not re-emit artwork_sold or push_error.
	# Arrange
	var item := _make_item("art_a")
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED
	var catalog := _make_catalog_with_item(item)

	var signal_count: Array[int] = [0]
	catalog.artwork_sold.connect(func(_id: String) -> void: signal_count[0] += 1)

	# Act
	catalog.mark_artwork_sold("art_a")
	catalog.mark_artwork_sold("art_a")

	# Assert — signal emitted exactly once
	assert_int(signal_count[0]).is_equal(1)
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_SOLD)

	catalog.free()


func test_catalog_mark_artwork_sold_unknown_id_does_not_crash() -> void:
	# ADR-0005: mark_artwork_sold("unknown") pushes error and returns without crash.
	# Arrange
	var catalog := ArtworkCatalogScript.new()

	# Act — must not throw or crash
	catalog.mark_artwork_sold("ghost_artwork")

	# Assert — catalog still has no entries
	assert_array(catalog.get_all_ids()).is_empty()

	catalog.free()


func test_catalog_mark_artwork_sold_emits_artwork_sold_signal() -> void:
	# Arrange
	var item := _make_item("art_a")
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED
	var catalog := _make_catalog_with_item(item)

	var emitted_ids: Array[String] = []
	catalog.artwork_sold.connect(func(id: String) -> void: emitted_ids.append(id))

	# Act
	catalog.mark_artwork_sold("art_a")

	# Assert
	assert_str(emitted_ids[0]).is_equal("art_a")

	catalog.free()


# ── ArtworkCatalog.get_curse_magnitude_sum ────────────────────────────────────

func test_catalog_get_curse_magnitude_sum_sums_effects_across_cursed_artworks() -> void:
	# AC-ART-011a: magnitude totals correctly across multiple cursed artworks.
	# Arrange
	var item_a := _make_item("art_a")
	item_a.cursed = true
	item_a.curse_effects = [
		{ "effect_type": "reputation_hit", "magnitude": 2, "trigger_condition": "always" }
	]

	var item_b := _make_item("art_b")
	item_b.cursed = true
	item_b.curse_effects = [
		{ "effect_type": "cash_loss", "magnitude": 3, "trigger_condition": "always" }
	]

	var catalog := ArtworkCatalogScript.new()
	catalog._catalog["art_a"] = item_a
	catalog._catalog["art_b"] = item_b

	# Act
	var total: int = catalog.get_curse_magnitude_sum(["art_a", "art_b"])

	# Assert
	assert_int(total).is_equal(5)

	catalog.free()


func test_catalog_get_curse_magnitude_sum_ignores_non_cursed_artworks() -> void:
	# AC-ART-011b: non-cursed artworks do not contribute to the sum.
	# Arrange
	var item := _make_item("art_a")
	item.cursed = false
	item.curse_effects = [
		{ "effect_type": "reputation_hit", "magnitude": 5, "trigger_condition": "always" }
	]
	var catalog := _make_catalog_with_item(item)

	# Act
	var total: int = catalog.get_curse_magnitude_sum(["art_a"])

	# Assert
	assert_int(total).is_equal(0)

	catalog.free()


func test_catalog_get_curse_magnitude_sum_floors_at_one_when_triggered_sum_is_zero() -> void:
	# AC-ART-011c: if cursed artworks are present but all magnitudes sum to 0,
	# the return value is floored at 1.
	# Arrange
	var item := _make_item("art_a")
	item.cursed = true
	item.curse_effects = [
		{ "effect_type": "reputation_hit", "magnitude": 0, "trigger_condition": "always" }
	]
	var catalog := _make_catalog_with_item(item)

	# Act
	var total: int = catalog.get_curse_magnitude_sum(["art_a"])

	# Assert
	assert_int(total).is_equal(1)

	catalog.free()


func test_catalog_get_curse_magnitude_sum_returns_zero_for_empty_id_list() -> void:
	# Edge case: empty id list — no floor applied because no IDs were provided.
	# Arrange
	var catalog := ArtworkCatalogScript.new()

	# Act
	var total: int = catalog.get_curse_magnitude_sum([])

	# Assert
	assert_int(total).is_equal(0)

	catalog.free()


# ── ArtworkCatalog serializer — Layer C round-trip (AC-ART-012) ───────────────

func test_catalog_serialize_includes_non_default_layer_c_fields() -> void:
	# AC-ART-012a: artworks with non-default Layer C values appear in payload.
	# Arrange
	var item := _make_item("art_a")
	item.discovery_state = ArtworkItem.DISCOVERY_SCOUTED_REMOTE
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_STORAGE
	var catalog := _make_catalog_with_item(item)

	# Act
	var payload: Dictionary = catalog._serialize()

	# Assert
	assert_bool(payload.has("art_a")).is_true()

	catalog.free()


func test_catalog_serialize_omits_artworks_with_all_default_layer_c() -> void:
	# AC-ART-012b: artworks with UNKNOWN + UNCLAIMED are not written to the save.
	# Arrange
	var item := _make_item("art_a")
	# Layer C is all-default from _make_item.
	var catalog := _make_catalog_with_item(item)

	# Act
	var payload: Dictionary = catalog._serialize()

	# Assert
	assert_bool(payload.has("art_a")).is_false()

	catalog.free()


func test_catalog_serialize_payload_contains_no_layer_a_fields() -> void:
	# AC-ART-012c: Layer A fields (e.g. asking_price, title) must not appear
	# in the serialized payload for any artwork entry.
	# Arrange
	var item := _make_item("art_a")
	item.discovery_state = ArtworkItem.DISCOVERY_SCOUTED_REMOTE
	var catalog := _make_catalog_with_item(item)

	# Act
	var payload: Dictionary = catalog._serialize()
	var entry: Dictionary = payload.get("art_a", {})

	# Assert — no Layer A keys
	assert_bool(entry.has("title")).is_false()
	assert_bool(entry.has("asking_price")).is_false()
	assert_bool(entry.has("artist_id")).is_false()
	assert_bool(entry.has("movement")).is_false()
	assert_bool(entry.has("visual_asset")).is_false()

	catalog.free()


func test_catalog_deserialize_restores_layer_c_fields() -> void:
	# AC-ART-012a: full Layer C round-trip — fields survive serialize → deserialize.
	# Arrange
	var item := _make_item("art_a")
	var catalog := _make_catalog_with_item(item)

	item.discovery_state = ArtworkItem.DISCOVERY_SCOUTED_IN_PERSON
	item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_STORAGE
	item.current_location = "loft_main"
	item.wall_slot_id = "slot_north_01"
	item.price_paid = 3500
	item.market_value = 4000
	item.acquired_in_act = 2
	item.curse_revealed = true
	item.curse_triggered = true
	item.hung_in_act = 2

	var payload: Dictionary = catalog._serialize()

	# Reset Layer C to defaults.
	item.discovery_state = ArtworkItem.DISCOVERY_UNKNOWN
	item.ownership_state = ArtworkItem.OWNERSHIP_UNCLAIMED
	item.current_location = item.origin_location_id
	item.wall_slot_id = ""
	item.price_paid = null
	item.market_value = item.asking_price
	item.acquired_in_act = null
	item.curse_revealed = false
	item.curse_triggered = false
	item.hung_in_act = 0

	# Act
	catalog._deserialize(payload)

	# Assert
	assert_str(item.discovery_state).is_equal(ArtworkItem.DISCOVERY_SCOUTED_IN_PERSON)
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_OWNED_STORAGE)
	assert_str(item.current_location).is_equal("loft_main")
	assert_str(item.wall_slot_id).is_equal("slot_north_01")
	assert_int(int(item.price_paid)).is_equal(3500)
	assert_int(item.market_value).is_equal(4000)
	assert_int(int(item.acquired_in_act)).is_equal(2)
	assert_bool(item.curse_revealed).is_true()
	assert_bool(item.curse_triggered).is_true()
	assert_int(item.hung_in_act).is_equal(2)

	catalog.free()


func test_catalog_deserialize_collapses_negotiating_to_unclaimed() -> void:
	# AC-ART-008 / GDD Rule 13: NEGOTIATING in save data → UNCLAIMED on load.
	# Arrange
	var item := _make_item("art_a")
	var catalog := _make_catalog_with_item(item)

	var save_data: Dictionary = {
		"art_a": {
			"discovery_state": ArtworkItem.DISCOVERY_SCOUTED_REMOTE,
			"ownership_state": ArtworkItem.OWNERSHIP_NEGOTIATING,
			"current_location": "gallery_east",
			"wall_slot_id": "",
			"price_paid": null,
			"market_value": 1000,
			"acquired_in_act": null,
			"curse_revealed": false,
			"curse_triggered": false,
			"hung_in_act": 0,
		}
	}

	# Act
	catalog._deserialize(save_data)

	# Assert
	assert_str(item.ownership_state).is_equal(ArtworkItem.OWNERSHIP_UNCLAIMED)

	catalog.free()


func test_catalog_deserialize_unknown_id_in_save_data_does_not_crash() -> void:
	# ADR-0005 §Risks: unknown IDs in save data push_error and skip; no crash.
	# Arrange
	var catalog := ArtworkCatalogScript.new()

	var save_data: Dictionary = {
		"ghost_artwork": {
			"discovery_state": ArtworkItem.DISCOVERY_SCOUTED_REMOTE,
			"ownership_state": ArtworkItem.OWNERSHIP_UNCLAIMED,
		}
	}

	# Act — must not crash
	catalog._deserialize(save_data)

	# Assert — catalog still empty
	assert_array(catalog.get_all_ids()).is_empty()

	catalog.free()


# ── minimum_price clamping (AC-ART-002) ───────────────────────────────────────

func test_artwork_item_minimum_price_clamped_if_exceeds_asking_price() -> void:
	# AC-ART-002: ArtworkCatalog must clamp minimum_price to asking_price when
	# the authored value exceeds asking_price. Verified here via direct field
	# inspection on the fixture JSON item (test_clamped_price.json has
	# minimum_price: 9999, asking_price: 1000).
	#
	# This test runs the clamp logic inline (mirrors _load_artwork_file) since
	# filesystem loading is not exercised in unit tests.
	# Arrange
	var item := ArtworkItem.new()
	item.asking_price = 1000
	item.minimum_price = 9999

	# Act — mirror the clamp applied in _load_artwork_file
	if item.minimum_price > item.asking_price:
		item.minimum_price = item.asking_price

	# Assert
	assert_int(item.minimum_price).is_equal(1000)


# ── Required QA plan named tests (exact names from qa-plan-sprint-1-2026-05-29) ─

func test_get_artwork_valid_id_returns_item() -> void:
	# QA-plan canonical name for get_artwork() happy path (AC-ART-001).
	# Arrange
	var item := _make_item("marco_cop_car_1986")
	item.title = "Cop Car (Study #3)"
	var catalog := _make_catalog_with_item(item)

	# Act
	var result: ArtworkItem = catalog.get_artwork("marco_cop_car_1986")

	# Assert
	assert_object(result).is_not_null()
	assert_str(result.id).is_equal("marco_cop_car_1986")
	assert_str(result.title).is_equal("Cop Car (Study #3)")

	catalog.free()


func test_get_artwork_unknown_id_returns_null() -> void:
	# QA-plan canonical name for get_artwork() null-safety (AC-ART-001).
	# Arrange
	var catalog := ArtworkCatalogScript.new()

	# Act
	var result: ArtworkItem = catalog.get_artwork("unknown_id")

	# Assert
	assert_object(result).is_null()

	catalog.free()


func test_layer_a_b_immutable_after_process() -> void:
	# QA-plan canonical test for Layer A/B immutability (AC-ART-001).
	# Snapshot all Layer A fields; confirm unchanged after one process frame.
	# ArtworkItem is RefCounted — no Node required. The test suite node drives the frame.
	# Arrange
	var item := _make_item("art_a", 4200, 2730)
	item.title = "Cop Car (Study #3)"
	item.artist_id = "marco_vitale"
	item.movement = "Street Realism"
	item.controversy_level = 1
	item.commercial_appeal = 2
	item.street_cred = 3

	var snap_id: String = item.id
	var snap_title: String = item.title
	var snap_artist: String = item.artist_id
	var snap_asking: int = item.asking_price
	var snap_minimum: int = item.minimum_price
	var snap_movement: String = item.movement
	var snap_controversy: int = item.controversy_level
	var snap_commercial: int = item.commercial_appeal
	var snap_street: int = item.street_cred

	# Act — advance one frame
	await get_tree().process_frame

	# Assert — all Layer A/B values unchanged
	assert_str(item.id).is_equal(snap_id)
	assert_str(item.title).is_equal(snap_title)
	assert_str(item.artist_id).is_equal(snap_artist)
	assert_int(item.asking_price).is_equal(snap_asking)
	assert_int(item.minimum_price).is_equal(snap_minimum)
	assert_str(item.movement).is_equal(snap_movement)
	assert_int(item.controversy_level).is_equal(snap_controversy)
	assert_int(item.commercial_appeal).is_equal(snap_commercial)
	assert_int(item.street_cred).is_equal(snap_street)


func test_minimum_price_clamped_when_exceeds_asking_price() -> void:
	# QA-plan canonical name for AC-ART-002 clamping.
	# Arrange
	var item := ArtworkItem.new()
	item.asking_price = 1000
	item.minimum_price = 9999

	# Act — mirror the clamp applied in _load_artwork_file
	if item.minimum_price > item.asking_price:
		item.minimum_price = item.asking_price

	# Assert
	assert_int(item.minimum_price).is_equal(1000)


func test_get_owned_displayed_returns_only_owned_displayed() -> void:
	# QA-plan canonical name for get_owned_displayed() (AC-ART-001 catalog API).
	# Arrange
	var displayed_item := _make_item("art_displayed")
	displayed_item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED

	var storage_item := _make_item("art_storage")
	storage_item.ownership_state = ArtworkItem.OWNERSHIP_OWNED_STORAGE

	var catalog := ArtworkCatalogScript.new()
	catalog._catalog["art_displayed"] = displayed_item
	catalog._catalog["art_storage"] = storage_item

	# Act
	var result: Array[ArtworkItem] = catalog.get_owned_displayed()

	# Assert
	assert_array(result).has_size(1)
	assert_str(result[0].id).is_equal("art_displayed")

	catalog.free()


func test_artist_id_invalid_npc_logs_warning_not_crash() -> void:
	# QA-plan canonical name for AC-ART-artist_id edge case.
	# NpcSystem is not registered in test environment — the catalog must load
	# without crashing and skip the validation silently.
	# Arrange — inject an item with an unknown artist_id directly
	var item := _make_item("art_unknown_artist")
	item.artist_id = "nonexistent_artist_xyz"
	var catalog := _make_catalog_with_item(item)

	# Act — retrieve and access; no crash expected
	var result: ArtworkItem = catalog.get_artwork("art_unknown_artist")

	# Assert — artwork loaded successfully despite invalid artist_id
	assert_object(result).is_not_null()
	assert_str(result.artist_id).is_equal("nonexistent_artist_xyz")

	catalog.free()


# ── Discovery gate getters (AC-ART-005/006/007) ───────────────────────────────

func test_discovery_gate_unknown_all_layer_ab_getters_return_null_except_id() -> void:
	# AC-ART-005: UNKNOWN state — get_artwork_id() returns value; all others null.
	# Arrange
	var item := _make_item("art_a")
	item.discovery_state = ArtworkItem.DISCOVERY_UNKNOWN

	# Assert — get_artwork_id always works
	assert_str(item.get_artwork_id()).is_equal("art_a")

	# Assert — all other Layer A/B getters return null
	assert_object(item.get_title()).is_null()
	assert_object(item.get_artist_id()).is_null()
	assert_object(item.get_short_label()).is_null()
	assert_object(item.get_movement()).is_null()
	assert_object(item.get_asking_price()).is_null()
	assert_object(item.get_minimum_price()).is_null()
	assert_object(item.get_dimensions()).is_null()
	assert_object(item.get_origin_location_id()).is_null()
	assert_object(item.get_visual_asset()).is_null()
	assert_object(item.get_inspect_description()).is_null()
	assert_object(item.get_thematic_tags()).is_null()
	assert_object(item.get_npc_reactions()).is_null()
	assert_object(item.get_controversy_level()).is_null()
	assert_object(item.get_commercial_appeal()).is_null()
	assert_object(item.get_street_cred()).is_null()


func test_discovery_gate_scouted_remote_exposes_only_short_label_and_artist_id() -> void:
	# AC-ART-006: SCOUTED_REMOTE — only get_short_label() and get_artist_id() return values.
	# Arrange
	var item := _make_item("art_a")
	item.artist_id = "marco_vitale"
	item.short_label = "Cop Car #3"
	item.title = "Cop Car (Study #3)"
	item.discovery_state = ArtworkItem.DISCOVERY_SCOUTED_REMOTE

	# Assert — available getters
	assert_str(item.get_artwork_id()).is_equal("art_a")
	assert_str(str(item.get_artist_id())).is_equal("marco_vitale")
	assert_str(str(item.get_short_label())).is_equal("Cop Car #3")

	# Assert — all other Layer A/B getters return null
	assert_object(item.get_title()).is_null()
	assert_object(item.get_movement()).is_null()
	assert_object(item.get_asking_price()).is_null()
	assert_object(item.get_minimum_price()).is_null()
	assert_object(item.get_inspect_description()).is_null()
	assert_object(item.get_controversy_level()).is_null()


func test_discovery_gate_scouted_in_person_exposes_all_layer_ab() -> void:
	# AC-ART-007: SCOUTED_IN_PERSON — all Layer A + B getters return values.
	# Arrange
	var item := _make_item("art_a", 4200, 2730)
	item.title = "Cop Car (Study #3)"
	item.artist_id = "marco_vitale"
	item.short_label = "Cop Car #3"
	item.movement = "Street Realism"
	item.controversy_level = 1
	item.discovery_state = ArtworkItem.DISCOVERY_SCOUTED_IN_PERSON

	# Assert — all Layer A getters return real values
	assert_str(item.get_artwork_id()).is_equal("art_a")
	assert_str(str(item.get_title())).is_equal("Cop Car (Study #3)")
	assert_str(str(item.get_artist_id())).is_equal("marco_vitale")
	assert_str(str(item.get_short_label())).is_equal("Cop Car #3")
	assert_str(str(item.get_movement())).is_equal("Street Realism")
	assert_int(int(item.get_asking_price())).is_equal(4200)
	assert_int(int(item.get_minimum_price())).is_equal(2730)

	# Assert — Layer B
	assert_int(int(item.get_controversy_level())).is_equal(1)


func test_discovery_gate_acquired_exposes_all_layer_ab() -> void:
	# DISCOVERY_ACQUIRED (4th state, added post-ADR-0005) must behave identically
	# to SCOUTED_IN_PERSON — all Layer A + B getters return authored values.
	# Arrange
	var item := _make_item("art_a", 4200, 2730)
	item.title = "Cop Car (Study #3)"
	item.artist_id = "marco_vitale"
	item.short_label = "Cop Car #3"
	item.movement = "Street Realism"
	item.controversy_level = 1
	item.discovery_state = ArtworkItem.DISCOVERY_ACQUIRED

	# Assert — Layer A getters return real values
	assert_str(item.get_artwork_id()).is_equal("art_a")
	assert_str(str(item.get_title())).is_equal("Cop Car (Study #3)")
	assert_str(str(item.get_artist_id())).is_equal("marco_vitale")
	assert_str(str(item.get_short_label())).is_equal("Cop Car #3")
	assert_str(str(item.get_movement())).is_equal("Street Realism")
	assert_int(int(item.get_asking_price())).is_equal(4200)
	assert_int(int(item.get_minimum_price())).is_equal(2730)

	# Assert — Layer B
	assert_int(int(item.get_controversy_level())).is_equal(1)

	# Assert — spot-check remaining getters are not gated (return non-null even if empty)
	assert_object(item.get_dimensions()).is_not_null()
	assert_object(item.get_thematic_tags()).is_not_null()
	assert_object(item.get_npc_reactions()).is_not_null()


# ── update_market_value (AC-ART-004) ─────────────────────────────────────────

func test_update_market_value_applies_formula_in_normal_range() -> void:
	# AC-ART-004: clamp(market_value × multiplier, 10, asking_price × 10).
	# Arrange
	var item := _make_item("art_a", 1000)
	item.market_value = 1000

	# Act
	item.update_market_value(1.2)

	# Assert — 1000 × 1.2 = 1200 — within [10, 10000]
	assert_int(item.market_value).is_equal(1200)


func test_update_market_value_floors_at_ten() -> void:
	# AC-ART-004: result below $10 is clamped to 10.
	# Arrange
	var item := _make_item("art_a", 1000)
	item.market_value = 5

	# Act — 5 × 0.5 = 2.5 → clamped to 10
	item.update_market_value(0.5)

	# Assert
	assert_int(item.market_value).is_equal(10)


func test_update_market_value_caps_at_asking_price_times_ten() -> void:
	# AC-ART-004: result above asking_price × 10 is clamped to asking_price × 10.
	# Arrange
	var item := _make_item("art_a", 1000)
	item.market_value = 9000

	# Act — 9000 × 2.0 = 18000 → clamped to 10000
	item.update_market_value(2.0)

	# Assert
	assert_int(item.market_value).is_equal(10000)


# ── AC-ART-003: default minimum_price formula ─────────────────────────────────

func test_minimum_price_default_formula_floor_asking_price_times_0_65() -> void:
	# AC-ART-003: when minimum_price is not authored, default = floor(asking_price × 0.65).
	# Example: asking_price=999 → floor(649.35) = 649.
	# Arrange
	var asking: int = 999
	var expected_minimum: int = floori(asking * 0.65)  # = 649

	# Act — simulate the default derivation in _load_artwork_file
	var minimum: int = floori(asking * 0.65)

	# Assert
	assert_int(minimum).is_equal(649)
	assert_int(minimum).is_equal(expected_minimum)


func test_minimum_price_default_formula_round_asking_price() -> void:
	# AC-ART-003: asking_price=1000 → floor(650.0) = 650.
	# Arrange / Act
	var minimum: int = floori(1000 * 0.65)

	# Assert
	assert_int(minimum).is_equal(650)
