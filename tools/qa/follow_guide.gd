extends SceneTree
## 12-23 (docs/cloud-run-1223-firstgame.md): a hand that plays a guided first game by doing only what the guide points at, through the
## screen's own buttons, and ends the turn when the guide points at nothing. It proves the guide alone leads to a win, and with --out it
## takes the picture of each step as it comes up (the strip in the log). It is no player and no test of whether people understand.
##   godot --headless --path . -s tools/qa/follow_guide.gd -- --scenario=crown [--seed=N] [--turns=30]
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . -s tools/qa/follow_guide.gd -- --scenario=crown --out=DIR
## Prints each step as it is shown and "RESULT ..."; exit 0 when the person won.
var scenario := "crown"
var out := ""
var cap := 18
var seed_ := -1
var scale := 100  # --scale=125: Settings' interface size
var game: GameScreen
var last := ""
var shots := 0
var tried := {}  # what was pressed this turn, so nothing is pressed for ever


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scenario="):
			scenario = a.trim_prefix("--scenario=")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--turns="):
			cap = int(a.trim_prefix("--turns="))
		elif a.begins_with("--scale="):
			scale = int(a.trim_prefix("--scale="))
		elif a.begins_with("--seed="):
			seed_ = int(a.trim_prefix("--seed="))
	var dir := out if not out.is_empty() else OS.get_cache_dir().path_join("ascendant-follow-%s-%d" % [scenario, OS.get_process_id()])
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.default_path = dir.path_join("settings.cfg")
	SaveStore.default_root = dir.path_join("saves")
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	var gs := GameSettings.load_from()
	gs.playback_speed = 4
	gs.skip_playback = true
	gs.set_ui_scale(scale)
	gs.save()
	root.content_scale_factor = gs.ui_scale / 100.0
	_run()


func _settle() -> void:
	if out.is_empty():
		await process_frame
		return
	await create_timer(0.7).timeout


func _shot(name: String) -> void:
	if out.is_empty():
		return
	printerr("%d ms, frame %d: %s" % [Time.get_ticks_msec(), Engine.get_frames_drawn(), name])
	shots += 1
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [shots, name]))


func _run() -> void:
	await process_frame
	var config := FirstGameSetup.config(scenario)
	if seed_ >= 0:
		config.seed = seed_
	game = SceneFlow.make_game(config)
	root.add_child(game)
	await process_frame
	if not out.is_empty():
		while game.map.board == null or not game.map.board.land_shown():
			await process_frame
	await _settle()
	await _shot("welcome")
	var stuck := 0
	while not game.session.is_over() and game.session.turn_number() <= cap:
		await _settle()
		if game.herald_hud.is_up():
			game.herald_hud.panel.skip_rest()
			continue
		if game.map.board != null and game.map.board.is_playing():
			game.map.board.skip_playback()
			continue
		game.guide_hud.refresh()
		var step := game.guide_hud.showing()
		if step != last:
			last = step
			print("turn %d  %-9s %s" % [game.session.turn_number(), step if not step.is_empty() else "-", game.guide_hud.card.say_label.text])
			if not step.is_empty():
				await _shot(step)
		if _act(step):
			stuck = 0
			continue
		stuck += 1
		if stuck > 2:
			stuck = 0
			_end_turn()
	for i in 200:  # the last turn plays before the results and the farewell card come
		if not game.session.is_over() or (game.guide_hud.farewell != null and game.guide_hud.farewell.visible):
			break
		await _settle()
		if game.map.board != null and game.map.board.is_playing():
			game.map.board.skip_playback()
	print("farewell card: %s" % ("up" if game.guide_hud.farewell != null and game.guide_hud.farewell.visible else "NOT up"))
	if not out.is_empty():
		await create_timer(2.0).timeout
	await _shot("farewell")
	var won := game.session.is_over() and String(game.session.victory().get("winner", "")) == String(FirstGameData.SCENARIOS[scenario].human)
	var left := game.guide_hud.script_.steps().filter(func(s): return not game.guide_hud.script_.done.has(String(s.id))).map(func(s): return String(s.id))
	print("RESULT %s on turn %d; steps not done: %s" % ["won" if won else "not won", game.session.turn_number(), ", ".join(left) if not left.is_empty() else "none"])
	quit(0 if won else 1)


func _end_turn() -> void:
	tried = {}
	var fid := game.session.current_player()
	var says := []
	for a in game.session.state_for(fid).armies:
		if a.owner != "independents":
			says.append("%s@%s:%d%s" % [a.id, a.location, a.units.size(), "+" if a.commander != null else ("R" if a.ruler != null else "")])
	print("        %d ms ends turn %d: %s | %s" % [Time.get_ticks_msec(), game.session.turn_number(), " ".join(says), " ".join(game.session.current_orders().map(func(o): return o.describe() if o.has_method("describe") else str(o.to_dict())))])
	var t := game.session.turn_number()
	game.seal()
	if game.session.turn_number() == t and not game.session.is_over():
		game.end_turn()  # 12-30: a turn with no orders asks first (GameScreen.ask_empty_turn); the hand says yes, or it asked for ever


## Does the first thing the guide points at that is there and was not just done. False when there is nothing.
func _act(step: String) -> bool:
	var hud := game.guide_hud
	var facts := hud._look()
	if facts.is_empty():
		return true
	var research := game.research_hud.panel
	if research != null and research.visible and not ["research", "queue"].has(step):
		research.close()
		return true
	if step == "result":
		hud.skip_step()
		return true
	for p in hud.script_.points(step, facts):
		var key := "%s|%s|%s|%s|%d" % [step, p[0], p[1], facts.army, facts.orders.size()]
		if tried.has(key):
			continue
		if _press(String(p[0]), String(p[1])):
			tried[key] = true
			return true
	return false


func _press(kind: String, arg: String) -> bool:
	match kind:
		"army":
			game.map.select_army(arg)
			return game.map.selected_army_id == arg
		"province", "plate":
			if kind == "plate":
				game.map.select_army("")
			game.map.select_province(arg)
			return true
		"card":
			return _click(game.map.cards.find_child(arg, true, false) as BaseButton)
		"storm":
			var t := game.map.cards.find_child("StormNowToggle", true, false) as BaseButton
			return t != null and not t.button_pressed and _click(t)
		"seal":
			_end_turn()
			return true
		"research":
			game.research_hud.open_panel()
			return true
		"pick", "queue":
			var panel := game.research_hud.panel
			if panel == null or not panel.visible:
				return false
			var set_: Dictionary = panel.buttons if kind == "pick" else panel.queue_buttons
			for nid in set_:
				if not AscensionRules.is_oath(String(nid)) and _click(set_[nid] as BaseButton):
					return true
	return false


func _click(b: BaseButton) -> bool:
	if b == null or not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():
		return false
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	else:
		b.pressed.emit()
	return true
