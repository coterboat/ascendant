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
