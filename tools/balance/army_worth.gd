extends SceneTree
## 12-30: what a fighter is really worth, measured. Fights random battles between armies of every faction (mixed, wounded, led and not) with
## the real rules, and prints one JSON line a battle for tools/balance/army_worth.py, which fits one worth per kind of fighter and
## checks every way the game measures an army against who really won. Plain ground; one
## army in four has its ruler with it; no spells. The last number of a line is the computer player's own guess (AIPlayer._value_of).
##   godot --headless --path . -s tools/balance/army_worth.gd -- --battles 3000 --seed 1 > battles.jsonl
const FACTIONS := ["kingdom", "beasts", "candlewake"]
const OTHER_RULERS := {"kingdom": {"ruler": "aurel_king"}, "beasts": {"ruler": "thornmane_avatar"}, "candlewake": {"ruler": "mother_tallow"}}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var battles := int(args[args.find("--battles") + 1]) if args.has("--battles") else 1000
	var seed_ := int(args[args.find("--seed") + 1]) if args.has("--seed") else 1
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var s := GameState.create(seed_, FACTIONS, {"officers": true, "rulers": true, "independents": true, "neutrals": NeutralData.VARIED},
		OTHER_RULERS if args.has("--other-rulers") else {}, [], "noonfork")
	var place := Province.new()
	place.id = "a_plain_field"
	place.name = "a plain field"
	place.terrain = "plains"
	for i in battles:
		var a: String = FACTIONS[r.randi_range(0, 2)]
		var b: String = FACTIONS[r.randi_range(0, 2)]
		while b == a:
			b = FACTIONS[r.randi_range(0, 2)]
		var gold := float(r.randi_range(35, 260))
		var one := _army(s, r, a, gold)
		var two := _army(s, r, b, gold * r.randf_range(0.55, 1.8))
		var sides := [{"faction": a, "armies": [one]}, {"faction": b, "armies": [two]}]
		var before := [_row(one), _row(two)]
		var guess := AIPlayer._value_of(AIPlayer._side_summary(_all(one)), AIPlayer._side_summary(_all(two)))
		if a > b:
			sides.reverse()
		var out := AutoBattleResolver.fight(sides, {"kind": "province", "defender": b, "province": place, "province_ids": [place.id], "state": s},
			SeededRNG.new(seed_ * 100003 + i))
		print("@", JSON.stringify([before[0], before[1], int(out.result.winner == a), snappedf(guess, 0.0001)]))
	quit(0)


func _army(s: GameState, r: RandomNumberGenerator, fid: String, gold: float) -> Army:
	var f := s.find_faction(fid)
	var a := Army.new()
	a.id = fid + "_1"
	a.owner = fid
	a.location = "a_plain_field"
	var kinds := []
	for k in r.randi_range(1, 4):
		kinds.append(f.unit_types[r.randi_range(0, f.unit_types.size() - 1)])
	var worn := r.randf() < 0.4
	while gold > 0.0 or a.units.is_empty():
		var ut: UnitType = kinds[r.randi_range(0, kinds.size() - 1)]
		var u := Unit.new(ut, fid)
		if worn:
			u.current_hp = maxi(1, roundi(ut.hp * r.randf_range(0.25, 1.0)))
		a.units.append(u)
		gold -= maxf(ut.cost, 6.0)
	if r.randf() < 0.7:
		var leaders := OfficerRules.kinds(f)
		a.commander = Unit.new(leaders[r.randi_range(0, leaders.size() - 1)], fid)
	var ruling: Army = RulerRules.ruler_army(s, fid)
	if ruling != null and r.randf() < 0.25:
		a.ruler = Unit.new(ruling.ruler.type, fid)
	return a


func _all(a: Army) -> Array:
	return a.units + ([a.commander] if a.commander != null else []) + ([a.ruler] if a.ruler != null else [])


## [[kind id, attack, defense, hp now, hp full, morale, cost, leader], ...]
func _row(a: Army) -> Array:
	var out := []
	for u in _all(a):
		out.append([a.owner + "/" + u.type.id, u.type.attack, u.type.defense, u.current_hp, u.type.hp, u.type.morale, u.type.cost, int(u == a.commander) + 2 * int(u == a.ruler)])
	return out
