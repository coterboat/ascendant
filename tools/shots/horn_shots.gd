extends SceneTree
## Shots of the war horn's notice and the ruler's face on its army (owner-approved polish, 12-10), on the real game screen. Dev tool only.
##   xvfb-run godot451 --path . --resolution 1600x900 -s res://tools/shots/horn_shots.gd -- --out=/abs/dir

const GAME_SCENE := "res://ui/game_screen.tscn"
const Fx := preload("res://tests/siege_fixtures.gd")

var out := "user://shots"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("shot ", out.path_join(name + ".png"))


func _run() -> void:
	GameSettings.default_path = out.path_join("settings.cfg")
	var s := GameState.with_rulers(5)
	s.armies.append(Fx.army(s, ["beasts-9", "beasts", "westwatch", Fx.units("tuskers", 38)]))
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	root.add_child(game)
	await _frames(5)
	var session := GameSession.new(s, ["kingdom", "beasts"], 21)
	print(game.load_game(SaveGame.make(session, {}, SaveGame.MANUAL, "Shots", 0)))
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	await _frames(30)
	if game.notice_up():
		game._on_notice_ok()
	game._dangers_noticed.clear()
	game._horn_turn = ""
	game.announce_dangers()
	game.map.select_province("crownkeep", true)
	await _shot("horn_notice")
	var ruler := RulerRules.ruler_army(s, "kingdom")
	game.map.select_army(ruler.id)
	await _shot("ruler_face")
	quit()
