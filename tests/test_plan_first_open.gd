extends "res://tests/test_case.gd"
## Newcomer round 10 (T2): the Chronicle's Plan opened half drawn the first time, with no gold summary and no Seal button. The runner's
## tests run before the scene tree is live, so no layout pass happens in them: tests/plan_first_open_probe.gd is a real (headless) main
## loop in a child process that opens the Plan with End turn, as a first game does, and reports a PASS or FAIL line for each check.

const PROBE := "res://tests/plan_first_open_probe.gd"
const SCRATCH := "user://plan_first_open_probe"


func test_the_plan_is_whole_on_its_first_open() -> void:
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
	assert_true(passed >= 20, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(600)])
	assert_eq(failed, [], "the Plan is whole on its first open")
	assert_true(text.contains("PLAN_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
