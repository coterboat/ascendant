extends "res://tests/test_case.gd"
## Newcomer round 6 (t12, t20): on Noonfork, Paleford's army plates stood beside Gloamwood's name, and a march Chimehill -> Paleford was
## refused though the two looked side by side. The plates were on their own land, but floating high over their armies' banners on a map
## whose provinces stand close, so the nearest name was often the next province's. For every registered map, every army plate is on its
## own land and reads as its own province's (BoardOverlay.reads_as). tests/plate_anchor_probe.gd is a real (headless) main loop in a child
## process (the runner's tests run before the scene tree is live), the same arrangement as tests/test_plate_stack.gd.

const PROBE := "res://tests/plate_anchor_probe.gd"
const SCRATCH := "user://plate_anchor_probe"


func test_every_plate_stands_on_and_reads_as_its_own_province_on_every_map() -> void:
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
	assert_true(passed >= 60, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(600)])
	assert_eq(failed, [], "every plate is on its own land and reads as its province's")
	assert_true(text.contains("ANCHOR_PROBE OK"), "and it said so")
	_remove_tree(SCRATCH)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
