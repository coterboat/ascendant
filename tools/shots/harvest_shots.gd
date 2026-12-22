extends SceneTree
## 12-22 (docs/cloud-run-1222-harvest.md): each harvest design beside today's game, on the real board. One staged position (never the
## game's own: the armies are put there for the picture) is resolved with the same orders and the same dice under each rule, so whatever
## differs between two pictures is the design. Dev tool only.
##   xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/shots/harvest_shots.gd -- --out=DIR
## Writes DIR/<scene>_<rule>.png and DIR/lines.json (what each turn's report says about the dead), which harvest_pairs.py joins.
const WAKE := "candlewake"
const CROWN := "kingdom"
const FIELD := "deepwood"

var out := ""
var lines := {}
var news := {}
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.gui_disable_input = true
	_run()


func _start(rule: String) -> GameState:
	var s := GameState.create(7, [WAKE, CROWN], {"rulers": true, "sieges": true, "harvest": rule}, {WAKE: "the_long_procession", CROWN: "warrior_king"}, [])
	for a in s.armies:
		if a.owner == WAKE:
			a.location = "wildmoor"
	s.find_province("wildmoor").owner = WAKE
	MarkRules.wake_step(s, [], null)
	s.find_faction(WAKE).gold = 60
	return s


func _put(s: GameState, owner: String, at: String, types: Array, flame: int = 2) -> Army:
	var a := Army.new()
	a.id = s.new_army_id(owner)
	a.owner = owner
	a.location = at
	for t in types:
		a.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(owner), String(t)), owner))
	if WickRules.carries_flame(a):
		a.flame = flame
	s.armies.append(a)
	return a


func _resolve(s: GameState, orders: Dictionary, name: String) -> GameState:
	var r := TurnResolver.resolve(s, orders, 11)
	news[name] = DeadRules.news(r.events)
	lines[name] = r.events.filter(func(e): return ["harvest", "dead_lie", "dead_buried"].has(String(e.type))).map(func(e): return String(e.text))
	for e in r.events:
		if String(e.type) == "battle":
			lines[name].push_front("%s won at %s." % [TurnResolver._faction_name(s, String(e.numbers.winner)), TurnResolver._province_name(s, String(e.provinces[0]))])
	return r.new_state


func _show(s: GameState, viewer: String, pid: String, name: String, recruit: bool = false) -> void:
	RulesCodex.shown_harvest = s.harvest
	game.map.dead_news = news.get(name, {})
	game.map.set_state(s, viewer)
	game.map.select_province(pid)
	await create_timer(0.5).timeout
	if recruit:
		var b := root.find_children("RecruitButton", "Button", true, false).filter(func(x): return x.is_visible_in_tree())
		if not b.is_empty():
			b[0].button_pressed = true
	await create_timer(2.5).timeout  # the card slides in and the camera glides
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": [WAKE, CROWN], "seed": 7, "ai": {CROWN: "normal"}, "rulers": true, "sieges": true,
		"builds": {WAKE: "the_long_procession", CROWN: "warrior_king"}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var after := {}
	for rule in [""] + DeadData.RULES.keys():
		var tag: String = "today" if rule.is_empty() else rule
		var s := _start(rule)
		_put(s, CROWN, FIELD, ["spearmen", "spearmen", "spearmen", "spearmen", "crossbowmen", "crossbowmen", "spearmen", "crossbowmen", "spearmen"])
		_put(s, WAKE, "wildmoor", ["hundred_wick", "hundred_wick", "hundred_wick", "gleaners", "gleaners", "gleaners", "wickwardens"], 3)
		var moves := s.armies.filter(func(a): return a.owner == WAKE).map(func(a): return MoveOrder.new(a.id, FIELD))
		after[tag] = _resolve(s, {WAKE: moves}, "battle_" + tag)
		await _show(after[tag], WAKE, FIELD, "battle_" + tag)
		if rule.is_empty() or rule == "procession":
			await _show(after[tag], WAKE, after[tag].find_faction(WAKE).capital, "recruit_" + tag, true)
	var u: GameState = after.procession
	await _show(_resolve(u, {}, "raise_procession"), WAKE, FIELD, "raise_procession")
	var b := u.deep_copy()
	b.dead[FIELD] = u.dead[FIELD].duplicate()
	b.armies.assign(b.armies.filter(func(a): return a.location != FIELD or a.ruler != null))
	for a in b.armies:
		if a.owner == WAKE:
			a.location = b.find_faction(WAKE).capital
	b.find_province(FIELD).owner = CROWN
	b.marks.erase(FIELD)
	_put(b, CROWN, FIELD, ["knights", "spearmen"])
	await _show(b, CROWN, FIELD, "bury_before")
	await _show(_resolve(b, {}, "bury_after"), CROWN, FIELD, "bury_after")
	var f := FileAccess.open(out.path_join("lines.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(lines, "  "))
	f.close()
	quit()
