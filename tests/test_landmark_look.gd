extends "res://tests/test_case.gd"
## 12-30 (Alex: "go ahead and turn those on and use the pictures"): a new game has its landmarks; each wears its own picture on the map
## and on its province's card, and the Counting Stones stand on their land. A hidden landmark shows nothing until it is found. The
## hired commanders have figures of their own, and each people its own theme with its battle layers.

const CROWN := "kingdom"
const Models := preload("res://world3d/models.gd")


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
	assert_eq(b.wv.landmark_nodes.keys(), ["stonegate"], "the stones stand where they are, and nowhere else")
	st.neutrals = NeutralData.VARIED
	b.wv.set_landmarks(st)
	assert_true(b.wv.landmark_nodes.is_empty(), "another game has none")
	map.free()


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
	a.free()
