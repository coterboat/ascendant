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
