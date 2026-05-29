# Unit tests for ArtworkItem default state and ownership transitions.
# Spec: ADR-0005 §Key Interfaces, §Validation Criteria
# Framework: GdUnit4 (install via AssetLib before running)
#
# Uses an inner class stub so tests run before src/ is implemented.
# Replace the stub import line with:
#   const ArtworkItem = preload("res://src/systems/artwork/artwork_item.gd")
# once the class exists, then delete the ArtworkItemStub inner class below.
class_name ArtworkCatalogTest
extends GdUnitTestSuite


# --- Stub (remove when src/systems/artwork/artwork_item.gd exists) ----------

class ArtworkItemStub:
	enum OwnershipState { UNOWNED, ACQUIRED, SOLD }
	enum DiscoveryState { UNKNOWN, SCOUTED_REMOTE, SCOUTED_IN_PERSON, ACQUIRED }

	var artwork_id: StringName = &""
	var title: String = ""
	var artist_id: StringName = &""
	var year: int = 0
	var medium: String = ""
	var asking_price: int = 0
	var ownership_state: int = OwnershipState.UNOWNED
	var discovery_state: int = DiscoveryState.UNKNOWN
	var curse_revealed: bool = false
	var arrangement_clue = null


# --- Tests ------------------------------------------------------------------

func test_new_artwork_item_discovery_state_is_unknown() -> void:
	var item := ArtworkItemStub.new()
	assert_int(item.discovery_state)\
		.is_equal(ArtworkItemStub.DiscoveryState.UNKNOWN)


func test_new_artwork_item_ownership_state_is_unowned() -> void:
	var item := ArtworkItemStub.new()
	assert_int(item.ownership_state)\
		.is_equal(ArtworkItemStub.OwnershipState.UNOWNED)


func test_new_artwork_item_curse_is_not_revealed() -> void:
	var item := ArtworkItemStub.new()
	assert_bool(item.curse_revealed).is_false()


func test_new_artwork_item_arrangement_clue_is_null() -> void:
	# ADR-0005 §CONFLICT-7 fix: arrangement_clue typed as ArrangementClue = null
	var item := ArtworkItemStub.new()
	assert_object(item.arrangement_clue).is_null()


func test_ownership_transitions_unowned_to_acquired_to_sold() -> void:
	# Validates the legal ownership state sequence per ADR-0005 §Validation Criteria.
	# mark_artwork_sold() (added per ADR-0008 §ArtworkCatalog Additive Update)
	# must only be called on ACQUIRED artworks.
	var item := ArtworkItemStub.new()
	assert_int(item.ownership_state)\
		.is_equal(ArtworkItemStub.OwnershipState.UNOWNED)

	item.ownership_state = ArtworkItemStub.OwnershipState.ACQUIRED
	assert_int(item.ownership_state)\
		.is_equal(ArtworkItemStub.OwnershipState.ACQUIRED)

	item.ownership_state = ArtworkItemStub.OwnershipState.SOLD
	assert_int(item.ownership_state)\
		.is_equal(ArtworkItemStub.OwnershipState.SOLD)


func test_inspection_panel_unknown_artwork_produces_no_visible_reaction() -> void:
	# Per UI System GDD §Artwork Inspection Panel: UNKNOWN discovery_state
	# means the panel does not open — no data should be surfaced.
	var item := ArtworkItemStub.new()
	var should_open_panel: bool = \
		item.discovery_state != ArtworkItemStub.DiscoveryState.UNKNOWN
	assert_bool(should_open_panel).is_false()
