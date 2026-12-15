extends "res://tests/test_case.gd"
## Rounding that gives the same answer on every platform (three-way records, kingdom_first turn 28). Godot's roundi, roundf and
## round give 1 for 0.49999999999999994 on the official Windows builds (4.4, 4.7.1) and 0 on Linux (4.5.1) and in C's round().
## Turn 28's Pall impact summed ten 0.05s to exactly that value, so its battle report said "turning aside about 1 damage" on
## Windows and "about 0" on Linux, and the recorded game did not replay on Windows. The same roundi decides a side's loss
## percentage for its morale check (AutoBattleResolver), so the rules and the computer round through PortableMath instead.

const JUST_UNDER_HALF := 0.49999999999999994  # the largest double below 0.5
const DIRS := ["res://rules", "res://ai"]


func test_rounds_half_away_from_zero_like_c() -> void:
	var cases := [[0.0, 0], [0.4, 0], [0.5, 1], [1.5, 2], [2.5, 3], [2.4999999999999996, 2], [-0.5, -1], [-2.5, -3], [-0.4, 0],
		[7.0, 7], [1e15 + 0.5, 1000000000000001], [-1e15 - 0.5, -1000000000000001]]
	for c in cases:
		assert_eq(PortableMath.round_i(float(c[0])), int(c[1]), "round_i(%s)" % String.num(float(c[0]), 17))
		assert_eq(PortableMath.round_f(float(c[0])), float(c[1]), "round_f(%s)" % String.num(float(c[0]), 17))


func test_just_under_a_half_rounds_down_on_every_platform() -> void:
	assert_eq(PortableMath.round_i(JUST_UNDER_HALF), 0, "just under 0.5")
	assert_eq(PortableMath.round_i(-JUST_UNDER_HALF), 0, "just above -0.5")
	assert_eq(PortableMath.round_i(1.4999999999999998), 1, "just under 1.5")
	# Turn 28's Pall: ten 0.05s added one at a time.
	var total := 0.0
	for i in 10:
		total += 5 / 100.0 * 1
	assert_eq(total, JUST_UNDER_HALF, "ten 0.05s sum to just under 0.5")
	assert_eq(PortableMath.round_i(total), 0, "and that rounds to 0")


func test_rules_and_the_computer_never_call_the_platform_rounding() -> void:
	var re := RegEx.create_from_string("(?<![\\w.])(roundi|roundf|round)\\(")
	var found := []
	for dir in DIRS:
		for path in _scripts(dir):
			var lines := FileAccess.get_file_as_string(path).split("\n")
			for i in lines.size():
				var code := lines[i].split("#")[0]
				if re.search(code) != null:
					found.append("%s:%d: %s" % [path, i + 1, lines[i].strip_edges()])
	assert_eq(found, [], "every rounding in rules/ and ai/ goes through PortableMath")


func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out
