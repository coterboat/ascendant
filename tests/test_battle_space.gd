extends "res://tests/test_case.gd"
## Newcomer round 4: "Press Space to play" did nothing in the battle opened from the final report's "Watch the battles"; a click
## on Play worked. The click on Watch had left the keyboard focus on that button, under the battle, so Space pressed it again
## (which only opened the same battle again, paused). BattleHost.open now takes the keyboard from whatever outside it has it.
## The real-input half is tests/battle_space_probe.gd, run here in a child process (the runner's tests run before the scene
## tree is live).

const PROBE := "res://tests/battle_space_probe.gd"


func test_space_plays_the_battle_opened_from_the_final_report() -> void:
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
	assert_true(passed >= 11, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(800)])
	assert_eq(failed, [], "every real-input check passed")
	assert_true(text.contains("SPACE_PROBE OK"), "and it said so")

