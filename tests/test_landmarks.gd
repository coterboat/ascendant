extends "res://tests/test_case.gd"
## 12-23 (docs/cloud-run-1222-neutrals.md): landmarks and guardian hosts, in a game made with Neutrals set to Landmarks. A host is
## a fixed core and slots dealt by the game's seed; the strong ones mend by halves and grow restless; the small ones leave no
## spoils; a strongbox pays its breaker. A landmark pays whoever owns its province; hidden ones are found by a won battle or by
## holding the land, and a player's view never knows where they are. Every other game is untouched. Numbers are the data's.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const HOLDS := IndependentData.FACTION_ID
const L := NeutralData.LANDMARKS
const Simulator := preload("res://tools/autoplay/simulator.gd")


func _game(seed_value: int = 11, map_id: String = "", set_id: String = L) -> GameState:
	var errors := []
	var players := [CROWN, CLANS] if MapRegistry.seats(map_id) < 3 else [CROWN, CLANS, WAKE]
	var s := GameState.create(seed_value, players, {"independents": true, "neutrals": set_id, "paths": true}, {}, errors, map_id)
	assert_true(s != null, "the game is made: %s" % [errors])
	return s


func _give(s: GameState, pid: String, fid: String) -> void:
	var g := s.garrison_at(pid)
	if g != null:
		s.armies.erase(g)
	s.find_province(pid).owner = fid


func _host(s: GameState, fid: String, at: String, times: int) -> Army:
	var army: Army = s.armies.filter(func(a): return a.owner == fid)[0]
	army.location = at
	var f := s.find_faction(fid)
	for i in times:
		for ut in f.unit_types.slice(0, 3):
			army.units.append(Unit.new(ut, fid))
	return army


func test_other_games_have_no_landmarks_and_no_hosts() -> void:
	for set_id in ["", NeutralData.VARIED]:
		var s := _game(11, "", set_id)
		assert_false(NeutralRules.hosts(s))
		assert_true(s.sites.is_empty() and not s.to_dict().has("sites"))
		for p in s.provinces:
			assert_eq(p.landmark, "")
			assert_false(p.to_dict().has("landmark") or p.to_dict().has("grown"))
			assert_true(NeutralRules.spoils(s, p), "outside a game of hosts every win is a win")


func test_the_twin_isle_gets_its_landmarks_by_the_holder_the_rule_put_there() -> void:
	var s := _game()
	var want := {"thornvale": "noonmark", "wildmoor": "noonmark", "stonegate": "barrowfield", "blackwood": "barrowfield",
		"greenglade": "moot_ground", "deepwood": "moot_ground", "rivermarch": "reliquary", "bloodfen": "reliquary"}
	for p in s.provinces:
		assert_eq(p.landmark, String(want.get(p.id, "")), "%s's landmark" % p.id)
	assert_eq(s.find_province("stonegate").hold, "barrow", "the Barrowfield is under the Barrow Watch")
	var hidden := {}
	for pid in s.sites:
		hidden[pid] = String(s.sites[pid].id)
	assert_eq(hidden, {"highcrag": "noonstone", "ironspike": "noonstone", "rivermarch": "ledger", "bloodfen": "ledger"}, "what is still to find, alike on both sides")
	for id in LandmarkData.ROWS:
		var row: Dictionary = LandmarkData.ROWS[id]
		assert_true(String(row.gives).length() <= 70, "%s says what it gives in one short line" % id)
		assert_eq(bool(row.get("hidden", false)), row.has("found_by"))
	var big := _game(5, "highnoon")
	assert_eq(big.find_province("halfway").landmark, "halfway")
	assert_eq(big.find_province("halfway").hold, "marshal", "the Halfway Mountain is under the Last Marshal's host")
	assert_true(big.garrison_at("halfway").units.any(func(u): return u.type.id == "last_marshal"), "and he is there")
	assert_eq(big.find_province("stillmoor").landmark, "counting_stones", "a hills Free Hold away from the capitals has the Counting Stones")
	assert_eq(big.find_province("stillmoor").hold, "stonewardens")


func test_a_host_is_its_core_and_slots_dealt_by_the_seed() -> void:
	var a := _game(11)
	var b := _game(12)
	var differ := 0
	for p in a.provinces:
		var g := a.garrison_at(p.id)
		if g == null:
			continue
		var row := HostData.row(p.hold)
		var ids: Array = g.units.map(func(u): return u.type.id)
		assert_eq(ids, NeutralRules.roster(p, a), "%s stands as it was dealt" % p.id)
		if row.has("core"):
			assert_eq(ids.slice(0, row.core.size()), Array(row.core), "%s: the core is always there" % p.id)
			for id in ids.slice(row.core.size()):
				assert_true(Array(row.pool).has(id), "%s: %s is from the host's own pool" % [p.id, id])
			assert_eq(g.commander != null, bool(row.captain))
		assert_eq(NeutralRules.tier(a, p), HostData.tier(p.hold, p.income))
		if ids != b.garrison_at(p.id).units.map(func(u): return u.type.id):
			differ += 1
	assert_true(differ >= 2, "another seed deals other hosts (%d differ)" % differ)
	assert_eq(JSON.stringify(_game(11).to_dict()), JSON.stringify(a.to_dict()), "the same seed deals the same game")
	assert_eq(a.garrison_at("thornvale").units.size(), 6 + 7 + 2 * NeutralData.GUARD_NEAR, "the Noonwatch two moves from a capital stands four deeper")
	var holds := a.find_faction(HOLDS)
	for u in HostData.UNIT_TYPES + HostData.LEADERS:
		assert_eq(int(u.attack) % 2, 1, "%s: odd attack" % u.id)
		assert_true(holds.unit_types.any(func(ut): return ut.id == String(u.id)))
		assert_true(String(u.trait).is_empty() or AutoBattleResolver.TRAIT_TEXT.has(String(u.trait)))
		assert_true(IndependentData.UNIT_TYPES.any(func(x): return String(x.id) == String(u.look)) or String(u.look) == String(IndependentData.COMMANDER.id))


func test_a_strong_host_mends_by_halves_so_two_attacks_wear_it_down() -> void:
	var s := _game()
	var noon := s.garrison_at("thornvale")
	var full := noon.units.size()
	noon.units[0].current_hp = 2
	var hp: int = noon.units[0].type.hp
	noon.units.resize(full - 8)
	noon.commander = null
	var one := TurnResolver.resolve(s, {}, 4, AutoBattleResolver.new())
	var g: Army = one.new_state.garrison_at("thornvale")
	assert_eq(g.units.size(), full - 4, "half of the eight fallen return")
	assert_eq(g.units[0].current_hp, 2 + ceili((hp - 2) / 2.0), "a wounded fighter gets half of what it lacks")
	assert_eq(g.commander, null, "the captain comes back last")
	var two := TurnResolver.resolve(one.new_state, {}, 5, AutoBattleResolver.new())
	assert_eq(two.new_state.garrison_at("thornvale").units.size(), full - 2)
	var later: GameState = two.new_state
	for i in 3:
		later = TurnResolver.resolve(later, {}, 6 + i, AutoBattleResolver.new()).new_state
	assert_eq(later.garrison_at("thornvale").units.size(), full, "left alone it is whole again")
	assert_true(later.garrison_at("thornvale").commander != null)
	assert_eq(one.events.filter(func(e): return e.type == NeutralRules.MENDED).size(), 1)
	assert_eq(NeutralRules.mend(s, s.find_province("thornvale")), "half")
	assert_true(NeutralRules.line(s, s.find_province("thornvale")).contains("half its losses mend each turn"), NeutralRules.line(s, s.find_province("thornvale")))


func test_a_restless_host_grows_and_a_small_one_does_not() -> void:
	var s := _game()
	var before := s.garrison_at("thornvale").units.size()
	var small := s.garrison_at("westwatch").units.size()
	s.current_turn = HostData.RESTLESS_FROM - 1
	var r := TurnResolver.resolve(s, {}, 4, AutoBattleResolver.new())
	var after: GameState = r.new_state
	assert_eq(after.garrison_at("thornvale").units.size(), before + 1)
	assert_eq(after.find_province("thornvale").grown, 1)
	assert_eq(after.garrison_at("westwatch").units.size(), small, "a Free Hold never grows")
	var grew: Array = r.events.filter(func(e): return e.type == NeutralRules.HOST_GREW)
	assert_true(grew.size() >= 2 and String(grew[0].text).contains("restless"), "everyone is told")
	assert_eq(TurnResolver.resolve(after, {}, 5, AutoBattleResolver.new()).events.filter(func(e): return e.type == NeutralRules.HOST_GREW), [], "not every turn")
	after.find_province("thornvale").grown = HostData.RESTLESS_MOST
	after.current_turn = HostData.RESTLESS_FROM - 1 + HostData.RESTLESS_EVERY
	var capped := TurnResolver.resolve(after, {}, 6, AutoBattleResolver.new())
	assert_false(capped.events.any(func(e): return e.type == NeutralRules.HOST_GREW and e.provinces == ["thornvale"]), "and never past its most")


func test_a_small_host_leaves_nothing_to_harvest_and_a_strongbox_pays_its_breaker() -> void:
	var errors := []
	var s := GameState.create(9, [CROWN, CLANS, WAKE], {"independents": true, "neutrals": L, "paths": true}, {}, errors, "noonfork")
	assert_true(s != null, "%s" % [errors])
	assert_false(NeutralRules.spoils(s, s.find_province("chimehill")), "a Toll Company has no spoils")
	assert_true(NeutralRules.spoils(s, s.find_province("midfold")), "a Noonwatch has")
	assert_true(NeutralRules.line(s, s.find_province("chimehill"), true).contains("Nothing to harvest here"))
	var army := _host(s, WAKE, "vigilmere", 2)
	army.flame = 1
	var gold := s.find_faction(WAKE).gold
	var r := TurnResolver.resolve(s, {WAKE: [MoveOrder.new(army.id, "chimehill")]}, 6, AutoBattleResolver.new())
	var after: GameState = r.new_state
	assert_eq(after.find_province("chimehill").owner, WAKE, "the Candlewake break the Toll Company")
	var battle: Dictionary = r.events.filter(func(e): return e.type == "battle")[0]
	assert_true(bool(battle.numbers.get("no_spoils", false)))
	assert_true(String(battle.text).contains("Nothing to harvest here"), battle.text)
	var facts := WickRules.battle_facts(r.events)
	assert_true(facts.fought.has(army.id) and not facts.won.has(army.id), "it fought, but the flame counts no win")
	var broken: Array = r.events.filter(func(e): return e.type == NeutralRules.HOST_BROKEN)
	assert_eq(broken.size(), 1)
	assert_eq(int(broken[0].numbers.strongbox), int(HostData.HOSTS.toll.strongbox))
	var income := 0
	for e in r.events:
		if e.type == "income" and e.factions == [WAKE]:
			income = int(e.numbers.income)
	assert_eq(after.find_faction(WAKE).gold, gold + int(HostData.HOSTS.toll.strongbox) + income, "the strongbox is theirs")


func test_landmarks_pay_their_owner_and_speak_to_their_people() -> void:
	var s := _game(9, "highnoon")
	var base := int(AscensionRules.research_rate(s, CROWN).rate)
	_give(s, "stillmoor", CROWN)
	_give(s, "sunnail", CROWN)
	var rate := AscensionRules.research_rate(s, CROWN)
	assert_eq(int(rate.rate), base + 2 * int(PathData.RESEARCH.province) + int(LandmarkData.ROWS.counting_stones.research) + int(LandmarkData.ROWS.noonmark.research))
	var noon: Array = RulerRules.province_income_parts(s, "sunnail").mods.filter(func(m): return m.key == NeutralRules.PRIZE_KEY)
	assert_true(noon.size() == 1 and int(noon[0].value) == int(LandmarkData.ROWS.noonmark.gold), "the Noonmark's gold is one line of the province's income")
	assert_true(NeutralRules.line(s, s.find_province("stillmoor")).contains("The Counting Stones: +3 research a turn."), NeutralRules.line(s, s.find_province("stillmoor")))
	# the Clans rest on the Old Moot Ground they own and are whole; the Crown resting there is not
	for fid in [CLANS, CROWN]:
		var t := _game(9, "highnoon")
		_give(t, "oakenmere", fid)
		var army: Army = t.armies.filter(func(a): return a.owner == fid)[0]
		army.location = "oakenmere"
		army.units[0].current_hp = 1
		var after: GameState = TurnResolver.resolve(t, {}, 4, AutoBattleResolver.new()).new_state
		assert_eq(after.find_army(army.id).units[0].current_hp == RulerRules.unit_max_hp(after, after.find_army(army.id).units[0]), fid == CLANS, "%s on the Moot Ground" % fid)
	var w := _game(9, "highnoon")
	_give(w, "ashwatch", WAKE)
	var wake: Army = w.armies.filter(func(a): return a.owner == WAKE and a.ruler == null)[0]
	wake.location = "ashwatch"
	wake.flame = 1
	var lit: GameState = TurnResolver.resolve(w, {}, 4, AutoBattleResolver.new()).new_state
	assert_true(lit.find_army(wake.id).flame >= 2, "a Candlewake army resting on its Barrowfield gains a flame (%d)" % lit.find_army(wake.id).flame)


func test_hidden_landmarks_are_found_by_battle_or_by_holding_and_a_view_never_knows_where() -> void:
	var s := _game()
	var view := FogRules.view_state(s, CROWN)
	assert_true(view.sites.is_empty(), "a player's view carries no hidden landmark")
	# the ledger: a won battle for Rivermarch
	var army := _host(s, CROWN, "crownkeep", 4)
	var points := s.find_faction(CROWN).research_points
	var r := TurnResolver.resolve(s, {CROWN: [MoveOrder.new(army.id, "rivermarch")]}, 4, AutoBattleResolver.new())
	var after: GameState = r.new_state
	assert_eq(after.find_province("rivermarch").owner, CROWN)
	var found: Array = r.events.filter(func(e): return e.type == NeutralRules.LANDMARK_FOUND)
	assert_eq(found.size(), 1)
	assert_eq(String(found[0].numbers.landmark), "ledger")
	assert_true(String(found[0].text).contains("found a hold's ledger at Rivermarch"), found[0].text)
	assert_false(RulesCodex.entry(String(found[0].codex)).is_empty())
	var gained := 0
	for e in r.events:
		if e.type == "research_gained" and e.factions == [CROWN]:
			gained = int(e.numbers.gained)
	assert_eq(after.find_faction(CROWN).research_points, points + gained + int(LandmarkData.ROWS.ledger.find_research), "its research, once")
	assert_false(after.sites.has("rivermarch"))
	assert_eq(after.find_province("rivermarch").landmark, "reliquary", "a find that is spent leaves nothing on the map: the Reliquary it lay in still stands")
	# the noonstone: Highcrag held four turn ends running
	_give(after, "highcrag", CROWN)
	var turns := 0
	var st := after
	var told := []
	while turns < 6 and st.sites.has("highcrag"):
		var step := TurnResolver.resolve(st, {}, 10 + turns, AutoBattleResolver.new())
		st = step.new_state
		told += step.events.filter(func(e): return e.type == NeutralRules.LANDMARK_FOUND)
		turns += 1
	assert_eq(turns, int(LandmarkData.ROWS.noonstone.hold_turns))
	assert_eq(st.find_province("highcrag").landmark, "noonstone", "found, it is on the map")
	assert_eq(String(told[0].numbers.how), "hold")
	assert_true(NeutralRules.research_part(st, CROWN).get("value", 0) >= int(LandmarkData.ROWS.noonstone.research))
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())), [])
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(st.to_dict()), "landmarks, sites and grown hosts save and load")


func test_the_codex_says_the_numbers_the_data_has() -> void:
	var text := RulesCodex.text(NeutralRules.LANDMARK_CODEX)
	var rows: Dictionary = LandmarkData.ROWS
	assert_true(text.contains("A Noonmark pays %d gold and %d research" % [int(rows.noonmark.gold), int(rows.noonmark.research)]), text)
	assert_true(text.contains("the Halfway Mountain %d gold and %d research" % [int(rows.halfway.gold), int(rows.halfway.research)]))
	assert_true(text.contains("the Counting Stones %d research" % int(rows.counting_stones.research)))
	assert_true(text.contains("pay %d gold to anyone" % int(rows.moot_ground.gold)) and int(rows.barrowfield.gold) == int(rows.moot_ground.gold))
	assert_true(text.contains("pays %d gold to anyone too" % int(rows.reliquary.gold)) and rows.reliquary.speaks_to == CROWN)
	var years := int(ProsperityRules.read(ProsperityRules.RULES).years)
	assert_true(text.contains("gains a point every %d turns, not %d" % [ceili(years / 2.0), years]), "the Reliquary's numbers are the shipped game's")
	assert_true(text.contains("(%d research, once)" % int(rows.ledger.find_research)) and text.contains("(%d gold a turn)" % int(rows.elk_run.gold)))
	assert_true(text.contains("(%d research a turn) by owning its province for %d turn ends" % [int(rows.noonstone.research), int(rows.noonstone.hold_turns)]))
	assert_true(text.contains("pays its breaker %d gold, the Last Marshal's %d" % [int(HostData.HOSTS.toll.strongbox), int(HostData.HOSTS.marshal.strongbox)]))
	assert_true(text.contains("from turn %d, a strong host nobody has broken gains a fighter every %d turns, up to %d" % [HostData.RESTLESS_FROM, HostData.RESTLESS_EVERY, HostData.RESTLESS_MOST]))
	for id in ["toll", "den", HostData.HOLD]:
		assert_false(bool(HostData.HOSTS[id].spoils), "%s leaves no spoils" % id)
	for id in ["stonewardens", "barrow", "noonwatch", "marshal"]:
		assert_eq(String(HostData.HOSTS[id].mend), "half")
		assert_true(bool(HostData.HOSTS[id].spoils) and bool(HostData.HOSTS[id].restless))


func test_the_computer_plays_a_game_with_landmarks_with_no_broken_rule() -> void:
	var options := {"rulers": true, "paths": true, "sieges": true, "magic": true, "independents": true, "fog": true, "fog_probe": false,
		"neutrals": L, "map": "noonfork", "land_win": true}
	var r := Simulator.play_game(4, [CROWN, CLANS, WAKE], ["ai", "ai", "ai"], 16, Callable(), options)
	assert_eq(r.violations, [], "no invariant broken")
	assert_eq(r.errors + r.script_errors, [], "no error")


func test_a_deed_site_pays_its_deed_in_a_game_of_two_tracks_and_its_gold_otherwise() -> void:
	var errors := []
	var s := GameState.create(11, [CROWN, CLANS, WAKE], {"independents": true, "neutrals": L, "paths": true, "oath_track": true}, {}, errors, "noonfork")
	assert_true(s != null and s.oath_track, "two tracks with landmarks: %s" % [errors])
	var site: Province = null
	for p in s.provinces:
		if int(LandmarkData.row(p.landmark).get("deed", 0)) > 0:
			site = p
			break
	assert_true(site != null, "Noonfork has a deed site")
	assert_true(NeutralRules.prize_short(s, site).contains("toward its owner's Oath"), "unowned, the card names the deed, not gold: %s" % NeutralRules.prize_short(s, site))
	_give(s, site.id, CLANS)
	var row := NeutralRules.pays(s, site)
	assert_eq([int(row.gold), int(row.deed)], [0, 1], "its owner is paid a deed, not gold")
	assert_true(String(row.gives).begins_with("+1 Glory a turn"), String(row.gives))
	assert_eq(NeutralRules.income_parts(s, site).filter(func(part): return part.key == NeutralRules.PRIZE_KEY).size(), 0)
	var parts := NeutralRules.deed_parts(s, CLANS)
	assert_eq(parts.size(), 1)
	assert_eq(int(parts[0].value), 1)
	var deeds := DeepResearch.deeds(s, CLANS, [], s.current_turn + 1)
	assert_true(deeds.parts.any(func(part): return String(part.name) == String(row.name)), "the deeds line names the site: %s" % [deeds])
	var plain := _game(11, "noonfork")
	_give(plain, site.id, CLANS)
	var gold := NeutralRules.pays(plain, plain.find_province(site.id))
	assert_eq([int(gold.gold), int(gold.deed)], [2, 0], "a game with one currency: 2 gold, as before")
	assert_eq(NeutralRules.deed_parts(plain, CLANS), [])


func test_a_find_tells_its_finder_what_it_gives() -> void:
	var s := _game(11, "noonfork")
	var found := {"type": "landmark_found", "phase": "capture", "provinces": [s.provinces[3].id], "factions": [CLANS], "armies": [],
		"numbers": {"landmark": "elk_run", "name": "the Elk-run", "how": "battle", "research": 0, "gives": "+3 gold a turn", "turn": 3}}
	var f := Herald.fields(found, "you", {"state": s, "viewer": CLANS, "turn": 3, "events": [], "before": null})
	assert_eq(String(f.once_line), "It gives you +3 gold a turn.")


## 12-31, the Reliquary: the Crown's own site. Two gold to whoever owns it; and where land prospers, Crown land there in 3 turns, not 5.
func _reliquary_game(owner: String, prospers := true) -> GameState:
	var errors := []
	var options := {"independents": true, "neutrals": L, "paths": true, "rulers": true, "sieges": true}
	if prospers:
		options["livelihoods"] = ProsperityRules.RULES
	var s := GameState.create(11, [CROWN, CLANS, WAKE], options, {}, errors, "noonfork")
	assert_true(s != null, "%s" % [errors])
	_give(s, "goldmead", owner)
	return s


func test_the_reliquary_pays_anyone_and_ripens_the_crowns_land() -> void:
	for fid in [CROWN, WAKE, CLANS]:
		var s := _reliquary_game(fid)
		var p := s.find_province("goldmead")
		assert_eq(p.landmark, "reliquary")
		assert_eq(int(NeutralRules.pays(s, p).gold), 2, fid)
		assert_true(RulerRules.province_income_parts(s, p.id).mods.any(func(m): return m.key == NeutralRules.PRIZE_KEY and int(m.value) == 2), "%s is paid" % fid)
		if fid == CLANS:
			continue  # the Clans eat their land
		assert_eq(ProsperityRules.years_of(s, p), 3 if fid == CROWN else 5, fid)
		assert_true(ProsperityRules.card_text(s, p).ends_with("grows in %d turns" % (3 if fid == CROWN else 5)), ProsperityRules.card_text(s, p))
		assert_eq(ProsperityRules.card_tip(s, p).contains("the Reliquary ripens it"), fid == CROWN, ProsperityRules.card_tip(s, p))
		var was := p.prosperity
		var took := 0
		while s.find_province("goldmead").prosperity == was and took < 9:
			TurnResolver._income(s, [])
			s.current_turn += 1
			took += 1
		assert_eq(took, 3 if fid == CROWN else 5, "%s: the turns a point takes" % fid)
	var other := _reliquary_game(CROWN)
	_give(other, "redfallow", CROWN)
	other.find_province("redfallow").landmark = ""
	assert_eq(ProsperityRules.years_of(other, other.find_province("redfallow")), 5, "the Crown's other land takes as long as it did")


func test_the_reliquary_says_only_what_it_gives_in_this_game() -> void:
	var s := _reliquary_game(CROWN)
	assert_true(NeutralRules.line(s, s.find_province("goldmead")).contains("Crown land here prospers sooner"), NeutralRules.line(s, s.find_province("goldmead")))
	var plain := _reliquary_game(CROWN, false)
	var said := NeutralRules.line(plain, plain.find_province("goldmead"))
	assert_true(said.contains("The Reliquary: +2 gold a turn") and not said.contains("prosper"), said)


func test_every_seat_has_as_much_from_the_reliquaries_on_every_map() -> void:
	for map_id in MapRegistry.ORDER + [MapGen.id_for(2, 3), MapGen.id_for(3, 3), MapGen.id_for(3, 5)]:
		var s := _game(5, map_id)
		var beside := {}  # capital -> Reliquaries beside it
		for cap in s.provinces.filter(func(p): return p.is_capital):
			beside[cap.id] = cap.neighbors.filter(func(q): return s.find_province(q).landmark == "reliquary").size()
		assert_eq(beside.values().min(), beside.values().max(), "%s: alike beside every capital: %s" % [map_id, beside])
		for p in s.provinces.filter(func(q): return q.landmark == "reliquary"):
			assert_true([p.hold, p.owner] == ["", ""] and s.garrison_at(p.id) != null, "%s, %s: a Free Hold as it always was" % [map_id, p.id])


func test_a_save_from_before_the_reliquary_plays_on_without_one() -> void:
	var s := _reliquary_game(CROWN)
	var old := s.to_dict()
	for p in old.provinces:
		if p.get("landmark", "") == "reliquary":
			p.erase("landmark")  # what a game made on 12-30 has here
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(old)), [])
	assert_false(back.provinces.any(func(p): return p.landmark == "reliquary"), "it is not dealt again")
	assert_eq(ProsperityRules.years_of(back, back.find_province("goldmead")), 5)
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(GameState.from_dict(back.to_dict(), []).to_dict()))
	var next: GameState = TurnResolver.resolve(back, {}, 4, AutoBattleResolver.new()).new_state
	assert_false(next.provinces.any(func(p): return p.landmark == "reliquary"))
