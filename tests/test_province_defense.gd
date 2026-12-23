extends "res://tests/test_case.gd"
## Province defense (12-22, DefenseRules): every owned province keeps a levy that grows by itself to a natural level, that
## gold raises to a cap, that fights beside the owner's armies or alone, that never stacks with a fort's walls, and that the
## conqueror never inherits. A game without the rule is untouched. Expected numbers come from DefenseData, never from this file.

const CROWN := "kingdom"
const CLANS := "beasts"


func _game(flags: Dictionary = {}) -> GameState:
	var on := {"defense": true}
	on.merge(flags)
	var errors := []
	var s := GameState.create(7, [CROWN, CLANS], on, {}, errors)
	assert_true(s != null, "the game starts: %s" % [errors])
	return s


## A new army of `fid` at `where` with `count` of its first unit type.
func _army(s: GameState, fid: String, where: String, count: int) -> Army:
	var f := s.find_faction(fid)
	var a := Army.new()
	a.id = s.new_army_id(fid)
	a.owner = fid
	a.location = where
	for i in count:
		a.units.append(Unit.new(f.unit_types[0], fid))
	s.armies.append(a)
	return a


func _own(s: GameState, pid: String, fid: String, level: int) -> Province:
	var p := s.find_province(pid)
	p.owner = fid
	p.defense = level
	p.defense_wait = 0
	return p


func _turn(s: GameState, orders: Dictionary = {}) -> Dictionary:
	var r := TurnResolver.resolve(s, orders, TurnResolver.seed_for_turn(s))
	assert_true(r.new_state != null, "the turn resolves")
	var errors := []
	assert_true(r.new_state.validate(errors), "the new state is valid: %s" % [errors])
	return r


func _events(r: Dictionary, type: String) -> Array:
	return r.events.filter(func(e): return String(e.type) == type)


# --- setup, save and load -----------------------------------------------------------------------------

func test_owned_land_starts_at_the_start_level_and_neutral_land_at_none() -> void:
	var s := _game()
	assert_true(s.defense)
	for p in s.provinces:
		assert_eq(p.defense, DefenseData.START if not p.owner.is_empty() else 0, p.id)
		assert_eq(DefenseRules.level(s, p), p.defense)


func test_a_game_without_it_has_no_levels_and_saves_no_keys() -> void:
	var s := GameState.create(7, [CROWN, CLANS], {}, {}, [])
	assert_false(s.defense)
	var d := s.to_dict()
	assert_false(d.has("defense"))
	assert_false(d.provinces[0].has("defense"))
	assert_eq(DefenseRules.levy(s, s.find_faction(CROWN).capital), null)
	assert_eq(JSON.stringify(d), JSON.stringify(GameState.new(7).to_dict()), "the flag off is the game as it was")


func test_it_saves_loads_and_an_old_save_loads_without_it() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, 3).defense_wait = 0
	var errors := []
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), errors)
	assert_true(back != null, "it loads: %s" % [errors])
	assert_true(back.defense)
	assert_eq(back.find_province("westwatch").defense, 3)
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(s.to_dict()))
	var old := GameState.from_dict(JSON.parse_string(JSON.stringify(GameState.new(7).to_dict())), errors)
	assert_false(old.defense, "a save from before the rule plays on without it")
	assert_eq(old.find_province(old.find_faction(CROWN).capital).defense, 0)


func test_a_level_out_of_range_is_not_a_valid_game() -> void:
	var s := _game()
	s.find_province(s.find_faction(CROWN).capital).defense = DefenseData.CAP + 1
	assert_false(s.validate([]))


# --- in battle ------------------------------------------------------------------------------------------

func test_with_no_levy_an_empty_province_is_still_walked_into() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, 0)
	var raider := _army(s, CLANS, "stonegate", 1)
	var r := _turn(s, {CLANS: [MoveOrder.new(raider.id, "westwatch")]})
	assert_eq(r.new_state.find_province("westwatch").owner, CLANS)
	assert_true(_events(r, "battle").is_empty(), "nobody to fight")


func test_a_lone_scout_no_longer_takes_a_defended_province_for_free() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, DefenseData.NATURAL)
	var raider := _army(s, CLANS, "stonegate", 1)
	var r := _turn(s, {CLANS: [MoveOrder.new(raider.id, "westwatch")]})
	var battles := _events(r, "battle")
	assert_eq(battles.size(), 1, "the levy fights")
	var b: Dictionary = battles[0]
	assert_eq(String(b.numbers.defender), CROWN, "the levy holds the ground")
	assert_true(b.numbers.has("levy"))
	assert_eq(int(b.numbers.levy.before), DefenseData.NATURAL)
	assert_true(String(b.text).contains("Westwatch Watch"), b.text)
	var p: Province = r.new_state.find_province("westwatch")
	if String(b.numbers.winner) == CROWN:
		assert_eq(p.owner, CROWN)
		assert_eq(p.defense, int(b.numbers.levy.after))
		assert_eq(r.new_state.find_army(raider.id), null, "the scout is gone")
	else:
		assert_eq(p.owner, CLANS)
		assert_eq(p.defense, 0, "the conqueror starts from none")
	for a in r.new_state.armies:
		assert_false(DefenseData.is_levy(a.id), "a levy is never an army on the map")


func test_a_real_army_takes_it_and_the_new_owner_starts_from_none() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, DefenseData.CAP)
	var host := _army(s, CLANS, "stonegate", 8)
	var r := _turn(s, {CLANS: [MoveOrder.new(host.id, "westwatch")]})
	var b: Dictionary = _events(r, "battle")[0]
	assert_eq(String(b.numbers.winner), CLANS)
	assert_eq(int(b.numbers.levy.after), 0)
	var p: Province = r.new_state.find_province("westwatch")
	assert_eq(p.owner, CLANS)
	assert_eq(p.defense, 0)
	assert_eq(p.defense_wait, 0)


func test_the_levy_fights_beside_an_army_and_its_dead_are_levels_lost() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, DefenseData.CAP)
	var guard := _army(s, CROWN, "westwatch", 2)
	var host := _army(s, CLANS, "stonegate", 3)
	var r := _turn(s, {CLANS: [MoveOrder.new(host.id, "westwatch")]})
	var b: Dictionary = _events(r, "battle")[0]
	var crown_side: Dictionary = b.numbers.report.sides.filter(func(sd): return sd.faction == CROWN)[0]
	assert_eq(int(crown_side.fighters_start), 2 + DefenseData.CAP, "army and levy on one side")
	var p: Province = r.new_state.find_province("westwatch")
	if String(b.numbers.winner) == CROWN:
		assert_eq(p.defense, int(b.numbers.levy.after))
		assert_true(p.defense <= DefenseData.CAP)
		assert_true(r.new_state.find_army(guard.id) != null or p.defense > 0)
	else:
		assert_eq(p.defense, 0)


func test_a_battle_with_a_levy_resolves_the_same_twice() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, DefenseData.NATURAL)
	var raider := _army(s, CLANS, "stonegate", 2)
	var orders := {CLANS: [MoveOrder.new(raider.id, "westwatch")]}
	var a := TurnResolver.resolve(s, orders, 99)
	var b := TurnResolver.resolve(s, orders, 99)
	assert_eq(JSON.stringify(a.new_state.to_dict()), JSON.stringify(b.new_state.to_dict()))
	assert_eq(String(a.events.filter(func(e): return e.type == "battle")[0].text), String(b.events.filter(func(e): return e.type == "battle")[0].text))


# --- forts: walls or levy, never both -------------------------------------------------------------------

func test_at_a_fort_the_levy_stands_aside_for_an_army_inside() -> void:
	var s := _game({"sieges": true})
	var cap := s.find_province(s.find_faction(CROWN).capital)
	assert_true(cap.fort_level > 0 and cap.defense > 0)
	var host := _army(s, CLANS, cap.neighbors[0], 2)
	s.find_province(cap.neighbors[0]).owner = ""
	s.find_province(cap.neighbors[0]).defense = 0
	var r := _turn(s, {CLANS: [MoveOrder.new(host.id, cap.id)]})
	for b in _events(r, "battle"):
		assert_false(b.numbers.has("levy"), "an army is inside: the walls do the work")
	assert_eq(r.new_state.find_province(cap.id).defense, cap.defense)


func test_an_empty_forts_levy_meets_the_scout_in_the_open() -> void:
	var s := _game({"sieges": true})
	var cap := s.find_province(s.find_faction(CROWN).capital)
	s.armies = s.armies.filter(func(a): return not (a.owner == CROWN and a.location == cap.id and a.ruler == null))
	for a in s.armies:
		if a.owner == CROWN and a.location == cap.id:
			a.location = cap.neighbors[1]  # the ruler steps out
	var scout := _army(s, CLANS, cap.neighbors[0], 1)
	var r := _turn(s, {CLANS: [MoveOrder.new(scout.id, cap.id)]})
	var battles := _events(r, "battle")
	assert_eq(battles.size(), 1)
	assert_true(battles[0].numbers.has("levy"))
	assert_false(battles[0].numbers.has("siege"), "no walls in it")


# --- growth ---------------------------------------------------------------------------------------------

func test_it_grows_a_level_every_few_quiet_turns_up_to_the_natural_level() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, 0)
	var seen := []
	for i in DefenseData.GROW_TURNS * 2 + 2:
		s = _turn(s).new_state
		seen.append(s.find_province("westwatch").defense)
	assert_eq(seen[DefenseData.GROW_TURNS - 2], 0)
	assert_eq(seen[DefenseData.GROW_TURNS - 1], 1)
	assert_eq(seen[DefenseData.GROW_TURNS * 2 - 1], mini(2, DefenseData.NATURAL))
	assert_eq(seen.back(), DefenseData.NATURAL, "and no further by itself")


func test_the_card_says_when_it_grows() -> void:
	var s := _game()
	var low := DefenseData.NATURAL - 1
	var p := _own(s, "westwatch", CROWN, low)
	p.defense_wait = DefenseData.GROW_TURNS - 1
	assert_eq(DefenseRules.turns_to_grow(s, p), 1)
	assert_eq(DefenseRules.next_level(s, p), low + 1)
	assert_eq(DefenseRules.line(s, p), "Watch %d of %d · %d next turn" % [low, DefenseData.CAP, low + 1])
	p.defense = DefenseData.NATURAL
	p.defense_wait = 0
	assert_eq(DefenseRules.line(s, p), "Watch %d of %d" % [DefenseData.NATURAL, DefenseData.CAP])
	assert_eq(DefenseRules.line(s, p, 1), "Watch %d of %d · %d next turn" % [DefenseData.NATURAL, DefenseData.CAP, DefenseData.NATURAL + 1])
	assert_true(DefenseRules.detail(s, p).contains("%d gold" % DefenseData.COST))


func test_an_enemy_army_in_the_province_stops_the_count() -> void:
	var s := _game()
	var p := _own(s, "westwatch", CROWN, 0)
	p.defense_wait = DefenseData.GROW_TURNS - 1
	_army(s, CLANS, "westwatch", 1)
	_army(s, CROWN, "westwatch", 1).units.clear()  # a stand-off is not what is tested: only that a foreign army is a disturbance
	s.armies.pop_back()
	DefenseRules.grow_step(s, {})
	assert_eq(p.defense, 0)
	assert_eq(p.defense_wait, 0)


# --- paying for it -------------------------------------------------------------------------------------

func test_gold_raises_it_by_one_from_next_turn() -> void:
	var s := _game()
	var cap := s.find_faction(CROWN).capital
	var gold := s.find_faction(CROWN).gold
	var r := _turn(s, {CROWN: [DefendOrder.new(cap)]})
	var raised := _events(r, "defense_raised")
	assert_eq(raised.size(), 1)
	assert_eq(int(raised[0].numbers.cost), DefenseData.COST)
	assert_eq(r.new_state.find_province(cap).defense, DefenseData.START + 1)
	var income: int = TurnResolver.income_of(r.new_state, CROWN).total
	assert_eq(r.new_state.find_faction(CROWN).gold, gold - DefenseData.COST + income)


func test_one_level_a_turn_in_each_province_and_never_past_the_cap() -> void:
	var s := _game()
	var cap := s.find_faction(CROWN).capital
	var r := _turn(s, {CROWN: [DefendOrder.new(cap), DefendOrder.new(cap)]})
	assert_eq(_events(r, "defense_raised").size(), 1)
	var rejected := _events(r, "order_rejected")
	assert_eq(rejected.size(), 1)
	assert_eq(String(rejected[0].cause), "already_raised")
	s.find_province(cap).defense = DefenseData.CAP
	r = _turn(s, {CROWN: [DefendOrder.new(cap)]})
	assert_eq(String(_events(r, "order_rejected")[0].cause), "defense_full")
	assert_eq(r.new_state.find_province(cap).defense, DefenseData.CAP)


func test_it_needs_the_gold_your_own_land_and_the_rule() -> void:
	var s := _game()
	var cap := s.find_faction(CROWN).capital
	s.find_faction(CROWN).gold = DefenseData.COST - 1
	var r := _turn(s, {CROWN: [DefendOrder.new(cap)]})
	assert_eq(String(_events(r, "order_rejected")[0].cause), "not_enough_gold")
	r = _turn(s, {CROWN: [DefendOrder.new(s.find_faction(CLANS).capital)]})
	assert_eq(String(_events(r, "order_rejected")[0].cause), "not_yours")
	var off := GameState.create(7, [CROWN, CLANS], {}, {}, [])
	r = TurnResolver.resolve(off, {CROWN: [DefendOrder.new(cap)]}, 1)
	assert_eq(String(_events(r, "order_rejected")[0].cause), "no_defense")


func test_the_order_is_queued_priced_and_saved_like_any_paid_order() -> void:
	var s := _game()
	var cap := s.find_faction(CROWN).capital
	var order := DefendOrder.new(cap)
	var back = OrderBook.orders_from_dict({CROWN: [order.to_dict()]})
	assert_true(back[CROWN][0] is DefendOrder)
	assert_eq(back[CROWN][0].province, cap)
	var priced := TurnResolver.price_recruits(s, CROWN, [order])
	assert_eq(int(priced.spent), DefenseData.COST)


# --- each faction's own -----------------------------------------------------------------------------------

func test_each_faction_names_its_levy_and_they_fight_the_same() -> void:
	for fid in DefenseData.LEVIES:
		var ut := DefenseRules.unit_type(fid)
		assert_eq(ut.hp, int(DefenseData.STATS.hp))
		assert_eq(ut.trait_id, String(DefenseData.LEVIES[fid].trait))
		assert_true(ut.trait_id.is_empty() or AutoBattleResolver.TRAIT_TEXT.has(ut.trait_id), "'%s' is no trait or one the battle knows" % ut.trait_id)
		assert_false(String(DefenseData.LEVIES[fid].name).is_empty(), "it has its own name")
		assert_eq(ut.attack % 2, 1, "odd attack (FactionData's breakpoint rule)")
		assert_eq(ut.defense % 4, 0)


# --- forecast -------------------------------------------------------------------------------------------

func test_the_march_forecast_names_the_levy_and_gives_odds_against_it() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, 2)
	var raider := _army(s, CLANS, "stonegate", 2)
	var fc := Forecast.move(s, CLANS, MoveOrder.new(raider.id, "westwatch"))
	assert_true(fc.ok)
	assert_true(String(fc.text).contains("the Westwatch Watch (%d levies)" % 2), fc.text)
	assert_true(fc.enemy_present, "there is someone to fight")
	assert_false(fc.would_capture, "no longer a free capture")
	var odds := Forecast.battle_odds(s, CLANS, [raider.id], "westwatch")
	assert_true(odds.ok)
	assert_eq(int(odds.levy), 2)
	s.find_province("westwatch").defense = 0
	assert_true(Forecast.move(s, CLANS, MoveOrder.new(raider.id, "westwatch")).would_capture, "with no levy it is the free capture it was")
	assert_false(Forecast.battle_odds(s, CLANS, [raider.id], "westwatch").ok)


func test_the_owner_is_warned_with_odds_where_only_the_levy_stands() -> void:
	var s := _game()
	var cap := s.find_province(s.find_faction(CROWN).capital)
	s.armies = s.armies.filter(func(a): return a.owner != CROWN)
	_army(s, CLANS, cap.neighbors[0], 6)
	var dangers := Forecast.dangers(s, CROWN, cap.id)
	assert_false(dangers.is_empty(), "six raiders next to the capital's levy is a danger")
	if not dangers.is_empty():
		assert_ne(String(dangers[0].kind), "open", "not 'could walk in': the levy fights")
		assert_true(String(dangers[0].text).contains("held only by its Watch"), String(dangers[0].text))
	cap.defense = 0
	Forecast._danger_cache.clear()
	assert_eq(String(Forecast.dangers(s, CROWN, cap.id)[0].kind), "open", "with no levy they could walk in, as before")


# --- fog --------------------------------------------------------------------------------------------------

func test_under_fog_a_rival_sees_a_level_only_where_it_sees_the_province() -> void:
	var s := _game({"fog": true})
	_own(s, "westwatch", CROWN, 3)
	var crown_cap := s.find_faction(CROWN).capital
	s.find_province(crown_cap).defense = DefenseData.CAP
	var mine := FogRules.view_state(s, CROWN)
	assert_eq(mine.find_province("westwatch").defense, 3, "your own, always")
	var theirs := FogRules.view_state(s, CLANS)
	assert_true(theirs.defense)
	var sight := FogRules.sight(s, CLANS)
	for p in s.provinces:
		if p.owner != CROWN:
			continue
		var seen := String(sight.get(p.id, FogRules.VEILED)) != FogRules.VEILED
		assert_eq(theirs.find_province(p.id).defense, p.defense if seen else DefenseData.UNKNOWN, p.id)
		assert_eq(theirs.find_province(p.id).defense_wait, 0, "how long it has waited is the owner's alone")
	assert_eq(theirs.find_province(crown_cap).defense, DefenseData.UNKNOWN, "the far capital is out of sight at the start")
	assert_eq(DefenseRules.level(theirs, theirs.find_province(crown_cap)), DefenseRules.guess(), "a forecast assumes the natural level")
	assert_true(DefenseRules.line(theirs, theirs.find_province(crown_cap)).contains("?"))
	assert_true(theirs.validate([]))
	# changing what is out of sight changes nothing the rival is shown
	s.find_province(crown_cap).defense = 0
	assert_eq(JSON.stringify(FogRules.view_state(s, CLANS).to_dict()), JSON.stringify(theirs.to_dict()))


# --- sessions, records and replays ---------------------------------------------------------------------

func test_a_session_queues_it_and_its_record_replays_to_the_same_game() -> void:
	var s := _game()
	var session := GameSession.new(s, [CROWN, CLANS], 7)
	var cap := s.find_faction(CROWN).capital
	assert_eq(session.queue_defend(cap), "")
	assert_ne(session.queue_defend(cap), "", "one level a turn in each province")
	assert_true(session.current_order_texts()[0].contains("%d gold" % DefenseData.COST), str(session.current_order_texts()))
	assert_eq(session.end_turn(), "")
	session.acknowledge_handoff()  # hot-seat: the second player takes the seat
	assert_true(session.current_orders().is_empty(), "the second player sees none of the first's orders")
	assert_eq(session.end_turn(), "")
	assert_eq(session.state().find_province(cap).defense, DefenseData.START + 1)
	var back := GameSession.from_record(JSON.parse_string(JSON.stringify(session.record())))
	assert_true(back.session != null, str(back.errors))
	assert_eq(JSON.stringify(back.session.state().to_dict()), JSON.stringify(session.state().to_dict()))


# --- the computer -------------------------------------------------------------------------------------------

func _plan(s: GameState, fid: String) -> Array:
	return AIPlayer.new().plan_orders(s, fid, SeededRNG.new(5))


func test_the_computer_raises_a_threatened_province_and_not_a_safe_one() -> void:
	var s := _game()
	assert_true(_plan(s, CROWN).filter(func(o): return o is DefendOrder).is_empty(), "no enemy near: nothing raised")
	_own(s, "westwatch", CROWN, DefenseData.CAP - 1)  # one more makes a levy a lone raider can't be sure of
	var raiders := _army(s, CLANS, "stonegate", 1)
	var raises := _plan(s, CROWN).filter(func(o): return o is DefendOrder)
	assert_false(raises.is_empty(), "an enemy army next to land no army holds")
	assert_true(raises.size() <= int(AIPlayer.DEFENSE_RAISES.normal))
	assert_eq(raises[0].province, "westwatch", "the nearest threat first")
	var r := _turn(s, {CROWN: _plan(s, CROWN)})
	assert_true(_events(r, "order_rejected").is_empty(), "every order it gives is one the turn accepts: %s" % [_events(r, "order_rejected")])
	for i in 9:
		raiders.units.append(Unit.new(s.find_faction(CLANS).unit_types[0], CLANS))
	assert_true(_plan(s, CROWN).filter(func(o): return o is DefendOrder).is_empty(), "against a host a levy would only die: the gold goes to troops")
	var off := GameState.create(7, [CROWN, CLANS], {}, {}, [])
	off.find_province("westwatch").owner = CROWN
	_army(off, CLANS, "stonegate", 3)
	assert_true(_plan(off, CROWN).filter(func(o): return o is DefendOrder).is_empty(), "never in a game without the rule")


func test_the_computer_counts_a_levy_before_it_walks_in() -> void:
	var s := _game()
	_own(s, "westwatch", CROWN, DefenseData.CAP)
	s.armies = s.armies.filter(func(a): return a.owner != CROWN)  # nobody near to make the province unsafe
	var scout := _army(s, CLANS, "stonegate", 1)
	s.find_province("stonegate").owner = CLANS
	var moves := _plan(s, CLANS).filter(func(o): return o is MoveOrder and o.army_id == scout.id and o.to == "westwatch")
	assert_true(moves.is_empty(), "one scout does not march into four levies")
	s.find_province("westwatch").defense = 0
	moves = _plan(s, CLANS).filter(func(o): return o is MoveOrder and o.army_id == scout.id and o.to == "westwatch")
	assert_false(moves.is_empty(), "with no levy it takes the open province")


# --- screens --------------------------------------------------------------------------------------------

func test_the_shield_on_the_map_says_the_level_and_what_it_will_be() -> void:
	var s := _game()
	var low := DefenseData.NATURAL - 1
	var p := _own(s, "westwatch", CROWN, low)
	p.defense_wait = DefenseData.GROW_TURNS - 1
	var chip := DefenseChip.make(s, "westwatch", CROWN)
	assert_eq(chip.label.text, "%d > %d" % [low, low + 1], "it grows next turn")
	assert_true(chip.tooltip_text.contains("%d gold" % DefenseData.COST))
	chip.free()
	p.defense_wait = 0
	chip = DefenseChip.make(s, "westwatch", CROWN, 1)
	assert_eq(chip.label.text, "%d > %d" % [low, low + 1], "a raise is queued")
	chip.free()
	p.defense = 1
	chip = DefenseChip.make(s, "westwatch", CLANS)
	assert_eq(chip.label.text, "1", "a rival is shown what stands there now")
	chip.free()
	p.defense = 0
	assert_eq(DefenseChip.make(s, "westwatch", CLANS), null, "a rival's province with none shows nothing")
	assert_eq(DefenseChip.make(s, "stonegate", CROWN), null, "neutral land has none")
	assert_eq(DefenseChip.make(GameState.new(7), s.find_faction(CROWN).capital, CROWN), null, "nor a game without the rule")


func test_the_province_card_has_one_line_and_raise_defense() -> void:
	var s := _game()
	var session := GameSession.new(s, [CROWN, CLANS], 7)
	var map: MapScreen = load("res://ui/map_screen.tscn").instantiate()
	map.session = session
	map.set_state(session.state(), CROWN)
	var cap := s.find_faction(CROWN).capital
	map.select_province(cap)
	var labels := map.find_children("DefenseLabel", "", true, false)
	assert_eq(labels.size(), 1)
	assert_eq(labels[0].text, "Defense %d of %d (Watch)" % [DefenseData.START, DefenseData.CAP])
	var buttons := map.find_children("DefendButton", "", true, false)
	assert_eq(buttons.size(), 1)
	assert_eq(buttons[0].text, "Raise (%d gold)" % DefenseData.COST)
	assert_false(buttons[0].disabled)
	buttons[0].pressed.emit()
	assert_eq(map.orders.defend_index(cap), 0, "one click queues it")
	map.select_province(cap)
	buttons = map.find_children("DefendButton", "", true, false)
	assert_true(buttons[0].disabled, "once ordered it can't be ordered twice")
	assert_eq(map.find_children("DefenseLabel", "", true, false)[0].text, "Defense %d of %d (Watch) · %d next turn" % [
		DefenseData.START, DefenseData.CAP, DefenseData.START + 1])
	if map.regions.has(cap) and map.regions[cap].defense_chip != null:
		assert_eq(map.regions[cap].defense_chip.label.text, "%d > %d" % [DefenseData.START, DefenseData.START + 1], "the shield on the map follows the order")
	map.select_province(s.find_faction(CLANS).capital)
	assert_true(map.find_children("DefendButton", "", true, false).is_empty(), "never on a rival's land")
	map.free()


func test_the_codex_says_it_in_one_line_first() -> void:
	var text := RulesCodex.text("province_defense")
	assert_true(text.begins_with("Every province you own keeps a levy of up to %d weak defenders" % DefenseData.CAP), text)
	assert_true(text.contains("%d gold raises it by 1" % DefenseData.COST))


# --- the switch ---------------------------------------------------------------------------------------------

func test_new_games_play_it_by_the_one_switch_and_older_configs_do_not() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	assert_eq(screen.defense_on(), DefenseRules.DEFAULT, "the screen starts as the switch says")
	assert_eq(screen.config().get("defense", false), DefenseRules.DEFAULT)
	screen.set_defense(false)
	assert_false(screen.config().has("defense"), "off, the config is what it always was")
	for mode in ["off", "levies", "strong", "delay"]:
		screen.set_defense_mode(mode)
		var picked: Dictionary = screen.config()
		assert_eq(NewGameScreen.mode_of(picked), mode, "the picker's choice reaches the game's config")
		assert_eq(picked.get("defense_strong", false), mode == "strong")
		assert_eq(picked.get("defense_delay", false), mode == "delay")
	screen.free()
	assert_eq(NewGameScreen.quick_start_config().get("defense", false), DefenseRules.DEFAULT, "Quick start too")
	var config := {"players": [CROWN, CLANS], "seed": 3}
	assert_false(GameScreen.starting_state(config).defense, "a config that doesn't ask for it (an old save's, a test's) plays without")
	config["defense"] = true
	var s := GameScreen.starting_state(config)
	assert_true(s.defense)
	var session := GameSession.new(s, [CROWN, CLANS], 3)
	assert_eq(SaveGame.config_for(session, 3).get("defense"), true, "a rematch keeps it")


# --- design B, off by default: a beaten levy delays the capture a turn ----------------------------------------

func _delay_game() -> GameState:
	var s := _game({"defense_delay": true})
	assert_true(DefenseRules.delays(s))
	return s


func test_design_b_is_off_unless_asked_for() -> void:
	var s := _game()
	assert_false(s.defense_delay)
	assert_false(s.to_dict().has("defense_delay"))
	assert_eq(DefenseRules.cap(s, s.find_province("westwatch")), DefenseData.CAP)
	assert_false(GameState.create(7, [CROWN, CLANS], {"defense_delay": true}, {}, []).defense_delay, "never without province defense itself")


func test_design_b_beating_a_levy_contests_the_province_and_takes_it_a_turn_later() -> void:
	var s := _delay_game()
	_own(s, "westwatch", CROWN, 1)
	s.armies = s.armies.filter(func(a): return a.owner != CROWN)
	var host := _army(s, CLANS, "stonegate", 6)
	var r := _turn(s, {CLANS: [MoveOrder.new(host.id, "westwatch")]})
	var p: Province = r.new_state.find_province("westwatch")
	assert_eq(p.owner, CROWN, "beaten, not taken")
	assert_eq(DefenseRules.contester(r.new_state, p), CLANS)
	assert_eq(_events(r, "province_contested").size(), 1)
	assert_true(_events(r, "captured").is_empty())
	assert_eq(TurnResolver.income_of(r.new_state, CROWN).by_province.get("westwatch", 0), p.income, "the owner still earns it")
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(r.new_state.to_dict())), [])
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(r.new_state.to_dict()), "it saves and loads")
	var report := {"events": r.events, "turn": r.new_state.current_turn}
	var theirs: Array = ChronicleModel.build(report, r.new_state, CLANS).filter(func(c): return String(c.headline).contains("not yours yet"))
	assert_eq(theirs.size(), 1, "the winner's battle card carries it")
	assert_true(String(theirs[0].headline).contains("not yours yet"), theirs[0].headline)
	assert_true(String(theirs[0].detail).begins_with("Yours at the end of turn"), theirs[0].detail)
	var owners: Array = ChronicleModel.build(report, r.new_state, CROWN).filter(func(c): return String(c.headline).contains("is contested"))
	assert_eq(owners.size(), 1)
	assert_true(String(owners[0].detail).begins_with("Drive "), owners[0].detail)
	assert_eq(String(DefenseRules.check_raise(r.new_state, CROWN, "westwatch").get("code", "")), "contested", "a raise would come too late")
	var picked := BattleOfTheTurn.pick(r.events, CLANS, r.new_state)
	assert_true(String(BattleOfTheTurn.highlight(picked, CLANS, r.new_state).result).contains("contested: yours at the end of turn"))
	assert_true(String(BattleOfTheTurn.highlight(BattleOfTheTurn.pick(r.events, CROWN, r.new_state), CROWN, r.new_state).result).contains("Drive them out"))
	assert_eq(int(owners[0].rank), int(ChronicleModel.RANKS["needs_you"]), "it needs the owner: top of the list")
	var chip := DefenseChip.make(r.new_state, "westwatch", CLANS)
	assert_true(chip != null and chip.label.text.contains("1 turn"), "the plate counts down")
	chip.free()
	var r2 := _turn(r.new_state)
	var p2: Province = r2.new_state.find_province("westwatch")
	assert_eq(p2.owner, CLANS, "the army stayed: it falls")
	assert_true(p2.contested.is_empty())
	assert_eq(String(_events(r2, "captured")[0].cause), "held_a_turn")


func test_design_b_the_claim_lapses_when_the_army_leaves_or_is_driven_out() -> void:
	var s := _delay_game()
	_own(s, "westwatch", CROWN, 1)
	s.armies = s.armies.filter(func(a): return a.owner != CROWN)
	var host := _army(s, CLANS, "stonegate", 6)
	var after: GameState = _turn(s, {CLANS: [MoveOrder.new(host.id, "westwatch")]}).new_state
	var left := _turn(after, {CLANS: [MoveOrder.new(host.id, "stonegate")]})
	assert_eq(left.new_state.find_province("westwatch").owner, CROWN, "it marched off: nothing lost but the levy")
	assert_true(left.new_state.find_province("westwatch").contested.is_empty())
	var relief := _army(after, CROWN, "crownkeep", 14)
	var driven := _turn(after, {CROWN: [MoveOrder.new(relief.id, "westwatch")]})
	var p: Province = driven.new_state.find_province("westwatch")
	if driven.new_state.find_army(host.id) == null:
		assert_eq(p.owner, CROWN, "the owner came back and won")
		assert_true(p.contested.is_empty())


func test_design_b_open_land_stops_at_the_natural_level_and_a_fort_does_not() -> void:
	var s := _delay_game()
	var open := _own(s, "westwatch", CROWN, DefenseData.NATURAL)
	assert_false(open.has_fort or open.is_capital)
	assert_eq(DefenseRules.cap(s, open), DefenseData.NATURAL)
	assert_eq(String(DefenseRules.check_raise(s, CROWN, "westwatch").get("code", "")), "defense_full")
	var cap := s.find_province(s.find_faction(CROWN).capital)
	assert_eq(DefenseRules.cap(s, cap), DefenseData.CAP)
	assert_true(DefenseRules.check_raise(s, CROWN, cap.id).is_empty())


func test_design_b_the_computer_stays_to_take_what_it_contests() -> void:
	var s := _delay_game()
	_own(s, "westwatch", CROWN, 1)
	s.armies = s.armies.filter(func(a): return a.owner != CROWN)
	var host := _army(s, CLANS, "stonegate", 6)
	var after: GameState = _turn(s, {CLANS: [MoveOrder.new(host.id, "westwatch")]}).new_state
	var moves := _plan(after, CLANS).filter(func(o): return o is MoveOrder and o.army_id == host.id)
	assert_true(moves.is_empty(), "it holds where it stands")
	var fc := Forecast.move(s, CLANS, MoveOrder.new(host.id, "westwatch"))
	assert_true(String(fc.text).contains("contested"), fc.text)


func test_design_b_a_fort_is_not_delayed_twice() -> void:
	var s := _delay_game()
	var p := _own(s, "westwatch", CROWN, 1)
	assert_true(DefenseRules.delay_line(s, p).contains("contested"))
	p.fort_level = 1
	assert_eq(DefenseRules.delay_line(s, p), "", "its walls are the delay: beating the levy inside takes it")


# --- stronger levies, off by default ---------------------------------------------------------------------------

func test_stronger_levies_are_off_unless_asked_for_and_then_a_full_levy_stops_a_small_raid() -> void:
	assert_false(_game().defense_strong)
	var s := _game({"defense_strong": true})
	assert_true(DefenseRules.strong(s))
	_own(s, "westwatch", CROWN, DefenseData.CAP)
	var levy := DefenseRules.levy(s, "westwatch")
	assert_eq(levy.units[0].type.hp, int(DefenseData.STRONG_STATS.hp))
	assert_eq(DefenseRules.levy(_game(), s.find_faction(CROWN).capital).units[0].type.hp, int(DefenseData.STATS.hp), "the plain levy is unchanged")
	var raiders := _army(s, CLANS, "stonegate", 2)
	var odds := Forecast.battle_odds(s, CLANS, [raiders.id], "westwatch")
	assert_true(float(odds.win_rate) < 0.2, "two raiders lose to a full levy: %s" % odds.win_rate)
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), [])
	assert_true(back.defense_strong, "it saves and loads")
