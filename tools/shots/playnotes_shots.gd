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


## Scene n10d (notes 4 and 10): the same two armies in a game with hired commanders on, merged by dragging one plate onto the other with
## the real pointer: the "+2" chip hovered open, a press on the second army's plate, the drag, the release.
func _scene_n10d() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true, "officers": true})
	await _key(KEY_ESCAPE)
	var st: GameState = game.session._state
	var first: Army = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	var second := Army.new()
	second.id = st.new_army_id("kingdom")
	second.owner = "kingdom"
	second.location = first.location
	for u in first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	st.armies.append(second)
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	await _key(KEY_R)
	await create_timer(2.0).timeout
	var o = game.map.board.overlay
	var chip: Control = o._stack_chips.get("%s|kingdom" % first.location)
	print("INFO chip ", chip != null and chip.visible)
	if chip != null and chip.visible:
		_motion(chip.get_global_rect().get_center())
		await create_timer(1.0).timeout
	var a: Control = o._army_plates[second.id]
	var b: Control = o._army_plates[first.id]
	print("INFO plates visible ", a.visible, b.visible, " ", a.get_global_rect(), b.get_global_rect())
	var from := a.get_global_rect().get_center()
	var onto := b.get_global_rect().get_center()
	_motion(from)
	await _frames(3)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from
	down.global_position = from
	root.push_input(down, true)
	await _frames(3)
	for k in 6:
		var m := InputEventMouseMotion.new()
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		m.position = from.lerp(onto, (k + 1) / 6.0)
		m.global_position = m.position
		root.push_input(m, true)
		await _frames(2)
	print("INFO dragging ", o._dragging, " over ", o.plate_drag_over(onto), " targets ", o._drag_targets)
	await create_timer(0.6).timeout
	await _shot("1_dragging")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = onto
	up.global_position = onto
	root.push_input(up, true)
	await _frames(3)
	_motion(Vector2(900, 760))
	await create_timer(3.0).timeout
	print("INFO after the drop: selected ", game.map.selected_army_id, " orders ", game.map.orders.orders().size(), " rows ", game.map.army_view.rows().size())
	for l in game.map.details.find_children("*", "Label", true, false):
		if String((l as Label).text).contains("Leads") or String((l as Label).text).contains("commands"):
			print("INFO card: ", (l as Label).text)
	await _shot("2_dropped")
	game.map.queue_move(game.map.selected_army_id, String(st.find_province(first.location).neighbors[0]))
	game.map.disarm_move()
	await create_timer(3.0).timeout
	await _shot("3_marching")


## Scene n10s (notes 4 and 10): Split from the Armies panel with the picker, by the real pointer: the picker open with two picked, then
## the new army standing at once.
func _scene_n10s() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true, "officers": true})
	await _key(KEY_ESCAPE)
	var first: Army = game.map.state.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	await _key(KEY_R)
	var view = game.map.army_view
	view.choose(first.id)
	game.map.disarm_move()
	await create_timer(1.5).timeout
	await _click((view.panel.list.find_child("Split", true, false) as Control).get_global_rect().get_center())
	await _frames(5)
	var picker := view.panel.list.find_child("SplitPicker", true, false) as Control
	for line in [picker.get_child(0), picker.get_child(1)]:
		await _click(((line as Node).find_child("More", true, false) as Control).get_global_rect().get_center())
		await _frames(3)
		picker = view.panel.list.find_child("SplitPicker", true, false) as Control
	_motion(Vector2(900, 760))
	await create_timer(1.0).timeout
	await _shot("1_picker")
	await _click((view.panel.list.find_child("SplitGo", true, false) as Control).get_global_rect().get_center())
	_motion(Vector2(900, 760))
	await create_timer(3.0).timeout
	print("INFO after the split: selected ", game.map.selected_army_id, " orders ", game.map.orders.orders().size(), " rows ", view.rows().size(), " overflow ", game.map.table().overflowed())
	await _shot("2_split")


## Scene n5b (note 5 part 2): the capital's card with its recruit rows, then the Plan with the same recruit twice as one line.
func _scene_n5b() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "independents": true, "rulers": true, "magic": true, "fog": true,
		"ai": {"beasts": "normal"}})
	await _key(KEY_ESCAPE)
	var f := game.map.state.find_faction(_me())
	game.map.select_province(f.capital)
	await create_timer(1.0).timeout
	await _shot("province")
	print("INFO words: province card %d" % _words(game.map.cards))
	for b in game.map.details.find_children("Recruit_*", "Button", true, false):
		print("INFO recruit row: ", (b as Button).text.replace("\n", " / "), " | tip lines ", String((b as Button).tooltip_text).split("\n").size())
	game.map.queue_recruits("crossbowmen", "", 2)
	game.map.queue_recruits("spearmen", "", 1)
	game.plan_hud.open_plan()
	await create_timer(1.5).timeout
	await _shot("plan")
	print("INFO words: Plan %d" % _words(game.plan_hud.page))


func _words(node: Node) -> int:
	var n := 0
	if node is Control and not (node as Control).is_visible_in_tree():
		return 0
	if node is Label or node is Button or node is RichTextLabel:
		n += String(node.text).split(" ", false).size()
	for c in node.get_children():
		n += _words(c)
	return n


## Scene n11 (note 11, rival marches): the owner's case staged in a two-seat game: the Crown holds a fort at Westwatch and sees the Clans'
## army next door at Stonegate; the Crown marches out, the Clans march in. Frames of the turn playing out for the Crown's seat, taken
## every 0.5 s from where the camera stood (--fog for a fog game; the whole map first, F).
func _scene_n11() -> void:
	var fog := OS.get_cmdline_user_args().has("--fog")
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true, "fog": fog})
	await _key(KEY_ESCAPE)
	var st: GameState = game.session._state
	var ww := st.find_province("westwatch")
	ww.owner = "kingdom"
	ww.fort_level = 1
	ww.has_fort = true
	ww.walls = SiegeRules.walls_max(1)
	var mine: Army = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	mine.location = "westwatch"
	var foe: Army = st.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	foe.location = "stonegate"
	st.find_province("stonegate").owner = "beasts"
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	await _key(KEY_F)
	await create_timer(2.0).timeout
	await _shot("0_before")
	print("INFO queue ", game.map.queue_move(mine.id, "crownkeep"))
	game.end_turn_button.pressed.emit()
	await _frames(10)
	if game.plan_hud.is_showing():
		game.plan_hud.page.seal_button.pressed.emit()
	await _frames(10)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	await _frames(20)
	print("INFO seat ", game.session.current_player(), " queue ", game.map.queue_move(foe.id, "westwatch"))
	game.end_turn_button.pressed.emit()
	await _frames(10)
	if game.plan_hud.is_showing():
		game.plan_hud.page.seal_button.pressed.emit()
	await _frames(10)
	print("INFO handoff ", game.handoff.visible, " seat ", game.session.current_player(), " turn ", game.session.state().current_turn)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	var t0 := Time.get_ticks_msec()
	for i in 60:
		await process_frame
		await process_frame
		var b = game.map.board
		if b == null or (i > 3 and not b._playing):
			break
		var cap: Dictionary = b.overlay.caption_now()
		root.get_texture().get_image().save_png(out.path_join("n11_%s_f%02d.png" % [tag, i]))
		print("INFO frame %d at %d ms: %s %s k=%.2f" % [i, Time.get_ticks_msec() - t0, String(cap.get("caption", "")), String(cap.get("detail", "")), float(cap.get("k", 0.0))])
	await create_timer(1.0).timeout
	await _shot("after")
	print("INFO report rows: ", game.session.turn_report_for("kingdom").events.map(func(e): return String(e.get("type", ""))))


## Scene n13 (note 13, the storm toggle): the Crown's two armies at the walls of the Clans' keep at Stonegate, a garrison inside.
## The fort before the toggle is pressed, then after (the storm ordered), then with one army ordered away.
func _scene_n13() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true})
	await _key(KEY_ESCAPE)
	var st: GameState = game.session._state
	var fort := st.find_province("stonegate")
	fort.owner = "beasts"
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = SiegeRules.walls_max(2) - 3
	st.current_turn = 3
	fort.siege_since = 2
	st.find_province("westwatch").owner = "kingdom"
	var mine: Array = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)
	var first: Army = mine[0]
	first.location = "stonegate"
	var second := Army.new()
	second.id = "kingdom-41"
	second.owner = "kingdom"
	second.location = "stonegate"
	for u in first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	st.armies.append(second)
	var foe: Army = st.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	foe.location = "stonegate"
	var errors := []
	if st.deep_copy(errors) == null:
		print("INFO staged state is not valid: ", errors)
		return
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	game.map.select_province("stonegate")
	game.map.dismiss_selection_card()
	game.map.board.focus_on("stonegate", true, game.map.board.framing_area())
	await create_timer(4.0).timeout
	await _shot("off")
	var ov = game.map.board.overlay
	var toggle: Button = ov.storm_toggle("stonegate") if ov.has_method("storm_toggle") else null
	print("INFO toggle ", toggle != null, " text ", toggle.text.replace("\n", " / ") if toggle != null else "")
	if toggle == null:
		return
	await _click(toggle.get_global_rect().get_center())
	await create_timer(3.0).timeout
	toggle = ov.storm_toggle("stonegate")
	print("INFO after click: ", toggle.text.replace("\n", " / "), " orders ", game.map.orders.order_texts().size())
	await _shot("on")
	game.map.queue_move(second.id, "westwatch")
	await create_timer(3.0).timeout
	toggle = ov.storm_toggle("stonegate")
	print("INFO one army away: ", toggle.text.replace("\n", " / "))
	await _shot("one_away")


## Scene n2 (note 2, what an army is and who is in it): a fort with two of the Crown's armies and the Clans' garrison on it, at the
## normal zoom (the figures show), the camera in the same place on any build; then the pointer on one of the plates.
func _scene_n2() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true})
	await _key(KEY_ESCAPE)
	var st: GameState = game.session._state
	st.current_turn = 3
	var fort := st.find_province("stonegate")
	fort.owner = "beasts"
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = SiegeRules.walls_max(2) - 3
	fort.siege_since = 2
	st.find_province("westwatch").owner = "kingdom"
	var first: Army = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	first.location = "stonegate"
	var second := Army.new()
	second.id = "kingdom-41"
	second.owner = "kingdom"
	second.location = "stonegate"
	for u in first.units + first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	st.armies.append(second)
	var foe: Army = st.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	foe.location = "stonegate"
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	game.map.select_province("stonegate")
	game.map.dismiss_selection_card()
	game.map.board.focus_on("stonegate", true)
	await create_timer(5.0).timeout
	await _shot("fort")
	var ov = game.map.board.overlay
	var plate: Control = ov._army_plates.get(second.id)
	if plate != null:
		_motion(plate.get_global_rect().get_center())
		await create_timer(1.8).timeout
		await _shot("hover")


## Scene n7 (note 7, next turn's healing on the bars): the Crown's first army, wounded, resting in its capital's fort with its card
## open; then the same army ordered to march. Resting is on, as a new game has it.
func _scene_n7() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true, "healing": MendData.default_rules()})
	await _key(KEY_ESCAPE)
	var st: GameState = game.session._state
	var army: Army = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	var k := 0
	for u in army.units:
		u.current_hp = maxi(1, u.type.hp * (1 + k % 3) / 4)
		k += 1
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	game.map.select_army(army.id)
	game.map.disarm_move()
	await _key(KEY_R)
	await create_timer(2.0).timeout
	await _shot("resting_bars")
	var strip = game.map.details.find_child("UnitStrip", true, false)
	if strip != null:
		_motion((strip.chips()[1] as Control).get_global_rect().get_center())
	await create_timer(1.6).timeout
	await _shot("resting")
	_motion(Vector2(900, 700))
	game.map.queue_move(army.id, String(st.find_province(army.location).neighbors[0]))
	game.map.select_army(army.id)
	game.map.disarm_move()
	await create_timer(1.5).timeout
	await _shot("marching_bars")
	strip = game.map.details.find_child("UnitStrip", true, false)
	if strip != null:
		_motion((strip.chips()[1] as Control).get_global_rect().get_center())
	await create_timer(1.6).timeout
	await _shot("marching")


## Scene n9 (note 9, a captured fort's wait): the Crown holding Stonegate's keep since this turn: its plate on the map and its card.
func _scene_n9() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true})
	await _key(KEY_ESCAPE)
	var st: GameState = game.session._state
	st.current_turn = 4
	var fort := st.find_province("stonegate")
	fort.owner = "kingdom"
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = SiegeRules.walls_max(2)
	fort.owned_since = st.current_turn
	var errors := []
	if st.deep_copy(errors) == null:
		print("INFO staged state is not valid: ", errors)
		return
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	game.map.select_province("stonegate")
	game.map.board.focus_on("stonegate", true, game.map.board.framing_area())
	await create_timer(4.0).timeout
	await _shot("fort")


## Scene n10 (notes 4 and 10, merging is at once): two of the Crown's armies in its capital. Frame 1: two plates, two rows. Frame 2: one
## real click on "Merge into ..." in the Armies panel: one plate with the summed count, one row, one roster. Frame 3: the merged army
## given its march in the same turn.
func _scene_n10() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 4, "sieges": true, "rulers": true})
	await _key(KEY_ESCAPE)
	var st: GameState = game.session._state
	var first: Army = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	var second := Army.new()
	second.id = st.new_army_id("kingdom")
	second.owner = "kingdom"
	second.location = first.location
	for u in first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	st.armies.append(second)
	game.map.set_state(game.session.state_for("kingdom"), "kingdom")
	await _key(KEY_R)
	var view = game.map.army_view
	view.choose(second.id)
	game.map.disarm_move()
	await create_timer(3.0).timeout
	await _shot("1_two")
	var button := view.panel.list.find_child("Merge_%s" % first.id.validate_node_name(), true, false) as Button
	print("INFO merge button ", button != null, " ", button.text if button != null else "")
	if button == null:
		return
	await _click(button.get_global_rect().get_center())
	_motion(Vector2(900, 760))
	await create_timer(3.0).timeout
	print("INFO after the click: selected ", game.map.selected_army_id, " orders ", game.map.orders.orders().size(), " rows ", view.rows().size())
	await _shot("2_merged")
	game.map.queue_move(first.id, String(st.find_province(first.location).neighbors[0]))
	game.map.select_army(first.id)
	game.map.disarm_move()
	await create_timer(3.0).timeout
	await _shot("3_marching")
