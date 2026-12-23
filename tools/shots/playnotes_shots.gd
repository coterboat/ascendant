extends "res://tools/shots/ticket_shots.gd"
## Pictures for the 12-22 playtest notes (docs/cloud-run-1222-playnotes.md). A real window, a whole game screen on the 3D board:
##
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . --script res://tools/shots/playnotes_shots.gd -- \
##       --scene=n1 --scale=1.25 --out=/abs/dir --tag=after [--save=res://...json] [--seat=beasts]
##
## Scene n1 (note 1, the army view): a saved game, or with --seat a new game of three played from that seat with its armies spread
## over its neighbours (staged for the picture); the whole map, then the Armies panel (R), then the next army without orders (N)
## with a march given from its row. On a build without the army view the keys do nothing, so the same script makes the "before".


func _seat() -> String:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--seat="):
			return String(a).trim_prefix("--seat=")
	return ""


func _scene_n1() -> void:
	var seat := _seat()
	if seat.is_empty():
		await _load(save_path if not save_path.is_empty() else SAVE_11)
	else:
		var others: Array = ["kingdom", "beasts", "candlewake"].filter(func(f): return f != seat)
		var ai := {}
		for f in others:
			ai[f] = "normal"
		await _start({"players": [seat] + others, "seed": 4, "map": "noonfork", "sieges": true, "independents": true, "ai": ai})
	await _key(KEY_ESCAPE)
	var st: GameState = game.map.state
	for a in st.armies:
		if a.owner == _me():
			print("INFO army ", a.id, " at ", a.location, " fighters ", Forecast.fighters_of(a))
	_marches(1)
	await _key(KEY_F)
	await create_timer(2.5).timeout
	await _shot("map")
	await _key(KEY_R)
	await _frames(20)
	await _shot("panel")
	await _key(KEY_N)
	await create_timer(2.5).timeout
	await _shot("next")
	var view = game.map.get("army_view")
	if view != null:
		var rows: Array = view.rows()
		print("INFO rows ", rows.size(), " ", view.panel.text().replace("\n", " | ").left(600))
		for r in rows:
			if bool(r.idle) and not bool(r.ruler):
				view.choose(String(r.id))
				break
		await create_timer(2.5).timeout
		for c in view.panel.list.find_children("March_*", "Button", true, false):
			_motion((c as Control).get_global_rect().get_center())
			await create_timer(1.2).timeout
			await _shot("hover")
			break
		view.panel.rivals_check.button_pressed = true
		await _frames(20)
		await _shot("rivals")
		print("INFO overflow ", game.map.table().overflowed(), " placed ", game.map.table().placed().get("armies"))


## Scene n5 (note 5, too much text): the owner's screenshot staged again. The Crown, fog on, an army ordered into a neighbour's garrison,
## two recruits, the army selected with its card open and the Plan open beside it. Prints the words on screen (every visible label and
## button of the card and of the Plan) and the lines of the hovers, so the same script gives the before and the after counts.
func _scene_n5() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "independents": true, "rulers": true, "magic": true, "fog": true,
		"ai": {"beasts": "normal"}})
	await _key(KEY_ESCAPE)
	var st: GameState = game.map.state
	var army: Army = st.armies.filter(func(a): return a.owner == _me() and a.ruler == null)[0]
	var to := ""
	for pid in st.find_province(army.location).neighbors:
		if st.find_province(String(pid)).owner != _me() and st.armies.any(func(a): return a.location == String(pid)):
			to = String(pid)
	game.map.select_army(army.id)
	game.map.queue_move(army.id, to)
	game.map.queue_recruits("crossbowmen", "", 2)
	game.map.select_army(army.id)
	game.plan_hud.open_plan()
	await create_timer(2.0).timeout
	await _shot("plan")
	var card_words := _words(game.map.cards)
	var plan_words := _words(game.plan_hud.page)
	var tip := ""
	for l in game.map.details.find_children("OrderLine", "", true, false):
		tip = String((l as Control).tooltip_text)
	var token_tip := String(game.map.table().tray_slot().tokens()[0].get_tooltip(Vector2.ZERO))
	print("INFO words: army card %d, Plan %d, together %d" % [card_words, plan_words, card_words + plan_words])
	print("INFO hover of the order line: %d lines, %d words; of its tray token: %d lines, %d words" % [tip.split("\n").size(), tip.split(" ", false).size(),
		token_tip.split("\n").size(), token_tip.split(" ", false).size()])
	for l in game.map.details.find_children("OrderLine", "", true, false):
		_motion((l as Control).get_global_rect().get_center())
	await create_timer(1.6).timeout
	await _shot("hover")


func _words(node: Node) -> int:
	var n := 0
	if node is Control and not (node as Control).is_visible_in_tree():
		return 0
	if node is Label or node is Button or node is RichTextLabel:
		n += String(node.text).split(" ", false).size()
	for c in node.get_children():
		n += _words(c)
	return n
