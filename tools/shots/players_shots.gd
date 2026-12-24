extends "res://tools/shots/ticket_shots.gd"
## After-pictures for the fresh players' faults (docs/cloud-run-1223-players.md), each staged from the player's own situation:
##
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . --script res://tools/shots/players_shots.gd -- \
##       --scene=p1 --out=/abs/dir --tag=after


## Scene p1 (round 2, Candlewake t9): a storm that is won alone, and the garrison's friends next door. The banner, the card, the Plan.
func _scene_p1() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true})
	await _key(KEY_ESCAPE)
	var st: GameState = game.session._state
	var fort := st.find_province("stonegate")
	fort.owner = "beasts"
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = 2
	st.current_turn = 8
	fort.siege_since = 6
	st.find_province("westwatch").owner = "kingdom"
	st.find_province("blackwood").owner = "beasts"
	var first: Army = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	first.location = "stonegate"
	for i in 8:
		first.units.append(Unit.new(first.units[i % 2].type, "kingdom"))
	var foes: Array = st.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)
	foes[0].location = "stonegate"
	foes[0].units = foes[0].units.slice(0, 1)
	foes[0].commander = null
	var relief := Army.new()
	relief.id = "beasts-41"
	relief.owner = "beasts"
	relief.location = "blackwood"
	for i in 14:
		relief.units.append(Unit.new(foes[0].units[0].type, "beasts"))
	st.armies.append(relief)
	var errors := []
	if st.deep_copy(errors) == null:
		print("INFO staged state is not valid: ", errors)
		return
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	game.map.select_army(first.id)
	game.map.board.focus_on("stonegate", true, game.map.board.framing_area())
	await create_timer(4.0).timeout
	var toggle: Button = game.map.board.overlay.storm_toggle("stonegate")
	print("INFO toggle ", toggle.text.replace("\n", " / ") if toggle != null else "none")
	print("INFO ", game.map.orders.set_storm("stonegate", true))
	game.map.select_army(first.id)
	game.chronicle_hud.open()
	game.chronicle_hud.column.show_tab("plan")
	await create_timer(4.0).timeout
	await _shot("storm")


## Scene p5 (round 3, 125%): p1 at the Large interface, where the storm's banner ran under the Chronicle; then with the Armies panel open.
func _scene_p5() -> void:
	scale = 1.25
	await _scene_p1()
	game.chronicle_hud.close()
	game.map.army_view.open()
	await create_timer(4.0).timeout
	await _shot("storm_armies")


## Scene p7 (round 3): the Crown's turn 10 from the player's own save (--save=auto_000010.json, the game for two at one computer). The storm
## of Fangridge with its headline and its hover; the recruit card; then the Codex: the Crown searches "Storm", ends its turn, the Clans open it.
func _scene_p7() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	var st: GameState = game.map.state
	var near: Array = st.find_province("fangridge").neighbors
	var last := ""
	for a in st.armies:
		if a.owner == _me() and near.has(a.location) and String(game.map.queue_move(a.id, "fangridge")).is_empty():
			last = a.id
	print("INFO storm: ", game.map.orders.set_storm("fangridge", true))
	game.map.select_army(last)
	game.map.board.focus_on("fangridge", true, game.map.board.framing_area())
	await create_timer(8.0).timeout
	await _shot("storm")
	var toggle: Button = game.map.board.overlay.storm_toggle("fangridge")
	print("INFO toggle ", toggle.text.replace("\n", " / ") if toggle != null else "none")
	game.chronicle_hud.open()
	game.chronicle_hud.column.show_tab("plan")
	await create_timer(4.0).timeout
	await _shot("plan")
	for l in game.chronicle_hud.column.find_children("*", "Control", true, false):
		var words := String(l.get("text")) if l.get("text") != null else ""
		if words.contains(Forecast.UNSEEN) and (l as Control).is_visible_in_tree():
			print("INFO plan line: ", words, " | hover: ", (l as Control).tooltip_text)
			_motion((l as Control).get_global_rect().get_center())
			await create_timer(2.5).timeout
			await _shot("plan_hover")
			break
	game.chronicle_hud.close()
	game.map.select_province("ironspike")
	game.map.select_province(String(st.find_faction(_me()).capital))
	await _frames(4)
	game.map.cards.open_section("recruit")
	await create_timer(3.0).timeout
	await _shot("recruit")
	game.open_codex()
	game.codex._search.text = "Storm"
	game.codex.filter("Storm")
	await _shot("codex_crown")
	game.codex.close()
	print("INFO end: ", game.end_turn())
	await create_timer(2.0).timeout
	await _shot("cover")
	game.handoff.ready_button.pressed.emit()
	await create_timer(4.0).timeout
	game.open_codex()
	await _frames(6)
	await _shot("codex_clans")


## Scene p8 (round 3, 125%): the build screen with every power spent; "Lock in build" stood off the window.
func _scene_p8() -> void:
	root.size = Vector2i(1600, 900)
	root.content_scale_factor = scale
	for fid in ["beasts", "candlewake"]:
		var b := load(BuildScreen.SCENE).instantiate() as BuildScreen
		root.add_child(b)
		var cfg := {"players": [fid, "kingdom"], "seed": 4242}
		cfg.merge(NewGameScreen.default_systems())
		b.begin(cfg)
		if b.step == BuildScreen.Step.HANDOFF:
			b.acknowledge()
		for preset in RulerRules.presets_for(fid):
			if String(preset.style) == "spend":
				b.apply_preset(String(preset.id))
		await create_timer(2.0).timeout
		await _shot("lock_in_" + fid)
		b.queue_free()
		await _frames(4)
	quit()
	await create_timer(60.0).timeout


## Scene p9 (round 4, Candlewake t9; --save= the player's game cut back to that turn): two armies against Amberdown, the Clans next door.
func _scene_p9() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	var st: GameState = game.map.state
	var from: String = st.provinces.filter(func(p): return p.name == "Hazelscar")[0].id
	var to: String = st.provinces.filter(func(p): return p.name == "Amberdown")[0].id
	var two: Array = st.armies.filter(func(a): return a.owner == _me() and a.location == from)
	print("INFO first: ", game.map.queue_move(two[0].id, to))
	game.map.select_army(two[1].id)
	game.map.preview_move(to)
	await _frames(10)
	await create_timer(4.0).timeout
	await _shot("both")
	print("INFO card: ", MoveGlance.build(game.map.orders, two[1].id, to).lines)
	game.map.queue_move(two[1].id, to)
	game.chronicle_hud.open()
	game.chronicle_hud.column.show_tab("plan")
	await create_timer(4.0).timeout
	await _shot("plan")


func _named(place: String) -> String:
	return game.map.state.provinces.filter(func(p): return p.name == place)[0].id


## Scenes p10 to p13 (round 5, Clans; --save= the player's game cut back to turn 4, 13, 15 and 18): a Free Holds keep's walls and the recruit
## list; a siege by every army at once, on the card and in the Plan; the card at walls 0; the last turn's playback, "Crownkeep falls".
func _scene_p10() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	game.map.select_province(_named("Tansyhold"))
	await create_timer(4.0).timeout
	await _shot("neutral_keep")
	game.map.select_province(String(game.map.state.find_faction(_me()).capital))
	await _frames(4)
	game.map.cards.open_section("recruit")
	for i in 3:
		await create_timer([0.2, 1.5, 5.0][i]).timeout
		await _shot("recruit_%d" % i)


func _scene_p11() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	var from := _named("Wrengrove")
	var to := _named("Saltwatch")
	var here: Array = game.map.state.armies.filter(func(a): return a.owner == _me() and a.location == from)
	var first: Army = here.filter(func(a): return a.ruler == null and OfficerRules.leading_ruler(game.map.state, a) == null)[0]
	print("INFO first: ", first.id, " of ", here.map(func(a): return a.id), " ", game.map.queue_move(first.id, to))
	game.map.select_army(first.id)
	await create_timer(4.0).timeout
	for b in game.map.find_children("BringButton", "Button", true, false):
		print("INFO bring: ", (b as Button).tooltip_text)
	print("INFO sent: ", game.map.march_stack(first.id), " ", game.map.status_text)
	game.map.select_army(first.id)
	game.chronicle_hud.open()
	game.chronicle_hud.column.show_tab("plan")
	await create_timer(5.0).timeout
	await _shot("siege_plan")
	for i in game.map.orders.orders().size():
		print("INFO line: ", PlanModel.sentence(game.map.orders, i).head)


func _scene_p12() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	var at := _named("Saltwatch")
	game.map.select_army(game.map.state.armies.filter(func(a): return a.owner == _me() and a.location == at and a.ruler == null)[0].id)
	await create_timer(5.0).timeout
	await _shot("breached")


func _scene_p13() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	print("INFO end: ", game.end_turn())
	var shown := {}
	for i in 20000:
		await process_frame
		var now: Dictionary = game.map.board.armies.phase_now()
		var what := String(now.get("detail", ""))
		if not what.is_empty() and float(now.get("k", 0.0)) > 0.0 and what.contains("falls") and not shown.has(what):
			shown[what] = true
			for j in 3:
				await _shot("fall_%d_%d" % [shown.size(), j])
				await create_timer(0.4).timeout
		if i > 400 and not game.map.board.is_playing():
			break
	print("INFO falls: ", shown.keys())


## Scene p14 (round 5, Candlewake; --save= turn 24): everyone marches off to Thornvale, 52 of the Crown two turns from the capital. The Plan.
func _scene_p14() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	var from := _named("Wildmoor")
	for a in game.map.state.armies.filter(func(x): return x.owner == _me() and x.location == from):
		print("INFO march ", a.id, ": ", game.map.queue_move(a.id, _named("Thornvale")))
	game.chronicle_hud.open()
	game.chronicle_hud.column.show_tab("plan")
	await create_timer(5.0).timeout
	await _shot("capital_warned")
	for n in PlanModel.checks(game.map.state, _me(), game.session.turn_number() - 1, game.map.orders.orders()):
		print("INFO check: ", n.headline, " | ", n.detail)


## Scene p15 (round 6, the besieged Clans; --save= their turn 7): the relief ordered, the Plan's lines and the fort panel for one battle.
func _scene_p15() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	var from := _named("Nettlefield")
	var to := _named("Fangridge")
	var first: Army = game.map.state.armies.filter(func(a): return a.owner == _me() and a.location == from and a.ruler == null)[0]
	print("INFO before: ", FortView.siege_forecast(game.map.orders.view_state(), _me(), to, []).get("relief_words", ""))
	print("INFO first: ", game.map.queue_move(first.id, to), " sent ", game.map.march_stack(first.id))
	game.map.select_province(to)
	game.chronicle_hud.open()
	game.chronicle_hud.column.show_tab("plan")
	await create_timer(5.0).timeout
	await _shot("one_battle")
	for i in game.map.orders.orders().size():
		print("INFO line: ", PlanModel.sentence(game.map.orders, i).head)
	print("INFO fort: ", FortView.siege_forecast(game.map.orders.view_state(), _me(), to, game.map.orders.orders()).text)


## Scene p16 (round 6, Clans t15): the storm banner clicked with a mouse that then stays still.
func _scene_p16() -> void:
	await _load(save_path)
	await _key(KEY_ESCAPE)
	var to := _named("Crownkeep")
	for a in game.map.state.armies.filter(func(x): return x.owner == _me() and game.map.state.find_province(to).neighbors.has(x.location)):
		print("INFO march ", a.id, ": ", game.map.queue_move(a.id, to))
	game.map.board.focus_on(to, true, game.map.board.framing_area())
	await create_timer(6.0).timeout
	var b: Button = game.map.board.overlay.storm_toggle(to)
	print("INFO banner: ", b.text.replace("\n", " / ") if b != null else "none")
	if b == null:
		return
	var at := b.get_global_rect().get_center()
	_motion(at)
	await create_timer(1.0).timeout
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await _frames(2)
	for i in 3:
		await create_timer([1.0, 3.0, 8.0][i]).timeout
		b = game.map.board.overlay.storm_toggle(to)
		print("INFO after ", i, ": ordered ", game.map.orders.storm_index(to), " banner ", b.text.replace("\n", " / ") if b != null else "none")
		await _shot("storm_clicked_%d" % i)


## Scene p2 (round 2, Crown t7): the first-contact card, which ran off the bottom of the screen.
func _scene_p2() -> void:
	await _start({"players": ["kingdom", "candlewake"], "seed": 4, "sieges": true, "rulers": true, "magic": true, "paths": true})
	await _key(KEY_ESCAPE)
	game.first_game_guide.visible = false
	game._foe_pending = {"viewer": "kingdom", "seen": {"faction": "candlewake", "province": "stonegate", "what": "army"}}
	print("INFO ", game._show_foe_when_free())
	await create_timer(3.0).timeout
	await _shot("contact")


## Scenes p3 and p4 (round 2, Clans t15 and Crown t25): the Standings panel, unreadable in both skins.
func _scene_p3() -> void:
	await _standings("kingdom")


func _scene_p4() -> void:
	await _standings("beasts")


func _standings(seat: String) -> void:
	var others: Array = ["kingdom", "beasts", "candlewake"].filter(func(f): return f != seat)
	await _start({"players": [seat] + others, "seed": 4, "map": "noonfork", "sieges": true, "land_win": true, "ai": {others[0]: "normal", others[1]: "normal"}})
	await _key(KEY_ESCAPE)
	game.toggle_standings()
	await create_timer(3.0).timeout
	await _shot("standings")
