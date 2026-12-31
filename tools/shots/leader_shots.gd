extends SceneTree
## 12-31 (docs/design-notes/leaders-1230.md): what a player sees of named leaders: the New game picker, each people's leader cards, and the
## ruler panel with the signature awake and asleep. Staged, not a game as played. Dev tool only.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 -s res://tools/shots/leader_shots.gd -- --out=DIR
const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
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
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("leaders_%s.png" % shot))


func _run() -> void:
	await process_frame
	var setup: NewGameScreen = load("res://ui/new_game_screen.tscn").instantiate()
	root.add_child(setup)
	setup.set_leaders(true)
	await _save("setup")
	var config := setup.config()
	setup.queue_free()
	await process_frame
	var build: BuildScreen = load(BuildScreen.SCENE).instantiate()
	root.add_child(build)
	var second := {CROWN: "aurel_king", CLANS: "thornmane_avatar", WAKE: "half_death"}
	for fid in second:
		config["players"] = [fid, CLANS if fid == CROWN else CROWN]
		config["ai"] = {config.players[1]: "normal"}
		build.begin(config)
		await _save("cards_%s" % fid)
		build.select_ruler(second[fid])
		await _save("cards_%s_2" % fid)
		build.back()
	build.queue_free()
	var s := GameState.create(7, [CLANS, CROWN], {"rulers": true, "paths": true, "sieges": true, "leaders": true}, {CLANS: "beast_god_unbound", CROWN: "warrior_king"})
	for asleep in [false, true]:
		if asleep:
			s.armies.erase(RulerRules.ruler_army(s, CLANS))
			s.find_faction(CLANS).ruler_status = RulerRules.DEAD
			s.find_faction(CLANS).successor_turn = 3
			s.find_faction(CLANS).successor_power = 7
			s.find_faction(CLANS).ruler_unit_type = null
		var panel := RulerPanel.new()
		root.add_child(panel)
		panel.show_for(s, CLANS)
		await _save("panel_%s" % ("asleep" if asleep else "awake"))
		panel.queue_free()
		await process_frame
	quit()
