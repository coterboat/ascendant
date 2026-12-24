extends "res://tests/test_case.gd"
## What round 4's fresh players met (docs/cloud-run-1223-players.md): the pickers that are off by default, each switched on.

const CROWN := "kingdom"


func _tracks() -> GameState:
	var errors := []
	var s := GameState.create(11, [CROWN, "beasts"], {"rulers": true, "paths": true, "magic": true, "sieges": true, "deep_research": true,
		"oath_track": true}, {}, errors)
	assert_eq(errors, [], "fixture")
	assert_true(DeepResearch.is_tracks(s, CROWN), "fixture: two tracks")
	return s


## All three setups: "Ascension: I Needs Rulers.and alone does not win."
func test_the_ending_pickers_hover_is_whole_sentences() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var tip := screen.ending_picker.tooltip_text.replace("\n", " ")
	assert_true(tip.contains("Ascension (needs Rulers): land alone does not win."), tip)
	screen.free()


## The Crown and the Clans: "+1 morale, not a commander's +2", then "Leads 3 units, +2 morale".
func test_a_casters_hire_line_says_the_morale_it_gives() -> void:
	for fid in OfficerData.CASTERS:
		var ut: UnitType = OfficerRules.make_types(String(fid), true).filter(func(t): return OfficerRules.is_caster(t))[0]
		assert_true(RecruitSection.hire_line(ut).contains("+%d morale while" % OfficerData.CASTER_MORALE), RecruitSection.hire_line(ut))


## The Crown: "Oath of the Writ: 0 of 40, done turn 8" over "Fealty: 3 of 13".
func test_an_oath_paid_in_deeds_is_never_counted_in_research() -> void:
	var s := _tracks()
	var road: Dictionary = DeepResearch.tree(CROWN).roads[0]
	var oath := String(road.nodes.filter(func(n): return String(n.step) == DeepPathData.OATH)[0].id)
	s = AscensionRules.with_nodes(s, CROWN, [String(road.nodes[0].id)])
	s.find_faction(CROWN).renown = 3
	var side := PathView.sidebar(s, CROWN, [ResearchOrder.new(oath)])
	assert_eq(String(side.target), oath, "fixture: the Oath is chosen")
	assert_eq(int(side.pool), 3, "what it counts is what the deeds earned")
	assert_eq(int(side.cost), DeepResearch.mark(s, CROWN, oath))
	assert_false(String(side.target_glance).contains("turn"), String(side.target_glance))


## The Crown: every spell read "Closed for the rest of the game" and, under it, "research that"; and "Needs any 0 ordinary nodes".
func test_a_game_of_roads_never_says_closed_or_needs_nothing() -> void:
	var s := _tracks()
	for row in PathView.deep_rows(s, CROWN, [], true):
		for c in row.cards:
			assert_false(String(c.state_line).contains("any 0"), "%s: %s" % [c.name, c.state_line])
	var spell := PathView._card(s, CROWN, "sunlance")
	assert_eq(String(spell.state), AscensionRules.CLOSED, "fixture")
	assert_false(String(spell.state_line).contains("Closed"), String(spell.state_line))
