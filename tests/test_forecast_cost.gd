extends "res://tests/test_case.gd"
## Playtest note 12 (12-22, the owner): "There's also a lot of delay when I start issuing commands for the fourth, fifth, and so on army,
## from a certain province to go attack the same adjacent province. Not sure what's causing all the churn."
## Measured (docs/cloud-run-1222-playnotes.md): the march forecast is shared and cached (25 test battles for a new army's hover, none for
## the order itself); the churn was the board's quick-odds marks, 24 test battles for every rival army in sight after every selection,
## a rival a frame. Costs are counted in battles fought (AutoBattleResolver.fights), never in milliseconds.

const MAP_SCENE := "res://ui/map_screen.tscn"
const ARMIES := 6


## The Crown with ARMIES armies in its capital, next to a Free Hold's garrison.
func _state() -> GameState:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "independents": true})
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	for i in ARMIES - 1:
		var a := Army.new()
		a.id = "kingdom-%d" % (70 + i)
		a.owner = "kingdom"
		a.location = first.location
		for u in first.units:
			a.units.append(Unit.new(u.type, "kingdom"))
		s.armies.append(a)
	return s


func _stack(s: GameState) -> Array:
	var capital := s.find_faction("kingdom").capital
	return s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null and a.location == capital).map(func(a): return a.id)


## A neighbour of the capital that someone else's army holds.
func _target(s: GameState) -> String:
	var here := s.find_province(s.find_faction("kingdom").capital)
	for pid in here.neighbors:
		if s.find_province(String(pid)).owner != "kingdom" and s.armies.any(func(a): return a.location == String(pid)):
			return String(pid)
	return ""


func test_the_sixth_converging_order_costs_no_more_battles_than_the_first() -> void:
	var s := _state()
	var to := _target(s)
	assert_ne(to, "", "the fixture has a held province next to the capital")
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var costs := []
	var order_costs := []
	for id in _stack(s):
		var f0 := AutoBattleResolver.fights
		map.select_army(String(id))
		map.preview_move(to)
		var f1 := AutoBattleResolver.fights
		assert_eq(map.queue_move(String(id), to), "", "%s marches" % id)
		costs.append(f1 - f0)
		order_costs.append(AutoBattleResolver.fights - f1)
	assert_eq(costs.size(), ARMIES, "six armies were ordered")
	assert_true(int(costs[0]) > 0, "the first hover fights its test battles (%d)" % int(costs[0]))
	assert_true(int(costs[ARMIES - 1]) <= 2 * int(costs[0]), "the sixth costs no more than twice the first: %s" % [costs])
	# The first order of a turn fights one more set (the army alone, for its own card); from the second on the order fights nothing.
	assert_true(int(order_costs[0]) <= int(costs[0]), "the first order fights no more than its hover did (%s)" % [order_costs])
	for i in range(1, order_costs.size()):
		assert_eq(int(order_costs[i]), 0, "order %d fights nothing: the hover's forecast is the one its card, the tray and the Plan read (%s)" % [i + 1, order_costs])
	var f2 := AutoBattleResolver.fights
	PlanModel.build(map.orders, map.state, "kingdom", 0)
	for i in map.orders.orders().size():
		OrderMarks.tip(map.orders, i)
		map.orders.order_text(i)
	assert_eq(AutoBattleResolver.fights - f2, 0, "the Plan, the tray's hovers and the order lines of all six fight nothing more")
	map.get_parent().remove_child(map)
	map.free()


func test_the_forecast_is_the_same_whenever_it_is_asked() -> void:
	var s := _state()
	var to := _target(s)
	var ids := _stack(s)
	var a := OrdersController.new(s, "kingdom")
	var b := OrdersController.new(s, "kingdom")
	for id in ids.slice(0, 3):
		a.queue_move(String(id), to)
		b.queue_move(String(id), to)
	var first := var_to_str(a.move_odds(String(ids[0]), to).odds)
	assert_eq(var_to_str(a.move_odds(String(ids[2]), to).odds), first, "every army of a joint march reads one forecast")
	assert_eq(var_to_str(b.move_odds(String(ids[1]), to).odds), first, "and another controller on the same board and orders gets the same verdict")
	assert_eq(var_to_str(Forecast.battle_odds(s, "kingdom", ids.slice(0, 3), to)), first, "which is the rules' own, fought on the same seeds")


func test_the_boards_quick_odds_wait_for_the_pointer_to_rest() -> void:
	var s := _state()
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	var ov: Control = b.overlay
	map.select_army(String(_stack(s)[0]))
	ov.refresh()
	assert_true(ov._odds_queue.size() >= 2, "a selection queues a mark for each rival army in sight (%d)" % ov._odds_queue.size())
	var now := 100000
	ov._pointer_ms = now
	ov._odds_worked_ms = 0
	assert_false(ov.odds_may_work(now + ov.ODDS_REST_MS - 1), "nothing is worked out while the pointer is moving: the click is never held up")
	assert_true(ov.odds_may_work(now + ov.ODDS_REST_MS), "once it rests, one is")
	ov._odds_worked_ms = now + ov.ODDS_REST_MS
	assert_false(ov.odds_may_work(now + ov.ODDS_REST_MS + ov.ODDS_GAP_MS - 1), "and the next one waits its gap, so the frames between stay whole")
	assert_true(ov.odds_may_work(now + ov.ODDS_REST_MS + ov.ODDS_GAP_MS), "then comes")
	# the rivals the selected army can march on come first
	var here := s.find_province(s.find_faction("kingdom").capital)
	var near := func(job: Array) -> bool:
		var loc: String = s.find_army(String(job[1])).location
		return loc == here.id or here.neighbors.has(loc)
	if ov._odds_queue.any(near) and not near.call(ov._odds_queue[0]):
		assert_true(near.call(ov._odds_queue[ov.next_odds_job()]), "a rival next door is worked out before one across the map")
	if ov._odds_queue.any(near):
		assert_true(near.call(ov._odds_queue[ov.next_odds_job()]), "the next job is a rival the army can reach")
	# and every mark is still the rules' own verdict
	var queued: Array = ov._odds_queue.duplicate(true)
	var f0 := AutoBattleResolver.fights
	while ov._work_one_odds():
		pass
	assert_true(AutoBattleResolver.fights > f0, "working the queue fights the test battles")
	for job in queued:
		var rival: Army = s.find_army(String(job[1]))
		var odds := Forecast.battle_odds(s, "kingdom", [String(job[0])], rival.location)
		if bool(odds.get("ok", false)) and odds.has("label"):
			assert_eq(String(ov._odds_marks.get(String(job[2]), "")), String(odds.label), "the mark on %s is the forecast's label" % rival.id)
	map.free()
