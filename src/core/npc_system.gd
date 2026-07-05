## NpcSystem — root scene node owning the character catalog.
##
## Loads all [CharacterDefinition] entries from
## [code]res://assets/data/characters/[npc_id].json[/code] at [method _ready].
## Supports act variant files ([code][npc_id]_act[N].json[/code]) applied via
## shallow merge at act boundaries.
##
## [b]Scene node, not an Autoload[/b]: [method _ready] calls
## [code]SaveSystem.register_serializer()[/code]. A scene node's [method _ready]
## always fires after all Autoloads are initialized — no ordering dependency.
## An Autoload placement would require SaveSystem to be listed first in Project
## Settings, a brittle silent-breakage dependency (ADR-0004 Alternative C).
##
## [b]Group discovery[/b]: NpcSystem adds itself to the [code]"npc_system"[/code]
## group in [method _ready]. Subscribers find it with:
## [codeblock]
## await get_tree().process_frame   # MANDATORY defer — see ADR-0004
## var systems := get_tree().get_nodes_in_group("npc_system")
## assert(systems.size() > 0, "NpcSystem not found — must be in root scene")
## [/codeblock]
##
## [b]Read-only catalog[/b]: all public methods are read-only. The only runtime
## write is [method set_permanently_departed], which is called exclusively by the
## save/load deserializer. Gameplay code must not call it.
##
## [b]act_max sentinel[/b]: [code]-1[/code] in an [AvailabilityWindow] means no
## upper bound. See [AvailabilityWindow.act_max].
##
## [b]Shallow merge[/b]: act variants replace only the top-level keys present in
## the variant file. Nested objects like [code]interstitial_lines[/code] are replaced
## wholesale — not recursively merged. See [method _apply_variant].
##
## Usage example:
##   [codeblock]
##   # Retrieve a character (returns null if not found):
##   var def: CharacterDefinition = npc_system.get_character("marco_ruiz")
##   if def != null:
##       print(def.display_name)
##
##   # Where is this character right now?
##   var loc: String = npc_system.get_character_location("marco_ruiz", current_act)
##   if loc.is_empty():
##       print("Marco is unavailable this act.")
##
##   # Who is at the diner?
##   var ids: Array[String] = npc_system.get_characters_at_location("diner", current_act)
##   [/codeblock]
##
## Spec: docs/architecture/adr-0004-npc-character-system.md
## GDD: design/gdd/npc-character.md
class_name NpcSystem
extends Node


## Directory containing base character JSON definition files.
const CHARACTER_DATA_DIR := "res://assets/data/characters/"


## Emitted after a catalog entry is replaced at an act boundary via
## [method apply_act_variant]. Subscribers holding a reference to the previous
## [CharacterDefinition] retain a valid object (RefCounted reference stability).
## The signal carries the [param npc_id] of the reloaded character.
##
## [b]Connection pattern (required in all subscriber [method _ready] methods):[/b]
## [codeblock]
## func _ready() -> void:
##     await get_tree().process_frame
##     var systems := get_tree().get_nodes_in_group("npc_system")
##     assert(systems.size() > 0, "NpcSystem not found — check root scene contains NpcSystem node")
##     systems[0].character_definition_reloaded.connect(_on_character_definition_reloaded)
## [/codeblock]
signal character_definition_reloaded(npc_id: String)


# Catalog backing store. Key = npc_id, Value = CharacterDefinition.
# All catalog access goes through the public read API.
var _catalog: Dictionary[String, CharacterDefinition] = {}

# Counts catalog entry replacements at act boundaries.
# Exposed read-only via catalog_reload_count getter.
var _catalog_reload_count: int = 0


## Read-only count of catalog entry swaps performed by [method apply_act_variant].
## Incremented by exactly 1 for each character whose entry is replaced.
## Used by tests to verify correct reload behaviour (AC-NPC-016).
##
## Usage example:
##   [codeblock]
##   var before: int = npc_system.catalog_reload_count
##   npc_system.apply_act_variant(3)
##   assert(npc_system.catalog_reload_count == before + 1)  # if one variant applied
##   [/codeblock]
var catalog_reload_count: int:
	get:
		return _catalog_reload_count


func _ready() -> void:
	add_to_group("npc_system")
	_load_catalog()
	# TODO(Story-002): SaveSystem.register_serializer("npc_state", _serialize, _deserialize)


# ── Public Read API ───────────────────────────────────────────────────────────

## Return the [CharacterDefinition] for [param npc_id], or [code]null[/code] if not found.
## Never throws. Safe to call during and after catalog load.
##
## Usage example:
##   [codeblock]
##   var def: CharacterDefinition = npc_system.get_character("marco_ruiz")
##   if def == null:
##       push_error("NpcSystem: character 'marco_ruiz' not found")
##   [/codeblock]
func get_character(npc_id: String) -> CharacterDefinition:
	return _catalog.get(npc_id, null)


## Return the [code]location_id[/code] where [param npc_id] can be found at [param act],
## or [code]""[/code] if unavailable (no window matches, or character is departed).
##
## Evaluates [member CharacterDefinition.availability_windows] in order per NPC-1:
## first matching window wins. A window matches when:
##   1. [code]act >= act_min[/code]
##   2. [code]act_max == -1 or act <= act_max[/code]
##   3. [member AvailabilityWindow.required_flag_event] is empty, or
##      [code]SceneActManager.has_flag(required_flag_event, required_flag_entity)[/code] is true
##   4. [member AvailabilityWindow.blocked_by_flag_event] is empty, or
##      [code]SceneActManager.has_flag(blocked_by_flag_event, blocked_by_flag_entity)[/code] is false
##
## Usage example:
##   [codeblock]
##   var loc: String = npc_system.get_character_location("marco_ruiz", current_act)
##   if loc.is_empty():
##       print("Marco is not available this act.")
##   [/codeblock]
func get_character_location(npc_id: String, act: int) -> String:
	var def: CharacterDefinition = _catalog.get(npc_id, null)
	if def == null or def.is_permanently_departed:
		return ""
	for entry: Variant in def.availability_windows:
		if not (entry is AvailabilityWindow):
			continue
		var window: AvailabilityWindow = entry
		if _window_matches(window, act):
			return window.location_id
	return ""


## Return the [code]npc_id[/code] values of all characters whose resolved location
## at [param act] is [param location_id]. Excludes permanently departed characters.
## Returns an empty array when no characters are at that location.
##
## [b]Performance note[/b]: O(N × M) where N = catalog size (≤20) and M = max windows
## per character (≤8). Do not call per-frame — the Location/Navigation System owns
## the caching contract (GDD NPC-4).
##
## Usage example:
##   [codeblock]
##   var ids: Array[String] = npc_system.get_characters_at_location("diner", 2)
##   for id in ids:
##       print(npc_system.get_character(id).display_name)
##   [/codeblock]
func get_characters_at_location(location_id: String, act: int) -> Array[String]:
	var result: Array[String] = []
	for npc_id: String in _catalog:
		var resolved: String = get_character_location(npc_id, act)
		if resolved == location_id:
			result.append(npc_id)
	return result


## Return [code]true[/code] if [param npc_id] exists in the catalog.
##
## Usage example:
##   [codeblock]
##   if npc_system.is_valid_npc_id("marco_ruiz"):
##       var def := npc_system.get_character("marco_ruiz")
##   [/codeblock]
func is_valid_npc_id(npc_id: String) -> bool:
	return _catalog.has(npc_id)


## Return [code]true[/code] if the character is permanently departed.
## Returns [code]false[/code] for unknown [param npc_id] values (plus a warning log) —
## never returns [code]true[/code] for unknown IDs.
##
## Usage example:
##   [codeblock]
##   if npc_system.is_character_departed("marco_ruiz"):
##       # Show departure message instead of dialogue prompt.
##       pass
##   [/codeblock]
func is_character_departed(npc_id: String) -> bool:
	var def: CharacterDefinition = _catalog.get(npc_id, null)
	if def == null:
		push_warning(
			"NpcSystem.is_character_departed: unknown npc_id '%s' — returning false" % npc_id
		)
		return false
	return def.is_permanently_departed


## Return all [CharacterDefinition] entries with [member CharacterDefinition.role]
## equal to [param role]. Excludes permanently departed characters.
## Returns an empty array when no matching characters are found.
##
## Usage example:
##   [codeblock]
##   var artists: Array[CharacterDefinition] = npc_system.get_characters_by_role("artist")
##   for def in artists:
##       print(def.display_name)
##   [/codeblock]
func get_characters_by_role(role: String) -> Array[CharacterDefinition]:
	var result: Array[CharacterDefinition] = []
	for npc_id: String in _catalog:
		var def: CharacterDefinition = _catalog[npc_id]
		if def.role == role and not def.is_permanently_departed:
			result.append(def)
	return result


# ── Public Write API (deserializer-only) ─────────────────────────────────────

## Mark [param npc_id] as permanently departed.
##
## [b]Called by the save/load deserializer only.[/b] Gameplay code must not call
## this method — use it only from within [method _deserialize] or test setups
## that need to simulate a loaded save state.
##
## Idempotent: calling this on an already-departed character is a no-op.
## Logs a warning for unknown [param npc_id] values.
##
## Usage example:
##   [codeblock]
##   # In _deserialize only:
##   set_permanently_departed("marco_ruiz")
##   [/codeblock]
func set_permanently_departed(npc_id: String) -> void:
	var def: CharacterDefinition = _catalog.get(npc_id, null)
	if def == null:
		push_warning(
			"NpcSystem.set_permanently_departed: unknown npc_id '%s'" % npc_id
		)
		return
	def.is_permanently_departed = true


# ── Public Act Boundary API ───────────────────────────────────────────────────

## Apply act variant files for [param act] to the catalog.
##
## For each character, looks for [code]assets/data/characters/[npc_id]_act[N].json[/code].
## If found, the variant is shallow-merged over the character's current definition:
## each top-level key in the variant replaces the corresponding key in the base.
## Nested objects (e.g. [code]interstitial_lines[/code]) are replaced wholesale.
##
## Increments [member catalog_reload_count] by 1 for each character whose entry
## is replaced. Emits [signal character_definition_reloaded] for each such character.
##
## Called by the Scene/Act System at each act boundary (ADR-0003).
##
## Usage example:
##   [codeblock]
##   # In SceneActManager or GameCoordinator at act transition:
##   npc_system.apply_act_variant(3)
##   [/codeblock]
func apply_act_variant(act: int) -> void:
	for npc_id: String in _catalog:
		var variant_path: String = "%s%s_act%d.json" % [CHARACTER_DATA_DIR, npc_id, act]
		if not FileAccess.file_exists(variant_path):
			continue
		var variant_dict: Dictionary = _load_json_file(variant_path)
		if variant_dict.is_empty():
			continue
		var base_def: CharacterDefinition = _catalog[npc_id]
		var base_dict: Dictionary = _character_definition_to_dict(base_def)
		var merged: Dictionary = _apply_variant(base_dict, variant_dict)
		var new_def: CharacterDefinition = _hydrate_character_definition(merged, npc_id)
		_catalog[npc_id] = new_def
		_catalog_reload_count += 1
		character_definition_reloaded.emit(npc_id)


# ── Private — Catalog Loading ─────────────────────────────────────────────────

func _load_catalog() -> void:
	var dir := DirAccess.open(CHARACTER_DATA_DIR)
	if dir == null:
		push_error(
			"NpcSystem: cannot open character data directory '%s'" % CHARACTER_DATA_DIR
		)
		return

	# Collect base JSON filenames first, then sort for deterministic load order.
	# Sorted order is required by AC-NPC-002: when duplicate npc_ids exist, the
	# first file in lexicographic order wins. Platform filesystem order is undefined.
	var base_files: Array[String] = []
	dir.list_dir_begin()
	var filename: String = dir.get_next()
	while filename != "":
		if not dir.current_is_dir() and filename.ends_with(".json"):
			var stem: String = filename.get_basename()
			if not _is_act_variant_filename(stem):
				base_files.append(filename)
		filename = dir.get_next()
	dir.list_dir_end()

	base_files.sort()
	for f: String in base_files:
		_load_base_character_file(CHARACTER_DATA_DIR + f, f.get_basename())


func _is_act_variant_filename(stem: String) -> bool:
	# stem ends with _act followed by one or more digits (e.g. "marco_ruiz_act3").
	var act_idx: int = stem.rfind("_act")
	if act_idx == -1:
		return false
	return stem.substr(act_idx + 4).is_valid_int()


func _load_base_character_file(path: String, npc_id: String) -> bool:
	var data: Dictionary = _load_json_file(path)
	if data.is_empty():
		return false

	# EC-1: duplicate npc_id — assert in debug, discard second definition in release.
	if _catalog.has(npc_id):
		assert(
			false,
			"NpcSystem: duplicate npc_id '%s' — second definition at '%s' discarded" \
			% [npc_id, path]
		)
		push_error(
			"NpcSystem: duplicate npc_id '%s' at '%s' — discarded" % [npc_id, path]
		)
		return false

	var def: CharacterDefinition = _hydrate_character_definition(data, npc_id)
	_catalog[npc_id] = def
	return true


func _hydrate_character_definition(data: Dictionary, npc_id: String) -> CharacterDefinition:
	var def := CharacterDefinition.new()

	# ── Layer A ───────────────────────────────────────────────────────────────
	_hydrate_layer_a(def, data, npc_id)

	# ── Layer B ───────────────────────────────────────────────────────────────
	def.trust_baseline = int(data.get("trust_baseline", 40))
	# AC-NPC-004: clamp npc_consistency to minimum 10; raw value below minimum is never passed through.
	var raw_consistency: int = int(data.get("npc_consistency", 70))
	if raw_consistency < 10:
		push_warning(
			"NpcSystem: '%s' npc_consistency value %d is below minimum 10 — clamping to 10" \
			% [npc_id, raw_consistency]
		)
		raw_consistency = 10
	def.npc_consistency = raw_consistency
	def.background_time_of_day = data.get("background_time_of_day", "afternoon")

	# ── Layer C ───────────────────────────────────────────────────────────────
	def.portrait_asset_root = data.get("portrait_asset_root", "")
	def.background_asset_root = data.get("background_asset_root", "")
	def.ambient_sfx_palette = data.get("ambient_sfx_palette", "")

	# ── Layer D ───────────────────────────────────────────────────────────────
	def.home_location_id = data.get("home_location_id", "")

	var raw_windows: Variant = data.get("availability_windows", [])
	if raw_windows is Array:
		for entry: Variant in raw_windows:
			if entry is Dictionary:
				var window: AvailabilityWindow = _hydrate_availability_window(entry)
				def.availability_windows.append(window)

	# is_permanently_departed defaults false; written only by deserializer.
	# Do not read from JSON on base load — that would allow authoring a departed state
	# which conflicts with the runtime-writable rule.
	def.is_permanently_departed = false

	# ── Layer E ───────────────────────────────────────────────────────────────
	def.is_artist = bool(data.get("is_artist", false))

	# ── Layer F ───────────────────────────────────────────────────────────────
	var outbound: Variant = data.get("outbound_trigger", null)
	def.outbound_trigger = outbound if outbound is Dictionary else null

	def.contact_channel = data.get("contact_channel", "")

	# CRITICAL: use .get() with null default — 0 is a valid explicit priority.
	# json_dict["contact_priority"] raises an error on absent key.
	def.contact_priority = data.get("contact_priority", null)

	# ── Layer G ───────────────────────────────────────────────────────────────
	var raw_loft: Variant = data.get("loft_reactions", [])
	if raw_loft is Array:
		for entry: Variant in raw_loft:
			if entry is Dictionary:
				def.loft_reactions.append(entry)

	# ── Layer H ───────────────────────────────────────────────────────────────
	var raw_show: Variant = data.get("show_reactions", [])
	if raw_show is Array:
		for entry: Variant in raw_show:
			if entry is Dictionary:
				def.show_reactions.append(entry)

	var raw_barks: Variant = data.get("trust_band_barks", [])
	if raw_barks is Array:
		for entry: Variant in raw_barks:
			if entry is Dictionary:
				def.trust_band_barks.append(entry)

	def.decline_trust_threshold = int(data.get("decline_trust_threshold", 0))

	return def


func _hydrate_layer_a(def: CharacterDefinition, data: Dictionary, npc_id: String) -> void:
	def.npc_id = npc_id
	def.display_name = data.get("display_name", "")
	def.role = data.get("role", "")

	var raw_tags: Variant = data.get("tags", [])
	if raw_tags is Array:
		for tag: Variant in raw_tags:
			if tag is String:
				def.tags.append(tag)

	def.angle = data.get("angle", "")
	_validate_angle(def.angle, npc_id)

	var interstitial: Variant = data.get("interstitial_lines", {})
	if interstitial is Dictionary:
		def.interstitial_lines = interstitial
	# AC-NPC-003a/b: normalize to fallback when neutral band is absent or empty.
	if not def.interstitial_lines.has("neutral") \
			or not (def.interstitial_lines["neutral"] is Array) \
			or (def.interstitial_lines["neutral"] as Array).is_empty():
		push_warning(
			"NpcSystem: '%s' interstitial_lines missing required 'neutral' band — normalizing to fallback" % npc_id
		)
		def.interstitial_lines = {"neutral": ["[INTERSTITIAL_FALLBACK]"]}


func _hydrate_availability_window(data: Dictionary) -> AvailabilityWindow:
	var window := AvailabilityWindow.new()
	window.location_id = data.get("location_id", "")
	window.act_min = int(data.get("act_min", 1))
	window.act_max = int(data.get("act_max", -1))
	window.required_flag_event = data.get("required_flag_event", "")
	window.required_flag_entity = data.get("required_flag_entity", "")
	window.blocked_by_flag_event = data.get("blocked_by_flag_event", "")
	window.blocked_by_flag_entity = data.get("blocked_by_flag_entity", "")
	return window


func _validate_angle(angle: String, npc_id: String) -> void:
	if angle.is_empty():
		push_warning("NpcSystem: '%s' missing required 'angle' field" % npc_id)
		return
	if not angle.contains("|"):
		push_warning(
			"NpcSystem: '%s' angle field missing pipe separator '|' (AC-NPC-027)" % npc_id
		)
		return
	var parts: PackedStringArray = angle.split("|", false, 1)
	if parts.size() < 2 or parts[0].strip_edges().is_empty() or parts[1].strip_edges().is_empty():
		push_warning(
			"NpcSystem: '%s' angle field has empty content on one or both sides of '|' (AC-NPC-027)" \
			% npc_id
		)


# ── Private — Act Variant Merge ───────────────────────────────────────────────

# Convert a CharacterDefinition back to a Dictionary for shallow-merge input.
# All fields that are authored in JSON are included. is_permanently_departed
# is included so that a variant file can set it (e.g. act3 departure).
func _character_definition_to_dict(def: CharacterDefinition) -> Dictionary:
	var d: Dictionary = {}
	d["display_name"] = def.display_name
	d["role"] = def.role
	d["tags"] = def.tags.duplicate()
	d["angle"] = def.angle
	d["interstitial_lines"] = def.interstitial_lines.duplicate(true)
	d["trust_baseline"] = def.trust_baseline
	d["npc_consistency"] = def.npc_consistency
	d["background_time_of_day"] = def.background_time_of_day
	d["portrait_asset_root"] = def.portrait_asset_root
	d["background_asset_root"] = def.background_asset_root
	d["ambient_sfx_palette"] = def.ambient_sfx_palette
	d["home_location_id"] = def.home_location_id
	# Serialize availability_windows back to array of dicts for re-hydration.
	var windows: Array = []
	for entry: Variant in def.availability_windows:
		if entry is AvailabilityWindow:
			var w: AvailabilityWindow = entry
			windows.append({
				"location_id": w.location_id,
				"act_min": w.act_min,
				"act_max": w.act_max,
				"required_flag_event": w.required_flag_event,
				"required_flag_entity": w.required_flag_entity,
				"blocked_by_flag_event": w.blocked_by_flag_event,
				"blocked_by_flag_entity": w.blocked_by_flag_entity,
			})
	d["availability_windows"] = windows
	d["is_artist"] = def.is_artist
	d["outbound_trigger"] = def.outbound_trigger
	d["contact_channel"] = def.contact_channel
	d["contact_priority"] = def.contact_priority
	d["loft_reactions"] = def.loft_reactions.duplicate()
	d["show_reactions"] = def.show_reactions.duplicate()
	d["trust_band_barks"] = def.trust_band_barks.duplicate()
	d["decline_trust_threshold"] = def.decline_trust_threshold
	return d


# Shallow merge: top-level key replacement only.
# REQUIRED: base_dict is already a duplicate — this function does not call
# duplicate() itself. The caller (_apply_variant callers) must always pass
# a fresh copy, never the live catalog entry's raw dict reference.
# Do NOT use recursive/deep merge — it would partial-merge nested objects like
# interstitial_lines, merging bands instead of replacing the whole object.
func _apply_variant(base_dict: Dictionary, variant: Dictionary) -> Dictionary:
	var result: Dictionary = base_dict.duplicate()
	for key: String in variant.keys():
		result[key] = variant[key]   # top-level replacement only
	return result


# ── Private — Flag Evaluation ─────────────────────────────────────────────────

func _window_matches(window: AvailabilityWindow, act: int) -> bool:
	# 1. Act range check.
	if act < window.act_min:
		return false
	if window.act_max != -1 and act > window.act_max:
		return false

	# 2. Required flag check. Only evaluated if SceneActManager is accessible.
	if not window.required_flag_event.is_empty():
		if not _check_flag(window.required_flag_event, window.required_flag_entity):
			return false

	# 3. Blocking flag check.
	if not window.blocked_by_flag_event.is_empty():
		if _check_flag(window.blocked_by_flag_event, window.blocked_by_flag_entity):
			return false

	return true


# Calls SceneActManager.has_flag() via group discovery.
# Returns false (window does not match) if SceneActManager is not in the scene tree.
# NpcSystem never reads world_state directly.
func _check_flag(flag_event: String, flag_entity: String) -> bool:
	if get_tree() == null:
		return false
	var managers := get_tree().get_nodes_in_group("scene_act_manager")
	if managers.is_empty():
		push_warning(
			"NpcSystem._check_flag: SceneActManager not found — treating flag '%s' as false" \
			% flag_event
		)
		return false
	var manager: Node = managers[0]
	if not manager.has_method("has_flag"):
		push_warning(
			"NpcSystem._check_flag: SceneActManager has no has_flag() method"
		)
		return false
	# Compose the dot-notation key per ADR-0003 _make_key() pattern.
	# flag_entity empty = event-only key; non-empty = "event.entity" composite key.
	var key: String = flag_event if flag_entity.is_empty() else flag_event + "." + flag_entity
	return manager.has_flag(key)


# ── Private — File I/O ────────────────────────────────────────────────────────

# Load and parse a JSON file. Returns empty Dictionary on any error.
# JSON.parse_string() returns null on malformed input — always null-check before use.
func _load_json_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error(
			"NpcSystem: cannot open file '%s' (error %d)" \
			% [path, FileAccess.get_open_error()]
		)
		return {}

	var raw: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw)
	if parsed == null or not (parsed is Dictionary):
		push_error(
			"NpcSystem: '%s' is not valid JSON or root is not an object" % path
		)
		return {}

	return parsed


# ── Private — SaveSystem Serializer ──────────────────────────────────────────

# Serialize only runtime-divergent state: is_permanently_departed: true.
# Authored fields (trust_baseline, interstitial_lines, etc.) are NEVER saved —
# they are always re-read from JSON at game start.
# Omit-if-default: NPCs where is_permanently_departed is false are excluded entirely.
func _serialize() -> Dictionary:
	var payload: Dictionary = {}
	for npc_id: String in _catalog:
		var def: CharacterDefinition = _catalog[npc_id]
		if def.is_permanently_departed:
			payload[npc_id] = { "is_permanently_departed": true }
	return payload


# Deserialize: authored JSON is loaded first in _ready(); this applies saved
# runtime overrides on top. set_permanently_departed is the only write path.
func _deserialize(data: Dictionary) -> void:
	for npc_id: String in data:
		if data[npc_id].get("is_permanently_departed", false):
			set_permanently_departed(npc_id)
