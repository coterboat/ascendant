extends "res://tests/test_case.gd"
## Ticket 02 (12-17), the small first step: "Repeat last turn's recruits" on the recruit panel. RecruitRepeat reads what the faction recruited
## at a place in the last resolved turn; the button under the recruit rows queues the same again (each checked as a click would be), is
## there for the whole turn and greys once recruits are ordered here.

const GAME_SCENE := "res://ui/game_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
const VS_COMPUTER := {"players": [CROWN, CLANS], "seed": 4242, "sieges": true, "ai": {CLANS: "normal"}}


func test_the_last_turns_recruits_by_place() -> void:
	var mine := [{"type": "recruit", "unit_type": "spearmen"}, {"type": "recruit", "unit_type": "knights", "at": "crownkeep"},
		{"type": "recruit", "unit_type": "spearmen", "at": "stonegate"}, {"type": "recruit", "unit_type": "spearmen", "at": "ruler"},
		{"type": "move", "army": "kingdom-1", "to": "westwatch"}, {"type": "recruit", "unit_type": "spearmen"}]
	assert_eq(RecruitRepeat.last_turn(mine, "crownkeep", ""), [{"unit_type": "spearmen", "n": 2}, {"unit_type": "knights", "n": 1}],
		"the capital: '' and its own id are the same place, the ruler's recruits and other places don't count")
	assert_eq(RecruitRepeat.last_turn(mine, "crownkeep", "stonegate"), [{"unit_type": "spearmen", "n": 1}], "a fort")
	assert_eq(RecruitRepeat.last_turn(mine, "crownkeep", "rivermarch"), [], "a place that recruited nothing")
	assert_eq(RecruitRepeat.last_turn([], "crownkeep", ""), [], "no turn yet")
	assert_eq(RecruitRepeat.words([{"unit_type": "spearmen", "n": 6}, {"unit_type": "knights", "n": 2}], {"spearmen": "Spearmen", "knights": "Knights"}), "6 Spearmen and 2 Knights")


func test_a_session_gives_a_faction_its_own_last_orders_only() -> void:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(VS_COMPUTER)
	assert_eq(game.session.last_orders_of(CROWN), [], "before any turn")
	game.map.queue_recruits(String(game.map.state.find_faction(CROWN).unit_types[0].id), "", 2)
	game.end_turn()
	var mine := game.session.last_orders_of(CROWN)
	assert_eq(mine.filter(func(o): return o.type == "recruit").size(), 2, "its own two recruits")
	var theirs := game.session.last_orders_of(CLANS)
	assert_true(theirs.size() == 0 or theirs != mine, "and the Clans' own orders are their own")
	assert_eq(game.session.last_orders_of("nobody"), [])
	game.free()


func test_the_button_repeats_last_turn_and_greys_once_recruits_are_ordered() -> void:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(VS_COMPUTER)
	var map := game.map
	var capital: String = map.state.find_faction(CROWN).capital
	map.select_province(capital)
	(map.details.find_children("RecruitButton", "Button", true, false)[0] as Button).button_pressed = true
	assert_true(map.details.find_children("RepeatLastRecruits", "Button", true, false).is_empty(), "no button before any turn has recruited")
	var unit: String = map.state.find_faction(CROWN).unit_types[0].id
	assert_eq(map.queue_recruits(unit, "", 3), 3, "three recruits this turn")
	assert_eq(game.end_turn(), "")
	map.select_province(capital)
	(map.details.find_children("RecruitButton", "Button", true, false)[0] as Button).button_pressed = true
	var found := map.details.find_children("RepeatLastRecruits", "Button", true, false)
	assert_false(found.is_empty(), "the next turn offers to repeat")
	if found.is_empty():
		game.free()
		return
	var b: Button = found[0]
	assert_true(b.text.begins_with("Repeat last turn: 3 "), b.text)
	assert_false(b.disabled)
	# its place is above the recruit rows, from the first frame of the turn (round 16: under them it was below the fold and unseen)
	var section := map.details.find_children("RecruitSection", "", true, false)[0] as Control
	var rows := section.get_children().filter(func(c): return String(c.name).begins_with("RecruitRow_"))
	assert_true(not rows.is_empty() and b.get_index() < rows[0].get_index(), "above the rows")
	var before := map.orders.orders().size()
	b.pressed.emit()
	var queued := map.orders.orders().filter(func(o): return o is RecruitOrder)
	assert_eq(queued.size(), 3, "the same three, as ordinary recruit orders")
	assert_eq(String((queued[0] as RecruitOrder).unit_type_id), unit)
	assert_true(map.orders.orders().size() > before)
	# rebuilt after the click: still there, greyed, so nothing moved under the pointer
	map.select_province(capital)
	(map.details.find_children("RecruitButton", "Button", true, false)[0] as Button).button_pressed = true
	var again: Button = map.details.find_children("RepeatLastRecruits", "Button", true, false)[0]
	assert_true(again.disabled, "greyed once recruits are ordered here")
	assert_true(again.tooltip_text.replace("\n", " ").contains("already ordered"), again.tooltip_text)
	game.free()
