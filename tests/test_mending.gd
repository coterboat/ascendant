extends "res://tests/test_case.gd"
## 12-23: the wounded mend when their army rests (data/mending.gd, rules/mend_rules.gd). A game without it is as it was; with it, forts mend
## more than open land, anyone else's land not at all, and the forecast every screen reads is what the turn then does.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const ALL := "rest+surgeons+hunt+warm_wax"


func _game(healing: String = "rest", players: Array = [CROWN, CLANS], flags: Dictionary = {"sieges": true}) -> GameState:
	var errors := []
	var f := flags.duplicate()
	f["healing"] = healing
	var s := GameState.create(23, players, f, {}, errors)
	assert_eq(errors, [], "the game builds")
	return s


func _army(s: GameState, owner: String, at: String, types: Array, hp: int = 1, commander: bool = false) -> Army:
	var f := s.find_faction(owner)
	var a := Army.new()
	a.id = s.new_army_id(owner)
	a.owner = owner
	a.location = at
	for t in types:
		var u := Unit.new(TurnResolver.recruitable_type(f, String(t)), owner)
		u.current_hp = mini(hp, u.current_hp)
		a.units.append(u)
	if commander:
		a.commander = Unit.new(f.commander_type, owner)
	if WickRules.carries_flame(a):
		a.flame = 1
	s.armies.append(a)
	return a


## An open province nobody holds, given to `owner` ("" to leave it).
func _open(s: GameState, owner: String = "") -> String:
	for p in s.provinces:
		if p.owner.is_empty() and not p.has_fort and p.fort_level == 0:
			p.owner = owner
			return p.id
	return ""


func _turn(s: GameState, orders: Dictionary = {}) -> Dictionary:
	var r := TurnResolver.resolve(s, orders, 5, StubBattleResolver.new())
	assert_true(r.new_state != null, str(r.get("errors", [])))
	return r


func _hp(r: Dictionary, a: Army) -> Array:
	return r.new_state.find_army(a.id).units.map(func(u): return u.current_hp)


func test_a_game_without_it_is_as_it_was() -> void:
	var s := _game("")
	var a := _army(s, CROWN, s.find_faction(CROWN).capital, ["spearmen", "knights"])
	assert_false(s.to_dict().has("healing"))
	assert_eq(_hp(_turn(s), a), [1, 1])
	assert_false(TurnResolver.phases(s).has(MendRules.PHASE))
	assert_eq(_game("off").healing, "")
	var errors := []
	assert_true(GameState.create(1, [CROWN, CLANS], {"healing": "rest+naps"}, {}, errors) == null)
	assert_true(str(errors).contains("rest+naps"))


func test_a_fort_mends_more_than_open_land_and_a_siege_camp_nothing() -> void:
	var s := _game()
	var fort := _army(s, CROWN, s.find_faction(CROWN).capital, ["spearmen", "knights"], 1, true)
	fort.commander.current_hp = 1
	var land := _army(s, CROWN, _open(s, CROWN), ["spearmen", "knights"])
	var camp := _army(s, CROWN, s.find_faction(CLANS).capital, ["spearmen", "knights"])
	s.current_turn = 3  # turn 4: one of those in which open land mends
	s.find_province(camp.location).siege_since = 1
	var r := _turn(s)
	assert_true(SiegeRules.is_besieged(r.new_state, camp.location), "it besieges")
	var mx := func(id: String) -> int: return TurnResolver.recruitable_type(s.find_faction(CROWN), id).hp
	for id in ["spearmen", "knights"]:
		var i := 0 if id == "spearmen" else 1
		assert_eq(_hp(r, fort)[i], 1 + ceili(mx.call(id) * MendData.FORT_PCT / 100.0), id)
		assert_eq(_hp(r, land)[i], _hp(r, fort)[i], "%s: the same on open land, this turn" % id)
		assert_eq(_hp(r, camp)[i], 1, id)
	assert_true(r.new_state.find_army(fort.id).commander.current_hp > 1, "the commander too")
	var next := _turn(r.new_state)
	assert_eq(_hp(next, land), _hp(r, land), "but not the next turn")
	assert_true(_hp(next, fort)[1] > _hp(r, fort)[1], "where a fort goes on")
	assert_true(MendRules.rest(r.new_state, r.new_state.find_army(land.id)).why.begins_with("It mends next turn"))
	var e: Dictionary = r.events.filter(func(x): return x.type == "mended")[0]
	assert_eq([e.factions, e.phase, e.codex], [[CROWN], "mending", "rest"])
	assert_true(String(e.text).begins_with("Rest: 5 wounded fighters of the Aurel Crown mended"), e.text)


## The owner's test: a unit at a quarter health in a fort needs several turns, about twice that on open land.
func test_it_is_slow() -> void:
	for f in [CROWN, CLANS, WAKE]:
		for row in FactionData.row(f).unit_types:
			var mx := int(row.hp)
			var fort := ceili(float(mx - ceili(mx / 4.0)) / MendRules.gain(mx, MendData.FORT_PCT))
			assert_true(fort >= 3 and fort <= 9, "%s: %d turns in a fort, and twice that on open land" % [row.id, fort])


func test_marching_fighting_a_siege_and_a_curse_are_no_rest() -> void:
	var s := _game()
	var home := s.find_faction(CROWN).capital
	var to: String = s.find_province(home).neighbors[0]
	s.find_province(to).owner = CROWN
	var a := _army(s, CROWN, home, ["spearmen"])
	assert_eq(_hp(_turn(s, {CROWN: [MoveOrder.new(a.id, to)]}), a), [1], "it marched")
	assert_true(MendRules.rest(s, a, {"fought": {a.id: true}}).why.contains("fought"))
	s.find_province(home).siege_since = 1
	assert_eq(MendRules.rest(s, a).pct, 0)
	assert_true(MendRules.rest(s, a).why.contains("siege"))


func test_the_free_holds_never_mend() -> void:
	var s := _game("rest", [CROWN, CLANS], {"rulers": true, "sieges": true, "independents": true})
	var g: Army = s.armies.filter(func(a): return a.owner == IndependentData.FACTION_ID)[0]
	g.units[0].current_hp = 1
	assert_eq(_hp(_turn(s), g)[0], 1)


func test_each_lever_does_its_one_thing_and_only_for_its_faction() -> void:
	var s := _game(ALL, [CROWN, CLANS])
	var there := _open(s)
	s.find_province(there).owner = CLANS
	var led := _army(s, CROWN, there, ["spearmen"], 1, true)
	var lone := _army(s, CROWN, there, ["spearmen"])
	assert_eq([MendRules.rest(s, led).tier, MendRules.rest(s, lone).tier], ["surgeons", ""])
	var w := _game(ALL, [CROWN, WAKE])
	var wax := _army(w, WAKE, _open(w), ["wickwardens"])
	for row in [[0, ""], [1, ""], [2, "warm_wax"], [3, "warm_wax"]]:
		wax.flame = row[0]
		assert_eq(MendRules.rest(w, wax, {"moved": {wax.id: true}}).tier, row[1], "flame %d" % row[0])
	wax.location = w.find_faction(WAKE).capital
	wax.flame = 3
	assert_eq(MendRules.rest(w, wax).tier, "fort", "a fort still mends more than warm wax")
	wax.flame = 0
	assert_eq(MendRules.rest(w, wax).tier, "", "a guttering army doesn't mend, even at home")
	w.healing = "rest"
	wax.flame = 3
	assert_eq(MendRules.rest(w, wax, {"moved": {wax.id: true}}).tier, "")


## The forecast is what happens: with every source at once, and under orders.
func test_the_forecast_is_what_the_turn_does() -> void:
	for players in [[CROWN, CLANS], [CROWN, WAKE]]:
		for healing in ["", ALL]:
			var s := _game(healing, players, {"rulers": true, "paths": true, "sieges": true})
			for fid in players:
				var row := FactionData.row(fid)
				_army(s, fid, s.find_faction(fid).capital, [row.unit_types[0].id, row.unit_types[2].id], 3, true)
				_army(s, fid, _open(s, fid), [row.unit_types[1].id, row.unit_types[2].id], 2)
				RulerRules.ruler_army(s, fid).ruler.current_hp = 5
			for fid in players:
				var mover: Army = s.armies.filter(func(a): return a.owner == fid and a.ruler == null and s.find_province(a.location).has_fort)[0]
				var next: String = s.find_province(mover.location).neighbors[0]
				for orders in [[], [MoveOrder.new(mover.id, next)], [MusterOrder.new(MusterOrder.TRANSFER, mover.id, "", [0])]]:
					var fc := MendRules.forecast(s, fid, orders)
					var r := _turn(s, {fid: orders})
					for aid in fc:
						var a: Army = r.new_state.find_army(aid)
						if a == null or fc[aid].battle:
							continue
						var now: Array = a.units.map(func(u): return u.current_hp)
						if a.commander != null:
							now.append(a.commander.current_hp)
						if a.ruler != null:
							now.append(a.ruler.current_hp)
						assert_eq(fc[aid].fighters.map(func(f): return f.after), now, "%s %s %s" % [healing, aid, orders.size()])
						assert_eq(fc[aid].total, fc[aid].fighters.reduce(func(t, f): return t + f.heal, 0))
						for f in fc[aid].fighters:
							assert_eq(f.parts.reduce(func(t, p): return t + p.hp, 0), f.heal, "the parts add up")
					assert_eq(MendRules.forecast_army(s, fid, mover.id, orders), fc[mover.id])


func test_it_is_saved_seen_through_the_fog_and_on_in_a_new_game() -> void:
	var s := _game(ALL, [CROWN, CLANS], {"rulers": true, "sieges": true, "fog": true})
	assert_eq(GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).healing, ALL)
	assert_eq(FogRules.view_state(s, CLANS).healing, ALL)
	assert_eq(GameState.from_dict(_game("").to_dict()).healing, "")
	var config := NewGameScreen.quick_start_config()
	assert_eq(String(config.healing), MendData.default_rules())
	assert_true(MendRules.on(GameScreen.starting_state(config)))
	assert_eq(GameScreen.starting_state({"players": [CROWN, CLANS], "seed": 3}).healing, "", "a config from before has none")


func test_the_computer_rests_a_mauled_army_and_marches_a_whole_one() -> void:
	for hp in [2, 99]:
		var s := _game("rest", [CROWN, CLANS], {"rulers": true, "sieges": true})
		var home := s.find_faction(CROWN).capital
		for p in s.provinces:
			if p.owner.is_empty():
				p.owner = CROWN  # no free land to turn its head
		s.armies = s.armies.filter(func(a): return a.owner != CROWN or a.ruler != null)
		var a := _army(s, CROWN, home, ["spearmen", "knights", "spearmen", "knights"], hp)
		var ai := AIPlayer.new()
		var orders: Array = ai.plan_orders(s, CROWN, SeededRNG.new(3))
		var marches := orders.any(func(o): return o is MoveOrder and o.army_id == a.id)
		assert_eq(marches, hp == 99, "at %d hit points each: %s" % [hp, ai.last_plan_notes()])


func test_the_pack_feeds_at_once_on_a_win_and_never_on_a_levy() -> void:
	for healing in [ALL, "rest", "rest+surgeons"]:
		var s := _game(healing)
		var pid := ""
		var from := ""
		for p in s.provinces:
			for n in p.neighbors:
				if pid.is_empty() and p.owner.is_empty() and not p.has_fort and s.find_province(n).owner.is_empty() and not s.find_province(n).has_fort:
					pid = p.id
					from = n
		s.find_province(pid).owner = CROWN
		s.find_province(from).owner = CLANS
		var tusk: String = FactionData.row(CLANS).unit_types[0].id
		var pack := _army(s, CLANS, from, [tusk, tusk, tusk, tusk, tusk, tusk, tusk, tusk], 4)
		_army(s, CROWN, pid, ["spearmen"])
		var r := TurnResolver.resolve(s, {CLANS: [MoveOrder.new(pack.id, pid)]}, 5)
		var e: Dictionary = r.events.filter(func(x): return x.type == "battle")[0]
		assert_eq(e.numbers.winner, CLANS)
		if healing != ALL:
			assert_false(e.numbers.has("fed"), healing)
			continue
		var fed: Dictionary = e.numbers.fed
		var end := 0
		for side in e.numbers.report.sides:
			if side.faction == CLANS:
				end = int(side.hp_end)
		assert_eq(_hp(r, pack).reduce(func(t, h): return t + h, 0), end + int(fed.healed), "what the battle left, and what they fed on, once")
		assert_true(int(fed.healed) > 0 and String(e.text).contains(MendRules.fed_text(e)))
		assert_true(TurnReportText.line(e, r.events, r.new_state, CLANS).contains("The pack feeds: +"), "and the turn report says it")
	var s := _game(ALL)
	var a := _army(s, CLANS, _open(s), [FactionData.row(CLANS).unit_types[0].id])
	var levy := Army.new()
	levy.id = "levy-stonegate"
	var ev := {"numbers": {}, "text": ""}
	MendRules.after_win(s, {CLANS: [a], CROWN: [levy]}, CLANS, [], ev)
	assert_eq([ev.numbers, a.units[0].current_hp], [{}, 1], "a levy is no prey")
	levy.id = "kingdom-9"
	MendRules.after_win(s, {CLANS: [a], CROWN: [levy]}, CLANS, [], ev)
	assert_true(ev.numbers.has("fed") and a.units[0].current_hp > 1)
	assert_eq(MendRules.forecast(s, CLANS)[a.id].tier, "", "and the forecast of next turn's healing doesn't count on it")
