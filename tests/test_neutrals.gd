extends "res://tests/test_case.gd"
## 12-22 (docs/cloud-run-1222-neutrals.md): the kinds of neutral holder and the prize provinces. A game made as it ships has
## none of it and saves as before; "varied" places the kinds by the map's shape, alike for every seat; each kind's trait does
## what its line says; a Noonmark pays its owner gold and research and its capture is its own public event; everything saves and
## loads. Expected numbers come from NeutralData, never from this file.

const CROWN := "kingdom"
const CLANS := "beasts"
const HOLDS := IndependentData.FACTION_ID
const Simulator := preload("res://tools/autoplay/simulator.gd")


func _game(set_id: String, seed_value: int = 11, map_id: String = "") -> GameState:
	var errors := []
	var players := [CROWN, CLANS] if MapRegistry.seats(map_id) < 3 else [CROWN, CLANS, "candlewake"]
	var s := GameState.create(seed_value, players, {"independents": true, "neutrals": set_id, "paths": true}, {}, errors, map_id)
	assert_true(s != null, "the game is made: %s" % [errors])
	return s


func _kinds(s: GameState) -> Dictionary:
	var out := {}
	for p in s.provinces:
		if not p.is_capital:
			out[p.id] = p.hold if not p.hold.is_empty() else NeutralData.HOLD
	return out


## `fid` owns `pid`, its garrison gone.
func _give(s: GameState, pid: String, fid: String) -> void:
	var g := s.garrison_at(pid)
	if g != null:
		s.armies.erase(g)
	s.find_province(pid).owner = fid


# --- a game as it ships is untouched --------------------------------------------------------------------

func test_a_game_made_as_it_ships_has_no_kinds_and_no_prizes_and_saves_as_before() -> void:
	var s := _game("")
	assert_false(NeutralRules.in_play(s))
	var d := s.to_dict()
	assert_false(d.has("neutrals"), "no key for the set")
	for p in d.provinces:
		assert_false(p.has("hold") or p.has("prize"), "%s saves no hold and no prize" % p.id)
	for p in s.provinces:
		var g := s.garrison_at(p.id)
		if g != null:
			assert_eq(g.units.map(func(u): return u.type.id), IndependentData.garrison_units(p.terrain, p.income), "%s: the Free Hold of always" % p.id)
		assert_eq(NeutralRules.line(s, p), "", "nothing to say about %s" % p.id)
		assert_eq(NeutralRules.income_parts(s, p), [])
	var plain := GameState.new(11)
	assert_true(plain.setup_independents())
	assert_eq(JSON.stringify(plain.to_dict()), JSON.stringify(GameState.create(11, [CROWN, CLANS], {"independents": true}).to_dict()),
		"the door every game goes through gives the same bytes with no set named")


func test_a_set_that_is_none_is_refused_in_plain_words() -> void:
	var errors := []
	assert_eq(GameState.create(3, [CROWN, CLANS], {"independents": true, "neutrals": "dragons"}, {}, errors), null)
	assert_true(String(errors[0]).contains("dragons"), "%s" % [errors])


# --- placement -----------------------------------------------------------------------------------------

func test_varied_on_the_twin_isle_puts_each_kind_where_the_rule_says() -> void:
	var k := _kinds(_game(NeutralData.VARIED))
	for pid in ["thornvale", "wildmoor"]:
		assert_eq(k[pid], NeutralData.NOONWATCH, "%s, the crossroads between the capitals, is the Noonmark" % pid)
	for pid in ["stonegate", "blackwood"]:
		assert_eq(k[pid], NeutralData.TOWN, "%s, a fort, is a Hearth Town" % pid)
	for pid in ["highcrag", "ironspike"]:
		assert_eq(k[pid], NeutralData.TOLL, "%s, the poorest province by a capital, has the Toll Company" % pid)
	for pid in ["greenglade", "deepwood"]:
		assert_eq(k[pid], NeutralData.DEN, "%s, the richest forest away from the capitals, is the Den" % pid)
	for pid in ["westwatch", "ebonpeak", "rivermarch", "bloodfen"]:
		assert_eq(k[pid], NeutralData.HOLD, "%s stays a Free Hold" % pid)


func test_varied_on_noonfork_puts_the_noonmarks_in_the_middle_ring() -> void:
	var s := _game(NeutralData.VARIED, 5, "noonfork")
	var k := _kinds(s)
	for third in MapRegistry.Noonfork.THIRDS:
		assert_eq(k[third.M], NeutralData.NOONWATCH)
		assert_eq(s.find_province(third.M).prize, NeutralData.NOONMARK)
		assert_eq(k[third.F], NeutralData.TOWN)
		assert_eq(k[third.L], NeutralData.TOLL)
		assert_eq(k[third.S], NeutralData.DEN)
		assert_eq(k[third.R], NeutralData.HOLD)
	var names := {}
	for p in s.provinces:
		if not p.prize.is_empty():
			names[NeutralRules.prize_name(s, p)] = true
	assert_eq(names.size(), 3, "each Noonmark has its own name: %s" % [names.keys()])


func test_every_set_is_alike_for_every_seat_and_shuffled_follows_the_seed() -> void:
	var seen := {}
	for map_id in ["", "noonfork", MapGen.id_for(2, 7), MapGen.id_for(3, 7)]:
		for seed_value in range(1, 13):
			for set_id in [NeutralData.VARIED, NeutralData.SHUFFLED]:
				var plan := NeutralData.plan(map_id, MapRegistry.provinces(map_id), set_id, seed_value)
				assert_eq(JSON.stringify(plan), JSON.stringify(NeutralData.plan(map_id, MapRegistry.provinces(map_id), set_id, seed_value)), "the same again")
				var prizes := 0
				for pid in plan:
					var canon := String(MapRegistry.twin_of(map_id, pid).canon)
					if plan.has(canon):
						assert_eq(plan[pid], plan[canon], "%s on %s is as its twin %s (%s, seed %d)" % [pid, map_id, canon, set_id, seed_value])
					assert_eq(String(plan[pid].prize).is_empty(), String(plan[pid].hold) != NeutralData.NOONWATCH, "a prize is under a Noonwatch, and only there")
					prizes += 0 if String(plan[pid].prize).is_empty() else 1
				assert_true(prizes >= 1, "%s has a prize (%s, seed %d)" % [map_id, set_id, seed_value])
				for row in MapRegistry.provinces(map_id):
					if row.is_capital:
						assert_false(plan.has(String(row.id)), "a capital is never planned")
						var plain := 0
						for n in row.neighbors:
							plain += 1 if plan.has(String(n)) and int(NeutralData.tier(String(plan[String(n)].hold) if String(plan[String(n)].hold) != NeutralData.HOLD else "",
								int(MapRegistry.row(map_id, String(n)).income))) <= 2 else 0
						assert_true(plain >= 1, "%s keeps a first step it can take early (%s on %s, seed %d)" % [row.id, set_id, map_id, seed_value])
				if set_id == NeutralData.SHUFFLED and map_id == "":
					seen[JSON.stringify(plan)] = true
	assert_true(seen.size() >= 3, "twelve seeds deal at least three different Twin Isles (%d)" % seen.size())


# --- rosters and tiers -----------------------------------------------------------------------------------

func test_each_kind_starts_with_its_roster_and_its_tier() -> void:
	var s := _game(NeutralData.VARIED)
	var holds := s.find_faction(HOLDS)
	var tiers := {}
	for p in s.provinces:
		var g := s.garrison_at(p.id)
		if g == null:
			continue
		assert_eq(g.units.map(func(u): return u.type.id), NeutralRules.roster(p), "%s's fighters" % p.id)
		assert_eq(g.commander != null, NeutralData.has_captain(p.hold, p.income))
		var t := NeutralRules.tier(s, p)
		assert_true(t >= 1 and t <= NeutralData.TIER_MAX)
		tiers[p.hold] = t
		assert_true(NeutralRules.line(s, p).contains(NeutralRules.garrison_name(p)), NeutralRules.line(s, p))
		assert_true(NeutralRules.line(s, p).contains("strength %d of %d" % [t, NeutralData.TIER_MAX]), NeutralRules.line(s, p))
		assert_true(NeutralRules.line(s, p).length() < NeutralRules.line(s, p, true).length() and NeutralRules.line(s, p).length() <= 120, "the card's line is short")
	assert_eq(tiers[NeutralData.NOONWATCH], NeutralData.TIER_MAX, "the Noonwatch is the strongest there is")
	assert_true(tiers[NeutralData.TOWN] > tiers[NeutralData.DEN] and tiers[NeutralData.DEN] >= tiers[NeutralData.TOLL])
	assert_eq(s.find_province("thornvale").prize, NeutralData.NOONMARK)
	assert_eq(s.find_province("thornvale").guard, int(NeutralData.PRIZES[NeutralData.NOONMARK].guard) + 2 * NeutralData.GUARD_NEAR,
		"two moves from Crownkeep, so two steps deeper than a guard four moves out")
	assert_eq(s.garrison_at("thornvale").units.size(), s.find_province("thornvale").guard)
	var far := GameState.create(5, [CROWN, CLANS, "candlewake"], {"independents": true, "neutrals": NeutralData.VARIED}, {}, [], "noonfork")
	assert_eq(far.garrison_at("hollowcross").units.size(), int(NeutralData.PRIZES[NeutralData.NOONMARK].guard) + NeutralData.GUARD_NEAR, "three moves out on Noonfork")
	for u in NeutralData.UNIT_TYPES:
		assert_eq(int(u.attack) % 2, 1, "%s: odd attack (FactionData's breakpoints)" % u.id)
		var wall := int(u.defense) + (AutoBattleResolver.SHIELD_WALL_DEFENSE if String(u.trait) == "Shield Wall" else 0)
		assert_true([4, 5, 8, 9, 12, 13].has(wall), "%s: defence %d sits on a breakpoint" % [u.id, wall])
		assert_true(AutoBattleResolver.TRAIT_TEXT.has(String(u.trait)), "%s's trait is one battles know" % u.id)
		assert_true(holds.unit_types.any(func(ut): return ut.id == String(u.id)), "%s is a Free Holds fighter" % u.id)
		assert_true(IndependentData.UNIT_TYPES.any(func(x): return String(x.id) == String(u.look)), "%s wears a Free Holds figure" % u.id)


func test_a_starting_army_cannot_beat_a_noonwatch_and_a_built_up_one_can() -> void:
	var s := _game(NeutralData.VARIED)
	var army: Army = s.armies.filter(func(a): return a.owner == CROWN)[0]
	army.location = "highcrag"
	_give(s, "highcrag", CROWN)
	var odds := Forecast.battle_odds(s, CROWN, [army.id], "thornvale")
	assert_true(float(odds.win_rate) <= 0.05, "the start army against the Noonwatch: %s" % [odds.win_rate])
	var crown := s.find_faction(CROWN)
	for i in 14:
		for ut in crown.unit_types:
			army.units.append(Unit.new(ut, CROWN))
	odds = Forecast.battle_odds(s, CROWN, [army.id], "thornvale")
	assert_true(float(odds.win_rate) >= 0.9, "forty-odd fighters against it: %s" % [odds.win_rate])


# --- the traits ------------------------------------------------------------------------------------------

func test_a_toll_company_takes_gold_from_each_owned_province_next_to_it_while_it_stands() -> void:
	var s := _game(NeutralData.VARIED)
	var cap := RulerRules.province_income_parts(s, "crownkeep")
	var toll: Array = cap.mods.filter(func(m): return m.key == NeutralRules.TOLL_KEY)
	assert_eq(toll.size(), 1, "Crownkeep is next to the Toll Company at Highcrag")
	assert_eq(int(toll[0].value), -NeutralData.TOLL_GOLD)
	assert_eq(int(TurnResolver.income_of(s, CROWN).total), int(cap.total), "the income the turn pays")
	_give(s, "highcrag", CROWN)
	assert_eq(int(RulerRules.province_income_parts(s, "crownkeep").total), int(cap.total) + NeutralData.TOLL_GOLD, "beaten, it takes nothing")
	assert_eq(NeutralRules.tolls_on(s, s.find_province("thornvale")), [], "a neutral neighbour is not tolled and a taken company tolls nobody")


func test_a_den_licks_its_wounds_a_town_gets_one_back_and_a_noonwatch_stands_again() -> void:
	var s := _game(NeutralData.VARIED)
	var den := s.garrison_at("greenglade")
	var town := s.garrison_at("stonegate")
	var noon := s.garrison_at("thornvale")
	var hold := s.garrison_at("westwatch")
	den.units[0].current_hp = 1
	den.units.resize(den.units.size() - 1)
	town.units[0].current_hp = 1
	town.units.resize(town.units.size() - 2)
	town.commander = null
	noon.units[0].current_hp = 1
	noon.units.resize(3)
	noon.commander = null
	hold.units[0].current_hp = 1
	hold.units.remove_at(1)
	var result := TurnResolver.resolve(s, {}, 4, AutoBattleResolver.new())
	var after: GameState = result.new_state
	den = after.garrison_at("greenglade")
	assert_eq(den.units[0].current_hp, den.units[0].type.hp, "the Den's living are whole")
	assert_eq(den.units.size(), NeutralRules.roster(after.find_province("greenglade")).size() - 1, "its fallen stay fallen")
	town = after.garrison_at("stonegate")
	assert_eq(town.units[0].current_hp, 1, "the Town's wounded stay wounded")
	assert_eq(town.units.size(), NeutralRules.roster(after.find_province("stonegate")).size() - 2 + NeutralData.LEAGUE_RETURNS, "one fallen fighter returns")
	assert_eq(town.commander, null, "never the captain")
	noon = after.garrison_at("thornvale")
	var full := NeutralRules.roster(after.find_province("thornvale"))
	var got: Array = noon.units.map(func(u): return u.type.id)
	got.sort()
	full.sort()
	assert_eq(got, full, "the Noonwatch is its whole roster again")
	assert_true(noon.commander != null and noon.units.all(func(u): return u.current_hp == u.type.hp), "whole, the captain too")
	hold = after.garrison_at("westwatch")
	assert_eq(hold.units[0].current_hp, 1, "a Free Hold keeps its wounds")
	assert_eq(hold.units.size(), NeutralRules.roster(after.find_province("westwatch")).size() - 1)
	var mended: Array = result.events.filter(func(e): return e.type == NeutralRules.MENDED)
	assert_eq(mended.map(func(e): return String(e.provinces[0])), ["greenglade", "stonegate", "thornvale"], "three mended, each its own public event")
	for e in mended:
		assert_eq(String(e.codex), NeutralRules.CODEX)
		assert_false(RulesCodex.entry(String(e.codex)).is_empty(), "the event's rule is in the codex")
	assert_eq(int(mended[2].numbers.returned), full.size() - 3 + 1)
	var quiet := TurnResolver.resolve(after, {}, 5, AutoBattleResolver.new())
	assert_eq(quiet.events.filter(func(e): return e.type == NeutralRules.MENDED).map(func(e): return String(e.provinces[0])), ["stonegate"],
		"next turn only the Town still has someone to get back")


func test_a_noonwatch_never_swears_fealty() -> void:
	var errors := []
	var s := GameState.create(7, [CROWN, CLANS], {"independents": true, "neutrals": NeutralData.VARIED},
		{CROWN: {"ruler": "aurel_king", "mandates": ["sworn_vassals"]}}, errors)
	assert_true(s != null, "%s" % [errors])
	for pid in ["highcrag", "stonegate", "greenglade"]:
		_give(s, pid, CROWN)
	for turn in 6:
		var board := RulerRules.board_now(s)
		var picks := RulerRules.vassal_picks(s, board.owners, board.occupied)
		assert_true(String(picks.joins.get(CROWN, "")) != "thornvale", "the Noonmark's holders are passed by")
		if not picks.joins.has(CROWN):
			break
		_give(s, String(picks.joins[CROWN]), CROWN)
	assert_true(s.garrison_at("thornvale") != null and s.find_province("thornvale").owner.is_empty())


# --- the prize -------------------------------------------------------------------------------------------

func test_a_noonmark_pays_its_owner_gold_and_research() -> void:
	var s := _game(NeutralData.VARIED)
	var row: Dictionary = NeutralData.PRIZES[NeutralData.NOONMARK]
	var before := int(AscensionRules.research_rate(s, CROWN).rate)
	assert_eq(NeutralRules.research_part(s, CROWN), {})
	_give(s, "thornvale", CROWN)
	var parts := RulerRules.province_income_parts(s, "thornvale")
	assert_eq(int(parts.total), int(parts.base) + int(row.gold))
	assert_eq(parts.mods.filter(func(m): return m.key == NeutralRules.PRIZE_KEY).size(), 1)
	var rate := AscensionRules.research_rate(s, CROWN)
	assert_eq(int(rate.rate), before + int(PathData.RESEARCH.province) + int(row.research), "a province's research and the Noonmark's")
	var total := 0
	for part in rate.parts:
		total += int(part.value)
	assert_eq(total, int(rate.rate), "the parts add up to the rate")
	assert_true(String(rate.text).contains(NeutralRules.prize_name(s, s.find_province("thornvale"))), rate.text)
	assert_true(NeutralRules.prize_line(s, s.find_province("thornvale")).contains("%d more gold and %d more research" % [int(row.gold), int(row.research)]))
	assert_eq(int(RulerRules.province_income_parts(s, "wildmoor").total), s.find_province("wildmoor").income, "nobody's Noonmark pays nobody")


func test_taking_a_prize_province_is_its_own_public_event() -> void:
	var s := _game(NeutralData.VARIED)
	var army: Army = s.armies.filter(func(a): return a.owner == CROWN)[0]
	_give(s, "highcrag", CROWN)
	army.location = "highcrag"
	var crown := s.find_faction(CROWN)
	for i in 16:
		for ut in crown.unit_types:
			army.units.append(Unit.new(ut, CROWN))
	var result := TurnResolver.resolve(s, {CROWN: [MoveOrder.new(army.id, "thornvale")]}, 8, AutoBattleResolver.new())
	var after: GameState = result.new_state
	assert_eq(after.find_province("thornvale").owner, CROWN, "the host breaks the Noonwatch")
	assert_eq(after.garrison_at("thornvale"), null, "a beaten garrison is gone, whatever its kind")
	var taken: Array = result.events.filter(func(e): return e.type == NeutralRules.PRIZE_TAKEN)
	assert_eq(taken.size(), 1)
	var e: Dictionary = taken[0]
	assert_eq(e.provinces, ["thornvale"])
	assert_eq(e.factions, [CROWN])
	assert_true(bool(e.numbers.first) and bool(e.numbers.guard), "the first to hold it, and its guard fell")
	assert_eq(String(e.numbers.prize), NeutralData.NOONMARK)
	assert_eq(int(e.numbers.turn), 1)
	assert_true(String(e.text).contains("broke the Noonwatch at Thornvale"), e.text)
	assert_false(RulesCodex.entry(String(e.codex)).is_empty(), "the event's rule is in the codex")
	assert_eq(result.events.filter(func(x): return x.type == NeutralRules.MENDED and x.provinces == ["thornvale"]).size(), 0, "nothing mends there")
	# a rival taking it later is told too, as a second holder
	var clans: Army = after.armies.filter(func(a): return a.owner == CLANS)[0]
	clans.location = "wildmoor"
	_give(after, "wildmoor", CLANS)
	after.armies.erase(after.find_army(army.id))
	var again := TurnResolver.resolve(after, {CLANS: [MoveOrder.new(clans.id, "thornvale")]}, 9, AutoBattleResolver.new())
	taken = again.events.filter(func(x): return x.type == NeutralRules.PRIZE_TAKEN)
	assert_eq(taken.size(), 1)
	assert_true(not bool(taken[0].numbers.first) and not bool(taken[0].numbers.guard))
	assert_eq(taken[0].factions, [CLANS, CROWN])


# --- saves, fog, the computer ----------------------------------------------------------------------------

func test_holds_and_prizes_save_load_and_show_in_a_players_view() -> void:
	var errors := []
	var s := GameState.create(21, [CROWN, CLANS], {"independents": true, "neutrals": NeutralData.SHUFFLED, "fog": true, "paths": true}, {}, errors)
	assert_true(s != null, "%s" % [errors])
	assert_eq(s.neutrals, NeutralData.SHUFFLED)
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), errors)
	assert_true(back != null, "%s" % [errors])
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(s.to_dict()))
	assert_eq(_kinds(back), _kinds(s))
	var view := FogRules.view_state(s, CROWN)
	for p in s.provinces:
		assert_eq(view.find_province(p.id).hold, p.hold, "what holds %s is public" % p.id)
		assert_eq(view.find_province(p.id).prize, p.prize)
		assert_eq(NeutralRules.tier(view, view.find_province(p.id)), NeutralRules.tier(s, p), "and so is its strength")


func test_the_computer_plays_a_varied_game_with_no_broken_rule_and_keeps_off_the_noonwatch_early() -> void:
	var early := {"taken": 0}
	var options := {"rulers": true, "paths": true, "sieges": true, "independents": true, "fog": true, "fog_probe": false,
		"neutrals": NeutralData.VARIED}
	options["on_turn"] = func(turn: int, _start: GameState, _state: GameState, events: Array):
		for e in events:
			if String(e.get("type", "")) == NeutralRules.PRIZE_TAKEN and turn <= 6:
				early.taken += 1
	var r := Simulator.play_game(3, [CROWN, CLANS], ["ai", "ai"], 14, Callable(), options)
	assert_eq(r.violations, [], "no invariant broken")
	assert_eq(r.errors + r.script_errors, [], "no error")
	assert_eq(early.taken, 0, "no Noonmark falls in the first six turns")
	var lost_to_holds := 0
	for b in r.battles:
		if b.get("sides", []).has(HOLDS) and String(b.get("winner", "")) == HOLDS:
			lost_to_holds += 1
	assert_eq(lost_to_holds, 0, "the computer never throws an army at a garrison it loses to")


func test_the_codex_says_the_numbers_the_data_has() -> void:
	var kinds := RulesCodex.text(NeutralRules.CODEX)
	assert_true(kinds.contains("pays its owner %d gold less" % NeutralData.TOLL_GOLD), kinds)
	assert_true(kinds.contains("one fallen fighter returns") and NeutralData.LEAGUE_RETURNS == 1)
	assert_true(kinds.contains("1 to %d" % NeutralData.TIER_MAX))
	for id in NeutralData.KINDS:
		assert_true(kinds.contains(String(NeutralData.KINDS[id].name)), "the codex names the %s" % NeutralData.KINDS[id].name)
		if not String(NeutralData.KINDS[id].trait_name).is_empty():
			assert_true(kinds.contains(String(NeutralData.KINDS[id].trait_name)) or id == NeutralData.DEN or id == NeutralData.NOONWATCH)
	var noon := RulesCodex.text(NeutralRules.PRIZE_CODEX)
	var low: Dictionary = NeutralData.PRIZES[NeutralData.NOONMARK]
	var high: Dictionary = NeutralData.PRIZES[NeutralData.HIGH_NOON]
	assert_true(noon.contains("%d more gold each turn and, in a game with paths, %d more research" % [int(low.gold), int(low.research)]), noon)
	assert_true(noon.contains("pays %d gold and %d research" % [int(high.gold), int(high.research)]), noon)
	assert_true(noon.contains("%d fighters and a Hold Captain, %d more for each move it stands nearer than %d to a capital; %d at a High Noonmark" % [
		int(low.guard), NeutralData.GUARD_NEAR, NeutralData.GUARD_FAR, int(high.guard)]), noon)
	for id in NeutralData.PRIZES:
		var row: Dictionary = NeutralData.PRIZES[id]
		assert_true(String(row.line).contains("%d more gold and %d more research" % [int(row.gold), int(row.research)]), row.line)
	assert_true(String(NeutralData.KINDS[NeutralData.TOLL].line).contains("%d gold less" % NeutralData.TOLL_GOLD))


func test_the_computer_takes_a_noonmark_on_its_road_when_the_odds_are_there_and_keeps_off_it_when_they_are_not() -> void:
	# The Twin Isle: the Crown's host at Highcrag, Thornvale's Noonmark the next step on its road to Fangridge.
	for strong in [true, false]:
		var s := _game(NeutralData.VARIED, 5)
		_give(s, "highcrag", CROWN)
		var army: Army = s.armies.filter(func(a): return a.owner == CROWN)[0]
		army.location = "highcrag"
		var crown := s.find_faction(CROWN)
		for i in (24 if strong else 3):
			for ut in crown.unit_types:
				army.units.append(Unit.new(ut, CROWN))
		s.current_turn = 11
		var odds := float(Forecast.battle_odds(s, CROWN, [army.id], "thornvale").win_rate)
		var to := ""
		for o in AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(7), "normal"):
			if o is MoveOrder and o.army_id == army.id:
				to = o.to
		if strong:
			assert_true(odds >= float(AIPlayer.HOLD_ATTACK_RATE.normal), "the host's odds against the Noonwatch: %s" % odds)
			assert_eq(to, "thornvale", "it breaks the guard and takes the Noonmark")
		else:
			assert_true(odds < float(AIPlayer.HOLD_ATTACK_RATE.normal), "a small army's odds: %s" % odds)
			assert_true(to != "thornvale", "it keeps off a guard it cannot beat (it goes to '%s')" % to)
