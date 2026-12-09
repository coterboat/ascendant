extends "res://tests/test_case.gd"
## Newcomer round 2 (§2, "Cut-off text"): "Paths taken" on the results screen ran past the page's edge, an army's subtitle was cut mid-word
## ("...and Thornmane Sha..."). What this pins:
##   the results screen's path lines: up to PathView.VICTORY_NODES nodes in full, past that the outcome and a count, deliberately, with the
##     whole list in order as the hover;
##   who is in an army: up to two lines under its name, cut only at a word, the whole list first in its hover.

const CROWN := "kingdom"
const CLANS := "beasts"
const MAP_SCENE := "res://ui/map_screen.tscn"


func _paths() -> GameState:
	return GameState.with_paths(11)


func test_a_long_path_is_the_outcome_and_a_count_with_the_whole_list_on_hover() -> void:
	var nodes := []
	var s := _paths()
	for n in PathData.PATHS[CROWN].nodes:
		if nodes.size() >= PathView.VICTORY_NODES + 2:
			break
		var w := AscensionRules.with_nodes(s, CROWN, nodes + [String(n.id)], nodes.size() + 1)
		if AscensionRules.researched(w, CROWN).size() == nodes.size() + 1:
			nodes.append(String(n.id))
	assert_true(nodes.size() > PathView.VICTORY_NODES, "a long path: %s" % [nodes])
	var long := AscensionRules.with_nodes(s, CROWN, nodes)
	var lines := PathView.victory_lines(long)
	var crown: Dictionary = lines.filter(func(l): return l.faction == CROWN)[0]
	var last := AscensionRules.node_name(String(nodes.back()))
	assert_true(String(crown.text).contains("%d researched, the last %s" % [nodes.size(), last]), "the count and the last: %s" % crown.text)
	assert_true(String(crown.text).length() < 140, "short enough for the results page: %s" % crown.text)
	for nid in nodes:
		assert_true(String(crown.tooltip).replace("\n", " ").contains(AscensionRules.node_name(String(nid))), "the hover lists %s" % nid)
	assert_true(String(crown.tooltip).replace("\n", " ").contains(String(crown.full).replace("\n", " ").left(40)), "the hover is the whole line")
	# a short one is in full, as it was
	var short := AscensionRules.with_nodes(s, CROWN, nodes.slice(0, 2))
	var line: Dictionary = PathView.victory_lines(short).filter(func(l): return l.faction == CROWN)[0]
	assert_eq(String(line.text), String(line.full), "a short path reads whole")
	# on the results screen
	var screen := VictoryScreen.new()
	screen.show_victory({"winner": CROWN, "turn": 9, "turns_played": 9, "battles": 2, "provinces_held": {CROWN: 9, CLANS: 0},
		"captures": [], "text": "The Aurel Crown captured Fangridge."}, long, [CROWN, CLANS])
	var label := screen.paths_box.find_child("Path_kingdom", false, false) as Label
	assert_eq(label.text, String(crown.text))
	assert_true(label.tooltip_text.begins_with("The path of the Aurel Crown"), "its hover: %s" % label.tooltip_text.left(60))
	screen.free()


func test_who_is_in_an_army_takes_two_lines_and_is_cut_only_at_a_word() -> void:
	var s := GameState.new(5)
	var a: Army = null
	for x in s.armies:
		if x.owner == CROWN:
			a = x
	var types := ["spearmen", "crossbowmen", "knights"]
	for i in 12:
		a.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(CROWN), types[i % 3], s), CROWN))
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, CROWN)
	map.select_army(a.id)
	var who := map.details.find_child("ArmyMembers", true, false) as Label
	assert_true(who != null, "the line under the army's name")
	if who != null:
		var full := String(ArmyCard.header_parts(s, a)[1])
		assert_eq(who.text, full, "a short list is its text, whole")
		assert_eq(who.autowrap_mode, TextServer.AUTOWRAP_WORD_SMART, "it wraps")
		assert_eq(who.max_lines_visible, ArmyCard.MEMBERS_LINES, "to two lines")
		assert_true(who.tooltip_text.replace("\n", " ").begins_with(full), "its hover starts with the whole list: %s" % who.tooltip_text.left(80))
		# too long for two lines: shortened at a whole entry, never mid-word
		var font := who.get_theme_font("font")
		var short := ArmyCard.members_line(s, a, font, 15, 90.0)
		assert_true(short.ends_with("more"), "shortened deliberately: %s" % short)
		assert_true(full.begins_with(short.get_slice(" and ", 0)), "its first entries as they are: %s / %s" % [short, full])
		assert_eq(ArmyCard.members_line(s, a, font, 15, 2000.0), full, "and whole when there is room")
	map.free()
