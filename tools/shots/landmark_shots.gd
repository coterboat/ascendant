extends SceneTree
## 12-30: the landmarks as a new game has them, on the real game screen: the whole land with their pictures on the plates, the Counting Stones close to
## with their card, a Barrowfield's card, and the hired commanders with figures of their own that need no transformation, and two Candlewake armies. Staged. Windowed only.
##   $GODOT --path . --resolution 1600x900 -s res://tools/shots/landmark_shots.gd -- --out=DIR [--only=land,stones,barrow,hires]
##   12-31: --only=each: every landmark's model close to on its province (the Halfway Mountain on this map, the found ones put on the map), and
##   --only=each --models=reliquary,elk_run for some.
const THREE := ["kingdom", "beasts", "candlewake"]
const HIRES := {"kingdom": ["banneret", "lord_marshal"], "beasts": ["packmother", "briar_seer"], "candlewake": ["pallbearer", "vigil_keeper"]}

var out := ""
var only := ["land", "stones", "barrow", "hires"]
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings_%s.cfg" % only[0])
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()


func _shot(name: String) -> void:
	RenderingServer.render_loop_enabled = false  # nothing is drawn while the camera settles: a software renderer is slow
	await create_timer(2.5).timeout
	for i in 60:
		await process_frame
	print("settled ", Time.get_ticks_msec())
	RenderingServer.render_loop_enabled = true
	for i in (3 if only.has("each") else 5):
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


## Each landmark close to as it stands ("each_"), nothing selected; with --far from the usual height too ("far_").
func _each(s: GameState, board) -> void:
	var ids := LandmarkData.ROWS.keys().filter(func(id): return not LandmarkData.row(id).has("find_research"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--models="):
			ids = Array(a.trim_prefix("--models=").split(","))
	var at := {}
	for id in ids:
		var there := s.provinces.filter(func(q): return q.landmark == id)
		if there.is_empty():  # one to be found: put it on the map, where the rule hides it (the Elk-run in a wood)
			there = s.provinces.filter(func(q): return (String(s.sites.get(q.id, {}).get("id", "")) == id) or (id == "elk_run" and q.terrain == "forest" and q.landmark.is_empty()))
			there[0].landmark = id
		at[id] = there[0].id
	game.session._fog_cache.clear()
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	for id in ids:
		board.zoom = 0.95
		board.focus_on(at[id], true)
		var o: Vector3 = board.wv.landmarks_at[at[id]].xf * (preload("res://world3d/models.gd").building_model(board.wv.landmarks_at[at[id]].kind).aabb as AABB).get_center()
		var mid := Vector2(o.x, o.z).lerp(board.wv.terrain.centre_of(at[id]), 0.35)  # the landmark and the army it stands beside
		board.goal = board._framed_in(mid, board.zoom, Rect2(500, 110, 1050, 640))
		board._snap_rig()
		await _shot("each_" + id)
		if OS.get_cmdline_user_args().has("--far"):
			board.zoom = 0.6
			board.focus_on(at[id], true)
			await _shot("far_" + id)


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false  # until the first picture
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": THREE, "seed": 7, "map": "highnoon", "ai": {"beasts": "normal", "candlewake": "normal"}, "rulers": true, "paths": true,
		"magic": true, "sieges": true, "independents": true, "neutrals": NewGameScreen.NEUTRALS_DEFAULT, "fog": not OS.get_cmdline_user_args().has("--nofog") and not only.has("hires"), "land_win": true, "officers": true,
		"led_march": true, "livelihoods": "on", "builds": {}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	print("land ready ", Time.get_ticks_msec())
	var s: GameState = game.session._state
	var board = game.map.board
	if only.has("land"):
		await _shot("land")
	for pair in [["stones", "counting_stones"], ["barrow", "barrowfield"]]:
		if only.has(pair[0]):
			var p: Province = s.provinces.filter(func(q): return q.landmark == pair[1])[0]
			game.map.select_province(p.id)
			board.zoom = 0.75
			board.focus_on(p.id, true)
			await _shot(pair[0])
	if only.has("each"):
		await _each(s, board)
	if only.has("hires"):
		var lands := s.provinces.filter(func(q): return q.terrain == "plains" and not q.is_capital)
		lands.append_array(s.provinces.filter(func(q): return q.terrain == "hills" and not q.is_capital and not q.has_fort))
		var at := {}  # hire id -> where it stands: all of them are set down at once, then the camera goes round
		for fid in THREE:
			var types := OfficerRules.make_types(fid, true)
			var army: Army = s.armies.filter(func(a): return a.owner == fid)[0]
			var can: Array = s.find_faction(fid).officer_types.map(func(k): return String(k.id))
			for id in HIRES[fid]:
				if not can.has(id):
					print("needs its transformation: ", id)
					continue
				var a := Army.new()
				a.id = "%s-shot-%s" % [fid, id]
				a.owner = fid
				a.flame = 2 if fid == "candlewake" else a.flame
				a.location = lands[at.size()].id
				a.commander = Unit.new(types.filter(func(t): return String(t.id) == id)[0], fid)
				for k in 3:
					a.units.append(Unit.new(army.units[k % army.units.size()].type, fid))
				s.armies = s.armies.filter(func(b): return b.location != a.location)
				s.armies.append(a)
				lands[at.size()].owner = fid
				at[id] = a.location
		# the Candlewake's own fighters, two armies of them with their rulers
		var wake := s.find_faction("candlewake")
		var hosts := {"host_a": ["wickwardens", "wickwardens", "wickwardens", "gleaners", "gleaners", "hundred_wick", "chandlers_apprentices"],
			"host_b": ["wax_hounds", "wax_hounds", "tallow_stag", "guttering_bear"]}
		for key in hosts:
			var h := Army.new()
			h.id = "candlewake-" + key
			h.owner = "candlewake"
			h.location = lands[at.size()].id
			for tid in hosts[key]:
				var ut: UnitType = TurnResolver.recruitable_type(wake, tid, s)
				if ut != null:
					h.units.append(Unit.new(ut, "candlewake"))
				else:
					print("no unit ", tid)
			h.commander = Unit.new(OfficerRules.make_types("candlewake", true)[0], "candlewake")
			h.flame = 3
			s.armies = s.armies.filter(func(b): return b.location != h.location)
			s.armies.append(h)
			lands[at.size()].owner = "beasts"  # on the Clans' green, where pale wax shows
			at[key] = h.location
		game.session._fog_cache.clear()
		game.map.set_state(game.session.state_for("kingdom"), "kingdom")
		var order: Array = at.keys()
		order.reverse()
		for id in order:
			board.zoom = 0.9 if String(id).begins_with("host") == false else 1.08
			board.focus_on(at[id], true)
			await _shot("hire_%s" % id)
	quit()
