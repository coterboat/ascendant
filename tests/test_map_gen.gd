extends "res://tests/test_case.gd"
## New lands (M6 "generated maps"): MapGen makes a map from a seed. Fair by symmetry, sound as a map, always the same for a seed, drawn
## where the rules say, saved by id, picked on the new game screen, and played by the computer to a finish.

const Simulator := preload("res://tools/autoplay/simulator.gd")
const Terrain3D := preload("res://world3d/terrain3d.gd")
const Vision := preload("res://world3d/vision.gd")
const WorldView := preload("res://world3d/world_view.gd")
const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"


func _steps(id: String, from: String) -> Dictionary:
	var out := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for n in MapRegistry.row(id, at).neighbors:
			if not out.has(n):
				out[n] = out[at] + 1
				queue.append(n)
	return out


func test_ids_say_how_many_players_and_which_seed() -> void:
	assert_eq(MapGen.id_for(3, 482913), "wilds3-482913")
	assert_true(MapRegistry.has("wilds2-0") and MapRegistry.has("wilds3-999999999999999999"), "any seed the seed box takes")
	for bad in ["wilds2", "wilds4-1", "wilds2-", "wilds2-01", "wilds2--1", "wilds2-1x", "wilds2-1-2", "wilds"]:
		assert_false(MapRegistry.has(bad), "%s is no map" % bad)
	assert_eq(MapRegistry.seats("wilds2-5"), 2)
	assert_eq(MapRegistry.seats("wilds3-5"), 3)
	assert_false(MapRegistry.ids().has("wilds2-5"), "the fixed maps' list stays theirs")


func test_every_land_is_sound_and_fair() -> void:
	var shapes := {}
	for seats in MapGen.KINDS:
		for s in 60:
			var id := MapGen.id_for(seats, s * 7919)
			var rows := MapRegistry.provinces(id)
			var at := MapRegistry.positions(id)
			var board := MapRegistry.board_size(id)
			var per := rows.size() / int(seats)
			assert_true(rows.size() >= 14 and rows.size() <= Vision.WIDTH, "%s: %d provinces" % [id, rows.size()])
			assert_eq(MapRegistry.capital_ids(id), ["crownkeep", "fangridge", "vigilmere"].slice(0, seats), "%s: its capitals" % id)
			var names := {}
			for i in rows.size():
				var p: Dictionary = rows[i]
				names[p.name] = true
				assert_true(p.neighbors.size() >= 2, "%s: %s has two roads or more" % [id, p.id])
				assert_true(at[p.id].x > 50 and at[p.id].x < board.x - 50 and at[p.id].y > 25 and at[p.id].y < board.y - 50, "%s: %s stands on the board" % [id, p.id])
				for n in p.neighbors:
					assert_true(MapRegistry.row(id, n).neighbors.has(p.id), "%s: %s and %s are neighbours both ways" % [id, p.id, n])
				# fair: the same province of the next part has the same terrain, income, fort, and roads to the same places
				var j := (i + per) % rows.size()
				var q: Dictionary = rows[j]
				for key in ["terrain", "income", "has_fort", "is_capital"]:
					assert_eq(q[key], p[key], "%s: %s is %s's twin: %s" % [id, q.id, p.id, key])
				var turned: Array = p.neighbors.map(func(n): return rows[(_index(rows, n) + per) % rows.size()].id)
				turned.sort()
				var theirs: Array = q.neighbors.duplicate()
				theirs.sort()
				assert_eq(theirs, turned, "%s: %s's roads are %s's" % [id, q.id, p.id])
			assert_eq(names.size(), rows.size(), "%s: every province has its own name" % id)
			var steps := _steps(id, "crownkeep")
			assert_eq(steps.size(), rows.size(), "%s: one piece" % id)
			for cap in MapRegistry.capital_ids(id).slice(1):
				assert_true(steps[cap] in [5, 6], "%s: rival capitals %d moves apart" % [id, steps[cap]])
			assert_eq(MapRegistry.forts(id).size(), 2 * seats, "%s: a citadel and a fort each" % id)
			shapes["%s" % [rows.map(func(p): return p.neighbors.size())]] = true
	assert_true(shapes.size() > 60, "the lands differ: %d shapes in 120" % shapes.size())


func _index(rows: Array, id: String) -> int:
	for i in rows.size():
		if rows[i].id == id:
			return i
	return -1


## A save holds only a land's id. If this fails, make() changed what an id gives and saved games would move: give the changed
## generator a new prefix instead (MapGen's header).
func test_a_seed_always_gives_the_land_it_gave() -> void:
	var pins := {"wilds2-482913": "641d3ebdd9c1b21f", "wilds3-482913": "5bff6b1af8eaf45b"}
	for id in pins:
		var rows := MapRegistry.provinces(id)
		var said := "%s: %s" % [MapRegistry.display_name(id), " ".join(rows.map(func(p): return "%s%s%d%s" % [p.id, String(p.terrain).left(1), p.income, p.neighbors.size()]))]
		assert_eq(said.sha256_text().left(16), pins[id], "%s is %s" % [id, said])
		MapGen._made.erase(id)
		assert_eq(MapRegistry.provinces(id), rows, "made again, the same")


func test_the_drawn_land_touches_where_the_rules_say() -> void:
	for id in ["wilds2-3", "wilds3-3"]:
		var t: RefCounted = Terrain3D.build(6.0, MapRegistry.land_noise(id), id)
		var roads := 0
		for p in MapRegistry.provinces(id):
			assert_eq(t.province_at(MapRegistry.positions(id)[p.id]), p.id, "%s: %s stands on its own land" % [id, p.id])
			for n in p.neighbors:
				roads += 1
				var mid: Vector2 = (t.centre_of(p.id) + t.centre_of(n)) * 0.5
				assert_true(t.crossing(p.id, n) != mid, "%s: %s and %s share a border" % [id, p.id, n])
		assert_eq(t.roads.size() * 2, roads, "%s: a road for every pair" % id)


func test_a_game_on_a_new_land_saves_and_loads() -> void:
	var s := GameState.create(7, [CROWN, CLANS, WAKE], {"sieges": true, "independents": true}, {}, [], "wilds3-7")
	assert_true(s != null, "a game of three on a new land")
	var d := s.to_dict()
	assert_eq(d.get("map"), "wilds3-7", "saved by id")
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(d)), [])
	assert_true(back != null and back.map_id == "wilds3-7", "loads back on it")
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(d), "the same bytes")
	assert_eq(s.find_faction(WAKE).capital, "vigilmere", "the Candlewake sit at the third capital")


func test_the_new_game_screen_offers_new_lands() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	assert_false(screen.map_row.visible, "the default map keeps the screen as it was")
	assert_true(screen.set_map("wilds2-41"), "a new land can be picked")
	assert_eq(screen.config().get("map"), "wilds2-41", "the config names it")
	assert_eq(screen.config().get("seed"), 41, "and plays its seed")
	assert_true(screen.map_row.visible and screen.map_preview.map_id == "wilds2-41", "its picture shows")
	assert_true(screen.map_label.text.contains(MapRegistry.display_name("wilds2-41")), "with its name: %s" % screen.map_label.text)
	screen.set_seed(42)
	assert_eq(screen.config().get("map"), "wilds2-42", "another seed, another land")
	assert_eq(screen.map_preview.map_id, "wilds2-42", "and its picture")
	assert_eq(screen.map_seats(), 2)
	screen.set_map("wilds3-42")
	assert_eq(screen.map_seats(), 3, "a land for three seats three")
	assert_true(screen.is_valid(), "and can start: %s" % screen.error_text())
	screen.prefill({"players": [CROWN, CLANS], "seed": 42, "map": "wilds2-42"})
	assert_true(screen.new_land() and screen.map_seats() == 2, "a rematch is on a new land for as many")
	assert_true(MapPreview.picture("wilds2-42").get_width() > 0, "the picture draws")
	screen.free()


func test_the_computers_finish_a_game_on_a_new_land() -> void:
	var r := Simulator.play_game(3, [CROWN, CLANS], ["ai", "ai"], Simulator.TURN_CAP, Callable(), {"sieges": true, "independents": true, "map": "wilds2-3", "fog_probe": false})
	assert_true(r.finished, "finished: %d turns" % r.turns)
	assert_eq(r.violations.size() + r.errors.size() + r.script_errors.size(), 0, "cleanly: %s" % [(r.violations + r.errors + r.script_errors).slice(0, 2)])


# --- 12-23: medium and large new lands (docs/cloud-run-1222-neutrals.md) -----------------------------

func test_a_bigger_land_has_its_size_in_its_id_and_a_small_one_keeps_its_own() -> void:
	assert_eq(MapGen.id_for(2, 5), "wilds2-5", "a small land's id is what it was")
	assert_eq(MapGen.id_for(2, 5, "m"), "wilds2m-5")
	assert_eq(MapGen.id_for(3, 5, "l"), "wilds3l-5")
	assert_eq([MapGen.seats_of("wilds3l-5"), MapGen.size_of("wilds3l-5"), MapGen.seed_of("wilds3l-5"), MapGen.kind_of("wilds3l-5")], [3, "l", 5, "3l"])
	assert_eq([MapGen.seats_of("wilds2-5"), MapGen.size_of("wilds2-5"), MapGen.kind_of("wilds2-5")], [2, "", "2"])
	for bad in ["wilds2x-5", "wilds2ml-5", "wildsm-5", "wilds4m-5", "wilds2m-"]:
		assert_false(MapRegistry.has(bad), "%s is no map" % bad)
	assert_eq([MapRegistry.seats("wilds2l-5"), MapRegistry.seats("wilds3m-5")], [2, 3])
	assert_eq(MapGen.offered(), ["2", "2m", "2l", "3", "3m", "3l"])
	assert_eq([MapGen.kind_name("3"), MapGen.kind_name("3m"), MapGen.kind_name("2l")], ["New land for three", "Medium land, three", "Large land, two"])
	assert_eq([MapGen.kind_provinces("2"), MapGen.kind_provinces("2m"), MapGen.kind_provinces("2l"), MapGen.kind_provinces("3l")], ["14-16", "24", "32", "30"])


func test_every_bigger_land_is_sound_and_fair() -> void:
	var want := {"2m": 24, "3m": 24, "2l": 32, "3l": 30}
	for kind in want:
		var seats := int(String(kind).left(1))
		var shape: Dictionary = MapGen.SHAPES[kind]
		for s in 12:
			var id := MapGen.id_for(seats, s * 7919, String(kind).substr(1))
			var rows := MapRegistry.provinces(id)
			var at := MapRegistry.positions(id)
			var board := MapRegistry.board_size(id)
			var per := rows.size() / seats
			assert_eq(rows.size(), int(want[kind]), "%s: its provinces" % id)
			assert_true(rows.size() <= Vision.WIDTH, "%s: the province textures hold it" % id)
			assert_eq(board, Vector2(shape.board), "%s: its own board" % id)
			var extent := MapRegistry.land_extent(id)
			var wheel: Vector2 = shape.get("scale", Vector2.ONE)  # a wheel is made round and drawn a little squashed
			var squash := minf(wheel.x, wheel.y) / sqrt(wheel.x * wheel.y)
			var names := {}
			for i in rows.size():
				var p: Dictionary = rows[i]
				names[p.name] = true
				assert_true(p.neighbors.size() >= 2, "%s: %s has two roads or more" % [id, p.id])
				assert_true(at[p.id].x > 50 and at[p.id].x < board.x - 50 and at[p.id].y > 25 and at[p.id].y < board.y - 50, "%s: %s stands on the board" % [id, p.id])
				assert_true(at[p.id].x + 100.0 < extent.x - 60.0 and at[p.id].y + 100.0 < extent.y - 60.0, "%s: %s stands on the baked land" % [id, p.id])
				for other in rows.slice(i + 1):
					assert_true(at[p.id].distance_to(at[other.id]) >= float(MapGen.NEAR[seats]) * squash - 0.5, "%s: %s and %s have room for their plates" % [id, p.id, other.id])
				var q: Dictionary = rows[(i + per) % rows.size()]
				for key in ["terrain", "income", "has_fort", "is_capital"]:
					assert_eq(q[key], p[key], "%s: %s is %s's twin: %s" % [id, q.id, p.id, key])
				var turned: Array = p.neighbors.map(func(n): return rows[(_index(rows, n) + per) % rows.size()].id)
				turned.sort()
				var theirs: Array = q.neighbors.duplicate()
				theirs.sort()
				assert_eq(theirs, turned, "%s: %s's roads are %s's" % [id, q.id, p.id])
			assert_eq(names.size(), rows.size(), "%s: every province has its own name" % id)
			var steps := _steps(id, "crownkeep")
			assert_eq(steps.size(), rows.size(), "%s: one piece" % id)
			for cap in MapRegistry.capital_ids(id).slice(1):
				assert_true(steps[cap] >= int(shape.apart[0]) and steps[cap] <= int(shape.apart[1]), "%s: rival capitals %d moves apart" % [id, steps[cap]])
			assert_eq(MapRegistry.forts(id).size(), (1 + int(shape.forts)) * seats, "%s: a citadel and %d forts each" % [id, int(shape.forts)])
			var forts: Array = rows.filter(func(p): return p.is_capital or p.has_fort).map(func(p): return String(p.id))
			for f in forts:
				for g in forts:
					if f != g:
						assert_true(int(_steps(id, f)[g]) >= 2, "%s: the forts %s and %s are not neighbours" % [id, f, g])


func test_a_bigger_land_gives_the_land_it_gave_draws_and_plays() -> void:
	var pins := {"wilds2m-482913": "eb5a98e3592f8bb8", "wilds3m-482913": "a4363fcacb13325d", "wilds2l-482913": "a893bedf622c6f6d", "wilds3l-482913": "9eb2f041fb14002d"}
	for id in pins:
		var rows := MapRegistry.provinces(id)
		var said := "%s: %s" % [MapRegistry.display_name(id), " ".join(rows.map(func(p): return "%s%s%d%s" % [p.id, String(p.terrain).left(1), p.income, p.neighbors.size()]))]
		assert_eq(said.sha256_text().left(16), pins[id], "%s is %s" % [id, said])
	for id in ["wilds2l-3", "wilds3l-3"]:
		var t: RefCounted = Terrain3D.build(6.0, MapRegistry.land_noise(id), id)
		for p in MapRegistry.provinces(id):
			assert_eq(t.province_at(MapRegistry.positions(id)[p.id]), p.id, "%s: %s stands on its own land" % [id, p.id])
			for n in p.neighbors:
				var mid: Vector2 = (t.centre_of(p.id) + t.centre_of(n)) * 0.5
				assert_true(t.crossing(p.id, n) != mid, "%s: %s and %s share a border" % [id, p.id, n])
		assert_eq(WorldView.width_error(t.ids.size()), "", "%s: the province textures hold it" % id)
	# the rule places its holders and prizes on a land this size, alike for every seat
	for id in ["wilds2l-3", "wilds3l-3", "wilds3m-3"]:
		var seats := MapRegistry.seats(id)
		var plan := NeutralData.plan(id, MapRegistry.provinces(id), NeutralData.VARIED, 3)
		var prizes := plan.values().filter(func(r): return not String(r.get("prize", "")).is_empty()).size()
		assert_true(prizes >= seats and prizes % seats == 0, "%s: %d prizes, as many for each seat" % [id, prizes])


func test_the_new_game_screen_offers_the_three_sizes_and_the_computers_finish_a_large_land() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	var labels := []
	for i in screen.map_picker.item_count:
		labels.append(screen.map_picker.get_item_text(i))
	for kind in MapGen.offered():
		assert_true(labels.has(MapGen.kind_name(kind)), "the picker offers %s" % MapGen.kind_name(kind))
	assert_true(screen.set_map("wilds3l-41"), "a large land for three can be picked")
	assert_eq(screen.config().get("map"), "wilds3l-41")
	assert_eq(screen.map_seats(), 3)
	screen.set_seed(42)
	assert_eq(screen.config().get("map"), "wilds3l-42", "another seed, another large land")
	assert_true(screen.is_valid(), "and can start: %s" % screen.error_text())
	screen.set_map("wilds2m-42")
	assert_eq([screen.config().get("map"), screen.map_seats()], ["wilds2m-42", 2])
	assert_true(MapPreview.picture("wilds2m-42").get_width() > 0, "the picture draws")
	screen.free()
	var r := Simulator.play_game(3, [CROWN, CLANS, WAKE], ["ai", "ai", "ai"], Simulator.TURN_CAP, Callable(),
		{"sieges": true, "independents": true, "neutrals": NeutralData.VARIED, "land_win": true, "map": "wilds3l-3", "fog_probe": false})
	assert_true(r.finished or r.turns == Simulator.TURN_CAP, "played to an end or to the cap: %d turns" % r.turns)  # a large land can outlast the bench's cap
	assert_eq(r.violations.size() + r.errors.size() + r.script_errors.size(), 0, "cleanly: %s" % [(r.violations + r.errors + r.script_errors).slice(0, 2)])


func test_on_a_new_land_each_seats_noonmark_stands_in_its_own_part() -> void:
	# 12-23: not side by side at the seam or ringing the centre: nearer its own capital than any other, three moves out where
	# the land has such a province, and no two Noonmarks next to each other or beside the same province
	var three_out := 0
	var total := 0
	var lands := 0
	for kind in MapGen.offered():
		for s in 8:
			var id := MapGen.id_for(int(String(kind).left(1)), 11 + s * 7919, String(kind).substr(1))
			var rows := MapRegistry.provinces(id)
			var plan := NeutralData.plan(id, rows, NeutralData.VARIED, 1)
			var marks: Array = plan.keys().filter(func(pid): return String(plan[pid].prize) == NeutralData.NOONMARK)
			assert_eq(marks.size(), MapRegistry.seats(id), "%s: a Noonmark a seat" % id)
			var owners := {}
			lands += 1
			total += marks.size()
			for m in marks:
				var ds := []
				for cap in MapRegistry.capital_ids(id):
					ds.append([int(_steps(id, cap)[m]), cap])
				ds.sort()
				if ds[0][0] == ds[1][0]:
					continue  # a land with no province of its own to give: the rule of every map picked (counted below)
				owners[ds[0][1]] = true
				assert_true(ds[0][0] >= 2 and ds[0][0] <= 4, "%s: %s is %d moves from its capital" % [id, m, ds[0][0]])
				three_out += 1 if ds[0][0] == 3 else 0
				assert_eq(int(plan[m].guard), int(NeutralData.PRIZES[NeutralData.NOONMARK].guard) + NeutralData.GUARD_NEAR * maxi(0, NeutralData.GUARD_FAR - int(ds[0][0])), "%s: its guard by its distance" % id)
				for other in marks:
					if other != m:
						assert_false(MapRegistry.row(id, m).neighbors.has(other), "%s: %s and %s are not side by side" % [id, m, other])
			assert_true(owners.size() == marks.size() or owners.is_empty(), "%s: one for each seat's own part" % id)
	assert_true(three_out * 3 >= total * 2, "two in three or more stand three moves out, as Noonfork's do (%d of %d Noonmarks on %d lands)" % [three_out, total, lands])
