extends "res://tests/test_case.gd"
## 12-22 (docs/cloud-run-1222-neutrals.md): Highnoon, the bigger map for three (data/maps/highnoon.gd). Its rows hold together, every
## third is alike, the capitals are six moves apart three ways, a Noonmark lies on each seam three moves from both neighbours and
## the High Noonmark in the middle four from all, it is drawn with room for every plate, and a game on it is made, saved and
## played. The maps of always are what they were.

const MAP := "highnoon"
const H := MapRegistry.Highnoon


func _rows() -> Dictionary:
	var out := {}
	for p in MapRegistry.provinces(MAP):
		out[String(p.id)] = p
	return out


func _steps(rows: Dictionary, from: String, shut: Array = []) -> Dictionary:
	var out := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for n in rows[at].neighbors:
			if not out.has(String(n)) and not shut.has(String(n)):
				out[String(n)] = int(out[at]) + 1
				queue.append(String(n))
	return out


func test_the_rows_hold_together() -> void:
	var rows := _rows()
	assert_eq(rows.size(), 28)
	assert_eq(MapRegistry.provinces(MAP).size(), 28, "no id twice")
	assert_true(MapRegistry.ids().has(MAP) and MapRegistry.ids()[0] == MapRegistry.DEFAULT, "in the picker, after the default")
	assert_eq(MapRegistry.seats(MAP), 3)
	assert_eq(MapRegistry.capital_ids(MAP), ["crownkeep", "fangridge", "vigilmere"])
	assert_eq(MapRegistry.home_capital(MAP, "candlewake"), "vigilmere")
	var roads := 0
	var names := {}
	for id in rows:
		names[String(rows[id].name)] = true
		for n in rows[id].neighbors:
			assert_true(rows.has(String(n)), "%s's neighbour %s is on the map" % [id, n])
			assert_true(rows[String(n)].neighbors.has(id), "the road %s-%s runs both ways" % [id, n])
			roads += 1
		assert_true(["plains", "forest", "hills"].has(String(rows[id].terrain)))
	assert_eq(names.size(), 28, "no name twice")
	assert_eq(roads / 2, 39)
	assert_eq(_steps(rows, "crownkeep").size(), 28, "one piece")


func test_every_third_is_alike() -> void:
	var rows := _rows()
	for kind in H.THIRDS[0]:
		var first: Dictionary = rows[String(H.THIRDS[0][kind])]
		for k in [1, 2]:
			var row: Dictionary = rows[String(H.THIRDS[k][kind])]
			for key in ["terrain", "income", "is_capital", "has_fort"]:
				assert_eq(row[key], first[key], "%s of third %d: %s" % [kind, k, key])
			assert_eq(String(row.get("hold", "")), String(first.get("hold", "")))
			assert_eq(String(row.get("prize", "")), String(first.get("prize", "")))
			assert_eq(row.neighbors.size(), first.neighbors.size())
			assert_eq(MapRegistry.twin_of(MAP, String(row.id)), {"canon": String(first.id), "turn": k, "flip": false})
			# the roads turn with the wheel: each neighbour's twin is a neighbour of the twin
			var want: Array = first.neighbors.map(func(n): return String(MapRegistry.twin_of(MAP, String(n)).canon))
			var got: Array = row.neighbors.map(func(n): return String(MapRegistry.twin_of(MAP, String(n)).canon))
			want.sort()
			got.sort()
			assert_eq(got, want, "%s of third %d has its twin's roads" % [kind, k])
	assert_eq(MapRegistry.twin_of(MAP, H.HUB).canon, H.HUB, "the middle is its own twin")
	var gold := 0
	for kind in H.THIRDS[0]:
		gold += int(rows[String(H.THIRDS[0][kind])].income)
	assert_eq(gold, 68, "a third's gold, its Noonmark's province included")


func test_capitals_are_six_apart_three_ways_and_the_noonmarks_lie_between_them() -> void:
	var rows := _rows()
	var caps := MapRegistry.capital_ids(MAP)
	for k in 3:
		var t: Dictionary = H.THIRDS[k]
		var nx: Dictionary = H.THIRDS[(k + 1) % 3]
		var from := _steps(rows, String(t.cap))
		assert_eq(rows[String(t.cap)].neighbors.size(), 3, "three roads out of a capital")
		for other in caps:
			if other != String(t.cap):
				assert_eq(int(from[other]), 6, "%s to %s" % [t.cap, other])
		assert_eq(int(from[String(t.P)]), 3, "its seam's Noonmark is three moves out")
		assert_eq(int(_steps(rows, String(nx.cap))[String(t.P)]), 3, "and three from the neighbour it lies before")
		assert_eq(int(from[H.HUB]), 4, "the middle is four from every capital")
		assert_eq(int(from[String(t.F)]), 2, "its fort two moves out")
		# three ways to the next capital: the seam's Noonmark, the inner crossroads, the middle road
		assert_eq(int(_steps(rows, String(t.cap), [String(t.I)])[String(nx.cap)]), 6, "by the Noonmark, with the crossroads shut")
		assert_eq(int(_steps(rows, String(t.cap), [String(t.P)])[String(nx.cap)]), 6, "by the crossroads, with the Noonmark shut")
		assert_eq(int(_steps(rows, String(t.cap), [String(t.P), String(t.S), String(nx.F)])[String(nx.cap)]), 6, "by the middle road")
		assert_false(_steps(rows, String(t.cap), [String(t.I), String(H.THIRDS[(k + 2) % 3].I), String(t.P), String(H.THIRDS[(k + 2) % 3].P)]).has(String(nx.cap)),
			"with its two crossroads and two Noonmarks shut, a third is cut off: the chokepoints")
	assert_eq(String(rows[H.HUB].prize), NeutralData.HIGH_NOON)
	assert_eq(MapRegistry.provinces(MAP).filter(func(p): return String(p.get("prize", "")) == NeutralData.NOONMARK).size(), 3)


func test_it_is_drawn_with_room_for_every_plate_inside_the_land_baked_for_it() -> void:
	var at := MapRegistry.positions(MAP)
	assert_eq(at.size(), 28)
	var board := MapRegistry.board_size(MAP)
	var extent := MapRegistry.land_extent(MAP)
	assert_eq(MapRegistry.land_extent(""), Vector2(1200, 800), "the Twin Isle's land is baked as always")
	assert_eq(MapRegistry.land_extent("noonfork"), Vector2(1200, 800), "and Noonfork's")
	var ids := at.keys()
	var closest := 1.0e9
	for i in ids.size():
		var p: Vector2 = at[ids[i]]
		assert_true(p.x >= 70 and p.x <= board.x - 70 and p.y >= 35 and p.y <= board.y - 60, "%s stands on the board (%s)" % [ids[i], p])
		assert_true(Rect2(Vector2(-100, -100), extent).grow(-112).has_point(p), "%s's land ends inside the baked rectangle" % ids[i])
		for j in range(i + 1, ids.size()):
			closest = minf(closest, p.distance_to(at[ids[j]]))
	assert_true(closest >= 113.0, "every two provinces are at least 113 apart, as on a new land (%.0f)" % closest)
	assert_eq(at[H.HUB], H.CENTRE)
	var rows := _rows()
	# a road only where nothing stands near the line between its ends, so the drawn land touches where the rules say it does
	for id in rows:
		for n in rows[id].neighbors:
			var a: Vector2 = at[id]
			var b: Vector2 = at[String(n)]
			var mid := (a + b) * 0.5
			for other in ids:
				if other != id and other != String(n):
					assert_true(mid.distance_to(at[other]) >= a.distance_to(b) * 0.5 - 1.0, "%s does not stand between %s and %s" % [other, id, n])
	var sym := MapRegistry.symmetry(MAP)
	assert_eq(String(sym.mode), "rotate3")
	assert_eq(MapRegistry.symmetry("noonfork").centre, MapRegistry.Noonfork.CENTRE, "Noonfork's wheel is its own")
	assert_eq(MapRegistry.wheel_point(Vector2(1, 0), 0), MapRegistry.positions("noonfork")["crownkeep"], "and its points are where they were")


func test_a_game_on_it_has_the_holders_and_prizes_its_rows_name_and_saves_and_loads() -> void:
	for set_id in ["", NeutralData.VARIED]:
		var errors := []
		var s := GameState.create(9, ["kingdom", "beasts", "candlewake"], {"independents": true, "paths": true, "sieges": true, "land_win": true,
			"neutrals": set_id}, {}, errors, MAP)
		assert_true(s != null, "%s" % [errors])
		assert_eq(s.neutrals, NeutralData.VARIED, "the map's own holders, whatever the set asked for")
		assert_eq(LandWin.need(s), 19, "two thirds of 28, rounded up")
		var rows := _rows()
		for p in s.provinces:
			assert_eq(p.prize, String(rows[p.id].get("prize", "")))
			if not p.is_capital:
				assert_eq(p.hold if not p.hold.is_empty() else NeutralData.HOLD, String(rows[p.id].hold), "%s's holder" % p.id)
				assert_true(s.garrison_at(p.id) != null)
		assert_eq(s.garrison_at(H.HUB).units.size(), int(NeutralData.PRIZES[NeutralData.HIGH_NOON].guard), "the middle has the biggest guard")
		var names := {}
		for p in s.provinces:
			if not p.prize.is_empty():
				names[NeutralRules.prize_name(s, p)] = true
		assert_eq(names.size(), 4, "four Noonmarks, four names: %s" % [names.keys()])
		var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), errors)
		assert_true(back != null, "%s" % [errors])
		assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(s.to_dict()))
	var two := GameState.create(9, ["kingdom", "beasts"], {"independents": true}, {}, [], MAP)
	assert_true(two != null and two.garrison_at("vigilmere") != null, "with two players the third capital is a free citadel")
	var bare := GameState.create(9, ["kingdom", "beasts", "candlewake"], {}, {}, [], MAP)
	assert_eq(bare.find_province(H.HUB).prize, NeutralData.HIGH_NOON, "without independents the Noonmarks are still prizes, unguarded")
	assert_eq(bare.find_province(H.HUB).hold, "", "and nobody holds them")
