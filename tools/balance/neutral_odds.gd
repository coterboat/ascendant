extends SceneTree
## 12-22 (docs/cloud-run-1222-neutrals.md): how hard each kind of neutral holder is, in the forecast's own numbers.
## For each faction and each kind's garrison (on its usual terrain), the forecast win rate of the faction's start army plus N
## recruits bought with G gold of its cheapest sensible mix (gold in steps), so a tier can be read as "gold of army it takes".
##   godot --headless --path . -s tools/balance/neutral_odds.gd
const KINDS := [["hold", "hills", 6, ""], ["hold", "plains", 9, ""], ["toll", "hills", 5, ""], ["den", "forest", 7, ""], ["town", "hills", 8, ""],
	["noonwatch", "forest", 6, "noonmark"], ["noonwatch", "plains", 9, "high_noon"]]
const GOLD := [0, 30, 60, 100, 150, 200, 260, 330, 400, 500]
## 12-23: `-- --hosts` reads the guardian hosts of a game with landmarks (HostData), each dealt for three seeds and averaged:
## [host id, terrain, income, fighters deeper (the distance from a capital)].
const HOSTS := [["toll", "hills", 5, 0], ["den", "forest", 7, 0], ["town", "hills", 8, 0], ["stonewardens", "hills", 5, 0], ["barrow", "hills", 8, 0],
	["noonwatch", "forest", 6, 2], ["noonwatch", "forest", 6, 4], ["marshal", "hills", 8, 0]]


func _initialize() -> void:
	var samples := 60
	print("| holder | faction | " + " | ".join(GOLD.map(func(g): return "+%d" % g)) + " |")
	print("|---|---|" + "---|".repeat(GOLD.size()))
	var only := OS.get_environment("ONLY")
	if OS.get_cmdline_user_args().has("--hosts"):
		for h in HOSTS:
			for fid in ["kingdom", "beasts", "candlewake"]:
				var cells := []
				for gold in GOLD:
					var sum := 0.0
					for deal in 3:
						sum += _rate(fid, [h[0], h[1], h[2], ""], gold, 20, deal + 1, int(h[3]))
					cells.append("%d%%" % roundi(100.0 * sum / 3.0))
				print("| %s%s (%d fighters) | %s | %s |" % [HostData.host_name(h[0], h[1]), " +%d" % int(h[3]) if int(h[3]) > 0 else "",
					HostData.deal(h[0], h[1], h[2], 1, int(h[3])).size(), fid, " | ".join(cells)])
		quit(0)
		return
	for k in KINDS:
		if not only.is_empty() and k[0] != only:
			continue
		for fid in ["kingdom", "beasts", "candlewake"]:
			var cells := []
			for gold in GOLD:
				cells.append("%d%%" % roundi(100.0 * _rate(fid, k, gold, samples)))
			print("| %s %s %d%s | %s | %s |" % [k[0], k[1], k[2], " " + k[3] if k[3] != "" else "", fid, " | ".join(cells)])
	quit(0)


func _rate(fid: String, k: Array, gold: int, samples: int, deal: int = 0, deeper: int = 0) -> float:
	var row := FactionData.row(fid)
	var types := {}
	var f: Faction = null
	for x in FactionData.create_factions(["kingdom", "beasts", "candlewake"], "noonfork"):
		if x.id == fid:
			f = x
	for ut in f.unit_types:
		types[ut.id] = ut
	var army := Army.new()
	army.id = "%s-1" % fid
	army.owner = fid
	var start: Array = row.get("start_army", row.unit_types.map(func(u): return u.id))
	for id in start:
		army.units.append(Unit.new(types[id], fid))
	army.commander = Unit.new(f.commander_type, fid)
	# recruits: cycle the faction's first three unit types while gold lasts
	var order: Array = row.unit_types.slice(0, 3).map(func(u): return u.id)
	var i := 0
	var misses := 0
	while misses < order.size():
		var ut: UnitType = types[order[i % order.size()]]
		i += 1
		if ut.cost <= gold:
			gold -= ut.cost
			army.units.append(Unit.new(ut, fid))
			misses = 0
		else:
			misses += 1
	var p := Province.new()
	p.id = "x"
	p.name = "X"
	p.terrain = k[1]
	p.income = k[2]
	p.hold = "" if k[0] == "hold" else k[0]
	p.prize = k[3]
	var holds := IndependentData.faction()
	var htypes := {}
	for ut in holds.unit_types:
		htypes[ut.id] = ut
	var g := Army.new()
	g.id = "free-x"
	g.owner = IndependentData.FACTION_ID
	for id in (HostData.deal(p.hold, p.terrain, p.income, deal, deeper) if deal > 0 else NeutralRules.roster(p)):
		g.units.append(Unit.new(htypes[id], IndependentData.FACTION_ID))
	if (HostData.has_captain(p.hold, p.income) if deal > 0 else NeutralData.has_captain(p.hold, p.income)):
		g.commander = Unit.new(holds.commander_type, IndependentData.FACTION_ID)
	var wins := 0
	for s in samples:
		var a := _copy(army, types, f)
		var d := _copy(g, htypes, holds)
		var r := AutoBattleResolver.resolve(a, d, p, SeededRNG.new(1000 + s))
		if String(r.result.winner) == fid:
			wins += 1
	return float(wins) / samples


func _copy(a: Army, types: Dictionary, f: Faction) -> Army:
	var b := Army.new()
	b.id = a.id
	b.owner = a.owner
	for u in a.units:
		b.units.append(Unit.new(types[u.type.id], a.owner))
	if a.commander != null:
		b.commander = Unit.new(f.commander_type, a.owner)
	return b
