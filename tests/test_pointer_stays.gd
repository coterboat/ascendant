extends "res://tests/test_case.gd"
## Newcomer playtest (12-09): buttons a player clicks moved under the pointer between two clicks, so the second click missed or
## hit something else. The runner's tests run before the scene tree is live, so no layout pass happens in them:
## tests/pointer_stays_probe.gd is a real (headless) main loop in a child process that clicks a whole game screen with real
## events and reports a PASS or FAIL line for each check (the same arrangement as tests/card_click_probe.gd).

const PROBE := "res://tests/pointer_stays_probe.gd"
const SCRATCH := "user://pointer_stays_probe"


func test_what_a_player_clicks_stays_under_the_pointer() -> void:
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
	assert_eq(failed, [], "nothing moved under the pointer")
	assert_true(text.contains("POINTER_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
