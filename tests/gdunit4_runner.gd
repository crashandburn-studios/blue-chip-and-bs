# GdUnit4 test runner — invoked by CI and /smoke-check
# Usage: godot --headless --path . -s res://tests/gdunit4_runner.gd -- -a res://tests
extends SceneTree

var _cli_runner: Node

func _initialize() -> void:
	if not FileAccess.file_exists("res://addons/gdUnit4/plugin.cfg"):
		push_error("GdUnit4 not found. Install via AssetLib or addons/.")
		quit(1)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	_cli_runner = GdUnitTestCIRunner.new()
	root.add_child(_cli_runner)

func _finalize() -> void:
	if _cli_runner != null:
		queue_delete(_cli_runner)
