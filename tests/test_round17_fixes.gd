extends "res://tests/test_case.gd"
## Newcomer round 17 (a model's playtest, 12-21): the Plan's seal off the bottom of the window, a keyboard tip stuck on the board, a joint
## attack that read as hopeless until its last order, a likely loss that looked like any order in the Plan, "not seen yet" after "in sight
## now", and a garrison said to besiege its own hold.

const CROWN := "kingdom"
const CLANS := "beasts"
const Muster := preload("res://tests/muster_test_kit.gd")
const GAME_SCENE := "res://ui/game_screen.tscn"


func _game() -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game._bind()
	game.start_game({"players": [CROWN, CLANS], "seed": 4242, "independents": true, "fog": true, "ai": {CLANS: "normal"}})
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	return game


## Every wrapped line of the column that isn't in a scroll has a cap on its lines or a width of its own, so the column can't outgrow the window.
func test_no_wrapped_line_outside_a_scroll_can_push_the_seal_off() -> void:
	var game := _game()
	var column := game.chronicle_hud.column
	var checked := 0
	for l in column.find_children("*", "Label", true, false):
		var label := l as Label
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			continue
		var up: Node = label.get_parent()
		while up != column and not up is ScrollContainer:
			up = up.get_parent()
		if up is ScrollContainer:
			continue
		checked += 1
		assert_true(label.max_lines_visible > 0 or label.custom_minimum_size.x >= 160.0, "%s is held" % column.get_path_to(label))
	assert_true(checked >= 3, "the intro, the gold and Read's empty line at least (%d)" % checked)
	game.free()


func test_a_rival_once_in_sight_is_never_not_seen_yet() -> void:
	var game := _game()
	assert_eq(game._remember_seen("not seen yet", CLANS), "not seen yet", "never seen: it says so")
	assert_eq(game._remember_seen("in sight now", CLANS), "in sight now")
	assert_eq(game._remember_seen("not seen yet", CLANS), "last seen turn %d" % game.map.state.current_turn)
	assert_eq(game._remember_seen("last seen turn 9", CLANS), "last seen turn 9", "the board's own memory comes first")
	game.free()


## Five small Crown armies next to a guarded hold: one alone is thrown back, all of them together win.
func _joint() -> Array:
	var errors := []
	var s := GameState.create(4242, [CROWN, CLANS], {"independents": true}, {}, errors)
	assert_eq(errors, [])
	var first := s.find_army("kingdom-1")
	var from := first.location
	var to := ""
	for n in s.find_province(from).neighbors:
		if s.armies.any(func(a): return a.location == n and a.owner != CROWN):
			to = n
	assert_false(to.is_empty(), "a guarded neighbour")
	first.units = first.units.slice(0, 1)
	first.commander = null
	var others := []
	for i in 7:
		var a := Muster.army(s, CROWN, from, ["spearmen", "spearmen"])
		others.append(a.id)
	return [s, to, others]


func test_the_first_army_of_a_joint_attack_says_what_all_of_them_would_do() -> void:
	var made := _joint()
	var to: String = made[1]
	var o := OrdersController.new(made[0], CROWN)
	var alone: Dictionary = o.move_odds("kingdom-1", to).odds
	assert_eq(String(alone.label), "likely loss", "alone")
	var joint := o.joint_odds("kingdom-1", to)
	assert_eq(int(joint.count), 7)
	assert_eq(String(joint.odds.label), "likely win", "all together")
	var g := MoveGlance.build(o, "kingdom-1", to)
	assert_eq(String(g.lines[2]), "with 7 others here: likely win %d/24" % int(joint.odds.wins))
	assert_true(String(g.lines[2]).length() <= 40, "it fits the strip")
	assert_true(String(g.full).contains("fight as one side"), g.full)
	# The odds it names are the ones the orders then give.
	for i in 7:
		assert_eq(o.queue_move(made[2][i], to), "")
	assert_eq(int(o.move_odds("kingdom-1", to).odds.wins), int(joint.odds.wins), "ordered, the odds are those")
	assert_eq(o.joint_odds("kingdom-1", to), {}, "nobody is left to bring")


func test_a_likely_loss_is_red_in_the_plan() -> void:
	var made := _joint()
	var o := OrdersController.new(made[0], CROWN)
	assert_eq(o.queue_move("kingdom-1", made[1]), "")
	var lost: Dictionary = PlanModel.sentences(o)[0]
	assert_true(bool(lost.risky) and String(lost.head).contains("likely loss"), str(lost))  # playtest note 5: the verdict is in the one line
	for i in 7:
		o.queue_move(made[2][i], made[1])
	assert_false(bool(PlanModel.sentences(o)[0].risky), "together it is not")


func test_a_drag_begun_on_a_plate_leaves_no_tip() -> void:
	var game := _game()
	var b := Board3D.new()
	game.map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1600, 900)
	b.build_now()
	var o: Control = b.overlay
	var plate: Control = o._plates["crownkeep"]["root"]
	plate.focus_entered.emit()
	assert_true(o._focus_tip.visible, "focus shows the tip")
	o._drop_plate_focus()
	assert_false(o._focus_tip.visible, "a press ends it")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	plate.focus_entered.emit()
	o._input(press)
	game.free()


func test_the_lands_hover_leaves_out_how_the_board_draws_it() -> void:
	var text := "Hazeldown: Hills\n\nIncome 7 gold a turn.\n\nOn the board: Player 3's province: Gold\nwash.\n\nCodex: Province"
	assert_eq(Board3D.BoardOverlay.without_marks(text), "Hazeldown: Hills\n\nIncome 7 gold a turn.\n\nCodex: Province")


func test_one_button_sends_the_others_after_the_first() -> void:
	var made := _joint()
	var to: String = made[1]
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(made[0], CROWN)
	map.select_army("kingdom-1")
	assert_true(map.details.find_child("BringButton", true, false) == null, "no march yet, so nobody to bring")
	assert_eq(map.march_stack("kingdom-1"), 0)
	assert_eq(map.queue_move("kingdom-1", to), "")
	map.select_army("kingdom-1")
	var button := map.details.find_child("BringButton", true, false) as Button
	assert_true(button != null and button.text == "Bring the other 7", "the card offers it")
	assert_true(button.tooltip_text.replace("\n", " ").contains("likely win"), button.tooltip_text)
	assert_eq(map.march_stack("kingdom-1"), 7)
	for id in made[2]:
		assert_eq(map.orders.march_target(id), to, "%s follows" % id)
	assert_eq(map.orders.orders().size(), 8, "each with an order of its own")
	assert_true(map.status_text.contains("7 more armies"), map.status_text)
	map.select_army("kingdom-1")
	assert_true(map.details.find_child("BringButton", true, false) == null, "all sent: the button is gone")
	map.free()


func test_the_ruler_and_armies_with_orders_are_never_brought() -> void:
	var errors := []
	var s := GameState.create(4242, [CROWN, CLANS], {"rulers": true}, {}, errors)
	var ruler: Army = s.armies.filter(func(a): return a.owner == CROWN and a.ruler != null)[0]
	var a := Muster.army(s, CROWN, ruler.location, ["spearmen"])
	var b := Muster.army(s, CROWN, ruler.location, ["spearmen"])
	var to: String = s.find_province(ruler.location).neighbors[0]
	var o := OrdersController.new(s, CROWN)
	assert_true(o.stack_beside(a.id, to).has(b.id))
	assert_false(o.stack_beside(a.id, to).has(ruler.id), "never the ruler")
	o.queue_move(b.id, to)
	assert_false(o.stack_beside(a.id, to).has(b.id), "one with its order is not asked again")


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root
