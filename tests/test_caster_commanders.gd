extends "res://tests/test_case.gd"
## 12-23 (docs/cloud-run-1222-commanders-casters.md): caster commanders. Behind GameState.casters (which needs hired commanders and
## magic): one caster kind a people, hired like any commander; it casts its people's battle spells and rituals as a mage does, at
## mastery +1; stands in the second rank; gives +1 morale; commands 3. The Vigil-Keeper keeps its army's flame from falling.

const FLAGS := {"rulers": true, "paths": true, "magic": true, "officers": true, "casters": true}


func _three(flags: Dictionary = FLAGS) -> GameState:
	var errors := []
	var s := GameState.create(5, ["kingdom", "beasts", "candlewake"], flags, {}, errors, "noonfork")
	assert_true(s != null, "the game starts: %s" % [errors])
	return s


func _first_army(s: GameState, fid: String) -> Army:
	for a in s.armies:
		if a.owner == fid and a.ruler == null:
			return a
	return null


func _caster(s: GameState, fid: String) -> UnitType:
	return OfficerRules.kind(s.find_faction(fid), String(OfficerData.CASTERS[fid].id))


func test_only_a_game_with_the_tick_has_them() -> void:
	var s := _three()
	assert_true(s.casters)
	for fid in ["kingdom", "beasts", "candlewake"]:
		var ut := _caster(s, fid)
		assert_true(ut != null, "%s has its caster" % fid)
		assert_true(OfficerRules.is_caster(ut))
		assert_eq(OfficerRules.kinds(s.find_faction(fid)).size(), 4)
		assert_eq(OfficerRules.command_of(Unit.new(ut, fid)), 3, "a poor leader")
		assert_eq(OfficerRules.leader_morale(ut), 1)
		assert_false(OfficerRules.line(ut.id).is_empty())
		assert_true(ut.trait_description.contains("at mastery +1"))
	assert_true(_caster(s, "candlewake").trait_description.contains("Keeps the Vigil in the field"))
	assert_false(_caster(s, "kingdom").trait_description.contains("Vigil"))
	var plain := FLAGS.duplicate()
	plain.erase("casters")
	var off := _three(plain)
	assert_false(off.casters)
	assert_eq(OfficerRules.kinds(off.find_faction("kingdom")).size(), 3, "hired commanders alone have three kinds")
	assert_false(off.to_dict().has("casters"))
	var no_magic := GameState.create(5, ["kingdom", "beasts"], {"rulers": true, "officers": true, "casters": true})
	assert_false(no_magic.casters, "no magic, no casters")
	var loaded := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(loaded != null and loaded.casters)
	assert_eq(JSON.stringify(loaded.to_dict()), JSON.stringify(s.to_dict()))


func test_a_caster_commander_is_hired_and_casts_like_a_mage_at_mastery_one() -> void:
	var s := _three()
	s.find_faction("kingdom").gold = 200
	var r := TurnResolver.resolve(s, {"kingdom": [RecruitOrder.new("sunstone_magister")]}, TurnResolver.seed_for_turn(s))
	var led: Array = r.new_state.armies.filter(func(a): return a.commander != null and a.commander.type.id == "sunstone_magister")
	assert_eq(led.size(), 1)
	assert_true(led[0].commander.given_name.begins_with("Magister "), led[0].commander.given_name)
	# in the rules' eyes it is a caster of the faction's schools
	var mine := _first_army(s, "kingdom")
	mine.commander = Unit.new(_caster(s, "kingdom"), "kingdom")
	var casters := MagicRules.casters(s, mine)
	assert_eq(casters.size(), 1)
	assert_eq(casters[0].kind, MagicRules.COMMANDER)
	assert_eq(casters[0].schools, MagicRules.schools("kingdom"))
	assert_eq(int(MagicRules.mastery_bonus(s, "kingdom", "sun", MagicRules.COMMANDER).value), 1)
	assert_eq(int(MagicRules.mastery_bonus(s, "kingdom", "sun", MagicRules.MAGE).value), 0)
	assert_eq(OfficerRules.casts_text(s, mine), "Casts nothing yet · Mastery 1", "before any spell is researched")
	# research Sunlance, and it casts it in battle from the second rank at +1
	s.find_faction("kingdom").researched.append({"node": "sunlance", "turn": 0})
	assert_true(MagicRules.known_spells(s, "kingdom").has("sunlance"))
	RulerRules.ruler_army(s, "kingdom").location = s.find_province(mine.location).neighbors[1]  # the ruler away: only the Magister can cast here
	assert_eq(OfficerRules.casts_text(s, mine), "Casts Sunlance · Mastery 1")
	var foe := _first_army(s, "beasts")
	foe.location = s.find_province(mine.location).neighbors[0]
	var fought := TurnResolver.resolve(s, {"beasts": [MoveOrder.new(foe.id, mine.location)]}, TurnResolver.seed_for_turn(s))
	var battles: Array = fought.events.filter(func(e): return e.type == "battle")
	assert_eq(battles.size(), 1)
	var casts: Array = battles[0].numbers.log.events.filter(func(e): return String(e.get("type", e.get("kind", ""))) == "bolt")
	assert_false(casts.is_empty(), "the Magister cast Sunlance")


func test_the_vigil_keeper_keeps_the_flame_from_falling() -> void:
	var s := _three()
	var host := _first_army(s, "candlewake")
	var away := ""
	for n in s.find_province(host.location).neighbors:
		if s.find_province(n).owner != "candlewake":
			away = n
	host.location = away
	for a in s.armies.duplicate():
		if a.location == away and a.id != host.id:
			s.armies.erase(a)
	host.flame = 2
	var plain := TurnResolver.resolve(s, {}, TurnResolver.seed_for_turn(s))
	assert_eq(plain.new_state.find_army(host.id).flame, 1, "a quiet turn abroad drops the flame")
	host.commander = Unit.new(_caster(s, "candlewake"), "candlewake")
	assert_true(OfficerRules.keeps_vigil(host))
	var kept := TurnResolver.resolve(s, {}, TurnResolver.seed_for_turn(s))
	assert_eq(kept.new_state.find_army(host.id).flame, 2, "under a Vigil-Keeper it does not fall")
	assert_false(OfficerRules.keeps_vigil(_first_army(s, "kingdom")))
