extends "res://tests/test_case.gd"
## 12-30: ArmyValue, the one number for what an army is worth. The last test holds it to the real battle rules.

const CROWN := "kingdom"
const CLANS := "beasts"


func _board() -> GameState:
	return GameState.create(1, [CROWN, CLANS], {"officers": true, "rulers": true})


func _army(s: GameState, fid: String, kinds: Dictionary, leader := "") -> Army:
	var f := s.find_faction(fid)
	var a := Army.new()
	a.id = fid + "_99"
	a.owner = fid
	for id in kinds:
		for i in int(kinds[id]):
			a.units.append(Unit.new(TurnResolver.recruitable_type(f, id), fid))
	if not leader.is_empty():
		a.commander = Unit.new(OfficerRules.kind(f, leader), fid)
	return a


func test_a_spearman_is_ten_and_more_are_more() -> void:
	var s := _board()
	assert_eq(ArmyValue.of_army(_army(s, CROWN, {"spearmen": 1})), 10)
	assert_eq(ArmyValue.of_army(_army(s, CROWN, {"spearmen": 5})), 50)
	assert_true(ArmyValue.of_army(_army(s, CROWN, {"knights": 1})) > 2 * ArmyValue.of_army(_army(s, CROWN, {"spearmen": 1})), "a Knight is worth more than two")
	assert_eq(ArmyValue.of_army(null), 0)


func test_a_leader_multiplies_and_the_best_one_counts() -> void:
	var s := _board()
	var plain := ArmyValue.of_army(_army(s, CROWN, {"spearmen": 10}))
	var led := _army(s, CROWN, {"spearmen": 10}, "knight_captain")
	assert_eq(ArmyValue.of_army(led), roundi(plain * float(ArmyValue.LEADS.knight_captain)))
	var second := _army(s, CROWN, {"spearmen": 10}, "banneret")
	assert_eq(ArmyValue.of_side([led, second]), roundi(2 * plain * float(ArmyValue.LEADS.knight_captain)), "one side has one best commander")
	assert_true(ArmyValue.of_army(_army(s, CROWN, {}, "knight_captain")) > 0, "alone it is worth itself")
	led.ruler = Unit.new(RulerRules.ruler_army(s, CROWN).ruler.type, CROWN)
	assert_true(ArmyValue.of_army(led) > roundi(plain * float(ArmyValue.LEADS.knight_captain)), "a ruler adds to a commander")


func test_wounds_count_for_less_than_they_look() -> void:
	var s := _board()
	var a := _army(s, CROWN, {"knights": 4})
	var whole := ArmyValue.of_army(a)
	for u in a.units:
		u.current_hp = u.type.hp / 2
	var hurt := ArmyValue.of_army(a)
	assert_true(hurt < whole and hurt > whole * 0.65, "%d of %d at half" % [hurt, whole])
	assert_eq(ArmyValue.of_whole(a), whole, "and what it will be when healed")


func test_the_parts_add_up() -> void:
	var s := _board()
	var a := _army(s, CROWN, {"spearmen": 3, "knights": 2, "crossbowmen": 1}, "lord_marshal")
	a.units[0].current_hp = 3
	for army in [a, _army(s, CLANS, {"tuskers": 3}), _army(s, CROWN, {}, "banneret")]:
		var sum := 0
		for p in ArmyValue.parts(army, s):
			sum += int(p.value)
		assert_eq(sum, ArmyValue.of_army(army, s))


func test_every_recruit_and_leader_was_measured() -> void:
	for f in FactionData.create_factions([CROWN, CLANS, "candlewake"]):
		for ut in f.unit_types:
			if ut.trait_id != MagicData.MAGE_TRAIT and ut.trait_id != FortData.ENGINE_TRAIT:
				assert_true(ArmyValue.WORTH.has(ut.id), "%s has a measured worth: run tools/balance/army_worth.gd when a unit is added" % ut.id)
		assert_true(ArmyValue.LEADS.has(f.commander_type.id), "%s too" % f.commander_type.id)


## The number is only worth showing if it says who wins: forty battles between armies it calls well apart, by the real rules.
func test_the_worthier_side_wins() -> void:
	var s := _board()
	var place := Province.new()
	place.id = "field"
	place.name = "a field"
	place.terrain = "plains"
	var pairs := [
		[_army(s, CROWN, {"spearmen": 6}, "knight_captain"), _army(s, CLANS, {"tuskers": 4})],
		[_army(s, CROWN, {"knights": 2, "crossbowmen": 2}), _army(s, CLANS, {"war_bear": 2, "fangthrowers": 3}, "warchief")],
		[_army(s, CROWN, {"crossbowmen": 9}, "banneret"), _army(s, CLANS, {"tuskers": 5}, "fang_sworn")],
		[_army(s, CROWN, {"spearmen": 12}), _army(s, CLANS, {"fangthrowers": 7}, "packmother")],
	]
	var right := 0
	var fought := 0
	for p in pairs:
		var ours := ArmyValue.of_army(p[0])
		var theirs := ArmyValue.of_army(p[1])
		if maxi(ours, theirs) < 1.2 * mini(ours, theirs):
			continue
		for i in 10:
			var r := AutoBattleResolver.fight([{"faction": CLANS, "armies": [p[1]]}, {"faction": CROWN, "armies": [p[0]]}],
				{"kind": "province", "defender": CLANS, "province": place, "province_ids": ["field"], "state": s}, SeededRNG.new(100 + i))
			right += int((String(r.result.winner) == CROWN) == (ours > theirs))
			fought += 1
	assert_true(fought >= 20, "enough of them are well apart: %d" % fought)
	assert_true(right >= roundi(fought * 0.8), "the worthier side won %d of %d" % [right, fought])


func test_a_battle_is_as_big_as_its_lesser_side() -> void:
	var s := _board()
	var capital := ""
	var field := ""
	for p in s.provinces:
		if p.is_capital:
			capital = p.id
		else:
			field = p.id
	var host := _army(s, CROWN, {"knights": 10}, "knight_captain")
	var scout := _army(s, CLANS, {"fangthrowers": 1})
	var fought := func(a: Army, b: Army, at: String) -> float:
		return ArmyValue.battle_size(AutoBattleResolver.fight([{"faction": CLANS, "armies": [b]}, {"faction": CROWN, "armies": [a]}],
			{"kind": "province", "defender": CLANS, "province": s.find_province(at), "province_ids": [at], "state": s}, SeededRNG.new(3), true).log, s)
	assert_eq(roundi(fought.call(host, scout, field)), ArmyValue.of_army(scout))
	assert_eq(roundi(fought.call(host, scout, capital)), roundi(1.5 * ArmyValue.of_army(scout)), "a capital makes it bigger")
	var led := _army(s, CLANS, {"tuskers": 4}, "warchief")
	assert_true(absf(fought.call(host, led, field) - ArmyValue.of_army(led)) <= 1.0, "the log says what the army is worth: %s and %d" % [fought.call(host, led, field), ArmyValue.of_army(led)])
	assert_eq(ArmyValue.battle_size({}), 0.0)
