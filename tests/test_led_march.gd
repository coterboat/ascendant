extends "res://tests/test_case.gd"
## 12-30 (docs/cloud-run-1230-ledmarch.md): units march only when led. The rule and its refusals in the order book and the resolver, what
## stays free, saves, the ruler and the army they lead on one order, the pick on the ruler's card, what the card says, the forecasts, the
## guided first games' set-up, and the computer, which never orders a march the rule refuses and finds leaders for its units.

const Kit := preload("res://tests/muster_test_kit.gd")
const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
const HOME := "crownkeep"


func _game(led := true, extra := {}) -> GameState:
	var on := {"rulers": true, "officers": true, "led_march": led}
	on.merge(extra, true)
	var s := GameState.create(7, [CROWN, CLANS], on)
	for f in s.factions:
		f.gold = 200
	return s


## The Crown's units away from home with nobody: two spearmen in Westwatch or wherever `pid` is, ours.
func _band(s: GameState, pid: String, n := 2, fid := CROWN) -> Army:
	var kinds := []
	for i in n:
		kinds.append("spearmen" if fid == CROWN else "tuskers")
	s.armies.assign(s.armies.filter(func(a): return a.location != pid or a.owner == fid))
	s.find_province(pid).owner = fid
	return Kit.army(s, fid, pid, kinds)


func _next(s: GameState, pid: String) -> String:
	return s.find_province(pid).neighbors[0]


func _resolve(s: GameState, orders: Array) -> Dictionary:
	return TurnResolver.resolve(s, {CROWN: orders}, TurnResolver.seed_for_turn(s))



func test_units_nobody_leads_do_not_march_and_are_told_what_to_do() -> void:
	var s := _game()
	var out := _next(s, HOME)
	var band := _band(s, out)
	var to: String = s.find_province(out).neighbors.filter(func(p): return p != HOME)[0]
	var check := TurnResolver.check_move(s, CROWN, MoveOrder.new(band.id, to))
	assert_eq(String(check.get("code", "")), "no_leader")
	assert_true(String(check.reason).contains("Nobody leads"), String(check.reason))
	assert_true(String(check.reason).contains("Bring a commander to them"), String(check.reason))
	var book := OrderBook.new()
	assert_eq(book.submit(s, CROWN, MoveOrder.new(band.id, to)), String(check.reason), "the order book says the same")
	assert_false(bool(Forecast.move(s, CROWN, MoveOrder.new(band.id, to), []).ok), "and the forecast")
	var after: GameState = _resolve(s, [MoveOrder.new(band.id, to)]).new_state
	assert_eq(after.find_army(band.id).location, out, "the resolver holds them")
	# off: they march
	var free := _game(false)
	var b2 := _band(free, out)
	assert_true(TurnResolver.check_move(free, CROWN, MoveOrder.new(b2.id, to)).is_empty(), "without the rule they march as before")


func test_a_leader_beside_them_or_a_fort_is_what_the_refusal_offers() -> void:
	var s := _game()
	RulerRules.ruler_army(s, CROWN).location = _next(s, HOME)
	Kit.crown(s).commander = null
	var home := Kit.crown(s)
	var to: String = s.find_province(HOME).neighbors[1]
	assert_true(String(TurnResolver.check_move(s, CROWN, MoveOrder.new(home.id, to)).reason).contains("Hire a commander here, or bring one to them."))
	var lone := Kit.army(s, CROWN, HOME, [])
	lone.commander = Unit.new(s.find_faction(CROWN).commander_type, CROWN)
	assert_true(String(TurnResolver.check_move(s, CROWN, MoveOrder.new(home.id, to)).reason).contains("stands here too"))
	# giving the commander comes before the march, so both are one turn's orders
	var book := OrderBook.new()
	assert_eq(book.submit(s, CROWN, MusterOrder.transfer(lone.id, home.id, [], true, 0)), "")
	assert_eq(book.submit(s, CROWN, MoveOrder.new(home.id, to)), "")
	var after: GameState = _resolve(s, book.orders_for(CROWN)).new_state
	assert_true(after.find_army(home.id) == null or after.find_army(home.id).location == to, "given a commander, they march the same turn")


func test_rulers_commanders_and_summoned_creatures_alone_are_free() -> void:
	var s := _game()
	var to := _next(s, HOME)
	assert_true(TurnResolver.check_move(s, CROWN, MoveOrder.new(RulerRules.ruler_army(s, CROWN).id, to)).is_empty(), "a ruler alone")
	assert_true(TurnResolver.check_move(s, CROWN, MoveOrder.new(Kit.crown(s).id, to)).is_empty(), "a commander with his units")
	var lone := Kit.army(s, CROWN, HOME, [])
	lone.commander = Unit.new(s.find_faction(CROWN).commander_type, CROWN)
	assert_true(TurnResolver.check_move(s, CROWN, MoveOrder.new(lone.id, to)).is_empty(), "a commander alone")
	assert_false(OfficerRules.needs_leader(s, lone))


func test_the_ruler_leads_one_army_and_only_where_the_ruler_goes() -> void:
	var s := _game()
	var ruler := RulerRules.ruler_army(s, CROWN)
	var a := Kit.army(s, CROWN, HOME, ["spearmen", "spearmen"])
	var b := Kit.army(s, CROWN, HOME, ["spearmen"])
	var to := _next(s, HOME)
	var other: String = s.find_province(HOME).neighbors[1]
	var book := OrderBook.new()
	assert_true(book.submit(s, CROWN, MoveOrder.new(a.id, to)).contains("has no march there to lead them"), "not without the ruler's own march")
	assert_eq(book.submit(s, CROWN, MoveOrder.new(ruler.id, to)), "")
	assert_true(book.submit(s, CROWN, MoveOrder.new(a.id, other)).contains("can only go there too"))
	assert_eq(book.submit(s, CROWN, MoveOrder.new(a.id, to)), "")
	assert_true(book.submit(s, CROWN, MoveOrder.new(b.id, to)).contains("one leads each army"))
	# the ruler's march withdrawn: the army stays too, and it is said
	book.cancel(s, CROWN, 0)
	assert_true(book.orders_for(CROWN).is_empty(), "nobody leads them any more")
	assert_true(String(book.last_dropped()[0].text).contains("no march there to lead them") if not book.last_dropped().is_empty() else false)
	# whichever comes first in the list, the resolver takes both
	var after: GameState = _resolve(s, [MoveOrder.new(a.id, to), MoveOrder.new(ruler.id, to)]).new_state
	if after.find_army(a.id) != null and RulerRules.ruler_army(after, CROWN) != null:
		assert_eq(after.find_army(a.id).location, to)
		assert_eq(RulerRules.ruler_army(after, CROWN).location, to)
	else:
		assert_true(after.find_army(a.id) == null, "it fought there")


func test_an_army_the_ruler_leads_takes_a_commander_and_frees_the_ruler() -> void:
	var s := _game()
	var a := Kit.army(s, CROWN, HOME, ["spearmen", "spearmen"])
	assert_true(MusterForecast.refusal(s, CROWN, MusterOrder.transfer(Kit.crown(s).id, a.id, [], true, 0)).is_empty())
	var after: GameState = _resolve(s, [RecruitOrder.new("banneret")]).new_state
	assert_true(after.find_army(a.id).commander != null, "a hire at home leads the units that wait there")


func test_saves_keep_the_rule_only_when_it_is_on() -> void:
	var s := _game()
	assert_eq(s.to_dict().get("led_march"), true)
	assert_true(GameState.from_dict(s.to_dict()).led_march)
	var off := _game(false)
	assert_false(off.to_dict().has("led_march"), "an older game's save is as it was")
	assert_false(GameState.from_dict(off.to_dict()).led_march)
	assert_false(OfficerRules.led_march_on(GameState.create(7, [CROWN, CLANS], {"rulers": true, "led_march": true})), "it needs hired commanders")
	assert_false(GameState.create(7, [CROWN, CLANS], {"rulers": true, "officers": true}).led_march, "off unless named")


func test_one_march_takes_the_ruler_and_the_army_from_either_card() -> void:
	var s := _game()
	var ruler := RulerRules.ruler_army(s, CROWN)
	var a := Kit.army(s, CROWN, HOME, ["spearmen", "spearmen"])
	var b := Kit.army(s, CROWN, HOME, ["spearmen"])
	var to := _next(s, HOME)
	for first in [ruler.id, a.id]:
		var c := OrdersController.new(s, CROWN)
		assert_eq(c.rider(first, to), a.id if first == ruler.id else ruler.id, "the forecast counts both before the click")
		assert_eq(c.queue_move(first, to), "")
		assert_eq(c.march_target(a.id), to)
		assert_eq(c.march_target(ruler.id), to)
		assert_eq(c.orders().size(), 2)
		assert_eq(c.marching_with(ruler.id), a.id)
		assert_true(c.cancel_warning(1).contains("march together"), c.cancel_warning(1))
		assert_eq(c.cancel(1), "")
		assert_true(c.orders().is_empty(), "and one cancel takes both back")
	# another army than the first: picked, or simply marched
	var c2 := OrdersController.new(s, CROWN)
	c2.pick_company(b.id)
	assert_eq(c2.company(), b.id)
	assert_eq(c2.queue_move(ruler.id, to), "")
	assert_eq(c2.march_target(b.id), to)
	assert_eq(c2.march_target(a.id), "")
	assert_false(c2.stack_beside(b.id, to).has(a.id), "the ruler leads one such army a turn")
	var c3 := OrdersController.new(s, CROWN)
	assert_eq(c3.queue_move(b.id, to), "")
	assert_eq(c3.march_target(ruler.id), to, "marching the second one takes the ruler with it")
	# with an army that has its own commander
	var c4 := OrdersController.new(s, CROWN)
	c4.pick_company(Kit.crown(s).id)
	assert_eq(c4.queue_move(ruler.id, to), "")
	assert_eq(c4.march_target(Kit.crown(s).id), to)
	# alone, on purpose
	var c5 := OrdersController.new(s, CROWN)
	c5.pick_company(OrdersController.ALONE)
	assert_eq(c5.rider(ruler.id, to), "")
	assert_eq(c5.queue_move(ruler.id, to), "")
	assert_eq(c5.orders().size(), 1)


func test_the_card_says_who_leads_and_offers_the_pick() -> void:
	var s := _game()
	var ruler := RulerRules.ruler_army(s, CROWN)
	var name := RulerRules.current_name(s, CROWN)
	var a := Kit.army(s, CROWN, HOME, ["spearmen", "spearmen"])
	var out := _next(s, HOME)
	var band := _band(s, out)
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, CROWN)
	map.select_army(a.id)
	assert_true(_text(map, "ArmyLeader").begins_with("Led by %s" % name), _text(map, "ArmyLeader"))
	assert_true(_text(map, "ArmyLeader").contains("2/%d" % OfficerData.COMMAND_RULER), _text(map, "ArmyLeader"))
	map.select_army(ruler.id)
	assert_true(_text(map, "ArmyLeader").begins_with("Leads the Crown's 3rd · 2/%d units" % OfficerData.COMMAND_RULER), _text(map, "ArmyLeader"))
	assert_true(_node(map, "CompanyRow") != null, "who marches along")
	var alone := _node(map, "Company_alone") as Button
	assert_true(alone != null and not alone.button_pressed)
	map.orders.pick_company(OrdersController.ALONE)
	map.select_army(ruler.id)
	assert_true(_text(map, "ArmyLeader").begins_with("Rides alone"), _text(map, "ArmyLeader"))
	map.select_army(band.id)
	assert_eq(_text(map, "ArmyLeader").get_slice(" · ", 0), "Nobody leads them: they hold")
	var march := _node(map, "MarchButton") as Button
	assert_true(march.disabled)
	assert_true(march.tooltip_text.contains("Nobody leads"), march.tooltip_text)
	assert_eq(ArmyRoster.leader_of(s, band), "nobody leads them")
	map.free()


func _node(root: Node, node_name: String) -> Node:
	var found := root.find_children(node_name, "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	return found[-1] if not found.is_empty() else null


func _text(root: Node, node_name: String) -> String:
	var l := _node(root, node_name) as Label
	return l.text if l != null else ""


func test_forecasts_do_not_count_rivals_nobody_leads() -> void:
	var s := _game()
	var out := _next(s, HOME)
	var foes := _band(s, out, 3, CLANS)
	assert_false(Forecast.arrivals(s, CROWN, HOME).has(foes))
	assert_true(Forecast.border_rivals(s, CROWN, out).is_empty())
	foes.commander = Unit.new(s.find_faction(CLANS).commander_type, CLANS)
	assert_true(Forecast.arrivals(s, CROWN, HOME).has(foes), "led, they can come")
	var off := _game(false)
	assert_true(Forecast.arrivals(off, CROWN, HOME).size() == Forecast.arrivals(off, CROWN, HOME).filter(func(x): return Forecast.may_march(off, x)).size())


func test_the_codex_has_the_rule() -> void:
	assert_true(RulesCodex.text("led_march").contains("only when somebody leads them"))
	RulesCodex.shown_led_march = true
	for row in RulesCodex.LED_MARCH_TEXT:
		assert_true(RulesCodex.text(row[0]).contains(row[2]), "%s says the rule in such a game" % row[0])
	RulesCodex.shown_led_march = false
	for row in RulesCodex.LED_MARCH_TEXT:
		assert_true(RulesCodex.text(row[0]).contains(row[1]), "%s reads as before in every other" % row[0])


func test_the_guided_games_start_with_every_army_the_guide_marches_led() -> void:
	for id in FirstGameData.SCENARIOS:
		var cfg := FirstGameSetup.config(id)
		assert_eq(cfg.get("led_march"), true)
		var s: GameState = GameScreen.starting_state(cfg)
		assert_true(s.led_march, id)
		var human := String(FirstGameData.SCENARIOS[id].human)
		for a in s.armies:
			if a.owner == human and OfficerRules.needs_leader(s, a):
				assert_true(OfficerRules.hires_at(s, human, a.location) or s.armies.any(func(x): return x.owner == human and x.location == a.location and x.commander != null),
					"%s: %s has a leader to hand" % [id, a.id])


# --- the computer --------------------------------------------------------------------------------------

func _ai(s: GameState, fid := CROWN, seed_ := 5) -> Array:
	return AIPlayer.new().plan_orders(s, fid, SeededRNG.new(seed_))


func test_the_computer_gives_a_lone_commander_the_units_beside_it() -> void:
	var s := _game()
	Kit.crown(s).units.clear()  # a commander with nobody
	var a := Kit.army(s, CROWN, HOME, ["spearmen", "spearmen", "spearmen"])
	RulerRules.ruler_army(s, CROWN).location = _next(s, HOME)
	var after := MusterRules.project(s, CROWN, _ai(s).filter(func(o): return o is MusterOrder))
	assert_false(after.armies.any(func(x): return x.owner == CROWN and OfficerRules.needs_leader(after, x)), "nobody is left unled beside a free commander")
	assert_true(a.commander == null, "planning changes nothing")


func test_the_computer_hires_for_units_that_wait() -> void:
	var s := _game()
	Kit.crown(s).commander = null
	Kit.army(s, CROWN, HOME, ["spearmen", "spearmen", "spearmen"])
	RulerRules.ruler_army(s, CROWN).location = _next(s, HOME)  # at home the ruler would lead them
	var hires := _ai(s).filter(func(o): return o is RecruitOrder and OfficerRules.kind(s.find_faction(CROWN), o.unit_type_id) != null)
	assert_eq(hires.size(), 1)


func test_the_computer_sends_a_commander_to_units_in_the_field() -> void:
	var s := _game()
	var out := _next(s, HOME)
	var band := _band(s, out, 4)
	Kit.crown(s).units.clear()
	var orders := _ai(s)
	assert_true(orders.any(func(o): return o is MoveOrder and o.to == out and s.find_army(o.army_id).commander != null), "somebody goes to lead them")
	assert_false(orders.any(func(o): return o is MoveOrder and o.army_id == band.id), "and they wait")


func test_whole_games_of_the_computer_never_order_a_march_the_rule_refuses() -> void:
	for seed_ in [3, 8]:
		var s := GameState.create(seed_, [CROWN, CLANS], {"rulers": true, "paths": true, "officers": true, "led_march": true, "independents": true, "sieges": true})
		var led := 0
		var all := 0
		var moved := 0
		for turn in 14:
			var orders := {}
			for fid in [CROWN, CLANS]:
				var ai := AIPlayer.new()
				orders[fid] = ai.plan_orders(s, fid, SeededRNG.new(seed_ * 100 + turn))
				moved += orders[fid].filter(func(o): return o is MoveOrder).size()
				var marches: Array = orders[fid].filter(func(o): return o is MoveOrder)
				var board := RulerRules.state_after_orders(s, fid, orders[fid])
				for o in marches:
					var others: Array = marches.filter(func(x): return x != o)
					assert_true(OfficerRules.march_refusal(board, board.find_army(o.army_id), o.to, others, true).is_empty(), "seed %d turn %d %s: %s" % [seed_, turn, fid, o.army_id])
			s = TurnResolver.resolve(s, orders, TurnResolver.seed_for_turn(s)).new_state
			for a in s.armies:
				if a.owner in [CROWN, CLANS] and a.ruler == null:
					all += a.units.size()
					led += 0 if OfficerRules.needs_leader(s, a) else a.units.size()
			if s.is_over() if s.has_method("is_over") else false:
				break
		assert_true(moved > 20, "seed %d: it marches (%d)" % [seed_, moved])
		assert_true(led * 2 > all, "seed %d: most of its units are led (%d of %d)" % [seed_, led, all])


func test_a_muster_says_whether_the_army_it_made_can_march() -> void:
	var s := _game()
	var home := Kit.army(s, CROWN, HOME, ["spearmen", "spearmen", "spearmen"])
	var band := _band(s, _next(s, HOME), 3)
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, CROWN)
	assert_eq(map.queue_muster(MusterOrder.transfer(band.id, "", [0])), "")
	assert_true(map.status_text.contains("Nobody leads the new army, so it holds"), map.status_text)
	assert_eq(map.queue_muster(MusterOrder.transfer(home.id, "", [0])), "")
	assert_true(map.status_text.contains("The new army can march now."), "a leader stands beside them: %s" % map.status_text)
	map.free()
