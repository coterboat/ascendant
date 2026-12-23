extends SceneTree
## 12-23 (docs/cloud-run-1222-harvest.md, Upkeep): what a player sees of it: the New game screen's picker, the capital's recruit panel, the gold's hover.
## Staged, not a game as played. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/shots/upkeep_shot.gd -- --out=DIR
const CROWN := "kingdom"
const CLANS := "beasts"
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	for h in [GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	root.gui_disable_input = true
	_run()


func _save(shot: String) -> void:
	await create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("upkeep_%s.png" % shot))


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	var setup: NewGameScreen = load("res://ui/new_game_screen.tscn").instantiate()
	root.add_child(setup)
	setup.set_upkeep(true)
	await _save("setup")
	print("picker at ", setup.upkeep_picker.get_global_rect())
	setup.queue_free()
	var game: GameScreen = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 7, "ai": {CLANS: "normal"}, "rulers": true, "sieges": true, "upkeep": "on",
		"builds": {CROWN: "warrior_king", CLANS: "clan_moot"}})
	while not BattleStage3D.land_ready():
		await process_frame
	var s: GameState = game.session._state
	var f := s.find_faction(CROWN)
	f.gold = 90
	var a: Army = s.armies.filter(func(x): return x.owner == CROWN and x.ruler == null)[0]
	while UpkeepRules.cost(s, CROWN, UpkeepRules.size(s, CROWN)) < 6:
		a.units.append(Unit.new(TurnResolver.recruitable_type(f, "spearmen"), CROWN))
	game._show_current_player()
	await create_timer(1.0).timeout
	game.map.select_province(f.capital)
	game.map.cards.open_section("recruit", true)
	await create_timer(1.0).timeout
	var line: Control = game.map.find_child("UpkeepLabel", true, false)
	if line != null:
		var p := line.get_parent()
		while p != null and not p is ScrollContainer:
			p = p.get_parent()
		if p != null:
			(p as ScrollContainer).ensure_control_visible(line)
	await _save("recruit")
	print("recruit line: ", line.text if line != null else "NONE", " at ", line.get_global_rect() if line != null else "")
	var tip := game.map.gold_label.tooltip_text
	print("gold hover:\n", tip)
	# The hover as the theme draws it, under the gold (a real hover needs the mouse, which this tool keeps out).
	var box := PanelContainer.new()
	box.theme_type_variation = "TooltipPanel"
	var said := Label.new()
	said.theme_type_variation = "TooltipLabel"
	said.text = tip
	box.add_child(said)
	game.map.add_child(box)
	box.z_index = 100
	box.global_position = game.map.gold_label.get_global_rect().position + Vector2(10, 40)
	await _save("gold")
	quit()
