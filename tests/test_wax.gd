extends "res://tests/test_case.gd"
## 12-31 (docs/design-notes/candlewake-economy-1230.md): the wax economy (WaxData, WaxRules, WaxOrder), a harvest design off unless picked. The
## Candlewake live by wax: half pay from the land, the rest the dead they carry home; pillars, snuffers, the Great Candle, the sleepers of Deep Wake
## and the elites that lift the horde. Without it nothing is saved and nothing changes.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const WAX := "procession_wax"


func _game(harvest: String = WAX, flags: Dictionary = {"rulers": true, "magic": true}) -> GameState:
	var errors := []
	var f := flags.duplicate()
	f["harvest"] = harvest
	var s := GameState.create(23, [CROWN, WAKE], f, {WAKE: "ninth_chandlers_vigil"}, errors)
	assert_eq(errors, [], "the game builds")
	return s


func _row() -> Dictionary:
	return WaxData.row("wax")


func _army(s: GameState, owner: String, at: String, types: Array) -> Army:
	var f := s.find_faction(owner)
	var a := Army.new()
	a.id = s.new_army_id(owner)
	a.owner = owner
	a.location = at
	for type_id in types:
		var ut := TurnResolver.recruitable_type(f, String(type_id))
		if ut.is_commander:
			a.commander = Unit.new(ut, owner)
		else:
			a.units.append(Unit.new(ut, owner))
	if WickRules.carries_flame(a):
		a.flame = 2
	s.armies.append(a)
	return a


func _turn(s: GameState, orders: Dictionary = {}) -> Dictionary:
	var r := TurnResolver.resolve(s, orders, 5, StubBattleResolver.new())
	assert_true(r.new_state != null, "the turn resolves: %s" % [r.get("errors", [])])
	var errors := []
	assert_true(r.new_state.validate(errors), "the state after the turn validates: %s" % [errors])
	return r


func _of(r: Dictionary, type: String) -> Array:
	return r.events.filter(func(e): return String(e.type) == type)


## A neutral open field next to nobody's capital.
func _field(s: GameState) -> String:
	for p in s.provinces:
		if p.owner.is_empty() and not p.has_fort and not p.neighbors.any(func(n): return s.find_province(n).is_capital):
			return p.id
	return ""


func _pile(s: GameState, pid: String, n: int) -> void:
	s.dead[pid] = {"count": n, "until": MarkRules.end_clock(s) + 4}


func _own(s: GameState, pid: String, fid: String, wake_turns: int = -1) -> Province:
	var p := s.find_province(pid)
	p.owner = fid
	s.armies = s.armies.filter(func(a): return a.location != pid or a.owner == fid)
	if wake_turns >= 0:
		s.marks[pid] = {"mark": {"faction": fid, "since_turn": MarkRules.end_clock(s) - wake_turns}}
	return p


func _caster_army(s: GameState) -> Army:
	for a in s.armies:
		if a.owner == WAKE and WaxRules.can_raise(s, a):
			return a
	return null


func test_without_the_design_nothing_changes_and_nothing_is_saved() -> void:
	for design in ["", "procession"]:
		var s := _game(design)
		assert_false(WaxRules.on(s))
		var text := JSON.stringify(_turn(s).new_state.to_dict())
		for key in ["\"candle\"", "\"bodies\"", "\"hauling\"", "\"pillar\""]:
			assert_false(text.contains(key), "%s is not saved under '%s'" % [key, design])
		assert_eq(WaxRules.income_parts(s, s.provinces[0], 10), [])
		assert_eq(String(WaxRules.check(s, WAKE, WaxOrder.new(WaxOrder.CARRY, "x")).code), "no_wax")


func test_the_roster_is_this_rules_and_the_horde_is_trash() -> void:
	var s := _game()
	var f := s.find_faction(WAKE)
	for id in _row().units:
		var ut := TurnResolver.recruitable_type(f, id)
		for stat in _row().units[id]:
			assert_eq(int(ut.get(stat)), int(_row().units[id][stat]), "%s %s" % [id, stat])
	for a in s.armies:
		for u in a.units:
			if u.owner == WAKE:
				assert_true(u.current_hp <= RulerRules.unit_max_hp(s, u))
	assert_eq(String(TurnResolver.check_recruit(s, WAKE, RecruitOrder.new("wickwardens"), 500).get("reason", "")).is_empty(), false, "the horde is never bought")


func test_land_pays_half_and_the_capital_in_full() -> void:
	var s := _game()
	var plain := _game("procession")
	var home := s.find_faction(WAKE).capital
	assert_eq(int(Breakdown.province_income(s, home).total), int(Breakdown.province_income(plain, home).total) - MarkRules.stage_gold(plain, WAKE, MarkRules.stage_now(plain, home)),
		"the capital pays in full, and the Wake there costs nothing")
	var pid := _field(s)
	for g in [s, plain]:
		_own(g, pid, WAKE)
	var whole := int(Breakdown.province_income(plain, pid).total)
	assert_eq(int(Breakdown.province_income(s, pid).total), ceili(whole * int(_row().land) / 100.0))
	_own(s, pid, CROWN)
	_own(plain, pid, CROWN)
	assert_eq(int(Breakdown.province_income(s, pid).total), int(Breakdown.province_income(plain, pid).total), "nobody else is touched")


func test_an_army_told_to_carry_loads_and_melts_them_down_at_home() -> void:
	var s := _game()
	var pid := _field(s)
	var a := _army(s, WAKE, pid, ["wickwardens", "wickwardens", "gleaners"])
	_pile(s, pid, 10)
	var r := _turn(s, {WAKE: [WaxOrder.new(WaxOrder.CARRY, a.id)]})
	var b: Army = r.new_state.find_army(a.id)
	assert_true(b.hauling)
	assert_eq(b.bodies, 3 * int(_row().load), "so many for each fighter")
	assert_eq(DeadRules.count_at(r.new_state, pid), 10 - b.bodies)
	assert_true(_of(r, "harvest").is_empty(), "it raises none")
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(r.new_state.to_dict())))
	assert_eq(back.find_army(a.id).bodies, b.bodies)
	assert_true(back.find_army(a.id).hauling)
	var s2: GameState = r.new_state
	var carried := b.bodies
	b.location = s2.find_faction(WAKE).capital
	var r2 := _turn(s2)
	assert_eq(int(_of(r2, "wax_melted")[0].numbers.wax), carried * int(_row().body))
	assert_eq(r2.new_state.find_army(a.id).bodies, 0)
	var r3 := _turn(r2.new_state, {WAKE: [WaxOrder.new(WaxOrder.RAISE, a.id)]})
	assert_false(r3.new_state.find_army(a.id).hauling, "and it can be told to raise again")


func test_a_beaten_army_drops_its_load() -> void:
	var s := _game()
	var a := _army(s, WAKE, _field(s), ["wickwardens"])
	a.bodies = 2
	assert_eq(WaxRules.dropped(s, {WAKE: [a]}, [a.id]), 2)
	assert_eq(WaxRules.dropped(s, {WAKE: [a]}, []), 0)
	var pid := a.location
	_army(s, CROWN, pid, ["knights", "knights", "knights", "knights"])
	var r := _turn(s)
	assert_true(r.new_state.find_army(a.id) == null, "beaten")
	assert_true(int(_of(r, "dead_lie")[0].numbers.total) >= 2, "its load lies there: %s" % [_of(r, "dead_lie")])


func test_a_pillar_takes_wax_and_a_caster_who_stays() -> void:
	var s := _game()
	var a := _caster_army(s)
	assert_true(a != null, "they begin with a caster")
	var pid := _field(s)
	_own(s, pid, WAKE, 0)
	a.location = pid
	var f := s.find_faction(WAKE)
	f.gold = int(_row().pillar.cost) - 1
	assert_eq(String(WaxRules.check(s, WAKE, WaxOrder.new(WaxOrder.PILLAR, a.id)).code), "not_enough_gold")
	f.gold = 100
	var order := WaxOrder.new(WaxOrder.PILLAR, a.id)
	assert_eq(WaxRules.check(s, WAKE, order), {})
	assert_true(MagicRules.pinned_armies(s, WAKE, [order]).has(a.id), "the caster stays")
	var r := _turn(s, {WAKE: [order]})
	assert_eq(int(r.new_state.find_province(pid).pillar.left), int(_row().pillar.turns) - 1)
	assert_false(WaxRules.melts_at(r.new_state, WAKE, pid))
	var before := int(r.new_state.marks[pid].mark.since_turn)
	var r2 := _turn(r.new_state)
	assert_eq(_of(r2, "pillar_stands").size(), 1)
	assert_true(WaxRules.standing(r2.new_state.find_province(pid)) and WaxRules.melts_at(r2.new_state, WAKE, pid))
	assert_eq(int(r2.new_state.marks[pid].mark.since_turn), before - int(_row().pillar.deepens), "the Wake runs deeper")
	var n: String = s.find_province(pid).neighbors[0]
	assert_true(WaxRules.head_start(r2.new_state, WAKE, n) >= 1, "land taken beside it starts on the Wake-Line")
	assert_eq(String(WaxRules.pillar_site_refusal(_owned_copy(r2.new_state, n), WAKE, n).code), "too_close")


func _owned_copy(s: GameState, pid: String) -> GameState:
	var c := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	c.find_province(pid).owner = WAKE
	return c


func test_a_pillar_sinks_when_the_caster_leaves_and_is_sold_when_the_land_is_taken() -> void:
	var s := _game()
	var a := _caster_army(s)
	var pid := _field(s)
	_own(s, pid, WAKE, 0)
	a.location = pid
	s.find_faction(WAKE).gold = 100
	var s2: GameState = _turn(s, {WAKE: [WaxOrder.new(WaxOrder.PILLAR, a.id)]}).new_state
	s2.find_army(a.id).location = s2.find_faction(WAKE).capital
	var r := _turn(s2)
	assert_eq(String(_of(r, "pillar_broken")[0].numbers.why), "left")
	assert_eq(r.new_state.find_province(pid).pillar, {})
	var s3 := _game()
	_own(s3, pid, WAKE, 9).pillar = {"by": WAKE, "left": 0}
	_army(s3, CROWN, pid, ["spearmen", "spearmen"])
	var r3 := _turn(s3)
	assert_eq(r3.new_state.find_province(pid).owner, CROWN, "taken")
	assert_eq(int(_of(r3, "pillar_broken")[0].numbers.loot), int(_row().pillar.loot))


## 1 Jan: land goes after the wake phase too. The Candlewake put out left a pillar on land nobody held, and that board would not load.
func test_no_pillar_outlives_the_candlewake_put_out() -> void:
	var errors := []
	var s := GameState.create(23, [CROWN, WAKE, "beasts"], {"rulers": true, "magic": true, "harvest": WAX}, {}, errors, "noonfork")
	assert_eq(errors, [], "a game of three builds")
	var pid := _field(s)
	_own(s, pid, WAKE, 9).pillar = {"by": WAKE, "left": 0}
	var home := s.find_faction(WAKE).capital
	for a in s.armies:
		if a.owner == WAKE:
			a.location = pid
	_own(s, home, CROWN)
	s.marks.erase(home)
	_army(s, CROWN, home, ["spearmen"])
	var r := _turn(s)
	assert_eq(_of(r, "faction_out").size(), 1, "they are out")
	assert_eq(r.new_state.find_province(pid).owner, "")
	assert_eq(r.new_state.find_province(pid).pillar, {})
	var broken := _of(r, "pillar_broken")
	assert_eq(broken.size(), 1)
	assert_true(String(broken[0].text).ends_with("is broken."), String(broken[0].text))
	assert_true(GameState.from_dict(JSON.parse_string(JSON.stringify(r.new_state.to_dict()))) != null, "the board loads")


func test_a_rival_snuffs_the_wake_beside_its_land() -> void:
	var s := _game()
	var pid := _field(s)
	_own(s, pid, WAKE, 9)
	var near: String = s.find_province(pid).neighbors[0]
	var order := WaxOrder.new(WaxOrder.SNUFF, "", pid)
	s.find_faction(CROWN).gold = 100
	assert_eq(String(WaxRules.check(s, CROWN, order).code), "not_beside")
	_own(s, near, CROWN)
	assert_eq(WaxRules.check(s, CROWN, order), {})
	assert_eq(String(WaxRules.check(s, CROWN, WaxOrder.new(WaxOrder.SNUFF, "", pid), [order]).code), "one_a_turn")
	var since := int(s.marks[pid].mark.since_turn)
	var r := _turn(s, {CROWN: [order]})
	assert_eq(int(r.new_state.marks[pid].mark.since_turn), since + int(_row().snuff.back))
	assert_eq(_of(r, "wake_snuffed").size(), 1)


func test_the_candle_is_what_is_left_unspent_and_goes_out_with_the_capital() -> void:
	var s := _game()
	for i in 4:
		var want := 0 if i == 0 else int(_row().candle[i - 1])
		assert_eq(WaxRules.stage_of(s, want), i)
	s.find_faction(WAKE).gold = int(_row().candle[2])
	var r := _turn(s)
	assert_eq(r.new_state.candle, 3)
	assert_eq(_of(r, "candle_stage").size(), 1)
	assert_true(WaxRules.earns_rite(r.new_state, WAKE))
	var lit: GameState = r.new_state
	assert_eq(GameState.from_dict(JSON.parse_string(JSON.stringify(lit.to_dict()))).candle, 3)
	var home := lit.find_faction(WAKE).capital
	var after := GameState.from_dict(JSON.parse_string(JSON.stringify(lit.to_dict())))
	after.find_province(home).owner = CROWN
	var events := []
	WaxRules.wake_step(after, events, lit, {})
	assert_eq(after.find_faction(WAKE).gold, 0)
	WaxRules.candle_step(after, events)
	assert_eq(after.candle, 0)


func test_the_dead_of_deep_wake_rise_and_sink_back() -> void:
	var s := _game()
	var pid := _field(s)
	var p := _own(s, pid, WAKE, 9)
	assert_eq(WaxRules.sleepers(s, p), int(_row().risen))
	s.candle = 2
	assert_eq(WaxRules.sleepers(s, p), int(_row().risen) + 1)
	s.candle = 0
	_army(s, CROWN, pid, ["spearmen"])
	var r := _turn(s)
	assert_eq(_of(r, "battle").size() + _of(r, "border_battle").size(), 1, "the sleepers fight")
	assert_true(r.new_state.armies.all(func(a): return a.owner != WAKE or a.location != pid), "and nothing of them stays on the map")


func _fight(s: GameState, wake: Array, crown: Array, seed_: int) -> Dictionary:
	var pid := _field(s)
	var a := _army(s, WAKE, pid, wake)
	var b := _army(s, CROWN, pid, crown)
	return AutoBattleResolver.resolve([a], [b], s.find_province(pid), SeededRNG.new(seed_), s)


func test_the_elites_lift_the_horde_and_it_breaks_without_them() -> void:
	var horde := []
	for i in 8:
		horde.append("wickwardens")
	var s := _game()
	var side := {"faction": WAKE, "fighters": []}
	for id in ["hundred_wick", "guttering_bear", "wickwardens"]:
		var ut := TurnResolver.recruitable_type(s.find_faction(WAKE), id)
		side.fighters.append({"type": ut, "alive": true, "cmd": false})
	AutoBattleResolver._set_lift(side, s)
	assert_eq(side.lift, {"attack": {"lift_hundred_wick": 3}, "defense": {"lift_guttering_bear": 3}, "morale": {}})
	assert_true(int(side.fighters[2].horde) == int(_row().command) and not side.fighters[0].has("horde"), "only the horde is lifted")
	side.fighters[0].alive = false
	AutoBattleResolver._lift(side)
	assert_eq(side.lift.attack, {}, "a fallen elite lifts nobody")
	side.fighters[1].alive = false
	AutoBattleResolver._lift(side)
	assert_eq(side.lift.morale, {"unlit": -int(_row().unlit)}, "and when the last is gone the horde loses heart")
	var foes := ["spearmen", "spearmen", "spearmen", "spearmen", "spearmen", "spearmen"]
	var alone := 0
	var led := 0
	for i in 12:
		if String(_fight(_game(), horde, foes, 100 + i).report.winner) == WAKE:
			alone += 1
		if String(_fight(_game(), horde + ["hundred_wick", "guttering_bear"], foes, 100 + i).report.winner) == WAKE:
			led += 1
	assert_true(led >= alone + 4, "worthless alone, terrifying led: %d and %d of 12" % [alone, led])


func test_fog_hides_the_wax_and_shows_the_candle_and_the_pillars() -> void:
	var s := _game(WAX, {"rulers": true, "magic": true, "fog": true})
	var pid := _field(s)
	_own(s, pid, WAKE, 9).pillar = {"by": WAKE, "left": 0}
	var a := _army(s, WAKE, pid, ["wickwardens"])
	a.bodies = 2
	a.hauling = true
	s.candle = 2
	s.find_faction(WAKE).gold = 160
	var view := FogRules.view_state(s, CROWN)
	assert_eq(view.candle, 2)
	assert_true(WaxRules.standing(view.find_province(pid)))
	assert_true(view.find_faction(WAKE).gold != 160, "how much wax is theirs alone")
	assert_false(view.armies.any(func(b): return b.owner == WAKE and b.hauling))


func test_orders_are_saved_and_read_back_and_every_word_is_there() -> void:
	var s := _game()
	var a := _caster_army(s)
	for o in [WaxOrder.new(WaxOrder.CARRY, a.id), WaxOrder.new(WaxOrder.PILLAR, a.id), WaxOrder.new(WaxOrder.SNUFF, "", s.find_faction(WAKE).capital)]:
		var back = OrderBook.order_from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
		assert_eq(back.to_dict(), o.to_dict())
		assert_true(WaxRules.order_text(s, o).length() > 40 and not OrderBook.short_text(s, WAKE, o).is_empty())
	var page := WaxRules.codex_text(WAX)
	assert_true(page.contains("Hundred-Wick +3 attack") and not page.contains("%"+"d"), page)
	assert_eq(WaxRules.codex_text("procession"), "")
	RulesCodex.shown_harvest = "procession"
	assert_false(RulesCodex.shown_for(WaxRules.CODEX, [WAKE]))
	RulesCodex.shown_harvest = WAX
	assert_true(RulesCodex.shown_for(WaxRules.CODEX, [WAKE]))
	RulesCodex.shown_harvest = ""


func test_a_player_who_lives_by_wax_reads_wax() -> void:
	assert_eq(WaxWords.in_wax("Costs 12 gold. Gold: 40. A golden dawn at Goldwell."), "Costs 12 wax. Wax: 40. A golden dawn at Goldwell.")
	WaxWords.show_for(true)
	assert_eq(String(TranslationServer.translate("Recruit for 8 gold")), "Recruit for 8 wax")
	assert_eq(String(TranslationServer.translate(WaxRules.codex_text(WAX))), WaxRules.codex_text(WAX), "the page that speaks of both keeps its words")
	WaxWords.show_for(false)
	assert_eq(String(TranslationServer.translate("Recruit for 8 gold")), "Recruit for 8 gold")


func test_the_horde_needs_little_command() -> void:
	var s := _game(WAX, {"rulers": true, "magic": true, "officers": true})
	var types := []
	for i in 12:
		types.append("wickwardens")
	var a := _army(s, WAKE, _field(s), types + ["hundred_wick"])
	assert_eq(int(OfficerRules.armies_command(s, [a]).units), ceili(12.0 / int(_row().command)) + 1)
	var row := {"army_id": a.id, "units": ArmySetupRows._row(s, a, null).units, "command": 6, "per": int(_row().command)}
	assert_eq(int(ArmySetupRows.command_of(row, 0).over), 0, "the setup screen counts as the rules do")


func test_the_computer_carries_pays_for_a_pillar_and_its_rival_snuffs() -> void:
	var s := _game(WAX, {"rulers": true, "magic": true, "land_win": true})
	s.current_turn = 9
	var home := s.find_faction(WAKE).capital
	var near: String = s.find_province(home).neighbors[0]
	_own(s, near, WAKE, 9)
	var a := _army(s, WAKE, near, ["wickwardens", "wickwardens", "gleaners"])
	_pile(s, near, 8)
	var ai := AIPlayer.new()
	var plan := ai.plan_orders(s, WAKE, SeededRNG.new(3))
	var ends := near
	for o in plan:
		if o is MoveOrder and o.army_id == a.id:
			ends = o.to
	var told := plan.filter(func(o): return o is WaxOrder and o.army_id == a.id and o.action == WaxOrder.CARRY)
	assert_eq(told.size(), 1 if ends == near and String(ai._wick.host_dest) != near else 0, "a band beside home carries: %s" % [ai.last_plan_notes()])
	var c := _game(WAX, {"rulers": true, "magic": true, "land_win": true})
	c.current_turn = 9
	var front: String = c.find_province(c.find_faction(CROWN).capital).neighbors[0]
	_own(c, front, WAKE, 9)
	c.find_faction(CROWN).gold = 200
	c.armies = c.armies.filter(func(b): return b.owner != WAKE or b.location != front)
	var answer := AIPlayer.new().plan_orders(c, CROWN, SeededRNG.new(3)).filter(func(o): return o is WaxOrder)
	assert_eq(answer.map(func(o): return o.province), [front], "it snuffs the Wake at its door")


func test_the_computer_leaves_some_of_the_dead_at_home() -> void:
	var s := _game(WAX, {"rulers": true, "magic": true, "land_win": true, "officers": true, "led_march": true, "sieges": true})
	s.current_turn = 12
	var home := s.find_faction(WAKE).capital
	s.armies = s.armies.filter(func(b): return b.owner != WAKE or b.ruler != null)
	var types := []
	for i in 30:
		types.append("wickwardens")
	var host := _army(s, WAKE, home, types + ["hundred_wick", "hundred_wick", "guttering_bear"])
	host.commander = Unit.new(OfficerRules.kinds(s.find_faction(WAKE))[0], WAKE)
	_army(s, CROWN, s.find_province(home).neighbors[0], ["spearmen", "spearmen", "spearmen"])
	var ai := AIPlayer.new()
	var plan := ai.plan_orders(s, WAKE, SeededRNG.new(3))
	var told := plan.filter(func(o): return o is MusterOrder and o.from_army == host.id)
	assert_eq(told.size(), 1, "some stay: %s" % [ai.last_plan_notes()])
	assert_true(plan.any(func(o): return o is MoveOrder and o.army_id == host.id), "and the host marches: %s" % [ai.last_plan_notes()])


func test_a_pillar_shows_on_the_map() -> void:
	var s := _game()
	var pid := _field(s)
	assert_true(PillarChip.make(s, pid, CROWN) == null)
	s.find_province(pid).pillar = {"by": WAKE, "left": 2}
	var chip := PillarChip.make(s, pid, CROWN)
	assert_eq(chip.label.text, "Pillar in 2")
	assert_true(chip.tooltip_text.contains("pillar"), chip.tooltip_text)
	chip.free()


func test_the_computer_buys_the_elite_it_lacks() -> void:
	var s := _game(WAX, {"rulers": true, "magic": true, "land_win": true, "officers": true, "led_march": true})
	s.current_turn = 9
	s.armies = s.armies.filter(func(b): return b.owner != WAKE or b.ruler != null)
	var types := []
	for i in 12:
		types.append("wickwardens")
	_army(s, WAKE, s.find_faction(WAKE).capital, types + ["wax_hounds", "tallow_stag", "guttering_bear"]).commander = Unit.new(OfficerRules.kinds(s.find_faction(WAKE))[0], WAKE)
	s.find_faction(WAKE).gold = 40
	var ai := AIPlayer.new()
	var plan := ai.plan_orders(s, WAKE, SeededRNG.new(3))
	assert_true(plan.any(func(o): return o is RecruitOrder and o.unit_type_id == "hundred_wick"), "%s" % [ai.last_plan_notes()])
	s.find_faction(WAKE).gold = 14
	ai = AIPlayer.new()
	plan = ai.plan_orders(s, WAKE, SeededRNG.new(3))
	assert_false(plan.any(func(o): return o is RecruitOrder), "it waits for one: %s" % [ai.last_plan_notes()])


func test_the_computer_sends_its_spare_leaders_for_land() -> void:
	var s := _game(WAX, {"rulers": true, "magic": true, "land_win": true, "officers": true, "led_march": true, "sieges": true})
	s.current_turn = 12
	s.armies = s.armies.filter(func(b): return b.owner == WAKE and b.ruler != null)
	var pid := _field(s)
	_own(s, pid, WAKE)
	for i in 3:
		var a := _army(s, WAKE, pid, ["wickwardens", "wickwardens", "wickwardens", "wickwardens", "hundred_wick", "guttering_bear"])
		a.commander = Unit.new(OfficerRules.kinds(s.find_faction(WAKE))[0], WAKE)
		a.flame = 5  # far from burning out
	var ai := AIPlayer.new()
	var plan := ai.plan_orders(s, WAKE, SeededRNG.new(3))
	var gone := plan.filter(func(o): return o is MoveOrder and s.find_army(o.army_id).location == pid)
	assert_true(gone.size() >= 1, "somebody goes for land: %s" % [ai.last_plan_notes()])
	var ends := {}
	for a in s.armies:
		if a.location == pid:
			ends[a.location] = true
	for o in gone:
		ends[o.to] = true
	assert_true(gone.size() < 3 or ends.size() > 2, "and not all three the same way: %s %s" % [ends, ai.last_plan_notes()])
	assert_true(ai.last_plan_notes().any(func(n): return String(n).contains("the rest are enough")), "it says so")


func test_the_snuff_button_is_on_a_rivals_card() -> void:
	var s := _game()
	var home := s.find_faction(CROWN).capital
	var pid: String = s.find_province(home).neighbors[0]
	_own(s, pid, WAKE, 3)
	s.find_faction(CROWN).gold = 90
	var map: MapScreen = load("res://ui/map_screen.tscn").instantiate()
	map.set_state(s, CROWN)
	map.select_province(pid)
	var found := map.find_children("SnuffButton", "", true, false)
	assert_eq(found.size(), 1, "waxed land beside ours offers it")
	if not found.is_empty():
		assert_false(found[0].disabled, found[0].tooltip_text)
		found[0].pressed.emit()
		assert_true(map.orders.wax_index(WaxOrder.SNUFF, "", pid) >= 0, "and a press orders it")
	map.free()


func test_the_top_bar_says_where_the_candle_is_going() -> void:
	var s := _game()
	assert_eq(WaxRules.candle_ahead(s, WAKE, 57).line, "Candle 57 of 75")
	assert_eq(WaxRules.candle_ahead(s, WAKE, 80).line, "Candle rises, 80 of 150")
	s.candle = 2
	assert_eq(WaxRules.candle_ahead(s, WAKE, 170).line, "Candle 170 of 300")
	var low := WaxRules.candle_ahead(s, WAKE, 140)
	assert_true(low.drops, "spending below a stage says so")
	assert_eq(low.line, "Candle dims: 140 of 150")
	assert_eq(WaxRules.candle_ahead(s, WAKE, 400).line, "Candle full")
	assert_eq(WaxRules.candle_ahead(s, CROWN, 400), {}, "their rival's bar says nothing of it")
	assert_eq(WaxRules.candle_ahead(_game(""), WAKE, 400), {}, "nor any other game's")
	s.find_faction(WAKE).gold = 160
	var map: MapScreen = load("res://ui/map_screen.tscn").instantiate()
	map.set_state(s, WAKE)
	map._update_gold_label()
	assert_true(map.gold_label.text.contains("Candle"), map.gold_label.text)
	map.free()


func test_a_rival_harries_the_candlewake_early_and_not_late() -> void:
	for turn in [8, AIWax.HARRY_UNTIL + 1]:
		var s := _game(WAX, {"rulers": true, "magic": true, "land_win": true, "officers": true, "led_march": true, "sieges": true})
		s.current_turn = turn
		s.armies = s.armies.filter(func(b): return b.ruler != null)
		var here := _field(s)
		_own(s, here, CROWN)
		var waxed: String = s.find_province(here).neighbors.filter(func(n): return s.find_province(n).owner == "" and s.find_faction(CROWN).capital != n)[0]
		_own(s, waxed, WAKE)
		for i in 3:
			var a := _army(s, CROWN, here, ["knights", "knights", "crossbowmen"])
			a.commander = Unit.new(OfficerRules.kinds(s.find_faction(CROWN))[0], CROWN)
		var ai := AIPlayer.new()
		var plan := ai.plan_orders(s, CROWN, SeededRNG.new(3))
		var said := ai.last_plan_notes().any(func(n): return String(n).begins_with("Harrying the Candlewake"))
		assert_eq(said, turn == 8, "turn %d: %s" % [turn, ai.last_plan_notes()])
		if turn == 8:
			assert_true(plan.any(func(o): return o is MoveOrder and o.to == waxed), "one of them takes it")


func test_a_pillar_is_worth_going_for_to_a_rival() -> void:
	var s := _game()
	var ai := AIPlayer.new()
	ai._state = s
	ai._fid = CROWN
	ai._wax.attach(ai)
	var p := s.find_province(_field(s))
	var plain: float = ai._wax.capture_bonus(p)
	p.pillar = {"by": WAKE, "left": 0}
	assert_eq(ai._wax.capture_bonus(p) - plain, AIWax.PILLAR_WORTH)
