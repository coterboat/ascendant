extends "res://tests/test_case.gd"
## Newcomer round 4 (turns 11-12): five army plates stood in a column above Stonegate, out over the sea, and "≈20", "≈1-2", "35 →"
## stacked over provinces. A province's armies of one owner are one compact group now, on its own land: the lead plate and a "+N" chip
## that opens the rest on hover. The runner's tests run before the scene tree is live, so tests/plate_stack_probe.gd is a real (headless)
## main loop in a child process, on the 3D board loaded from that game's turn-11 autosave, driven with real pointer events; it reports a
## PASS or FAIL line for each check (the same arrangement as tests/plate_click_probe.gd).

const PROBE := "res://tests/plate_stack_probe.gd"
const SCRATCH := "user://plate_stack_probe"


func test_a_provinces_armies_are_one_group_on_its_land() -> void:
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
	assert_true(passed >= 30, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(600)])
	assert_eq(failed, [], "every plate is on its land and the stack opens and folds")
	assert_true(text.contains("STACK_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
