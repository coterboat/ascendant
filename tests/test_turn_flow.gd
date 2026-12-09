extends "res://tests/test_case.gd"
## Newcomer round 5: Escape is one rule everywhere (the newest, topmost thing closes first; the menu only when nothing is open), clicks do
## what they say (Research with the menu open, Cast after picking a target, the Chronicle's x after Esc), and a turn's playback gives
## nothing away and keeps its movement short. tests/turn_flow_probe.gd is a real (headless) main loop in a child process, loaded from the
## round's autosaves, pressed with real keys and clicks; it reports a PASS or FAIL line a check (the same arrangement as
## tests/turn_start_probe.gd).

const PROBE := "res://tests/turn_flow_probe.gd"
const SCRATCH := "user://turn_flow_probe"


func test_the_turn_flows_and_every_key_and_click_does_what_it_says() -> void:
	var cmd := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", PROBE]
	var output := []
	var code := OS.execute(OS.get_executable_path(), cmd, output, true)
	var text := "\n".join(output)
	var passed := 0
	var failed := []
	for line in text.split("\n"):
		if line.begins_with("PASS "):
			passed += 1
		elif line.begins_with("FAIL "):
			failed.append(line)
	assert_true(passed >= 34, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(600)])
	assert_eq(failed, [], "Esc, the menu, Cast and the playback behave")
	assert_true(text.contains("TURN_FLOW_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
