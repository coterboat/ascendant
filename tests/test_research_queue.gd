extends "res://tests/test_case.gd"
## 12-22, the owner's ask ("you should be able to queue up research in case your research spills over"): the research queue's rules.
## Research was never lost (the pool keeps what a node leaves over, test_research.gd); the queue is the list of what comes after the
## target, and the research phase that completes a node starts the next one. One pool, one node at a time, at most one node done a
## turn: the pace of a faction with a queue and one that picks every turn by hand is the same. Expected numbers come from data/paths.gd.

const CROWN := "kingdom"
const CLANS := "beasts"


func _game(seed_value: int = 7) -> GameState:
	var errors := []
	var s := GameState.with_paths(seed_value, {}, errors)
	assert_true(s != null, "a game with paths starts: %s" % ", ".join(errors))
	return s


func _resolve(s: GameState, orders: Dictionary = {}) -> Dictionary:
	var r := TurnResolver.resolve(s, orders, TurnResolver.seed_for_turn(s))
	assert_true(r.new_state != null, "the turn resolves: %s" % ", ".join(r.get("errors", [])))
	return r


func _plan(ids: Array) -> ResearchOrder:
	return ResearchOrder.for_plan(ids)


func test_the_next_queued_node_starts_the_turn_the_first_is_done_and_the_pool_carries() -> void:
	var s := _game()
	var cost := AscensionRules.node_cost("crown_drillyard")
	s.find_faction(CROWN).research_points = cost + 3 - int(PathData.RESEARCH.capital)  # this turn's gain pays it with 3 to spare
	var r := _resolve(s, {CROWN: [_plan(["crown_drillyard", "crown_arbalests", "crown_charters"])]})
	var after: GameState = r.new_state
	assert_eq(AscensionRules.researched(after, CROWN), ["crown_drillyard"], "one node a turn, as before")
	assert_eq(AscensionRules.research_target(after, CROWN), "crown_arbalests", "the next in the queue is the target the same turn")
	assert_eq(AscensionRules.research_queue(after, CROWN), ["crown_charters"])
	assert_eq(AscensionRules.research_points(after, CROWN), 3, "what the node left over is saving toward the next")


func test_a_queue_keeps_the_pace_of_picking_by_hand_every_turn() -> void:
	var queued := _game()
	var by_hand := _game()
	var ids := ["crown_drillyard", "crown_charters", "crown_arbalests"]
	var r := _resolve(queued, {CROWN: [_plan(ids)]})
	var h := _resolve(by_hand, {CROWN: [ResearchOrder.new(ids[0])]})
	for turn in 12:
		var hs: GameState = h.new_state
		var orders := {}
		if AscensionRules.research_target(hs, CROWN).is_empty():
			for nid in ids:
				if not AscensionRules.has_node(hs, CROWN, nid):
					orders = {CROWN: [ResearchOrder.new(nid)]}
					break
		r = _resolve(r.new_state)
		h = _resolve(hs, orders)
	assert_eq(AscensionRules.researched(r.new_state, CROWN), ids, "the queue researched all three, in order")
	var a: Faction = r.new_state.find_faction(CROWN)
	var b: Faction = h.new_state.find_faction(CROWN)
	assert_eq(a.researched, b.researched, "each node done on the same turn as a player who picks the moment one is done")
	assert_eq(a.research_points, b.research_points, "and the same pool: the queue gives no research")
	assert_eq(r.new_state.find_faction(CLANS).research_points, h.new_state.find_faction(CLANS).research_points, "the rival's research is untouched")


func test_a_node_may_wait_behind_its_own_prerequisite_but_not_ahead_of_it() -> void:
	var s := _game()
	assert_eq(AscensionRules.check_queue(s, CROWN, "crown_drillyard", ["crown_arbalests"]), {}, "Arbalests behind Drillyard")
	var bad := AscensionRules.check_queue(s, CROWN, "crown_charters", ["crown_arbalests", "crown_drillyard"])
	assert_eq(String(bad.code), "queue_needs_prerequisite")
	assert_true(String(bad.reason).begins_with("Arbalests can't wait there in your research queue"), String(bad.reason))
	assert_true(String(bad.reason).contains("Drillyard"), "it names what is missing: %s" % String(bad.reason))
	assert_eq(String(AscensionRules.check_queue(s, CROWN, "crown_drillyard", ["crown_charters", "crown_charters"]).code), "queued_twice")
	assert_eq(String(AscensionRules.check_queue(s, CROWN, "crown_drillyard", ["crown_drillyard"]).code), "queued_twice")
	assert_eq(String(AscensionRules.check_queue(s, CROWN, "crown_drillyard", ["beasts_boar_hide"]).code), "queue_foreign_node")
	# an Oath behind the two ordinary nodes it needs, its transformation behind it; nothing of the other side behind the Oath
	var road := ["crown_charters", "crown_oath_forge", "crown_living_iron"]
	assert_eq(AscensionRules.check_queue(s, CROWN, "crown_drillyard", road), {})
	var closed := AscensionRules.check_queue(s, CROWN, "crown_drillyard", ["crown_charters", "crown_oath_forge", "crown_oath_dawn"])
	assert_eq(String(closed.code), "queue_closed")
	assert_true(String(closed.reason).contains("the Oath ahead of it in the queue closes it"), String(closed.reason))
	assert_eq(String(AscensionRules.check_queue(s, CROWN, "crown_drillyard", ["crown_oath_forge"]).code), "queue_needs_two")
	assert_eq(s.find_faction(CROWN).researched, [], "checking a queue changes nothing")


func test_a_bad_queue_rejects_the_order_with_the_reason() -> void:
	var s := _game()
	var r := _resolve(s, {CROWN: [_plan(["crown_charters", "crown_arbalests"])]})
	var rejected: Array = r.events.filter(func(e): return e.type == "order_rejected")
	assert_eq(rejected.size(), 1)
	assert_eq(String(rejected[0].cause), "queue_needs_prerequisite")
	assert_eq(AscensionRules.research_target(r.new_state, CROWN), "", "a rejected plan sets nothing")
	var book := OrderBook.new()
	assert_true(book.submit(s, CROWN, _plan(["crown_charters", "crown_arbalests"])).begins_with("Arbalests can't wait there"))
	assert_eq(book.orders_for(CROWN).size(), 0)


func test_an_oath_in_the_queue_starts_its_transformation_and_the_queue_goes_on_after() -> void:
	var s := _game()
	var f := s.find_faction(CROWN)
	f.research_points = 200
	var ids := ["crown_drillyard", "crown_charters", "crown_oath_forge", "crown_stables"]
	var r := _resolve(s, {CROWN: [_plan(ids)]})
	r = _resolve(r.new_state)
	r = _resolve(r.new_state)
	var after: GameState = r.new_state
	assert_eq(AscensionRules.researched(after, CROWN), ["crown_drillyard", "crown_charters", "crown_oath_forge"])
	assert_eq(AscensionRules.research_target(after, CROWN), "crown_living_iron", "the Oath's transformation comes first, as it always did")
	assert_eq(AscensionRules.research_queue(after, CROWN), ["crown_stables"], "the rest of the queue waits behind it")
	r = _resolve(after)
	assert_eq(AscensionRules.research_target(r.new_state, CROWN), "crown_stables")
	assert_eq(AscensionRules.research_queue(r.new_state, CROWN), [])
	r = _resolve(r.new_state)
	assert_eq(AscensionRules.research_target(r.new_state, CROWN), "", "an empty queue leaves the target empty, as before")


func test_a_plain_order_changes_the_target_and_keeps_the_queue() -> void:
	var s := _game()
	var r := _resolve(s, {CROWN: [_plan(["crown_drillyard", "crown_arbalests", "crown_charters"])]})
	r = _resolve(r.new_state, {CROWN: [ResearchOrder.new("crown_charters")]})
	# two turns of the capital's research pay for Market Charters, so it is done this turn
	assert_eq(AscensionRules.researched(r.new_state, CROWN), ["crown_charters"], "the plain order's node was the target")
	assert_eq(AscensionRules.research_queue(r.new_state, CROWN), ["crown_arbalests"], "the new target left the queue; the rest stays")
	assert_eq(AscensionRules.research_target(r.new_state, CROWN), "", "Arbalests still needs Drillyard, so it waits and nothing starts")
	# with the target done first, the queue skips what can't be researched yet and keeps it
	var t := _game()
	t.find_faction(CROWN).research_queue = ["crown_arbalests", "crown_charters"]
	assert_eq(AscensionRules.advance_queue(t, CROWN), "crown_charters", "Arbalests still needs Drillyard, so Market Charters starts")
	assert_eq(AscensionRules.research_queue(t, CROWN), ["crown_arbalests"])


func test_orders_and_saves_hold_the_queue_and_old_saves_load_with_none() -> void:
	var o := _plan(["crown_drillyard", "crown_arbalests"])
	assert_eq(o.to_dict(), {"type": "research", "node": "crown_drillyard", "then": ["crown_arbalests"]})
	var back = OrderBook.order_from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	assert_true(back is ResearchOrder and back.sets_queue)
	assert_eq(back.queue, ["crown_arbalests"])
	assert_false(OrderBook.order_from_dict({"type": "research", "node": "crown_drillyard"}).sets_queue, "an order from before the queue sets none")
	assert_eq(ResearchOrder.new("crown_drillyard").to_dict(), {"type": "research", "node": "crown_drillyard"}, "and saves as it always did")
	var s := _game()
	assert_false(s.to_dict().factions[0].has("research_queue"), "a game with nothing queued saves as before")
	var r := _resolve(s, {CROWN: [o]})
	var saved: Dictionary = JSON.parse_string(JSON.stringify(r.new_state.to_dict()))
	var errors := []
	var loaded := GameState.from_dict(saved, errors)
	assert_true(loaded != null, ", ".join(errors))
	assert_eq(AscensionRules.research_queue(loaded, CROWN), ["crown_arbalests"])
	for fd in saved.factions:
		fd.erase("research_queue")
	var old := GameState.from_dict(saved, errors)
	assert_true(old != null, ", ".join(errors))
	assert_eq(AscensionRules.research_queue(old, CROWN), [], "a save from before the queue loads with an empty one")
	saved.factions[0]["research_queue"] = ["beasts_boar_hide"] if String(saved.factions[0].id) == CROWN else ["crown_drillyard"]
	var bad := []
	assert_eq(GameState.from_dict(saved, bad), null, "a queue with another faction's node does not load")
	assert_true(", ".join(bad).contains("research queue"), ", ".join(bad))


func test_the_queue_is_private_under_fog() -> void:
	var errors := []
	var s := GameState.create(7, [CROWN, CLANS], {"rulers": true, "paths": true, "fog": true}, {}, errors)
	assert_true(s != null, ", ".join(errors))
	var session := GameSession.new(s, [CROWN, CLANS], 7)
	assert_eq(session.queue_research_plan(["crown_drillyard", "crown_arbalests"]), "")
	session.end_turn()
	if session.phase() == GameSession.Phase.HANDOFF:
		session.acknowledge_handoff()
	session.end_turn()
	if session.phase() == GameSession.Phase.HANDOFF:
		session.acknowledge_handoff()
	assert_eq(AscensionRules.research_queue(session.state_for(CROWN), CROWN), ["crown_arbalests"], "your own view holds your queue")
	assert_eq(AscensionRules.research_queue(session.state_for(CLANS), CROWN), [], "a rival's view holds none of it")
	assert_eq(AscensionRules.research_target(session.state_for(CLANS), CROWN), "")
	for e in session.turn_report_for(CLANS).get("events", []):
		assert_false(String(e.get("text", "")).contains("Arbalests"), "no event names what is queued: %s" % String(e.get("text", "")))


func test_the_session_builds_the_plan_one_click_at_a_time() -> void:
	var s := _game()
	var session := GameSession.new(s, [CROWN, CLANS], 7)
	assert_eq(session.research_plan(), [])
	assert_eq(session.enqueue_research("crown_drillyard"), "", "the first pick is the target")
	assert_eq(session.enqueue_research("crown_arbalests"), "", "behind its prerequisite")
	assert_eq(session.enqueue_research("crown_charters"), "")
	assert_eq(session.research_plan(), ["crown_drillyard", "crown_arbalests", "crown_charters"])
	assert_eq(session.current_orders().size(), 1, "still one research order a turn")
	assert_true(session.enqueue_research("crown_arbalests").contains("already in your research queue"))
	assert_true(session.enqueue_research("crown_oath_dawn").is_empty(), "an Oath behind two ordinary nodes")
	assert_true(session.enqueue_research("crown_oath_forge").contains("closes it"), "not both Oaths")
	assert_eq(session.queue_research_plan(["crown_charters", "crown_drillyard", "crown_arbalests"]), "", "reordered")
	assert_eq(session.research_plan(), ["crown_charters", "crown_drillyard", "crown_arbalests"])
	assert_eq(String(session.current_order_texts()[0]).begins_with("Research Market Charters"), true)
	assert_eq(OrderBook.new().short_text(s, CROWN, ResearchOrder.for_plan(["crown_drillyard", "crown_arbalests"])), "Research Drillyard, then Arbalests")
	assert_true(session.queue_research_plan([]).contains("at least one"))


func test_the_plan_forecast_equals_the_turn_each_node_is_done() -> void:
	var s := _game()
	var ids := ["crown_drillyard", "crown_arbalests", "crown_charters"]
	var order := _plan(ids)
	var fc := Forecast.research_plan(s, CROWN, [order])
	assert_eq(fc.map(func(row): return row.node), ids)
	assert_eq(int(fc[0].done_turn), int(Forecast.research(s, CROWN, [order]).done_turn), "the first agrees with the research forecast")
	var r := _resolve(s, {CROWN: [order]})
	for turn in 20:
		r = _resolve(r.new_state)
	for row in fc:
		assert_eq(AscensionRules.researched_turn(r.new_state, CROWN, String(row.node)), int(row.done_turn), "%s is done on the turn forecast" % String(row.name))
		assert_eq(int(row.eta), int(row.done_turn) - s.current_turn)


# --- the panel, the chip and a game played through the screen ---------------------------------------------------

const GAME_SCENE := "res://ui/game_screen.tscn"


func _screen() -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.start_game({"players": [CROWN, CLANS], "seed": 21, "paths": true})
	return game


func test_the_panel_queues_reorders_and_removes_and_the_chip_says_then() -> void:
	var game := _screen()
	var hud := game.research_hud
	hud.open_panel()
	var panel := hud.panel
	assert_true(panel.queue_buttons.is_empty(), "nothing is being researched yet: Research this is the only button")
	panel.buttons["crown_drillyard"].pressed.emit()
	assert_true(panel.queue_buttons.has("crown_charters"), "now every open node offers Queue")
	assert_true(panel.queue_buttons.has("crown_arbalests"), "and Arbalests, which may wait behind Drillyard")
	assert_false(panel.queue_buttons.has("crown_stables"), "Remount Stables needs Market Charters, which is not ahead of it")
	assert_false(panel.queue_buttons.has("crown_drillyard"), "the target has no Queue")
	panel.queue_buttons["crown_arbalests"].pressed.emit()
	panel.queue_buttons["crown_charters"].pressed.emit()
	assert_eq(game.session.research_plan(), ["crown_drillyard", "crown_arbalests", "crown_charters"])
	assert_eq(panel.queue_buttons["crown_charters"].text, "In queue: 2nd")
	assert_true(panel.queue_buttons["crown_charters"].disabled)
	assert_eq(panel.queue_rows.keys(), ["crown_arbalests", "crown_charters"])
	var fc := Forecast.research_plan(game.map.state, CROWN, game.session.current_orders())
	assert_eq((panel.queue_rows["crown_arbalests"].get_node("Text") as Label).text, "1. Arbalests · turn %d" % int(fc[1].done_turn))
	assert_true(hud.chip.text.ends_with(" · then: Arbalests"), hud.chip.text)
	assert_true(hud.chip.tooltip_text.contains("Arbalests, Market Charters"), hud.chip.tooltip_text)
	# Later on the first row swaps the two; Sooner on Arbalests is then refused in words, because it would pass its prerequisite
	(panel.queue_rows["crown_arbalests"].get_node("Later") as Button).pressed.emit()
	assert_eq(game.session.research_plan(), ["crown_drillyard", "crown_charters", "crown_arbalests"])
	(panel.queue_rows["crown_charters"].get_node("Sooner") as Button).pressed.emit()
	assert_eq(game.session.research_plan(), ["crown_charters", "crown_drillyard", "crown_arbalests"], "Sooner on the first row makes it the target")
	var up := panel.queue_rows["crown_arbalests"].get_node("Sooner") as Button
	assert_true(up.disabled, "Arbalests can't go ahead of Drillyard")
	assert_true(up.tooltip_text.contains("Drillyard"), up.tooltip_text)
	assert_true((panel.queue_rows["crown_arbalests"].get_node("Later") as Button).disabled, "the last row has no Later")
	assert_true((panel.queue_rows["crown_drillyard"].get_node("Remove") as Button).disabled, "Drillyard can't leave while Arbalests waits behind it")
	(panel.queue_rows["crown_arbalests"].get_node("Remove") as Button).pressed.emit()
	assert_eq(game.session.research_plan(), ["crown_charters", "crown_drillyard"])
	assert_true(panel.status_label.text.begins_with("Research queue set: Market Charters, then Drillyard."), panel.status_label.text)
	game.free()


func test_removing_a_prerequisite_is_refused_while_its_dependent_waits() -> void:
	var s := _game()
	var plan := ["crown_drillyard", "crown_charters", "crown_arbalests"]
	var rows := PathView.queue_rows(s, CROWN, [ResearchOrder.for_plan(plan)])
	assert_eq(rows.size(), 2)
	var sooner: Dictionary = rows[0].actions[0]
	assert_eq(sooner.plan, ["crown_charters", "crown_drillyard", "crown_arbalests"])
	var arb_up: Dictionary = rows[1].actions[0]
	assert_eq(arb_up.plan, ["crown_drillyard", "crown_arbalests", "crown_charters"])
	var s2 := _game()
	var rows2 := PathView.queue_rows(s2, CROWN, [ResearchOrder.for_plan(["crown_charters", "crown_drillyard", "crown_arbalests"])])
	var remove_drill: Dictionary = rows2[0].actions[2]
	assert_eq(remove_drill.plan, [], "Drillyard can't leave while Arbalests waits behind it")
	assert_true(String(remove_drill.tooltip).contains("Arbalests can't wait there"), String(remove_drill.tooltip))


func test_research_this_with_a_queue_puts_the_node_first_and_keeps_the_rest() -> void:
	var game := _screen()
	var hud := game.research_hud
	assert_eq(hud.queue("crown_drillyard"), "")
	assert_eq(hud.queue("crown_charters"), "", "with nothing queued, Research this replaces the target, as it always did")
	assert_eq(game.session.research_plan(), ["crown_charters"])
	assert_eq(hud.queue_plan(["crown_charters", "crown_stables", "crown_drillyard"]), "")
	assert_eq(hud.queue("crown_drillyard"), "")
	assert_eq(game.session.research_plan(), ["crown_drillyard", "crown_charters", "crown_stables"], "the node comes first; the rest waits in order")
	assert_true(hud.queue_plan(["crown_arbalests", "crown_drillyard"]).contains("Arbalests needs Drillyard first"), "a refused plan says why")
	game.end_turn()
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	game.end_turn()
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	assert_eq(AscensionRules.research_target(game.session.state(), CROWN), "crown_drillyard")
	assert_eq(AscensionRules.research_queue(game.session.state(), CROWN), ["crown_charters", "crown_stables"], "the queue is in the game after the turn")
	assert_true(game.research_hud.chip.text.contains("then: Market Charters"), game.research_hud.chip.text)
	var save := SaveGame.make(game.session, {}, "manual", "test", 0)
	var again := load(GAME_SCENE).instantiate() as GameScreen
	assert_eq(again.load_game(JSON.parse_string(JSON.stringify(save))), "")
	assert_eq(AscensionRules.research_queue(again.session.state(), CROWN), ["crown_charters", "crown_stables"], "a saved game holds the queue")
	game.free()
	again.free()


func test_the_chip_with_the_longest_then_still_fits_the_top_bar() -> void:
	var top := preload("res://tests/test_table_hud.gd").new()
	for pair in [[CROWN, CLANS], [CLANS, CROWN], ["candlewake", CLANS]]:
		var fid := String(pair[0])
		var game := load(GAME_SCENE).instantiate() as GameScreen
		game.start_game({"players": pair, "seed": 21, "paths": true, "magic": true})
		var names := AscensionRules.node_ids(fid).filter(func(nid): return AscensionRules.is_ordinary(nid) and (AscensionRules.node_data(nid).requires as Array).is_empty())
		var longest_oath := ""
		for side in AscensionRules.branches_for(fid):
			var oath := String(AscensionRules.branch_data(side).oath)
			if AscensionRules.node_name(oath).length() > AscensionRules.node_name(longest_oath).length() or longest_oath.is_empty():
				longest_oath = oath
		assert_eq(game.research_hud.queue_plan([names[1], names[0], longest_oath]), "")
		game.session._state.find_faction(fid).researched.append({"node": names[1], "turn": 0})  # so the Oath is next
		game.session._fog_cache = {}
		game.map.state = game.session.state_for(fid)
		assert_eq(game.research_hud.queue_plan([names[0], longest_oath]), "")
		game._update_hud()
		assert_true(game.research_hud.chip.text.ends_with("then: %s" % AscensionRules.node_name(longest_oath)), game.research_hud.chip.text)
		top._assert_fits(game.map, "%s with '%s'" % [fid, game.research_hud.chip.text.replace("\n", " / ")])
		game.free()
	for f in top.get_failures():
		fail(f)
