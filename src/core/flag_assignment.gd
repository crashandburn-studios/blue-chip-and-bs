## Authored key-value pair applied to [code]world_state[/code] on act entry.
##
## [code]FlagAssignment[/code] instances are embedded inside
## [member ActDefinition.flags_on_enter] and are applied by
## [code]SceneActManager.act_show_completed()[/code] when advancing to a new act.
## All key values must be plain [String] — never [StringName] (ADR-0003 constraint).
##
## Usage example:
##   [codeblock]
##   # Authored in Godot Inspector on an ActDefinition .tres file.
##   # At act entry SceneActManager calls:
##   #   set_flag(assignment.key, assignment.value)
##   # for each FlagAssignment in flags_on_enter.
##   [/codeblock]
##
## Spec: docs/architecture/adr-0003-scene-act-system.md
class_name FlagAssignment
extends Resource


## World-state key to write on act entry.
## Must be a plain [String] using dot-notation for composite keys
## (e.g. [code]"act2.started"[/code], [code]"show.phase.submission"[/code]).
## Never use [StringName] — concatenated [StringName] keys cause silent lookup
## failures in the [code]Dictionary[String, Variant][/code] world_state store.
@export var key: String = ""

## Value to write into [code]world_state[key][/code] on act entry.
## Supports [bool], [int], or [String] values.
## Defaults to [code]true[/code] for simple presence flags.
@export var value: Variant = true
