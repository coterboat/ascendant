extends "res://tests/test_case.gd"
## Newcomer round 3: after every turn, 4-5 clicks of chores (the notice, the Chronicle, the camera) before the player could play.
## tests/turn_start_probe.gd is a real (headless) main loop in a child process that plays a turn with a loss at 1280x720 and presses
## real keys, and reports a PASS or FAIL line for each check (the same arrangement as tests/card_click_probe.gd).

const PROBE := "res://tests/turn_start_probe.gd"
const SCRATCH := "user://turn_start_probe"


func test_one_key_clears_the_turn_start() -> void:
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
	assert_true(passed >= 10, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(600)])
	assert_eq(failed, [], "the turn starts where the player left it")
	assert_true(text.contains("TURN_START_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
