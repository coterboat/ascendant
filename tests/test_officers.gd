extends "res://tests/test_case.gd"
## 12-22 (docs/cloud-run-1222-commanders.md): hired commanders, the rules (OfficerRules, OfficerData). Behind GameState.officers:
## three kinds a faction, named people, a rising price, one hire a turn, and three march traits. Off, nothing changes.

const FLAGS := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "land_win": true}


func _three(on: bool, seed_value: int = 5) -> GameState:
	var flags := FLAGS.duplicate()
	flags["officers"] = on
	var errors := []
	var s := GameState.create(seed_value, ["kingdom", "beasts", "candlewake"], flags, {}, errors, "noonfork")
	assert_true(s != null, "the game of three starts: %s" % [errors])
	return s


func _duel(on: bool) -> GameState:
	return GameState.create(7, ["kingdom", "beasts"], {"officers": on})


## Resolves one turn with `orders` for `fid` and returns the result.
func _turn(s: GameState, fid: String, orders: Array) -> Dictionary:
	return TurnResolver.resolve(s, {fid: orders}, TurnResolver.seed_for_turn(s))


func _first_army(s: GameState, fid: String) -> Army:
	for a in s.armies:
		if a.owner == fid and a.ruler == null:
			return a
	return null


func test_off_is_the_game_as_it_was() -> void:
	var plain := GameState.create(7, ["kingdom", "beasts"], {})
	var off := _duel(false)
	assert_eq(JSON.stringify(off.to_dict()), JSON.stringify(plain.to_dict()), "the flag off is no flag")
	assert_eq(JSON.stringify(plain.to_dict()), JSON.stringify(GameState.new(7).to_dict()), "and the legacy game byte for byte")
	assert_false(off.to_dict().has("officers"))
	for f in off.factions:
		assert_true(f.officer_types.is_empty())
		assert_false(f.to_dict().has("officer_types"))
	assert_eq(_first_army(off, "kingdom").commander.given_name, "", "nobody is named")
	assert_false(_first_army(off, "kingdom").commander.to_dict().has("given_name"))
	assert_eq(OfficerRules.surcharge(off, "kingdom"), 0)
	assert_eq(TurnResolver.recruitable_type(off.find_faction("kingdom"), "banneret"), null, "no Banneret to hire")


func test_on_every_faction_has_three_kinds_in_its_own_words() -> void:
	var s := _three(true)
	assert_true(s.officers)
	var want := {"kingdom": ["knight_captain", "banneret", "lord_marshal"], "beasts": ["warchief", "fang_sworn", "packmother"],
		"candlewake": ["lamplighter", "pallbearer", "wick_trimmer"]}
	for fid in want:
		var f := s.find_faction(fid)
		assert_eq(OfficerRules.kinds(f).map(func(ut): return ut.id), want[fid], fid)
		for ut in OfficerRules.kinds(f):
			assert_true(ut.is_commander)
			assert_false(ut.trait_description.is_empty(), "%s says what its trait does" % ut.name)
			assert_false(OfficerRules.line(ut.id).is_empty(), "%s has its Codex line" % ut.name)
			assert_eq(TurnResolver.recruitable_type(f, ut.id), ut, "%s can be hired" % ut.name)
			assert_eq(ut.attack % 2, 1, "%s: attack values are odd (FactionData's breakpoint rule)" % ut.name)
			assert_true(ut.defense % 4 <= 1, "%s: defense is a multiple of 4 or one more" % ut.name)
	# the bench's one tuning pass: in this game the Knight Captain is dearer and the Warchief cheaper; without the switch they are not
	assert_eq(s.find_faction("kingdom").commander_type.cost, 45)
	assert_eq(s.find_faction("beasts").commander_type.cost, 35, "the Warchief is back at its shipped price")
	assert_eq(s.find_faction("candlewake").commander_type.cost, 30)
	assert_eq(_three(false).find_faction("kingdom").commander_type.cost, 35)
	assert_true(RulesCodex.text("hired_commanders").contains("the Knight Captain (45, Inspire)"))
	assert_true(s.validate())
	assert_eq(OfficerRules.kinds(s.find_faction(IndependentData.FACTION_ID)).size(), 1, "the Free Holds keep their one Hold Captain")


func test_the_start_armies_commanders_are_named_from_the_seed() -> void:
	var a := _three(true, 5)
	var b := _three(true, 5)
	var c := _three(true, 6)
	var names := {}
	for fid in ["kingdom", "beasts", "candlewake"]:
		var cmd := _first_army(a, fid).commander
		assert_false(cmd.given_name.is_empty(), "%s's commander has a name" % fid)
		assert_eq(cmd.given_name, _first_army(b, fid).commander.given_name, "the same seed names the same person")
		names[fid] = cmd.given_name
		assert_eq(a.find_faction(fid).officers_named, 1)
	assert_true(names.kingdom.begins_with("Ser "), "a Knight Captain is Ser: %s" % names.kingdom)
	assert_true(["kingdom", "beasts", "candlewake"].any(func(fid): return _first_army(c, fid).commander.given_name != names[fid]),
		"another seed starts the lists elsewhere")
	assert_eq(OfficerRules.full_name(_first_army(a, "kingdom").commander), "%s, Knight Captain" % names.kingdom)
	assert_eq(OfficerRules.led_by(_first_army(a, "kingdom")), "Led by %s, Knight Captain" % names.kingdom)
	var bare := Army.new()
	assert_eq(OfficerRules.led_by(bare), "No commander")


func test_names_do_not_repeat_until_the_list_is_through() -> void:
	var s := _duel(true)
	var f := s.find_faction("kingdom")
	var seen := {}
	for i in OfficerData.NAMES.kingdom.names.size() - 1:
		var n := OfficerRules.next_name(s, f, f.commander_type)
		assert_false(seen.has(n), "%s is new" % n)
		seen[n] = true
	assert_true(OfficerRules.next_name(s, f, OfficerRules.kind(f, "lord_marshal")).begins_with("Marshal "), "a Lord Marshal is Marshal")
	assert_true(OfficerRules.next_name(s, f, f.commander_type).ends_with(" the Second"), "the list starts over with the Second")


func test_hiring_names_the_commander_and_the_price_rises_past_two() -> void:
	var s := _duel(true)
	var f := s.find_faction("kingdom")
	f.gold = 500
	var banneret := OfficerRules.kind(f, "banneret")
	assert_eq(OfficerRules.living(s, "kingdom"), 1)
	assert_eq(RulerRules.recruit_price(s, "kingdom", banneret), 20, "the second commander costs its list price")
	var r := _turn(s, "kingdom", [RecruitOrder.new("banneret")])
	var s2: GameState = r.new_state
	assert_eq(OfficerRules.living(s2, "kingdom"), 2)
	var hired: Array = s2.armies.filter(func(a): return a.owner == "kingdom" and a.commander != null and a.commander.type.id == "banneret")
	assert_eq(hired.size(), 1, "the Banneret leads an army of its own: the capital's army already has a leader")
	assert_true(hired[0].commander.given_name.begins_with("Ser "))
	assert_ne(hired[0].commander.given_name, _first_army(s, "kingdom").commander.given_name)
	var told: Array = r.events.filter(func(e): return e.type == "recruited")
	assert_true(String(told[0].text).contains("%s leads a new army" % hired[0].commander.given_name), "the report names the hire: %s" % told[0].text)
	assert_eq(told[0].numbers.cost, 20, "20 gold paid")
	# the third costs 10 more, and says why
	assert_eq(OfficerRules.surcharge(s2, "kingdom"), 10)
	assert_eq(RulerRules.recruit_price(s2, "kingdom", banneret), 30)
	assert_true(RulerRules.price_text(s2, "kingdom", banneret).contains("2 commanders in your pay"), RulerRules.price_text(s2, "kingdom", banneret))
	assert_eq(RulerRules.recruit_price(s2, "kingdom", f.unit_types[0]), f.unit_types[0].cost, "units cost what they did")
	assert_eq(RulerRules.recruit_price(s2, "beasts", OfficerRules.kind(s2.find_faction("beasts"), "fang_sworn")), 20, "each realm counts its own")
	# a dead commander makes the next one cheaper again
	hired[0].commander = null
	assert_eq(RulerRules.recruit_price(s2, "kingdom", banneret), 20)


func test_one_commander_a_turn() -> void:
	var s := _duel(true)
	s.find_faction("kingdom").gold = 500
	var priced := TurnResolver.price_recruits(s, "kingdom", [RecruitOrder.new("banneret"), RecruitOrder.new("spearmen"), RecruitOrder.new("lord_marshal")])
	assert_true(priced.results[0].ok)
	assert_true(priced.results[1].ok, "units are not counted")
	assert_false(priced.results[2].ok)
	assert_eq(priced.results[2].code, "one_commander_a_turn")
	assert_true(String(priced.results[2].reason).contains("next turn"))
	assert_eq(priced.spent, 20 + 8, "the refused one costs nothing")
	# without the switch the old game hires as many as it can pay for
	var off := _duel(false)
	off.find_faction("kingdom").gold = 500
	var old := TurnResolver.price_recruits(off, "kingdom", [RecruitOrder.new("knight_captain"), RecruitOrder.new("knight_captain")])
	assert_true(old.results[0].ok and old.results[1].ok)


func test_baggage_train_heals_a_quiet_army_and_lick_wounds_one_that_won() -> void:
	var s := _duel(true)
	var crown := _first_army(s, "kingdom")
	crown.commander = Unit.new(OfficerRules.kind(s.find_faction("kingdom"), "lord_marshal"), "kingdom")
	crown.commander.given_name = "Marshal Test"
	crown.commander.current_hp -= 5
	crown.units[0].current_hp -= 5
	crown.units[1].current_hp -= 1
	var r := _turn(s, "kingdom", [])
	var after: Army = r.new_state.find_army(crown.id)
	assert_eq(after.units[0].current_hp, after.units[0].type.hp - 3, "2 healed")
	assert_eq(after.units[1].current_hp, after.units[1].type.hp, "never past the maximum")
	assert_eq(after.commander.current_hp, after.commander.type.hp - 5, "the commander tends, and is not tended")
	var told: Array = r.events.filter(func(e): return e.type == "commander_tended")
	assert_eq(told.size(), 1)
	assert_eq(told[0].numbers.hp, 3)
	assert_eq(told[0].text, "Marshal Test's Baggage Train: 2 wounded units of the Crown's 1st healed 3 hit points at Crownkeep.")
	assert_eq(told[0].codex, "trait_baggage_train")
	# the amounts by what the army did
	assert_eq(OfficerRules.heal_amount(crown, false, false), OfficerData.BAGGAGE_HEAL)
	assert_eq(OfficerRules.heal_amount(crown, true, true), 0, "not on a turn it fought")
	var clans := _first_army(s, "beasts")
	assert_eq(OfficerRules.heal_amount(clans, true, true), 0, "a Warchief has no march trait")
	clans.commander = Unit.new(OfficerRules.kind(s.find_faction("beasts"), "packmother"), "beasts")
	assert_eq(OfficerRules.heal_amount(clans, true, true), OfficerData.LICK_HEAL)
	assert_eq(OfficerRules.heal_amount(clans, true, false), 0)
	assert_eq(OfficerRules.heal_amount(clans, false, false), 0, "only a win feeds the pack")
	# and through tend, from the turn's battle events
	clans.units[0].current_hp -= 6
	var events := [{"type": "battle", "armies": [clans.id], "provinces": [clans.location], "numbers": {"destroyed": []}}]
	OfficerRules.tend(s, events)
	assert_eq(clans.units[0].current_hp, clans.units[0].type.hp - 3)
	var licked: Array = events.filter(func(e): return e.type == "commander_tended" and e.numbers.trait == "Lick Wounds")
	assert_eq(licked.size(), 1)
	assert_eq(licked[0].numbers.hp, 3)


func test_trimmed_wick_keeps_the_flame_from_going_out() -> void:
	var s := _three(true)
	var host := _first_army(s, "candlewake")
	var p := s.find_province(host.location)
	var away := ""
	for n in p.neighbors:
		if s.find_province(n).owner != "candlewake":
			away = n
	host.location = away  # out of the harbour of its own fort
	for a in s.armies.duplicate():
		if a.location == away and a.id != host.id:
			s.armies.erase(a)
	assert_eq(host.flame, 1)
	assert_false(WickRules.harbour(s, "candlewake", away))
	var plain := _turn(s, "candlewake", [])
	assert_eq(plain.new_state.find_army(host.id).flame, 0, "under a Lamplighter a quiet turn abroad drops it to 0")
	host.commander = Unit.new(OfficerRules.kind(s.find_faction("candlewake"), "wick_trimmer"), "candlewake")
	host.commander.given_name = "Brother Test"
	assert_eq(OfficerRules.flame_floor(host), 1)
	var r := _turn(s, "candlewake", [])
	assert_eq(r.new_state.find_army(host.id).flame, 1, "the Wick-Trimmer holds it at 1")
	assert_true(r.events.filter(func(e): return e.type == "guttered").is_empty())
	assert_true(WickRules.flame_text(s, host).contains("Brother Test's Trimmed Wick holds it at 1"), WickRules.flame_text(s, host))
	assert_true(WickRules.forecast_line(s, host).contains("→ 1 if it fights no battle"), WickRules.forecast_line(s, host))


func test_a_named_commander_that_falls_is_told() -> void:
	var s := _duel(true)
	var crown := _first_army(s, "kingdom")
	var who := crown.commander.given_name
	var led := OfficerRules.roll(s)
	assert_eq(led.size(), 2)
	crown.commander = null
	var events := []
	OfficerRules.fallen(s, led, events)
	assert_eq(events.size(), 1)
	assert_eq(events[0].type, "commander_fell")
	assert_eq(events[0].text, "%s, Knight Captain of Aurel Crown, fell in battle at Crownkeep." % who)
	assert_eq(OfficerRules.roll(_duel(false)).size(), 0, "nothing is watched without the switch")


func test_a_save_keeps_the_people_and_an_old_save_loads() -> void:
	var s := _three(true)
	s.find_faction("kingdom").gold = 500
	var s2: GameState = _turn(s, "kingdom", [RecruitOrder.new("lord_marshal")]).new_state
	var d := s2.to_dict()
	assert_eq(d.officers, true)
	var loaded := GameState.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_true(loaded != null)
	assert_true(loaded.officers)
	assert_eq(JSON.stringify(loaded.to_dict()), JSON.stringify(d), "it saves again exactly")
	var marshals: Array = loaded.armies.filter(func(a): return a.commander != null and a.commander.type.id == "lord_marshal")
	assert_eq(marshals.size(), 1)
	assert_true(marshals[0].commander.given_name.begins_with("Marshal "))
	assert_eq(loaded.find_faction("kingdom").officers_named, 2)
	# an old save: no key, no kinds, the old rules
	var old := GameState.from_dict(JSON.parse_string(JSON.stringify(_three(false).to_dict())))
	assert_true(old != null)
	assert_false(old.officers)
	assert_true(old.find_faction("kingdom").officer_types.is_empty())
	assert_true(old.validate())
	# kinds without the switch are refused
	var bad := _three(false)
	bad.find_faction("kingdom").officer_types = OfficerRules.make_types("kingdom")
	var errors := []
	assert_false(bad.validate(errors))
	assert_true(String(errors[0]).contains("doesn't play with hired commanders"))


func test_the_cheap_kinds_fight_with_traits_the_battle_already_knows() -> void:
	# A battle with every new kind in the back line resolves and reports like any other (no forts, so an attack is a battle).
	var s := GameState.create(5, ["kingdom", "beasts", "candlewake"], {"rulers": true, "officers": true}, {}, [], "noonfork")
	for fid in ["kingdom", "beasts", "candlewake"]:
		for ut in s.find_faction(fid).officer_types:
			var mine := _first_army(s, fid)
			mine.commander = Unit.new(ut, fid)
			var foe_id: String = "beasts" if fid != "beasts" else "kingdom"
			var foe := _first_army(s, foe_id)
			var keep := foe.location
			foe.location = s.find_province(mine.location).neighbors[0]
			var r := TurnResolver.resolve(s, {foe_id: [MoveOrder.new(foe.id, mine.location)]}, TurnResolver.seed_for_turn(s))
			foe.location = keep
			var battles: Array = r.events.filter(func(e): return e.type == "battle")
			assert_eq(battles.size(), 1, "%s fought" % ut.name)
			assert_true(r.new_state.validate(), "%s: the state after the battle is sound" % ut.name)


# --- command (12-22: "add army size somehow under commander") ---------------------------------------------------

func test_command_by_kind_and_what_being_over_it_costs() -> void:
	var s := _duel(true)
	var f := s.find_faction("kingdom")
	assert_eq(OfficerRules.command_of(Unit.new(OfficerRules.kind(f, "banneret"), "kingdom")), 4)
	assert_eq(OfficerRules.command_of(Unit.new(f.commander_type, "kingdom")), 6)
	assert_eq(OfficerRules.command_of(Unit.new(OfficerRules.kind(f, "lord_marshal"), "kingdom")), 8)
	assert_eq(OfficerRules.command_of(null, true), 10, "a ruler commands most")
	assert_eq(OfficerRules.overstretch_of(6, 6), 0)
	assert_eq(OfficerRules.overstretch_of(7, 6), 0, "one over is still free")
	assert_eq(OfficerRules.overstretch_of(8, 6), -1)
	assert_eq(OfficerRules.overstretch_of(12, 6), -3)
	assert_eq(OfficerRules.overstretch_of(40, 6), -4, "never more than 4")
	# the start army is inside it, and says so
	var mine := _first_army(s, "kingdom")
	assert_eq(OfficerRules.leads_text(s, mine), "Leads 3/6 units")
	for i in 7:
		mine.units.append(Unit.new(f.unit_types[0], "kingdom"))
	assert_eq(OfficerRules.leads_text(s, mine), "Leads 10/6 units: 4 over, -2 morale in battle")
	mine.commander = null
	assert_eq(OfficerRules.leads_text(s, mine), "Unled, commands 10/4 units: 6 over, -3 morale in battle")
	assert_eq(OfficerRules.leads_text(_duel(false), mine), "", "no such rule without the switch")
	# two led armies together command the sum
	var other := Army.new()
	other.commander = Unit.new(f.commander_type, "kingdom")
	mine.commander = Unit.new(f.commander_type, "kingdom")
	assert_eq(OfficerRules.armies_command(s, [mine, other]).command, 12)
	assert_eq(OfficerRules.armies_command(s, [mine, other]).morale, 0)


func _battle(on: bool, crown_units: int, led: bool) -> Dictionary:
	var s := GameState.create(5, ["kingdom", "beasts"], {"rulers": true, "officers": on})
	var mine := _first_army(s, "kingdom")
	mine.units.clear()
	for i in crown_units:
		mine.units.append(Unit.new(s.find_faction("kingdom").unit_types[0], "kingdom"))
	if not led:
		mine.commander = null
	var foe := _first_army(s, "beasts")
	foe.location = s.find_province(mine.location).neighbors[0]
	RulerRules.ruler_army(s, "kingdom").location = s.find_province(mine.location).neighbors[1]  # the ruler is elsewhere: its command of 10 would count
	var r := TurnResolver.resolve(s, {"beasts": [MoveOrder.new(foe.id, mine.location)]}, TurnResolver.seed_for_turn(s))
	var battles: Array = r.events.filter(func(e): return e.type == "battle")
	assert_eq(battles.size(), 1)
	for side in battles[0].numbers.log.sides:
		if side.faction == "kingdom":
			return side.start_morale
	return {}


func test_a_great_stack_under_one_leader_fights_with_less_heart() -> void:
	var led: Dictionary = _battle(true, 14, true)
	assert_eq(int(led.parts.get(OfficerData.OVERSTRETCHED, 0)), -4, "14 units under a Knight Captain's 6: %s" % [led.parts])
	assert_eq(int(led.parts.get("commander", 0)), 2, "the leader's own morale is still there")
	var unled: Dictionary = _battle(true, 14, false)
	assert_eq(int(unled.parts.get(OfficerData.OVERSTRETCHED, 0)), -4, "no leader commands 4: 10 over")
	assert_eq(int(unled.morale), int(led.morale) - 4, "and it has no leader's +2 and no Inspire: the worst of the three")
	assert_false(_battle(true, 6, true).parts.has(OfficerData.OVERSTRETCHED), "six under a Captain: nothing")
	assert_false(_battle(false, 14, true).parts.has(OfficerData.OVERSTRETCHED), "and without the switch the battle is the old one")
