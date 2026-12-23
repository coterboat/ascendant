extends SceneTree
## 12-22 faction looks (docs/cloud-run-1222-factionui.md): the same four screens of the same game with the look off and on, for one
## faction. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/shots/skin_shots.gd -- --out=DIR --faction=kingdom
##   [--scale=125] [--size=1280x720] [--only=on]
##   --faction=setup: the new game screen instead (no game: today's interface, each faction picker wearing its faction's look)
## Writes DIR/<faction>_<screen>_<off|on>.png; tools/shots/skin_pairs.py joins each pair into one picture.
const FOES := {"kingdom": "beasts", "beasts": "kingdom", "candlewake": "kingdom"}
const BUILDS := {"kingdom": "warrior_king", "candlewake": "the_long_procession"}

var out := ""
var faction := "kingdom"
var only := ""
var demo_look := "candlewake"
var battle := false  # --battle: the battle report and viewer instead of the five screens
var trial := ""  # --trial=ROW: a row of SkinData.TRIALS in place of the faction's own look (an alternative, for comparison)
var game: GameScreen


func _initialize() -> void:
	var size := Vector2i(1600, 900)
	var scale := 100
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--faction="):
			faction = a.trim_prefix("--faction=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
		elif a == "--battle":
			battle = true
		elif a.begins_with("--trial="):
			trial = a.trim_prefix("--trial=")
		elif a.begins_with("--demo-look="):
			demo_look = a.trim_prefix("--demo-look=")
		elif a.begins_with("--scale="):
			scale = int(a.trim_prefix("--scale="))
		elif a.begins_with("--size="):
			var p := a.trim_prefix("--size=").split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings_%s.cfg" % faction)
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = size
	var s := GameSettings.load_from()
	s.ui_scale = scale
	s.save()
	s.apply(self)
	root.gui_embed_subwindows = true  # a tooltip is a window of its own: keep it inside the picture
	if not trial.is_empty():
		FactionSkin.set_trial(faction, trial)
	_run()


func _shot(screen: String, state: String) -> void:
	await create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s_%s_%s.png" % [faction, screen, state]))
	print("shot ", faction, " ", screen, " ", state)


class Fixed extends Node:
	var fid := ""
	func skin_faction() -> String:
		return fid


## --battle: a saved game with battles (tests/fixtures/saves/newcomer5_turn22.json), shown in `faction`'s look whoever plays it: the
## battle report and the battle being watched (the Simple view).
## A wait counted in frames: after a save is loaded the game may hold the clock still, and a timer would never ring.
func _beat(seconds: float) -> void:
	for frame in maxi(1, int(seconds * 20.0)):
		await process_frame


func _battle() -> void:
	await process_frame
	BattleFx.save_settings({"view": "simple"}, GameSettings.default_path)
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/newcomer5_turn22.json"))
	print("load: '", game.load_game(save), "'")
	for frame in 900:
		await process_frame
		if BattleStage3D.land_ready():
			break
	print("land ready: ", BattleStage3D.land_ready())
	for frame in 120:
		await process_frame
	print("step: settled")
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	print("step: cover")
	game.close_report()
	print("step: report closed")
	var events: Array = game.session.battle_events()
	for tries in 6:
		if not events.is_empty():
			break
		game.end_turn()
		await _beat(8.0)
		game.close_report()
		events = game.session.battle_events()
	print("battles: ", events.size())
	var fixed := Fixed.new()
	root.add_child(fixed)
	fixed.fid = faction
	FactionSkin.current.source = fixed
	for state in ["off", "on"]:
		if not only.is_empty() and only != state:
			continue
		FactionSkin.set_enabled(state == "on")
		await _beat(0.5)
		if events.is_empty():
			break
		game.open_battle_report(events[0])
		await _beat(1.5)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s_7_battle_report_%s.png" % [faction, state]))
		print("shot ", faction, " 7_battle_report ", state)
		print("watch: '", game.watch_battle(events[0]), "'")
		await _beat(5.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s_8_battle_watch_%s.png" % [faction, state]))
		print("shot ", faction, " 8_battle_watch ", state)
		game.battle_host.close()
		await _beat(0.5)
	quit()


## --faction=melt_demo [--demo-look=kingdom|beasts]: a look's motion (the Candlewake's unless told) on a tiny scene (one panel, three buttons), with the look's clock held by this
## tool, so every frame is the moment it says however slowly this machine draws. Writes DIR/melt_<phase>_<n>.png.
func _melt_demo() -> void:
	await process_frame
	var sea := ColorRect.new()
	sea.color = Color("#3F6E8E")
	sea.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(sea)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiPalette.panel_style(22))
	panel.position = Vector2(60, 60)
	panel.custom_minimum_size = Vector2(380, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var title := Label.new()
	title.text = "The Long Vigil"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UiPalette.GILT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var buttons: Array[Button] = []
	for text in ["Resume", "Save game", "Quit to title"]:
		var b := Button.new()
		b.text = text
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 22)
		box.add_child(b)
		buttons.append(b)
	panel.visible = false
	root.add_child(panel)
	var fixed := Fixed.new()
	fixed.fid = demo_look
	root.add_child(fixed)
	var skin := FactionSkin.current
	skin.source = fixed
	skin._next_drop_ms = 1 << 40  # no drop until its turn below
	var clock := 100000
	SkinBox.clock_override = clock
	await _demo_frames(3)
	panel.visible = true  # it opens: the wax runs down into place
	for i in 6:
		SkinBox.clock_override = clock + i * 130
		await _demo_shot("open", i)
	clock += 2000
	SkinBox.clock_override = clock
	buttons[1].mouse_entered.emit()  # the pointer comes to rest on a button: a flame, wavering
	buttons[1].add_theme_stylebox_override("normal", ThemeDB.get_project_theme().get_stylebox("hover", "Button"))
	for i in 4:
		SkinBox.clock_override = clock + i * 90
		await _demo_shot("flame", i)
	clock += 2000
	buttons[1].remove_theme_stylebox_override("normal")
	buttons[1].mouse_exited.emit()
	SkinBox.clock_override = clock
	await _demo_frames(2)
	buttons[2].button_up.emit()  # a button is let go: squashed, it recovers
	for i in 5:
		SkinBox.clock_override = clock + i * 170
		await _demo_shot("press", i)
	if demo_look != "candlewake":  # the Crown's gleam and the Clans' coal: opening, the pointer on a button, a button let go
		quit()
		return
	clock += 2000
	SkinBox.clock_override = clock
	skin._next_drop_ms = 0  # a drop swells under the panel, hangs, lets go and falls
	await _demo_frames(2)
	for i in 6:
		SkinBox.clock_override = clock + 60 + i * 280
		await _demo_shot("drop", i)
	# Real time: the clock let go. How long a frame takes here while the panel melts in and a drop falls (everything redrawn
	# every frame), and those frames as they come, with the time each took, for a moving picture.
	SkinBox.clock_override = -1
	await _demo_frames(5)
	panel.visible = false
	await _demo_frames(2)
	panel.visible = true
	skin._next_drop_ms = Time.get_ticks_msec() + 700
	buttons[0].mouse_entered.emit()
	var t0 := Time.get_ticks_usec()
	for i in 60:
		await process_frame
	var plain_ms := float(Time.get_ticks_usec() - t0) / 60000.0
	print("FRAME_MS drawing every frame: %.1f" % plain_ms)
	panel.visible = false
	await _demo_frames(2)
	panel.visible = true
	skin._next_drop_ms = Time.get_ticks_msec() + 500
	var frames: Array = []
	var last := Time.get_ticks_msec()
	for i in 36:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_msec()
		frames.append([root.get_texture().get_image().get_region(Rect2i(20, 20, 480, 480)), now - last])
		last = now
	var times := []
	for i in frames.size():
		(frames[i][0] as Image).save_png(out.path_join("live_%02d.png" % i))
		times.append(int(frames[i][1]))
	var f := FileAccess.open(out.path_join("live_times.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(times))
	f.close()
	print("LIVE frames ", frames.size(), " ms each ", times)
	quit()


func _demo_frames(n: int) -> void:
	for i in n:
		await process_frame


func _demo_shot(phase: String, n: int) -> void:
	await _demo_frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().get_region(Rect2i(0, 0, 520, 520)).save_png(out.path_join("melt_%s_%d.png" % [phase, n]))
	print("shot melt ", phase, " ", n)


func _setup() -> void:
	await process_frame
	var ng: NewGameScreen = load("res://ui/new_game_screen.tscn").instantiate()
	root.add_child(ng)
	await process_frame
	ng.set_preview(true)
	ng.seat_pickers[1].select(2)  # seat 2: the Candlewake, so the two rows show two looks
	ng._refresh()
	for state in ["off", "on"]:
		FactionSkin.set_enabled(state == "on")
		ng._refresh()
		await _shot("0_newgame", state)
	quit()


func _run() -> void:
	if faction == "setup":
		_setup()
		return
	if faction == "melt_demo":
		_melt_demo()
		return
	if battle:
		_battle()
		return
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	var foe: String = FOES[faction]
	var builds := {}
	for f in [faction, foe]:
		if BUILDS.has(f):
			builds[f] = BUILDS[f]
	game.start_game({"players": [faction, foe], "seed": 7, "ai": {foe: "normal"}, "rulers": true, "sieges": true, "builds": builds})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	game.end_turn()
	await create_timer(6.0).timeout
	game.close_report()
	for state in ["off", "on"]:
		if not only.is_empty() and only != state:
			continue
		FactionSkin.set_enabled(state == "on")
		await create_timer(0.3).timeout
		print("look shown: '", FactionSkin.shown(), "'")
		game.map.select_province(game.session.state_for(faction).find_faction(faction).capital)
		await create_timer(1.5).timeout
		await _shot("1_map", state)
		game.map.select_province("")
		game.chronicle_hud.open()
		await _shot("2_chronicle", state)
		game.chronicle_hud.close()
		game.open_turn_report()
		await _shot("3_report", state)
		game.close_report()
		game.open_menu()
		await _shot("4_menu", state)
		if state == "on" and bool(SkinData.look(faction).get("melt", false)):
			# The look's motion, as six frames a tenth of a second apart: the menu opens again and melts down into place.
			game.close_menu()
			await create_timer(0.4).timeout
			SkinBox.melt_ms = 7000  # slowed eleven times for the strip: this box renders about a frame a second
			game.open_menu()
			for i in 6:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("%s_9_melt_%d.png" % [faction, i]))
				await create_timer(0.13).timeout
			SkinBox.melt_ms = 650
			print("shot ", faction, " 9_melt")
		game.open_settings()
		await _shot("5_settings", state)
		for p in root.find_children("*", "SettingsPanel", true, false):
			p.close()
		game.close_menu()
		# A real tooltip: the pointer rests on the card's Recruit button until the game shows it.
		game.map.select_province(game.session.state_for(faction).find_faction(faction).capital)
		await create_timer(1.5).timeout
		var targets := root.find_children("RecruitButton", "Button", true, false).filter(func(x): return x.is_visible_in_tree())
		if not targets.is_empty():
			var at: Vector2 = (targets[0] as Control).get_global_rect().get_center() * root.content_scale_factor
			for step in 3:
				var m := InputEventMouseMotion.new()
				m.position = at + Vector2(step, 0)
				m.global_position = m.position
				root.push_input(m)
				await create_timer(0.15).timeout
			await create_timer(1.6).timeout
			await _shot("6_tooltip", state)
			var away := InputEventMouseMotion.new()
			away.position = Vector2(900, 880)
			away.global_position = away.position
			root.push_input(away)
		game.map.select_province("")
	quit()
