extends SceneTree
## 12-22 (docs/cloud-run-1222-neutrals.md): the fairness numbers of a map with its neutral holders placed, seat by seat.
## For each map id given (MapRegistry ids, or "new2:SEED" / "new3:SEED" for a land made from a seed, "new2m:", "new3l:" for a medium or large one) and each set of neutrals:
## its provinces and roads, the moves between rival capitals, and per seat: moves to the nearest Noonmark, the gold a turn of the
## neutral provinces within REACH moves of its capital (what a start can take by about turn 5), the strength (tiers summed) that
## stands on them, the weakest first step beside its capital, and (12-23) the land by terrain within 2 and within 4 moves, as
## plains/forest/hills (a faction's path can pay by terrain, so alike roads and gold are not the whole of "alike").
##   godot --headless --path . -s tools/balance/land_fairness.gd -- [--sets=varied,shuffled] [--seed=N] MAP [MAP ...]
const REACH := 2


func _initialize() -> void:
	var sets := ["varied"]
	var game_seed := 1
	var maps := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sets="):
			sets = Array(arg.trim_prefix("--sets=").split(","))
		elif arg.begins_with("--seed="):
			game_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("new"):
			maps.append(MapGen.id_for(int(arg.substr(3, 1)), int(arg.get_slice(":", 1)), arg.get_slice(":", 0).substr(4)))  # "new3m:7"
		else:
			maps.append(arg)
	print("| map | neutrals | provinces, roads | capitals apart | Noonmarks | per seat: moves to a Noonmark / gold within %d moves / strength on it / easiest first step / plains-forest-hills within 2, within 4 |" % REACH)
	print("|---|---|---|---|---|---|")
	for map_id in maps:
		for set_id in sets:
			print(_row(map_id, set_id, game_seed))
	quit(0)


func _row(map_id: String, set_id: String, game_seed: int) -> String:
	var rows := MapRegistry.provinces(map_id)
	var by_id := {}
	var roads := 0
	for p in rows:
		by_id[String(p.id)] = p
		roads += p.neighbors.size()
	var plan := NeutralData.plan(map_id, rows, set_id, game_seed)
	var caps := MapRegistry.capital_ids(map_id)
	var apart := []
	var seats := []
	var prizes := 0
	for pid in plan:
		prizes += 0 if String(plan[pid].prize).is_empty() else 1
	for c in caps:
		var d := NeutralData._steps(by_id, c)
		for o in caps:
			if o > c:
				apart.append(int(d[o]))
		var near := 99
		var gold := 0
		var strength := 0
		var first := 9
		for pid in plan:
			var tier := NeutralData.tier("" if String(plan[pid].hold) == NeutralData.HOLD else String(plan[pid].hold), int(by_id[pid].income))
			if not String(plan[pid].prize).is_empty():
				near = mini(near, int(d[pid]))
			if int(d[pid]) <= REACH:
				gold += int(by_id[pid].income)
				strength += tier
			if int(d[pid]) == 1:
				first = mini(first, tier)
		var land := {2: {"plains": 0, "forest": 0, "hills": 0}, 4: {"plains": 0, "forest": 0, "hills": 0}}
		for pid in by_id:
			if pid != c:
				for reach in land:
					if int(d.get(pid, 99)) <= reach:
						land[reach][String(by_id[pid].terrain)] += 1
		seats.append("%d / %d / %d / %d / %d-%d-%d, %d-%d-%d" % [near, gold, strength, first, land[2].plains, land[2].forest, land[2].hills,
			land[4].plains, land[4].forest, land[4].hills])
	var kinds := {}
	for pid in plan:
		kinds[String(plan[pid].hold)] = int(kinds.get(String(plan[pid].hold), 0)) + 1
	var parts := []
	for k in [NeutralData.HOLD, NeutralData.TOLL, NeutralData.DEN, NeutralData.TOWN, NeutralData.NOONWATCH]:
		parts.append("%d %s" % [int(kinds.get(k, 0)), k])
	apart.sort()
	return "| %s | %s (%s) | %d, %d | %s | %d | %s |" % [MapRegistry.display_name(map_id) if not MapGen.is_id(map_id) else "%s (%s)" % [MapRegistry.display_name(map_id), map_id],
		set_id if not set_id.is_empty() else "classic", ", ".join(parts), rows.size(), roads / 2, "-".join(apart.map(func(a): return str(a))), prizes, "; ".join(seats)]
