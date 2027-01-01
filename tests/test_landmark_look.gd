extends "res://tests/test_case.gd"
## 12-30 (Alex: "go ahead and turn those on and use the pictures"): a new game has its landmarks; each wears its own picture on the map
## and on its province's card, and the Counting Stones stand on their land. A hidden landmark shows nothing until it is found. The
## hired commanders have figures of their own, and each people its own theme with its battle layers.

const CROWN := "kingdom"
const Models := preload("res://world3d/models.gd")
const WorldView := preload("res://world3d/world_view.gd")
const Terrain3D := preload("res://world3d/terrain3d.gd")


func _state() -> GameState:
	var errors := []
	var st := GameState.create(11, ["kingdom", "beasts"], {"independents": true, "neutrals": NeutralData.LANDMARKS, "paths": true}, {}, errors)
	assert_true(st != null, str(errors))
	return st


func test_a_new_game_and_quick_start_have_the_landmarks() -> void:
	assert_eq(NewGameScreen.NEUTRALS_DEFAULT, NeutralData.LANDMARKS)
	assert_eq(NewGameScreen.quick_start_config().get("neutrals", ""), NeutralData.LANDMARKS)
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	assert_eq(screen.config().get("neutrals", ""), NeutralData.LANDMARKS)
	screen.free()


func test_every_landmark_and_guard_has_its_picture() -> void:
	for id in LandmarkData.ROWS:
		assert_true(Art.landmark(id) != null, "%s has a painting" % id)
		assert_true(Art.landmark_disc(id, 40) != null)
	assert_true(Art.landmark_disc("", 40) == null)
	for id in ["stonewardens", "barrow_watch", "archive_keepers", "last_marshal", "old_antler"]:
		var face := Art.portrait(id, IndependentData.FACTION_ID)
		assert_true(face != null and face.resource_path.ends_with("hosts/%s.webp" % id), "%s wears its own face" % id)
	assert_true(Art.portrait("free_spears", IndependentData.FACTION_ID).resource_path.contains("portraits/"), "the others keep theirs")


func test_the_map_and_the_card_show_a_landmarks_own_picture_and_never_a_hidden_one() -> void:
	var st := _state()
	st.find_province("stonegate").landmark = "counting_stones"  # this map has none of its own
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	map.set_state(st, CROWN)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.overlay.refresh()
	var shown := 0
	for p in st.provinces:
		var mark = b.overlay._plates[p.id].get("hold") if b.overlay._plates.has(p.id) else null
		assert_eq(mark != null and mark.picture != null, not p.landmark.is_empty(), "%s: a picture only for a landmark on the map" % p.id)
		if p.landmark.is_empty() and shown > 6:
			continue
		shown += 1
		map.select_province(p.id)
		assert_eq(map.details.find_children("LandmarkPicture", "TextureRect", true, false).size(), 0 if p.landmark.is_empty() else 1, "%s: the card too" % p.id)
	var stand := {}
	for p in st.provinces:
		if not p.landmark.is_empty():
			stand[p.id] = "landmark_" + p.landmark
	var now := {}
	for pid in b.wv.landmarks_at:
		now[pid] = b.wv.landmarks_at[pid].kind
	assert_eq(now, stand, "each landmark on the map stands on its land, and nowhere else")
	for pid in st.sites:
		assert_true(now.get(pid, "") in ["", "landmark_reliquary"], "%s: what is not found yet shows nothing" % pid)
	assert_true(FogRules.view_state(st, CROWN).sites.is_empty(), "and the board's own state never holds it")
	# one shared set of instances a kind, and it follows the state
	var sets: Array = b.wv.buildings.get_children().filter(func(n): return n is MultiMeshInstance3D and String(n.name).begins_with("Landmark_"))
	assert_eq(sets.size(), 5, "Noonmark, Barrowfield, Moot Ground, Reliquary, Counting Stones: %s" % [sets])
	assert_eq(b.wv._landmark_sets["landmark_noonmark"].multimesh.instance_count, 2)
	# no tree or rock stands in one: they make way, and come back when it goes
	var away: int = b.wv._put_away.size()
	assert_true(away > 0, "the wood round the Moot Ground makes way for it")
	for was in b.wv._put_away:
		var o: Vector3 = (was[2] as Transform3D).origin
		assert_true(b.wv.landmarks_at.values().any(func(m): return Vector2(o.x - m.xf.origin.x, o.z - m.xf.origin.z).length() < 60.0), "only near a landmark")
	st.find_province("highcrag").landmark = "noonstone"
	b.wv.set_landmarks(st)
	assert_eq(b.wv.landmarks_at["highcrag"].kind, "landmark_noonstone", "found, it stands there")
	st.neutrals = NeutralData.VARIED
	b.wv.set_landmarks(st)
	assert_true(b.wv.landmarks_at.is_empty() and b.wv._landmark_sets.values().all(func(n): return not n.visible), "another game has none")
	assert_true(b.wv._put_away.is_empty(), "and its woods are whole")
	map.free()


## 12-31: every landmark that stands on the board has a model of its own: a file that loads, light enough for the board. The hold's
## ledger is spent where it is found, so it has none.
func test_every_landmark_on_the_board_has_a_model_that_loads() -> void:
	for id in LandmarkData.ROWS:
		var kind := "landmark_" + String(id)
		var row := Models.building_row(kind)
		if LandmarkData.ROWS[id].has("find_research"):
			assert_true(row.is_empty() and WorldView.landmark_kind(id).is_empty(), "%s never stands on the map" % id)
			continue
		assert_eq(WorldView.landmark_kind(id), kind)
		assert_true(ResourceLoader.exists(String(row.get("model", ""))), "%s: its file" % id)
		var glb := Models.building_model(kind)
		assert_false(glb.is_empty(), "%s: it loads" % id)
		if glb.is_empty():
			continue
		assert_true(glb.tex != null, "%s is painted" % id)
		var faces := (glb.mesh as Mesh).get_faces().size() / 3
		assert_true(faces > 500 and faces < 16000, "%s: %d faces" % [id, faces])
		var side := float(row.side)
		assert_true(side >= 16.0 and side <= 48.0, "%s: beside an army, not over it" % id)


func test_a_landmark_without_its_file_falls_back() -> void:
	var rows: Dictionary = Models.table()["buildings"]
	var was := {}
	for id in ["counting_stones", "noonmark"]:
		was[id] = rows["landmark_" + id].model
		rows["landmark_" + id].model = "res://assets/models/landmarks/not_there.glb"
	assert_eq(WorldView.landmark_kind("counting_stones"), "standing_stones", "the Counting Stones are the woods' standing stones, as before")
	assert_eq(WorldView.landmark_kind("noonmark"), "", "and any other is only its picture on the plate")
	assert_eq(WorldView.landmark_kind(""), "")
	for id in was:
		rows["landmark_" + id].model = was[id]


func test_every_landmark_finds_a_place_on_every_map() -> void:
	var clear := 0
	var forts := 0
	for map_id in MapRegistry.ORDER:
		var t = Terrain3D.build(5.0, 7, map_id)
		var rows := MapRegistry.provinces(map_id)
		var plan := LandmarkData.overlay(rows, NeutralData.plan(map_id, rows, NeutralData.LANDMARKS, 5))
		for pid in plan:
			for id in [String(plan[pid].get("landmark", "")), String(plan[pid].get("hidden", ""))]:
				var kind := WorldView.landmark_kind(id)
				if kind.is_empty():
					continue
				var xf = WorldView.landmark_xf(t, pid, kind)
				assert_true(xf != null, "%s: %s has a place in %s" % [map_id, id, pid])
				if xf == null:
					continue
				assert_eq(xf, WorldView.landmark_xf(t, pid, kind), "the same land, the same spot")
				var i: int = t.index_of(pid)
				var c: Vector3 = xf * (Models.building_model(kind).aabb as AABB).get_center()
				assert_true(Vector2(c.x, c.z).distance_to(t.centres[i]) > t.stage_r[i], "%s: %s stands off the ground where armies do" % [map_id, pid])
				if t.has_fort[i]:  # and off the ground a fort and the camp at its gate take, wherever the land leaves room
					var b: AABB = xf * (Models.building_model(kind).aabb as AABB)
					var r := maxf(b.size.x, b.size.z) * 0.4
					forts += 1
					if WorldView.fort_grounds(t, i).all(func(w): return Vector2(c.x, c.z).distance_to(w[0]) >= float(w[1]) + r):
						clear += 1
	assert_eq([clear, forts > 4], [forts, true], "every landmark in a province with a fort is clear of the fort and its war camp")


func test_the_hired_commanders_stand_as_themselves() -> void:
	for fid in OfficerData.KINDS:
		for k in OfficerData.KINDS[fid] + [OfficerData.CASTERS[fid]]:
			var row := Models.figure_row(String(k.id))
			assert_false(row.is_empty(), "%s has a figure" % k.id)
			assert_eq(int(row.get("rank", -1)), 2, "%s stands with the commanders" % k.id)
			if not String(row.get("model", "")).is_empty():
				assert_true(ResourceLoader.exists(String(row.model)), String(row.model))


func test_each_people_has_its_own_theme_and_battle_layers() -> void:
	var a := GameAudio.new()
	a.load_manifest()
	for fid in [CROWN, "beasts", "candlewake"]:
		assert_true(a.has_event("music_map_" + fid), fid)
		assert_true(a.has_layers("music_map_" + fid), "%s: the battle comes in over the theme" % fid)
		var rows: Array = a.events["music_map_" + fid].battle_layers
		var last: Dictionary = rows[-1]
		assert_true(a.theme_db("music_map_" + fid, [1.0, 1.0, 1.0]) <= -9.0 and float(last.volume_db) >= 3.0, "%s: in a great battle the brass has the foreground, not the theme's harp" % fid)
	a.free()


## 1 Jan: a pillar of wax stands on its land for everyone: low while it rises, full height once it stands, gone when it is broken, and
## never in a landmark it shares a province with.
func test_a_pillar_of_wax_rises_on_the_land_and_goes() -> void:
	var errors := []
	var st := GameState.create(23, [CROWN, "candlewake"], {"independents": true, "neutrals": NeutralData.LANDMARKS, "harvest": "procession_wax", "rulers": true, "magic": true}, {}, errors)
	assert_true(st != null, str(errors))
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	map.set_state(st, CROWN)
	var b := Board3D.new()
	map.set_board(b)
	b.build_now()
	assert_true(b.wv.pillars_at.is_empty(), "none at the start")
	var plain: int = b.wv._put_away.size()
	var with_landmark: String = b.wv.landmarks_at.keys()[0]
	var capitals := st.factions.map(func(f): return f.capital)
	for p in st.provinces:
		p.pillar = {"by": "candlewake", "left": 2} if not capitals.has(p.id) else {}
	b.wv.set_pillars(st)
	var stood: int = b.wv.pillars_at.size()
	assert_true(stood >= st.provinces.size() - 4, "nearly every province has room for one: %d of %d" % [stood, st.provinces.size()])
	assert_true(b.wv.pillars_at.has(with_landmark), "one shares a landmark's province")
	for pid in b.wv.pillars_at:
		if b.wv.landmarks_at.has(pid):
			var mine: Array = WorldView._ground_of(WorldView.PILLAR_KIND, b.wv.pillars_at[pid].xf)
			var its: Array = WorldView._ground_of(b.wv.landmarks_at[pid].kind, b.wv.landmarks_at[pid].xf)
			assert_true((mine[0] as Vector2).distance_to(its[0]) >= float(mine[1]) + float(its[1]), "%s: clear of the landmark" % pid)
	var low: float = b.wv.pillars_at[with_landmark].xf.basis.y.length()
	st.find_province(with_landmark).pillar.left = 0
	b.wv.set_pillars(st)
	assert_true(b.wv.pillars_at[with_landmark].xf.basis.y.length() > low * 2.0, "standing, it is over twice as tall")
	var set_of: MultiMeshInstance3D = b.wv._pillar_sets[WorldView.PILLAR_KIND]
	assert_eq(set_of.multimesh.instance_count, stood, "one draw for all of them")
	assert_true(set_of.visible and b.wv._put_away.size() > plain, "and the trees make way")
	for p in st.provinces:
		p.pillar = {}
	b.wv.set_pillars(st)
	assert_true(b.wv.pillars_at.is_empty() and not set_of.visible, "broken, they are gone")
	assert_eq(b.wv._put_away.size(), plain, "and the trees are back")
	map.free()
