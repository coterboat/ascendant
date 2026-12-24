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


## Round 14 t20: the map's Watch marker stood on the player's army plate at Fangridge, and a click on the plate played the battle back.
func test_the_watch_marker_never_stands_on_an_army_plate() -> void:
	_run_part("watch", 3)


## A marker that can't step down clear of the plates under it looks round for a clear spot; it never falls back onto them (round 14 t20:
## stepped down past the army plates, the name and the stats row, it went back to its first spot, on the army plates).
func test_a_watch_marker_steps_round_the_plates_and_never_back_onto_them() -> void:
	var start := Rect2(Vector2(100, 100), Vector2(110, 40))
	var taken := [Rect2(90, 105, 120, 22), Rect2(95, 129, 110, 24), Rect2(98, 155, 104, 22), Rect2(100, 179, 60, 26), Rect2(100, 207, 60, 30)]
	var at := WatchMarkers.place_under(start, taken)
	for o: Rect2 in taken:
		assert_false(o.intersects(at), "the marker (%s) is clear of %s" % [at, o])
	assert_true(at.position.distance_to(start.position) < 200.0, "and it stays by its province (%s, from %s)" % [at, start])


## Round 14 t22: Esc, pressed to drop a march forecast, closed the whole army card; the next click, aimed at the card, fell through to the
## board, picked the Long Vigil under where the card had been, and the camera glided far to the south-west.
func test_escape_drops_the_march_forecast_and_keeps_the_card() -> void:
	_run_part("escape", 6)


## The director's candidate for t22: a press on the board during a glide snapped the camera to the glide's end, so the click picked what was
## under the pointer after the jump.
func test_a_click_during_a_glide_lands_where_it_was_pressed() -> void:
	_run_part("glide", 2)


func _run_part(part: String, at_least: int) -> void:
	# A fixed, small step a frame. With real ones a loaded machine glided so far in the probe's three frames that the plate it aimed at had
	# slid under the rivals' plaque, which took the press (24 December): the check then failed by the machine's load, not the game's doing.
	var cmd := [str(LIMIT_S), OS.get_executable_path(), "--headless", "--fixed-fps", "120", "--path", ProjectSettings.globalize_path("res://"), "--script", PROBE,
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
