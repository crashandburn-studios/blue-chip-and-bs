## AvailabilityWindow — a single presence window for a [CharacterDefinition].
##
## Defines when and where a character can be found. [NpcSystem] evaluates
## the ordered list of a character's windows (NPC-1 formula) to determine their
## current location for a given act. The first window whose all conditions are
## satisfied determines the character's location. If no window matches, the
## character is unavailable for that act.
##
## [b]Flag evaluation[/b]: all flag checks call [code]SceneActManager.has_flag()[/code]
## exclusively — NpcSystem never reads [code]world_state[/code] directly.
##
## [b]act_max sentinel[/b]: [code]-1[/code] means no upper bound (the window extends
## to the end of the game). Prefer [code]-1[/code] over [code]0[/code] for "unbounded"
## to avoid ambiguity with a literal act 0.
##
## [b]Empty string = no requirement[/b]: all flag fields default to empty string,
## meaning "no flag requirement". An empty [member required_flag_event] means the
## required flag check is skipped (treated as satisfied).
##
## [b]extends RefCounted[/b]: consistent with [CharacterDefinition] — the catalog
## holds a strong reference; in-flight callers are reference-stable at reload.
##
## Spec: docs/architecture/adr-0004-npc-character-system.md
## GDD: design/gdd/npc-character.md — Rule 5 / NPC-1 formula
class_name AvailabilityWindow
extends RefCounted


## Location ID where the character can be found when this window is active.
## Must match a valid [code]location_id[/code] in the Location/Navigation catalog.
var location_id: String = ""

## Inclusive lower bound of the act range for this window. 1-based.
## Window is active when [code]current_act >= act_min[/code].
var act_min: int = 1

## Inclusive upper bound of the act range for this window.
## [b]-1 sentinel = no upper bound[/b] — the window extends to end of game.
## Window is active when [code]act_max == -1 or current_act <= act_max[/code].
var act_max: int = -1

## World-state flag event that must be SET for this window to be active.
## Empty string = no requirement (check is skipped; treated as satisfied).
## NpcSystem calls [code]SceneActManager.has_flag(required_flag_event, required_flag_entity)[/code].
var required_flag_event: String = ""

## Optional entity qualifier for [member required_flag_event].
## Empty string = no entity qualifier (flag must be set without entity specificity).
var required_flag_entity: String = ""

## World-state flag event that suppresses this window when SET.
## Empty string = no suppression (check is skipped; treated as not blocking).
## NpcSystem calls [code]SceneActManager.has_flag(blocked_by_flag_event, blocked_by_flag_entity)[/code].
var blocked_by_flag_event: String = ""

## Optional entity qualifier for [member blocked_by_flag_event].
## Empty string = no entity qualifier.
var blocked_by_flag_entity: String = ""
