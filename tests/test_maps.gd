extends "res://tests/test_case.gd"
## Maps (the owner's 12-09 ask: "a new map as well for testing out 3 factions"): the map registry (MapRegistry), a game's map id
## (GameState.map_id, saved as "map" only off the default map, so every game from before is byte for byte the same), Noonfork, the
## map made for three, and its fairness numbers, the free capital of a two-seat game on it, saves, the Codex's forts list, the
## 3D land and the 2D layout of a turned map, and two-seat games on Noonfork played to a finish by the simulator.

const Simulator := preload("res://tools/autoplay/simulator.gd")
const Terrain3D := preload("res://world3d/terrain3d.gd")
const Noonfork := preload("res://data/maps/noonfork.gd")
const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"
const Vision := preload("res://world3d/vision.gd")
const PAIRINGS := [[CROWN, CLANS], [CROWN, WAKE], [CLANS, WAKE]]


# --- helpers --------------------------------------------------------------------------------------

## {province id: [neighbour ids]} of `map_id`'s rows.
func _graph(map_id: String) -> Dictionary:
	var g := {}
	for p in MapRegistry.provinces(map_id):
		g[String(p.id)] = Array(p.neighbors).map(func(n): return String(n))
	return g


## Moves from `from` to every province ({id: moves}), by breadth-first search over `g`.
func _bfs(g: Dictionary, from: String) -> Dictionary:
	var dist := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for n in g[at]:
			if not dist.has(n):
				dist[n] = dist[at] + 1
				queue.append(n)
	return dist


func _row(map_id: String, pid: String) -> Dictionary:
	return MapRegistry.row(map_id, pid)


# --- the registry ---------------------------------------------------------------------------------

func test_the_registry_lists_the_maps_default_first() -> void:
	assert_eq(MapRegistry.ids(), ["isle", "noonfork", "highnoon", "longmarch", "broadmead"], "the Twin Isle, Noonfork, Highnoon (12-22), then the two test maps (12-23)")
	assert_eq(MapRegistry.DEFAULT, "isle", "the old map is the default")
	assert_eq(MapRegistry.resolve(""), "isle", "'' is the default")
	assert_true(MapRegistry.has("") and MapRegistry.has("noonfork") and not MapRegistry.has("atlantis"), "has() knows its maps")
	assert_eq(MapRegistry.provinces("isle"), MapData.PROVINCES, "the default map's rows are MapData's, as before")
	for map_id in MapRegistry.ids():
		var name := MapRegistry.display_name(map_id)
		assert_false(name.is_empty() or MapRegistry.description(map_id).is_empty(), "%s has a name and a line" % map_id)
		var g := _graph(map_id)
		var names := {}
		var at := MapRegistry.positions(map_id)
		for pid in g:
			names[String(_row(map_id, pid).name)] = true
			assert_true(at.has(pid), "%s: the layout places %s" % [map_id, pid])
			for n in g[pid]:
				assert_true(g.has(n) and g[n].has(pid), "%s: %s and %s are neighbours both ways" % [map_id, pid, n])
		assert_eq(names.size(), g.size(), "%s: every province has its own name" % map_id)
		assert_eq(at.size(), g.size(), "%s: the layout places nothing else" % map_id)
		assert_true(g.size() <= Vision.WIDTH, "%s fits the 3D board's province textures" % map_id)
	assert_eq(MapRegistry.symmetry("isle").mode, "mirror")
	assert_eq(MapRegistry.symmetry("noonfork").mode, "rotate3")
	var desc := MapRegistry.description(NOON)
	assert_true(desc.contains("three") and desc.contains("two"), "Noonfork's line says it is made for three and what two players get: %s" % desc)


func test_the_default_map_keeps_its_layout() -> void:
	# The old map's positions, from the registry, are what MapLayout always gave (WEST and its mirror)
	for w in MapLayout.WEST:
		assert_eq(MapLayout.position_of(w), MapLayout.WEST[w])
		var e: String = MapLayout.MIRROR[w]
		assert_eq(MapLayout.position_of(e), Vector2(MapLayout.SIZE.x - MapLayout.WEST[w].x, MapLayout.WEST[w].y))
		assert_true(MapLayout.is_east(e) and not MapLayout.is_east(w), "%s is drawn mirrored" % e)


# --- byte identity ----------------------------------------------------------------------------------

func test_a_game_on_the_default_map_saves_no_map_key() -> void:
	for flags in [{}, {"sieges": true, "independents": true}, {"magic": true, "fog": true}]:
		var plain := GameState.create(7, [CROWN, CLANS], flags, {}, [])
		var named := GameState.create(7, [CROWN, CLANS], flags, {}, [], "isle")
		var empty := GameState.create(7, [CROWN, CLANS], flags, {}, [], "")
		assert_false(plain.to_dict().has("map"), "%s: no map key" % [flags.keys()])
		assert_eq(JSON.stringify(named.to_dict()), JSON.stringify(plain.to_dict()), "%s: naming the default map changes no byte" % [flags.keys()])
		assert_eq(JSON.stringify(empty.to_dict()), JSON.stringify(plain.to_dict()), "%s: '' changes no byte" % [flags.keys()])
	var wake := GameState.create(7, [CROWN, WAKE], {}, {}, [])
	assert_false(wake.to_dict().has("map"), "a Crown–Candlewake game on the default map has no key either")
	assert_eq(wake.find_faction(WAKE).capital, "fangridge", "and the Candlewake still take Fangridge there")


func test_a_game_on_noonfork_saves_its_map_and_loads_it() -> void:
	var s := GameState.create(7, [CROWN, CLANS], {"sieges": true, "independents": true}, {}, [], NOON)
	assert_true(s != null, "a Crown–Clans game on Noonfork")
	assert_eq(s.map_id, NOON)
	assert_eq(s.provinces.size(), Noonfork.PROVINCES.size(), "its provinces are Noonfork's")
	var d := s.to_dict()
	assert_eq(d.get("map"), NOON, "saved as 'map'")
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(d)), [])
	assert_true(back != null, "loads back")
	assert_eq(back.map_id, NOON, "on Noonfork")
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(d), "the same bytes")
	var view := FogRules.view_state(s, CROWN)
	assert_eq(view.map_id, NOON, "a player's view is of the same map")
	var errors := []
	d["map"] = "atlantis"
	assert_true(GameState.from_dict(d, errors) == null, "a map this build doesn't have")
	assert_true(errors.size() == 1 and String(errors[0]).contains("atlantis"), "is refused in plain words: %s" % [errors])
	errors = []
	assert_true(GameState.create(7, [CROWN, CLANS], {}, {}, errors, "atlantis") == null, "and a new game can't be made on it")
	assert_true(String(errors[0]).contains("no map called"), "%s" % [errors])


# --- Noonfork's fairness ----------------------------------------------------------------------------

func test_noonfork_is_the_same_for_each_third() -> void:
	var g := _graph(NOON)
	var thirds: Array = Noonfork.THIRDS
	assert_eq(g.size(), 18, "18 provinces, six a third")
	assert_eq(MapRegistry.capital_ids(NOON), ["crownkeep", "fangridge", "vigilmere"], "three capitals; the Crown's and the Clans' keep their ids")
	assert_eq(MapRegistry.seats(NOON), 3, "it seats three")
	var caps := thirds.map(func(t): return String(t.cap))
	var middle := thirds.map(func(t): return String(t.M))
	var numbers := []
	for k in 3:
		var third: Dictionary = thirds[k]
		var income := 0
		var forts := 0
		var terrain := {}
		for kind in third:
			var r := _row(NOON, String(third[kind]))
			income += int(r.income)
			forts += 1 if (r.has_fort or r.is_capital) else 0
			terrain[r.terrain] = int(terrain.get(r.terrain, 0)) + 1
		var dist := _bfs(g, String(third.cap))
		var rivals := []
		for j in 3:
			if j != k:
				rivals.append(dist[caps[j]])
		var to_middle := middle.map(func(m): return dist[m])
		to_middle.sort()
		numbers.append({"income": income, "forts": forts, "terrain": terrain, "rivals": rivals, "middle": to_middle,
			"own_fort": dist[String(third.F)]})
	print("    Noonfork, per third: ", numbers)
	for k in 3:
		assert_eq(numbers[k], numbers[0], "third %d (%s) matches the Crown's" % [k, caps[k]])
	assert_eq(numbers[0].income, 48, "each third earns 48 gold a turn")
	assert_eq(numbers[0].forts, 2, "a citadel and a fort each")
	assert_eq(numbers[0].terrain, {"plains": 2, "hills": 2, "forest": 2}, "two of each terrain")
	assert_eq(numbers[0].rivals, [5, 5], "each capital is 5 moves from each rival (the Twin Isle's distance)")
	assert_eq(numbers[0].middle, [3, 4, 4], "3 moves to its side of the middle ring, 4 to the rest")
	assert_eq(numbers[0].own_fort, 2, "its fort 2 moves from home")
	# turning the map a third is a symmetry of the whole graph: every road, terrain, income and fort turns onto its twin
	var turn := {}
	for k in 3:
		for kind in thirds[k]:
			turn[String(thirds[k][kind])] = String(thirds[(k + 1) % 3][kind])
	for pid in g:
		var a := _row(NOON, pid)
		var b := _row(NOON, turn[pid])
		for key in ["terrain", "income", "has_fort", "is_capital"]:
			assert_eq(b[key], a[key], "%s turns onto %s: %s" % [pid, turn[pid], key])
		var turned: Array = g[pid].map(func(n): return turn[n])
		turned.sort()
		var theirs: Array = g[turn[pid]].duplicate()
		theirs.sort()
		assert_eq(theirs, turned, "%s's roads turn onto %s's" % [pid, turn[pid]])
	# and the layout turns with it: each province sits a third of the wheel round from its twin
	for pid in g:
		var tw := MapRegistry.twin_of(NOON, pid)
		var shape: Vector2 = Noonfork.SHAPE[_kind_of(String(tw.canon))]
		assert_true(MapRegistry.positions(NOON)[pid].distance_to(MapRegistry.wheel_point(shape, int(tw.turn))) < 0.01, "%s is placed on the wheel" % pid)


func _kind_of(pid: String) -> String:
	for kind in Noonfork.THIRDS[0]:
		if String(Noonfork.THIRDS[0][kind]) == pid:
			return String(kind)
	return ""


func test_noonfork_provinces_stand_apart_on_the_board() -> void:
	var at := MapRegistry.positions(NOON)
	var ids := at.keys()
	var least := 1.0e9
	var board := MapRegistry.board_size(NOON)
	for i in ids.size():
		var p: Vector2 = at[ids[i]]
		assert_true(p.x >= 60.0 and p.x <= board.x - 60.0 and p.y >= 30.0 and p.y <= board.y - 60.0, "%s stands inside the board (%s)" % [ids[i], p])
		for j in range(i + 1, ids.size()):
			least = minf(least, p.distance_to(at[ids[j]]))
	print("    Noonfork: the closest two provinces are %.0f units apart" % least)
	assert_true(least >= 115.0, "no two provinces crowd each other")


# --- ticket 08: each map has its own board ----------------------------------------------------------

func test_each_map_has_its_own_board_and_the_old_one_keeps_its_size() -> void:
	assert_eq(MapRegistry.board_size(""), Vector2(1000, 600), "the Twin Isle's board is what it was")
	assert_eq(MapRegistry.board_size("isle"), MapLayout.SIZE, "and MapLayout.SIZE still names it")
	var b := MapRegistry.board_size(NOON)
	assert_true(b.x / b.y > 0.9 and b.x / b.y < 1.3, "Noonfork's board is square-ish, not 5:3: %s" % [b])
	MapLayout.use_map(NOON)
	assert_eq(MapLayout.board_size(), b, "the layout draws the active map's board")
	MapLayout.use_map("")
	assert_eq(MapLayout.board_size(), Vector2(1000, 600), "and the default's again")
	# (the active map is set without baking its land: use_map would start the bake)
	var was := Board3D.active_map
	Board3D.active_map = NOON
	assert_eq(Board3D.land().size, b + Vector2(12, 18), "the 3D camera frames Noonfork's board")
	Board3D.active_map = ""
	assert_eq(Board3D.land(), Rect2(-6, -6, 1012, 618), "and the Twin Isle's, as before")
	Board3D.active_map = was


func test_noonfork_is_a_round_wheel_on_screen() -> void:
	# The three capitals, as drawn: nearly the same distance from each other (611, 650, 611; it was 624 and 860 on the stretched
	# wheel), and every province of one third as far from the middle as its twins in the others.
	var at := MapRegistry.positions(NOON)
	var caps := MapRegistry.capital_ids(NOON)
	var centre: Vector2 = Noonfork.CENTRE
	var d: Array = []
	for i in 3:
		d.append(at[caps[i]].distance_to(at[caps[(i + 1) % 3]]))
	assert_true(float(d.max()) / float(d.min()) < 1.08, "capitals are about equally far apart: %s" % [d])
	assert_true(Noonfork.SCALE.x / Noonfork.SCALE.y < 1.1, "the wheel is nearly a circle: %s" % [Noonfork.SCALE])
	var wheel := func(p: Vector2) -> float: return ((p - centre) / Noonfork.SCALE).length()
	for kind in Noonfork.THIRDS[0]:
		var r0: float = wheel.call(at[String(Noonfork.THIRDS[0][kind])])
		for k in [1, 2]:
			assert_true(absf(r0 - wheel.call(at[String(Noonfork.THIRDS[k][kind])])) < 0.01, "the %s of third %d is as far out as the first's" % [kind, k])


# --- seats and the free capital ---------------------------------------------------------------------

func test_each_faction_takes_its_own_capital_on_noonfork() -> void:
	assert_eq(FactionData.capitals_for([CROWN, CLANS], NOON), {CROWN: "crownkeep", CLANS: "fangridge"})
	assert_eq(FactionData.capitals_for([CROWN, WAKE], NOON), {CROWN: "crownkeep", WAKE: "vigilmere"}, "the Candlewake sit at Vigilmere")
	assert_eq(FactionData.capitals_for([WAKE, CLANS], NOON), {WAKE: "vigilmere", CLANS: "fangridge"})
	assert_eq(FactionData.capitals_for([CROWN, CLANS, WAKE], NOON), {CROWN: "crownkeep", CLANS: "fangridge", WAKE: "vigilmere"},
		"all three seat at once, when seats allow")
	assert_eq(FactionData.capitals_for([CROWN, WAKE]), {CROWN: "crownkeep", WAKE: "fangridge"}, "the default map is as before")
	var s := GameState.create(3, [WAKE, CROWN], {}, {}, [], NOON)
	assert_eq(s.find_province("vigilmere").name, "the Long Vigil", "the Candlewake's capital is shown as the Long Vigil")
	assert_eq(s.find_province("vigilmere").owner, WAKE)
	assert_eq(FactionData.capital_ground(WAKE, [WAKE, CROWN], NOON), "Vigilmere", "the map's own name for the ground")
	assert_true(s.find_province("fangridge").owner.is_empty() and s.find_province("fangridge").is_capital, "Fangridge stands free")


func test_the_free_capital_is_a_free_hold() -> void:
	var bare := GameState.create(5, [CROWN, CLANS], {}, {}, [], NOON)
	var free := bare.find_province("vigilmere")
	assert_true(free.is_capital and free.owner.is_empty(), "the third capital is nobody's")
	assert_true(bare.armies.all(func(a): return a.location != "vigilmere"), "and empty without independents")
	var held := GameState.create(5, [CROWN, CLANS], {"sieges": true, "independents": true}, {}, [], NOON)
	var garrison: Army = null
	for a in held.armies:
		if a.location == "vigilmere":
			garrison = a
	assert_true(garrison != null, "with independents the Free Holds hold it")
	if garrison != null:
		assert_eq(garrison.owner, IndependentData.FACTION_ID)
		assert_eq(garrison.units.size(), IndependentData.garrison_size(12), "the garrison of a 12-gold province")
		assert_true(garrison.commander != null, "led by a Hold Captain")
	assert_eq(held.find_province("vigilmere").fort_level, int(FortData.START.capital), "a citadel, as every capital")
	# the default map has no free capital, so independents garrison exactly what they did
	var old := GameState.create(5, [CROWN, CLANS], {"independents": true}, {}, [])
	assert_true(old.armies.all(func(a): return not old.find_province(a.location).is_capital or a.owner != IndependentData.FACTION_ID),
		"no Free Holds in a seated capital")


# --- the Codex and the screens' names ---------------------------------------------------------------

func test_the_codex_names_the_maps_forts() -> void:
	var key := ""
	for k in RulesCodex.ENTRIES:
		if String(RulesCodex.entry(k).get("text", "")).contains(RulesCodex.FORTS_PHRASE):
			key = String(k)
			break
	assert_false(key.is_empty(), "an entry lists the forts")
	assert_eq(RulesCodex.text_for(key, []), RulesCodex.entry(key).text, "the default map's text is the entry's own")
	var noon := RulesCodex.text_for(key, [CROWN, CLANS], NOON)
	assert_true(noon.contains("Crownkeep, Highgate, Fangridge, Ravenhold, Vigilmere and Ashgate"), "Noonfork's forts: %s" % noon)
	var wake := RulesCodex.text_for(key, [CROWN, WAKE], NOON)
	assert_true(wake.contains("the Long Vigil") and wake.contains("Fangridge"), "the Candlewake's is the Long Vigil there: %s" % wake)


func test_names_come_from_the_games_map() -> void:
	var s := GameState.create(5, [CROWN, CLANS], {}, {}, [], NOON)
	assert_eq(TurnReportText._province_name(s, "hollowcross"), "Hollowcross")
	var gone := GameState.create(5, [CROWN, CLANS], {}, {}, [], NOON)
	gone.provinces = gone.provinces.filter(func(p): return p.id != "ashgate")  # a view that doesn't hold it: the map still names it
	assert_eq(TurnReportText._province_name(gone, "ashgate"), "Ashgate")
	var p := s.find_province("larkhill")
	p.terrain = AscensionRules.FOREST
	assert_eq(AscensionRules.terrain_note(p, NOON), "grown by the Wild Spreads; it was hills", "the Wild's note reads the game's map")
	var crown := s.find_province("crownkeep")
	crown.terrain = AscensionRules.FOREST
	assert_eq(AscensionRules.terrain_note(crown, NOON), "grown by the Wild Spreads; it was plains")
	assert_eq(AscensionRules.terrain_note(s.find_province("hollowcross"), NOON), "", "a forest from the start has no note")


# --- the layout and the land --------------------------------------------------------------------------

func test_the_layout_draws_the_active_map() -> void:
	MapLayout.use_map(NOON)
	assert_eq(MapLayout.active, NOON)
	assert_eq(MapLayout.position_of("hollowcross"), MapRegistry.positions(NOON).hollowcross)
	assert_false(MapLayout.has_position("thornvale"), "the Twin Isle's provinces are not on Noonfork")
	assert_false(MapLayout.is_east("fangridge"), "nothing is mirrored on a turned map")
	# each region's outline is its twin's, turned a third
	var a := MapLayout.region_polygon("crownkeep", Vector2.ZERO, 70.0)
	var b := MapLayout.region_polygon("fangridge", Vector2.ZERO, 70.0)
	for i in a.size():
		assert_true(b[i].distance_to(a[i].rotated(TAU / 3.0)) < 0.01, "outline point %d turns" % i)
	MapLayout.use_map("")
	assert_eq(MapLayout.position_of("thornvale"), MapLayout.WEST.thornvale, "back on the default map")


func test_noonfork_land_is_turned_three_ways() -> void:
	var t = Terrain3D.build(6.0, 7, NOON)
	assert_eq(t.ids.size(), 18)
	for i in t.ids.size():
		assert_eq(t.province_at(t.centres[i]), t.ids[i], "%s stands on its own land" % t.ids[i])
		for j in t.neighbours[i]:
			assert_true(t.crossing(t.ids[i], t.ids[j]) != null, "%s and %s have a crossing" % [t.ids[i], t.ids[j]])
	# sample the land and its turned points: the same province's twin, nearly everywhere (cells are square, the wheel isn't)
	var turn := {}
	for k in 3:
		for kind in Noonfork.THIRDS[k]:
			turn[String(Noonfork.THIRDS[k][kind])] = String(Noonfork.THIRDS[(k + 1) % 3][kind])
	var same := 0
	var total := 0
	var board := MapRegistry.board_size(NOON)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for n in 600:
		var p := Vector2(rng.randf_range(0, board.x), rng.randf_range(0, board.y))
		var here: String = t.province_at(p)
		var c: Vector2 = Noonfork.CENTRE
		var sc: Vector2 = Noonfork.SCALE
		var q := c + ((p - c) / sc).rotated(TAU / 3.0) * sc
		if here.is_empty() or q.x < -90 or q.x > board.x + 90 or q.y < -90 or q.y > board.y + 90:
			continue
		total += 1
		if t.province_at(q) == turn[here]:
			same += 1
	print("    Noonfork land: %d of %d sampled points turn onto their twin's land" % [same, total])
	assert_true(float(same) / maxf(1.0, total) >= 0.95, "the land turns with the map (95%: the cells are square, the wheel a hair wide, ticket 08)")


# --- whole games ------------------------------------------------------------------------------------

func test_noonfork_games_play_save_and_load() -> void:
	var config := {"players": [CLANS, WAKE], "seed": 21, "map": NOON, "sieges": true, "independents": true, "ai": {CLANS: "normal", WAKE: "normal"}}
	var errors := []
	var start := GameScreen.starting_state(config, errors)
	assert_eq(errors, [], "the config starts")
	assert_eq(start.map_id, NOON, "on Noonfork")
	var session := GameSession.new(start, config.players, config.seed, AutoBattleResolver.new(), config.ai)
	var computer := AISeat.new(session, config.seed)
	for i in 6:
		if session.is_over():
			break
		computer.play(session)
	var save: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.make(session, SaveGame.computer_snapshot(computer, session), SaveGame.MANUAL, "Noon", 1)))
	var loaded := SaveGame.restore(save, AutoBattleResolver.new())
	assert_eq(loaded.errors, [], "the save loads")
	if loaded.session == null:
		return
	assert_eq(loaded.session.state().map_id, NOON, "on Noonfork")
	assert_eq(var_to_str(loaded.session.state().to_dict()), var_to_str(session.state().to_dict()), "the same game")
	assert_eq(loaded.config.get("map"), NOON, "a rematch is on Noonfork too")
	for i in 2:
		computer.play(session)
		loaded.computer.play(loaded.session)
	assert_eq(var_to_str(loaded.session.state().to_dict()), var_to_str(session.state().to_dict()), "and plays on the same")


func test_two_seat_games_on_noonfork_finish() -> void:
	for pair in PAIRINGS:
		for game_seed in [1, 2]:
			var r := Simulator.play_game(game_seed, pair, ["ai", "ai"], 80, Callable(), {"map": NOON, "sieges": true, "independents": true})
			var what := "%s on seed %d" % [pair, game_seed]
			assert_eq(r.errors, [], "%s: no session errors" % what)
			assert_eq(r.violations, [], "%s: no broken rule" % what)
			assert_eq(r.script_errors, [], "%s: no script error" % what)
			assert_true(r.finished, "%s ends (%d turns, winner %s)" % [what, r.turns, r.winner])
			print("    %s: %s on turn %d" % [what, r.winner if not r.draw else "draw", r.turns])


# --- the new game screen's map picker -----------------------------------------------------------------

func test_the_new_game_screen_picks_the_map() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	assert_eq(screen.map_id(), MapRegistry.DEFAULT, "the old map is picked at first")
	assert_false(screen.config().has("map"), "and the config has no map key, as before")
	assert_eq(screen.map_picker.item_count, MapRegistry.ids().size() + MapGen.offered().size(), "every map is offered, and a new land for two and for three")
	assert_true(screen.set_map(NOON), "Noonfork can be picked")
	assert_eq(screen.config().get("map"), NOON, "the config names it")
	assert_true(screen.map_label.text.contains(MapRegistry.description(NOON)), "the line under the picker is its description")
	screen.set_seats([CROWN, CLANS])
	screen.set_independents(true)
	assert_true(screen.map_label.text.contains("leaves Vigilmere free") and screen.map_label.text.contains("Free Holds"),
		"it names the free capital and what it is: %s" % screen.map_label.text)
	screen.set_independents(false)
	assert_true(screen.map_label.text.contains("standing empty"), "empty without independents: %s" % screen.map_label.text)
	screen.set_preview(true)
	screen.set_seats([CROWN, WAKE])
	assert_true(screen.map_label.text.contains("leaves Fangridge free"), "%s" % screen.map_label.text)
	assert_true(screen.faction_labels[1].text.contains("the Long Vigil (at Vigilmere)"), "the Candlewake's line names their ground: %s" % screen.faction_labels[1].text)
	assert_true(screen.is_valid(), "a Crown–Candlewake game on Noonfork can start: %s" % screen.error_text())
	assert_false(screen.set_map("atlantis"), "an unknown map is refused")
	var rematch := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	rematch.prefill({"players": [CLANS, CROWN], "seed": 4, "map": NOON})
	assert_eq(rematch.map_id(), NOON, "a rematch keeps the map")
	rematch.prefill({"players": [CLANS, CROWN], "seed": 4})
	assert_eq(rematch.map_id(), MapRegistry.DEFAULT, "and a rematch of an old-map game is on the old map")
	assert_false(NewGameScreen.quick_start_config().has("map"), "Quick start plays the old map")
	screen.free()
	rematch.free()
