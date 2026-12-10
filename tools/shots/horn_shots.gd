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


func _land(game: GameScreen) -> void:
	for i in 1500:
		if game.map.board != null and game.map.board.land_shown():
			break
		await process_frame
	await _frames(30)


func _run() -> void:
	GameSettings.default_path = out.path_join("settings.cfg")
	root.gui_disable_input = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
	await _land(game)
	if game.first_game_guide != null:
		game.first_game_guide.visible = false
	game._on_notice_ok()  # the load's own notice ("Game loaded · ..."): the turn start's horn notice alone, as a new turn shows it
	game._dangers_noticed.clear()
	game._horns_sounded.clear()
	game._horn_turn = ""
	game.announce_dangers()
	print("headline: ", game.notice_title.text)
	print("headline hover: ", game.notice_title.tooltip_text)
	game.map.select_province("westwatch", true)
	await _shot("horn_notice")
	game._on_notice_ok()
	var ruler := RulerRules.ruler_army(s, "kingdom")
	game.map.select_army(ruler.id)
	await _frames(60)
	await _shot("ruler_face")
	var plate = game.map.board.overlay._army_plates.get(ruler.id) if game.map.board != null else null
	if plate != null:
		print("plate hover: ", plate.tooltip_text.substr(0, 400))
	for c in game.map.details.find_children("Chip_ruler", "", true, false):
		print("card face hover: ", c.tooltip_text.substr(0, 400))
	quit()
