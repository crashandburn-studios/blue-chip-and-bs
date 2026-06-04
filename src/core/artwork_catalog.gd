## ArtworkCatalog — Autoload singleton for the artwork content catalog.
##
## Loads all artwork definitions from [code]assets/data/artworks/[id].json[/code]
## at startup, validates [member ArtworkItem.artist_id] references against
## [code]NpcSystem[/code], and registers the [code]"artwork_catalog"[/code]
## serializer with [code]SaveSystem[/code].
##
## [b]Load order:[/b] ArtworkCatalog is the 2nd entry in Project Settings →
## Autoloads (after [code]SaveSystem[/code]). [code]SceneActManager[/code]
## will be inserted between them when F1-S03 is implemented.
##
## [b]Read API:[/b] All callers obtain [ArtworkItem] references via
## [method get_artwork]. Systems that write Layer C fields do so directly on
## the returned reference — [code]ArtworkCatalog[/code] does not mediate writes.
##
## [b]Write API:[/b] [method mark_artwork_sold] is the single writer for
## [constant ArtworkItem.OWNERSHIP_SOLD] transitions (called by ShowOutcomeManager
## per ADR-0008 §"ArtworkCatalog Additive Update"). All other Layer C writes are
## performed directly by the field-owning system on the [ArtworkItem] reference.
##
## Usage example:
##   [codeblock]
##   # Read an artwork reference and inspect its state
##   var item: ArtworkItem = ArtworkCatalog.get_artwork("marco_cop_car_1986")
##   if item != null:
##       print(item.title, " — ", item.ownership_state)
##
##   # Write a Layer C field directly (Acquisition system example)
##   item.ownership_state = ArtworkItem.OWNERSHIP_IN_TRANSIT
##
##   # Mark as sold after a successful show (ShowOutcomeManager)
##   ArtworkCatalog.mark_artwork_sold("marco_cop_car_1986")
##   [/codeblock]
##
## Spec: docs/architecture/adr-0005-artwork-system.md
extends Node


## Directory containing artwork JSON definition files.
const ARTWORK_DATA_DIR := "res://assets/data/artworks/"


## Emitted after the catalog has finished loading all artwork definitions.
## [param count] is the number of artworks successfully loaded.
signal catalog_loaded(count: int)

## Emitted when [method mark_artwork_sold] successfully transitions an artwork
## to [constant ArtworkItem.OWNERSHIP_SOLD].
## [param artwork_id] is the artwork that was sold.
signal artwork_sold(artwork_id: String)


# Backing store. All catalog access goes through the public read API.
var _catalog: Dictionary[String, ArtworkItem] = {}


func _ready() -> void:
	_load_catalog()
	SaveSystem.register_serializer("artwork_catalog", _serialize, _deserialize)


# ── Public Read API ───────────────────────────────────────────────────────────

## Return the [ArtworkItem] for [param id], or [code]null[/code] if not found.
##
## Usage example:
##   [codeblock]
##   var item: ArtworkItem = ArtworkCatalog.get_artwork("marco_cop_car_1986")
##   if item == null:
##       push_error("Artwork not found")
##   [/codeblock]
func get_artwork(id: String) -> ArtworkItem:
	return _catalog.get(id, null)


## Return all artworks whose [member ArtworkItem.current_location] matches
## [param location_id]. Returns an empty array if no artworks are at that location.
##
## Usage example:
##   [codeblock]
##   var at_gallery := ArtworkCatalog.get_artworks_at_location("gallery_east")
##   for item in at_gallery:
##       print(item.title)
##   [/codeblock]
func get_artworks_at_location(location_id: String) -> Array[ArtworkItem]:
	var result: Array[ArtworkItem] = []
	for item: ArtworkItem in _catalog.values():
		if item.current_location == location_id:
			result.append(item)
	return result


## Return all artworks with [member ArtworkItem.ownership_state] equal to
## [constant ArtworkItem.OWNERSHIP_OWNED_DISPLAYED].
## Used by ShowOutcomeManager to build the show snapshot (ADR-0008).
##
## Usage example:
##   [codeblock]
##   var displayed := ArtworkCatalog.get_owned_displayed()
##   for item in displayed:
##       print(item.title, " — slot: ", item.wall_slot_id)
##   [/codeblock]
func get_owned_displayed() -> Array[ArtworkItem]:
	var result: Array[ArtworkItem] = []
	for item: ArtworkItem in _catalog.values():
		if item.ownership_state == ArtworkItem.OWNERSHIP_OWNED_DISPLAYED:
			result.append(item)
	return result


## Return all artwork IDs currently in the catalog.
##
## Usage example:
##   [codeblock]
##   for id in ArtworkCatalog.get_all_ids():
##       print(id)
##   [/codeblock]
func get_all_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: String in _catalog:
		ids.append(key)
	return ids


## Return [code]true[/code] if [param id] exists in the catalog.
##
## Usage example:
##   [codeblock]
##   if ArtworkCatalog.is_valid_artwork_id("marco_cop_car_1986"):
##       var item := ArtworkCatalog.get_artwork("marco_cop_car_1986")
##   [/codeblock]
func is_valid_artwork_id(id: String) -> bool:
	return _catalog.has(id)


# ── Public Write API ──────────────────────────────────────────────────────────

## Transition [param artwork_id] to [constant ArtworkItem.OWNERSHIP_SOLD].
##
## This is the single writer for the SOLD ownership state, called exclusively
## by ShowOutcomeManager after a successful sale negotiation (ADR-0008).
##
## Idempotent: if the artwork is already SOLD the method returns without error
## and without re-emitting [signal artwork_sold].
##
## Does [b]not[/b] clear [member ArtworkItem.wall_slot_id] or change
## [member ArtworkItem.current_location] — artwork stays in place until
## AcquisitionSystem physically collects it.
##
## Usage example:
##   [codeblock]
##   ArtworkCatalog.mark_artwork_sold("marco_cop_car_1986")
##   [/codeblock]
func mark_artwork_sold(artwork_id: String) -> void:
	var item: ArtworkItem = _catalog.get(artwork_id, null)
	if item == null:
		push_error("ArtworkCatalog.mark_artwork_sold: unknown artwork id '%s'" % artwork_id)
		return
	if item.ownership_state == ArtworkItem.OWNERSHIP_SOLD:
		return  # Idempotent — already sold; no signal re-emission.
	item.ownership_state = ArtworkItem.OWNERSHIP_SOLD
	artwork_sold.emit(artwork_id)


# ── Curse Magnitude API ───────────────────────────────────────────────────────

## Return the sum of curse magnitudes for [param artwork_ids].
##
## Only cursed artworks contribute. The sum is floored at 1 if at least one
## artwork ID was provided and the total equals 0, ensuring triggered curses
## always have nonzero magnitude (AC-ART-011). ShowOutcomeManager must not
## apply its own floor — this method returns the canonical value.
##
## Usage example:
##   [codeblock]
##   var ids: Array[String] = ["marco_cop_car_1986", "other_work"]
##   var magnitude := ArtworkCatalog.get_curse_magnitude_sum(ids)
##   [/codeblock]
func get_curse_magnitude_sum(artwork_ids: Array[String]) -> int:
	var total: int = 0
	var cursed_found: bool = false
	for id: String in artwork_ids:
		var item: ArtworkItem = _catalog.get(id, null)
		if item == null or not item.cursed:
			continue
		cursed_found = true
		for effect: Dictionary in item.curse_effects:
			total += effect.get("magnitude", 0)
	if total == 0 and cursed_found:
		return 1  # Floor: a triggered curse with zero-magnitude effects still counts as 1.
	return total


# ── Private — Catalog Loading ─────────────────────────────────────────────────

func _load_catalog() -> void:
	var dir := DirAccess.open(ARTWORK_DATA_DIR)
	if dir == null:
		push_error(
			"ArtworkCatalog: cannot open data directory '%s'" % ARTWORK_DATA_DIR
		)
		return

	var loaded_count: int = 0
	dir.list_dir_begin()
	var filename: String = dir.get_next()
	while filename != "":
		if not dir.current_is_dir() and filename.ends_with(".json"):
			var artwork_id: String = filename.get_basename()
			if _load_artwork_file(ARTWORK_DATA_DIR + filename, artwork_id):
				loaded_count += 1
		filename = dir.get_next()
	dir.list_dir_end()

	catalog_loaded.emit(loaded_count)


func _load_artwork_file(path: String, artwork_id: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error(
			"ArtworkCatalog: cannot open file '%s' (error %d)" \
			% [path, FileAccess.get_open_error()]
		)
		return false

	var raw: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw)
	if parsed == null or not (parsed is Dictionary):
		push_error(
			"ArtworkCatalog: '%s' is not valid JSON or root is not an object" % path
		)
		return false

	var data: Dictionary = parsed
	var item := ArtworkItem.new()

	# ── Layer A ───────────────────────────────────────────────────────────────
	item.id = artwork_id
	item.title = data.get("title", "")
	item.artist_id = data.get("artist_id", "")
	item.movement = data.get("movement", "")
	item.act_available = int(data.get("act_available", 1))
	item.asking_price = int(data.get("asking_price", 0))
	# minimum_price set below after Layer A is populated (needs asking_price).
	item.dimensions = data.get("dimensions", {})
	item.origin_location_id = data.get("origin_location_id", "")
	item.visual_asset = data.get("visual_asset", "")
	item.inspect_description = data.get("inspect_description", "")
	item.short_label = data.get("short_label", "")

	# AC-ART-003: if minimum_price absent from JSON, derive as floor(asking_price × 0.65).
	# AC-ART-002: if authored minimum_price > asking_price, clamp and warn.
	if data.has("minimum_price"):
		var authored_min: int = int(data["minimum_price"])
		if authored_min > item.asking_price:
			push_warning(
				"ArtworkCatalog: '%s' minimum_price (%d) > asking_price (%d); clamping to asking_price"
				% [artwork_id, authored_min, item.asking_price]
			)
			item.minimum_price = item.asking_price
		else:
			item.minimum_price = authored_min
	else:
		item.minimum_price = floori(item.asking_price * 0.65)

	# ── Layer B ───────────────────────────────────────────────────────────────
	var raw_tags: Variant = data.get("thematic_tags", [])
	if raw_tags is Array:
		for tag: Variant in raw_tags:
			if tag is String:
				item.thematic_tags.append(tag)

	var raw_reactions: Variant = data.get("npc_reactions", [])
	if raw_reactions is Array:
		for reaction: Variant in raw_reactions:
			if reaction is Dictionary:
				item.npc_reactions.append(reaction)

	item.controversy_level = int(data.get("controversy_level", 0))
	item.commercial_appeal = int(data.get("commercial_appeal", 0))
	item.street_cred = int(data.get("street_cred", 0))

	var gate: Variant = data.get("artist_relationship_gate", null)
	item.artist_relationship_gate = gate if gate is Dictionary else null

	item.cursed = bool(data.get("cursed", false))
	var raw_effects: Variant = data.get("curse_effects", [])
	if raw_effects is Array:
		for effect: Variant in raw_effects:
			if effect is Dictionary:
				item.curse_effects.append(effect)

	# arrangement_clue left null — ArrangementClue type not yet defined (ADR-0007).

	# ── Layer C defaults ──────────────────────────────────────────────────────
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

	# Validate artist_id against NpcSystem if available.
	_validate_artist_id(item)

	_catalog[artwork_id] = item
	return true


func _validate_artist_id(item: ArtworkItem) -> void:
	# NpcSystem may not exist yet — guard with has_node before calling.
	if item.artist_id.is_empty():
		return
	if not Engine.has_singleton("NpcSystem"):
		return
	var npc_system: Node = Engine.get_singleton("NpcSystem")
	if npc_system.has_method("is_valid_npc_id"):
		if not npc_system.is_valid_npc_id(item.artist_id):
			push_warning(
				"ArtworkCatalog: artwork '%s' references unknown artist_id '%s'"
				% [item.id, item.artist_id]
			)


# ── Private — Serializer ──────────────────────────────────────────────────────

func _serialize() -> Dictionary:
	var payload: Dictionary = {}
	for id: String in _catalog:
		var item: ArtworkItem = _catalog[id]
		# Omit artworks that still have all-default Layer C values to keep
		# save files minimal. Defaults: UNKNOWN discovery + UNCLAIMED ownership.
		if item.discovery_state == ArtworkItem.DISCOVERY_UNKNOWN \
				and item.ownership_state == ArtworkItem.OWNERSHIP_UNCLAIMED:
			continue
		payload[id] = {
			"discovery_state": item.discovery_state,
			"ownership_state": item.ownership_state,
			"current_location": item.current_location,
			"wall_slot_id": item.wall_slot_id,
			"price_paid": item.price_paid,
			"market_value": item.market_value,
			"acquired_in_act": item.acquired_in_act,
			"curse_revealed": item.curse_revealed,
			"curse_triggered": item.curse_triggered,
			"hung_in_act": item.hung_in_act,
		}
	return payload


func _deserialize(data: Dictionary) -> void:
	for id: String in data:
		var item: ArtworkItem = _catalog.get(id, null)
		if item == null:
			push_error(
				"ArtworkCatalog._deserialize: unknown artwork id in save data: '%s'" % id
			)
			continue
		var saved: Dictionary = data[id]

		# GDD Rule 13: NEGOTIATING collapses to UNCLAIMED on load.
		var saved_ownership: String = saved.get(
			"ownership_state", ArtworkItem.OWNERSHIP_UNCLAIMED
		)
		if saved_ownership == ArtworkItem.OWNERSHIP_NEGOTIATING:
			saved_ownership = ArtworkItem.OWNERSHIP_UNCLAIMED

		item.discovery_state = saved.get(
			"discovery_state", ArtworkItem.DISCOVERY_UNKNOWN
		)
		item.ownership_state = saved_ownership
		item.current_location = saved.get("current_location", item.origin_location_id)
		item.wall_slot_id = saved.get("wall_slot_id", "")
		item.price_paid = saved.get("price_paid", null)
		item.market_value = saved.get("market_value", item.asking_price)
		item.acquired_in_act = saved.get("acquired_in_act", null)
		item.curse_revealed = saved.get("curse_revealed", false)
		item.curse_triggered = saved.get("curse_triggered", false)
		item.hung_in_act = saved.get("hung_in_act", 0)
