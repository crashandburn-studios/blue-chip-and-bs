## Mock SceneActManager for NpcSystem unit tests.
## has_flag(key) always returns true — simulates all world-state flags as set.
## Matches SceneActManager.has_flag(key: String) -> bool (one-argument, dot-notation key).
## Used for AC-NPC-006: verifying blocked_by_flag precedence when flags are true.
extends Node

func has_flag(_key: String) -> bool:
	return true
