extends SceneTree
## 12-30 (docs/cloud-run-1230-economy.md): what a player sees of "Economy: by people": the New game picker, a settled province's income, a march's
## forecast of plunder. Staged, not a game as played. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/shots/livelihood_shot.gd -- --out=DIR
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
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("livelihood_%s.png" % shot))


func _run() -> void:
	await process_frame
	var setup: NewGameScreen = load("res://ui/new_game_screen.tscn").instantiate()
	root.add_child(setup)
	setup.set_economy(true)
	await _save("setup")
	print("picker at ", setup.economy_picker.get_global_rect(), " config ", setup.config().get("livelihoods", ""))
	print(setup.economy_picker.tooltip_text)
	var s := GameState.create(7, [CROWN, CLANS], {"sieges": true, "rulers": true, "livelihoods": "on"})
	for p in s.provinces:
		if p.owner == CROWN and not p.is_capital:
			s.current_turn = 12
			print(p.name, " ", RulerRules.province_income_parts(s, p.id))
			break
	quit()
