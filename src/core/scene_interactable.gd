## Authored interactable point within a scene location.
##
## [code]SceneInteractable[/code] instances are embedded in
## [member SceneDefinition.interactables] and loaded by [code]SceneActManager[/code]
## at startup to populate the bark rotation lookup table.
## When the interactable is an NPC contact point, [member interactable_id] must
## match the NPC's [code]npc_id[/code] so that [code]get_next_bark()[/code]
## resolves the correct rotation cursor.
##
## Usage example:
##   [codeblock]
##   # Authored in Godot Inspector on a SceneDefinition .tres file.
##   # At runtime, SceneActManager indexes bark_keys by:
##   #   "{location_id}/{interactable_id}"
##   # and returns them sequentially via get_next_bark(scene_id, npc_id).
##   [/codeblock]
##
## Spec: docs/architecture/adr-0003-scene-act-system.md
class_name SceneInteractable
extends Resource


## Unique identifier for this interactable within its scene.
## When the interactable is an NPC, this must match [code]CharacterDefinition.npc_id[/code]
## so that the bark rotation lookup ([code]"{scene_id}/{interactable_id}"[/code])
## resolves correctly in [code]SceneActManager.get_next_bark()[/code].
@export var interactable_id: String = ""

## Relative node path within the scene root to the interactable node.
## Used by [code]LocationManager[/code] (ADR-0006) to locate the physical node.
## Example: [code]"NPCs/MarcoRuiz"[/code].
@export var node_path: String = ""

## World-state flag key that must be set for this interactable to be available.
## Empty string means the interactable is always available regardless of world state.
## Example: [code]"marco.introduced"[/code].
@export var unlock_flag: String = ""

## Authored bark key rotation list for this interactable.
## Keys are returned sequentially by [code]SceneActManager.get_next_bark()[/code]
## and map to dialogue bark entries in the content files.
## Returns [code]""[/code] once all keys are exhausted.
## Example: [code]["marco.bark.greeting_1", "marco.bark.greeting_2"][/code].
@export var bark_keys: Array[String] = []
