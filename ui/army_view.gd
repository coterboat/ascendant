class_name ArmyView
extends RefCounted
## Playtest note 1 (12-22, the owner): "an army view ... quickly at a glance see where all my armies are, without clicking on individual
## provinces. And I should be able to control, select them, and do everything from there." The map screen's army view, plugged in as
## the lenses are (LensUi): the Armies button of the system row, the R and N keys, the Armies panel (ArmyPanel, the Table's "armies"
## piece) and what its presses do. It has no order logic of its own: a row selects its army through MapScreen.select_army (what a click
## on its plate does, so the army's card opens with every control it has and the next click on a province is its march), a march
## button calls MapScreen.queue_move, a cross MapScreen.cancel_order, and a march button's hover MapScreen.preview_move (the forecast).
##
## Fog and hot seat: the list is ArmyRoster's, read from the board this seat is shown (MapScreen.board_state) and this seat's own
## orders. The panel closes when the viewer or the session changes, so a seat never opens on the seat before's list.
##
##   toggle(), open(), close(), is_open()
##   choose(army_id)          select that army and bring the map to it
##   next_idle(step = 1)      select the next (or, -1, the one before) of the viewer's armies without orders; returns its id ("" for none)
##   refresh()                the map has a new state, selection or orders
##   rows()                   ArmyRoster.rows for the viewer now
##   handle_key(event) -> bool   R and N (Shift+N); true when the key was taken

const KEY_PANEL := KEY_R
const KEY_NEXT := KEY_N
const TOOLTIP := "Every army of yours in one list: where it stands, how big it is, who leads it and whether it has orders this turn. Click a row to select the army and bring the map to it; give its march from the row, or anything else from its card. R opens and closes it; N selects your next army without orders (Shift+N the one before)."
const ALL_ORDERED := "Every army of yours has its orders."
const NO_ARMIES := "You have no army on the map."

var map: Control  # the MapScreen
var panel: ArmyPanel
var button: Button
var _seen_viewer := "?"
var _seen_session: Object = null


func _init(p_map: Control) -> void:
	map = p_map
	panel = ArmyPanel.new()
	map.hud.set_floating("armies", panel)
	map.hud.register_piece(panel)
	button = map.hud.make_system_button("armies", "Armies", TooltipText.plain("Armies (R)", TOOLTIP), toggle)
	button.icon = UiIcons.icon("garrison", TableHud.ICON_PX)
	button.add_theme_constant_override("h_separation", 6)
	for pair in [["icon_normal_color", UiPalette.TEXT_PRIMARY], ["icon_hover_color", UiPalette.GILT], ["icon_pressed_color", UiPalette.GILT]]:
		button.add_theme_color_override(String(pair[0]), pair[1])
	button.set_meta("label", "Armies")  # the Table shows the icon alone in the compact row (TableHud._fit_label)
	map.hud.set_system_label("armies", "Armies")
	panel.army_chosen.connect(choose)
	panel.rival_chosen.connect(choose)
	panel.next_idle_pressed.connect(func(): next_idle(1))
	panel.march_chosen.connect(_march)
	panel.cancel_chosen.connect(_cancel)
	panel.merge_chosen.connect(_merge)
	panel.split_chosen.connect(_split)
	panel.destination_hovered.connect(_hover_destination)
	panel.destination_left.connect(func(): map.leave_preview())
	panel.rivals_toggled.connect(func(_on: bool): refresh())
	panel.close_pressed.connect(close)
	map.orders_changed.connect(refresh)
	map.army_selected.connect(func(_id: String): refresh())
	map.province_selected.connect(func(_id: String): refresh())
	map.hud.layout_changed.connect(_fit_panel)
	map.ui_cancel.register("lens", is_open, close, 5)  # Esc: the selection card first, then this panel, then a lens


func is_open() -> bool:
	return panel.visible


func toggle() -> void:
	if is_open():
		close()
	else:
		open()


func open() -> void:
	panel.visible = true
	refresh()


func close() -> void:
	if not panel.visible:
		return
	panel.visible = false
	map.hud.queue_layout()


func rows() -> Array:
	return ArmyRoster.rows(map.board_state(), String(map.viewing_faction_id), map.orders)


## The map has a new state (MapScreen.set_state), selection or orders. A new seat or session closes the panel.
func refresh() -> void:
	var viewer := String(map.viewing_faction_id)
	var session: Object = map.session
	if viewer != _seen_viewer or session != _seen_session:
		_seen_viewer = viewer
		_seen_session = session
		panel.show_rivals = false
		close()
	var list := rows()
	button.tooltip_text = TooltipText.plain("Armies (R)", "%s\n\n%s." % [TOOLTIP, ArmyRoster.summary(list)])
	if not panel.visible:
		return
	var board: GameState = map.board_state()
	var seats: Array = map.seat_order()
	var rival_seats := {}
	var rivals: Array = ArmyRoster.rival_rows(board, viewer) if panel.show_rivals else []
	for r in rivals:
		rival_seats[String(r.owner)] = UiPalette.seat_index(board, String(r.owner), seats)
	panel.show_rows(list, rivals, String(map.selected_army_id), UiPalette.seat_index(board, viewer, seats), rival_seats, _actions(board, viewer))
	_fit_panel()
	map.hud.queue_layout()


## Selects army `army_id` as a click on its plate does and brings the map to it: its province flashes, and when it is out of view (off
## the screen, or under the card or this panel) the camera glides to it at the zoom it is at. The whole-map view never moves.
func choose(army_id: String) -> void:
	var army: Army = map.board_army(army_id)
	if army == null:
		return
	map.select_army(army_id)
	var board: Control = map.board
	if board != null and board.has_method("flash"):
		board.flash(army.location)
		if panel.visible and map.hud.has_layout():
			board.keep_in_view(army.location, _free_area())


## The next of the viewer's armies without orders (N; Shift+N, `step` -1, the one before). Says so on the tray's line when there is none.
func next_idle(step: int = 1) -> String:
	var list := rows()
	var id := ArmyRoster.next_idle(list, String(map.selected_army_id), step)
	if id.is_empty():
		map.set_hint(NO_ARMIES if list.is_empty() else ALL_ORDERED)
		return ""
	choose(id)
	return id


## R and N on the map. Never with Ctrl, Alt or Meta held.
func handle_key(k: InputEventKey) -> bool:
	if k == null or not k.pressed or k.echo or k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return false
	if k.keycode == KEY_PANEL and not k.shift_pressed:
		toggle()
		return true
	if k.keycode == KEY_NEXT:
		next_idle(-1 if k.shift_pressed else 1)
		return true
	return false


## What the selected army's row offers: its marches (its neighbours, and its King's Roads destinations) and its orders to cancel.
func _actions(board: GameState, viewer: String) -> Dictionary:
	var army: Army = board.find_army(String(map.selected_army_id)) if board != null else null
	if army == null or army.owner != viewer or map.orders == null:
		return {}
	var here := board.find_province(army.location)
	var marches := []
	if here != null:
		for pid in here.neighbors:
			var p := board.find_province(String(pid))
			if p != null:
				marches.append({"id": String(pid), "name": p.name, "note": ""})
		var roads: Dictionary = map.orders.road_destinations(army.id)
		for pid in roads:
			var p2 := board.find_province(String(pid))
			if p2 != null and not here.neighbors.has(pid):
				marches.append({"id": String(pid), "name": p2.name, "note": ", two provinces away along your roads"})
	var mine := []
	for i in ArmyRoster.order_indexes(map.orders, army.id):
		mine.append({"index": i, "text": OrderGlance.line(map.orders, i), "tip": OrderGlance.line(map.orders, i)})
	# Playtest notes 4 and 10: merging from the list, one click, through the map's own muster order. Each other army of yours standing
	# here that the rules let this one merge into (MusterForecast.refusal: never a ruler's own, never across provinces).
	var merges := []
	if army.ruler == null:
		for other: Army in board.armies:
			if other.owner != viewer or other.id == army.id or other.location != army.location:
				continue
			if MusterForecast.refusal(board, viewer, MusterOrder.merge(army.id, other.id)).is_empty():
				merges.append({"id": other.id, "name": TurnReportText.army_name(board, other.id, viewer), "fighters": Forecast.fighters_of(other) + Forecast.fighters_of(army)})
	# The director, through the commanders lane (12-23): an army that marches IN this turn can't be merged with until it has arrived
	# (musters come before marches; the rules' refusal is "different_province"). The row says so instead of offering nothing:
	# each army of yours ordered to march to where this one stands, and each standing where this one is ordered to march.
	var later := []
	if army.ruler == null:
		var going := ""
		for o in map.orders.orders():
			if o is MoveOrder and o.army_id == army.id:
				going = String(o.to)
		for o in map.orders.orders():
			if o is MoveOrder and o.army_id != army.id and String(o.to) == army.location and going.is_empty():
				var comer: Army = board.find_army(o.army_id)
				if comer != null and comer.owner == viewer and comer.ruler == null and comer.location != army.location:
					later.append({"id": comer.id, "name": TurnReportText.army_name(board, comer.id, viewer)})
		if not going.is_empty():
			for other: Army in board.armies:
				if other.owner == viewer and other.id != army.id and other.ruler == null and other.location == going \
						and not map.orders.orders().any(func(o): return o is MoveOrder and o.army_id == other.id):
					later.append({"id": other.id, "name": TurnReportText.army_name(board, other.id, viewer)})
	# The director (12-23): Split from the list, with a picker. The army's fighters by kind (never its engines: the card's stepper sends
	# those), for an army of two or more that is not a ruler's own. The split itself is the card's order (a transfer to a new army).
	var kinds := []
	if army.ruler == null:
		var by := {}
		var fighters := 0
		for i in army.units.size():
			var u = army.units[i]
			if u == null or u.type == null or SiegeRules.is_engine(u.type):
				continue
			fighters += 1
			if not by.has(u.type.id):
				by[u.type.id] = {"id": String(u.type.id), "name": String(u.type.name), "indices": []}
				kinds.append(by[u.type.id])
			(by[u.type.id].indices as Array).append(i)
		if fighters < 2:
			kinds = []
	return {"army": army.id, "marches": marches, "orders": mine, "ruler": _ruler_actions(board, army), "merges": merges, "kinds": kinds, "later": later}


## Split the fighters picked in the list off into a new army: the card's own order (MusterOrder.transfer to ""), so the new army
## stands on the board at once; it is selected, with its marches under its row.
func _split(army_id: String, unit_indices: Array) -> void:
	if map.orders == null or String(map.selected_army_id) != army_id or unit_indices.is_empty():
		return
	var order := MusterOrder.transfer(army_id, "", unit_indices)
	if not String(map.queue_muster(order)).is_empty():
		return
	var formed := String(map.orders.muster_forms(map.orders.orders().find(order)))
	if not formed.is_empty():
		choose(formed)


## The same row under the led march (12-30): the ruler and the army they lead share one march, from either; the ruler's card picks which
## army that is. Units nobody leads are told so, and where a leader could join them.
func _ruler_actions_led(board: GameState, army: Army, ruler: Army, who: String, me: String) -> Dictionary:
	var with: String = map.orders.company() if map.orders != null else ""
	var buttons := []
	if army.id == ruler.id:
		var here := board.find_province(ruler.location)
		for other: Army in board.armies:
			if other.owner == me and OfficerRules.needs_leader(board, other) and here != null and here.neighbors.has(other.location):
				var name := TurnReportText.army_name(board, other.id, me)
				var place: String = board.find_province(other.location).name
				buttons.append({"label": "Join %s at %s" % [ArmyPanel.short_name(name), place],
					"tip": "%s marches to %s and leads %s from next turn: nobody leads it now, so it can't march." % [who, place, name], "army": ruler.id, "to": other.location})
		return {"text": "%s leads %s: one march takes both. Pick another army, or none, on the ruler's card." % [who, TurnReportText.army_name(board, with, me)] if not with.is_empty() \
			else "%s marches alone." % who, "buttons": buttons}
	if army.id == with:
		return {"text": "%s, who marches with this army." % ("Led by %s" % who if army.commander == null else "%s rides beside" % who), "buttons": [{"label": "Select %s" % who,
			"tip": "Selects %s, whose card picks who marches along: another army, or nobody." % who, "army": ruler.id, "to": ""}]}
	if not OfficerRules.needs_leader(board, army):
		return {}
	if army.location == ruler.location:
		return {"text": "No commander. %s is here and leads whichever such army you march." % who, "buttons": []}
	var mine := board.find_province(army.location)
	if mine != null and mine.neighbors.has(ruler.location):
		buttons.append({"label": "Bring %s here" % who, "tip": "%s marches to %s and leads this army from next turn." % [who, mine.name], "army": ruler.id, "to": army.location})
		return {"text": "Nobody leads them, so they hold. %s is next door." % who, "buttons": buttons}
	return {"text": "Nobody leads them, so they hold. %s" % OfficerRules.leader_help(board, army), "buttons": []}


## Playtest note 4 (12-22: "how to merge units into my ruler's army and vice versa"), in a game with hired commanders (the commanders
## lane's OfficerRules): nothing is ordered to join or leave a ruler. The ruler leads the first army without a commander it stands
## with, and rides alone by marching off. So Join and Leave are marches, and the row says them in words: {"text", "buttons":
## [{"label", "tip", "army" (the army that marches, or the one to select), "to" (a province; "" to select instead)}]}, {} outside such a game.
func _ruler_actions(board: GameState, army: Army) -> Dictionary:
	if not OfficerRules.in_play(board):
		return {}
	var me := String(map.viewing_faction_id)
	var ruler: Army = RulerRules.ruler_army(board, me)
	if ruler == null:
		return {}
	var who := RulerRules._cap(RulerRules.current_name(board, me))
	if OfficerRules.led_march_on(board):
		return _ruler_actions_led(board, army, ruler, who, me)
	var led: Army = OfficerRules.ruler_led(board, me)
	var buttons := []
	if army.id == ruler.id:
		var here := board.find_province(ruler.location)
		for other: Army in board.armies:
			if other.owner != me or other.ruler != null or other.commander != null or other.units.is_empty():
				continue
			if here != null and here.neighbors.has(other.location):
				var name := TurnReportText.army_name(board, other.id, me)
				buttons.append({"label": "Join %s at %s" % [ArmyPanel.short_name(name), board.find_province(other.location).name],
					"tip": "%s marches to %s and leads %s from next turn: it has no commander." % [who, board.find_province(other.location).name, name],
					"army": ruler.id, "to": other.location})
		var text := "%s leads %s. To leave it, march %s alone." % [who, TurnReportText.army_name(board, led.id, me), who] if led != null \
			else "%s rides alone. To lead an army, stand with one that has no commander." % who
		return {"text": text, "buttons": buttons}
	if led != null and led.id == army.id:
		return {"text": "Led by %s, who rides with this army's march." % who, "buttons": [{"label": "Leave: select %s" % who,
			"tip": "Selects %s. March %s alone and they part; this army goes on unled, or takes a commander." % [who, who], "army": ruler.id, "to": ""}]}
	if army.commander != null or army.units.is_empty():
		return {}
	var mine := board.find_province(army.location)
	if army.location == ruler.location:
		return {"text": "%s is here, leading %s: the first army here without a commander." % [who, TurnReportText.army_name(board, led.id, me) if led != null else "nobody"], "buttons": []}
	if mine != null and mine.neighbors.has(ruler.location):
		buttons.append({"label": "Join %s at %s" % [who, board.find_province(ruler.location).name],
			"tip": "This army marches to %s. %s leads the first army without a commander that stands with it." % [board.find_province(ruler.location).name, who],
			"army": army.id, "to": ruler.location})
		return {"text": "No commander. %s is next door." % who, "buttons": buttons}
	return {}


## Players, rounds 1 and 2 (two of six): "March to" for an army that has its march was refused, "cancel first". The button says where to
## go: the old march is taken back and the new one ordered. Its own refusal, when there is one, still leaves the old march standing.
func _march(army_id: String, province_id: String) -> void:
	if map.orders == null or String(map.selected_army_id) != army_id:
		return
	var list: Array = map.orders.orders()
	for k in list.size():
		if list[k] is MoveOrder and list[k].army_id == army_id and list[k].to != province_id:
			var was: String = list[k].to
			map.cancel_order(k)
			if not map.queue_move(army_id, province_id).is_empty():
				var why: String = map.status_text
				map.queue_move(army_id, was)
				map.status_text = why
			return
	map.leave_preview()
	map.queue_move(army_id, province_id)  # the reason it was refused, if it was, shows on the army's card (MapScreen.status_text)


## Merges the selected army into `into`, at once (MapScreen.queue_muster: the board shows one army from this moment, and the
## selection follows it).
func _merge(army_id: String, into: String) -> void:
	if map.orders == null or String(map.selected_army_id) != army_id:
		return
	map.queue_muster(MusterOrder.merge(army_id, into))


func _cancel(index: int) -> void:
	if map.orders != null:
		map.cancel_order(index)


func _hover_destination(army_id: String, province_id: String) -> void:
	if String(map.selected_army_id) == army_id:
		map.preview_move(province_id)


func _fit_panel() -> void:
	if not panel.visible:
		return
	var hud: TableHud = map.hud
	panel.fit(maxf(hud.safe_area().size.y - 2.0 * TableLayout.GAP, 0.0))


## The Table's framing area less this panel's column.
func _free_area() -> Rect2:
	var area: Rect2 = map.hud.framing_area()
	var left := area.size.x - TableLayout.ARMIES_W - TableLayout.GAP
	return Rect2(area.position, Vector2(left, area.size.y)) if left >= 200.0 else area
