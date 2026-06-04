## SaveSystem — Autoload singleton for all save/load operations.
##
## Manages a single JSON save file at [constant SAVE_PATH]. Systems register
## serialize/deserialize callable pairs at startup via [method register_serializer];
## SaveSystem calls them during [method save_game] and [method load_game] without
## knowing about any specific system.
##
## Writes are atomic: data is written to [constant SAVE_TMP_PATH] first, then
## the old [constant SAVE_PATH] is deleted, then [constant SAVE_TMP_PATH] is
## renamed to [constant SAVE_PATH]. On startup, [method _ready] checks for an
## orphaned .tmp file (crash during rename) and recovers it.
##
## SaveSystem has zero [method get_node] calls and zero direct signal connections
## to game systems. All wiring is done by GameCoordinator (ADR-0002).
##
## Usage example:
##   # In a system's _ready():
##   SaveSystem.register_serializer(
##       "my_system",
##       func() -> Dictionary: return { "value": _my_value },
##       func(data: Dictionary) -> void: _my_value = data.get("value", 0)
##   )
##
## Spec: docs/architecture/adr-0002-save-load-system.md
extends Node


## Current save file schema version. Increment when the JSON structure changes
## in a backward-incompatible way and add a migration block to [method load_game].
const SAVE_VERSION := 1

## Path to the active save file.
const SAVE_PATH := "user://save/game.json"

## Transient write target. Renamed to [constant SAVE_PATH] on successful write.
const SAVE_TMP_PATH := "user://save/game.json.tmp"


## Emitted after [method save_game] completes a successful atomic write.
signal save_completed

## Emitted after [method load_game] completes successful deserialization.
signal load_completed

## Emitted when [method save_game] fails at any step.
## [param reason] is a human-readable description suitable for logging.
signal save_failed(reason: String)

## Emitted when [method load_game] fails (missing file, version mismatch, parse error).
## [param reason] is a human-readable description suitable for logging.
signal load_failed(reason: String)


# Internal serializer registry.
# Key → { "serialize": Callable, "deserialize": Callable }
var _serializers: Dictionary = {}

# Internal path vars default to the declared constants.
# Tests may override these on a fresh instance to inject invalid paths,
# enabling test coverage of FileAccess failure paths without subclassing.
# Production code always uses the constant values.
var _save_path: String = SAVE_PATH
var _save_tmp_path: String = SAVE_TMP_PATH


func _ready() -> void:
	_recover_tmp_if_needed()


# Crash recovery: if .tmp exists and game.json does NOT exist, the previous
# write completed but crashed before the rename. Recover by renaming .tmp now.
func _recover_tmp_if_needed() -> void:
	var dir := DirAccess.open(_save_tmp_path.get_base_dir())
	if dir == null:
		return  # save directory does not exist yet — nothing to recover
	var tmp_exists: bool = dir.file_exists("game.json.tmp")
	var json_exists: bool = dir.file_exists("game.json")
	if tmp_exists and not json_exists:
		var result := dir.rename("game.json.tmp", "game.json")
		if result != OK:
			push_warning("SaveSystem: crash recovery rename failed (error %d)" % result)


## Register a serialize/deserialize callable pair for a game system.
##
## [param key] must be unique across all registered systems. A duplicate key
## is an authoring error and will assert in debug builds.
##
## [param serialize_fn] must match signature: [code]() -> Dictionary[/code]
## [param deserialize_fn] must match signature: [code](Dictionary) -> void[/code]
##
## Usage example:
##   [codeblock]
##   SaveSystem.register_serializer(
##       "dialogue_memory",
##       func() -> Dictionary: return DialogueMemory.serialize(),
##       func(d: Dictionary) -> void: DialogueMemory.deserialize(d)
##   )
##   [/codeblock]
func register_serializer(
		key: String,
		serialize_fn: Callable,
		deserialize_fn: Callable
) -> void:
	assert(
		not _serializers.has(key),
		"SaveSystem: duplicate serializer key '%s'" % key
	)
	_serializers[key] = { "serialize": serialize_fn, "deserialize": deserialize_fn }


## Write all registered system payloads to [constant SAVE_PATH] atomically.
##
## Returns [code]true[/code] on success. On any failure, emits [signal save_failed]
## with a descriptive reason and returns [code]false[/code]. The active
## [constant SAVE_PATH] is never written to directly — all writes go to
## [constant SAVE_TMP_PATH] first.
##
## Usage example:
##   [codeblock]
##   if not SaveSystem.save_game():
##       push_error("Save failed — check save_failed signal for reason")
##   [/codeblock]
func save_game() -> bool:
	var save_dir := _save_tmp_path.get_base_dir()
	var parent_dir := DirAccess.open(save_dir.get_base_dir())
	if parent_dir == null:
		save_failed.emit("Cannot access user data directory")
		return false
	var dir_err: Error = parent_dir.make_dir_recursive(save_dir.get_file())
	if dir_err != OK:
		save_failed.emit("Cannot create save directory (error %d)" % dir_err)
		return false

	var file := FileAccess.open(_save_tmp_path, FileAccess.WRITE)
	if file == null:
		var err := FileAccess.get_open_error()
		save_failed.emit("Cannot open save file for writing (error %d)" % err)
		return false

	var payload := {
		"version": SAVE_VERSION,
		"timestamp": Time.get_datetime_string_from_system(),
		"systems": {}
	}
	for key: String in _serializers:
		payload["systems"][key] = _serializers[key]["serialize"].call()

	# store_string returns bool since Godot 4.4 — was void in 4.3 and earlier.
	var ok: bool = file.store_string(JSON.stringify(payload, "\t"))
	file.close()

	if not ok:
		save_failed.emit("store_string failed — disk may be full")
		# Leave .tmp in place for diagnostics; do not touch game.json.
		return false

	# Rename .tmp over active save — delete first for Windows compatibility.
	# DirAccess.rename() fails with ERROR_ALREADY_EXISTS on Windows when the
	# destination exists. Delete + rename is safe: .tmp has the valid data.
	var dir := DirAccess.open(save_dir)
	if dir == null:
		save_failed.emit("Cannot open save directory after write")
		return false

	if dir.file_exists("game.json"):
		dir.remove("game.json")

	if dir.rename("game.json.tmp", "game.json") != OK:
		save_failed.emit("Atomic rename failed")
		return false

	save_completed.emit()
	return true


## Load all registered system payloads from [constant SAVE_PATH].
##
## Returns [code]true[/code] on success and emits [signal load_completed].
## Returns [code]false[/code] and emits [signal load_failed] if the file is
## missing, the JSON is malformed, or the version field does not match
## [constant SAVE_VERSION].
##
## Usage example:
##   [codeblock]
##   if SaveSystem.has_save():
##       SaveSystem.load_game()
##   [/codeblock]
func load_game() -> bool:
	if not FileAccess.file_exists(_save_path):
		load_failed.emit("Save file not found at '%s'" % _save_path)
		return false

	var file := FileAccess.open(_save_path, FileAccess.READ)
	if file == null:
		var err := FileAccess.get_open_error()
		load_failed.emit("Cannot open save file for reading (error %d)" % err)
		return false

	var raw: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw)
	if parsed == null or not (parsed is Dictionary):
		load_failed.emit("Save file is not valid JSON or root is not an object")
		return false

	var data: Dictionary = parsed
	if not data.has("version"):
		load_failed.emit("Save file missing version field")
		return false

	var loaded_version: int = int(data["version"])
	if loaded_version != SAVE_VERSION:
		load_failed.emit(
			"Save version mismatch: expected %d, got %d" % [SAVE_VERSION, loaded_version]
		)
		return false

	var systems: Dictionary = data.get("systems", {})
	for key: String in _serializers:
		if systems.has(key):
			_serializers[key]["deserialize"].call(systems[key])

	load_completed.emit()
	return true


## Returns [code]true[/code] if a save file exists at [constant SAVE_PATH].
##
## Checks [constant SAVE_PATH] only — a lone [constant SAVE_TMP_PATH] without
## a [constant SAVE_PATH] is treated as no usable save (crash recovery runs
## in [method _ready] before any caller can invoke this).
##
## Usage example:
##   [codeblock]
##   if SaveSystem.has_save():
##       SaveSystem.load_game()
##   else:
##       _start_new_game()
##   [/codeblock]
func has_save() -> bool:
	return FileAccess.file_exists(_save_path)


## Delete the active save file at [constant SAVE_PATH].
##
## Does nothing if the file does not exist. Also removes
## [constant SAVE_TMP_PATH] if present, to leave a clean state.
##
## Usage example:
##   [codeblock]
##   SaveSystem.delete_save()  # Called on "New Game" to discard the previous run.
##   [/codeblock]
func delete_save() -> void:
	var dir := DirAccess.open(_save_path.get_base_dir())
	if dir == null:
		return
	if dir.file_exists("game.json"):
		dir.remove("game.json")
	if dir.file_exists("game.json.tmp"):
		dir.remove("game.json.tmp")
