extends "res://tests/test_case.gd"
## New lands (M6 "generated maps"): MapGen makes a map from a seed. Fair by symmetry, sound as a map, always the same for a seed, drawn
## where the rules say, saved by id, picked on the new game screen, and played by the computer to a finish.

const Simulator := preload("res://tools/autoplay/simulator.gd")
const Terrain3D := preload("res://world3d/terrain3d.gd")
const Vision := preload("res://world3d/vision.gd")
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
