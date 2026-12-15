extends "res://tests/test_case.gd"
## Newcomer round 13 (ticket 16, item 1), "what I pointed at is not what I got": hover preview, tooltip and click must all take the
## province under the pointer. The runner's tests run before the scene tree is live, so tests/pointer_pick_probe.gd is a real (headless)
## main loop in a child process: a game of three on Noonfork at 1600x900 on the 3D board, pointed at and clicked with real events. It
## reports a PASS or FAIL line for each check (the same arrangement as tests/plate_click_probe.gd). About 20 s a part.

const PROBE := "res://tests/pointer_pick_probe.gd"
const SCRATCH := "user://pointer_pick_probe"
const LIMIT_S := 600


## Round 13 t5, t6, t14, t25, t27: over a province's name plate that stands over a neighbour's land, the tooltip named the plate's
## province while the board's hover, the march preview and the click took the neighbour's (Gloamwood/Paleford, Goldmead/Oakenshaw,
## Ravenhold/Grimtor).
func test_hover_tooltip_and_click_take_the_plate_under_the_pointer() -> void:
	_run_part("plates", 20)


## Round 13 t29: closing the Chronicle refitted the whole-map camera at once, so the land jumped under the pointer and the next click hit
## Ashgate instead of the player's army.
func test_closing_the_chronicle_leaves_the_land_under_the_pointer() -> void:
	_run_part("camera", 4)


func _run_part(part: String, at_least: int) -> void:
	var cmd := [str(LIMIT_S), OS.get_executable_path(), "--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", PROBE,
		"--", "--part=%s" % part]
	var output := []
	var code := OS.execute("timeout", cmd, output, true)
	var text := "\n".join(output)
	var passed := 0
	var failed := []
	for line in text.split("\n"):
		if line.begins_with("PASS "):
			passed += 1
		elif line.begins_with("FAIL "):
			failed.append(line)
	assert_true(passed >= at_least, "the probe ran its %s checks (exit code %d, %d passed): %s" % [part, code, passed, text.right(600)])
	assert_eq(failed, [], "%s: what the pointer is on is what the player gets" % part)
	assert_true(text.contains("PICK_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
