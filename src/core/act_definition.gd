## Authored definition for a single act (1–5) in the narrative arc.
##
## [code]ActDefinition[/code] resources are loaded from
## [code]assets/data/acts/act_N.tres[/code] at startup by [code]SceneActManager[/code].
## Each is stored with [method Resource.duplicate_deep] — never shallow
## [method Resource.duplicate] — so that [FlagAssignment] instances in
## [member flags_on_enter] remain independent between copies (ADR-0003 constraint).
##
## Usage example:
##   [codeblock]
##   # Retrieve the current act's definition via SceneActManager:
##   var act_def: ActDefinition = SceneActManager.get_current_act_definition()
##   if act_def != null:
##       print("Act: ", act_def.display_name)
##       print("Show: ", act_def.show_name if act_def.show_name != "" else "(no show)")
##   [/codeblock]
##
## Spec: docs/architecture/adr-0003-scene-act-system.md
class_name ActDefinition
extends Resource


## Act number (1–5). Must match the filename [code]act_N.tres[/code] and the
## [code]SceneActManager._act_definitions[/code] dictionary key.
@export var act_number: int = 1

## Human-readable act name shown in UI and debug output.
## Example: [code]"The Newcomer"[/code], [code]"Rising Reputation"[/code].
@export var display_name: String = ""

## Name of the show held at the end of this act.
## Empty string means no show occurs during this act.
## Example: [code]"The Debut Show"[/code].
@export var show_name: String = ""

## World-state flag key set when the featured artist permanently departs.
## Empty string means no artist departure is tied to this act.
## Example: [code]"marco.departed"[/code].
@export var artist_departure_flag: String = ""

## World-state key-value pairs written by [code]SceneActManager.act_show_completed()[/code]
## when entering this act. Applied in array order after [member act_number] increments.
## [b]Always use [method Resource.duplicate_deep] when copying[/b] — shallow copies
## share [FlagAssignment] instances and cause silent flag corruption.
@export var flags_on_enter: Array[FlagAssignment] = []

## World-state flag keys that must all be present before this act can begin.
## Evaluated by [code]SceneActManager[/code] before advancing.
## Empty array means no prerequisites.
@export var prerequisite_flags: Array[String] = []
