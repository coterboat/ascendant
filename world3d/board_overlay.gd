## The 2D over the 3D board (design/3D_DIRECTION.md 3.3, "text is never in 3D"): small Controls and
## drawings projected from the world every frame, at native resolution, through the board's project().
## Kept minimal, because the 3D armies are the markers (the critic's warning):
##   * each province's plate (UX-2's label diet, see _build_province_plates): its name, its owner's emblem and a crown on a
##     capital, always, with the marks that warn (cut off, besieged, an heir countdown, a Sworn Vassals pennant); its gold,
##     garrison and walls (an icon and a number each) and its enchantments on hover, keyboard focus or selection. The plate
##     itself carries the province's tooltip, with its sight level in words, and the codex link;
##   * each army's count plate above its formation: the seat emblem and the unit count, the 2D badge's
##     tooltip and codex link, a click selects the army (a ruler's plate wears the gilt ring);
##   * the order arrows: every queued move drawn as a ribbon along the roads it marches (a King's Roads
##     move bends through its middle province's centre, ringed in gilt), and a dashed preview of the
##     move a click would order while you hover;
##   * UX-4: the numbered marks of your queued orders (OrderToken, from OrderMarks, the tray's list): a march's number in the
##     middle of its arrow, and a token beside its province's stage for a recruit ("+N units"), a fortify (the walls icon), a storm
##     or sally (the siege icon), a ritual and a muster, each in a spot clear of every plate (_place_order_marks);
##   * during a turn's playback: a clash marker at each battle, the phase's caption (Movement, Battles,
##     Captures, Recruits, as the turn report's headings) with what is happening, and the playback bar
##     (its phases, speed, skip);
##   * M3a.2: a gathered army's plate carries a march mark (ordered to march: it waits at the gate); a
##     fortress close-up's chip (Esc or zoom out to leave) and a compass while the view is turned;
##   * the board's legend in the corner, whose tooltip explains every mark on the land;
##   * M3c S-4, in a game with sieges: each plate carries the fort chip (FortChip, S-3's: the level, the walls bar
##     marking the storm steps, the besieger's chevrons, a site's turns of work), a province's tooltip says what the
##     board shows at its fort (SiegeBoard.describe), the legend explains the kits, damage looks, scaffolding, camp
##     rings, siege works, chevrons and packed garrisons, and a queued Fortify's ghost scaffold has its order token (UX-4).
## Reads the map screen (state, selection, orders, regions' marks) and never changes the game.
extends Control

const Terrain3D := preload("res://world3d/terrain3d.gd")
const Playback := preload("res://world3d/playback.gd")
const Models := preload("res://world3d/models.gd")
const Choreo := preload("res://world3d/choreo.gd")
const SiegeBoard := preload("res://world3d/siege_board.gd")
const Vision := preload("res://world3d/vision.gd")
const EnchantDecals := preload("res://world3d/enchant_decals.gd")
const ARROW := Color("#FFFFFF")
const ARROW_HALO := Color(0.102, 0.086, 0.071, 0.85)
## UI-CLUTTER (#238): the rects of the board's own text as last placed (province plates, army plates, order marks), in this overlay's
## pixels: the Chronicle's markers keep clear of them (ChronicleMarkers.taken_rects).
var _taken: Array = []
## How far a province plate may slide to clear another before it folds instead (UI-FIT, _declutter_plates).
const PLATE_NUDGE := 40.0
const LEGEND := "The 3D board, what you see:\n- A province's colour wash and inner border: its owner, in their player colour. Its plate (name, owner's emblem, a crown on a capital) shows what warns (cut off, besieged, an heir countdown) and, on hover, Tab focus or selection, its gold, garrison and walls. Where plates would overlap (the whole map in a small window), one slides aside or folds to its emblem: hover it, or zoom in, for its name.\n- A white band inside a province: the one you selected. A cream band: the one under the mouse.\n- A soft gilt glow at the edges: where your selected army can march this turn.\n- A dashed gilt band: a King's Roads destination two provinces away.\n- Figures: each army as blocks of its units (a block per unit type, %s), its commander and banner bearer at the back. The plate above gives the exact count. Your own armies' plates are filled with your colour, with a mark on the corner: a ring while the army has no orders this turn, a tick once it has (R lists every army; N selects the next one without orders). Three or more armies of one side in a province show one plate (a ruler's, or the one you selected) and a \"+N\" chip: hover the chip to see all their plates. On your own, the chip wears the ring while one of them has no orders, and its hover says how many fighters are folded behind it.\n- In the woods every block stands on a tray in its owner's colour (a gilt ring for a ruler's army), so woods-green figures never pass for trees.\n- Zoomed far out, each army becomes a stand: a base in its owner's colour (a gilt ring for a ruler's army), its banner, and one figure for each of its three most numerous unit types, under its count plate. Zoom in and the blocks come back.\n- A fortress's muster yard: its armies stand a block to a slot (a capital holds 6 blocks), facing the gate. An army the yard can't hold musters in the war camp outside the walls: tents, a fire and its smoke. A big camp means a big muster: war is coming.\n- Translucent figures in a yard: the recruits you queued, in the slot each will take. Only you see them.\n- An army in a column at its gate (or the edge of its province), facing a road, with a gilt arrow on its plate: one you ordered to march. It leaves when the turn ends. Only you see it gathered.\n- Peaks along a border: a ridge. The two provinces touch there and no army crosses it.\n- White arrows along the roads: your queued moves.\n- Gilt numbered tokens: your queued orders, numbered in the order you gave them, the same numbers as the tray along the bottom. A march's number sits beside its arrow; a recruit (\"+2 units\"), a fortify (the walls icon), a storm or sally (the siege icon), a ritual and a muster (the split icon) have their token beside their province. Click a token to see its order and change or cancel it; right-click it to cancel. An order keeps its number all turn: cancel one and the others keep theirs. Only you see them.\n- During a turn's playback the captions follow the turn report's phases: Movement, Battles, Captures, Recruits. Crossed swords mark a battle: the lines trade blows and the fallen lie where they fell. A capture's colour sweeps out from the arriving column.\n- View fortress (in the recruit panel) or a double-click on a fortress: a close-up of its yard. Esc or zooming out leaves it.%s\n\nDrag or WASD to pan, the wheel (or a pinch or two-finger scroll on a trackpad) to zoom, double-click to glide to a province, C your capital, F the whole map, L Look A or B. Settings can switch to the 2D map."

var board: Control ## board3d.gd
var _plates := {} ## province id -> {"root": _Plate, "name": Label, "dot": SeatEmblem, "glyph": Control, "pennant": Control, "badge": Label, "chip": FortChip or null (only while it warns),
## "cut": the cut-off mark or null, "marks": the row of always-on marks or null, "detail": the hover box, "parts": {part: Control}, "garrison": the garrison stat}
## M3c S-4: the forts and sieges part of the legend (a game with sieges), between the close-up line and the keys.
const SIEGE_LEGEND := "\n\nForts and sieges:\n- A fort's kit shows its level: a palisade (a ring of stakes round a small yard), a keep (a walled fort), a citadel (a capital's fortress). Each level is drawn bigger than the one below, so from the whole-map view the palisade is the smallest, the keep in the middle and the citadel the biggest. A fort someone built wears its builder's kit; a captured fort keeps its look and flies its new owner's colours. Its plate gives the exact walls (and the level, with the besieger's chevrons, while it is besieged, breached or being built) on hover.\n- Damaged walls: one step of 3 wall strength lost knocks a corner of the gate-side wall down; two steps (battered) knock it lower, with smoke, fire and rubble at its foot; at 0 the whole gate side is down to its footing, rubble in the gap: breached. The look changes exactly where a storm's defense does.\n- Scaffolding round a fort: a level being built. The new walls rise inside it as the work is done (solid up to the turns of work done, faint above). Translucent scaffolding is a Fortify you queued: only you see it.\n- A besieged fort: the besiegers camp in a ring round its walls (a tent and a fire behind each army, facing the walls), their siege works stand before the gate (ladders and mantlets, or a mound, stakes and logs), the siege engines they carry stand at the walls, and chevron banners in their colour are planted round the walls. The garrison stands packed inside, tighter the bigger it is; what doesn't fit packs at the gate.\n- During a turn's playback, Sieges: the camps go up, the camp and engines strike the walls in a burst of dust and the damage look changes; a breach collapses the gate side and shakes the camera; a lifted siege folds its camps. In the Battles, a sally's garrison files out of the gate two abreast, a storm meets at the walls, a breach battle in the gap. Recruits at any fort march in through its gate."
## IND-2 (#161): the Free Holds' part of the legend (a game with independents), between the siege lines and the keys.
const INDEPENDENTS_LEGEND := "\n\nThe Free Holds (independents):\n- A neutral province's garrison: plain local militia in undyed wool and grey (spearmen, slingers, the grey badger Wildkin of the deep woods, a grey-bearded Hold Captain at the back), on slate bases under a slate banner with a heater shield. They answer to no ruler, never move or heal, and everyone knows their strength even through fog (the plate gives the exact count). Take the province by beating them."
## UX-2: what makes a plate show its detail (hover, keyboard focus, selection, a lens), and the focus tip.
var _plate_hover := "" ## the province whose plate the mouse is over
var _plate_focus := "" ## the province whose plate has the keyboard focus
var _detail_sig := ""
var _always := {} ## part -> true: a lens shows that part of every plate (set_always)
## UX-7 (design/UX_WAR_TABLE.md §4.0): the map lens the plates show (MapLens.build's result: its entries, legend), {} for none. With a
## lens on every plate carries its LensChip (the lens value, its breakdown on hover), the plate's own hover starts with it, the Magic
## lens shows every plate's enchantments, and the Sight lens marks Far Sight with a target.
var _lens := {}
var _lens_open := Callable()
var _focus_tip: PanelContainer = null
var _focus_label: Label = null
var _army_plates := {} ## army id -> PanelContainer
var _odds_marks := {} ## ticket 16: "turn|your army|rival army|where|sizes" -> the quick odds' label ("likely win", "close", "likely loss")
var _odds_queue: Array = [] ## [[your army id, rival army id, key]], worked off one a frame so selecting an army never stalls the window
var _odds_busy := false
var _army_group := {} ## army id -> "province|owner": a province's armies of one owner make one group of plates (_place_stack)
var _stack_chips := {} ## group -> its "+N" chip, for a group of STACK_FOLD or more armies (the others' plates fold behind it)
var _stack_open := "" ## the group whose folded plates show, while the mouse is on its chip or its plates
var _stack_open_rect := Rect2()
var _stack_open_lead := "" ## the opened group's lead when it opened
var _pointer := Vector2(-100000, -100000) ## the mouse, in this overlay's pixels, from the last motion seen (_input)
var _stack_open_at := Vector2(INF, INF) ## where the opened group's first row stands: it stays there while open (the pointer is on it)
## Newcomer round 14 (ticket 17, t27): after one of two armies at Ashgate was ordered to march, its figures gathered at the gate and its
## plate took the march arrow, so both plates moved and the next click, aimed at the other army's plate, picked the ordered one again.
## Every group of plates keeps the place it was laid out at (its row's rects, by slot) while it is held: from the moment the pointer is
## over it, and from an order (any change of the viewer's orders), until the pointer has been over it and left. A held group is laid out
## afresh at once when the camera moves, the window changes, a new turn comes, or an army comes to or leaves its province (_holds).
var _holds := {} ## group key -> {"ids": its armies' ids, sorted, "rects": [Rect2] its first row by slot, "area": Rect2, "on": bool, "visited": bool}
var _hold_view := Transform3D()
var _hold_size := Vector2.ZERO
var _hold_state: GameState = null
var _hold_orders := "" ## the viewer's orders and the gathered armies when the plates were last refreshed: a change holds every group
var _built_for: GameState = null
var _army_sig := ""
var _order_marks: Array = [] ## [OrderToken], one per mark of the viewer's queued orders (UX-4)
var _play_bar: PanelContainer
var _play_label: Label
var _speed_buttons := {}
var _legend: Label
var _legend_sieges := false
var _legend_fog := false ## M5-3: the legend's tooltip carries the fog section (a fog game)
var _caption: PanelContainer
var _caption_title: Label
var _caption_detail: Label
var _phase_label: Label
var _closeup_chip: PanelContainer
var _closeup_label: Label
var _playing := false
var _last_view := Transform3D() ## the camera when the plates were last placed
var _dirty := true ## something changed: place the plates and redraw this frame


## UX-1 (design/UX_WAR_TABLE.md §1.3): the Table (TableHud) places the playback bar, its caption and the close-up chip inside
## the board's safe area, clear of the plaques and the tray, so it positions them (hang) and this overlay leaves them alone.
## The one-line board legend at the top left is gone from the board: its hint and its whole tooltip are in the ? panel of the
## system row (legend_text() is still the text).
var hung := false


func play_bar() -> Control:
	return _play_bar


func caption_panel() -> Control:
	return _caption


func closeup_chip() -> Control:
	return _closeup_chip


func _init() -> void:
	name = "BoardOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_legend()
	_legend.visible = false  # UX-1: the ? panel has it
	_build_play_bar()
	_build_caption()
	_build_closeup_chip()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The state the plates' warning marks are read from: the turn's start during a playback (the board's `shown`), else the map's.
func marks_state() -> GameState:
	if _playing and board.shown != null:
		return board.shown
	return board.map.state


## The pointer, for an opened group of plates to fold when it leaves (_process): seen here before any control takes the motion.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pointer = (make_input_local(event) as InputEventMouseMotion).position
		_pointer_ms = Time.get_ticks_msec()
		if not _drag_army.is_empty():  ## a held plate (notes 4 and 10): followed here, whatever the press rebuilt under the pointer
			plate_drag_move((event as InputEventMouseMotion).global_position)
			if _dragging:
				get_viewport().set_input_as_handled()  ## the board does not turn or slide under a dragged plate
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _drag_army.is_empty():
		var was := _dragging
		plate_drag_release((event as InputEventMouseButton).global_position)
		if was:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		_pointer_ms = Time.get_ticks_msec()
		_drop_plate_focus.call_deferred()


## Any press of the mouse, on the board or off it, ends a plate's keyboard focus and its tip. Newcomer round 17 (t7): a drag that began on a
## plate's emblem gave the plate the focus, its own release (_on_plate_input) never ran, and the tip stood over the player's armies all turn.
func _drop_plate_focus() -> void:
	if _plate_focus.is_empty() or not _plates.has(_plate_focus):
		return
	var plate: Control = _plates[_plate_focus]["root"]
	if plate.has_focus():
		plate.release_focus()
	else:
		_on_plate_focus(_plate_focus, false)


# ------------------------------------------------------------------ building

## The map changed (state, selection, orders): rebuild what depends on it.
func refresh() -> void:
	var map: Control = board.map
	if map == null or map.state == null:
		return
	if _built_for != map.state:
		_built_for = map.state
		_build_province_plates()
		if map.state.sieges != _legend_sieges or Vision.active(map.state) != _legend_fog:
			_legend_tip()
	_update_province_marks()
	_dirty = true
	var given := "%s|%s" % [str(map.orders.orders()) if map.orders != null else "", JSON.stringify(board.armies.gathered)]
	if given != _hold_orders:
		if _hold_state == map.state and not _hold_orders.is_empty():
			hold_all()  ## an order: no plate moves under the pointer for it (ticket 17)
		_hold_orders = given
	var sig := "%s|%s|%s|%s|%s" % [(map.board_state() if map.has_method("board_state") else map.state).get_instance_id(), map.selected_army_id, board.armies.armies.size(), JSON.stringify(board.armies.gathered),
		_orders_sig(map)]
	if sig != _army_sig and not _playing:
		_army_sig = sig
		_build_army_plates()
	_build_order_marks()
	_build_storm_toggles()
	if map.has_method("table"):  # the Table moved a piece (the card grew, the window changed): the tokens find their spots again
		var hud: Control = map.table()
		if hud != null and hud.has_signal("layout_changed") and not hud.is_connected("layout_changed", _on_table_layout):
			hud.connect("layout_changed", _on_table_layout)
	_update_closeup_chip()
	## UX-7: the lens values over the army plates (they find spots clear of them, _place_lens_chips, but never go under one)
	for pl in _plates.values():
		if pl.get("lens") != null:
			move_child(pl["lens"], get_child_count() - 1)
	## the legend, the playback bar, the caption and the close-up chip stay above every plate
	move_child(_legend, get_child_count() - 1)
	move_child(_play_bar, get_child_count() - 1)
	move_child(_caption, get_child_count() - 1)
	move_child(_closeup_chip, get_child_count() - 1)
	queue_redraw()


## Playtest note 13 (12-22, the owner): "When a fort is ready to siege, there should be a big button hanging over the fort that's
## basically a toggle saying storm at the end of this [turn]. And that would take all armies that don't have move orders out of the
## province to automatically go inside and attack the fort." One toggle over each fort the viewer's armies stand at or are marching
## onto this turn, set through MapScreen.set_storm: the fort's one storm order, the same the army card's "Storm now" tick and the fort
## panel set, so the tray, the Plan and the cards agree. The rules already make a storm the fort's, not an army's: every army of yours
## there, and every one marching in, storms; an army ordered away keeps its march and is left out. While the rules refuse a storm, the
## same spot says so in a few words (the rules' reason is its hover). Its second line is the glance: who storms, the odds and the
## walls; the odds are worked out while the player rests (work_one_storm, the quick-odds pace), never on the click.
const STORM_ON := "Storming at end of turn"
const STORM_OFF := "Storm this turn instead?"  # 12-24: it read "Storm at end of turn", and three fresh players took the offer for an order given
const STORM_NO := "No storm this turn"
var _storm_toggles := {}  ## province id -> Button
var _storm_sig := ""
var _storm_jobs: Array = []  ## province ids whose toggle still waits for its odds
var _storm_odds := {}  ## "province|orders" -> the odds words, kept for the turn


## The provinces that get a storm toggle now: a fort someone else holds where the viewer has an army, or onto whose walls a march
## of the viewer's is queued (a march that would besiege).
func storm_places() -> Array:
	var map: Control = board.map
	var out := []
	if map == null or map.state == null or map.orders == null or _playing or not map.state.sieges:
		return out
	var me := String(map.viewing_faction_id)
	var st: GameState = map.state
	for p in st.provinces:
		if p.owner == me or p.fort_level <= 0:
			continue
		if st.armies.any(func(a): return a.owner == me and a.location == p.id and not Vision.is_stand_in(a)):
			out.append(p.id)
	var list: Array = map.orders.orders()
	for i in list.size():
		var pid := String(map.orders.storm_target(i))
		if not pid.is_empty() and not out.has(pid):
			out.append(pid)
	return out


func storm_toggle(pid: String) -> Button:
	return _storm_toggles.get(pid)


func _build_storm_toggles() -> void:
	var map: Control = board.map
	var places := storm_places()
	var sig := "%s|%s|%s" % [map.state.get_instance_id() if map.state != null else 0, str(map.orders.orders()) if map.orders != null else "", ",".join(places)]
	if sig == _storm_sig:
		return
	_storm_sig = sig
	for b in _storm_toggles.values():
		remove_child(b)
		(b as Node).queue_free()
	_storm_toggles.clear()
	_storm_jobs.clear()
	for pid in places:
		var b := Button.new()
		b.name = "StormToggle_%s" % String(pid).validate_node_name()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.icon = UiIcons.icon("siege", 22)
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_constant_override("h_separation", 8)
		b.add_theme_color_override("font_pressed_color", UiPalette.GILT)
		b.add_theme_color_override("icon_pressed_color", UiPalette.GILT)
		b.add_theme_color_override("icon_normal_color", UiPalette.TEXT_PRIMARY)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var place := String(pid)
		b.toggled.connect(func(on: bool):
			board.stop_glide()
			if map.move_armed():  # a march waits for its province: the banner is part of the ground, as the coins are
				b.set_pressed_no_signal(not on)
				var under: String = board.province_at(board.get_local_mouse_position()) if board.is_inside_tree() else ""
				map.select_province(under if not under.is_empty() else place)
				return
			map.set_storm(place, on)
			# Players, round 1 (Clans, t13: a click meant for the land under it cancelled the winning storm "with no message"): the place's card
			# opens, and its line says what was just switched.
			map.selected_army_id = ""
			var said: String = map.status_text
			var about: Array = map.status_about.duplicate()
			map.select_province(place, false)
			map.status_text = said
			map.status_about = about
			map.cards.refresh_selection())
		CodexLink.attach(b, "storm", map.request_codex)
		b.z_index = 1  # players, round 1: a rival's plate drew over its words
		add_child(b)
		_storm_toggles[pid] = b
		_fill_storm_toggle(String(pid))
		if not _storm_odds.has(_storm_key(String(pid))) and map.orders.storm_check(String(pid)).is_empty():
			_storm_jobs.append(String(pid))
	if not _storm_jobs.is_empty():
		_drain_odds.call_deferred()
	_dirty = true


func _storm_key(pid: String) -> String:
	var map: Control = board.map
	return "%d|%s|%s" % [map.state.current_turn, pid, str(map.orders.orders())]


## The toggle's words now: its state on the first line, the glance on the second (who storms, the odds once worked out, the walls).
func _fill_storm_toggle(pid: String) -> void:
	var b: Button = _storm_toggles.get(pid)
	var map: Control = board.map
	if b == null or map.orders == null:
		return
	var st: GameState = map.board_state()
	var p := st.find_province(pid)
	var on: bool = map.orders.storm_index(pid) >= 0
	var check: Dictionary = map.orders.storm_check(pid)
	var me := String(map.viewing_faction_id)
	var coming := {}
	for o in map.orders.orders():
		if o is MoveOrder:
			coming[o.army_id] = o.to
	var armies := 0
	for a in st.armies:
		if a.owner == me and ((a.location == pid and not coming.has(a.id)) or String(coming.get(a.id, "")) == pid):
			armies += 1
	var who := TooltipText.count(armies, "army", "armies")
	var odds := String(_storm_odds.get(_storm_key(pid), ""))
	var walls := "walls %d" % p.walls
	b.set_pressed_no_signal(on)
	b.disabled = not check.is_empty() and not on
	if b.disabled:
		b.text = "%s\n%s" % [STORM_NO, walls]
		b.tooltip_text = TooltipText.plain("%s at %s" % [STORM_NO, p.name], String(check.get("reason", "")))
	else:
		# their relief changes it: the risk on the first line under the title, the rest under it
		var glance := " · ".join([who, odds, walls].filter(func(x): return not String(x).is_empty())) if not odds.begins_with("risky") \
			else "%s\n%s · %s" % [RulerRules._cap(odds), who, walls]
		b.text = "%s\n%s" % [STORM_ON if on else STORM_OFF, glance]
		var what := "On: %s storm %s's walls when the turn ends. Click to wait instead." % [who, p.name] if on \
			else "Off: your armies besiege %s and its walls drop each turn. Click, and %s storm it when this turn ends." % [p.name, who]
		b.tooltip_text = TooltipText.plain("%s: %s" % [STORM_ON if on else STORM_OFF, p.name],
			what + " Every army of yours there or marching in takes part; one you order away keeps its march and is left out.")
	CodexLink.attach(b, "storm", map.request_codex)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.custom_minimum_size.x = 0.0
	b.reset_size()
	b.custom_minimum_size.x = b.size.x + 14.0  # a skin's border ate its last letter: "walls 3" at the edge (players, round 2)
	b.reset_size()
	b.set_meta("wide", b.size.x)


## Works out the odds of one waiting storm toggle (the fort's own siege forecast, FortView's, cached) and writes them on it. False
## when none waits.
func work_one_storm() -> bool:
	if _storm_jobs.is_empty():
		return false
	var pid := String(_storm_jobs.pop_front())
	var map: Control = board.map
	if map == null or map.orders == null or not _storm_toggles.has(pid):
		return true
	var fc: Dictionary = FortView.siege_forecast(map.board_state(), String(map.viewing_faction_id), pid, map.orders.orders())
	_storm_odds[_storm_key(pid)] = Forecast.storm_glance(fc)
	_fill_storm_toggle(pid)
	_dirty = true
	return true


## The storm toggle's text size at board zoom `z` (0 the whole map, 1 closest): never under the floor a player reads at.
static func storm_font_px(z: float) -> int:
	return int(round(lerpf(float(UiPalette.TYPE_FLOOR), 21.0, clampf(z, 0.0, 1.0))))


## Each toggle hangs over its fort, clear of the plates placed so far (`taken`, which it joins).
func _place_storm_toggles(taken: Array) -> void:
	var t = board.wv.terrain
	for pid in _storm_toggles:
		var b: Button = _storm_toggles[pid]
		if t.index_of(pid) < 0:
			b.visible = false
			continue
		## it grows with the zoom, from a plate's size at the whole map to a button a thumb could press close up
		var px := storm_font_px(float(board.zoom))
		if int(b.get_meta("px", 0)) != px:
			b.set_meta("px", px)
			b.add_theme_font_size_override("font_size", px)
			b.icon = UiIcons.icon("siege", px + 5)
			b.reset_size()
		var free: Rect2 = board.map.hud.framing_area() if board.map.get("hud") != null and board.map.hud.has_layout() else Rect2(Vector2.ZERO, size)
		if board.map.get("hud") != null and board.map.hud.has_method("piece_rect"):
			var list: Rect2 = board.map.hud.piece_rect("armies")
			if list.has_area() and list.position.x > free.position.x:
				free.end.x = minf(free.end.x, list.position.x)  # it lay over the Armies panel's third row, and a click on it chose that row (players, round 3, Crown t10)
		var wide := float(b.get_meta("wide", b.size.x))  # its width on one line per part (_fill_storm_toggle)
		if b.autowrap_mode != TextServer.AUTOWRAP_OFF and wide <= free.size.x - 8.0:
			_fill_storm_toggle(pid)  # the Chronicle or the list closed: it has the room again
		elif free.has_area() and free.size.x > 200.0 and wide > free.size.x - 8.0:
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # wider than the map left beside the card and the Chronicle: it wraps (players, round 3, 125%)
			b.custom_minimum_size.x = floorf(free.size.x - 8.0)
			b.reset_size()
		var at: Vector2 = board.project(t.centre_of(pid), 14.0)
		var want := Rect2(at - Vector2(b.size.x * 0.5, b.size.y + 46.0), b.size)
		var spot := _clear_spot(want, taken)
		if not spot.has_area():
			spot = least_covered(want, taken)
		if at.x > free.position.x and at.x < free.end.x:  # players, round 1 (t11): it slid under the army's card, its first words gone
			spot.position.x = clampf(spot.position.x, free.position.x + 4.0, maxf(free.position.x + 4.0, free.end.x - spot.size.x - 4.0))
		# a fort under the card or off the board has no banner: it lay over the card's Cancel order (players, round 3, Candlewake t8), and the
		# card has the storm's own tick
		b.visible = at.x > free.position.x and at.x < free.end.x and at.y > free.position.y - 40.0 and at.y < free.end.y + 40.0 if free.has_area() else at.x > -9000.0
		b.position = spot.position.round()
		taken.append(Rect2(b.position, b.size))


## Where a plate covers the least of what is placed, when nowhere near `want` is clear: over or under it, a little to either side. Players,
## round 2 (Candlewake, t8 and t9): the storm's banner lay over the names and armies round the fort for as long as the siege lasted.
static func least_covered(want: Rect2, taken: Array) -> Rect2:
	var best := want
	var least := INF
	for dy in [0.0, -30.0, 30.0, -60.0, -90.0, -120.0, 110.0, 140.0]:
		for dx in [0.0, -60.0, 60.0, -120.0, 120.0, -180.0, 180.0]:
			var r := Rect2(want.position + Vector2(dx, dy), want.size)
			var cost := Vector2(dx, dy).length() * 4.0  # a near spot is worth a little cover: it must still read as its fort's
			for o: Rect2 in taken:
				cost += o.intersection(r).get_area()
			if cost < least:
				least = cost
				best = r
	return best


## UX-4 (design/UX_WAR_TABLE.md §3.4): the numbered marks of the viewer's own queued orders, replacing the dashed plate that was over each
## block of queued recruits and the plate over a queued Fortify's scaffold. One token (OrderToken, the board look) for each placed order,
## from the same list the tray reads (OrderMarks): a march's number sits in the middle of its arrow; a recruit token at the fort the
## unit is made at (the number and "+N units", every recruit made there folded into one); a fortify token with the walls icon; a
## storm or a sally with the siege icon; a ritual at its target; a muster at the province it happens in. Only the viewer's own
## orders ever show (map.orders is the viewing faction's, and a hotseat seat starts empty). A click focuses the place and opens the
## order's card (the same as its tray token), a right-click cancels it.
## Newcomer round 2 (lane b2-endgame): refresh() runs every frame while the armies' stands blend in or out (a zoom near the
## stands' threshold, such as a list's framing zoom), and rebuilt every order token each time, so the token under the pointer was
## freed a frame after it was hovered and could not be clicked. The tokens are rebuilt only when what they show changed.
var _marks_sig := ""


func _build_order_marks() -> void:
	var map: Control = board.map
	var bms: Array = []
	var sig := ""
	if map != null and map.orders != null and map.state != null:
		bms = OrderMarks.board_marks(OrderMarks.marks(map.orders))
		sig = "%d|%s" % [map.orders.get_instance_id(), JSON.stringify(bms)]
	if not sig.is_empty() and sig == _marks_sig and _order_marks.all(func(t): return is_instance_valid(t)):
		_dirty = true
		return
	_marks_sig = sig
	for t in _order_marks:
		if is_instance_valid(t):
			remove_child(t)
			t.queue_free()
	_order_marks.clear()
	if sig.is_empty():
		return
	for bm in bms:
		var t := OrderToken.make(bm, map.orders, OrderToken.Look.BOARD)
		t.pressed.connect(func(i: int):
			# Players, round 1 (Clans, t6 and t7): choosing where to march, a click on a province whose coin was under the pointer opened that
			# order's card, moved the camera and dropped the march. While a march waits for its province, a coin is part of the ground.
			var under: String = board.province_at(board.get_local_mouse_position()) if map.move_armed() and board.is_inside_tree() else ""
			if not under.is_empty() and under != String(map.board_army(map.selected_army_id).location if map.board_army(map.selected_army_id) != null else ""):
				map.select_province(under)
			else:
				map.show_order(i, false))
		t.cancel_requested.connect(func(i: int): map.cancel_order(i))
		add_child(t)
		_order_marks.append(t)
	_dirty = true


func _on_table_layout() -> void:
	_dirty = true


## The order tokens on the board now (each has its `mark`).
func order_marks() -> Array:
	return _order_marks.duplicate()


## Places the order tokens: a march's number on its arrow, every other token beside its province's stage, each in the first free spot
## (clear of every province plate, every army plate and every token placed before it), nearest its anchor first. `taken` starts with
## the army plates' rects. The plates are placed before this runs, so no token ever sits on a plate's label.
func _place_order_marks(taken: Array) -> void:
	var vp: Vector2 = size
	for pl in _plates.values():
		var root: Control = pl["root"]
		if root.visible:
			taken.append(Rect2(root.position, root.size).grow(2.0))
	var hud := OrderSpots.hud_rects(board.map, global_position)  # the Table's pieces (the card, the guide, the plaques, the tray) draw over the board
	taken.append_array(hud)
	var bounds := Rect2(Vector2(2.0, 2.0), vp - Vector2(4.0, 4.0))
	var t = board.wv.terrain
	for tok in _order_marks:
		var token := tok as OrderToken
		if _playing:
			token.visible = false
			continue
		## the whole token in a free spot; else just its number (still readable, and small enough to fit); else the spot that overlaps least
		token.set_tight(false)
		token.size = token.get_combined_minimum_size()
		var rect := OrderSpots.free_spot(_mark_spots(token.mark, token.size, t), taken, bounds, true)
		if rect.size.x <= 0.0:
			token.set_tight(true)
			token.size = token.get_combined_minimum_size()
			rect = OrderSpots.free_spot(_mark_spots(token.mark, token.size, t), taken, bounds, false, hud)
		token.visible = rect.size.x > 0.0
		if not token.visible:
			continue
		token.position = rect.position.round()
		taken.append(rect.grow(2.0))


## The rects, best first, a token of `sz` for `mark` may take: along the arrow for a march (the middle first), else round the stage of
## its province (the ghost block's anchor first for a recruit). Empty when the mark has nowhere on screen.
func _mark_spots(m: Dictionary, sz: Vector2, t) -> Array:
	var out := []
	if String(m["class"]) == "march":
		return OrderSpots.path_spots(move_points(String(m.army), String(m.to), String(m.via)), sz)
	var pid := String(m.place)
	var i: int = t.index_of(pid)
	if i < 0:
		return out
	var c: Vector2 = t.centres[i]
	var r: float = t.stage_r[i]
	var base: Vector2 = board.project(c, 4.0)
	if base.x < -9999:
		return out
	if String(m["class"]) == "recruit":
		for g in board.armies.ghost_list():
			if String(g["province"]) == pid:
				var gp: Vector2 = board.project3(g["anchor"])
				if gp.x > -9999:
					out.append(Rect2(gp - Vector2(sz.x * 0.5, sz.y), sz))  # over the first ghost, as its plate stood
				break
	var rx: float = absf(board.project(c + Vector2(r, 0), 4.0).x - base.x)
	var ry: float = maxf(absf(board.project(c + Vector2(0, -r), 4.0).y - base.y), rx * 0.45)
	out.append_array(OrderSpots.ring_spots(base, rx, ry, sz))
	return out


func _unit_name(st: GameState, faction_id: String, type_id: String) -> String:
	var f := st.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, type_id) if f != null else null
	return ut.name if ut != null else "recruits"


## UX-2 (design/UX_WAR_TABLE.md 2.1, the label diet): a province plate shows what changes or warns, always, and what is static on
## hover, keyboard focus or selection.
##   always:  the name, the owner's emblem, a capital's crown, a Sworn Vassals pennant, an heir countdown, and the cut-off,
##            besieged, breached and under-construction marks
##   on hover, focus or select (the "Detail" box): gold, garrison and walls (an icon and a number each), and the enchantments
## The plate itself carries the province's tooltip (its level of sight in words, why, and the province's own) and its codex
## link (right-click, or F1 while it has the keyboard focus): they were the sight line's (SightLabel), which is gone. A lens
## that wants a part always on (UX-7: Income gold, Magic enchantments) calls set_always(part, true).
func _build_province_plates() -> void:
	for p in _plates.values():
		(p["root"] as Node).queue_free()
		if p.get("lens") != null:
			(p["lens"] as Node).queue_free()  # UX-7: the lens value is the overlay's child, beside its plate
	_plates.clear()
	if _focus_tip != null:
		_focus_tip.visible = false
	_plate_hover = ""
	_plate_focus = ""
	_detail_sig = ""
	var map: Control = board.map
	var st: GameState = map.state
	var ms := marks_state()
	var seats: Array = map.seat_order()
	for p in st.provinces:
		if board.wv.terrain.index_of(p.id) < 0:
			continue
		var pid: String = p.id
		var root := _Plate.new()
		root.name = "Plate_%s" % p.id
		root.overlay = self
		root.province_id = pid
		root.mouse_filter = Control.MOUSE_FILTER_PASS ## the plate carries the tooltip and the codex link; the wheel and drags go on to the board
		root.focus_mode = Control.FOCUS_ALL ## Tab reaches a plate: its detail opens and its tooltip shows (the focus tip)
		for side in ["left", "right", "top", "bottom"]:
			root.set("focus_neighbor_" + side, NodePath(".")) ## the arrow keys keep panning the board, not hopping between plates
		root.tooltip_text = " " ## the real text comes from _Plate._get_tooltip (plate_tooltip)
		root.add_theme_constant_override("separation", -2)
		root.alignment = BoxContainer.ALIGNMENT_CENTER
		root.mouse_entered.connect(func(): _plate_hover = pid)
		root.mouse_exited.connect(func():
			if _plate_hover == pid:
				_plate_hover = "")
		root.focus_entered.connect(func(): _on_plate_focus(pid, true))
		root.focus_exited.connect(func(): _on_plate_focus(pid, false))
		root.gui_input.connect(_on_plate_input.bind(pid, root))
		add_child(root)
		var row := HBoxContainer.new()
		row.name = "Row"
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 3)
		root.add_child(row)
		var glyph: Control = null
		if p.is_capital or (p.has_fort and not st.sieges): ## M3c S-4: with sieges the fort chip replaces the tower
			glyph = _Glyph.new()
			glyph.kind = "crown" if p.is_capital else "tower"
			glyph.custom_minimum_size = Vector2(20, 16)
			glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
			glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(glyph)
		## the owner's emblem (its colour and its shape, so it never rests on colour alone): the seat's, or the slate shield of nobody
		var seat: int = UiPalette.seat_index(st, p.owner, seats)
		var dot := SeatEmblem.new(seat, SeatEmblem.Look.TOKEN, 14.0)
		dot.name = "OwnerDot"
		row.add_child(dot)
		var name_label := Label.new()
		name_label.name = "NameLabel"
		name_label.text = p.name
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.add_theme_font_size_override("font_size", 16 if p.is_capital else 15)
		name_label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
		name_label.add_theme_color_override("font_outline_color", UiPalette.KEYLINE_INK)
		name_label.add_theme_constant_override("outline_size", 5)
		var plaque := StyleBoxFlat.new()
		plaque.bg_color = Color(UiPalette.KEYLINE_INK, 0.55)
		plaque.set_corner_radius_all(6)
		plaque.content_margin_left = 6
		plaque.content_margin_right = 6
		plaque.content_margin_bottom = 1
		name_label.add_theme_stylebox_override("normal", plaque)
		row.add_child(name_label)
		var pl := {"root": root, "name": name_label, "dot": dot, "glyph": glyph, "pennant": null, "badge": null, "sprout": null, "chip": null, "cut": null,
			"marks": null, "detail": null, "parts": {}, "garrison": null}
		_plates[p.id] = pl
		## the marks that warn, always: cut off (a siege mark and the arrow to the besieger's colour), and the fort chip while it
		## is besieged, breached or being built (its level, its walls and its chevrons; a quiet fort's walls are on hover). During a
		## playback they are the turn's start's (marks_state), so the ending is not given away before it plays
		if ms.sieges and SiegeRules.is_cut_off(ms, p.id):
			var mark := _CutMark.new()
			mark.name = "CutMark"
			mark.colour = UiPalette.owner_color(ms, SiegeRules.besieging_faction(ms, p.id), seats)
			mark.custom_minimum_size = Vector2(26, 14)
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mark.mouse_filter = Control.MOUSE_FILTER_PASS
			mark.tooltip_text = TooltipText.plain("Cut off", "%s is besieged and cut off: its %d gold a turn goes to the %s (the arrow, in their colour), and nobody can recruit there until the siege is lifted." % [
				p.name, p.income, FortView.besieger_name(ms, p.id)])
			CodexLink.attach(mark, "cut_off", map.request_codex)
			_marks_row(pl).add_child(mark)
			pl["cut"] = mark
		var chip: FortChip = FortChip.make(ms, p.id, seats, map.request_codex)
		if chip != null and FortView.state_of(ms, p.id) in ["besieged", "breached", "building"]:
			chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_marks_row(pl).add_child(chip)
			pl["chip"] = chip
		elif chip != null:
			chip.free() ## a quiet fort's level is its model's, and its walls are the detail's: no chip until it warns
		## 12-22 (province defense): the levy's level, always shown; a raise the viewer queued shows as "2 > 3"
		var raised := 1 if ms == st and map.orders != null and map.orders.defend_index(p.id) >= 0 else 0
		var levy: DefenseChip = DefenseChip.make(ms, p.id, map.viewing_faction_id, raised, map.request_codex)
		if levy != null:
			_marks_row(pl).add_child(levy)
			pl["defense"] = levy
		## 12-22 (NeutralRules): how strong the neutral holder is (1-4 pips) and whether the province is a Noonmark (the gilt sun),
		## always shown, so a march is weighed before it is ordered; the hover is the province card's one line
		if NeutralRules.in_play(ms) and (NeutralRules.tier(ms, p) > 0 or NeutralRules.has_site(p)):
			var hold := _HoldMark.new()
			hold.name = "HoldMark"
			hold.tier = NeutralRules.tier(ms, p)
			hold.prize = NeutralRules.has_site(p)
			hold.custom_minimum_size = Vector2((17 if hold.prize else 0) + hold.tier * 10 + 2, 15)
			hold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hold.mouse_filter = Control.MOUSE_FILTER_PASS
			hold.tooltip_text = TooltipText.plain(NeutralRules.garrison_name(p) if hold.tier > 0 else RulerRules._cap(String(NeutralRules.pays(ms, p).get("name", ""))), NeutralRules.line(ms, p, true))
			CodexLink.attach(hold, NeutralRules.PRIZE_CODEX if hold.prize else NeutralRules.CODEX, map.request_codex)
			_marks_row(pl).add_child(hold)
			pl["hold"] = hold
		## 12-23 (RiteRules): a Noonmark a ruler can ascend at (a sun on the horizon), and over a running rite the turns left
		if RiteRules.is_site(ms, p.id):
			var rite := _RiteMark.new()
			rite.name = "RiteMark"
			var c := {}
			for fid in RiteRules.running(ms):
				if String(RiteRules.rite_of(ms, fid).province) == p.id:
					c = RiteRules.countdown(ms, map.viewing_faction_id, fid)
			rite.left = int(c.get("left", 0))
			rite.mine = bool(c.get("mine", false))
			rite.custom_minimum_size = Vector2(46, 26) if rite.left > 0 else Vector2(20, 15)
			rite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rite.mouse_filter = Control.MOUSE_FILTER_PASS
			rite.tooltip_text = TooltipText.plain("Noonmark" if c.is_empty() else String(c.title), RiteRules.rule_text(ms) if c.is_empty() else String(c.text))
			CodexLink.attach(rite, RiteRules.CODEX, map.request_codex)
			_marks_row(pl).add_child(rite)
			pl["rite"] = rite
		var dead: DeadChip = DeadChip.make(ms, p.id, map.viewing_faction_id, map.request_codex) ## 12-22: the dead that lie here, always shown
		if dead != null:
			_marks_row(pl).add_child(dead)
			pl["dead"] = dead
		if ms == st and map.dead_news.has(p.id): ## what rose or was buried last turn, once its playback is over
			_marks_row(pl).add_child(DeadChip.make_news(map.dead_news[p.id], map.request_codex))
		## the detail: icon and number for the gold, the garrison and the walls, then the enchantments
		var detail := VBoxContainer.new()
		detail.name = "Detail"
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.add_theme_constant_override("separation", -1)
		detail.alignment = BoxContainer.ALIGNMENT_CENTER
		root.add_child(detail)
		pl["detail"] = detail
		var stats := PanelContainer.new()
		stats.name = "Stats"
		stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(UiPalette.KEYLINE_INK, 0.7)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 1
		sb.content_margin_bottom = 1
		stats.add_theme_stylebox_override("panel", sb)
		detail.add_child(stats)
		var stat_row := HBoxContainer.new()
		stat_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stat_row.add_theme_constant_override("separation", 8)
		stats.add_child(stat_row)
		var income := Breakdown.province_income(st, p.id)
		var gold := _stat("gold", "gold", UiPalette.GILT, "%d" % int(income.total), TooltipText.from_breakdown(income),
			TooltipText.codex_for("province_income", income), map)
		gold.get_child(1).name = "IncomeLabel"
		gold.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				if not (board.map.has_method("click_swallowed") and board.map.click_swallowed(gold.get_global_transform() * (e as InputEventMouseButton).position)):
					board.stop_glide()
					board.map.select_province(pid)  ## newcomer round 2: not where a card just closed
				gold.accept_event())
		stat_row.add_child(gold)
		pl["parts"]["gold"] = gold
		var gar := _stat("garrison", "garrison", UiPalette.TEXT_PRIMARY, "", "", "defended", map)
		stat_row.add_child(gar)
		pl["parts"]["garrison"] = gar
		pl["garrison"] = gar
		if st.sieges and p.fort_level > 0:
			var walls := _stat("walls", "walls", UiPalette.TEXT_SECONDARY, "%d/%d" % [p.walls, SiegeRules.walls_max(p.fort_level)], FortChip.tooltip_for(st, p.id),
				FortChip.codex_for(st, p.id), map)
			if p.walls <= 0:
				(walls.get_child(1) as Label).add_theme_color_override("font_color", UiPalette.NEGATIVE.lightened(0.2))
			stat_row.add_child(walls)
			pl["parts"]["walls"] = walls
		stats.visible = stat_row.get_child_count() > 0
		## M5-8: the enchantment badges (wards, curses, Far Sight), the same as on the 2D map's plate
		var ench := EnchantmentBadges.make(st, p.id, map.viewing_faction_id, map.request_codex)
		if ench != null:
			ench.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			detail.add_child(ench)
			pl["parts"]["enchantments"] = ench
	_apply_lens_chips()
	update_sight()
	if _playing and board.shown != null:
		show_plate_owners(board.shown)  # newcomer round 2: rebuilt mid-playback, the plates still follow the playback


## One stat of the detail: a 16 px icon (tinted by `colour`, as UiIcons are masks) and its number, with a hover and a codex link.
func _stat(part: String, icon: String, colour: Color, text: String, tip: String, codex: String, map: Control) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.name = "Stat_%s" % part
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var tr := TextureRect.new()
	tr.name = "Icon"
	tr.texture = UiIcons.icon(icon, UiIcons.SIZE_SMALL)
	tr.modulate = colour
	tr.custom_minimum_size = Vector2(UiIcons.SIZE_SMALL, UiIcons.SIZE_SMALL)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tr)
	var lb := Label.new()
	lb.name = "Number"
	lb.text = text
	lb.add_theme_font_override("font", UiFonts.number())
	lb.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	lb.add_theme_color_override("font_color", colour)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lb)
	box.tooltip_text = tip
	CodexLink.attach(box, codex, map.request_codex)
	return box


## The row of marks that warn, under the name; made when the first mark comes.
## 12-22 (province defense): the viewer queued or cancelled a raise: each plate's shield follows (MapScreen._update_defense_chips).
func set_defense_raised(state: GameState, orders) -> void:
	for pid in _plates:
		var chip = _plates[pid].get("defense")
		if chip != null and is_instance_valid(chip):
			(chip as DefenseChip).set_raised(state, 1 if orders.defend_index(pid) >= 0 else 0)


func _marks_row(pl: Dictionary) -> HBoxContainer:
	var marks: HBoxContainer = pl.get("marks")
	if marks == null:
		marks = HBoxContainer.new()
		marks.name = "Marks"
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.alignment = BoxContainer.ALIGNMENT_CENTER
		marks.add_theme_constant_override("separation", 3)
		(pl["root"] as Node).add_child(marks)
		(pl["root"] as Node).move_child(marks, 1) ## right under the name
		pl["marks"] = marks
	return marks


# ------------------------------------------------------------------ the plate's hover, focus and tooltip

## The plate that is a province's: a column of labels that carries the province's tooltip and codex link itself (so every plate
## says its sight and its facts on hover, and by keyboard focus in the focus tip), and draws a ring while it has the focus.
## An army's plate: while a march waits for its province its hover is the short one (Board3D.march_tip), else its own.
class _ArmyPlate extends PanelContainer:
	var overlay: Control = null
	var province_id := ""

	func _get_tooltip(_at_position: Vector2) -> String:
		if overlay == null or overlay.board == null or not overlay.board.has_method("march_tip") or String(overlay.board.march_tip(province_id)).is_empty():
			return tooltip_text
		return "%s\nA click here picks this army; click the land beside it to march there." % tooltip_text.split("\n\n")[0]


class _Plate extends VBoxContainer:
	var overlay: Control = null ## the BoardOverlay
	var province_id := ""

	func _get_tooltip(_at_position: Vector2) -> String:
		return overlay.plate_tooltip(province_id) if overlay != null else ""

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
			queue_redraw()

	func _draw() -> void:
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size).grow(3.0), UiPalette.SELECTION, false, 2.0)


## What the plate of `pid` says on hover: the province's own tooltip (with the sight level in words and why, from Vision.words and
## FogView.province_text) and the codex link: the level's own entry when the province is not in clear sight (what the sight line's
## was), else Province's.
func plate_tooltip(pid: String) -> String:
	var lens_tip := lens_tooltip(pid)
	var own := province_tooltip(pid, plate_codex(pid))
	return own if lens_tip.is_empty() else "%s\n\n%s" % [lens_tip, own]


# ------------------------------------------------------------------ the lens on the plates (UX-7)

## Shows lens `result` (MapLens.build's: {"id", "entries", "legend"}) on every plate, or none with {}. `open` opens a codex key (a
## right-click or F1 on a chip). The plates keep it when they are rebuilt for a new state.
func set_lens(result: Dictionary, open: Callable = Callable()) -> void:
	_lens = result
	if open.is_valid():
		_lens_open = open
	_apply_lens_chips()
	set_always("enchantments", String(_lens.get("id", "")) == "magic")
	_dirty = true
	queue_redraw()


func clear_lens() -> void:
	set_lens({})


## The lens the plates show ("" none).
func lens_id() -> String:
	return String(_lens.get("id", ""))


## The chip of `pid`'s plate (null with no lens on).
func lens_chip(pid: String) -> LensChip:
	if not _plates.has(pid):
		return null
	return _plates[pid].get("lens") as LensChip


## The lens's hover for `pid`: its value with its breakdown ("" with no lens on).
func lens_tooltip(pid: String) -> String:
	var e: Dictionary = (_lens.get("entries", {}) as Dictionary).get(pid, {})
	return String(e.get("tooltip", ""))


func _apply_lens_chips() -> void:
	var entries: Dictionary = _lens.get("entries", {})
	var id := String(_lens.get("id", ""))
	for pid in _plates.keys():
		var pl: Dictionary = _plates[pid]
		var chip: LensChip = pl.get("lens")
		var e: Dictionary = entries.get(pid, {})
		if e.is_empty():
			if chip != null:
				remove_child(chip)
				chip.queue_free()
				pl["lens"] = null
			continue
		if chip == null:
			## the chip is the overlay's own child, placed beside its plate each frame (_place_lens_chips), so it never grows the plate
			## into its neighbours' and finds a spot clear of the army plates, as the order tokens do
			chip = LensChip.new()
			chip.name = "LensValue_%s" % String(pid)
			chip.visible = false
			chip.gui_input.connect(_on_chip_input.bind(String(pid), chip))
			add_child(chip)
			pl["lens"] = chip
		chip.set_entry(id, e, _lens_open)
		chip.reset_size()
	_dirty = true


## UX-7: each lens value in the first spot free of every army plate, every other plate and every value placed before it: under its plate,
## right of its name, left of it, above it (else under it all the same). `taken` holds the army plates' rects; the values placed are
## added to it, so the order tokens placed after go round them too.
func _place_lens_chips(taken: Array) -> void:
	var roots := {}
	for pid in _plates.keys():
		var root: Control = _plates[pid]["root"]
		if root.visible:
			roots[pid] = Rect2(root.position, root.size)
	for pid in _plates.keys():
		var pl: Dictionary = _plates[pid]
		var chip: Control = pl.get("lens")
		if chip == null:
			continue
		chip.visible = roots.has(pid) and not _playing
		if not chip.visible:
			continue
		var own: Rect2 = roots[pid]
		var sz := chip.get_combined_minimum_size()
		chip.size = sz
		var row: Control = (pl["root"] as Control).get_child(0)
		var name_mid := own.position.y + row.position.y + row.size.y * 0.5
		var name_w := row.size.x
		var spots := [
			Rect2(Vector2(own.get_center().x - sz.x * 0.5, own.end.y - 1.0), sz),
			Rect2(Vector2(own.get_center().x + name_w * 0.5 + 3.0, name_mid - sz.y * 0.5), sz),
			Rect2(Vector2(own.get_center().x - name_w * 0.5 - 3.0 - sz.x, name_mid - sz.y * 0.5), sz),
			Rect2(Vector2(own.get_center().x - sz.x * 0.5, own.position.y - sz.y + 1.0), sz),
		]
		var pick: Rect2 = spots[0]
		for spot: Rect2 in spots:
			var clear := true
			for r: Rect2 in taken:
				if r.grow(1.0).intersects(spot):
					clear = false
					break
			if clear:
				for other in roots:
					if other != pid and (roots[other] as Rect2).intersects(spot):
						clear = false
						break
			if clear:
				pick = spot
				break
		chip.position = pick.position.round()
		taken.append(pick)


## A click on a chip selects its province, as a click on the land under it does (a right-click is its codex link's).
func _on_chip_input(event: InputEvent, pid: String, chip: Control) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and board != null and board.map != null:
		chip.accept_event()
		board.stop_glide()
		board.map.select_province(pid)


## The Sight lens's target on each province your Far Sight sees (MapLens: "far_sight").
func _draw_lens_marks() -> void:
	if String(_lens.get("id", "")) != "sight" or _playing:
		return
	var t = board.wv.terrain
	var entries: Dictionary = _lens.get("entries", {})
	for pid in entries:
		if not bool((entries[pid] as Dictionary).get("far_sight", false)):
			continue
		var i: int = t.index_of(String(pid))
		if i < 0:
			continue
		var at: Vector2 = board.project(t.centres[i], 6.0)
		if at.x < -9999:
			continue
		var gilt := Color("#FFD27A")
		for k in [[16.0, 3.5, UiPalette.KEYLINE_INK], [16.0, 2.0, gilt], [8.0, 3.0, UiPalette.KEYLINE_INK], [8.0, 1.6, gilt]]:
			draw_arc(at, float(k[0]), 0.0, TAU, 40, k[2], float(k[1]), true)
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(at + d * 11.0, at + d * 22.0, UiPalette.KEYLINE_INK, 3.5, true)
			draw_line(at + d * 11.0, at + d * 22.0, gilt, 1.8, true)


## The codex key the plate links: the sight level's (vision_*, last_seen) for a glimpsed, out-of-sight or never-seen province, else
## Province's.
func plate_codex(pid: String) -> String:
	var level := String(board.vision_levels.get(pid, "")) if board != null else ""
	if level.is_empty() or level == FogRules.CLEAR:
		return TooltipText.codex_for("province")
	return String(FogView.LEVEL_CODEX.get(level, "sight"))


## A plate got or lost the keyboard focus: its detail opens, and the focus tip (a keyboard player's tooltip) follows.
func _on_plate_focus(pid: String, on: bool) -> void:
	if on:
		_plate_focus = pid
	elif _plate_focus == pid:
		_plate_focus = ""
	_poll_detail()
	_update_focus_tip()


## A plate's input: a right-click or F1 (with the focus on it) opens its codex entry; Enter or Space (with the focus) selects its
## province; a left click selects it too, as a click on the land under it does, and gives the keyboard focus back.
func _on_plate_input(event: InputEvent, pid: String, plate: Control) -> void:
	if board == null or board.map == null:
		return
	if CodexLink.is_open_click(event) or (CodexLink.is_open_key(event) and _plate_focus == pid):
		var key := String(plate.get_meta(CodexLink.META, ""))
		if not key.is_empty():
			plate.accept_event()
			board.map.request_codex(key)
		return
	if event.is_action_pressed("ui_accept") and _plate_focus == pid and not _playing:
		plate.accept_event()
		board.map.select_province(pid)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		plate.release_focus.call_deferred() ## a click is the mouse's: the keyboard focus (and its tip) stays out of it


## Part `part` ("gold", "garrison", "walls" or "enchantments") on every plate, or not (UX-7's lenses: Income shows the gold,
## Magic the enchantments). "all" is every part. The plate's own hover, focus and selection still show them all.
func set_always(part: String, on: bool) -> void:
	if on:
		_always[part] = true
	else:
		_always.erase(part)
	_detail_sig = ""
	_poll_detail()


## Whether `part` of `pid`'s plate is drawn now: always for a lens that wants it, else while the province is under the mouse, its
## plate is, it has the keyboard focus, or it is the selected province.
func shows_part(pid: String, part: String) -> bool:
	if _always.has("all") or _always.has(part):
		return true
	return plate_active(pid)


## True while a plate is hovered (its province under the mouse, or its plate), focused or selected: the plate of a province
## the player is looking at shows its detail.
func plate_active(pid: String) -> bool:
	if board == null or board.map == null:
		return false
	return pid == board.hover_id or pid == _plate_hover or pid == _plate_focus or pid == String(board.map.selected_province_id)


## Looks at what makes a plate show its detail (the province under the mouse, its plate, the focus, the selection) and shows or
## hides it when that changed. Called every frame (a few string compares), and when the focus or a lens changes.
func _poll_detail() -> void:
	if board == null or board.map == null or _plates.is_empty():
		return
	var sig := "%s|%s|%s|%s|%s" % [board.hover_id, _plate_hover, _plate_focus, board.map.selected_province_id, _always.keys()]
	if sig == _detail_sig:
		return
	_detail_sig = sig
	for id in _plates.keys():
		var pl: Dictionary = _plates[id]
		var any := false
		var parts: Dictionary = pl["parts"]
		for part in parts.keys():
			var on := shows_part(String(id), String(part))
			(parts[part] as Control).visible = on
			any = any or on
		var detail: Control = pl["detail"]
		detail.visible = any
		var stats: Control = detail.get_node_or_null("Stats")
		if stats != null:
			stats.visible = (parts.has("gold") and (parts["gold"] as Control).visible) or (parts.has("garrison") and (parts["garrison"] as Control).visible) \
				or (parts.has("walls") and (parts["walls"] as Control).visible)
		(pl["root"] as Control).reset_size()
	_dirty = true


## The focus tip: the focused plate's tooltip drawn on the board, because a keyboard player has no hover. One panel under the plate.
func _update_focus_tip() -> void:
	if _plate_focus.is_empty() or not _plates.has(_plate_focus):
		if _focus_tip != null:
			_focus_tip.visible = false
		return
	if _focus_tip == null:
		_focus_tip = PanelContainer.new()
		_focus_tip.name = "FocusTip"
		_focus_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(UiPalette.PANEL_BG, 0.96)
		sb.border_color = UiPalette.SELECTION
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(8)
		_focus_tip.add_theme_stylebox_override("panel", sb)
		_focus_label = Label.new()
		_focus_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_focus_label.custom_minimum_size = Vector2(380, 0)
		_focus_label.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
		_focus_label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
		_focus_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_focus_tip.add_child(_focus_label)
		_focus_tip.z_index = 1  ## newcomer round 16 (t07): the armies' plates and "+N" chips drew over its words
		add_child(_focus_tip)
	_focus_label.text = focus_text(_plate_focus)
	_focus_tip.visible = true
	_focus_tip.reset_size()
	move_child(_focus_tip, get_child_count() - 1)
	_dirty = true


## The focus tip's words: the plate's tooltip without its last paragraph (how the board draws the province, which is in the hover and the
## Lenses), and without the hover's own line breaks, since the tip wraps its lines itself. Newcomer round 16: it was half the screen tall.
func focus_text(pid: String) -> String:
	var out := []
	for part in without_marks(plate_tooltip(pid)).split("\n\n"):
		out.append(part if part.contains("\n  ") else part.replace("\n", " "))  ## a breakdown's rows keep their lines
	return "\n\n".join(out)


## A province's tooltip without its paragraph on how the board draws it.
static func without_marks(text: String) -> String:
	return "\n\n".join(Array(text.split("\n\n")).filter(func(part): return not String(part).begins_with("On the board: ")))


## The focus tip beside its plate, kept inside the part of the board nothing covers (the plate moves with the camera).
func _place_focus_tip() -> void:
	if _focus_tip == null or not _focus_tip.visible or not _plates.has(_plate_focus):
		return
	var root: Control = _plates[_plate_focus]["root"]
	if _focus_tip.size.x <= 1.0:
		_focus_tip.reset_size()
	var free: Rect2 = board.framing_area() if board != null else Rect2()
	_focus_tip.position = tip_spot(Rect2(root.position, root.size), _focus_tip.size, free if free.has_area() else Rect2(Vector2.ZERO, size)).round()


## Where a tip of `tip` size goes for a plate at `plate`, inside `free`: below it, above it, right of it, left of it, the first that fits;
## else below, pushed inside. Newcomer round 16 (t07): with no room below it went above and lay under the toolbar.
static func tip_spot(plate: Rect2, tip: Vector2, free: Rect2) -> Vector2:
	var area := free.grow(-8.0)
	var lo := area.position
	var hi := Vector2(maxf(lo.x, area.end.x - tip.x), maxf(lo.y, area.end.y - tip.y))
	var mid := plate.get_center() - tip * 0.5
	var spots := [Vector2(clampf(mid.x, lo.x, hi.x), plate.end.y + 6.0), Vector2(clampf(mid.x, lo.x, hi.x), plate.position.y - tip.y - 6.0),
		Vector2(plate.end.x + 6.0, clampf(mid.y, lo.y, hi.y)), Vector2(plate.position.x - tip.x - 6.0, clampf(mid.y, lo.y, hi.y))]
	for at in spots:
		if area.encloses(Rect2(at, tip)):
			return at
	return (spots[0] as Vector2).clamp(lo, hi)


## The garrison of `pid` as the viewer may state it: FogView.garrison_of (the fighters who defend it, commanders and a ruler
## included, so a lone commander never reads as an empty "0"), from the state the board shows, which in a fog game is the viewer's
## view: exact in clear sight, the "≈" estimate glimpsed, "?" out of sight, never what is really there.
func garrison_of(st: GameState, pid: String, level: String) -> Dictionary:
	return FogView.garrison_of(st, pid, level)


## The words of the garrison stat's hover: how many fighters stand there, how sure the viewer is, what a march meets.
func garrison_tooltip(st: GameState, pid: String, g: Dictionary) -> String:
	var p := st.find_province(pid)
	var where: String = p.name if p != null else "the province"
	if not bool(g.known):
		return TooltipText.plain("Garrison: not known", FogView.garrison_words(where, g))
	return TooltipText.plain("Garrison: %s" % String(g.text), FogView.garrison_words(where, g))


## The plates follow the ground's sight (Board3D._sync_vision): the garrison stat's number and words are the viewer's, level by level.
## Nothing is printed under a plate any more: the ground's four looks tell the levels apart, and the plate's hover names them.
func update_sight() -> void:
	if board == null or board.map == null or board.map.state == null:
		return
	var st: GameState = board.map.state
	for id in _plates.keys():
		var pl: Dictionary = _plates[id]
		var level := String(board.vision_levels.get(id, ""))
		var gar: Control = pl.get("garrison")
		if gar != null:
			var g := garrison_of(st, String(id), level)
			(gar.get_node("Number") as Label).text = String(g.text)
			gar.tooltip_text = garrison_tooltip(st, String(id), g)
			CodexLink.attach(gar, "defended", board.map.request_codex)
			pl["garrison_facts"] = g
		(pl["root"] as Control).set_meta(CodexLink.META, plate_codex(String(id)))
		(pl["root"] as Control).reset_size()
	_detail_sig = ""
	_poll_detail()
	_update_focus_tip()
	_dirty = true


## The map's Sworn Vassals pennants and heir countdowns, mirrored onto the plates (their tooltips are
## the regions' own, codex links included).
func _update_province_marks() -> void:
	var map: Control = board.map
	for id in _plates.keys():
		var pl: Dictionary = _plates[id]
		var region = map.regions.get(id)
		if region == null:
			continue
		var want_pennant: bool = region.vassal_marker != null
		if want_pennant and pl["pennant"] == null:
			var pen := _Pennant.new()
			pen.custom_minimum_size = Vector2(22, 24)
			pen.mouse_filter = Control.MOUSE_FILTER_PASS
			(pl["root"].get_child(0) as Control).add_child(pen)
			pl["pennant"] = pen
		if pl["pennant"] != null:
			var pen2: Control = pl["pennant"]
			pen2.visible = want_pennant
			if want_pennant:
				pen2.seat = region.vassal_seat
				pen2.tooltip_text = region.vassal_marker.tooltip_text
				pen2.set_meta(CodexLink.META, CodexLink.key_at(region.vassal_marker))
				if not pen2.has_meta("hooked"):
					pen2.set_meta("hooked", true)
					pen2.gui_input.connect(func(e: InputEvent):
						if CodexLink.is_open_click(e) and pen2.has_meta(CodexLink.META):
							map.request_codex(String(pen2.get_meta(CodexLink.META))))
				pen2.queue_redraw()
		var wm: Control = region.wild_marker if "wild_marker" in region else null
		if wm != null and pl.get("sprout") == null:
			var sp := _Sprout.new()
			sp.custom_minimum_size = Vector2(20, 22)
			sp.mouse_filter = Control.MOUSE_FILTER_PASS
			(pl["root"].get_child(0) as Control).add_child(sp)
			sp.gui_input.connect(func(e: InputEvent):
				if CodexLink.is_open_click(e) and sp.has_meta(CodexLink.META):
					map.request_codex(String(sp.get_meta(CodexLink.META))))
			pl["sprout"] = sp
		if pl.get("sprout") != null:
			var sp2: Control = pl["sprout"]
			sp2.visible = wm != null
			if wm != null:
				sp2.tooltip_text = wm.tooltip_text
				sp2.set_meta(CodexLink.META, CodexLink.key_at(wm))
		var cb: Label = region.countdown_badge
		## newcomer round 5 (turn 23: "re-forms in 4 turns" on the capital while the playback was still on Movement, before the storm that
		## killed the ruler): during a playback the countdown is the turn's start's, and shows (or changes) when the playback ends
		var play_text := ""
		if _playing and board.shown != null:
			for f in board.shown.factions:
				if f.capital == id:
					play_text = RulerRules.countdown_text(board.shown, f.id)
			if play_text.is_empty():
				cb = null
		if cb != null and pl["badge"] == null:
			var b := Label.new()
			b.name = "CountdownBadge"
			b.add_theme_font_size_override("font_size", 12)
			b.add_theme_color_override("font_color", UiPalette.GILT)
			var style := StyleBoxFlat.new()
			style.bg_color = Color(UiPalette.PANEL_BG, 0.92)
			style.border_color = UiPalette.GILT
			style.set_border_width_all(1)
			style.set_corner_radius_all(6)
			style.content_margin_left = 5
			style.content_margin_right = 5
			b.add_theme_stylebox_override("normal", style)
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_marks_row(pl).add_child(b) ## UX-2: the heir countdown is one of the marks that are always on
			pl["badge"] = b
		if pl["badge"] != null:
			var b2: Label = pl["badge"]
			b2.visible = cb != null
			if cb != null:
				b2.text = cb.text if play_text.is_empty() else play_text
				b2.tooltip_text = cb.tooltip_text
				b2.set_meta(CodexLink.META, CodexLink.key_at(cb))
		_update_wait_badge(pl, String(id))


## Playtest note 9 (12-22): a fort the viewer has just taken wears "Recruits from turn N" on its plate, always on, until it takes
## recruits (SiegeRules.recruit_wait: the rules' own wait, with their sentence on hover). Only on the viewer's own forts.
func _update_wait_badge(pl: Dictionary, pid: String) -> void:
	var map: Control = board.map
	var st: GameState = map.state
	var wait: Dictionary = SiegeRules.recruit_wait(st, String(map.viewing_faction_id), pid) if st != null and not _playing else {"turns": 0}
	var b: Label = pl.get("wait")
	if int(wait.turns) <= 0:
		if b != null:
			b.visible = false
		return
	if b == null:
		b = Label.new()
		b.name = "RecruitWait"
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(UiPalette.PANEL_BG, 0.92)
		style.border_color = UiPalette.TEXT_SECONDARY
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		style.content_margin_left = 5
		style.content_margin_right = 5
		b.add_theme_stylebox_override("normal", style)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_marks_row(pl).add_child(b)
		pl["wait"] = b
	b.visible = true
	b.text = ProvinceCard.recruit_wait_words(wait)
	b.tooltip_text = TooltipText.plain("No recruits here yet", String(wait.text))


## The words of province `pid`'s recruit-wait mark ("" when it shows none): tests.
func wait_badge_text(pid: String) -> String:
	var pl: Dictionary = _plates.get(pid, {})
	var b: Label = pl.get("wait")
	return b.text if b != null and b.visible else ""


func _build_army_plates() -> void:
	for p in _army_plates.values():
		remove_child(p)
		(p as Node).queue_free()
	_army_plates.clear()
	_army_group.clear()
	for tag in _army_tags.values():
		remove_child(tag)
		(tag as Node).queue_free()
	_army_tags.clear()
	for c in _stack_chips.values():
		remove_child(c)
		(c as Node).queue_free()
	_stack_chips.clear()
	var map: Control = board.map
	var st: GameState = map.board_state() if map.has_method("board_state") else map.state  # note 10: the armies as the queued musters leave them
	var seats: Array = map.seat_order()
	for a in st.armies:
		var seat: int = UiPalette.seat_index(st, a.owner, seats)
		var col: Color = UiPalette.seat_color(seat)
		var selected: bool = a.id == map.selected_army_id
		var pc := _ArmyPlate.new()
		pc.overlay = self
		pc.province_id = a.location
		pc.name = "ArmyPlate_%s" % a.id.validate_node_name()
		var sb := StyleBoxFlat.new()
		var own: bool = is_own(a)
		## Playtest note 1 (12-22): your own armies' plates are filled with your colour, so they stand out from the dark province plates
		## and the rivals' at a glance; the size and the words are the same, so no plate moves for it.
		sb.bg_color = Color(UiPalette.PANEL_BG.lerp(col, OWN_FILL), 0.96) if own else Color(UiPalette.PANEL_BG, 0.9)
		sb.border_color = UiPalette.SELECTION if selected else col
		sb.set_border_width_all(3 if selected else 2)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 4
		sb.content_margin_right = 6
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		if a.ruler != null:
			## the ruler's second, gilt ring (STYLE_BIBLE.md 2.4)
			sb.shadow_color = UiPalette.GILT
			sb.shadow_size = 3
		pc.add_theme_stylebox_override("panel", sb)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 3)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(hb)
		var em := SeatEmblem.new(seat, SeatEmblem.Look.TOKEN, 15.0)
		em.mouse_filter = Control.MOUSE_FILTER_IGNORE
		em.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(em)
		## The ruler's face on its army's plate (owner-approved polish, 12-10): yours always, a rival's only while it is seen (RulerFace)
		var face: Control = RulerFace.make(st, map.viewing_faction_id, a, 22.0)
		if face != null:
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE  ## the plate's own hover leads with the face's line
			face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hb.add_child(face)
		var lb := Label.new()
		lb.text = plate_text(st, a)
		lb.add_theme_font_size_override("font_size", 15)
		lb.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(lb)
		if Vision.is_memory(a):
			pc.modulate = Color(0.78, 0.78, 0.82, 0.78) ## M5-3: a grey plate for a grey ghost, as the 2D badge is
		if board.armies.gathered.has(a.id):
			## ordered to march: it waits gathered at the gate (only its player sees this)
			var mk := _MarchMark.new()
			mk.name = "MarchMark"
			mk.custom_minimum_size = Vector2(16, 14)
			mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hb.add_child(mk)
		## Playtest notes 2 and 5: what a click here does comes before the roster and the general notes, which are what is cut when the
		## hover is held to its length (capped_plate_tip)
		var click_note := plate_click_note(st, a).strip_edges()
		pc.tooltip_text = (click_note + "\n\n" if not click_note.is_empty() else "") + army_tooltip(a.id, false)
		var loss: String = RulerFace.tooltip(st, map.viewing_faction_id, a)
		if not loss.is_empty() and not RulerFace.has_line(pc.tooltip_text):  ## the 2D badge's hover, read above, may carry it already
			pc.tooltip_text = loss + "\n\n" + pc.tooltip_text  ## hovering the face (and its plate): what losing this army costs
		pc.mouse_filter = Control.MOUSE_FILTER_PASS  ## the wheel and drags go on to the board
		pc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		CodexLink.attach(pc, "ruler_army" if a.ruler != null else TooltipText.codex_for("army_units", Breakdown.army_units(st, a.id)), map.request_codex)
		var aid: String = a.id
		pc.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				board.stop_glide()  ## a press stops a glide where the camera stands, on a plate as on the land beside it
				board.click_army(aid, true, plate_cycles(aid))
				plate_drag_press(aid, (e as InputEventMouseButton).global_position)  ## the drag itself is followed in _input
				pc.accept_event())
		add_child(pc)
		_army_plates[a.id] = pc
		_army_group[a.id] = "%s|%s" % [a.location, a.owner]
		## Playtest note 2 (12-22): the plate lights under the pointer (it is a thing to click), and its army's tag says who is in it
		var lit := sb.duplicate() as StyleBoxFlat
		lit.border_color = UiPalette.SELECTION
		lit.bg_color = sb.bg_color.lightened(0.12)
		pc.mouse_entered.connect(func(): pc.add_theme_stylebox_override("panel", lit))
		pc.mouse_exited.connect(func(): pc.add_theme_stylebox_override("panel", sb))
		var words := plate_detail(st, a)
		if not words.is_empty():
			_army_tags[a.id] = _make_army_tag(a, words, col)
		pc.tooltip_text = plate_facts(a) + pc.tooltip_text
		if own:
			## Playtest note 1: the order pip on the plate's corner (drawn over its edge, so the plate keeps its size): a ring while the
			## army has no orders this turn, a tick once it has. Only on your own armies, from your own orders.
			var idle: bool = not ArmyRoster.has_orders(map.orders, a.id)
			pc.set_meta("idle", idle)
			pc.draw.connect(func(): ArmyPanel.OrderPip.draw_pip(pc, Vector2(pc.size.x - 1.0, 1.0), PIP_R, idle))
			## Playtest note 7: a small green up-tick on the plate's lower corner while the army's wounded will mend by next turn
			## (OrdersController.mend_glance, the rules' forecast with the orders as they stand); the hover says how much.
			var mend: Dictionary = map.orders.mend_glance(a.id) if MendRules.on(st) else {"total": 0, "text": ""}
			pc.set_meta("mends", int(mend.total))
			if int(mend.total) > 0:
				pc.draw.connect(func():
					var c := Vector2(pc.size.x - 1.0, pc.size.y - 1.0)
					var tri := PackedVector2Array([c + Vector2(0, -7), c + Vector2(6, 3), c + Vector2(-6, 3)])
					pc.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9.5), c + Vector2(8.5, 4.5), c + Vector2(-8.5, 4.5)]), UiPalette.KEYLINE_INK)
					pc.draw_colored_polygon(tri, UiPalette.POSITIVE))
			if not String(mend.text).is_empty():
				pc.tooltip_text = pc.tooltip_text + "\n\n" + ("Its wounded: %s." % String(mend.text))
			# after the facts: a plate's hover leads with its fighters, then says whether the army has its orders
			var facts := plate_facts(a)
			pc.tooltip_text = facts + (IDLE_TIP if idle else ORDERED_TIP) + "\n\n" + pc.tooltip_text.substr(facts.length())
		pc.tooltip_text = capped_plate_tip(pc.tooltip_text)
		_want_odds_mark(st, a)
	var count := {}
	for id in _army_group:
		count[_army_group[id]] = int(count.get(_army_group[id], 0)) + 1
	for key in count:
		if int(count[key]) >= STACK_FOLD:
			_stack_chips[key] = _make_stack_chip(String(key), int(count[key]), st, seats)


## Playtest note 2 (12-22, the owner: "I like that I can select armies by clicking on them, above a fort or wherever they are on an
## area. I just want that to be a little bit more obvious, like what those armies are and even who's in them."): a tag over each army's
## plate while the board is zoomed in enough to show its figures (the armies' stands are off): the plate's count, who leads it, and its
## two most numerous unit types with their numbers ("12 · Warchief · 8 War Bears, 3 Tuskers +1"). The plate keeps its size, so nothing
## about where plates stand changes; the tags of every army in a province stack above the plates there, in the plates' left-to-right
## order from the top, each starting with its plate's own count and edged in its owner's colour. Only what the seat may know: a rival's army in clear sight; a glimpse or a memory has no tag
## (its plate already says "≈20"), and a ruler's says whose ruler it is.
const TAG_TYPES := 2
var _army_tags := {}  ## army id -> PanelContainer
var _tags_on := false


## Playtest notes 2 and 5: a plate's hover is the roster and what a click does, never taller than a hover may be (TooltipText.MAX_LINES);
## its last paragraph, the codex link, is kept when the rest is cut.
static func capped_plate_tip(text: String) -> String:
	return TooltipText.capped_keep_link(text)


## The words of army `a`'s tag ("" for none): its leader and its main unit types with their numbers.
func plate_detail(st: GameState, a: Army) -> String:
	if Vision.is_stand_in(a) and String(a.seen.get("level", "")) != FogRules.CLEAR:
		return ""
	if a.ruler != null:
		var f := st.find_faction(a.owner)
		return "%s, ruler of the %s" % [RulerRules._cap(TurnReportText.army_name(st, a.id, a.owner)), f.faction_name if f != null else a.owner]
	var counts := {}
	var names := []
	for u in a.units:
		var n := String(u.type.name)
		if not counts.has(n):
			counts[n] = 0
			names.append(n)
		counts[n] += 1
	names.sort_custom(func(x, y): return int(counts[x]) > int(counts[y]) or (int(counts[x]) == int(counts[y]) and String(x) < String(y)))
	var parts := []
	for n in names.slice(0, TAG_TYPES):
		parts.append(TooltipText.unit_count(int(counts[n]), String(n)))
	var rest := 0
	for n in names.slice(TAG_TYPES):
		rest += int(counts[n])
	var units := ", ".join(parts) + (" +%d" % rest if rest > 0 else "")
	var lead := String(a.commander.type.name) if a.commander != null and a.commander.type != null else ""
	if units.is_empty():
		return lead
	return "%s · %s" % [lead, units] if not lead.is_empty() else units


func army_tag(aid: String) -> Control:
	return _army_tags.get(aid)


func _make_army_tag(a: Army, words: String, col: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.name = "ArmyTag_%s" % a.id.validate_node_name()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE  # the plate under it is the thing to click
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiPalette.PANEL_BG, 0.86)
	sb.border_color = Color(col, 0.9)
	sb.border_width_left = 3
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	pc.add_theme_stylebox_override("panel", sb)
	var lb := Label.new()
	lb.name = "Words"
	lb.text = "%s · %s" % [plate_text(board.map.state, a), words]
	lb.add_theme_font_size_override("font_size", UiPalette.TYPE_FLOOR)
	lb.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(lb)
	pc.visible = false
	add_child(pc)
	return pc


## The tags stand above their armies' row of plates while the figures show (the stands are off) and no turn is playing: one line an
## army, in the plates' left-to-right order, the first just over the row. They join `placed`, so the order tokens keep clear of them.
func _place_army_tags(groups_in_order: Array, placed: Array) -> void:
	var on: bool = not _playing and board.stands != null and not bool(board.stands.on)
	_tags_on = on
	var rows := {}
	for id in _army_plates:
		var pc: Control = _army_plates[id]
		var tag: Control = _army_tags.get(id)
		if tag == null:
			continue
		if not on or not pc.visible:
			tag.visible = false
			continue
		var key := String(_army_group.get(id, "")).get_slice("|", 0)  # every army in the province, whoever's: one stack of tags, none over another
		if not rows.has(key):
			rows[key] = []
		(rows[key] as Array).append(id)
	for key in rows:
		var ids: Array = rows[key]
		ids.sort_custom(func(x, y): return (_army_plates[x] as Control).position.x < (_army_plates[y] as Control).position.x)
		var left := INF
		var top := INF
		for id in ids:
			var pc: Control = _army_plates[id]
			left = minf(left, pc.position.x)
			top = minf(top, pc.position.y)
		var tall := 0.0
		for id in ids:
			var sized: Control = _army_tags[id]
			if sized.size.x <= 1.0:
				sized.reset_size()
			tall += sized.size.y + 1.0
		var y := top - tall  # the leftmost plate's tag is the top line, the rightmost's the one just over the row
		for id in ids:
			var tag: Control = _army_tags[id]
			tag.position = Vector2(left, y).round()
			tag.visible = true
			placed.append(Rect2(tag.position, tag.size))
			y += tag.size.y + 1.0


## Playtest note 1 (12-22): how strongly an own army's plate is filled with its owner's colour, the pip's radius and its hover lines.
const OWN_FILL := 0.5
const PIP_R := 6.5
const IDLE_TIP := "No orders this turn (the ring). N selects the next idle army."  ## one hover line: no wider than a wrapped one
const ORDERED_TIP := "It has its orders this turn (the tick)."


## True for an army of the viewer's own that is really there (not a fog stand-in): the ones whose plates carry the fill and the pip.
func is_own(a: Army) -> bool:
	var viewer := String(board.map.viewing_faction_id)
	return a != null and not viewer.is_empty() and a.owner == viewer and not Vision.is_stand_in(a) and board.map.orders != null


## Whether army `aid`'s plate shows the ring of an army without orders (false for a rival's plate, which has no pip).
func plate_idle(aid: String) -> bool:
	var pc: Control = _army_plates.get(aid)
	return pc != null and bool(pc.get_meta("idle", false))


## The viewer's armies that have orders, as a string: the plates are rebuilt when it changes (refresh).
func _orders_sig(map: Control) -> String:
	if map.orders == null:
		return ""
	var out := PackedStringArray()
	for a in map.state.armies:
		if a.owner == String(map.viewing_faction_id) and ArmyRoster.has_orders(map.orders, a.id):
			out.append(a.id)
	return ",".join(out) + "|" + str(map.orders.orders().size())  # any change of orders may change who mends (note 7)


## Ticket 16 (12-17): "Fighters: 37 · rough strength 598" on the hover of every army plate, the same two numbers as the army card, so your army
## and a rival's can be compared without opening a card. "≈" in front for a glimpse or a memory (the figures stand in for what is there).
## Nothing for a ruler's army (its card has the ruler's numbers).
func plate_facts(a: Army) -> String:
	if a.ruler != null:
		return ""
	var approx := Vision.is_stand_in(a) and String(a.seen.get("level", "")) != FogRules.CLEAR
	var mark := "≈" if approx else ""
	return "%sFighters: %s%d · rough strength %s%d\n\n" % ["", mark, Forecast.fighters_of(a), mark, StubBattleResolver.army_strength(a)]


## Ticket 16: with one of your armies selected, every rival army you see in clear sight wears a mark of the quick odds, "✓" likely win, "=" close,
## "✕" likely loss, from the same test battles as the march forecast (Forecast.battle_odds, 24 of them) against that army's stack, worked off one a
## frame and kept for the turn. The hover says it in words and whose odds they are. Not for a glimpse, a ghost or a ruler's stand-in: no honest odds.
func _want_odds_mark(st: GameState, a: Army) -> void:
	var map: Control = board.map
	var mine: Army = st.find_army(map.selected_army_id)
	if mine == null or mine.owner != map.viewing_faction_id or a.owner == map.viewing_faction_id or mine.id == a.id:
		return
	if Vision.is_memory(a) or (Vision.is_stand_in(a) and String(a.seen.get("level", "")) != FogRules.CLEAR):
		return
	var key := odds_key(st, mine, a) + "|" + ",".join(odds_party(mine.id, a.location))
	if _odds_marks.has(key):
		_apply_odds_mark(a.id, String(_odds_marks[key]), mine)
		return
	if not _odds_queue.any(func(j): return j[2] == key):
		_odds_queue.append([mine.id, a.id, key])
	_drain_odds.call_deferred()


## Your armies whose march to `to` the mark speaks for: the selected one and every one already ordered there, as the march's own forecast
## counts them (OrdersController._odds_for). Players, round 1 (two of three): the card said "likely win" and the mark on the same garrison "✕",
## because the mark sent the selected army alone.
func odds_party(mine_id: String, to: String) -> Array:
	var ids := [mine_id]
	var orders = board.map.get("orders")
	if orders is OrdersController:
		for o in (orders as OrdersController).orders():
			if o is MoveOrder and o.to == to and not ids.has(o.army_id):
				ids.append(o.army_id)
	ids.sort()
	return ids


static func odds_key(st: GameState, mine: Army, a: Army) -> String:
	var sizes := []
	for x in st.armies:
		if x.location == a.location and x.owner != mine.owner:
			sizes.append("%s:%d" % [x.id, Forecast.fighters_of(x)])
	return "%d|%s:%d@%s|%s|%s" % [st.current_turn, mine.id, Forecast.fighters_of(mine), mine.location, a.location, ",".join(sizes)]


func _drain_odds() -> void:
	if _odds_busy:
		return
	_odds_busy = true
	while (not _odds_queue.is_empty() or not _storm_jobs.is_empty()) and is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree():
			break
		if odds_may_work(Time.get_ticks_msec()):
			if not work_one_storm():  # a storm toggle's odds first: the player is looking at it
				_work_one_odds()
			_odds_worked_ms = Time.get_ticks_msec()
	_odds_busy = false


## Playtest note 12 (12-22, the owner: "a lot of delay when I start issuing commands for the fourth, fifth, and so on army ... not sure
## what's causing all the churn"). Measured: selecting an army queued a mark for every rival army in sight, 24 test battles each, one
## rival a frame: 288 battles over the dozen frames after EVERY selection, each of those frames held for the length of 24 battles,
## just when the pointer is on its way to the province to march to. The marks are a help, never needed for the click, so they are
## worked out only while the player rests: not within ODDS_REST_MS of the pointer moving or a button going down, and never two within
## ODDS_GAP_MS of each other (the frames between stay whole). The rivals the selected army can reach this turn come first.
const ODDS_REST_MS := 250
const ODDS_GAP_MS := 120
var _pointer_ms := 0  ## when the pointer last moved or pressed (Time.get_ticks_msec)
var _odds_worked_ms := 0  ## when a quick-odds job last finished


## Whether a queued quick-odds job may be worked at time `now_ms`: the pointer has rested and the last job is a little while back.
func odds_may_work(now_ms: int) -> bool:
	return now_ms - _pointer_ms >= ODDS_REST_MS and now_ms - _odds_worked_ms >= ODDS_GAP_MS


## The queue index of the job to work next: the first whose rival stands where the selected army is or next to it (a march this turn
## can meet it), else the first queued.
func next_odds_job() -> int:
	var st: GameState = board.map.state
	var mine: Army = st.find_army(String(board.map.selected_army_id)) if st != null else null
	var here: Province = st.find_province(mine.location) if mine != null else null
	if here != null:
		for i in _odds_queue.size():
			var rival: Army = st.find_army(String(_odds_queue[i][1]))
			if rival != null and (rival.location == here.id or here.neighbors.has(rival.location)):
				return i
	return 0


## One queued rival's quick odds, worked out and marked. False when nothing was queued.
func _work_one_odds() -> bool:
	if _odds_queue.is_empty():
		return false
	var job: Array = _odds_queue.pop_at(next_odds_job())
	var st: GameState = board.map.state
	var mine: Army = st.find_army(String(job[0])) if st != null else null
	var rival: Army = st.find_army(String(job[1])) if st != null else null
	if mine == null or rival == null or board.map.selected_army_id != mine.id:
		return true
	var odds := Forecast.battle_odds(st, mine.owner, odds_party(mine.id, rival.location), rival.location)
	if bool(odds.get("ok", false)) and odds.has("label"):
		_odds_marks[String(job[2])] = String(odds.label)
		_apply_odds_mark(rival.id, String(odds.label), mine)
	return true


func _apply_odds_mark(rival_id: String, label: String, mine: Army) -> void:
	var pc: PanelContainer = _army_plates.get(rival_id)
	if pc == null or not is_instance_valid(pc) or pc.find_child("OddsMark", true, false) != null:
		return
	var glyph := "✓" if label == "likely win" else ("✕" if label == "likely loss" else "=")
	var col := UiPalette.POSITIVE if label == "likely win" else (UiPalette.NEGATIVE.lightened(0.1) if label == "likely loss" else UiPalette.GILT)
	var mark := Label.new()
	mark.name = "OddsMark"
	mark.text = glyph
	mark.add_theme_font_size_override("font_size", 15)
	mark.add_theme_color_override("font_color", col)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(pc.get_child(0) as Control).add_child(mark)
	var who := TurnReportText.army_name(board.map.state, mine.id, mine.owner)
	var party := odds_party(mine.id, String(board.map.state.find_army(rival_id).location)).size() if board.map.state.find_army(rival_id) != null else 1
	if party > 1:
		who += " and the %s already ordered there" % ("army" if party == 2 else "%d armies" % (party - 1))
	pc.tooltip_text = capped_plate_tip("%s against it: %s.\n\n%s\n\n%s" % [RulerRules._cap(who), label, "The quick odds, from the same test battles as a march's forecast (hover a province next to your army for the whole of it).", pc.tooltip_text])


# --- playtest notes 4 and 10 (12-22): drag one army's plate onto another of yours in the province, and they are one army ------------
## The way in a player tries first. The same muster as the card's "Merge into" and the Armies panel's (MapScreen.queue_muster with
## MusterOrder.merge), so the same refusals, the same tray token and the same undo. A press on a plate still selects its army; the drag
## starts once the pointer has gone DRAG_START px with the button down. While it is dragged, the plates it can be dropped on wear a
## ring and a line runs from its plate to the pointer; over one of them the words say what a release does.
const DRAG_START := 10.0
var _drag_army := ""  ## the army whose plate is held ("" for none)
var _drag_from := Vector2.ZERO
var _drag_at := Vector2.ZERO
var _dragging := false  ## the pointer has moved far enough: a drag, not a click
var _drag_targets: Array = []


## The armies `aid`'s plate can be dropped on: the viewer's other armies in its province that the rules let it merge into now.
func merge_targets(aid: String) -> Array:
	var map: Control = board.map
	var out := []
	if map == null or not map.has_method("board_state") or map.get("orders") == null:
		return out
	var st: GameState = map.board_state()
	var a: Army = st.find_army(aid) if st != null else null
	if a == null or a.owner != String(map.viewing_faction_id):
		return out
	for o in st.armies:
		if o.id != aid and o.owner == a.owner and o.location == a.location \
				and MusterForecast.refusal(st, a.owner, MusterOrder.merge(aid, o.id)).is_empty():
			out.append(o.id)
	return out


func plate_drag_press(aid: String, at: Vector2) -> void:
	_drag_targets = merge_targets(aid)
	_drag_army = aid if not _drag_targets.is_empty() else ""
	_drag_from = at
	_drag_at = at
	_dragging = false


func plate_drag_move(at: Vector2) -> void:
	if _drag_army.is_empty():
		return
	_drag_at = at
	if not _dragging and at.distance_to(_drag_from) >= DRAG_START:
		_dragging = true
	## three armies or more fold behind a "+N" chip: a plate dragged over its group's chip opens the group, as the pointer alone does,
	## and the group stays open while a plate is held (_process)
	var key := String(_army_group.get(_drag_army, ""))
	var chip: Control = _stack_chips.get(key)
	if _dragging and chip != null and chip.visible and _stack_open != key and chip.get_global_rect().has_point(at):
		_stack_open = key
		_stack_open_lead = String(chip.get_meta("lead", ""))
		_stack_open_rect = Rect2(chip.position, chip.size)
		_stack_open_at = Vector2(INF, INF)
		_dirty = true
	queue_redraw()


## The army the dragged plate is over now, "" for none: one of merge_targets whose plate is under `at`.
func plate_drag_over(at: Vector2) -> String:
	if not _dragging:
		return ""
	for id in _drag_targets:
		var pc: Control = _army_plates.get(id)
		if pc != null and pc.visible and pc.get_global_rect().grow(4.0).has_point(at):
			return String(id)
	return ""


## The release: over a plate it can merge into, the merge is ordered, and the army it went into is selected. Returns that army's id.
func plate_drag_release(at: Vector2) -> String:
	var into := plate_drag_over(at)
	var from := _drag_army
	_drag_army = ""
	_dragging = false
	_drag_targets = []
	queue_redraw()
	if into.is_empty():
		return ""
	var map: Control = board.map
	if not String(map.queue_muster(MusterOrder.merge(from, into))).is_empty():
		return ""
	map.select_army(into)
	return into


var _drag_label: Label = null


func _draw_plate_drag() -> void:
	if not _dragging or _drag_army.is_empty():
		if _drag_label != null:
			_drag_label.visible = false
		return
	var inv := get_global_transform().affine_inverse()
	var over := plate_drag_over(_drag_at)
	for id in _drag_targets:
		var pc: Control = _army_plates.get(id)
		if pc == null or not pc.visible:
			continue
		var r := Rect2(inv * pc.get_global_rect().position, pc.get_global_rect().size).grow(3.0)
		draw_rect(r, UiPalette.SELECTION if String(id) == over else UiPalette.GILT, false, 3.0 if String(id) == over else 2.0)
	var src: Control = _army_plates.get(_drag_army)
	var at := inv * _drag_at
	if src != null:
		draw_line(inv * src.get_global_rect().get_center(), at, UiPalette.GILT, 2.0, true)
	var st: GameState = board.map.board_state()
	var words := "Drop on one of your armies here to merge"
	if not over.is_empty():
		words = "Merge into %s" % TurnReportText.army_name(st, over, String(board.map.viewing_faction_id))
	## the words ride above every plate (a child drawn last), not under them as this overlay's own drawing is
	if _drag_label == null:
		_drag_label = Label.new()
		_drag_label.name = "DragWords"
		_drag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_drag_label.z_index = 60
		_drag_label.add_theme_font_override("font", UiFonts.body())
		_drag_label.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
		_drag_label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(UiPalette.PANEL_BG, 0.94)
		sb.border_color = UiPalette.PANEL_BORDER
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		sb.set_content_margin_all(5)
		_drag_label.add_theme_stylebox_override("normal", sb)
		add_child(_drag_label)
	_drag_label.text = words
	_drag_label.reset_size()
	_drag_label.position = at + Vector2(16, 14)
	_drag_label.visible = true


## Newcomer round 3: what a click on army `a`'s plate does, when that needs saying (MapScreen.click_army_plate): the next army in its
## province on a second click where several stand there, and how to march onto it instead.
func plate_click_note(st: GameState, a: Army) -> String:
	var map: Control = board.map
	var here := 0
	for o in st.armies:
		if o.location == a.location:
			here += 1
	var lines: Array = []
	var group := 0
	for o in st.armies:
		if o.location == a.location and o.owner == a.owner:
			group += 1
	if group >= STACK_FOLD:
		lines.append("%d armies stand at %s. While the others fold behind the \"+%d\" chip, a second click on this plate selects the next one there; hover the chip to see every plate, and a click on one selects exactly that army." % [
			here, st.find_province(a.location).name, group - 1])
	var mover: Army = map.board_army(map.selected_army_id) if map.has_method("board_army") else null
	if mover != null and mover.owner == map.viewing_faction_id and mover.location != a.location and a.id != mover.id:
		lines.append("A click on a plate selects its army. To march your army here, click the land around it.")
	if a.owner == String(map.viewing_faction_id) and not merge_targets(a.id).is_empty():
		lines.append("Drag it onto another of your armies here to merge them.")  ## playtest notes 4 and 10
	if lines.is_empty():
		return ""
	return "\n\n" + TooltipText.wrap_text(" ".join(lines))


## Newcomer round 5 ("clicking a +2 plate's opened group selected another army"): a click on a plate selects exactly its army, except on the
## lead plate of a folded group (the others hidden behind its "+N" chip), where a click on the army already selected goes on to the next one
## there (MapScreen.next_army_on_plate). In an opened group, or a group whose plates all show, every army has its own plate to click.
func plate_cycles(aid: String) -> bool:
	var key := String(_army_group.get(aid, ""))
	var chip: Control = _stack_chips.get(key)
	return chip != null and _stack_open != key and String(chip.get_meta("lead", "")) == aid


## Newcomer round 13 (ticket 16): the province whose name plate is under global point `global` ("" for none): the topmost visible plate
## there. A plate is drawn over the land and carries its own province's tooltip, so where it stands over a neighbour's land (Gloamwood's
## over Paleford, Goldmead's over Oakenshaw) the board's hover, march preview and click take the plate's province too (Board3D.pick_province).
func province_plate_at(global: Vector2) -> String:
	var found := ""
	var top := -1
	for id in _plates.keys():
		var plate: Control = _plates[id]["root"]
		if not is_instance_valid(plate) or not plate.is_visible_in_tree() or plate.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		if plate.get_global_rect().has_point(global) and plate.get_index() > top:
			top = plate.get_index()
			found = String(id)
	return found


## The army plates and "+N" chips showing now, in this overlay's pixels (WatchMarkers keeps its markers off them, ticket 17).
func army_plate_rects() -> Array:
	var out := []
	for c in _army_plates.values() + _stack_chips.values():
		if is_instance_valid(c) and (c as Control).is_visible_in_tree():
			out.append(Rect2((c as Control).position, (c as Control).size))
	return out


## 12-23: where province `id`'s name plate shows on the screen (Rect2() when it doesn't): what GuideHud points at when the land is meant
## and an army stands in the middle of it.
func province_plate_rect(id: String) -> Rect2:
	var plate = _plates.get(id, {}).get("root")
	return (plate as Control).get_global_rect() if is_instance_valid(plate) and (plate as Control).is_visible_in_tree() else Rect2()


## 12-23: where the "+N" chip army `id` is folded behind shows (Rect2() when it is behind none).
func stack_chip_rect(id: String) -> Rect2:
	var c = _stack_chips.get(_army_group.get(id))
	return (c as Control).get_global_rect() if is_instance_valid(c) and (c as Control).is_visible_in_tree() else Rect2()


## 12-23: where the storm button over province `id`'s fort shows (Rect2() when there is none to press, or it is on already).
func storm_button_rect(id: String) -> Rect2:
	var b = _storm_toggles.get(id)
	if not is_instance_valid(b) or not (b as Button).is_visible_in_tree() or (b as Button).disabled or (b as Button).button_pressed:
		return Rect2()
	return (b as Button).get_global_rect()


## 12-23: where army `id`'s plate shows on the screen (GuideHud points at it); Rect2() while it is folded into its place's "+N" or hidden.
func army_plate_rect(id: String) -> Rect2:
	var c = _army_plates.get(id)
	if is_instance_valid(c) and (c as Control).is_visible_in_tree():
		return (c as Control).get_global_rect()
	return Rect2()


## The army whose plate is under global point `global` ("" for none): the topmost visible plate there.
func army_plate_at(global: Vector2) -> String:
	var found := ""
	for id in _army_plates.keys():
		var pc: Control = _army_plates[id]
		if is_instance_valid(pc) and pc.is_visible_in_tree() and pc.get_global_rect().has_point(global):
			found = String(id)
	return found


# ------------------------------------------------------------------ tooltips

## The words on an army's plate: its exact number, or (M5-3, a rival in your view) the estimate ("≈20"), a remembered army's
## "≈10 · 3 turns ago", or "Ruler" / "Ruler · 3 turns ago" for a rival ruler.
func plate_text(st: GameState, a: Army) -> String:
	if a.ruler != null:
		return RulerPanel.badge_text(a) + (" · %s" % Vision.ago_text(st, int(a.seen.get("turn", 0))) if Vision.is_memory(a) else "")
	if Vision.is_stand_in(a):
		if a.units.is_empty() and a.commander != null:
			return a.commander.type.name ## a further commander's stand-in: the commander alone
		if String(a.seen.get("level", "")) != FogRules.CLEAR:
			return FogView.badge_text(st, a)
	return str(Forecast.fighters_of(a))  # ticket 16: the card's count (units and commander), not the units alone


## M5-3: what the board says of a rival army by its figures: a glimpse's blocks come from a rounded number, a memory is a ghost.
func fog_note(a: Army) -> String:
	if not Vision.is_stand_in(a):
		return ""
	match String(a.seen.get("level", "")):
		FogRules.GLIMPSE:
			return "Its figures stand in a block per unit type, drawn from the estimate on the plate: you glimpse it, so the real army is a little bigger or smaller, and there may be more you can't see."
		FogData.MEMORY:
			return "A grey ghost of what you saw there %s. It fades a step every %d turns, and the army may have moved on: a yard or a province under the veil shows only ghosts." % [
				Vision.ago_text(board.map.state, int(a.seen.get("turn", 0))), Vision.GHOST_STEP_TURNS]
	return "In clear sight: its figures stand in a block per unit type, as many as it has."

## A province's tooltip on the 3D board: its 2D region's own tooltip (name, terrain and how it grew,
## owner, the King's Roads or Forest Stride note when it is a road destination, its codex link), with the
## 2D marks replaced by the 3D board's in words, plus its income's breakdown lines.
func province_tooltip(pid: String, link_key: String = "") -> String:
	var map: Control = board.map
	var st: GameState = map.state
	var p := st.find_province(pid)
	var region = map.regions.get(pid)
	if p == null or region == null:
		return ""
	# Whose it is stands on the first line; players, round 2 (Clans, t13): "Player 2's province: Cobalt wash and inner border, square emblem
	# on its armies' plates" read as a legend for artists. The "?" legend keeps how the board draws an owner.
	var marks := ""
	if p.is_capital:
		marks += " Capital (the crown, and the fortress whose yard musters its armies)."
	elif p.has_fort:
		marks += " Fort (the tower)."
	## Newcomer rounds 1 and 2: the answer first (the 2D region's: title, income, what a click does, why you see it), and how the board
	## draws it in one last paragraph, after a blank line; its income's breakdown is on the plate's gold.
	var text: String = String(region.tooltip_text)
	var at := text.rfind("\n\nCodex: ")
	if at >= 0:
		text = text.substr(0, at)
	var drawn := [marks]
	## M3c S-4: what the board shows at its fort, in words (its kit, damage look, scaffolding, the camp ring)
	var fort_words := SiegeBoard.describe(st, pid, FortView.besieger_name(st, pid) if SiegeRules.is_besieged(st, pid) else "")
	if not fort_words.is_empty():
		drawn.append(fort_words)
	var sight_words := Vision.words(String(board.vision_levels.get(pid, ""))) ## M5-3: how the ground shows its sight level
	if not sight_words.is_empty():
		drawn.append(sight_words)
	drawn = drawn.map(func(d): return String(d).strip_edges()).filter(func(d): return not d.is_empty())
	text = text.replace(region.marks_paragraph(), TooltipText.wrap_text("On the board: " + " ".join(drawn))) if not drawn.is_empty() \
		else text.replace("\n\n" + region.marks_paragraph(), "")
	text = text.replace("dashed gilt ring", "dashed gilt band").replace(region.click_hint_line(), TooltipText.wrap_text(region.click_hint_line().replace("\n", " ").replace(
		ProvinceRegion.CLICK_HINT, "Click for its card; double-click to glide there." if CardBase.first_game() else "").strip_edges()))
	return CodexLink.with_link(text, link_key if not link_key.is_empty() else TooltipText.codex_for("province"))


## M3c S-4: whether `pid`'s plate carries the fort chip (tests).
func has_fort_chip(pid: String) -> bool:
	return _plates.has(pid) and _plates[pid].get("chip") != null


## 12-22: the neutral holder's mark on `pid`'s plate: {"tier" (0-4 pips), "prize" (the Noonmark's sun)}, {} when it has none (tests).
func hold_mark(pid: String) -> Dictionary:
	if not _plates.has(pid) or _plates[pid].get("hold") == null:
		return {}
	return {"tier": int(_plates[pid]["hold"].tier), "prize": bool(_plates[pid]["hold"].prize)}


## M3c S-4: whether `pid`'s plate carries the cut-off mark beside its gold (tests).
func has_cut_mark(pid: String) -> bool:
	return _plates.has(pid) and _plates[pid].get("cut") != null


## The legend's text for the state the board shows (the siege lines only in a game with sieges).
func legend_text() -> String:
	var st: GameState = board.map.state if board != null and board.map != null else null
	return LEGEND % [Models.block_rule_text(), (SIEGE_LEGEND if st != null and st.sieges else "") \
		+ (INDEPENDENTS_LEGEND if st != null and st.independents else "") + Vision.legend_lines(st) + EnchantDecals.legend_lines(st)] ## M5-9: magic's lines


## The hover of an army's figures. A rival you only glimpse or remember: who and about how many, and that a click tells the rest. Players,
## round 2 (Crown, t12): "opens a tooltip 560 px high over the Armies panel and End turn".
func army_brief(aid: String) -> String:
	var full := army_tooltip(aid)
	var a: Army = board.map.state.find_army(aid)
	if a == null or not Vision.is_stand_in(a):
		return full
	var parts := full.split("\n\n")
	return "\n\n".join([parts[0], "Click it: what is known of it, on its card."] + ([parts[-1]] if parts.size() > 1 and parts[-1].begins_with("Codex: ") else []))


## An army's tooltip: its 2D badge's own (its units' breakdown or the ruler's summary, whose it is, a
## heal forecast when Hallowed Land or the Forges will heal it), with how to read its figures.
func army_tooltip(aid: String, with_link: bool = true) -> String:
	var map: Control = board.map
	var st: GameState = map.state
	var a: Army = st.find_army(aid)
	if a == null:
		st = map.board_state()  # ARM-1: an army only a queued muster forms is on the board the plan leaves
		a = st.find_army(aid) if st != null else null
	if a == null:
		return ""
	var key: String = "ruler_army" if a.ruler != null else TooltipText.codex_for("army_units", Breakdown.army_units(st, a.id))
	var text := ""
	var region = map.regions.get(a.location)
	var badge: Control = region.army_box.get_node_or_null("Army_%s" % a.id.validate_node_name()) if region != null else null
	if badge != null:
		text = String(badge.tooltip_text)
		var at := text.rfind("\n\nCodex: ")
		if at >= 0:
			text = text.substr(0, at)
		text = text.replace(" badge, ", " plate, ").replace("outside the badge", "on the plate")
	else:
		text = RulerPanel.summary(st, a) if a.ruler != null else TooltipText.from_breakdown(Breakdown.army_units(st, a.id))
	if Vision.is_stand_in(a):
		if a.ruler == null:
			text += "\n\n" + TooltipText.wrap_text("Blocks: %s." % Models.block_rule_text())
		text += "\n\n" + TooltipText.wrap_text(fog_note(a))
	elif a.ruler == null:
		text += "\n\n" + TooltipText.wrap_text("Its figures stand in a block per unit type (%s); the plate has the exact number." % Models.block_rule_text())
	var where_note := standing_note(aid)
	if not where_note.is_empty():
		text += "\n\n" + TooltipText.wrap_text(where_note)
	return CodexLink.with_link(text, key) if with_link else text


## Where an army stands, in words, when the board says something by it: gathered at its gate (your march
## order), in a fortress's yard, or in the war camp outside it. "" otherwise.
func standing_note(aid: String) -> String:
	var map: Control = board.map
	var st: GameState = map.state
	var a: Army = st.find_army(aid)
	if a == null:
		st = map.board_state()  # ARM-1: an army only a queued muster forms is on the board the plan leaves
		a = st.find_army(aid) if st != null else null
	if a == null:
		return ""
	var gathered: Dictionary = board.armies.gathered
	if gathered.has(aid):
		var to := st.find_province(String(gathered[aid]))
		return "Ordered to march to %s: it has gathered in a column at %s, facing the road it will take, and leaves when the turn ends. Only you see it gathered." % [
			to.name if to != null else "its destination", "its gate" if not board.wv.yard_of(a.location, st).is_empty() else "the edge of its province"]
	var yard: Dictionary = board.wv.yard_of(a.location, st)
	if yard.is_empty():
		return ""
	var p := st.find_province(a.location)
	var pn: String = p.name if p != null else "the fort"
	## M3c S-4: a besieger in the camp ring, a garrison packed inside its walls
	if board.armies.ring_of(a.location).has(aid) and p != null and p.owner != a.owner:
		return "It besieges %s: it camps in the ring round the walls (its tent and fire behind it, facing the walls), its side's chevron banners planted round them." % pn
	var lay: Dictionary = board.armies.layout_of(st, board.armies.plan_ctx)
	var m: Dictionary = lay["musters"].get(a.location, {})
	if m.has("overflow"):
		var inside: bool = (m.get("yard", {}) as Dictionary).has(aid)
		if SiegeRules.is_besieged(st, a.location):
			return ("The garrison of %s: it stands packed in the yard, inside the walls, the tighter the bigger the garrison." % pn) if inside else \
				("%s's yard is full, so this part of the garrison packs tight at the gate: the ground outside belongs to the besiegers." % pn)
		return ("It stands in %s's yard, inside the walls, facing the gate it will march out of." % pn) if inside else \
			("%s's yard is full, so this army musters in the war camp outside its gate (a tent behind every block)." % pn)
	if (m.get("camp", {}) as Dictionary).has(aid):
		return "%s's yard is full, so this army musters in the war camp outside its walls (a tent behind every block). A camp outgrowing its fortress is a muster getting ready for war." % pn
	return "It musters in %s's yard, a block to a slot, facing the gate it will march out of." % pn


# ------------------------------------------------------------------ every frame

func _process(_delta: float) -> void:
	if board == null or not board.prepared or board.map == null or not is_visible_in_tree():
		return
	_poll_detail() ## UX-2: a plate's detail follows the mouse, the focus and the selection
	if not _stack_open.is_empty() and not _dragging and not _stack_open_rect.grow(8.0).has_point(_pointer):
		_stack_open = ""  ## the mouse left the opened group: its plates fold behind the chip again
		_stack_open_lead = ""
		_dirty = true
	var view: Transform3D = board.wv.cam_xform
	_watch_holds(view)
	## only when the camera moved, a turn is playing, or the map changed: an idle board costs nothing here
	if not _dirty and not _playing and view.is_equal_approx(_last_view):
		return
	_dirty = false
	_last_view = view
	var t = board.wv.terrain
	var vp: Vector2 = size
	var spots := {}
	for id in _plates.keys():
		var pl: Dictionary = _plates[id]
		var root: Control = pl["root"]
		var i: int = t.index_of(id)
		var c: Vector2 = t.centres[i]
		var r: float = t.stage_r[i]
		## under the stage (south), so the armies' plates above it stay clear
		var s: Vector2 = board.project(c + Vector2(0, r * (0.95 if t.is_capital[i] else 1.15)), 2.0)
		root.visible = s.x > -200 and s.x < vp.x + 200 and s.y > -60 and s.y < vp.y + 60
		spots[id] = s
	var blocked := _declutter_plates(spots)
	_place_focus_tip()
	var placed: Array = []
	## Newcomer round 4 (turns 11-12): five plates in a column above Stonegate, out over the sea. A province's armies of one owner are
	## one compact group now, kept over their own province's land (_place_stack), never pushed up and away.
	var groups := {}
	var order: Array = []
	for id in _army_plates.keys():
		var pc: PanelContainer = _army_plates[id]
		if _playing:
			pc.visible = false
			continue
		var s2: Vector2 = board.army_plate_point(id)
		if s2.x < -9999:
			pc.visible = false
			continue
		if pc.size.x <= 1.0:
			pc.reset_size()
		var key := String(_army_group.get(id, ""))
		if not groups.has(key):
			groups[key] = []
			order.append(key)
		(groups[key] as Array).append([id, s2])
	var chips_shown := {}
	_tethers.clear()
	for key in order:
		var stands := Vector2.ZERO  ## where the group's armies stand on screen, and the ground its plates cover
		for m in groups[key]:
			stands += (m[1] as Vector2) / float((groups[key] as Array).size())
		var spread := Rect2()
		for pr in _place_stack(String(key), groups[key], blocked):
			var pc: Control = pr[0]
			chips_shown[pc] = true
			var rect: Rect2 = pr[1]
			placed.append(rect)
			blocked.append(rect)
			pc.position = rect.position.round()
			spread = rect if spread.size == Vector2.ZERO else spread.merge(rect)
			var c := rect.get_center()
			pc.visible = c.x > -100 and c.x < vp.x + 100 and c.y > -50 and c.y < vp.y + 50
		if tether_needed(spread, stands):
			var owner_id := String(board.map.state.find_army(String(groups[key][0][0])).owner) if board.map.state.find_army(String(groups[key][0][0])) != null else ""
			_tethers.append([spread, stands, UiPalette.seat_color(UiPalette.seat_index(board.map.state, owner_id, board.map.seat_order()))])
	for c in _stack_chips.values():  ## a chip whose group shows every plate (or none) hides; one in use is never hidden a frame (its hover)
		if not chips_shown.has(c):
			(c as Control).visible = false
	_place_army_tags(order, placed)
	_place_lens_chips(placed)  ## UX-7: the lens values, clear of the army plates
	_place_order_marks(placed)
	_place_storm_toggles(blocked)
	_taken = blocked.duplicate()  ## UI-CLUTTER: what the Chronicle's markers keep clear of
	for tok in _order_marks:
		if (tok as Control).visible:
			_taken.append(Rect2((tok as Control).position, (tok as Control).size))
	for pid in _storm_toggles:  # the Watch markers stood over a storm's odds (players, round 1, t18)
		if (_storm_toggles[pid] as Control).visible:
			_taken.append(Rect2((_storm_toggles[pid] as Control).position, (_storm_toggles[pid] as Control).size))
	if _playing:
		_play_label.text = _play_text()
		_update_caption()
		_clear_caption_of_arrows()
	queue_redraw()


## Holds every group of plates where it stands now (an order was given): each stays until the pointer has been over it and left (_holds).
func hold_all() -> void:
	for key in _holds:
		(_holds[key] as Dictionary)["on"] = true


## True while group `key`'s plates are held where they stand (tests).
func held(key: String) -> bool:
	return bool((_holds.get(key, {}) as Dictionary).get("on", false))


## The holds follow the pointer, the camera, the window and the turn (_holds): a group the pointer is over is held; a held group the
## pointer has been over and left is laid out afresh; a camera move, a new window size, a new turn or a playback lets every group go.
func _watch_holds(view: Transform3D) -> void:
	var st: GameState = board.map.state
	if _playing or st != _hold_state or size != _hold_size or not view.is_equal_approx(_hold_view):
		_holds.clear()
		_hold_state = st
		_hold_size = size
		_hold_view = view
		return
	for key in _holds:
		var h: Dictionary = _holds[key]
		var area: Rect2 = h["area"]
		if key == _stack_open:
			area = area.merge(_stack_open_rect)
		var over := area.grow(6.0).has_point(_pointer)
		if over:
			if not bool(h["on"]) or not bool(h["visited"]):
				h["on"] = true
				h["visited"] = true
		elif bool(h["visited"]):
			h["on"] = false  ## the pointer left it: it may be laid out afresh
			h["visited"] = false
			_dirty = true


## Group `key`'s first row (`row`, its controls in order) where its hold keeps it: each control at its slot's spot, a plate that grew
## (a march arrow) growing toward its left where the slot after it would be covered. [] when the group isn't held, or its armies or its
## row changed (laid out afresh).
func _held_row(key: String, ids: Array, row: Array, gap: float) -> Array:
	var h: Dictionary = _holds.get(key, {})
	if h.is_empty() or not bool(h["on"]) or h["ids"] != ids or (h["rects"] as Array).size() != row.size():
		return []
	var was: Array = h["rects"]
	var out: Array = []
	for i in row.size():
		var sz: Vector2 = (row[i] as Control).size
		var r: Rect2 = was[i]
		var x := r.position.x
		if i + 1 < row.size() and x + sz.x + gap > (was[i + 1] as Rect2).position.x:
			var left := (was[i + 1] as Rect2).position.x - gap - sz.x
			if i == 0 or left >= (out[i - 1][1] as Rect2).end.x + gap:
				x = left
		out.append([row[i], Rect2(Vector2(x, r.position.y + (r.size.y - sz.y) * 0.5), sz)])
	return out


## Notes where group `key`'s first row stands now (its slots), for the hold; a held group keeps its slots.
func _note_row(key: String, ids: Array, placed: Array) -> void:
	var h: Dictionary = _holds.get(key, {})
	var area := Rect2()
	for pr in placed:
		area = (pr[1] as Rect2) if not area.has_area() else area.merge(pr[1])
	if not h.is_empty() and bool(h["on"]) and h["ids"] == ids and (h["rects"] as Array).size() == placed.size():
		h["area"] = area
		return
	_holds[key] = {"ids": ids, "rects": placed.map(func(pr): return pr[1]), "area": area, "on": bool(h.get("on", false)) and h.get("ids") == ids,
		"visited": bool(h.get("visited", false)) and h.get("ids") == ids}


## A province's armies of one owner are one group of plates: up to STACK_FOLD - 1 side by side; from STACK_FOLD on, the lead army's plate
## (the selected one, else the first) and a "+N" chip, the others' plates folded behind it until the chip is hovered.
const STACK_FOLD := 3
## How many plates stand side by side in an opened group's rows.
const STACK_COLUMNS := 2


## The "+N" chip of group `key` ("province|owner") of `n` armies, in its owner's colour; its hover (_stack_tip) is set as it is placed.
func _make_stack_chip(key: String, n: int, st: GameState, seats: Array) -> PanelContainer:
	var owner := key.get_slice("|", 1)
	var pc := PanelContainer.new()
	pc.name = "ArmyStack_%s" % key.replace("|", "_").validate_node_name()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiPalette.PANEL_BG, 0.9)
	sb.border_color = UiPalette.seat_color(UiPalette.seat_index(st, owner, seats))
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	pc.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(row)
	var lb := Label.new()
	lb.name = "Count"
	lb.text = stack_chip_text(n)
	lb.add_theme_font_size_override("font_size", 15)
	lb.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lb)
	# Newcomer round 5: a bare "+3" by a plate of about 50 fighters read as three more fighters. The words "+3 armies" don't fit beside a
	# plate on a small province (tests/plate_stack_probe.gd at 1280x720), so the number stands by a stack of little plates, the mark of
	# more armies folded here, and the hover says it in words.
	var mark := Control.new()
	mark.name = "StackMark"
	mark.custom_minimum_size = Vector2(13, 13)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := sb.border_color
	mark.draw.connect(func():
		for k in 3:
			var r := Rect2(Vector2(k * 2.5, 6.0 - k * 2.5), Vector2(8, 6))
			mark.draw_rect(r, UiPalette.PANEL_BG, true)
			mark.draw_rect(r, edge, false, 1.2))
	row.add_child(mark)
	if owner == String(board.map.viewing_faction_id) and board.map.orders != null:
		## Playtest note 1 (12-22): your own folded armies' chip is filled like their plates and wears the ring while one of the armies
		## behind it has no orders; its hover says how many fighters they are (_fold_facts). The number is not written on the chip: a
		## wider chip pushed a stack's plates off its province (tests/test_plate_stack.gd).
		pc.set_meta("own", true)
		sb.bg_color = Color(UiPalette.PANEL_BG.lerp(sb.border_color, OWN_FILL), 0.96)
		pc.draw.connect(func():
			if bool(pc.get_meta("idle", false)):
				ArmyPanel.OrderPip.draw_pip(pc, Vector2(pc.size.x - 1.0, 1.0), PIP_R, true))
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	pc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	## newcomer round 5: a click on "+N" went through to the board and picked whatever army's figures stood under it; it shows the group
	## (as its hover does) and selects nothing, so the next click goes to the plate the player means
	pc.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			board.stop_glide()
			if _stack_open != key:
				_stack_open = key
				_stack_open_lead = String(pc.get_meta("lead", ""))
				_stack_open_rect = Rect2(pc.position, pc.size)
				_stack_open_at = Vector2(INF, INF)
				_dirty = true
			pc.accept_event())
	pc.mouse_entered.connect(func():
		if _stack_open != key:
			_stack_open = key
			_stack_open_lead = String(pc.get_meta("lead", ""))
			_stack_open_rect = Rect2(pc.position, pc.size)  # till it is placed open: the pointer is on the chip
			_stack_open_at = Vector2(INF, INF)
		_dirty = true)
	pc.visible = false
	add_child(pc)
	return pc


## The "+N" chip's number for a group of `n` armies ("+2"), beside its stack mark; stack_chip_words says it in words for the hover.
static func stack_chip_text(n: int) -> String:
	return "+%d" % (n - 1)


## "+2 armies": what the chip means, in words (newcomer round 5: "+3" read as three more fighters).
static func stack_chip_words(n: int) -> String:
	return "+%d %s" % [n - 1, "army" if n - 1 == 1 else "armies"]


## The army whose plate leads a group: the selected one, else a ruler's army (a ruler is never folded away), else the board's first.
func _stack_lead(members: Array) -> String:
	if not _stack_open_lead.is_empty() and members.any(func(m): return m[0] == _stack_open_lead):
		return _stack_open_lead  # an opened group keeps its order: a click on one of its plates never moves the plates under the pointer
	var sel := String(board.map.selected_army_id)
	for m in members:
		if m[0] == sel:
			return sel
	var st: GameState = board.map.state
	for m in members:
		var a := st.find_army(String(m[0])) if st != null else null
		if a != null and a.ruler != null:
			return String(m[0])
	return String(members[0][0])


## The army whose plate leads a group when none of its armies is selected: a ruler's army, else the board's first (_stack_lead).
func _usual_lead(ids: Array) -> String:
	var st: GameState = board.map.state
	for id in ids:
		var a := st.find_army(String(id)) if st != null else null
		if a != null and a.ruler != null:
			return String(id)
	return String(ids[0])


## The "+N" chip's hover: what it folds (each folded plate's words) and how to see them.
func _stack_tip(key: String, members: Array) -> String:
	var st: GameState = board.map.state
	var pid := key.get_slice("|", 0)
	var owner := key.get_slice("|", 1)
	var p := st.find_province(pid)
	var f := st.find_faction(owner)
	var whose := "of yours" if owner == String(board.map.viewing_faction_id) else ("of the %s" % f.faction_name if f != null else "")
	var folded: Array = []
	for m in members.slice(1):
		var a := st.find_army(String(m[0]))
		if a != null:
			folded.append(plate_text(st, a))
	return TooltipText.plain("%s here" % stack_chip_words(members.size()), "%d armies%s stand at %s; this folds %s. The number on each plate is its fighters; the chip counts armies. Hover it to show their plates, then click one to select its army (a click on the first plate also goes round them all)." % [
		members.size(), (" " + whose) if not whose.is_empty() else "", p.name if p != null else pid, ", ".join(folded)])


## Playtest note 1: for a folded group of the viewer's own, marks its chip idle while one of the armies folded behind it has no orders.
## Returns the line its hover adds: their fighters, and how many have no orders ("" for anyone else's group).
func _fold_facts(chip: Control, members: Array) -> String:
	if not bool(chip.get_meta("own", false)):
		return ""
	var st: GameState = board.map.state
	var fighters := 0
	var idle := 0
	for m in members.slice(1):
		var a := st.find_army(String(m[0]))
		if a == null:
			continue
		fighters += Forecast.fighters_of(a)
		if plate_idle(a.id):
			idle += 1
	chip.set_meta("idle", idle > 0)
	chip.set_meta("fighters", fighters)
	chip.queue_redraw()
	return "\n\n" + TooltipText.wrap_text("The armies folded here have %d fighters. %s" % [fighters,
		"The ring: %s no orders this turn (N selects the next one)." % ("one of them has" if idle == 1 else "%d of them have" % idle) if idle > 0
		else "All of them have their orders."])


## Where the plates of group `key` go: `members` is [[army id, the point its figures put its plate at]], in the board's order. Its
## first row (every plate, or the lead's and the "+N" chip) is one compact group whose bottom middle sits over the middle of those
## points, at the nearest spot that keeps clear of `blocked` and stays on the province's land (_stack_spot). An opened group shows the
## folded plates in rows above that row, which stays put under the pointer. Returns [[Control, Rect2]] for what shows; hides the rest.
func _place_stack(key: String, members: Array, blocked: Array) -> Array:
	var chip: Control = _stack_chips.get(key)
	var folds := chip != null and members.size() >= STACK_FOLD
	var lead := _stack_lead(members)
	var board_order: Array = members.map(func(m): return String(m[0]))
	if folds:  # the lead plate first; plates side by side keep the board's order (newcomer round 5: a selected plate moving first slid the
		# other army's plate under the pointer, and the next click there selected it)
		members = members.filter(func(m): return m[0] == lead) + members.filter(func(m): return m[0] != lead)
	var row: Array = [_army_plates[members[0][0]], chip] if folds else members.map(func(m): return _army_plates[m[0]])
	var extra: Array = members.slice(1).map(func(m): return _army_plates[m[0]]) if folds else []
	if chip != null and chip.size.x <= 1.0:
		chip.reset_size()
	if folds and String(chip.get_meta("lead", "")) != lead:
		chip.set_meta("lead", lead)
		chip.tooltip_text = _stack_tip(key, members) + _fold_facts(chip, members)
	var gap := 2.0
	var w := 0.0
	var h := 0.0
	for c in row:
		w += (c as Control).size.x + (gap if w > 0.0 else 0.0)
		h = maxf(h, (c as Control).size.y)
	var x := 0.0
	var top := INF
	for m in members:
		x += (m[1] as Vector2).x
		top = minf(top, (m[1] as Vector2).y)
	# Ticket 17: a folded row is laid out as it is with its usual lead (a ruler's army, else the board's first), whichever army leads
	# now, the lead set against the chip: the chip (and the unfolded rows over it) stand in the same place whichever army leads (the
	# lead's width moved them between hovers)
	var lead_w := 0.0
	if folds:
		lead_w = (_army_plates[_usual_lead(board_order)] as Control).size.x
		w = lead_w + gap + (chip as Control).size.x
	var left := x / members.size() - w * 0.5
	var ids: Array = members.map(func(m): return String(m[0]))
	ids.sort()
	var out := _held_row(key, ids, row, gap)  # ticket 17: held where it stood (the pointer is on it, or an order was just given)
	var group := Rect2()
	if not out.is_empty():
		for pr in out:
			group = (pr[1] as Rect2) if not group.has_area() else group.merge(pr[1])
	else:
		group = _stack_spot(key.get_slice("|", 0), Rect2(Vector2(left, top - h), Vector2(w, h)), blocked)
		if folds and _stack_open == key:
			if _stack_open_at.x == INF:
				_stack_open_at = group.position
			group.position = _stack_open_at  # a hover that lights the province must not slide the chip from under the pointer
		var cx := group.position.x
		if folds:
			cx += lead_w - (row[0] as Control).size.x
		for c in row:
			var sz: Vector2 = (c as Control).size
			out.append([c, Rect2(Vector2(cx, group.position.y + (h - sz.y) * 0.5), sz)])
			cx += sz.x + gap
	_note_row(key, ids, out)
	if folds and _stack_open == key:
		# Newcomer round 14 (ticket 17): the unfolded rows were laid out from the armies left after the lead, so each army picked out of the
		# stack (it leads it next time) shuffled the others, and each hover unfolded them in another order. Every army of the group has its
		# own slot now, in the board's order, STACK_COLUMNS to a row above the chip's row, the columns meeting over the chip's middle (a
		# plate's width never moves its neighbour); the lead's slot stays empty while it stands in the chip's row.
		var mid: float = (out[1][1] as Rect2).get_center().x
		var y := group.position.y
		var open := group
		for i in range(0, board_order.size(), STACK_COLUMNS):
			var line: Array = board_order.slice(i, i + STACK_COLUMNS)
			var lh := 0.0
			for id in line:
				lh = maxf(lh, (_army_plates[id] as Control).size.y)
			y -= lh + gap
			for k in line.size():
				if String(line[k]) == lead:
					continue
				var c: Control = _army_plates[line[k]]
				var lx := mid - gap * 0.5 - c.size.x if k == 0 else mid + gap * 0.5
				var r := Rect2(Vector2(lx, y + (lh - c.size.y) * 0.5), c.size)
				out.append([c, r])
				open = open.merge(r)
		_stack_open_rect = open
		for c in extra:
			move_child(c, get_child_count() - 1)  # over the plates around it while it is open
	else:
		for c in extra:
			(c as Control).visible = false
	return out


## The spot for a group of plates `base` (where the armies' figures put it), the nearest of a few steps around it, in this order: clear of
## `blocked` and on `loc`'s land; clear and touching the province; clear (a name is never covered, at any size); on the land; `base`.
## Steps go no further than five half-widths or rows (only a map shown very small needs the far ones), so a plate never wanders off
## from its armies (newcomer round 4: a column of them went up over the sea).
func _stack_spot(loc: String, base: Rect2, blocked: Array) -> Rect2:
	var tries: Array = [base.position]
	var dx := base.size.x * 0.5 + 6.0
	var dy := base.size.y + 2.0
	for k in [1.0, 2.0, 3.0, 4.0, 5.0]:
		for v in [Vector2(0, -dy), Vector2(0, dy), Vector2(-dx, 0), Vector2(dx, 0), Vector2(-dx, -dy), Vector2(dx, -dy), Vector2(-dx, dy), Vector2(dx, dy)]:
			tries.append(base.position + (v as Vector2) * k)
	for o: Rect2 in blocked:
		if o.intersects(base):
			tries.append_array([Vector2(o.end.x + 2.0, base.position.y), Vector2(o.position.x - 2.0 - base.size.x, base.position.y),
				Vector2(base.position.x, o.end.y + 2.0), Vector2(base.position.x, o.position.y - 2.0 - base.size.y)])
	# Newcomer round 6 (t12, t20): on Noonfork the provinces stand close, and a plate over its own land, high above its army's banner, stood
	# beside the NEXT province's name (Paleford's armies by Gloamwood). Spots beside and above the province's own name are tried too, and a
	# spot reads as the province's only when no other province's name is nearer to it than its own (reads_as).
	var own := name_rect(loc)
	if own.size.x > 0.0:
		var mid := own.position.y + (own.size.y - base.size.y) * 0.5
		tries.append_array([Vector2(own.get_center().x - base.size.x * 0.5, own.position.y - 2.0 - base.size.y),
			Vector2(own.end.x + 2.0, mid), Vector2(own.position.x - 2.0 - base.size.x, mid)])
	tries.sort_custom(func(a: Vector2, b: Vector2): return a.distance_squared_to(base.position) < b.distance_squared_to(base.position))
	var reach := maxf(dx, dy) * 5.0 + 1.0
	var best: Array = [null, null, null, null, null]  # clear + on land + reads as its own, clear + on land, clear + touching, clear, on land
	for p: Vector2 in tries:
		if p.distance_to(base.position) > reach:
			continue
		var r := Rect2(p, base.size)
		var clear := true
		for o: Rect2 in blocked:
			if o.intersects(r):
				clear = false
				break
		var land := on_province(r, loc)
		if clear and land and reads_as(r, loc):
			return r
		if clear and land and best[1] == null:
			best[1] = r
		if clear and best[2] == null and _touches(r, loc):
			best[2] = r
		if clear and best[3] == null:
			best[3] = r
		if land and best[4] == null:
			best[4] = r
	for r in best:
		if r != null:
			return r
	return base


## The rect (this overlay's pixels) of province `pid`'s name plate as placed now, or an empty rect when it has none showing.
func name_rect(pid: String) -> Rect2:
	if not _plates.has(pid):
		return Rect2()
	var root: Control = _plates[pid]["root"]
	if not root.visible or root.size.x <= 1.0:
		return Rect2()
	return Rect2(root.position, root.size)


## Newcomer round 6: true when `rect` reads as province `loc`'s: no other province's name plate is nearer to it than `loc`'s own (nearest
## edge to nearest edge). True when `loc` shows no name plate.
func reads_as(rect: Rect2, loc: String) -> bool:
	var own := name_rect(loc)
	if own.size.x <= 0.0:
		return true
	var mine := _rect_gap(rect, own)
	for pid in _plates:
		if String(pid) == loc:
			continue
		var other := name_rect(String(pid))
		if other.size.x > 0.0 and _rect_gap(rect, other) < mine:
			return false
	return true


## The distance between two rects' nearest edges (0 when they touch or overlap).
static func _rect_gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(b.position.x - a.end.x, a.position.x - b.end.x))
	var dy := maxf(0.0, maxf(b.position.y - a.end.y, a.position.y - b.end.y))
	return sqrt(dx * dx + dy * dy)


## True when any of `rect`'s corners or its middle is over province `loc`.
func _touches(rect: Rect2, loc: String) -> bool:
	if loc.is_empty() or board == null or not board.prepared:
		return true
	for c in [rect.get_center(), rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]:
		if board.province_at(c) == loc:
			return true
	return false


## True when `rect` (this overlay's pixels) is on province `loc`'s land: its middle over the province and none of its corners over the
## sea (a corner may touch a neighbour). True when the board can't tell (not ready, or no province named).
func on_province(rect: Rect2, loc: String) -> bool:
	if loc.is_empty() or board == null or not board.prepared:
		return true
	if board.province_at(rect.get_center()) != loc:
		return false
	for c in [rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]:
		if String(board.province_at(c)).is_empty():
			return false
	return true


## UI-FIT (#237): the province plates where the camera put them, with the ones that would overlap moved a little or folded. Zoomed out with the map framed
## small (the Chronicle open at 125%, a narrow window) the names ran into each other ("Blackwo⊙ E 3 eak"): now, taken in rank order (the
## plate the player is looking at: hovered, focused or selected; then the capitals; then the viewer's own provinces; then the rest, in
## map order), a plate that would sit on one already placed slides beside it (up to PLATE_NUDGE), or else folds to its emblem and its
## marks. Its name is in its tooltip, and comes back when it is hovered, focused or selected, or when zooming in gives it room. Returns
## the placed rects (army plates keep clear of them).
func _declutter_plates(spots: Dictionary) -> Array:
	var ids: Array = spots.keys()
	var t = board.wv.terrain
	var ranks := {}
	for id in ids:
		ranks[id] = _plate_rank(String(id)) * 1000 + int(t.index_of(id))
	ids.sort_custom(func(a, b): return int(ranks[a]) < int(ranks[b]))
	var kept: Array = []
	var stood: Array = []  ## the same, for the army plates
	for id in ids:
		var pl: Dictionary = _plates[id]
		var root: Control = pl["root"]
		var at: Vector2 = spots[id]
		var full := _plate_size(pl, true)
		var rect := _clear_spot(Rect2(at - Vector2(full.x * 0.5, 0.0), full), kept) if root.visible else Rect2(at, full)
		var fold := rect.size.x <= 0.0
		var name_label: Control = pl["name"]
		if name_label.visible == fold:
			name_label.visible = not fold
			root.reset_size()
		if root.size.x <= 1.0:
			root.reset_size()
		if fold:
			rect = Rect2(at - Vector2(root.size.x * 0.5, 0.0), root.size)
		root.position = rect.position.round()
		if root.visible:
			kept.append(rect)
			var detail = pl.get("detail")
			if detail is Control and (detail as Control).visible and plate_active(String(id)) and String(board.map.selected_province_id) != String(id):
				# Players, rounds 1 and 2 (three of six): a province hovered or selected opens its numbers, and the army plates jumped 45 px as the
				# click came down. The armies' plates keep their place: they stand clear of the plate without its numbers. A selected
				# province's numbers stay up, so there they do make room (on Broadmead the capital's covered the next province's army).
				rect.size.y = maxf(8.0, rect.size.y - (detail as Control).get_combined_minimum_size().y)
			stood.append(rect)
	return stood


## Where a plate goes clear of the ones already placed: where the camera put it, or the nearest spot beside one it would sit on, up to
## PLATE_NUDGE away (so it still reads as its province's); an empty rect when there is none (it folds).
func _clear_spot(rect: Rect2, kept: Array) -> Rect2:
	var tries: Array = [rect.position]
	for o: Rect2 in kept:
		if o.intersects(rect):
			tries.append_array([Vector2(o.end.x + 2.0, rect.position.y), Vector2(o.position.x - 2.0 - rect.size.x, rect.position.y),
				Vector2(rect.position.x, o.end.y + 2.0), Vector2(rect.position.x, o.position.y - 2.0 - rect.size.y)])
	tries.sort_custom(func(a: Vector2, b: Vector2): return a.distance_squared_to(rect.position) < b.distance_squared_to(rect.position))
	for p: Vector2 in tries:
		if p.distance_to(rect.position) > PLATE_NUDGE:
			break
		var r := Rect2(p, rect.size)
		var clear := true
		for o: Rect2 in kept:
			if o.intersects(r):
				clear = false
				break
		if clear:
			return r
	return Rect2(rect.position, Vector2.ZERO)


func taken_rects() -> Array:
	return _taken.duplicate()


## A plate's rank for the declutter: 0 for the one the player is looking at, 1 a capital, 2 one of the viewer's own, 3 the rest.
func _plate_rank(pid: String) -> int:
	if plate_active(pid):
		return 0
	var p: Province = board.map.state.find_province(pid)
	if p == null:
		return 3
	if p.is_capital:
		return 1
	return 2 if p.owner == String(board.map.viewing_faction_id) else 3


## True while `pid`'s plate is folded to its emblem by the declutter.
func plate_folded(pid: String) -> bool:
	return _plates.has(pid) and not (_plates[pid]["name"] as Control).visible


## The size of a plate with its name shown (`with_name`) or folded, whichever it is now: the name is one more child of its row.
func _plate_size(pl: Dictionary, with_name: bool) -> Vector2:
	var root: Control = pl["root"]
	var name_label: Control = pl["name"]
	var now := root.get_combined_minimum_size()
	if name_label.visible == with_name:
		return now
	var row: Control = root.get_node("Row")
	var row_now := row.get_combined_minimum_size()
	var gap := float(row.get_theme_constant("separation"))
	var name_size := name_label.get_combined_minimum_size()
	var grow := 1.0 if with_name else -1.0
	var row_then := Vector2(row_now.x + grow * (name_size.x + gap), maxf(row_now.y, name_size.y) if with_name else row_now.y)
	var others := 0.0  # the plate's other lines (its marks, its detail): as wide as the widest
	for c in root.get_children():
		if c != row and c is Control and (c as Control).visible:
			others = maxf(others, (c as Control).get_combined_minimum_size().x)
	return Vector2(maxf(others, row_then.x), now.y + row_then.y - row_now.y)


## Players, round 1 (two of three: "Warchief labels hop: over Blackwood though both are in Wildmoor"): where plates are crowded, a group slides
## off its own ground onto the next province. A line now runs from it to where its armies stand.
var _tethers := []  ## [[Rect2 of the plates, Vector2 where the armies stand, the owner's colour]]
const TETHER_GAP := 34.0


static func tether_needed(plates: Rect2, stands: Vector2) -> bool:
	# beside its army, not over it, a plate is on another province sooner (players, round 2, Crown t14: "my ruler shown at Umberweald")
	return plates.size != Vector2.ZERO and not plates.grow_individual(6.0, TETHER_GAP, 6.0, TETHER_GAP).has_point(stands)


func _draw_tethers() -> void:
	for t in _tethers:
		var r: Rect2 = t[0]
		var to: Vector2 = t[1]
		var from := Vector2(clampf(to.x, r.position.x + 6.0, r.end.x - 6.0), clampf(to.y, r.position.y, r.end.y))
		draw_line(from, to, Color(UiPalette.KEYLINE_INK, 0.85), 4.0, true)
		draw_line(from, to, t[2], 2.0, true)
		draw_circle(to, 5.0, UiPalette.KEYLINE_INK)
		draw_circle(to, 3.5, t[2])


func _draw() -> void:
	if board == null or not board.prepared or board.map == null:
		return
	_draw_ridges()
	_draw_tethers()
	_draw_lens_marks()
	_draw_plate_drag()
	for arrow in arrow_plan():
		_draw_move(String(arrow.army), String(arrow.to), String(arrow.via), bool(arrow.preview))
	if _playing:
		_draw_play_marches()
		for c in board.armies.clashes_now():
			_draw_clash(board.project3(c["at"] + Vector3(0, 10, 0)), float(c["k"]), String(c["label"]))
	## a compass whenever the view is turned (the close-up looks in through the gate)
	var yaw: float = float(board.wv.rig.get("yaw", 0.0))
	if absf(wrapf(yaw, -180.0, 180.0)) > 2.0:
		_draw_compass(Vector2(size.x - 44.0, size.y - 52.0), deg_to_rad(yaw))


## Peaks along every ridge, as on a paper map: the two provinces touch there and no army crosses. Players, round 2 (Clans, t8 and t10):
## "Fallowweald touches Saltscar on the map along a long border", and the march was refused; the raised rock alone did not say it.
const RIDGE_ZOOM := 0.1  # the board zoom (0 the whole map, 1 closest) up to which they are drawn


func _draw_ridges() -> void:
	if float(board.zoom) > RIDGE_ZOOM:
		return  # close up the rock itself is a wall, and the peaks would stand beside it
	var t = board.wv.terrain
	for key in t.ridges:
		var line: PackedVector2Array = t.ridges[key]
		if line.size() < 2:
			continue
		for p in line:
			var lift: float = t.height_at(p) * 0.4  # on the rock's face, not over its crest
			var at: Vector2 = board.project(p, lift)
			if at.x < -40.0 or at.y < -40.0 or at.x > size.x + 40.0 or at.y > size.y + 40.0:
				continue
			var w := clampf(board.project(p + Vector2(10, 0), lift).distance_to(at) * 0.8, 6.0, 15.0)
			var top := at + Vector2(0, -w * 1.25)
			var left := at + Vector2(-w, w * 0.35)
			var right := at + Vector2(w, w * 0.35)
			draw_colored_polygon(PackedVector2Array([top, right, left]), Color("#6f6b68"))
			draw_colored_polygon(PackedVector2Array([top, at + Vector2(-w * 0.15, w * 0.35), left]), Color("#d9d4cb"))
			draw_polyline(PackedVector2Array([left, top, right]), UiPalette.KEYLINE_INK, 2.0, true)


## The move arrows the board shows now: [{"army", "to", "via", "preview"}], one per queued move of the viewing faction and, with
## one of your armies selected and a province hovered, the dashed preview of the move a click would order. None while a turn plays.
## ARM-1: an army is looked up on the board the plan leaves (MapScreen.board_army), so an army a queued muster forms has its arrow
## and its preview from where it was split off, though its formation stands on the real board only once the turn resolves.
func arrow_plan() -> Array:
	var out := []
	var map: Control = board.map if board != null else null
	if _playing or map == null or map.orders == null or map.state == null:
		return out
	for o in map.orders.orders():
		if o is MoveOrder:
			out.append({"army": o.army_id, "to": o.to, "via": o.via if o.is_road_move() else "", "preview": false})
	var army: Army = map.board_army(map.selected_army_id)
	var hov: String = board.hover_id
	if army != null and army.owner == map.viewing_faction_id and not hov.is_empty() and hov != army.location and map.hover_panel.visible:
		var via := ""
		var dest: Dictionary = map.orders.road_destinations(army.id)
		if dest.has(hov) and not (dest[hov] as Array).is_empty():
			via = dest[hov][0]
		var here: Province = map.state.find_province(army.location)
		if (here != null and here.neighbors.has(hov)) or not via.is_empty():
			out.append({"army": army.id, "to": hov, "via": via, "preview": true})
	return out


## A move along the roads: [army's province, (the way through), destination], each hop centre to the
## border crossing to the next centre, projected point by point so it lies along the land.
## The screen points of a move's road: [army's province, (the way through), destination] as projected, empty when the army is not on
## the board the plan leaves, a hop has no road or a point is off the view.
func move_points(army_id: String, to: String, via: String) -> PackedVector2Array:
	var map: Control = board.map
	var army: Army = map.board_army(army_id)  # ARM-1: an army a queued muster forms has its arrow from where it was split off
	if army == null:
		return PackedVector2Array()
	var t = board.wv.terrain
	var hops: Array = [army.location]
	if not via.is_empty():
		hops.append(via)
	hops.append(to)
	var pts := PackedVector2Array()
	for k in range(hops.size() - 1):
		if t.index_of(hops[k]) < 0 or t.index_of(hops[k + 1]) < 0:
			return PackedVector2Array()
		var path: PackedVector2Array = t.road_path(hops[k], hops[k + 1])
		for q in range(path.size()):
			if k > 0 and q == 0:
				continue
			pts.append(path[q])
	## start at the edge of the army's stage, end at the edge of the destination's
	var start_r: float = t.stage_r[t.index_of(hops[0])] * 0.75
	var end_r: float = t.stage_r[t.index_of(to)] * 0.8
	var world := _trim(pts, start_r, end_r)
	var screen := PackedVector2Array()
	for p in _resample(world, 5.0):
		var sp: Vector2 = board.project(p, 1.5)
		if sp.x < -9999:
			return PackedVector2Array()
		screen.append(sp)
	return screen


func _draw_move(army_id: String, to: String, via: String, preview: bool) -> void:
	var screen := move_points(army_id, to, via)
	if screen.size() < 2:
		return
	var tip: Vector2 = screen[screen.size() - 1]
	var back_i := screen.size() - 1
	while back_i > 0 and screen[back_i].distance_to(tip) < 22.0:
		back_i -= 1
	var dir: Vector2 = (tip - screen[back_i]).normalized()
	var side := Vector2(-dir.y, dir.x)
	var base: Vector2 = tip - dir * 20.0
	var shaft := screen.slice(0, back_i + 1)
	shaft.append(base)
	if preview:
		_dashed(shaft, Color(UiPalette.GILT, 0.95), 5.0)
		draw_colored_polygon(PackedVector2Array([tip, base + side * 9.0, base - side * 9.0]), Color(UiPalette.GILT, 0.95))
		return
	draw_polyline(shaft, ARROW_HALO, 12.0, true)
	draw_polyline(shaft, ARROW, 6.0, true)
	draw_colored_polygon(PackedVector2Array([tip + dir * 3.0, base + side * 15.0, base - side * 15.0]), ARROW_HALO)
	draw_colored_polygon(PackedVector2Array([tip, base + side * 11.0, base - side * 11.0]), ARROW)
	if not via.is_empty():
		var t = board.wv.terrain
		var vs: Vector2 = board.project(t.centre_of(via), 1.5)
		draw_circle(vs, 11.0, UiPalette.KEYLINE_HALO)
		draw_circle(vs, 8.0, UiPalette.KEYLINE_INK)
		draw_circle(vs, 6.0, UiPalette.GILT)


static func _trim(pts: PackedVector2Array, a: float, b: float) -> PackedVector2Array:
	var lens := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		lens.append(lens[i - 1] + pts[i - 1].distance_to(pts[i]))
	var total: float = lens[lens.size() - 1]
	if total <= a + b + 1.0:
		return pts
	var out := PackedVector2Array()
	out.append(_at(pts, lens, a))
	for i in range(1, pts.size() - 1):
		if lens[i] > a and lens[i] < total - b:
			out.append(pts[i])
	out.append(_at(pts, lens, total - b))
	return out


static func _at(pts: PackedVector2Array, lens: PackedFloat32Array, d: float) -> Vector2:
	for i in range(1, pts.size()):
		if d <= lens[i]:
			var seg: float = maxf(lens[i] - lens[i - 1], 0.001)
			return pts[i - 1].lerp(pts[i], (d - lens[i - 1]) / seg)
	return pts[pts.size() - 1]


static func _resample(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n: int = maxi(1, int(a.distance_to(b) / step))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	out.append(pts[pts.size() - 1])
	return out


func _dashed(pts: PackedVector2Array, col: Color, w: float) -> void:
	var acc := 0.0
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if fmod(acc, 18.0) < 11.0:
			draw_line(a, b, Color(UiPalette.KEYLINE_INK, 0.7), w + 3.0, true)
			draw_line(a, b, col, w, true)
		acc += a.distance_to(b)


## A compass rose: the needle points to north on the screen (the view is turned by `yaw`).
func _draw_compass(at: Vector2, yaw: float) -> void:
	draw_circle(at, 22.0, Color(UiPalette.PANEL_BG, 0.85))
	draw_arc(at, 22.0, 0, TAU, 32, UiPalette.GILT, 1.5, true)
	var d := Vector2(sin(yaw), -cos(yaw))
	var side := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([at + d * 17.0, at + side * 5.0, at - side * 5.0]), UiPalette.NEGATIVE)
	draw_colored_polygon(PackedVector2Array([at - d * 17.0, at + side * 5.0, at - side * 5.0]), UiPalette.TEXT_SECONDARY)
	var f := get_theme_default_font()
	draw_string(f, at + d * 27.0 + Vector2(-5, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiPalette.TEXT_PRIMARY)


## A battle's clash marker: crossed swords in a pulsing ring, with its label.
func _draw_clash(at: Vector2, k: float, label: String) -> void:
	if at.x < -9999:
		return
	var pulse: float = 1.0 + 0.18 * sin(k * TAU * 2.0)
	var r: float = 20.0 * pulse
	draw_circle(at, r + 3.0, Color(UiPalette.KEYLINE_INK, 0.85))
	draw_circle(at, r, Color(UiPalette.NEGATIVE.darkened(0.25), 0.92))
	draw_arc(at, r + 1.5, 0, TAU, 32, UiPalette.GILT, 2.0, true)
	for sgn in [-1.0, 1.0]:
		var d := Vector2(sgn, -1.0).normalized()
		draw_line(at - d * r * 0.62, at + d * r * 0.62, UiPalette.KEYLINE_INK, 6.0, true)
		draw_line(at - d * r * 0.62, at + d * r * 0.62, UiPalette.TEXT_PRIMARY, 3.0, true)
		var hilt: Vector2 = at - d * r * 0.42
		var side := Vector2(-d.y, d.x)
		draw_line(hilt - side * 5.0, hilt + side * 5.0, UiPalette.GILT, 3.0, true)
	var f := get_theme_default_font()
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var box := Rect2(at + Vector2(-w * 0.5 - 7.0, r + 6.0), Vector2(w + 14.0, 22.0))
	draw_rect(box, Color(UiPalette.PANEL_BG, 0.92))
	draw_rect(box, UiPalette.GILT, false, 1.0)
	draw_string(f, box.position + Vector2(7.0, 16.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiPalette.TEXT_PRIMARY)


# ------------------------------------------------------------------ playback bar and legend

## Each plate's owner emblem as `st` has it (and, during a playback, the captures it has reached).
func show_plate_owners(st: GameState) -> void:
	if st == null or board.map == null:
		return
	var seats: Array = board.map.seat_order()
	for pid in _plates.keys():
		var p: Province = st.find_province(pid)
		var dot: SeatEmblem = _plates[pid].get("dot")
		if p == null or dot == null:
			continue
		var owner_id: String = String(_play_owners.get(pid, p.owner))
		dot.seat = UiPalette.seat_index(st, owner_id, seats)


## A capture of the playback reached `province_id`: its plate wears `owner_id`'s emblem from now on.
func plate_owner(province_id: String, owner_id: String) -> void:
	if not _playing:
		return
	_play_owners[province_id] = owner_id
	var st: GameState = board.shown if board.shown != null else (board.map.state if board.map != null else null)
	var pl: Dictionary = _plates.get(province_id, {})
	if st == null or pl.is_empty() or pl.get("dot") == null:
		return
	(pl["dot"] as SeatEmblem).seat = UiPalette.seat_index(st, owner_id, board.map.seat_order())


## The seat index a plate's owner emblem shows now (tests).
func plate_owner_seat(province_id: String) -> int:
	var pl: Dictionary = _plates.get(province_id, {})
	return (pl["dot"] as SeatEmblem).seat if pl.get("dot") != null else -2


## Newcomer round 2 (turn 19): the plates' owner emblems were drawn from the state after the turn, so a captured capital already
## wore its captor's emblem while the playback was still on Movement, giving the ending away. During a playback each plate's emblem
## shows its owner at the turn's start (the board's `shown`), and changes as the playback's own capture reaches it (plate_owner);
## at the end every plate is the state's again.
var _play_owners := {}  # province id -> owner id, the captures the playback has reached


func begin_playback(plan: Dictionary, after: GameState) -> void:
	_playing = true
	_play_marches = (plan.get("marches", []) as Array).duplicate(true)
	_play_arrivals = _arrivals_of(plan, board.shown if board.shown != null else after, after)
	_play_owners = {}
	_built_for = null  # the plates' warning marks (cut off, the fort chip, an heir countdown) as the turn starts: marks_state
	refresh()
	show_plate_owners(board.shown if board.shown != null else after)
	_play_bar.set_meta("turn", int(plan.get("turn", after.current_turn)))
	_play_bar.set_meta("battles", (plan.get("battles", []) as Array).size())
	_play_bar.visible = true
	_closeup_chip.visible = false
	_mark_speed(board.armies.speed)
	_play_label.text = _play_text()
	_update_caption()
	queue_redraw()


func end_playback() -> void:
	_playing = false
	_play_marches = []
	_play_arrivals = []
	_play_owners = {}
	_built_for = null  # the marks catch up with the turn's end (the board's refresh after the playback rebuilds them)
	if board.map != null and board.map.state != null:
		show_plate_owners(board.map.state)
	_play_bar.visible = false
	_caption.visible = false
	_army_sig = ""
	queue_redraw()


## Playtest note 11 (12-22, the owner: "I also cannot see enemy armies walk, or march. I can only see mine."): every march of the turn
## being played, the rivals' the seat was shown included (Playback.plan's "marches": under fog, only those the seat's own report
## holds), as an arrow along its road in its owner's colour while the Movement phase plays. The figures did walk; with the plates
## hidden during a playback, a rival's small column on a far road was easy to miss. Your own are white, as your queued moves are.
var _play_marches: Array = []
## A rival army that turns up, this turn, in a province the seat sees at the turn's end without the seat having seen it march
## there (it came out of the dark): the playback's own sightings (Playback.plan's, from the seat's report), marked with a short arrow
## dropping onto the province in its owner's colour. No direction is drawn: where it came from is not the seat's to know, and the
## fog-proof tests (a rival's hidden orders never change what a seat is shown) hold that. [{"owner", "province", "size"}]
var _play_arrivals: Array = []


## The arrivals out of the dark in `plan`: its sightings of rivals that are new at their province (no stand-in of that faction stood
## there in `before`, the seat's view as the turn began) and that no seen march of the plan ends in.
func _arrivals_of(plan: Dictionary, before: GameState, after: GameState) -> Array:
	var out := []
	var me := String(board.map.viewing_faction_id)
	var walked := {}
	for m in plan.get("marches", []):
		var hops: Array = m.get("hops", [])
		if not hops.is_empty() and not bool(m.get("to_border", false)):
			walked["%s|%s" % [String(m.get("owner", "")), String(hops.back())]] = true
	var seen := {}
	for sgt in plan.get("sightings", []):
		var owner := String(sgt.get("owner", ""))
		var pid := String(sgt.get("province", ""))
		var key := "%s|%s" % [owner, pid]
		if bool(sgt.get("gone", false)) or String(sgt.get("kind", "")) != "sighting_changed" or owner == me or owner.is_empty() or seen.has(key) or walked.has(key):
			continue
		if before != null and before.armies.any(func(a): return a.owner == owner and a.location == pid):
			continue  # it stood there already: its sighting only changed
		seen[key] = true
		var army: Army = after.find_army(String(sgt.get("id", ""))) if after != null else null
		out.append({"owner": owner, "province": pid, "size": plate_text(after, army) if army != null else ""})
	return out


## [{"owner", "from", "to", "to_border", "points": PackedVector2Array in this overlay's pixels}] for the marches drawn now ([] outside
## the Movement phase of a playback).
func play_march_arrows() -> Array:
	var out := []
	if not _playing or (_play_marches.is_empty() and _play_arrivals.is_empty()) or board == null or not board.prepared:
		return out
	var now: Dictionary = board.armies.phase_now()
	if not ["movement", "rituals", ""].has(String(now.get("key", ""))):
		return out
	var t = board.wv.terrain
	for m in _play_marches:
		var hops: Array = m.get("hops", [])
		if hops.size() < 2 or t.index_of(hops[0]) < 0 or t.index_of(hops[hops.size() - 1]) < 0:
			continue
		var pts := PackedVector2Array()
		for pid in hops:
			pts.append(board.project(t.centre_of(pid), 1.5))
		if bool(m.get("to_border", false)):
			pts[pts.size() - 1] = pts[pts.size() - 2].lerp(pts[pts.size() - 1], 0.5)  # it was seen as far as the border
		out.append({"owner": String(m.get("owner", "")), "from": String(hops[0]), "to": String(hops[hops.size() - 1]),
			"to_border": bool(m.get("to_border", false)), "points": _trim(pts, 26.0, 26.0), "size": _march_size(m), "arrival": false})
	for a in _play_arrivals:
		if t.index_of(String(a.province)) < 0:
			continue
		var at: Vector2 = board.project(t.centre_of(String(a.province)), 1.5)
		out.append({"owner": String(a.owner), "from": "", "to": String(a.province), "to_border": false,
			"points": PackedVector2Array([at + Vector2(0, -92), at + Vector2(0, -30)]), "size": String(a.size), "arrival": true})
	return out


## How big a marching army is, as its plate would say it: the count for an army the seat knows exactly, the sighting's "≈N" for a
## rival's seen column ("" when the seat's view holds no such army).
func _march_size(m: Dictionary) -> String:
	var before: GameState = board.shown if board.shown != null else board.map.state
	var a: Army = before.find_army(String(m.get("alias_of", m.get("army", "")))) if before != null else null
	return plate_text(before, a) if a != null else ""


func _draw_play_marches() -> void:
	var map: Control = board.map
	var seats: Array = map.seat_order()
	var me := String(map.viewing_faction_id)
	var said: Array = []
	for a in play_march_arrows():
		var pts: PackedVector2Array = a.points
		if pts.size() < 2:
			continue
		var col: Color = ARROW if String(a.owner) == me else UiPalette.owner_color(map.state, String(a.owner), seats).lightened(0.25)
		var tip: Vector2 = pts[pts.size() - 1]
		var dir: Vector2 = (tip - pts[pts.size() - 2]).normalized()
		var side := Vector2(-dir.y, dir.x)
		var base: Vector2 = tip - dir * 20.0
		var shaft := pts.slice(0, pts.size() - 1)
		shaft.append(base)
		draw_polyline(shaft, ARROW_HALO, 12.0, true)
		draw_polyline(shaft, col, 6.0, true)
		draw_colored_polygon(PackedVector2Array([tip + dir * 3.0, base + side * 15.0, base - side * 15.0]), ARROW_HALO)
		draw_colored_polygon(PackedVector2Array([tip, base + side * 11.0, base - side * 11.0]), col)
		## how many march: the plate's own words beside the arrow's start (a rival's column is no bigger or smaller than the seat saw)
		var words := String(a.get("size", ""))
		if not words.is_empty() and String(a.owner) != me:
			var font := get_theme_default_font()
			var at: Vector2 = pts[0] + (side * 16.0 if not bool(a.get("arrival", false)) else Vector2(10, 4))
			while said.any(func(q): return absf(q.x - at.x) < 60.0 and absf(q.y - at.y) < 17.0):
				at.y += 18.0  # two armies leaving together: "5" and "Ruler" printed one over the other as "5uler" (players, round 3)
			said.append(at)
			draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, ARROW_HALO)
			draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col.lightened(0.3))


## The turn's phases on the playback bar ("Movement  ›  [Battles]  ›  Recruits", the one playing now in
## brackets); the caption under the bar names the phase and what is happening in it.
func _update_caption() -> void:
	var now: Dictionary = board.armies.phase_now()
	var parts: Array = []
	for p in board.armies.phases():
		parts.append(("[%s]" % p["caption"]) if not now.is_empty() and int(p["index"]) == int(now["index"]) else String(p["caption"]))
	_phase_label.text = "  ›  ".join(parts)
	_phase_label.visible = not parts.is_empty()
	if now.is_empty():
		_caption.visible = false
		return
	_caption.visible = true
	_caption_title.text = String(now["caption"])
	_caption_detail.text = String(now["detail"])
	_caption_detail.visible = not _caption_detail.text.is_empty()
	var help := String(Choreo.CAPTION_HELP.get(now["key"], ""))
	if not String(now.get("line", "")).is_empty():
		help = "%s\n\n%s" % [String(now["line"]), help] ## the turn report's own words for this battle
	_caption.tooltip_text = TooltipText.plain(String(now["caption"]), help)
	_caption.reset_size()
	if not hung:
		_caption.position = Vector2(round((size.x - _caption.size.x) * 0.5), _play_bar.position.y + _play_bar.size.y + 10.0)


## Playtest note 11's remainder (the director: "move the caption, not the action"): the phase caption never lies on a march arrow that is
## playing. Where the Table put it (under the playback bar) is its place; while an arrow passes under that place it steps sideways, the
## least it must, and goes back when the arrow is gone. caption_shift is the pure part: `rect` where it stands, `arrows` the polylines
## (the overlay's coordinates), `lo`..`hi` how far left and right it may stand. Returns the x to add (0 when it is clear, or when no
## place within reach is).
const CAPTION_STEP := 40.0
var _caption_home := Vector2(INF, INF)  ## where the Table last put the caption
var _caption_put := Vector2(INF, INF)  ## where this overlay last moved it


static func caption_shift(rect: Rect2, arrows: Array, lo: float, hi: float) -> float:
	var hit := func(r: Rect2) -> bool:
		var g := r.grow(8.0)
		for pts: PackedVector2Array in arrows:
			for i in range(1, pts.size()):
				var a: Vector2 = pts[i - 1]
				var b: Vector2 = pts[i]
				var n := maxi(int(a.distance_to(b) / 6.0), 1)
				for k in n + 1:
					if g.has_point(a.lerp(b, float(k) / n)):
						return true
		return false
	if not hit.call(rect):
		return 0.0
	var k := 1
	while k * CAPTION_STEP <= maxf(rect.position.x - lo, hi - rect.end.x):
		for dx in [k * CAPTION_STEP, -k * CAPTION_STEP]:
			var moved := Rect2(rect.position + Vector2(dx, 0), rect.size)
			if moved.position.x >= lo and moved.end.x <= hi and not hit.call(moved):
				return dx
		k += 1
	return 0.0


func _clear_caption_of_arrows() -> void:
	if _caption == null or not _caption.visible:
		return
	if _caption.position != _caption_put:
		_caption_home = _caption.position  ## the Table (or _update_caption) placed it since
	var arrows := []
	for a in play_march_arrows():
		arrows.append(a.points)
	var lo := 8.0
	var hi := size.x - 8.0
	var hud = board.map.get("hud") if board != null and board.map != null else null
	if hud != null and hud.has_method("framing_area"):
		var frame: Rect2 = hud.framing_area()
		var inv := get_global_transform().affine_inverse()
		lo = (inv * frame.position).x
		hi = (inv * frame.end).x
	var dx := caption_shift(Rect2(_caption_home, _caption.size), arrows, lo, hi)
	_caption.position = _caption_home + Vector2(dx, 0)
	_caption_put = _caption.position


## The phase the caption shows now ({} between phases, or when nothing plays).
func caption_now() -> Dictionary:
	return board.armies.phase_now() if _playing else {}


func _build_caption() -> void:
	_caption = PanelContainer.new()
	_caption.name = "PhaseCaption"
	_caption.visible = false
	_caption.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.KEYLINE_INK, 0.62)
	style.set_corner_radius_all(8)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 4
	style.content_margin_bottom = 6
	_caption.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_child(box)
	_caption_title = Label.new()
	_caption_title.name = "CaptionTitle"
	_caption_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_title.add_theme_font_size_override("font_size", 30)
	_caption_title.add_theme_color_override("font_color", UiPalette.GILT)
	_caption_title.add_theme_color_override("font_outline_color", UiPalette.KEYLINE_INK)
	_caption_title.add_theme_constant_override("outline_size", 6)
	box.add_child(_caption_title)
	_caption_detail = Label.new()
	_caption_detail.name = "CaptionDetail"
	_caption_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_detail.add_theme_font_size_override("font_size", 17)
	_caption_detail.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	_caption_detail.add_theme_color_override("font_outline_color", UiPalette.KEYLINE_INK)
	_caption_detail.add_theme_constant_override("outline_size", 4)
	box.add_child(_caption_detail)
	add_child(_caption)


## The fortress close-up's chip at the top: which yard, and how to leave (Esc, zoom out, or its button).
func _build_closeup_chip() -> void:
	_closeup_chip = PanelContainer.new()
	_closeup_chip.name = "CloseupChip"
	_closeup_chip.visible = false
	_closeup_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.PANEL_BG, 0.92)
	style.border_color = UiPalette.GILT
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(6)
	_closeup_chip.add_theme_stylebox_override("panel", style)
	_closeup_chip.anchor_left = 0.5
	_closeup_chip.anchor_right = 0.5
	_closeup_chip.offset_top = 12
	_closeup_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_closeup_chip.add_child(row)
	_closeup_label = Label.new()
	_closeup_label.name = "CloseupLabel"
	_closeup_label.add_theme_font_size_override("font_size", 16)
	_closeup_label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	_closeup_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_closeup_label)
	var leave := Button.new()
	leave.name = "LeaveCloseup"
	leave.text = "Back to the map (Esc)"
	leave.focus_mode = Control.FOCUS_NONE
	leave.add_theme_font_size_override("font_size", 15)
	leave.add_theme_color_override("font_color", UiPalette.GILT)
	leave.tooltip_text = "Leave the fortress view: the camera goes back where it was. Zooming out or pressing Esc does the same."
	leave.pressed.connect(func(): board.exit_closeup())
	row.add_child(leave)
	_closeup_chip.tooltip_text = TooltipText.plain("Fortress view",
		"A close look at this fortress's muster yard: every army stands a block to a slot, facing the gate, and an army the yard can't hold musters in the war camp outside. Each recruit you queue on the card appears at once as a translucent figure in the slot it will take; armies you ordered to march wait in a column at the gate. Esc or zooming out goes back to the map.")
	add_child(_closeup_chip)


func _update_closeup_chip() -> void:
	var pid: String = board.closeup
	_closeup_chip.visible = not pid.is_empty() and not _playing
	if pid.is_empty():
		return
	var p: Province = board.map.state.find_province(pid) if board.map != null and board.map.state != null else null
	_closeup_label.text = "Fortress view: %s's muster yard" % (p.name if p != null else "the")


func _play_text() -> String:
	var turn := int(_play_bar.get_meta("turn", 0))
	var n := int(_play_bar.get_meta("battles", 0))
	var what := "the armies march" if n == 0 else ("the armies march, and %s" % ("1 battle is fought" if n == 1 else "%d battles are fought" % n))
	return "Turn %d plays out: %s." % [turn, what]


func _build_play_bar() -> void:
	_play_bar = PanelContainer.new()
	_play_bar.name = "PlaybackBar"
	_play_bar.visible = false
	_play_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.PANEL_BG, 0.94)
	style.border_color = UiPalette.GILT
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	_play_bar.add_theme_stylebox_override("panel", style)
	_play_bar.anchor_left = 0.5
	_play_bar.anchor_right = 0.5
	_play_bar.offset_top = 12
	_play_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_play_bar.tooltip_text = TooltipText.plain("The turn plays out on the board",
		"The armies' moves, battles and captures of the turn that just resolved, exactly as the rules decided them: watching never changes anything. Space or a click on the land skips it, and the turn report opens next. The speed you pick is remembered.")
	add_child(_play_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_play_bar.add_child(row)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", -2)
	labels.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(labels)
	_play_label = Label.new()
	_play_label.name = "PlaybackLabel"
	_play_label.add_theme_font_size_override("font_size", 17)
	_play_label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	labels.add_child(_play_label)
	_phase_label = Label.new()
	_phase_label.name = "PhaseLabel"
	_phase_label.add_theme_font_size_override("font_size", 14)
	_phase_label.add_theme_color_override("font_color", UiPalette.GILT)
	_phase_label.mouse_filter = Control.MOUSE_FILTER_PASS
	var help: Array = []
	for k in Choreo.PHASES:
		help.append("%s: %s" % [Choreo.caption(k), Choreo.CAPTION_HELP[k]])
	_phase_label.tooltip_text = TooltipText.plain("The turn's phases", "They play in the turn report's order; a phase with nothing in it is skipped.\n\n" + "\n".join(help))
	labels.add_child(_phase_label)
	for v in GameSettings.PLAYBACK_SPEEDS:
		var b := Button.new()
		b.name = "Speed%d" % v
		b.text = "%d×" % v
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 15)
		b.tooltip_text = "Play the turn at %d× speed. The speed is remembered for the next turns." % v
		var speed_v: int = v
		b.pressed.connect(func():
			board.set_playback_speed(float(speed_v))
			_mark_speed(float(speed_v)))
		row.add_child(b)
		_speed_buttons[v] = b
	var skip := Button.new()
	skip.name = "SkipButton"
	skip.text = "Skip (Space)"
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 15)
	skip.add_theme_color_override("font_color", UiPalette.GILT)
	skip.tooltip_text = "Skip to the end of the turn: the board shows where everything stands now, and the turn report opens."
	skip.pressed.connect(func(): board.skip_playback())
	row.add_child(skip)


func _mark_speed(v: float) -> void:
	for k in _speed_buttons.keys():
		(_speed_buttons[k] as Button).set_pressed_no_signal(is_equal_approx(float(k), v))


func _build_legend() -> void:
	_legend = Label.new()
	_legend.name = "BoardLegend"
	_legend.text = "Board: drag or WASD to pan · wheel or pinch to zoom · C your capital · F whole map  (hover for the legend)"
	_legend.add_theme_font_size_override("font_size", 13)
	_legend.add_theme_color_override("font_color", UiPalette.TEXT_SECONDARY)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.PANEL_BG, 0.72)
	style.set_corner_radius_all(6)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 3
	_legend.add_theme_stylebox_override("normal", style)
	_legend.position = Vector2(10, 8)
	_legend.mouse_filter = Control.MOUSE_FILTER_PASS
	_legend_tip()
	add_child(_legend)


## The legend's tooltip for the state shown (refresh() rebuilds it when a game with sieges comes or goes).
func _legend_tip() -> void:
	var lines: Array = []
	for line in legend_text().split("\n"):
		lines.append(TooltipText.wrap_text(line) if line.begins_with("- ") or line.length() > TooltipText.WRAP else line)
	_legend.tooltip_text = "\n".join(lines)
	_legend_sieges = board != null and board.map != null and board.map.state != null and board.map.state.sieges
	_legend_fog = board != null and board.map != null and Vision.active(board.map.state)


## The march mark on a gathered army's plate: a small gilt arrow (ordered to march, waiting at the gate).
class _MarchMark extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var pts := PackedVector2Array([c + Vector2(-6, -2), c + Vector2(1, -2), c + Vector2(1, -6), c + Vector2(7, 0),
			c + Vector2(1, 6), c + Vector2(1, 2), c + Vector2(-6, 2)])
		draw_colored_polygon(pts, UiPalette.GILT)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, UiPalette.KEYLINE_INK, 1.2, true)


## A crown (a capital) or a tower (a fort), as the 2D map draws them.
class _Glyph extends Control:
	var kind := "crown"

	func _draw() -> void:
		var at := size * 0.5
		var pts: PackedVector2Array
		var col: Color = UiPalette.GILT
		if kind == "crown":
			var w := 8.0
			pts = PackedVector2Array([at + Vector2(-w, 5), at + Vector2(-w, -4), at + Vector2(-w * 0.5, 1), at + Vector2(0, -6),
				at + Vector2(w * 0.5, 1), at + Vector2(w, -4), at + Vector2(w, 5)])
		else:
			col = UiPalette.TEXT_SECONDARY
			pts = PackedVector2Array([at + Vector2(-6, 6), at + Vector2(-6, -5), at + Vector2(-3, -5), at + Vector2(-3, -2),
				at + Vector2(0, -2), at + Vector2(0, -5), at + Vector2(3, -5), at + Vector2(3, -2), at + Vector2(6, -2),
				at + Vector2(6, -5), at + Vector2(6, 6)])
		draw_colored_polygon(pts, col)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, UiPalette.KEYLINE_INK, 1.5, true)


## M3c S-4: a cut-off province's siege mark beside its gold: a small chevron, then an arrow, in the besieger's colour.
class _CutMark extends Control:
	var colour := Color.WHITE

	func _draw() -> void:
		var c := Vector2(6, size.y * 0.5)
		var chev := PackedVector2Array([c + Vector2(-5, -1), c + Vector2(0, -5), c + Vector2(5, -1), c + Vector2(5, 3), c + Vector2(0, -1), c + Vector2(-5, 3)])
		draw_colored_polygon(chev, colour)
		var closed := chev.duplicate()
		closed.append(chev[0])
		draw_polyline(closed, UiPalette.KEYLINE_INK, 1.2, true)
		var a := Vector2(14, size.y * 0.5)
		draw_line(a, a + Vector2(9, 0), UiPalette.KEYLINE_INK, 4.0)
		draw_line(a, a + Vector2(9, 0), colour, 2.0)
		draw_colored_polygon(PackedVector2Array([a + Vector2(12, 0), a + Vector2(7, -4), a + Vector2(7, 4)]), colour)


## 12-22 (NeutralRules): a neutral holder's strength, one slate pip per tier (1-4), after a gilt sun when the province is a Noonmark.
class _HoldMark extends Control:
	var tier := 0
	var prize := false

	func _draw() -> void:
		var x := 1.0
		var cy := size.y * 0.5
		if prize:
			var c := Vector2(x + 7, cy)
			for i in 8:
				var d := Vector2.RIGHT.rotated(TAU * i / 8.0)
				draw_line(c + d * 4.5, c + d * 7.0, UiPalette.KEYLINE_INK, 3.0, true)
				draw_line(c + d * 4.5, c + d * 6.5, UiPalette.GILT, 1.6, true)
			draw_circle(c, 4.2, UiPalette.KEYLINE_INK)
			draw_circle(c, 3.2, UiPalette.GILT)
			x += 17
		for i in tier:
			var c := Vector2(x + 5, cy)
			var pip := PackedVector2Array([c + Vector2(0, -6), c + Vector2(4.5, 0), c + Vector2(0, 6), c + Vector2(-4.5, 0)])
			draw_colored_polygon(pip, Color("#D9D4C8") if tier < NeutralData.TIER_MAX else UiPalette.NEGATIVE.lightened(0.25))
			var closed := pip.duplicate()
			closed.append(pip[0])
			draw_polyline(closed, UiPalette.KEYLINE_INK, 1.2, true)
			x += 10


## 12-23 (RiteRules): a Noonmark in a game that can end there: the sun on the horizon line. While a rite runs, the sun and the turns left
## in one chip, red for a rival's, gilt for your own.
class _RiteMark extends Control:
	var left := 0
	var mine := false

	func _draw() -> void:
		var c := Vector2(11, size.y * 0.5 + 3)
		if left > 0:
			var box := StyleBoxFlat.new()
			box.bg_color = UiPalette.KEYLINE_INK
			box.border_color = UiPalette.GILT if mine else UiPalette.NEGATIVE
			box.set_border_width_all(2)
			box.set_corner_radius_all(6)
			draw_style_box(box, Rect2(Vector2.ZERO, size))
			c = Vector2(14, size.y * 0.5 + 4)
		for i in 5:
			var d := Vector2.LEFT.rotated(PI * i / 4.0)
			draw_line(c + d * 6.0, c + d * 9.5, UiPalette.KEYLINE_INK, 3.2, true)
			draw_line(c + d * 6.0, c + d * 9.0, UiPalette.GILT, 1.7, true)
		var half := PackedVector2Array()
		for i in 13:
			half.append(c + Vector2.LEFT.rotated(PI * i / 12.0) * 5.0)
		draw_colored_polygon(half, UiPalette.GILT)
		draw_line(c + Vector2(-10, 1), c + Vector2(10, 1), UiPalette.KEYLINE_INK, 3.4)
		draw_line(c + Vector2(-9, 1), c + Vector2(9, 1), UiPalette.GILT, 1.6)
		if left > 0:
			var font := get_theme_default_font()
			draw_string(font, Vector2(27, size.y * 0.5 + 7), str(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiPalette.TEXT_PRIMARY)


## The Wild Spreads' sprout (M4-2): the province turns to forest at the end of the turn.
class _Sprout extends Control:
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y - 3.0)
		draw_line(c, c + Vector2(0, -12), UiPalette.KEYLINE_INK, 4.0, true)
		draw_line(c, c + Vector2(0, -12), Color("#5E7F35"), 2.0, true)
		for sgn in [-1.0, 1.0]:
			var leaf := PackedVector2Array([c + Vector2(0, -8), c + Vector2(sgn * 8, -14), c + Vector2(sgn * 3, -6)])
			draw_colored_polygon(leaf, Color("#72C47A"))
			var closed := leaf.duplicate()
			closed.append(leaf[0])
			draw_polyline(closed, UiPalette.KEYLINE_INK, 1.2, true)


## The Sworn Vassals pennant (as ProvinceRegion draws it) in the joining faction's colour.
class _Pennant extends Control:
	var seat := -1

	func _draw() -> void:
		var colour := UiPalette.NEUTRAL if seat < 0 else UiPalette.seat_color(seat)
		var pole_x := 4.0
		draw_line(Vector2(pole_x, 1), Vector2(pole_x, 23), UiPalette.KEYLINE_INK, 3.0, true)
		var flag := PackedVector2Array([Vector2(pole_x + 1, 2), Vector2(21, 7), Vector2(pole_x + 1, 13)])
		draw_colored_polygon(flag, colour)
		var closed := flag.duplicate()
		closed.append(flag[0])
		draw_polyline(closed, UiPalette.KEYLINE_INK, 1.5, true)
