extends "res://tests/test_case.gd"
## Newcomer round 3 (turns 3, 4, 6, 13): a click on an army's plate selected its province (or ordered a march) instead of the army, and
## where armies share a province the plates gave no way to reach the others. The runner's tests run before the scene tree is live, so
## tests/plate_click_probe.gd is a real (headless) main loop in a child process that clicks a whole game screen at 1280x720 with real
## events and reports a PASS or FAIL line for each check (the same arrangement as tests/card_click_probe.gd).

const PROBE := "res://tests/plate_click_probe.gd"
const SCRATCH := "user://plate_click_probe"


func test_a_click_on_an_army_plate_selects_that_army() -> void:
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
	assert_true(passed >= 25, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(600)])
	assert_eq(failed, [], "every plate click did what the player meant")
	assert_true(text.contains("PLATE_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
