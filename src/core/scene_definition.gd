## Authored definition for a scene location.
##
## [code]SceneDefinition[/code] resources are loaded from
## [code]assets/data/scenes/[/code] at startup by [code]SceneActManager[/code].
## The [member location_id] is used as the scene key for all cross-system
## references (e.g. [code]ArtworkItem.current_location[/code],
## [code]CharacterDefinition.availability_windows[/code]).
##
## The embedded [member interactables] array is indexed by
## [code]SceneActManager[/code] at startup to populate the bark rotation
## lookup table ([code]"{location_id}/{interactable_id}"[/code]).
##
## Usage example:
##   [codeblock]
##   # SceneDefinition is authored as a .tres file in assets/data/scenes/.
##   # SceneActManager.request_transition("loft") looks up the SceneDefinition
##   # for "loft" and emits scene_transition_requested with scene_def.scene_file.
##   [/codeblock]
##
## Spec: docs/architecture/adr-0003-scene-act-system.md
class_name SceneDefinition
extends Resource


## Unique location identifier used across all systems as the scene key.
## Must match filenames, NPC availability windows, and artwork location references.
## Example: [code]"loft"[/code], [code]"gallery_east"[/code], [code]"street"[/code].
@export var location_id: String = ""

## Absolute [code]res://[/code] path to the [code].tscn[/code] scene file for this location.
## Emitted via [signal SceneActManager.scene_transition_requested] when transitioning.
## Example: [code]"res://src/scenes/locations/loft/Loft.tscn"[/code].
@export var scene_file: String = ""

## Interactable points within this scene.
## [code]SceneActManager[/code] indexes these at startup to build the bark rotation
## lookup table. Each entry must have a unique [member SceneInteractable.interactable_id]
## within this scene.
@export var interactables: Array[SceneInteractable] = []

## NPC IDs present in this scene during normal gameplay.
## Used by [code]NpcSystem[/code] (ADR-0004) to filter characters by location
## and by the UI to determine which contact cards to display.
## Values must match [code]CharacterDefinition.npc_id[/code] entries.
@export var available_npcs: Array[String] = []
