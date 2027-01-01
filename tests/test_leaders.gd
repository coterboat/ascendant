extends "res://tests/test_case.gd"
## 12-31, named leaders (data/leaders.gd, rules/leader_rules.gd): a signature each while they live, two mandates of their own. Off unless asked.

const Simulator := preload("res://tools/autoplay/simulator.gd")
const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const ALL := {"rulers": true, "paths": true, "sieges": true, "magic": true, "independents": true, "fog": true, "land_win": true,
	"officers": true, "led_march": true, "deep_research": true, "oath_track": true}
const PLAIN := {"rulers": true, "sieges": true}


func _game(builds: Dictionary, flags: Dictionary = PLAIN, seats: Array = [CROWN, CLANS], leaders: bool = true) -> GameState:
	var errors := []
	var s := GameState.create(23, seats, flags.merged({"leaders": leaders}, true), builds, errors)
	assert_eq(errors, [])
	return s


func _b(ruler: String, mandates: Array = []) -> Dictionary:
	return {"ruler": ruler, "mandates": mandates}


func _army(s: GameState, fid: String) -> Army:
	return s.armies.filter(func(a): return a.owner == fid and a.ruler == null and not a.units.is_empty())[0]


func _ruler(s: GameState, fid: String) -> Army:
	return RulerRules.ruler_army(s, fid)


func _kill_ruler(s: GameState, fid: String) -> void:
	s.armies.erase(_ruler(s, fid))
	s.find_faction(fid).ruler_status = RulerRules.DEAD
	s.find_faction(fid).successor_turn = s.current_turn + 3


## A province next to `fid`'s capital that isn't its own, emptied, plain land held by `owner`.
func _next_door(s: GameState, fid: String, owner: String) -> Province:
	var home := s.find_province(s.find_faction(fid).capital)
	var p: Province = home.neighbors.map(func(id): return s.find_province(id)).filter(func(x): return x.owner != fid and not x.is_capital)[0]
	s.armies = s.armies.filter(func(a): return a.location != p.id)
	p.owner = owner
	p.has_fort = false
	p.fort_level = 0
	p.walls = 0
	p.landmark = ""
	p.prize = ""
	p.terrain = "plains"
	return p


# --- the switch --------------------------------------------------------------------------------------

func test_the_table_is_whole() -> void:
	assert_eq(LeaderData.LEADERS.size(), 6)
	var seen := {}
	for r in RulerRules.all_rulers():
		var l := LeaderRules.data(r.id)
		assert_false(l.is_empty(), r.id)
		assert_eq(l.own.size(), 2, r.id)
		for mid in l.own:
			assert_false(seen.has(mid), "%s is one leader's own" % mid)
			seen[mid] = true
			var md := RulerRules.mandate_data(mid)
			assert_false(md.is_empty(), mid)
			assert_true(RulesCodex.ENTRIES.has(String(md.codex)), "a codex page for %s" % mid)
			assert_true(String(md.faction) in ["", r.faction], mid)
	for m in LeaderData.MANDATES:
		assert_eq(LeaderRules.owner_of(m.id), String(m.leader), m.id)
	for k in LeaderData.PARTS:
		assert_true(RulesCodex.ENTRIES.has(String(LeaderData.PARTS[k].codex)), k)


func test_off_is_the_game_as_it_was() -> void:
	for seats in [[CROWN, CLANS], [CROWN, WAKE]]:
		var s := _game({}, PLAIN, seats, false)
		assert_false(s.leaders)
		assert_false(s.to_dict().has("leaders"))
		for f in s.factions:
			assert_eq(LeaderRules.signature_of(s, f.id), "")
			assert_eq(LeaderRules.panel_line(s, f.id), "")
			assert_eq(LeaderRules.sleeps_text(s, f.id), "")
			assert_true(RulerRules.available_mandates(f.id, s).has(RulerRules.SWORN_VASSALS))
			for m in LeaderData.MANDATES:
				assert_false(RulerRules.available_mandates(f.id, s).has(m.id), m.id)
				if m.faction == f.id:
					assert_false(RulerRules.build_errors(f.id, _b(m.leader, [m.id])).is_empty(), "%s is not sold" % m.id)
					assert_eq(String(RulerRules.sacrifice_check(s, f.id, m.id).get("code", "")), "leader_mandate")
	assert_false(NewGameScreen.quick_start_config().has("leaders"), "Quick start leaves it off")


func test_it_needs_rulers() -> void:
	assert_false(_game({}, {"sieges": true}, [CROWN, CLANS]).leaders)


func test_a_save_and_a_view_and_a_rematch_carry_it() -> void:
	var s := _game({CROWN: "warrior_king"}, ALL)
	assert_true(GameState.from_dict(s.to_dict()).leaders)
	assert_eq(GameState.from_dict(s.to_dict()).to_dict(), s.to_dict())
	assert_true((FogRules.build_view(s, CROWN).view as GameState).leaders)
	assert_true(s.deep_copy([]).leaders)


# --- who may buy what --------------------------------------------------------------------------------

func test_own_mandates_are_sold_to_their_leader_only() -> void:
	for rid in LeaderData.LEADERS:
		var fid := String(RulerRules.ruler_data(rid).faction)
		var list := RulerRules.available_mandates(fid, null, rid)
		assert_eq(list.slice(0, 2), LeaderData.LEADERS[rid].own, "its own come first")
		assert_false(list.has(RulerRules.SWORN_VASSALS))
		for other in LeaderData.LEADERS:
			for mid in LeaderData.LEADERS[other].own:
				if RulerRules.ruler_data(other).faction != fid:
					continue
				var errors := RulerRules.build_errors(fid, _b(rid, [mid]), true)
				assert_eq(errors.is_empty(), other == rid, "%s with %s: %s" % [rid, mid, errors])
				var s := _game({fid: _b(rid)}, PLAIN, [fid, CROWN if fid != CROWN else CLANS])
				var refusal := RulerRules.sacrifice_check(s, fid, mid)
				assert_eq(refusal.is_empty(), other == rid, "%s for %s: %s" % [rid, mid, refusal])
				if other != rid:
					assert_true(String(refusal.reason).contains("own mandate"), String(refusal.reason))
	assert_false(RulerRules.build_errors(CLANS, _b("fang_chieftain", ["sworn_vassals"]), true).is_empty())


func test_every_preset_is_legal_and_so_is_what_it_would_sacrifice_for() -> void:
	for fid in [CROWN, CLANS, WAKE]:
		for p in RulerRules.presets_for(fid, true):
			assert_eq(RulerRules.build_errors(fid, String(p.id), true), [], p.id)
			var s := _game({fid: String(p.id)}, PLAIN, [fid, CROWN if fid != CROWN else CLANS])
			assert_eq(String(AIPlayer.preset_for(s, fid).id), String(p.id), "the computer knows its plan")
			var own: Array = LeaderData.LEADERS[p.ruler].own
			assert_true((p.mandates + p.ai_sacrifices).any(func(m): return own.has(m)), "%s uses its leader" % p.id)
			for mid in p.ai_sacrifices:
				assert_ne(String(RulerRules.sacrifice_check(s, fid, mid).get("code", "")), "leader_mandate", "%s: %s" % [p.id, mid])


func test_research_never_gives_another_leaders_own() -> void:
	var s := _game({CLANS: _b("thornmane_avatar")}, ALL)
	assert_eq(LeaderRules.granted(s, CLANS, "muster_grounds"), "veteran_levies")
	assert_eq(LeaderRules.granted(s, CLANS, "feast_of_victory"), "feast_of_victory")
	s.leaders = false
	assert_eq(LeaderRules.granted(s, CLANS, "muster_grounds"), "muster_grounds")
	assert_eq(LeaderRules.granted_to("fang_chieftain", "muster_grounds"), "muster_grounds")
	assert_eq(LeaderRules.granted_to("half_death", "tallow_levy"), "iron_discipline")
	s = _game({CLANS: _b("thornmane_avatar")}, ALL)
	s.find_faction(CLANS).researched = [{"node": "d_beasts_horn_of_the_hundred_clans", "turn": 1}]
	var given := DeepResearch.granted_mandates(s, CLANS)
	assert_false(given.has("muster_grounds"), str(given))
	LeaderRules.show_for(s)
	assert_true(String(DeepResearch.node("d_beasts_horn_of_the_hundred_clans").text).contains("Veteran Levies"))
	assert_eq(String(DeepResearch.node("d_beasts_horn_of_the_hundred_clans").effects.mandate), "muster_grounds", "words only")
	LeaderRules.shown = {}
	assert_true(String(DeepResearch.node("d_beasts_horn_of_the_hundred_clans").text).contains("Muster Grounds"))


# --- the Crown ---------------------------------------------------------------------------------------

func test_knights_oath() -> void:
	var s := _game({CROWN: "warrior_king"}, ALL)
	var a := _army(s, CROWN)
	var plain := OfficerRules.command_of(a.commander)
	assert_eq(LeaderRules.commands(s, a), plain + LeaderData.OATH_UNITS)
	assert_eq(LeaderRules.oath_morale(s, CROWN), 0, "one or the other")
	_kill_ruler(s, CROWN)
	assert_eq(LeaderRules.commands(s, a), plain, "asleep")
	s = _game({CROWN: "warrior_king"})
	assert_eq(LeaderRules.oath_morale(s, CROWN), 1)
	assert_eq(_fight(s, CLANS, CROWN).morale.get(LeaderRules.OATH, 0), 1, "without hired commanders it is morale")
	s = _game({CROWN: "regents_court"})
	assert_false(_fight(s, CLANS, CROWN).morale.has(LeaderRules.OATH), "Corvane's alone")


func test_kings_levy() -> void:
	var s := _game({CROWN: _b("aurel_king", ["kings_levy"])})
	assert_eq(RulerRules.recruit_price(s, CROWN, TurnResolver.recruitable_type(s.find_faction(CROWN), "knights")), 16)
	assert_eq(RulerRules.recruit_price(s, CROWN, TurnResolver.recruitable_type(s.find_faction(CROWN), "spearmen")), 8, "only Knights")


func test_the_sunstone_heals_the_forts_next_door() -> void:
	var s := _game({CROWN: "regents_court"})
	var fort := _next_door(s, CROWN, CROWN)
	fort.has_fort = true
	fort.fort_level = 2
	var a := _army(s, CROWN)
	a.location = fort.id
	a.units[0].current_hp = 1
	var cold := s.deep_copy([])
	cold.leaders = false
	RulerRules.apply_mending_light(cold, CROWN)
	assert_eq(cold.find_army(a.id).units[0].current_hp, 1, "off: only where it stands")
	var info := RulerRules.apply_mending_light(s, CROWN)
	assert_true(a.units[0].current_hp > 1)
	assert_true(RulerRules.mending_text(s, CROWN, info, "Crownkeep").contains("Sunstone"))
	fort.has_fort = false
	fort.fort_level = 0
	assert_eq(LeaderRules.mending_places(s, CROWN, _ruler(s, CROWN).location).size(), 1, "a fort, not any land")


func test_open_court() -> void:
	for deep in [true, false]:
		var flags := ALL.duplicate()
		if not deep:
			flags.erase("deep_research")
			flags.erase("oath_track")
		var s := _game({CROWN: _b("ever_regent", ["open_court"])}, flags)
		var fort := _next_door(s, CROWN, CROWN)
		var at_home := int(AscensionRules.research_rate(s, CROWN).rate)
		_ruler(s, CROWN).location = fort.id
		var out := int(AscensionRules.research_rate(s, CROWN).rate)
		assert_eq(at_home - out, 2, "deep %s: no fort, no court" % deep)
		fort.has_fort = true
		fort.fort_level = 1
		assert_eq(int(AscensionRules.research_rate(s, CROWN).rate), at_home, "deep %s: any fort of yours" % deep)
	var bare := _game({CROWN: _b("ever_regent", ["open_court"])})
	var cap := bare.find_faction(CROWN).capital
	assert_true(RulerRules.province_income_parts(bare, cap).mods.any(func(m): return m.key == "open_court" and m.value == 2), "gold without research")


func test_fealty_by_law_is_every_other_turn_and_never_a_fort() -> void:
	var s := _game({CROWN: _b("ever_regent", ["fealty_by_law"])})
	s.armies = s.armies.filter(func(a): return not a.owner.is_empty())
	var got := []
	for t in 4:
		var said := Forecast.vassal(s, CROWN)
		var out := TurnResolver.resolve(s, {}, 5)
		var joins: Array = out.events.filter(func(e): return e.type == "vassal_joined")
		got.append(joins.size())
		if joins.is_empty():
			assert_true(String(said.text).contains("every other turn"), String(said.text))
		else:
			assert_true(String(joins[0].text).contains("Fealty by Law"), String(joins[0].text))
			assert_eq(String(joins[0].provinces[0]), String(said.province), "as forecast")
			assert_false(LeaderRules.never_by_law(s.find_province(String(joins[0].provinces[0]))))
		s = out.new_state
	assert_eq(got, [0, 1, 0, 1])


# --- battles -----------------------------------------------------------------------------------------

## `attacker`'s army and ruler against `defender`'s on open ground: {"defense" (the attacker's first part log), "morale", "report"}.
func _fight(s: GameState, attacker: String, defender: String, with_ruler: bool = true, terrain: String = "plains") -> Dictionary:
	var p := _next_door(s, defender, defender)
	p.terrain = terrain
	var sides := []
	for fid in [attacker, defender]:
		var armies: Array = s.armies.filter(func(a): return a.owner == fid and (with_ruler or a.ruler == null) and not (a.units.is_empty() and a.ruler == null))
		sides.append({"faction": fid, "armies": armies})
	var r := AutoBattleResolver.fight(sides, {"kind": "province", "province": p, "provinces": [p.id], "defender": defender, "state": s}, SeededRNG.new(5), true)
	var out := {"parts": {}, "morale": {}, "report": r.result.get("report", {}), "log": r.log}
	for e in r.log.events:
		if String(e.get("t", "")) == "attack":
			for k in e.defense.parts:
				out.parts["%d|%s" % [int(r.log.fighters[int(e.to)].side), k]] = int(e.defense.parts[k])
	for sd in r.sides:
		for m in sd.morale_log:
			out.morale.merge(m.parts, false)
	return out


func test_the_wild_walks() -> void:
	var s := _game({CLANS: "beast_god_unbound"})
	var f := _fight(s, CLANS, CROWN)
	assert_eq(int(f.parts.get("0|" + LeaderRules.WILD, 0)), 2, "cover for an attacker: %s" % str(f.parts))
	assert_false(f.parts.has("1|" + LeaderRules.WILD))
	assert_eq(BattleLog.validate(f.log), [])
	assert_false(_fight(_game({CLANS: "beast_god_unbound"}), CLANS, CROWN, false).parts.has("0|" + LeaderRules.WILD), "only where he fights")
	assert_false(_fight(_game({CLANS: "beast_god_unbound"}, PLAIN, [CROWN, CLANS], false), CLANS, CROWN).parts.has("0|" + LeaderRules.WILD), "off")
	assert_false(_fight(_game({CLANS: "clan_moot"}), CLANS, CROWN).parts.has("0|" + LeaderRules.WILD), "the Fang has another")
	assert_eq(LeaderRules.wild_defense(2), 0, "a forest gives it already")
	assert_true(BattleExplain.part_name(f.log, LeaderRules.WILD).contains("Wild Walks"))


func test_old_fear() -> void:
	var s := _game({CLANS: _b("thornmane_avatar", ["old_fear"])})
	assert_eq(RulerRules.dread_value(s, CLANS), RulerRules.live_ability_value(s, CLANS, "dread") + 1)
	_kill_ruler(s, CLANS)
	assert_eq(RulerRules.dread_value(s, CLANS), 0, "asleep")


func test_red_raid() -> void:
	var s := _game({CLANS: _b("fang_chieftain", ["red_raid"])})
	var theirs := _army(s, CROWN)
	var p := _next_door(s, CLANS, CROWN)
	if not s.armies.has(theirs):
		s.armies.append(theirs)
	theirs.location = p.id
	var ours := _army(s, CLANS)
	while ours.units.size() < 30:
		ours.units.append(Unit.new(ours.units[0].type, CLANS))
	var lost: int = theirs.units.size() + (1 if theirs.commander != null else 0)
	for with_fang in [true, false]:
		var orders := [MoveOrder.new(ours.id, p.id)]
		if with_fang:
			orders.append(MoveOrder.new(_ruler(s, CLANS).id, p.id))
		var out := TurnResolver.resolve(s, {CLANS: orders}, 5)
		var fights: Array = out.events.filter(func(e): return e.type == "battle")
		assert_eq(fights.size(), 1, str(out).left(1500))
		if fights.is_empty():
			continue
		assert_eq(int(fights[0].numbers.get("red_raid", 0)), lost * 2 if with_fang else 0)
		assert_eq(String(fights[0].text).contains("Red Raid"), with_fang)


func test_the_warband_answers() -> void:
	var s := _game({CLANS: "clan_moot"}, ALL)
	var fang := _ruler(s, CLANS)
	var land: Province = s.provinces.filter(func(p): return p.owner == CLANS and not p.is_capital)[0] if s.provinces.any(func(p): return p.owner == CLANS and not p.is_capital) \
		else _next_door(s, CLANS, CLANS)
	fang.location = land.id
	s.find_faction(CLANS).gold = 500
	var kind := s.find_faction(CLANS).commander_type.id
	var order := RecruitOrder.new(kind, RecruitOrder.AT_RULER)
	assert_eq(TurnResolver.check_recruit(s, CLANS, order, 500), {})
	var priced: Array = TurnResolver.price_recruits(s, CLANS, [order, RecruitOrder.new(kind, RecruitOrder.AT_RULER)]).results
	assert_true(priced[0].ok)
	assert_eq(String(priced[0].province), land.id)
	assert_false(priced[1].ok, "one commander a turn, as ever")
	var out := TurnResolver.resolve(s, {CLANS: [order]}, 5)
	assert_true(out.new_state.armies.any(func(a): return a.owner == CLANS and a.location == land.id and a.commander != null), str(out.events.map(func(e): return e.text)).left(600))
	s.leaders = false
	assert_eq(String(TurnResolver.check_recruit(s, CLANS, order, 500).code), "commander_with_ruler", "off")


# --- the Candlewake ----------------------------------------------------------------------------------

func test_the_waking_step() -> void:
	for named in [true, false]:
		var s := _game({WAKE: "the_long_procession"}, PLAIN, [WAKE, CROWN], named)
		var p := _next_door(s, WAKE, CROWN)
		var out := TurnResolver.resolve(s, {WAKE: [MoveOrder.new(_ruler(s, WAKE).id, p.id)]}, 5)
		assert_eq(out.new_state.find_province(p.id).owner, WAKE)
		assert_eq(MarkRules.stage_of(out.new_state, WAKE, MarkRules.end_clock(s) - int(out.new_state.marks[p.id].mark.since_turn)), 3 if named else 1)
		assert_eq(WickRules.harbour(out.new_state, WAKE, p.id), named)
	var t := _game({WAKE: "the_long_procession"}, PLAIN, [WAKE, CROWN])
	var q := _next_door(t, WAKE, CROWN)
	var without := TurnResolver.resolve(t, {WAKE: [MoveOrder.new(_army(t, WAKE).id, q.id)]}, 5)
	assert_false(WickRules.harbour(without.new_state, WAKE, q.id), "he has to be there")


func test_the_dead_walk() -> void:
	var s := _game({WAKE: _b("half_death", ["the_dead_walk"])}, ALL, [WAKE, CROWN])
	var a := _army(s, WAKE)
	a.commander = null
	_ruler(s, WAKE).location = _next_door(s, WAKE, WAKE).id
	assert_false(OfficerRules.needs_leader(s, a))
	var plain := s.deep_copy([])
	plain.find_faction(WAKE).mandates.clear()
	assert_true(OfficerRules.needs_leader(plain, plain.find_army(a.id)))
	assert_eq(int(_fight(s, WAKE, CROWN, false).morale.get(LeaderRules.UNLED, 0)), 2)
	# 1 Jan: paid in wax, the horde still marches unled, but it keeps the weakness it was given: it breaks when its leaders die
	var wax := _game({WAKE: _b("half_death", ["the_dead_walk"])}, ALL.merged({"harvest": "procession_wax"}, true), [WAKE, CROWN])
	assert_true(WaxRules.is_waxen(wax, WAKE) and LeaderRules.marches_unled(wax, WAKE))
	assert_eq(int(_fight(wax, WAKE, CROWN, false).morale.get(LeaderRules.UNLED, 0)), 0)
	assert_true(LeaderRules.now_line(wax, WAKE, "the_dead_walk").contains("no morale"))


func test_stopped_clocks() -> void:
	var s := _game({WAKE: _b("half_death", ["stopped_clocks"])}, PLAIN, [WAKE, CROWN])
	var p := _next_door(s, WAKE, CROWN)
	p.income = 5
	s.find_faction(CROWN).mandates.clear()
	var parts := RulerRules.province_income_parts(s, p.id)
	assert_eq(int(parts.total), 3, str(parts))
	assert_true(LeaderRules.stopped_places(s, WAKE).has(p.id))
	assert_true(Breakdown.province_income(s, p.id).lines.any(func(l): return String(l.label) == "Stopped Clocks"))
	p.income = 10
	var told: Array = TurnResolver.resolve(s, {}, 5).events.filter(func(e): return e.type == "income" and String(e.factions[0]) == CROWN)
	assert_true(String(told[0].text).contains("Stopped Clocks -"), String(told[0].text))
	assert_eq(FogRules.learn({}, CROWN, told, s)[WAKE].mandates, ["stopped_clocks"], "the one robbed learns what did it")
	p.income = 1
	assert_eq(int(RulerRules.province_income_parts(s, p.id).total), 0, "never below nothing")
	p.income = 5
	_kill_ruler(s, WAKE)
	assert_eq(int(RulerRules.province_income_parts(s, p.id).total), 5, "asleep")


func test_mother_tallow_shelters_and_her_lamps() -> void:
	var s := _game({WAKE: _b("mother_tallow", ["lamps_behind"])}, PLAIN, [WAKE, CROWN])
	var a := _army(s, WAKE)
	var p := _next_door(s, WAKE, CROWN)
	p.owner = ""
	a.location = p.id
	_ruler(s, WAKE).location = p.id
	assert_true(LeaderRules.shelters(s, a))
	assert_false(WickRules.harbour(s, WAKE, p.id), "nobody's land is no harbour")
	assert_true(WickRules.forecast_line(s, a).contains("Mother Tallow"), WickRules.forecast_line(s, a))
	_kill_ruler(s, WAKE)
	assert_false(LeaderRules.shelters(s, a), "asleep")
	p.owner = WAKE
	s.current_turn = 5
	s.marks[p.id] = {"mark": {"faction": WAKE, "since_turn": 6}, "scar": {}}
	assert_true(LeaderRules.lamp_harbour(s, WAKE, p.id), "the turn it is taken, leader or none")
	s.current_turn = 7
	assert_true(LeaderRules.lamp_harbour(s, WAKE, p.id))
	s.current_turn = 8
	assert_false(LeaderRules.lamp_harbour(s, WAKE, p.id))


# --- words -------------------------------------------------------------------------------------------

func test_the_words_say_it_sleeps() -> void:
	var s := _game({CLANS: "beast_god_unbound"})
	assert_true(LeaderRules.panel_line(s, CLANS).begins_with("Signature: The Wild Walks. "), LeaderRules.panel_line(s, CLANS))
	_kill_ruler(s, CLANS)
	assert_true(LeaderRules.panel_line(s, CLANS).contains("sleeps until the successor"))
	assert_true(LeaderRules.sleeps_text(s, CLANS).contains("the Wild Walks"))


func test_the_codex_page_names_the_seated_leaders() -> void:
	var two := RulesCodex.text_for("leaders", [CROWN, CLANS])
	assert_true(two.contains("Great Thornmane: The Wild Walks"), two)
	assert_false(two.contains("Half-Death") or two.contains("{"), two)
	assert_true(RulesCodex.text_for("leaders", [CROWN, CLANS, WAKE]).contains("Half-Death"))


func test_every_own_mandate_says_what_it_does_now() -> void:
	for m in LeaderData.MANDATES:
		var fid := String(m.faction)
		var s := _game({fid: _b(m.leader, [m.id])}, ALL, [fid, CROWN if fid != CROWN else CLANS])
		for alive in [true, false]:
			if not alive:
				_kill_ruler(s, fid)
			var now := Forecast.mandate_now(s, fid, m.id, [], fid)
			assert_false(now.is_empty() or now.contains("{") or now.contains("%"), "%s: %s" % [m.id, now])
		s = _game({fid: _b(m.leader)}, ALL, [fid, CROWN if fid != CROWN else CLANS])
		assert_true(RulerRules.sacrifice_check(s, fid, m.id).is_empty(), m.id)
		assert_false(Forecast.sacrifice(s, fid, m.id, []).is_empty(), m.id)


func test_the_new_game_screen_offers_it_and_the_cards_say_it() -> void:
	var screen := NewGameScreen.new()
	assert_false(screen.config().has("leaders"), "off from the start")
	screen.set_leaders(true)
	assert_true(screen.config().leaders)
	screen.set_rulers(false)
	assert_false(screen.config().has("leaders"), "it needs rulers")
	screen.set_all_systems(true)
	assert_false(screen.config().has("leaders"))
	screen.prefill({"players": [CROWN, CLANS], "rulers": true, "leaders": true})
	assert_true(screen.config().leaders, "a rematch keeps it")
	screen.free()
	var build := BuildScreen.new()
	build.begin({"players": [CLANS, CROWN], "seed": 7, "rulers": true, "leaders": true, "ai": {CROWN: "normal"}})
	assert_eq(String((build.find_child("Signature_thornmane_avatar", true, false) as Label).text), LeaderRules.card_line("thornmane_avatar"))
	assert_eq(build.ruler_id, "fang_chieftain")
	assert_true(build.mandate_checks.has("red_raid") and not build.mandate_checks.has("old_fear"))
	assert_true(build.select_ruler("thornmane_avatar"))
	assert_true(build.mandate_checks.has("old_fear") and not build.mandate_checks.has("red_raid"))
	assert_eq(build.mandates, ["iron_discipline"], "what he can't take leaves the build")
	assert_true(build.set_mandate("old_fear", true))
	var done := []
	build.finished.connect(func(cfg): done.append(cfg))
	assert_true(build.lock_in())
	assert_eq(done.size(), 1)
	var errors := []
	var s := GameScreen.starting_state(done[0], errors)
	assert_eq(errors, [])
	assert_true(s.leaders and s.find_faction(CLANS).mandates.has("old_fear"))
	build.free()


# --- the computer ------------------------------------------------------------------------------------

func test_whole_computer_games_reject_nothing() -> void:
	for row in [[[CROWN, CLANS], ["warrior_king", "beast_god_unbound"], 3], [[WAKE, CROWN], ["harvest_moot", "regents_court"], 4], [[CLANS, WAKE], ["clan_moot", "ninth_chandlers_vigil"], 5]]:
		var r: Dictionary = Simulator.play_game(int(row[2]), row[0], ["ai", "ai"], 24, Callable(), ALL.merged({"leaders": true, "builds": row[1], "led_march": true, "neutrals": "landmarks"}))
		for key in ["errors", "violations", "script_errors"]:
			assert_eq(r.get(key, []), [], "%s: %s" % [key, row])
		for key in ["rejections"]:  # an order that can no longer stand when the turn resolves (the capital fell) is no rejected order
			assert_eq(r.get(key, {}), {}, "%s: %s" % [key, row])
