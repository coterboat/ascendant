extends "res://tests/test_case.gd"
## Newcomer round 14 (ticket 17, items 2-4), "the board moved under my pointer". The runner's tests run before the scene tree is live, so
## tests/plates_steady_probe.gd is a real (headless) main loop in a child process: a whole game screen on the 3D board at 1600x900, pointed
## at and clicked with real events. It reports a PASS or FAIL line for each check (the same arrangement as tests/test_pointer_pick.gd).
## About 20 s a part.

const PROBE := "res://tests/plates_steady_probe.gd"
const SCRATCH := "user://plates_steady_probe"
const LIMIT_S := 600


## Round 14 t27: after one of two armies at Ashgate was ordered to march, the plates rearranged (the ordered army gathered at the gate,
## its plate took the march arrow) and the next click, aimed at the other army's plate, picked the ordered one.
func test_army_plates_stay_put_across_an_order() -> void:
	_run_part("order", 7)


## Round 14: hovering a "+N" chip unfolded the stack's plates in a different order each time (after each army picked out of it).
func test_a_chip_unfolds_its_plates_in_the_same_places_every_hover() -> void:
	_run_part("chip", 10)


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
	assert_eq(failed, [], "%s: the board stays under the pointer" % part)
	assert_true(text.contains("STEADY_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
