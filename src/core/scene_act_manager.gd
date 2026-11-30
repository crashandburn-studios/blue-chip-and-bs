## SceneActManager — Autoload that owns narrative state: world_state flags,
## current act progression, bark rotation cursors, and scene transition
## authorization.
##
## [b]Ownership model:[/b] [code]world_state[/code] is the single source of
## truth for all narrative flags. Every system reads flags through this
## Autoload's public API — no direct dictionary access from outside is permitted.
##
## [b]Key constraint (ADR-0003 Critical):[/b] All [code]world_state[/code]
## keys are plain [String]. [StringName] keys must never be written into
## [code]_world_state[/code] because [code]StringName + "." + StringName[/code]
## produces a [String] in GDScript 4, causing silent lookup failures against
## [StringName] keys stored in a [code]Dictionary[String, Variant][/code].
##
## [b]duplicate_deep() requirement:[/b] [ActDefinition] resources are stored
## with [method Resource.duplicate_deep] — never shallow [method Resource.duplicate].
## [FlagAssignment] instances inside [member ActDefinition.flags_on_enter] are
## nested resources; shallow duplication shares them between copies, causing
## silent flag corruption.
##
## [b]Load order:[/b] SceneActManager is Autoload slot 2 (after SaveSystem,
## before ArtworkCatalog). See Project Settings → Autoloads.
##
## [b]Story scope:[/b] This file implements TR-ACT-001 through TR-ACT-004
## and TR-ACT-006 (Story-001) and the transition handshake plus the
## [code]"scene_act"[/code] save serializer (Story-002, TR-ACT-005/007/008/009).
## [signal bark_triggered] dispatch is not yet implemented.
##
## Usage example:
##   [codeblock]
##   # Write a flag
##   SceneActManager.set_flag("marco.introduced", true)
##
##   # Read a flag
##   if SceneActManager.has_flag("marco.introduced"):
##       print("Marco has been introduced")
##
##   # Get a typed flag value
##   var count: int = SceneActManager.get_flag_value("show.submission.count") as int
##
##   # Advance the act after a show night
##   SceneActManager.act_show_completed()
##
##   # Bark rotation
##   var bark: String = SceneActManager.get_next_bark("loft", "marco")
##   [/codeblock]
##
## Spec: docs/architecture/adr-0003-scene-act-system.md
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────

## Emitted by [method request_transition] with the [code].tscn[/code] path from
## the matching [SceneDefinition]. Consumed by [code]GameCoordinator[/code],
## which performs save-then-load before the scene swap.
## [b]Story-002 scope[/b] — declared here per ADR-0003.
signal scene_transition_requested(scene_path: String)

## Emitted by [method on_scene_loaded] after the incoming scene calls back.
## [param location_id] is the value that was stored in
## [member _pending_location_id] by [method request_transition], converted to [StringName].
## Consumed by [code]LocationManager[/code] (ADR-0006).
## [b]Story-002 scope[/b] — declared here per ADR-0003.
signal scene_transition_complete(location_id: StringName)

## Emitted by [method on_scene_load_failed] when [code]GameCoordinator[/code]
## reports a load error. Consumed by [code]LocationManager[/code] (EC-L3).
## [b]Story-002 scope[/b] — declared here per ADR-0003.
signal scene_transition_failed()

## Emitted synchronously by [method act_show_completed] once [member _current_act]
## has advanced and the new act's [code]flags_on_enter[/code] are applied.
## [param act_id] is the new [member _current_act] (ADR-0003, amended 2026-10-22;
## replaces [code]act_advanced(old_act, new_act)[/code]).
## When called at act 5, the signal is suppressed (no-op cap — no act was entered).
## Consumed by [code]GameCoordinator[/code] and any system tracking act progression.
signal act_boundary_entered(act_id: int)

## Emitted after [method set_flag] or [method clear_flag] mutates [code]_world_state[/code].
## [param key] is the affected flag key (always [String]).
## [param value] is the new value, or [code]null[/code] when cleared.
## Consumed by [code]DialogueMemory[/code] and condition evaluators (ADR-0001).
signal flag_changed(key: String, value: Variant)

## Emitted when an NPC bark is dispatched to the UI bark card system.
## Consumed by [code]UIManager[/code] [code]BarkCardContainer[/code] (ADR-0009).
## [b]Story-002 scope[/b] — declared here per ADR-0003.
signal bark_triggered(npc_id: StringName, text: String, duration: float)


# ── State ─────────────────────────────────────────────────────────────────────

## World state: all narrative flags. Keys are always [String] (never [StringName]).
## Dot-notation composite keys: [code]"show.interested.marco_ruiz.cop_car_1986"[/code].
## Sole source of truth for all flag reads across all systems.
var _world_state: Dictionary[String, Variant] = {}

## Current act number (1–5). Monotonically non-decreasing.
## Advances via [method act_show_completed] only.
var _current_act: int = 1

## [ActDefinition] entries keyed by [member ActDefinition.act_number].
## Loaded from [code]assets/data/acts/[/code] at [method _ready].
## Stored with [method Resource.duplicate_deep] — never shallow duplicate.
var _act_definitions: Dictionary[int, ActDefinition] = {}

## Bark rotation cursors. Key = [code]"{scene_id}/{npc_id}"[/code]; value = next index.
## A missing key is treated as index 0 (cursor at start).
var _bark_rotation: Dictionary[String, int] = {}

## Bark key arrays per (scene, NPC) pair.
## Key = [code]"{scene_id}/{npc_id}"[/code]; value = [BarkKeyList] wrapping
## [code]Array[String][/code] (Godot has no nested typed dict/array support —
## see [BarkKeyList] for why the wrapper exists).
## Populated from [SceneDefinition.interactables] at startup, or injected by tests.
var _bark_keys: Dictionary[String, BarkKeyList] = {}

## Pending location id for the in-flight scene transition. Always a plain
## [String] (never [StringName]); [code]""[/code] when no transition is in flight.
## Set by [method request_transition]; cleared by [method on_scene_loaded]
## and [method on_scene_load_failed].
var _pending_location_id: String = ""

## [SceneDefinition] entries keyed by [member SceneDefinition.location_id].
## Loaded from [code]assets/data/scenes/[/code] at [method _ready].
var _scene_definitions: Dictionary[String, SceneDefinition] = {}


# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	_load_act_definitions()
	_load_scene_definitions()
	SaveSystem.register_serializer("scene_act", _serialize, _deserialize)


# ── Public Flag API ───────────────────────────────────────────────────────────

## Set a world_state flag. [param key] must be a plain [String] (never [StringName]).
## Dot-notation is used for composite keys:
## [code]"show.interested.marco_ruiz.cop_car_1986"[/code].
## Emits [signal flag_changed] with the new value.
##
## Usage example:
##   [codeblock]
##   SceneActManager.set_flag("marco.introduced", true)
##   SceneActManager.set_flag("show.submission.count", 3)
##   [/codeblock]
func set_flag(key: String, value: Variant = true) -> void:
	_world_state[key] = value
	flag_changed.emit(key, value)


## Return [code]true[/code] if [param key] exists in world_state (regardless of value).
## Use this for boolean presence checks; use [method get_flag_value] for typed reads.
##
## Usage example:
##   [codeblock]
##   if SceneActManager.has_flag("marco.introduced"):
##       show_extended_dialogue()
##   [/codeblock]
func has_flag(key: String) -> bool:
	return _world_state.has(key)


## Return the value stored at [param key], or [code]null[/code] if not set.
## Cast the result to the expected type at the call site.
##
## Usage example:
##   [codeblock]
##   var count: int = SceneActManager.get_flag_value("show.submission.count") as int
##   var label: String = SceneActManager.get_flag_value("current.phase") as String
##   [/codeblock]
func get_flag_value(key: String) -> Variant:
	return _world_state.get(key, null)


## Remove [param key] from world_state. No-op if the key is not present.
## Emits [signal flag_changed] with [code]null[/code] as the value when a key
## is removed; does not emit when the key was not present.
##
## Usage example:
##   [codeblock]
##   SceneActManager.clear_flag("show.interested.marco_ruiz.cop_car_1986")
##   [/codeblock]
func clear_flag(key: String) -> void:
	if _world_state.has(key):
		_world_state.erase(key)
		flag_changed.emit(key, null)


# ── Public Act API ────────────────────────────────────────────────────────────

## Return the current act number (1–5).
## Never returns a value outside [1, 5].
##
## Usage example:
##   [codeblock]
##   var act: int = SceneActManager.get_current_act()
##   [/codeblock]
func get_current_act() -> int:
	return _current_act


## Return the [ActDefinition] for the current act, or [code]null[/code] if
## the definition was not loaded (e.g. missing .tres file in assets/data/acts/).
##
## Usage example:
##   [codeblock]
##   var def: ActDefinition = SceneActManager.get_current_act_definition()
##   if def != null:
##       print(def.display_name)
##   [/codeblock]
func get_current_act_definition() -> ActDefinition:
	return _act_definitions.get(_current_act, null)


## Return the number of acts remaining before [param npc_id] permanently departs.
## Returns [code]-1[/code] if the NPC has no departure flag or is not in the catalog.
##
## [b]TODO(Story-???)[/b]: implement departure tracking logic.
func get_acts_until_departure(_npc_id: String) -> int:
	return -1  # TODO(Story-???): implement using ActDefinition.artist_departure_flag


## Advance [member _current_act] by 1 (capped at 5), then apply
## [member ActDefinition.flags_on_enter] for the new act.
## Emits [signal act_boundary_entered] with the new act number.
##
## Called by [code]GameCoordinator[/code] after a show night resolves.
## Never raises an error when already at act 5 — the call is a silent no-op:
## no flags are re-applied and [signal act_boundary_entered] is not emitted.
## [member ActDefinition.flags_on_enter] flags are applied in authored array order.
##
## Usage example:
##   [codeblock]
##   # Called by GameCoordinator after show outcome resolution:
##   SceneActManager.act_show_completed()
##   [/codeblock]
func act_show_completed() -> void:
	var old_act: int = _current_act
	_current_act = min(_current_act + 1, 5)
	# Guard: if already at act 5 the increment was a no-op — suppress flag re-application
	# and signal emission. ADR-0003 risk: flags_on_enter would otherwise re-apply on every
	# spurious call at the cap.
	if old_act == _current_act:
		return
	var act_def: ActDefinition = _act_definitions.get(_current_act, null)
	if act_def != null:
		for assignment: FlagAssignment in act_def.flags_on_enter:
			set_flag(assignment.key, assignment.value)
	act_boundary_entered.emit(_current_act)


# ── Public Bark API ───────────────────────────────────────────────────────────

## Return the next bark key for the ([param scene_id], [param npc_id]) pair
## in authored rotation order. Advances the cursor by 1 after each call.
## Returns [code]""[/code] when all bark keys are exhausted (cursor at or past
## end of the array). Does not wrap — call [method reset_bark_rotation] to restart.
##
## Usage example:
##   [codeblock]
##   var bark: String = SceneActManager.get_next_bark("loft", "marco")
##   if bark != "":
##       play_bark(bark)
##   [/codeblock]
func get_next_bark(scene_id: String, npc_id: String) -> String:
	var pair_key: String = scene_id + "/" + npc_id
	if not _bark_keys.has(pair_key):
		return ""
	var keys: Array[String] = _bark_keys[pair_key].keys
	if keys.is_empty():
		return ""
	var idx: int = _bark_rotation.get(pair_key, 0)
	if idx >= keys.size():
		return ""
	var bark: String = keys[idx]
	_bark_rotation[pair_key] = idx + 1
	return bark


## Reset the bark rotation cursor for ([param scene_id], [param npc_id]) to 0.
## After reset, [method get_next_bark] returns the first authored bark key again.
## No-op if no cursor entry exists (cursor is already implicitly at 0).
##
## Usage example:
##   [codeblock]
##   # After a scene reload, restart bark rotation for all NPCs:
##   SceneActManager.reset_bark_rotation("loft", "marco")
##   [/codeblock]
func reset_bark_rotation(scene_id: String, npc_id: String) -> void:
	var pair_key: String = scene_id + "/" + npc_id
	_bark_rotation.erase(pair_key)


# ── Post-load Cleanup ─────────────────────────────────────────────────────────

## Remove all [code]"show.interested.*"[/code] keys from [code]world_state[/code]
## where the referenced act number is strictly less than [member _current_act].
##
## Key format: [code]"show.interested.act{N}.{...}"[/code] where [code]N[/code]
## is the act number (e.g. [code]"show.interested.act2.marco.cop_car"[/code]).
## Keys whose act segment is equal to or greater than [member _current_act] are retained.
##
## Safe to call when no show flags exist — empty iteration produces no side effects.
## Called by [code]GameCoordinator._on_load_completed()[/code] as EC-SAVE-10 step 1.
##
## Usage example:
##   [codeblock]
##   # After save/load, called by GameCoordinator:
##   SceneActManager.cleanup_expired_show_flags()
##   [/codeblock]
func cleanup_expired_show_flags() -> void:
	var to_remove: Array[String] = []
	for key: String in _world_state.keys():
		if not key.begins_with("show.interested."):
			continue
		# Key format: "show.interested.act{N}.{...}"
		# parts[0] = "show", parts[1] = "interested", parts[2] = "act{N}"
		var parts: PackedStringArray = key.split(".", false)
		if parts.size() < 3:
			continue
		var act_part: String = parts[2]
		if not act_part.begins_with("act"):
			continue
		var act_num_str: String = act_part.substr(3)
		if not act_num_str.is_valid_int():
			continue
		var flag_act: int = int(act_num_str)
		if flag_act < _current_act:
			to_remove.append(key)
	for key: String in to_remove:
		_world_state.erase(key)


# ── Scene Transition API ──────────────────────────────────────────────────────

## Authorize a scene transition to [param location_id].
## Looks up the matching [SceneDefinition], stores [member _pending_location_id]
## and emits [signal scene_transition_requested] with [member SceneDefinition.scene_file].
## [code]GameCoordinator[/code] receives the signal and performs save-then-load;
## this method never swaps scenes itself.
## An unknown [param location_id] calls [code]push_error()[/code], emits nothing
## and leaves [member _pending_location_id] unchanged.
##
## Usage example:
##   [codeblock]
##   SceneActManager.request_transition("loft")
##   [/codeblock]
func request_transition(location_id: String) -> void:
	if not _scene_definitions.has(location_id):
		push_error("SceneActManager: Unknown location_id: " + location_id)
		return
	_pending_location_id = location_id
	scene_transition_requested.emit(_scene_definitions[location_id].scene_file)


## Called by the incoming scene's [code]_ready()[/code] to complete the
## transition handshake. Emits [signal scene_transition_complete] with
## [member _pending_location_id], then clears it to [code]""[/code].
##
## Usage example:
##   [codeblock]
##   # In the incoming scene's root script:
##   func _ready() -> void:
##       SceneActManager.on_scene_loaded()
##   [/codeblock]
func on_scene_loaded() -> void:
	var location_id: String = _pending_location_id
	_pending_location_id = ""
	scene_transition_complete.emit(StringName(location_id))


## Called by [code]GameCoordinator[/code] when scene loading fails.
## Emits [signal scene_transition_failed] and clears [member _pending_location_id].
##
## Usage example:
##   [codeblock]
##   SceneActManager.on_scene_load_failed()
##   [/codeblock]
func on_scene_load_failed() -> void:
	_pending_location_id = ""
	scene_transition_failed.emit()


# ── Serializer ────────────────────────────────────────────────────────────────

## Serialize narrative state for [code]SaveSystem[/code] (registered as
## [code]"scene_act"[/code]). Returns a payload with [code]world_state[/code],
## [code]current_act[/code] and [code]bark_cursors[/code]. [code]world_state[/code]
## values must be JSON primitives (bool, int, float, String).
##
## Usage example:
##   [codeblock]
##   var payload: Dictionary = SceneActManager._serialize()
##   [/codeblock]
func _serialize() -> Dictionary:
	return {
		"world_state": _world_state.duplicate(),
		"current_act": _current_act,
		"bark_cursors": _bark_rotation.duplicate(),
	}


## Restore narrative state from [param data] loaded by [code]SaveSystem[/code].
## [b]Contract:[/b] a malformed payload is rejected whole — [code]push_warning[/code]
## and return, with [member _current_act], [member _world_state] and
## [member _bark_rotation] all left unchanged. Malformed means: [code]current_act[/code]
## absent or not an int / finite integral float, or a present [code]world_state[/code] /
## [code]bark_cursors[/code] that is not a [Dictionary]. An absent
## [code]world_state[/code] or [code]bark_cursors[/code] (older saves) restores as empty
## with a warning.
## Per-entry problems do not reject the payload: an out-of-range [code]current_act[/code]
## is clamped to 1-5, and non-String keys, unknown bark pair keys and non-numeric cursors
## are skipped, each with a warning; negative cursors clamp to 0.
## JSON parses every number as float, so integral floats are cast back to [int].
## Does not call [method cleanup_expired_show_flags]; [code]GameCoordinator[/code] does.
##
## Usage example:
##   [codeblock]
##   SceneActManager._deserialize(payload)
##   SceneActManager.cleanup_expired_show_flags()
##   [/codeblock]
func _deserialize(data: Dictionary) -> void:
	var problem: String = _validate_payload(data)
	if problem != "":
		push_warning("SceneActManager: malformed save payload (%s), nothing restored" % problem)
		return
	var saved_act: int = int(data["current_act"])
	var act: int = clampi(saved_act, 1, 5)
	if act != saved_act:
		push_warning("SceneActManager: saved current_act %d out of range, clamped to %d" % [saved_act, act])
	# Build into locals, then assign together: the restore is all-or-nothing.
	var flags: Dictionary[String, Variant] = _restore_flags(_section_or_empty(data, "world_state"))
	var cursors: Dictionary[String, int] = _restore_cursors(_section_or_empty(data, "bark_cursors"))
	_current_act = act
	_world_state = flags
	_bark_rotation = cursors


## Return a description of the first structural problem in [param data], or
## [code]""[/code] when the payload is well-formed. Never mutates state.
## [code]current_act[/code] must be present and an int or a finite integral float;
## [code]world_state[/code] and [code]bark_cursors[/code], when present, must be [Dictionary].
func _validate_payload(data: Dictionary) -> String:
	if not data.has("current_act"):
		return "current_act missing"
	var act: Variant = data["current_act"]
	if not (act is int or (act is float and is_finite(act) and act == floorf(act))):
		return "current_act is not an integer"
	for section: String in ["world_state", "bark_cursors"]:
		if data.has(section) and not (data[section] is Dictionary):
			return "%s is not a Dictionary" % section
	return ""


## Return [code]data[section][/code] (already validated as a [Dictionary]), or an empty
## [Dictionary] with a warning when the section is absent (older save format).
func _section_or_empty(data: Dictionary, section: String) -> Dictionary:
	if not data.has(section):
		push_warning("SceneActManager: saved payload has no '%s', restoring empty" % section)
		return {}
	return data[section]


## Build a [code]world_state[/code] copy from [param saved]. Non-String keys are skipped
## with a warning. JSON has no int type (3 becomes 3.0 after a SaveSystem round trip), so
## only exactly-integral, finite floats with [code]absf(v) < 9.0e15[/code] (the exactly
## representable range) convert back to [int]; every other float is kept as is.
func _restore_flags(saved: Dictionary) -> Dictionary[String, Variant]:
	var flags: Dictionary[String, Variant] = {}
	for key: Variant in saved:
		if not (key is String):
			push_warning("SceneActManager: skipping non-String world_state key '%s'" % str(key))
			continue
		var v: Variant = saved[key]
		if v is float and is_finite(v) and v == floorf(v) and absf(v) < 9.0e15:
			v = int(v)
		flags[key as String] = v
	return flags


## Build a bark cursor copy from [param saved]. Skips, each with a warning: non-String
## keys, pair keys not in the bark catalog, and non-numeric values. Valid cursors are
## clamped to >= 0 so a corrupt negative value cannot index from the end of the bark array.
func _restore_cursors(saved: Dictionary) -> Dictionary[String, int]:
	var cursors: Dictionary[String, int] = {}
	for pair_key: Variant in saved:
		if not (pair_key is String):
			push_warning("SceneActManager: skipping non-String bark cursor key '%s'" % str(pair_key))
			continue
		if not _bark_keys.has(pair_key):
			push_warning("SceneActManager: skipping bark cursor for unknown '%s'" % pair_key)
			continue
		var cursor: Variant = saved[pair_key]
		if not (cursor is int or cursor is float):
			push_warning("SceneActManager: skipping non-numeric bark cursor for '%s'" % pair_key)
			continue
		cursors[pair_key as String] = maxi(0, int(cursor))
	return cursors


# ── Private — Loaders ─────────────────────────────────────────────────────────

## Load [ActDefinition] resources from [code]assets/data/acts/act_1.tres[/code]
## through [code]act_5.tres[/code]. Each is stored with
## [method Resource.duplicate_deep] to ensure [FlagAssignment] instances in
## [member ActDefinition.flags_on_enter] are independent copies.
## Missing files are skipped silently (optional content at this stage).
func _load_act_definitions() -> void:
	for act_num: int in range(1, 6):
		var path: String = "res://assets/data/acts/act_%d.tres" % act_num
		if not ResourceLoader.exists(path):
			continue
		var res: Resource = load(path)
		if not (res is ActDefinition):
			push_error("SceneActManager: '%s' is not an ActDefinition" % path)
			continue
		_act_definitions[act_num] = res.duplicate_deep() as ActDefinition


## Load [SceneDefinition] resources from [code]assets/data/scenes/[/code].
## Builds the [member _bark_keys] lookup and [member _scene_definitions] index
## from each file's [member SceneDefinition.interactables] array.
## The directory is optional — if absent, the method returns without error.
## Files are processed in sorted order for deterministic startup behaviour.
func _load_scene_definitions() -> void:
	var dir := DirAccess.open("res://assets/data/scenes/")
	if dir == null:
		return  # Scene definitions are optional at this stage.
	var files: Array[String] = []
	dir.list_dir_begin()
	var filename: String = dir.get_next()
	while filename != "":
		if filename.ends_with(".tres") and not dir.current_is_dir():
			files.append(filename)
		filename = dir.get_next()
	dir.list_dir_end()
	files.sort()
	for f: String in files:
		var path: String = "res://assets/data/scenes/" + f
		var res: Resource = load(path)
		if not (res is SceneDefinition):
			push_error("SceneActManager: '%s' is not a SceneDefinition" % path)
			continue
		var scene_def: SceneDefinition = res
		_scene_definitions[scene_def.location_id] = scene_def
		for interactable: SceneInteractable in scene_def.interactables:
			if interactable.bark_keys.is_empty():
				continue
			var pair_key: String = scene_def.location_id + "/" + interactable.interactable_id
			_bark_keys[pair_key] = BarkKeyList.new(interactable.bark_keys.duplicate())
