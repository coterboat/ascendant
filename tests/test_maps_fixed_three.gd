extends "res://tests/test_case.gd"
## 12-23 (docs/cloud-run-1222-neutrals.md): the fixed test maps for three of other shapes, Longmarch (a ring with one gate between
## each pair) and Broadmead (wide open, a rich middle). Each holds together, every third is alike so every seat is the same land,
## its points leave room for every plate, and a game on it is made, saved and loaded.

const MAPS := {"longmarch": {"provinces": 21, "roads": 27, "apart": 6}, "broadmead": {"provinces": 28, "roads": 51, "apart": 6}}


func _rows(map_id: String) -> Dictionary:
	var out := {}
	for p in MapRegistry.provinces(map_id):
		out[String(p.id)] = p
	return out


func test_each_map_holds_together_and_every_third_is_alike() -> void:
	for map_id in MAPS:
		var want: Dictionary = MAPS[map_id]
		var rows := _rows(map_id)
		assert_eq(rows.size(), int(want.provinces), map_id)
		assert_true(MapRegistry.ids().has(map_id))
		assert_eq(MapRegistry.capital_ids(map_id), ["crownkeep", "fangridge", "vigilmere"])
		var roads := 0
		var names := {}
		for id in rows:
			names[String(rows[id].name)] = true
			for n in rows[id].neighbors:
				assert_true(rows.has(String(n)) and rows[String(n)].neighbors.has(id), "%s: the road %s-%s runs both ways" % [map_id, id, n])
				roads += 1
			var twin := MapRegistry.twin_of(map_id, id)
			var canon: Dictionary = rows[String(twin.canon)]
			for key in ["terrain", "income", "is_capital", "has_fort"]:
				assert_eq(rows[id][key], canon[key], "%s: %s is as its twin %s (%s)" % [map_id, id, twin.canon, key])
			assert_eq(String(rows[id].get("hold", "")), String(canon.get("hold", "")))
			assert_eq(String(rows[id].get("prize", "")), String(canon.get("prize", "")))
			var a: Array = rows[id].neighbors.map(func(n): return String(MapRegistry.twin_of(map_id, String(n)).canon))
			var b: Array = canon.neighbors.map(func(n): return String(MapRegistry.twin_of(map_id, String(n)).canon))
			a.sort()
			b.sort()
			assert_eq(a, b, "%s: %s has its twin's roads" % [map_id, id])
		assert_eq(names.size(), rows.size(), "%s: no name twice" % map_id)
		assert_eq(roads / 2, int(want.roads), map_id)
		for c in MapRegistry.capital_ids(map_id):
			var d := NeutralData._steps(rows, c)
			assert_eq(d.size(), rows.size(), "%s is one piece" % map_id)
			for o in MapRegistry.capital_ids(map_id):
				if o != c:
					assert_eq(int(d[o]), int(want.apart), "%s: %s to %s" % [map_id, c, o])


func test_the_shapes_are_what_they_are_for() -> void:
	var ring := _rows("longmarch")
	for k in 3:
		var t: Dictionary = MapRegistry.Longmarch.THIRDS[k]
		var nx: Dictionary = MapRegistry.Longmarch.THIRDS[(k + 1) % 3]
		var pv: Dictionary = MapRegistry.Longmarch.THIRDS[(k + 2) % 3]
		var shut := {String(t.cap): 0}
		var queue := [String(t.cap)]
		while not queue.is_empty():
			var at: String = queue.pop_front()
			for n in ring[at].neighbors:
				if not shut.has(String(n)) and String(n) != String(t.X) and String(n) != String(pv.X):
					shut[String(n)] = 1
					queue.append(String(n))
		assert_false(shut.has(String(nx.cap)), "Longmarch: with its two gates shut, %s reaches nobody (%s)" % [t.cap, nx.cap])
		assert_true(bool(ring[String(t.X)].has_fort) and String(ring[String(t.X)].hold) == NeutralData.TOWN, "the gate is a walled town")
		assert_eq(String(ring[String(t.H)].prize), NeutralData.NOONMARK, "each player's own Noonmark, behind the capital")
	assert_eq(ring.values().filter(func(p): return bool(p.has_fort)).size(), 6, "three capitals and three gates: no other fort")
	var open := _rows("broadmead")
	assert_eq(open.values().filter(func(p): return bool(p.has_fort)).size(), 3, "Broadmead: no fort but the capitals")
	for id in open:
		if not open[id].is_capital and id != MapRegistry.Broadmead.HUB:
			assert_true(int(open[id].income) <= 6 and NeutralData.tier("" if String(open[id].hold) == NeutralData.HOLD else String(open[id].hold), int(open[id].income)) == 1,
				"Broadmead: %s is small and weakly held" % id)
	assert_eq(String(open[MapRegistry.Broadmead.HUB].prize), NeutralData.HIGH_NOON)
	assert_eq(int(open[MapRegistry.Broadmead.HUB].income), 12, "the rich middle")


func test_they_are_drawn_with_room_and_a_game_on_each_saves_and_loads() -> void:
	for map_id in MAPS:
		var at := MapRegistry.positions(map_id)
		var rows := _rows(map_id)
		assert_eq(at.size(), rows.size())
		var ids := at.keys()
		var closest := 1.0e9
		for i in ids.size():
			assert_true(Rect2(Vector2(-100, -100), MapRegistry.land_extent(map_id)).grow(-112).has_point(at[ids[i]]), "%s: %s's land is inside the baked rectangle" % [map_id, ids[i]])
			for j in range(i + 1, ids.size()):
				closest = minf(closest, at[ids[i]].distance_to(at[ids[j]]))
		assert_true(closest >= 113.0, "%s: every two provinces are at least 113 apart (%.0f)" % [map_id, closest])
		for id in rows:
			for n in rows[id].neighbors:
				var mid: Vector2 = (at[id] + at[String(n)]) * 0.5
				for other in ids:
					if other != id and other != String(n):
						assert_true(mid.distance_to(at[other]) >= at[id].distance_to(at[String(n)]) * 0.5 - 1.0, "%s: %s does not stand between %s and %s" % [map_id, other, id, n])
		var errors := []
		var s := GameState.create(9, ["kingdom", "beasts", "candlewake"], {"independents": true, "paths": true, "sieges": true, "land_win": true}, {}, errors, map_id)
		assert_true(s != null, "%s: %s" % [map_id, errors])
		for p in s.provinces:
			if not p.is_capital:
				assert_true(s.garrison_at(p.id) != null)
				assert_eq(p.hold if not p.hold.is_empty() else NeutralData.HOLD, String(rows[p.id].hold))
		var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), errors)
		assert_true(back != null and JSON.stringify(back.to_dict()) == JSON.stringify(s.to_dict()), "%s saves and loads: %s" % [map_id, errors])
