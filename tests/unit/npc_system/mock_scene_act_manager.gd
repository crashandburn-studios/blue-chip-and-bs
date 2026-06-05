## Mock SceneActManager for NpcSystem unit tests.
## has_flag() always returns true — simulates all world-state flags as set.
## Used for AC-NPC-006: verifying blocked_by_flag precedence when flags are true.
extends Node

func has_flag(_flag_event: String, _flag_entity: String) -> bool:
	return true
