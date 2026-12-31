class_name MapScreen
extends Control
## The main map screen (issue #5): the M1 map drawn from a GameState, full-bleed, with the Table over it (UX-1, #194,
## design/UX_WAR_TABLE.md §1): the realm plaque with the viewing player's gold and the turn, the system row, the
## opponent plaque and Menu, the tray and the seal (TableHud), and the selection cards (SelectionCards, UX-3, #206: the army card
## and the province card, docked in the left column). UX-4 (#213, §3.4): every queued order is numbered on the board and in the tray
## (OrderTray, its tokens in tray_slot()), a click on a token focuses its place and opens its card (show_order), and the tray's cross
## or a right-click cancels it.
## Reads the GameState only and never changes it. Every number on screen has a tooltip with its
## breakdown (rules/breakdown.gd) and a plain-language description, ending with the codex entry that
## explains it: right-click (or F1 while hovering) asks for that entry with codex_requested (#8). In the
## map preview, where no game screen listens, the map opens a codex panel of its own.
## Player colours follow the seat: seat_order() is the session's seat order when there is a session.
##
## API for the orders UI and turn flow:
##   set_state(state, viewing_faction_id)  show a state (rebuilds the map; keeps the selection if it still exists)
##   select_province(id)                   select a province and show its card
##   select_army(id)                       select an army (and its province)
##   focus_province(id)                    select a province and flash it to draw the eye
##   preview_move(id)                      hover preview: what clicking `id` would order for the selected army
##   open_ruler_panel(), close_ruler_panel()   the ruler panel (M2-6): your ruler and the enemy's, read-only
##   open_sacrifice_dialog(mandate_id)     the sacrifice dialog over it; queue_sacrifice(mandate_id) queues one
##   signal province_selected(id), signal army_selected(id), signal orders_changed
##   signal codex_requested(key)           a linked number or term was right-clicked (or F1)
##   set_board(board)                      M3a.1: draws the map as the 3D world (world3d/board3d.gd) instead of
##                                         the 2D regions; null puts the 2D map back. The board picks
##                                         provinces and armies and calls this screen's own API, and
##                                         this screen calls board.sync() whenever what it shows changes.
##
## Hooks for the game screen (#7), which hosts this screen for the player at the controls:
##   session                    set it before set_state(): orders then go through GameSession's books
##   intercept_back             true: the Menu button emits back_requested instead of leaving
##   hud                        the TableHud: add_system_button, add_plaque_item, add_seal_item (it replaces the old
##                              add_top_bar_control), the notification and tray slots, the safe area
##   set_hint(text, tooltip)    the one line of "what to do now" in the tray (at most two lines; the tooltip can say more)
##   add_over_table(piece)      #282: a piece of the host's over the board and the Table but under this screen's own panels (the ruler
##                              panel, the sacrifice and cast dialogs, the preview's codex), which cover it when they open: the guide
##
## The host seams (UX-1, §1.1): later tickets plug into these instead of editing this file.
##   selection_host (SelectionHost)  "show this army or province" and "selection cleared"; the selection cards are its presenter
##   cards (SelectionCards)          the army card, the province card and one order's card (show_order); `details` is the open one's content
##   lens_host (LensHost)            the active lens id, its keys, and the feed to the board; UX-7's six lenses are registered
##                                   there by lens_ui (LensUi: the legend card, the Lenses button's picker, the 2D map's colours)
##   ui_cancel (UiCancel)            Esc and a right-click on empty board close the topmost thing, one per press (§1.4)
##   (the game screen has the fourth, report_host: ReportHost)
##
## Sound (GameAudio): an accepted order sounds order_queued, with march after a move and recruit after a
## recruit; a sacrifice sounds sacrifice; a cancelled order order_cancelled. A refused order is silent
## (its reason shows in the panel).
##
## Colour is never the only channel (design/STYLE_BIBLE.md 1.1): every owner ring and army badge also
## carries the seat's emblem (SeatEmblem: Player 1 circle, Player 2 square, nobody a slate shield), and
## so does the viewing player's name in the top bar.
##
## Forts and sieges (M3c S-3, #101), only in a game with sieges: the "Fort:" line names the level and the fort
## section (FortPanel) follows it, with every number explained and the viewer's Fortify, Storm and Sally choices;
## the recruit section becomes "Recruit at" with a picker of your forts, each greyed with the rules' reason when
## it can't take recruits; a move into an enemy fort can be turned into a storm from its order line (Storm now);
## and a relief move sends the garrison out to join it (OrdersController.queue_move).
##
## Art (#10, through Art): the map is one painted board: a sea with shallows and wave marks, one
## landmass under every province (its coast keylined in map ink, land bridges along the roads), sandy
## roads, and each province painted with its terrain tile over a soft drop shadow. The viewing faction's
## banner stands by its name in the top bar (with the seat emblem on it), the selected province's
## header is painted with its terrain and flies its owner's banner, and units show their portraits in
## the army list and on the recruit buttons.
##
## Fog of war (M5-2, #113; design/M5_MAGIC_FOG.md §2.4-§2.10, §11.1): in a fog game `state` is the viewer's view
## (GameSession.state_for), and set_fog(memory, intel, before) gives the map the rest of what that viewer knows (its
## memory, its intel and its view at the start of the last resolved turn), never the truth. Province tooltips say why a
## province is seen or what is remembered of it; a rival's army shows as its sighting ("≈20", "≈10 · 2 turns ago"),
## with every type's range, last turn's sighting and how to see it exactly in the side panel; your armies say how far
## they see and scouts say so; the forecasts are Forecast's fog forecasts. The 2D map veils what you can't see; the 3D board
## gives each sight level its own look (Vision.look). UX-2 retired the Vision map mode (its button and the 2D swap): the plate's
## hover names a province's level, and FogView.legend_rows keeps the legend's text for the Sight lens.

signal province_selected(province_id: String)
signal army_selected(army_id: String)
## The viewing player's queued orders changed (queued, refused or cancelled).
signal orders_changed
## The back button was pressed while intercept_back is on.
signal back_requested
## A number or term linked to the codex was right-clicked (or F1 was pressed over it).
signal codex_requested(key: String)

## The board under the provinces (STYLE_BIBLE.md 1.2: sea, deep sea, map ink; fog veil for the roads).
const SEA_DEEP := Color("#244E6E")
const SEA := Color("#2F7A93")
const ROAD := Color("#E6D9BC")
## How far the landmass and the shallows reach past each province, as a multiple of its radius, and
## how wide the land bridges along the roads are (design space).
const LAND_GROW := 1.3
const SHALLOW_GROW := [1.78, 1.52]
const LAND_BRIDGE := 58.0
## The land between provinces: the plains tile, dimmed and greyed so the provinces stand out on it.
const LAND_TINT := Color(0.5, 0.55, 0.43)
const LAND_TILE := 260.0
const TITLE_SCENE := "res://ui/title_screen.tscn"
const CODEX_SCENE := "res://ui/codex_panel.tscn"
## Added to the army strength tooltip: the number is a size guide, the move forecast has the odds.

var state: GameState = null
var viewing_faction_id := ""
var selected_province_id := ""
var selected_army_id := ""
## Newcomer round 10 (t16): the two-click move (select your army, click another province: it marches there) is armed only by
## selecting the army. Any other order (a merge, a split, a recruit, a ritual, a siege tick), Esc and selecting something else disarm
## it, so the next click on a province selects that province and never orders a march nobody meant (a merge left the Highgate army
## selected, and a click meant to select Crownkeep became a King's Roads march for the whole army). The March button arms it again.
var _move_armed := false
## True while queue_move runs: its own order change keeps the move armed.
var _march_ordering := false
var regions := {}  # province id -> ProvinceRegion
var board_text_floor := 0  # UI-FIT (#237): the least font size of the 2D plates' text, in canvas pixels (_apply_board_text_floor)
var orders: OrdersController = null  # issue #6: the viewing faction's orders this turn
var session: GameSession = null  # game screen (#7): when set, orders live in the session's books
var intercept_back := false  # game screen (#7): the host confirms before leaving
var status_text := ""  # last order result: the rules' reason when an order was refused
## #289: what status_text is about, as subject keys (about_army, about_province, about_order): the army or province the call was
## for, and every order it added or removed, with that order's army and places. A card shows the result only when it is about
## one of them (CardBase.add_status), so a card never reads another order's result as its own ("Order cancelled." on an order
## that stands).
var status_about: Array = []
var arrow_layer: Control  # drawn above the regions: one arrow per queued move
var order_marks_2d: OrderMarks2D = null  # UX-4: the numbers and tokens of the queued orders over the 2D map (the 3D board draws its own)
var hover_panel: ForecastGlance  # the move forecast of the hovered province, compact; it lives in the selection card or the march strip (UX-3)
var own_codex: CodexPanel = null  # map preview only: opened when no game screen listens for codex_requested
var ruler_panel: RulerPanel = null  # M2-6: opened by open_ruler_panel(), over the map and the Table
var sacrifice_dialog: SacrificeDialog = null  # M2-6: opened from the ruler panel
var cast_dialog: CastDialog = null  # M5-6: opened from an army of yours that holds a caster
## M3a.1: the 3D board (Board3D) drawn in the map view instead of the 2D regions, or null for the 2D map.
## The regions are still built (hidden): they keep the tooltips and marks the board mirrors.
var board: Control = null
## M5-2, fog of war: what the viewer knows besides its view (set_fog): its memory and intel, and its view at the start
## of the last resolved turn (for "last turn" on a sighting). Empty and null without fog.
var fog_memory := {}
var fog_intel := {}
var fog_before: GameState = null

# Scene nodes, looked up by _bind() rather than @onready so the screen also works before it is in
# the tree (tests build it headless, and callers may set_state() before adding it).
var map_view: Control
var map_canvas: Control
## UX-1: the Table over the map (plaques, system row, tray, seal) and the four host seams (the fourth, ReportHost, is the game screen's).
var hud: TableHud
var selection_host := SelectionHost.new()
var lens_host := LensHost.new()
var army_setup: ArmySetup  # 12-30: every fighter you have in a province, by leader (T)
var army_view: ArmyView  # playtest note 1 (12-22): the Armies button, panel and keys (R, N)
var cover_check := Callable()  # the game screen's: true while the handoff cover or a modal overlay hides the map (the army keys wait)
var lens_ui: LensUi  # UX-7: the six lenses on this screen (keys 1 to 6, the legend card, the picker, both boards)
var ui_cancel := UiCancel.new()
var cards: SelectionCards  # the army card, the province card and one order's card: the selection host's presenter (UX-3, UX-4)
var details: VBoxContainer  # the open card's content (cards.details): what the side panel's lines became
var faction_label: Label  # the realm plaque's name (the HUD's own nodes)
var faction_emblem: SeatEmblem  # the viewing player's seat emblem, on their banner left of their name
var faction_crest: Control  # the viewing faction's banner (Art) with the seat emblem on it
var faction_banner: Art.BannerCard
var gold_label: Label  # hidden when nobody's gold is shown (game over, spectator)
var turn_label: Label
var ruler_line: Button  # the realm plaque's ruler and kept power (games with rulers); a click opens the Ruler panel
var hint_label: Label  # the tray's one line of "what to do now": wraps to at most two lines
var back_button: Button  # Menu (top right); "Back to title" in the map preview


func _ready() -> void:
	_bind()
	if state == null:
		# Opened straight from the title screen: show a fresh default M1 game from player 1's view.
		state = GameState.new()
		viewing_faction_id = state.factions[0].id
	set_state(state, viewing_faction_id)
	_fit_map()


## M5-2: what the viewer knows besides its view, in a fog game (GameSession.memory, intel and view_before); set it
## before set_state. {} and null without fog.
## 12-22: what rose or was buried last turn, by province (DeadRules.news of the viewer's report), for the board's marks; set before set_state.
var dead_news := {}


func set_fog(memory: Dictionary, intel: Dictionary, before: GameState) -> void:
	fog_memory = memory
	fog_intel = intel
	fog_before = before


## Shows `new_state` as seen by `faction_id`. Rebuilds every region; the state is only read.
func set_state(new_state: GameState, faction_id: String) -> void:
	told = null
	if orders == null or orders.state != new_state or orders.faction_id != faction_id or orders.session != session:
		if cast_dialog != null and cast_dialog.visible:
			cast_dialog.close()  # M5-8: a new turn or another seat: the dialog's orders are stale
		orders = OrdersController.new(new_state, faction_id, session)
		status_text = ""
		status_about = []
	orders.fog_memory = fog_memory
	orders.fog_intel = fog_intel
	state = new_state
	viewing_faction_id = faction_id
	MapLayout.use_map(state.map_id)  # Maps: the regions stand where this game's map puts them
	_bind()
	for child in map_canvas.get_children():
		map_canvas.remove_child(child)
		child.queue_free()
	regions.clear()
	var seats := seat_order()
	for p in state.provinces:
		if not MapLayout.has_position(p.id):
			push_error("The map layout has no position for province '%s'." % p.id)
			continue
		var region := ProvinceRegion.new()
		region.setup(state, p, MapLayout.position_of(p.id), seats, faction_id)
		region.pressed.connect(func(pid: String):
			if not click_swallowed(get_viewport().get_mouse_position() if is_inside_tree() else Vector2(-1, -1)):
				select_province(pid))
		region.army_pressed.connect(func(aid: String):
			if not click_swallowed(get_viewport().get_mouse_position() if is_inside_tree() else Vector2(-1, -1)):
				if cards != null and cards.marching:
					select_province(board_army(aid).location)  # 12-23, a fresh player: picking where to march, a badge is its province
				else:
					select_army(aid))
		region.codex_requested.connect(request_codex)
		region.mouse_entered.connect(preview_move.bind(p.id))
		region.mouse_exited.connect(leave_preview)
		map_canvas.add_child(region)
		regions[p.id] = region
		if FogView.active(state):
			region.setup_fog(state, faction_id, fog_memory, fog_before)  # M5-2: sight, memory and sightings
		region.set_text_floor(board_text_floor)
	map_canvas.queue_redraw()
	arrow_layer.queue_redraw()
	clear_preview()
	_update_realm_plaque()
	if state.find_province(selected_province_id) == null:
		selected_province_id = ""
	if state.find_army(selected_army_id) == null:
		selected_army_id = ""
	_update_map_marks()
	_announce_selection(false)
	_follow_ruler_panel()
	lens_ui.refresh()  # UX-7: the active lens for this state (off for a new session or seat)
	army_view.refresh()  # playtest note 1: the Armies panel for this state (closed for a new session or seat)
	army_setup.follow()  # 12-30: closed for a new turn, session or seat
	_sync_board()
	_refresh_order_marks()


## `frame`: the camera glides to keep it in view (UI-FIT). The start of a turn selects the capital for recruiting with `frame` false
## (newcomer round 1: the camera jumped back to the capital every turn), so the view stays where the player left it.
func select_province(province_id: String, frame: bool = true) -> void:
	_select_province(province_id, false, frame)


## `keep_army`: the click was on an army (select_army), so the army stays selected. A click on the land is the province side
## (UX-3, design/UX_WAR_TABLE.md §3: a province and an army are two distinct sides), so the army that stands there is unselected
## and the province card opens; with one of your armies selected a click on ANOTHER province still orders its move.
func _select_province(province_id: String, keep_army: bool, frame: bool = true) -> void:
	if state == null or state.find_province(province_id) == null:
		return
	if casting():  # M5-8: with the cast dialog open, a lit province is the target; any other click changes nothing
		if cast_dialog.accepts_province(province_id):
			cast_dialog.select_target(province_id)
		else:
			cast_dialog.nudge("%s is out of this ritual's reach. Pick a lit province, or cancel." % state.find_province(province_id).name)
		return
	# Two-click move: with one of your armies selected, clicking another province orders it there.
	var mover := board_army(selected_army_id)  # ARM-1: an army a queued muster forms can be given its move too
	# An army that already has its move (or a ritual) is done for the turn: a click elsewhere just selects there. Newcomer playtest
	# (12-09, turn 2): after ordering a march the player clicked Highcrag to look at it, and its card said "The Crown's 3rd already
	# has a move order this turn", a refusal of a second march they never meant, which read as the last march's message left over.
	if mover and orders and not cards.marching and (not _move_armed or _has_its_move(mover.id)):
		mover = null
	if mover and orders and mover.owner == viewing_faction_id and mover.location != province_id:
		var refused := queue_move(mover.id, province_id)
		if refused.is_empty():
			return
		if cards.marching:  # UX-3 (§3.3): picking a march destination: the strip says why, and the pick goes on
			cards.march_refused(refused)
			return
		# Refused: the reason stays in the status line and the click selects the province as usual.
	else:
		status_text = ""
		status_about = []
	clear_preview()
	selected_province_id = province_id
	var army := board_army(selected_army_id)
	if army == null or army.location != province_id or not keep_army:
		selected_army_id = ""
	for id in regions:
		regions[id].selected = id == province_id
	_update_road_targets()
	_announce_selection(true)
	_sync_board()
	if frame and board != null and board.has_method("keep_in_view") and hud.has_layout():
		board.call("keep_in_view", province_id, hud.framing_area())  # UI-FIT (#237): never left under the card it opens
	province_selected.emit(province_id)


## True when a click on another province would order the selected army's march: the March strip is up, or the army was just
## picked and nothing else was ordered since (newcomer round 10, t16).
func move_armed() -> bool:
	return (cards != null and cards.marching) or (_move_armed and not selected_army_id.is_empty())


## Ends the two-click move and the March strip: the next click on a province selects it (newcomer round 10, t16).
func disarm_move() -> void:
	_move_armed = false
	if cards != null and cards.marching:
		cards.end_march()


## True when army `army_id` already has its order for the turn: a march or a ritual (the two the army card's March offers).
func _has_its_move(army_id: String) -> bool:
	for o in orders.orders():
		if (o is MoveOrder or o is CastOrder) and o.army_id == army_id:
			return true
	return false


## The state the cards and the orders read (ARM-1, design/ARM1_SPLIT_MERGE.md §3): `state`, or, when a muster is queued, the board
## those musters leave (OrdersController.view_state), where the armies they form already stand with their real ids.
func board_state() -> GameState:
	if state == null or orders == null or not MusterRules.has_musters(orders.orders()):
		return state
	return orders.view_state()


## Army `army_id` on that board: a real army, or one a queued muster forms (null when it is neither).
func board_army(army_id: String) -> Army:
	var board := board_state()
	return board.find_army(army_id) if board != null else null


func select_army(army_id: String) -> void:
	var army: Army = board_army(army_id)
	if army == null:
		return
	selected_army_id = army_id
	_move_armed = true  # a fresh pick of an army: the next click on another province is its march (until another order)
	_select_province(army.location, true)
	army_selected.emit(army_id)


## Newcomer round 3 (turns 3, 4, 6, 13): a click on an army's plate on the 3D board selects that army, never its province, and never
## orders a march by itself (the player's army was still selected, so the click went to "Thornvale is not next to Westwatch" and the
## province card). Clicked again while it is selected, the plate picks the next army in the same province (plates pile up where armies
## share one), round and round, so every army there can be reached by clicking the same spot; the plate's tooltip says so. Only while
## picking a march destination (the strip is up) is a plate a destination: its province, when the march there can be ordered; if it
## can't, the army is selected instead, as the player meant. Returns the army now selected ("" when none).
## Newcomer round 5: the going round is only for the lead plate of a folded group (`cycle`, BoardOverlay.plate_cycles); where every army's
## plate shows (an opened group, or two side by side) a click selects exactly the army under the pointer.
func click_army_plate(army_id: String, cycle: bool = true) -> String:
	var army := board_army(army_id)
	if army == null or state == null:
		return selected_army_id
	if cards != null and cards.marching and orders != null:
		var mover := board_army(selected_army_id)
		if mover != null and mover.owner == viewing_faction_id and mover.location != army.location:
			if queue_move(mover.id, army.location).is_empty():
				return selected_army_id
	select_army(next_army_on_plate(army_id) if cycle else army_id)
	return selected_army_id


## The army a click on `army_id`'s plate selects: that army, or, when it is the one already selected, the next army in its province
## (in the board's order, wrapping round). See click_army_plate.
func next_army_on_plate(army_id: String) -> String:
	if army_id != selected_army_id:
		return army_id
	var here := armies_sharing(army_id)
	if here.size() < 2:
		return army_id
	return String(here[(here.find(army_id) + 1) % here.size()])


## The ids of the armies standing in `army_id`'s province (itself included), in the board's order: the ones a plate's clicks cycle through.
func armies_sharing(army_id: String) -> Array:
	var army := board_army(army_id)
	if army == null:
		return []
	var out := []
	for a in board_state().armies:
		if a.location == army.location:
			out.append(a.id)
	return out


## Hover preview (#6): with one of your armies selected, shows what clicking `province_id` would order (arrival forecast and battle
## odds, or the rules' reason it can't be ordered) before you click: two or three short lines in the army's card (or the march strip),
## with an "i" whose tooltip is the whole forecast (MoveGlance, ForecastGlance). Returns the full text, "" when there is nothing to preview.
func preview_move(province_id: String) -> String:
	_bind()
	var text := ""
	var army: Army = board_army(selected_army_id) if state and move_armed() else null
	if orders and army and army.owner == viewing_faction_id and army.location != province_id \
			and state.find_province(province_id) != null:
		var glance := MoveGlance.build(orders, army.id, province_id)
		# Playtest note 5 (12-22): hovering the province an army is already ordered to showed "can't be ordered: it already has a move
		# order" in red. It shows that order's own glance instead.
		for i in orders.orders().size():
			var queued = orders.orders()[i]
			if queued is MoveOrder and queued.army_id == army.id and queued.to == province_id:
				glance = MoveGlance.for_order(orders, i)
		text = String(glance.full)
		hover_panel.show_glance(glance, request_codex)
	if text.is_empty():
		hover_panel.clear()
	return text


## The forecast is gone: hidden at once (a new selection, an order, a new state, a hand-over).
func clear_preview() -> void:
	if hover_panel:
		hover_panel.clear()


## The pointer left the province (or the board): the forecast stays, dimmer, in the card or the strip, until another province is hovered or
## the selection or the orders change, so the pointer can travel to its "i" and read the whole paragraph.
func leave_preview() -> void:
	if hover_panel and hover_panel.visible:
		hover_panel.set_stale(true)


## The tray's one line of "what to do now" (UX-1: it was the top bar's hint). Keep it short: it wraps to at most two lines.
## `tooltip`, already formatted (TooltipText.plain), is shown on hover for help that doesn't fit; empty shows the text.
func set_hint(text: String, tooltip: String = "") -> void:
	_bind()
	hud.set_hint(text, tooltip)


## The Table over the map (TableHud): built on first use, like the rest of this screen.
func table() -> TableHud:
	_bind()
	return hud


## #282: puts `piece` (the game screen's first-game guide) right over the Table, so it draws over the board and the Table's pieces but
## under every panel this screen opens later (each opens on top: the ruler panel, the sacrifice and cast dialogs, the preview's codex), as
## it is under the game screen's overlays. It sat over the whole map screen, so the guide covered the Rulers panel's heading and portrait.
## The piece's place is still the Table's to set (TableHud.hang): this screen covers the window as the game screen does.
func add_over_table(piece: Control) -> void:
	_bind()
	if piece.get_parent() != self:
		if piece.get_parent() != null:
			piece.get_parent().remove_child(piece)
		add_child(piece)
	move_child(piece, hud.get_index() + 1)


## Faction ids in seat order, which pick the player colours: the session's players, or without a
## session the state's faction order (UiPalette.seat_order).
func seat_order() -> Array:
	return UiPalette.seat_order(state, session)


## Asks for the codex entry `key` (a linked number was right-clicked). A host (the game screen)
## listens to codex_requested; with nobody listening (the map preview) the map opens its own codex.
func request_codex(key: String) -> void:
	if not RulesCodex.ENTRIES.has(key):
		return
	if not codex_requested.get_connections().is_empty():
		codex_requested.emit(key)
		return
	if own_codex == null:
		own_codex = load(CODEX_SCENE).instantiate()
		own_codex.name = "Codex"
		var bg := own_codex.get_node_or_null("Background") as PanelContainer
		if bg:
			bg.add_theme_stylebox_override("panel", UiPalette.panel_style())
		own_codex.cancel_router = func(): ui_cancel.cancel()  # UX-1: Esc goes through the one dispatcher
		add_child(own_codex)
	move_child(own_codex, get_child_count() - 1)
	own_codex.open(key)


## F1 over a linked number opens its codex entry. Only when no host listens: the game screen handles
## F1 itself, for its overlays too. (Esc is the codex panel's own business.)
func _input(event: InputEvent) -> void:
	if not CodexLink.is_open_key(event) or not codex_requested.get_connections().is_empty():
		return
	var key := CodexLink.key_at(get_viewport().gui_get_hovered_control())
	if not key.is_empty():
		get_viewport().set_input_as_handled()
		request_codex(key)


## Esc in the map preview, where no game screen owns it: the one dispatcher (UiCancel). In a game the game screen calls it, so
## nothing here runs twice. Lens keys (1 to 6, UX-7) turn a lens on or off while no modal panel is open, and ` turns it off.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not intercept_back:
		if not ui_cancel.cancel().is_empty() and is_inside_tree():
			get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or ui_cancel.is_open("modal"):
		return
	var lens := lens_host.id_for_key(k.keycode)
	if lens.is_empty() and k.physical_keycode != KEY_NONE:
		lens = lens_host.id_for_key(k.physical_keycode)  # UX-7: the top row's 1 to 6 on any layout (AZERTY's & é " ' ( -)
	if not lens.is_empty():
		lens_host.toggle(lens)
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif (k.keycode == KEY_QUOTELEFT or k.physical_keycode == KEY_QUOTELEFT) and not lens_host.active_id().is_empty():  # the key left of 1, on any layout
		lens_host.clear()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif not _typing() and not (cover_check.is_valid() and bool(cover_check.call())) and (army_view.handle_key(k) or army_setup.handle_key(k)):  # playtest note 1: R the Armies panel, N the next army without orders
		if is_inside_tree():
			get_viewport().set_input_as_handled()


## True while a text field has the keyboard (a letter is text there, not a key of the map).
func _typing() -> bool:
	var fo := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return fo is LineEdit or fo is TextEdit


## A right-click on the 2D map's empty sea closes the topmost thing, like Esc (the 3D board does the same from its own
## input; a province or an army under the click has its codex entry instead).
func _on_map_view_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		ui_cancel.cancel(true)
		accept_event()


# --- the ruler panel and the sacrifice dialog (M2-6, #34) -----------------------------------------

## Opens the ruler panel over the map: the viewing faction's ruler with every number explained, its
## mandates and the sacrifice button, beside the enemy ruler (read-only). Only in a game with rulers.
func open_ruler_panel() -> void:
	if state == null or not RulerRules.has_rulers(state):
		return
	if ruler_panel == null:
		ruler_panel = RulerPanel.new()
		ruler_panel.codex_requested.connect(request_codex)
		ruler_panel.sacrifice_requested.connect(open_sacrifice_dialog.bind(""))
		ruler_panel.closed.connect(close_sacrifice_dialog)
		add_child(ruler_panel)
	clear_preview()
	ruler_panel.fog_intel = fog_intel  # M5-2: what you know of each rival
	move_child(ruler_panel, get_child_count() - 1)
	ruler_panel.show_for(state, viewing_faction_id, orders if state.find_faction(viewing_faction_id) != null else null, seat_order())
	_raise_own_codex()


func close_ruler_panel() -> void:
	close_sacrifice_dialog()
	if ruler_panel != null and ruler_panel.visible:
		ruler_panel.close()


## Opens the sacrifice dialog over the ruler panel, previewing `mandate_id` (or the first one possible).
func open_sacrifice_dialog(mandate_id: String = "") -> void:
	if orders == null or state == null or state.find_faction(viewing_faction_id) == null:
		return
	if sacrifice_dialog == null:
		sacrifice_dialog = SacrificeDialog.new()
		sacrifice_dialog.codex_requested.connect(request_codex)
		sacrifice_dialog.confirmed.connect(_on_sacrifice_confirmed)
		add_child(sacrifice_dialog)
	move_child(sacrifice_dialog, get_child_count() - 1)
	sacrifice_dialog.show_for(orders, mandate_id)
	_raise_own_codex()


func close_sacrifice_dialog() -> void:
	if sacrifice_dialog != null and sacrifice_dialog.visible:
		sacrifice_dialog.close()


## Queues a Sacrifice order for the viewing faction. Returns "" or the rules' reason (also shown in the
## panel). Orders the sacrifice made fail are removed and listed in the status line.
func queue_sacrifice(mandate_id: String) -> String:
	var before := _orders_about()
	var reason := orders.queue_sacrifice(mandate_id)
	if reason.is_empty():
		GameAudio.sfx("sacrifice")
		status_text = "Sacrifice ordered: %s. It comes first; your other orders count on it." % \
			RulerRules.mandate_name(mandate_id)
		status_text += _removed_text(orders.last_removed())
	else:
		status_text = reason
	_status_about(before, [])  # a realm order: its own card, and the cards of the orders it removed
	_orders_changed()
	return reason


func _on_sacrifice_confirmed(mandate_id: String) -> void:
	queue_sacrifice(mandate_id)


## M5-6: opens the cast dialog for `army_id` (an army of yours that holds a caster), showing `ritual` or the first it can
## cast.
func open_cast_dialog(army_id: String, ritual: String = "") -> void:
	if orders == null or state == null or not MagicRules.has_magic(state) or state.find_faction(viewing_faction_id) == null:
		return
	if cast_dialog == null:
		cast_dialog = CastDialog.new()
		cast_dialog.codex_requested.connect(request_codex)
		cast_dialog.confirmed.connect(_on_cast_confirmed)
		cast_dialog.rings_changed.connect(_on_cast_rings)  # M5-8: the board lights the provinces in range and rings the target
		add_child(cast_dialog)
	move_child(cast_dialog, get_child_count() - 1)
	cast_dialog.show_for(orders, army_id, ritual)
	_raise_own_codex()


func close_cast_dialog() -> void:
	if cast_dialog != null and cast_dialog.visible:
		cast_dialog.close()


## M5-6: queues a cast order for the viewing faction. Returns "" or the rules' reason (also in the status line). A move
## given to the casting army is removed, and the status line says so.
func queue_cast(ritual: String, army_id: String, target: String, pay: String = CastOrder.GOLD, size: int = 0, target_army: String = "") -> String:
	var before := _orders_about()
	var reason := orders.queue_cast(ritual, army_id, target, pay, size, target_army)
	if reason.is_empty():
		GameAudio.sfx("sacrifice")
		status_text = "Ritual ordered: %s, cast before anyone moves; the army holds this turn." % \
			MagicRules.spell_name(ritual)
		status_text += _removed_text(orders.last_removed())
	else:
		status_text = reason
	_status_about(before, [about_army(army_id), about_province(target)])
	_orders_changed()
	return reason


func _on_cast_confirmed(ritual: String, army_id: String, target: String, pay: String, size: int, target_army: String = "") -> void:
	queue_cast(ritual, army_id, target, pay, size, target_army)


## M5-8 (§11.2): the cast dialog lights every province in the ritual's range (a gilt wash and a dashed ring) and rings the
## target chosen; an empty list clears them. The 3D board draws the same two sets through its own marks (cast_lit, cast_ringed).
func _on_cast_rings(lit: Array, chosen: String) -> void:
	for id in regions:
		regions[id].set_cast_mark(ProvinceRegion.CAST_RING if id == chosen and not chosen.is_empty() \
			else (ProvinceRegion.CAST_LIT if lit.has(id) else ProvinceRegion.CAST_NONE))
	if arrow_layer != null:
		arrow_layer.queue_redraw()
	_sync_board()


## The provinces the cast dialog lights (in the ritual's range), by id, and the one it rings: for the 3D board's marks.
func cast_lit() -> Dictionary:
	var out := {}
	for id in regions:
		if regions[id].cast_mark == ProvinceRegion.CAST_LIT:
			out[id] = true
	return out


func cast_ringed() -> Dictionary:
	var out := {}
	for id in regions:
		if regions[id].cast_mark == ProvinceRegion.CAST_RING:
			out[id] = true
	return out


## True while the cast dialog is open: a click on the board picks a lit province as the target (select_province asks).
func casting() -> bool:
	return cast_dialog != null and cast_dialog.visible


## " Removed, because they no longer pass: ..." for a list of removed-order lines, "" for none.
func _removed_text(lines: Array) -> String:
	if lines.is_empty():
		return ""
	return " Also removed, because they relied on what changed: %s" % " ".join(lines)


# --- what the last order result is about (#289) -----------------------------------------------------

## The subject keys a card and the last order result share (status_about): an army, a province, one queued order.
static func about_army(army_id: String) -> String:
	return "army:" + army_id


static func about_province(province_id: String) -> String:
	return "province:" + province_id


static func about_order(order) -> String:
	return "order:%d" % (order as Object).get_instance_id() if order is Object else ""


## Whether the last order result is about any of `about` (a card's own keys).
func status_is_about(about: Array) -> bool:
	for k in about:
		if not String(k).is_empty() and status_about.has(k):
			return true
	return false


## Every queued order, in orders() order, with the keys of what it is about: the order itself, its army, the province its mark
## stands in and a march's destination (OrderMarks). [{"order", "about"}]; [] without orders.
func _orders_about() -> Array:
	var out := []
	if orders == null:
		return out
	var marks := {}
	for m in OrderMarks.marks(orders):
		marks[int(m.index)] = m
	var list := orders.orders()
	for i in list.size():
		var keys := [about_order(list[i])]
		var m: Dictionary = marks.get(i, {})
		if not String(m.get("army", "")).is_empty():
			keys.append(about_army(String(m.army)))
		if list[i] is MusterOrder:  # ARM-1: a muster is about its other army and the army it forms too (their cards cancel it)
			for id in [String(list[i].to_army), orders.muster_forms(i)]:
				if not id.is_empty() and not keys.has(about_army(id)):
					keys.append(about_army(id))
		for k in ["place", "to"]:
			if not String(m.get(k, "")).is_empty():
				keys.append(about_province(String(m[k])))
		out.append({"order": list[i], "about": keys})
	return out


## Sets status_about after an order call: `named`, what the call was for (so a refusal shows where it was asked), and every order
## the call added or removed (`before` is _orders_about() from before it), with what each is about.
func _status_about(before: Array, named: Array) -> void:
	var about := named.duplicate()
	var now := _orders_about()
	for pair in [[before, now], [now, before]]:
		var others: Array = (pair[1] as Array).map(func(e): return e.order)
		for e in pair[0]:
			if not others.has(e.order):
				for k in e.about:
					if not about.has(k):
						about.append(k)
	status_about = about


## Keeps the ruler panel in step with set_state(): closed when the map changes player or turn, rebuilt
## otherwise.
func _follow_ruler_panel() -> void:
	if ruler_panel == null or not ruler_panel.visible:
		return
	if ruler_panel.viewing_faction_id != viewing_faction_id or ruler_panel.state == null \
			or ruler_panel.state.current_turn != state.current_turn or not RulerRules.has_rulers(state):
		close_ruler_panel()
		return
	ruler_panel.show_for(state, viewing_faction_id, orders if state.find_faction(viewing_faction_id) != null else null, seat_order())


## In the map preview the map's own codex sits above the panels it opens from.
func _raise_own_codex() -> void:
	if own_codex != null:
		move_child(own_codex, get_child_count() - 1)


## Selects a province and flashes its region so the eye finds it (e.g. from a turn report line).
func focus_province(province_id: String) -> void:
	select_province(province_id, false)  # the framing below is the one that counts
	if board != null:
		# M3a.1: the camera glides there, and the land flashes. Newcomer round 2: in the middle of the uncovered map (right of the card,
		# left of the Chronicle), at the default zoom, wherever the camera was.
		board.focus_on(province_id, false, board.framing_area() if board.has_method("framing_area") else Rect2())
	var region: ProvinceRegion = regions.get(province_id)
	if region and region.is_inside_tree():
		region.modulate = Color(1.6, 1.6, 1.6)
		create_tween().tween_property(region, "modulate", Color.WHITE, 0.6)


# --- the 3D board (M3a.1) -------------------------------------------------------------------------

## Draws the map as the 3D world `new_board` (a Board3D), or as the 2D regions again with null. The
## board fills the map view under the hover preview; the regions and the 2D arrows are hidden but kept,
## so every API, tooltip and mark still works through them.
func set_board(new_board: Control) -> void:
	_bind()
	if new_board == board:
		return
	if board != null and is_instance_valid(board):
		board.get_parent().remove_child(board)
		board.queue_free()
	board = new_board
	map_canvas.visible = board == null
	arrow_layer.visible = board == null
	_refresh_order_marks()
	lens_ui.refresh()  # UX-7: the lens legend names the 3D-only effects on the 2D map
	if board != null:
		map_view.add_child(board)
		map_view.move_child(board, 0)
		board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		board.map = self
		if board.has_signal("closeup_changed"):
			board.closeup_changed.connect(func(_pid): _show_details())
		if board.has_signal("ready_to_show"):
			board.ready_to_show.connect(_hang_board_pieces)
		_on_table_layout()
		_sync_board()
		if board.get("prepared") == true:
			_hang_board_pieces()


## The 3D board's overlay exists (its land is built): the Table places its playback bar, its caption and its close-up chip in the
## board's safe area, so nothing covers their buttons (UX-1, §1.3).
func _hang_board_pieces() -> void:
	if board == null or board.get("overlay") == null:
		return
	var overlay: Control = board.overlay
	overlay.hung = true
	hud.hang("playback", overlay.play_bar())
	hud.hang("caption", overlay.caption_panel())
	hud.hang("closeup", overlay.closeup_chip())


func _sync_board() -> void:
	if board != null:
		lens_host.feed_board(board)  # UX-1: the active lens (none yet) feeds the board before it syncs
		board.sync()


# --- layout ---------------------------------------------------------------------------------------

## Finds the scene's nodes, builds the Table over them and wires their signals, once.
func _bind() -> void:
	if map_view != null:
		return
	map_view = %MapView
	map_canvas = %MapCanvas
	_build_table()
	map_view.resized.connect(_fit_map)
	(map_view as ColorRect).color = SEA_DEEP
	map_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	map_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	map_canvas.draw.connect(_draw_links)
	map_view.gui_input.connect(_on_map_view_input)
	back_button.pressed.connect(_on_back_pressed)
	# Order arrows sit above the map canvas (same transform, see _fit_map) so regions don't hide them.
	arrow_layer = Control.new()
	arrow_layer.name = "OrderArrows"
	arrow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow_layer.size = MapLayout.board_size()
	arrow_layer.draw.connect(_draw_order_arrows)
	map_view.add_child(arrow_layer)
	order_marks_2d = OrderMarks2D.new()
	order_marks_2d.map = self
	map_view.add_child(order_marks_2d)
	# The move forecast of a hovered destination: two or three short lines and an "i" with the whole paragraph (UX-3). It no longer floats
	# over the board: the selection cards adopt it, under an army's actions and in the march strip.
	hover_panel = ForecastGlance.new()
	cards.adopt_forecast(hover_panel)
	_register_cancel_layers()


## UX-1: the Table. The HUD sits over the map view; the selection cards are its first floating piece and the selection host's
## presenter; the realm plaque's labels are the ones the old top bar had (the same names, tooltips and codex links).
func _build_table() -> void:
	hud = TableHud.new()
	hud.chronicle_toggled.connect(func(_open: bool): _update_gold_label())
	add_child(hud)
	faction_label = hud.faction_label
	gold_label = hud.gold_label
	turn_label = hud.turn_label
	faction_crest = hud.faction_crest
	faction_banner = hud.faction_banner
	faction_emblem = hud.faction_emblem
	hint_label = hud.hint_label
	back_button = hud.menu_button
	back_button.text = "Back to title"
	back_button.tooltip_text = TooltipText.plain("Back to title", "Leave the map preview for the title screen.")
	ruler_line = Button.new()
	ruler_line.name = "RulerLine"
	ruler_line.flat = true
	ruler_line.focus_mode = Control.FOCUS_NONE
	ruler_line.visible = false
	ruler_line.alignment = HORIZONTAL_ALIGNMENT_LEFT
	ruler_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ruler_line.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bare := StyleBoxEmpty.new()  # a line of text, not a button: no padding, so the plaque stays two lines tall
		bare.content_margin_left = 0
		bare.content_margin_right = 0
		bare.content_margin_top = 0
		bare.content_margin_bottom = 0
		ruler_line.add_theme_stylebox_override(state_name, bare)
	ruler_line.add_theme_color_override("font_color", UiPalette.TEXT_SECONDARY)
	ruler_line.add_theme_color_override("font_hover_color", UiPalette.GILT)
	ruler_line.pressed.connect(open_ruler_panel)
	hud.add_plaque_item(ruler_line)
	cards = SelectionCards.new()
	cards.map = self
	details = cards.details
	hud.set_floating("card", cards)
	selection_host.set_presenter(cards)
	hud.layout_changed.connect(_on_table_layout)
	# UX-4: the tray's tokens: a click focuses the order's place and opens its card, the cross (or a right-click) cancels it.
	hud.tray_slot().codex_opener = request_codex
	hud.tray_slot().order_pressed.connect(show_order)
	hud.tray_slot().order_cancelled.connect(cancel_order)
	lens_ui = LensUi.new(self)  # UX-7: registers the lenses with the host, the legend card and the Lenses button
	army_view = ArmyView.new(self)  # playtest note 1: the Armies button, the panel and its keys


## The Table's layers in the one cancel dispatcher (§1.4): the map screen's own modals, the selection card, the lens and the
## board's close-up. The game screen adds its overlays and the menu.
func _register_cancel_layers() -> void:
	# Modals the map screen owns: the codex of the map preview over the sacrifice dialog over the ruler panel; the cast dialog.
	ui_cancel.register("modal", func(): return own_codex != null and own_codex.visible, func(): own_codex.close(), 40)
	ui_cancel.register("modal", func(): return sacrifice_dialog != null and sacrifice_dialog.visible, close_sacrifice_dialog, 30)
	ui_cancel.register("modal", func(): return cast_dialog != null and cast_dialog.visible, close_cast_dialog, 30)
	ui_cancel.register("modal", func(): return ruler_panel != null and ruler_panel.visible, close_ruler_panel, 20)
	# UX-3 (§3.3): the march strip's Esc. Newcomer round 14 (ticket 17, t22): an army just picked (its march armed, the two-click move)
	# with a march forecast in its card is a march being aimed too: Esc, pressed to drop the forecast, closed the whole card, and the next
	# click, aimed at the card, fell through to the board and opened an enemy capital's card far away. Esc drops the forecast and the
	# armed march; the card stays (a second Esc closes it).
	ui_cancel.register("march", func(): return cards.marching or (move_armed() and hover_panel != null and hover_panel.visible), func():
		if cards.marching:
			cards.end_march()
		disarm_move()
		clear_preview())
	army_setup = ArmySetup.attach(self)  # over the map and the Table, and on the modal layer
	ui_cancel.register("card", func(): return cards.visible, dismiss_selection_card)
	ui_cancel.register("lens", func(): return not lens_host.active_id().is_empty(), lens_host.clear)
	ui_cancel.register("closeup", func(): return board != null and String(board.closeup) != "", func(): board.exit_closeup())
	lens_host.active_changed.connect(func(_id): _sync_board())


## Scales the design-space canvas to fit the board's framing area (the safe area right of the card column), centred, keeping
## its aspect ratio: every province of the 2D map stays in view and clear of the plaques, the card and the tray.
func _fit_map() -> void:
	if map_view.size.x <= 0 or map_view.size.y <= 0 or arrow_layer == null:
		return
	var avail := hud.framing_area()
	var board := MapLayout.board_size()  # ticket 08: each map has its own board (Noonfork's is nearly square)
	arrow_layer.size = board
	var s: float = min(avail.size.x / board.x, avail.size.y / board.y)
	map_canvas.scale = Vector2(s, s)
	map_canvas.position = avail.position + (avail.size - board * s) / 2.0
	_apply_board_text_floor()
	arrow_layer.scale = map_canvas.scale
	arrow_layer.position = map_canvas.position
	if order_marks_2d != null:
		order_marks_2d.place()


## UI-FIT (#237): the 2D map's text never draws below the 12 px floor (UiPalette.SCREEN_FLOOR_PX, in the window's own pixels): the
## canvas is scaled down to fit the framing area (to 0.42 with the Chronicle open at 125%, where "3 units" drew at 7 px), so each plate's
## text is set at least as big as the floor over the canvas scale and the window's own scale.
func _apply_board_text_floor() -> void:
	var drawn := map_canvas.scale.x * _window_px_per_logical()
	var px := int(ceil(UiPalette.SCREEN_FLOOR_PX / maxf(drawn, 0.01)))
	if px == board_text_floor:
		return
	board_text_floor = px
	for id in regions:
		(regions[id] as ProvinceRegion).set_text_floor(board_text_floor)
	if order_marks_2d != null:
		order_marks_2d.place.call_deferred()  # UI-CLUTTER (#238): once the plates' text has its new size, the marks go round it


## How many of the window's own pixels a logical pixel is: 1.25 at 125%, 0.8 in a 1280x720 window (the project's 1600x900 stretched).
func _window_px_per_logical() -> float:
	var w := get_window() if is_inside_tree() else null
	var logical := get_viewport_rect().size if is_inside_tree() else Vector2.ZERO
	if w == null or logical.x <= 0.0:
		return 1.0
	return float(w.size.x) / logical.x


## The Table moved (a new window size, the Chronicle opening): the 2D map and the 3D board's whole-map framing follow the framing
## area, and the board's playback bar, caption and close-up chip are hung in the Table's layout.
func _on_table_layout() -> void:
	_fit_map()
	if board != null and board.has_method("set_fit_rect") and hud.has_layout():
		board.call("set_fit_rect", hud.framing_area())


## The board under the regions: sea and shallows, the landmass with its inked coast and land bridges,
## the roads between neighbouring provinces, and each province's drop shadow.
func _draw_links() -> void:
	if state == null:
		return
	var links := road_links()
	_draw_waves(links)
	# Shallows, then the coast keyline, then the land: each layer is opaque, so overlaps never show.
	for i in SHALLOW_GROW.size():
		var colour: Color = SEA_DEEP.lerp(SEA, 0.55 + 0.45 * i)
		_draw_land_layer(links, SHALLOW_GROW[i], LAND_BRIDGE * (2.3 - 0.5 * i), colour, null)
	_draw_land_layer(links, LAND_GROW + 0.04, LAND_BRIDGE + 8.0, UiPalette.MAP_INK, null)
	_draw_land_layer(links, LAND_GROW, LAND_BRIDGE, LAND_TINT, Art.terrain("plains"))
	for l in links:
		map_canvas.draw_line(l[0], l[1], Color(UiPalette.MAP_INK, 0.85), 11.0, true)
		map_canvas.draw_line(l[0], l[1], ROAD.darkened(0.08), 6.0, true)
		map_canvas.draw_dashed_line(l[0], l[1], ROAD.lightened(0.3), 2.0, 9.0, true)
	for p in state.provinces:
		if MapLayout.has_position(p.id):
			var shadow := MapLayout.region_polygon(p.id, MapLayout.position_of(p.id) + Vector2(4, 7), MapLayout.radius_of(p))
			map_canvas.draw_colored_polygon(shadow, Color(UiPalette.KEYLINE_INK, 0.42))


## Every road between two placed provinces once, as [from, to] in design space.
func road_links() -> Array:
	var out := []
	if state == null:
		return out
	for p in state.provinces:
		for n in p.neighbors:
			if p.id < n and MapLayout.has_position(p.id) and MapLayout.has_position(n):
				out.append([MapLayout.position_of(p.id), MapLayout.position_of(n)])
	return out


## One layer of the landmass: every province grown by `grow`, and a band `bridge` wide along every road,
## in `colour` (multiplying `texture`, tiled across the board, when there is one).
func _draw_land_layer(links: Array, grow: float, bridge: float, colour: Color, texture: Texture2D) -> void:
	var shapes := []
	for p in state.provinces:
		if MapLayout.has_position(p.id):
			shapes.append(MapLayout.region_polygon(p.id, MapLayout.position_of(p.id), MapLayout.radius_of(p) * grow))
	for l in links:
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var n := (b - a).normalized().orthogonal() * bridge / 2.0
		shapes.append(PackedVector2Array([a + n, b + n, b - n, a - n]))
	for poly: PackedVector2Array in shapes:
		if texture == null:
			map_canvas.draw_colored_polygon(poly, colour)
			continue
		var uvs := PackedVector2Array()
		for pt in poly:
			uvs.append(pt / LAND_TILE)
		map_canvas.draw_colored_polygon(poly, colour, uvs, texture)


## Small cel wave marks on the open sea, on a jittered grid that keeps clear of the land. Deterministic,
## so the board never shimmers between redraws.
func _draw_waves(links: Array) -> void:
	var colour := Color(SEA.lightened(0.25), 0.45)
	for gx in range(-8, 26):
		for gy in range(-4, 16):
			var h := absi(hash(Vector2i(gx, gy)))
			var at := Vector2(gx * 52.0 + float(h % 23), gy * 46.0 + float((h / 23) % 19))
			if (gx + gy) % 2 == 0 or not _open_sea(at, links):
				continue
			var r := 7.0 + float(h % 4)
			map_canvas.draw_arc(at, r, PI * 1.15, PI * 1.85, 8, colour, 2.0, true)
			map_canvas.draw_arc(at + Vector2(r * 1.25, 0), r, PI * 1.15, PI * 1.85, 8, colour, 2.0, true)


func _open_sea(at: Vector2, links: Array) -> bool:
	for p in state.provinces:
		if MapLayout.has_position(p.id) and at.distance_to(MapLayout.position_of(p.id)) < MapLayout.radius_of(p) * 1.95:
			return false
	for l in links:
		if Geometry2D.get_closest_point_to_segment(at, l[0], l[1]).distance_to(at) < LAND_BRIDGE * 1.4:
			return false
	return true


# --- the realm plaque -----------------------------------------------------------------------------

## Newcomer round 2: the key back to your capital, in the realm plaque's tooltip (and the ? panel's list, ControlsHelp).
const CAPITAL_KEY_HELP := "Press C (or Home) to bring the map back to your capital."

## The realm plaque (top left): the viewing faction's banner and name, its gold with the income, the turn and, in a game with
## rulers, the ruler and its kept power. Every number keeps its breakdown tooltip and its codex link.
func _update_realm_plaque() -> void:
	var f := state.find_faction(viewing_faction_id)
	var seats := seat_order()
	var seat := seats.find(viewing_faction_id)
	faction_label.text = f.faction_name if f else "Spectator"
	faction_label.add_theme_color_override("font_color", UiPalette.owner_color(state, viewing_faction_id, seats).lightened(0.25))
	faction_label.tooltip_text = ""
	CodexLink.detach(faction_label)
	faction_emblem.seat = seat
	faction_emblem.visible = f != null and seat >= 0
	faction_banner.texture = Art.banner(viewing_faction_id) if f else null
	faction_crest.visible = f != null
	if f:
		var colour := "" if seat < 0 else " You are Player %d: your provinces and armies are drawn in %s, with a %s emblem." % [
			seat + 1, UiPalette.seat_color_name(seat), SeatEmblem.shape_of(seat)]
		var fog_line := " Fog of war is on: you see exactly only your own land and armies, the rest roughly or as you last saw it." \
			if FogView.active(state) else ""
		faction_label.tooltip_text = TooltipText.plain("You are playing %s" % faction_label.text,
			"The map, gold and forecasts are shown from this faction's point of view.%s%s %s" % [colour, fog_line, CAPITAL_KEY_HELP])
		CodexLink.attach(faction_label, TooltipText.codex_for("faction"), request_codex)
	# Without a faction (game over, spectator) the gold label is hidden, so the plaque has no empty gap.
	gold_label.visible = f != null
	if f:
		_update_gold_label()
	else:
		gold_label.text = ""
		gold_label.tooltip_text = ""
		CodexLink.detach(gold_label)
	# Breakdown.turn is 1-based like every turn players see: its title is the label.
	var t := Breakdown.turn(state)
	turn_label.text = String(t.title)
	turn_label.tooltip_text = TooltipText.from_breakdown(t)
	CodexLink.attach(turn_label, TooltipText.codex_for("turn", t), request_codex)
	_update_ruler_line(f)


## The ruler line of the realm plaque: "King Corvane I · 6 kept" with the kept power's breakdown, and a click opens the Ruler
## panel. Only in a game with rulers, for a faction that has a ruler (a spectator's plaque has none).
func _update_ruler_line(f: Faction) -> void:
	var has := f != null and RulerRules.has_rulers(state) and f.has_ruler()
	ruler_line.visible = has
	CodexLink.detach(ruler_line)
	if not has:
		ruler_line.text = ""
		ruler_line.tooltip_text = ""
		return
	var kept := Breakdown.kept_power(state, viewing_faction_id)
	ruler_line.text = "%s · %d kept" % [RulerRules.current_name(state, viewing_faction_id), RulerRules.kept_power(state, viewing_faction_id)]
	ruler_line.tooltip_text = "%s\n\n%s" % [TooltipText.from_breakdown(kept), TooltipText.wrap_text("Click to open the Ruler panel: every number of your ruler and the enemy's, and the mandates each side has.")]
	CodexLink.attach(ruler_line, "ruler", request_codex)


# --- orders (issue #6) ----------------------------------------------------------------------------

## Queues a move for the viewing faction. Returns "" or the rules' reason (also shown in the panel).
func queue_move(army_id: String, to_province: String) -> String:
	var before := _orders_about()
	var reason := orders.queue_move(army_id, to_province)
	status_text = reason if not reason.is_empty() else "Move ordered: it marches when the turn ends. Its tray token's cross takes it back."
	if reason.is_empty() and not orders.last_relief.is_empty():  # M3c: the garrison comes out to join the relief
		var place := state.find_province(to_province).name
		status_text = "Relief ordered into %s; the whole garrison comes out to fight beside it: %s." % [
			place, RulerRules._and_list(SiegeRules.garrison(state, to_province).map(func(a): return TurnReportText.army_name(state, a.id)))]
	elif reason.is_empty() and orders.siege_kind(army_id, to_province) == "besiege":
		# Short enough for the card's two status lines (newcomer round 1 found Storm only on turn 21): no battle, and where Storm is.
		status_text = siege_status(to_province)
	_status_about(before, [about_army(army_id), about_province(to_province)])  # a refusal shows on the province clicked too
	_order_sound(reason, "march")
	_march_ordering = true
	_orders_changed()
	_march_ordering = false
	return reason


## Newcomer round 17: four armies in one province bound for the same place were four rounds of find, select and order. Sends every army
## standing with `army_id` after it (OrdersController.stack_beside), each with an order of its own. Returns how many went.
func march_stack(army_id: String) -> int:
	var to := orders.march_target(army_id)
	if to.is_empty():
		return 0
	var before := _orders_about()
	var about := [about_army(army_id), about_province(to)]
	var sent := 0
	var refused := ""
	var rode := false
	for id in orders.stack_beside(army_id, to):
		var why := orders.queue_move(id, to)
		if why.is_empty():
			sent += 1
			rode = rode or not orders.ruler_rode.is_empty()
			about.append(about_army(id))
		else:
			refused = why
	status_text = "%s ordered to %s too, each with its own order." % [TooltipText.count(sent, "more army", "more armies"),
		state.find_province(to).name] if refused.is_empty() else refused
	if rode and refused.is_empty():
		status_text += " Your ruler leads one of them and marches with it."
	_status_about(before, about)
	_order_sound(refused, "march")
	_march_ordering = true
	_orders_changed()
	_march_ordering = false
	return sent


## The card's status line after a march onto a rival's walls, as the fort's Storm now tick stands. Newcomer round 8 (t12): with Storm now
## already ticked (the tray said "Storm Ashgate"), a second march there still read "Siege ordered ... tick Storm now above".
func siege_status(province_id: String) -> String:
	var place := state.find_province(province_id).name
	if orders.storm_index(province_id) >= 0:
		return "Storm ordered: this army joins the storm of %s when the turn ends. Untick Storm now to wait instead." % place
	return "Siege ordered at %s: no battle. Tick Storm now to fight." % place


## ARM-1: queues a muster (a split, a transfer, a merge or a swap of commanders between your armies in one province). Returns ""
## or the rules' reason, which is the forecast's own (MusterForecast.refusal), also shown on the card.
func queue_muster(order: MusterOrder) -> String:
	var before := _orders_about()
	var reason := orders.queue_muster(order)
	if reason.is_empty() and order.kind == MusterOrder.MERGE:
		# Newcomer round 2: the merged army couldn't march that turn, and nothing said so.
		var into := TurnReportText.army_name(orders.view_state(), order.to_army, viewing_faction_id)
		# Playtest note 10 (12-22): merged at once, and said so: it read "can't march on its own this turn", as if a turn were lost.
		# Players, round 1 (Clans, t4): "everyone goes", and the Warchief stood there alone: an army that has a leader (its own, or the
		# ruler it stands with) takes the fighters and leaves the commander.
		var stays: Army = orders.view_state().find_army(order.from_army)
		var said := "press March and everyone goes" if stays == null or stays.commander == null else "%s stays: that army has a leader" % stays.commander.type.name
		status_text = "Merged into %s: %s.%s" % [into, said, _removed_text(orders.last_removed())]  # short: it must fit the status slot's two lines
	elif reason.is_empty():
		status_text = "%s %s Cancel muster undoes it.%s" % [
			orders.order_text(orders.orders().size() - 1), _after_muster(order), _removed_text(orders.last_removed())]
	else:
		status_text = reason
	var armies := [order.from_army, order.to_army]
	if reason.is_empty():
		armies.append(orders.muster_forms(orders.orders().find(order)))  # the army a split forms
	_status_about(before, armies.filter(func(id): return not String(id).is_empty()).map(func(id): return about_army(String(id))))
	_order_sound(reason, "")
	_orders_changed()
	return reason


## What the army that gained by a split, a transfer or a swap can do now. 12-30: "The new army can march now" was said of five Spearmen
## sent to a garrison nobody leads, which can't.
func _after_muster(order: MusterOrder) -> String:
	var formed: String = orders.muster_forms(orders.orders().find(order))
	var view := orders.view_state()
	var army := view.find_army(formed if not formed.is_empty() else order.to_army)
	var who := "The new army" if not formed.is_empty() else "That army"
	if army != null and not Forecast.may_march(view, army):
		return "Nobody leads %s, so it holds until somebody does." % who.to_lower()
	return "%s can march now." % who


## Queues one recruit at the capital. Returns "" or the rules' reason (also shown in the panel).
func queue_recruit(unit_type_id: String) -> String:
	var before := _orders_about()
	var forms := new_army_from_recruit(unit_type_id, "")
	var reason := orders.queue_recruit(unit_type_id)
	status_text = _gold_sum(reason) if not reason.is_empty() else "Recruit ordered: it joins your armies at your capital when the turn ends."
	if reason.is_empty() and not forms.is_empty():
		status_text = "Recruit ordered: it forms %s." % forms
	var f := state.find_faction(viewing_faction_id)
	_status_about(before, [about_province(f.capital)] if f != null else [])
	_order_sound(reason, "recruit")
	_orders_changed()
	return reason


## Newcomer round 10 (T2: "recruits became a separate army with no commander, and nothing said so"): when a recruit of `unit_type_id`
## at `at` ("" the capital, or a fort) would stand alone there after this turn's marches (Forecast.recruit_at's "joins" is empty), the
## new army it forms, in words: "a new army, the Crown's 13th, at Crownkeep", or "a new army at Crownkeep" when its number can't be told yet (a muster or
## a new army elsewhere this turn takes numbers too). "" when it joins an army, for the ruler's recruits and a siege engine.
func new_army_from_recruit(unit_type_id: String, at: String) -> String:
	if orders == null or state == null or at == RecruitOrder.AT_RULER:
		return ""
	var view := orders.view_state()
	var list := orders.orders()
	var fc := Forecast.recruit_at(view, viewing_faction_id, unit_type_id, at, list)
	if not bool(fc.ok) or not String(fc.joins).is_empty() or String(fc.fort).is_empty():
		return ""
	var ut: UnitType = TurnResolver.recruitable_type(view.find_faction(viewing_faction_id), unit_type_id, view)
	if ut == null or SiegeRules.is_engine(ut):
		return ""
	var p := view.find_province(String(fc.fort))
	if p == null:
		return ""
	var f := view.find_faction(viewing_faction_id)
	var sure := not list.any(func(o): return o is MusterOrder)
	for o in list:
		if o is RecruitOrder and not o.is_with_ruler() and SiegeRules.recruit_place(view, f, TurnResolver.recruit_at(view, f, o)) != p.id:
			sure = false  # recruits elsewhere may form an army first and take the next number
	if not sure:
		return "a new army at %s" % p.name
	var n := int(view.next_army_ids.get(viewing_faction_id, 1))
	while view.find_army("%s-%d" % [viewing_faction_id, n]) != null:
		n += 1
	return "a new army, %s, at %s" % [TurnReportText.army_name(view, "%s-%d" % [viewing_faction_id, n], viewing_faction_id), p.name]


## Queues `n` recruits of `unit_type_id` at `at` (RecruitOrder.at: AT_CAPITAL, a fort's id, or AT_RULER), one RecruitOrder each, as
## that many clicks would (the recruit row's "+5" and "Max": newcomer rounds 1 and 2 clicked once per unit). It stops at the first
## the rules refuse. Returns how many were queued; status_text says how many and, when it stopped short, why.
## Players, round 1 (two of three, t8 and t9: "Leads 10/6 units: nothing warned me when I pressed Max 4"): what the recruits ordered at `at`
## do to the army they join, when they take it past what its leader commands: "The Crown's 1st will lead 12 of 6 units: -3 morale." or "".
func over_command_words(unit_type_id: String, at: String) -> String:
	if orders == null or state == null or at == RecruitOrder.AT_RULER or not OfficerRules.in_play(state):
		return ""
	var view := orders.view_state()
	var fc := Forecast.recruit_at(view, viewing_faction_id, unit_type_id, at, [])
	var into: Army = view.find_army(String(fc.get("joins", "")))
	if into == null:
		return ""
	var c := OfficerRules.armies_command(view, [into, OfficerRules.leading_ruler(view, into)] if OfficerRules.leading_ruler(view, into) != null else [into])
	var f := view.find_faction(viewing_faction_id)
	var coming := 0
	for o in orders.orders():
		if o is RecruitOrder and not o.is_with_ruler() and TurnResolver.recruit_at(view, f, o) == TurnResolver.recruit_at(view, f, RecruitOrder.new(unit_type_id, at)):
			var ut: UnitType = TurnResolver.recruitable_type(f, o.unit_type_id, view)
			if ut != null and not ut.is_commander and not SiegeRules.is_engine(ut):
				coming += 1
	var units := int(c.units) + coming
	var morale := OfficerRules.overstretch_of(units, int(c.command))
	if coming == 0 or morale >= 0:
		return ""
	return "%s will lead %d of %d units: %d morale." % [RulerRules._cap(TurnReportText.army_name(view, into.id, viewing_faction_id)), units, int(c.command), morale]


func queue_recruits(unit_type_id: String, at: String, n: int) -> int:
	if n <= 0:
		return 0
	var before := _orders_about()
	var forms := new_army_from_recruit(unit_type_id, at)
	var done := 0
	var reason := ""
	for i in n:
		reason = orders.queue_recruit_with_ruler(unit_type_id) if at == RecruitOrder.AT_RULER else orders.queue_recruit(unit_type_id, at)
		if not reason.is_empty():
			break
		done += 1
	var f := state.find_faction(viewing_faction_id)
	var place: Province = state.find_province(at) if at != RecruitOrder.AT_RULER else null
	var ruler := RulerRules.ruler_army(state, viewing_faction_id) if at == RecruitOrder.AT_RULER else null
	var where := RulerRules.current_name(state, viewing_faction_id) if ruler != null else (place.name if place != null else (
		state.find_province(f.capital).name if f != null and state.find_province(f.capital) != null else "your capital"))
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id, state) if f != null else null
	var what := TooltipText.unit_count(done, ut.name if ut != null else unit_type_id)  # "1 Spearman", "3 Spearmen"
	if done == 0:
		status_text = _gold_sum(reason)
	else:
		status_text = ("Recruits ordered: %s %s %s when the turn ends." % [what, "joins" if done == 1 else "join", where]) if ruler != null \
			else ("Recruits ordered: %s %s you at %s when the turn ends." % [what, "joins" if done == 1 else "join", where])
		if ruler == null and not forms.is_empty():
			status_text = "Recruits ordered: %s %s %s." % [what, "forms" if done == 1 else "form", forms]
		var over := over_command_words(unit_type_id, at)
		if not over.is_empty():
			status_text = "Ordered: %s. %s" % [what, over]
		if done < n and not reason.is_empty():
			status_text += " The next: %s" % _gold_sum(reason)
	var about := [about_army(ruler.id), about_province(ruler.location)] if ruler != null else [about_province(place.id if place != null else (f.capital if f != null else ""))]
	_status_about(before, about)
	_order_sound(reason if done == 0 else "", "recruit")
	_orders_changed()
	return done


## Queues one recruit with the ruler (Warband Muster). Returns "" or the rules' reason.
func queue_recruit_with_ruler(unit_type_id: String) -> String:
	var before := _orders_about()
	var reason := orders.queue_recruit_with_ruler(unit_type_id)
	status_text = _gold_sum(reason) if not reason.is_empty() else "Recruit ordered: it joins %s at the turn's end, if you hold that province." % \
		RulerRules.current_name(state, viewing_faction_id)
	var ruler := RulerRules.ruler_army(state, viewing_faction_id)
	_status_about(before, [about_army(ruler.id), about_province(ruler.location)] if ruler != null else [])
	_order_sound(reason, "recruit")
	_orders_changed()
	return reason


## M3c S-3: queues one recruit at the fort `at` ("" for the capital). Returns "" or the rules' reason.
## Ticket 02: queues last turn's recruits at `at` again, unit type by unit type, through queue_recruits (so each is checked as a click
## would be and the status line says what was ordered). The number of units ordered.
func repeat_last_recruits(at: String) -> int:
	var total := 0
	for r in orders.last_turn_recruits(at):
		total += queue_recruits(String(r.unit_type), at, int(r.n))
	return total


func queue_recruit_at(unit_type_id: String, at: String) -> String:
	var before := _orders_about()
	var forms := new_army_from_recruit(unit_type_id, at)
	var reason := orders.queue_recruit(unit_type_id, at)
	var place := state.find_province(at)
	status_text = _gold_sum(reason) if not reason.is_empty() else "Recruit ordered: it joins your armies at %s when the turn ends." % (
		place.name if place != null else "your capital")
	if reason.is_empty() and not forms.is_empty():
		status_text = "Recruit ordered: it forms %s." % forms
	var over := over_command_words(unit_type_id, at) if reason.is_empty() else ""
	if not over.is_empty():
		status_text = "Recruit ordered. %s" % over
	var f := state.find_faction(viewing_faction_id)
	_status_about(before, [about_province(place.id if place != null else (f.capital if f != null else ""))])
	_order_sound(reason, "recruit")
	_orders_changed()
	return reason


## 12-22 (province defense): queues a Defend order for `province_id` (the province card's Raise defense). "" or the reason.
## 12-23: gives (or takes back) the order to begin the Ascension.
func toggle_rite() -> String:
	var at := orders.rite_index()
	if at >= 0:
		cancel_order(at)
		return ""
	var before := _orders_about()
	var reason := orders.queue_rite()
	status_text = "%s begins when this turn ends, if your ruler still stands there." % RulerRules._cap(RiteRules.rite_name(viewing_faction_id)) if reason.is_empty() else reason
	_status_about(before, [])
	_order_sound(reason, "")
	_orders_changed()
	return reason


## 12-30 (dens): sends the den at `from` to raid `to`, or takes it back when that is what it is doing already. "" or the reason.
func toggle_raid(from: String, to: String) -> String:
	var at := orders.raid_index(from)
	if at >= 0:
		var same: bool = orders.orders()[at].to == to
		cancel_order(at)
		if same:
			return ""
	var before := _orders_about()
	var reason := orders.queue_raid(from, to)
	status_text = "Ordered: the den at %s raids %s and is home the same turn." % [state.find_province(from).name, state.find_province(to).name] if reason.is_empty() else reason
	_status_about(before, [about_province(from), about_province(to)])
	_order_sound(reason, "march")
	_orders_changed()
	return reason


## 12-31 (the wax economy): gives the order, or takes it back when it is given already. "" or the reason.
func toggle_wax(action: String, army_id: String, province_id: String = "") -> String:
	var at := orders.wax_index(action, army_id, province_id)
	if at >= 0:
		cancel_order(at)
		return ""
	var before := _orders_about()
	var reason := orders.queue_wax(action, army_id, province_id)
	var army := orders.view_state().find_army(army_id)
	var place: String = province_id if not province_id.is_empty() else (army.location if army != null else "")
	status_text = "Ordered: %s." % OrderBook.short_text(orders.view_state(), viewing_faction_id, WaxOrder.new(action, army_id, province_id)) if reason.is_empty() else reason
	_status_about(before, [] if place.is_empty() else [about_province(place)])
	_order_sound(reason, "")
	_orders_changed()
	return reason


func queue_defend(province_id: String) -> String:
	var before := _orders_about()
	var reason := orders.queue_defend(province_id)
	if reason.is_empty():
		var p := state.find_province(province_id)
		status_text = "Defense raised at %s: %s %d next turn." % [p.name, DefenseData.levy_name(viewing_faction_id), DefenseRules.next_level(state, p, 1)]
	else:
		status_text = reason
	_status_about(before, [about_province(province_id)])
	_order_sound(reason, "")
	_orders_changed()
	return reason


## M3c S-3: queues a Fortify order for `province_id` (the fort panel's Fortify or Upgrade). "" or the reason.
func queue_fortify(province_id: String) -> String:
	var before := _orders_about()
	var reason := orders.queue_fortify(province_id)
	if reason.is_empty():
		var fc := orders.fortify_preview(province_id)
		status_text = "Fortify ordered: %s at %s, up at the end of turn %d if no enemy is there." % [
			SiegeRules.fort_phrase(int(fc.level)), state.find_province(province_id).name, int(fc.stands)]
	else:
		status_text = _gold_sum(reason)
	_status_about(before, [about_province(province_id)])
	_order_sound(reason, "")
	_orders_changed()
	return reason


## M3c S-3: the Storm toggle (fort panel, or Storm now on a move): storm `province_id` this turn, or wait.
func set_storm(province_id: String, on: bool) -> String:
	var before := _orders_about()
	var reason := orders.set_storm(province_id, on)
	var place := state.find_province(province_id).name
	if reason.is_empty():
		status_text = ("Storm ordered: your armies attack %s's garrison when the turn ends." if on \
			else "Storm cancelled: your armies wait at %s, and the walls keep dropping.") % place
		if not on:
			status_text += _removed_text(orders.last_removed())
	else:
		status_text = reason
	var about := [about_province(province_id)]
	var list := orders.orders()
	for i in list.size():  # the marches into the fort, whose Storm now toggle this is (on their card and their army's)
		if orders.storm_target(i) == province_id:
			about.append_array([about_order(list[i]), about_army(String(list[i].army_id))])
	_status_about(before, about)
	_order_sound(reason, "")
	_orders_changed()
	return reason


## M3c S-3: a Sally tick: `army_id` comes out of its besieged fort this turn (on), or stays inside.
func set_sally(army_id: String, on: bool) -> String:
	var before := _orders_about()
	var reason := orders.set_sally(army_id, on)
	var name := TurnReportText.army_name(state, army_id)
	if reason.is_empty():
		status_text = ("Sally ordered: %s comes out to fight the siege lines when the turn ends." if on \
			else "%s stays inside the walls.") % (name if on else RulerRules._cap(name))
	else:
		status_text = reason
	var inside := board_army(army_id)
	_status_about(before, [about_army(army_id)] + ([about_province(inside.location)] if inside != null else []))  # its fort's panel
	_order_sound(reason, "")
	_orders_changed()
	return reason


## Sends the road move at `index` through its next legal province (King's Roads).
func change_via(index: int) -> void:
	var before := _orders_about()
	var about: Array = before[index].about if index >= 0 and index < before.size() else []
	var reason := orders.change_via(index)
	status_text = reason if not reason.is_empty() else "Road move changed: it goes the other way now, last in your orders."
	_status_about(before, about)  # the same order, at the end of the list now
	_order_sound(reason, "")
	_orders_changed()


func cancel_order(index: int) -> void:
	var before := _orders_about()
	var about: Array = before[index].about if index >= 0 and index < before.size() else []  # the order's card, its army's, its places'
	var meant := orders.cancel_warning(index, true)  # newcomer round 13 (t15): a merge cancelled says what that leaves behind
	var reason := orders.cancel(index)
	status_text = reason if not reason.is_empty() else (meant if not meant.is_empty() else "Order cancelled.") + _removed_text(orders.last_removed())
	_status_about(before, about)
	if reason.is_empty():
		GameAudio.sfx("order_cancelled")
	_orders_changed()


## Playtest note 8: a refusal for want of gold says its arithmetic after the rules' sentence: "Knights cost 20 gold, but you only have 7
## gold left. (47 − 40 queued = 7 left.)" Any other reason is returned as it is.
func _gold_sum(reason: String) -> String:
	if orders == null or not reason.contains("gold left") or int(orders.spendable().queued) <= 0:
		return reason
	return "%s (%s.)" % [reason, orders.spendable_sum()]


## The realm plaque's gold: what you hold, or, once orders of yours take gold, what is left to spend first ("Gold 7 left of 47"), the
## moment an order is queued or cancelled. The gold is not gone until the turn ends, so the treasury stays in the line.
var told: GameState = null  ## while a turn plays out on the board: the viewer's view from before it, which the realm plaque and the Magic chip keep


## Players, round 1 (all three): the plaque gave the turn away: "+21 per turn" before the battle that won the land was shown, "0 mages" before
## the ruler fell. It keeps last turn's numbers until the playback ends (null).
func set_told(before: GameState) -> void:
	told = before
	_update_gold_label()
	if state != null and ruler_line != null and ruler_line.visible:
		var st := told if told != null else state
		if st.find_faction(viewing_faction_id) != null and st.find_faction(viewing_faction_id).has_ruler():
			ruler_line.text = "%s · %d kept" % [RulerRules.current_name(st, viewing_faction_id), RulerRules.kept_power(st, viewing_faction_id)]


const GOLD_LINES := 26  ## the most the gold hover shows: a large realm's provinces are a line each


func _update_gold_label() -> void:
	if told != null and gold_label != null and told.find_faction(viewing_faction_id) != null:
		var was := Breakdown.gold(told, viewing_faction_id)
		gold_label.text = "Gold %d   (+%d per turn)" % [told.find_faction(viewing_faction_id).gold, was.total - told.find_faction(viewing_faction_id).gold]
		gold_label.tooltip_text = TooltipText.from_breakdown(was)
		return
	var f := state.find_faction(viewing_faction_id) if state != null else null
	if f == null or gold_label == null:
		return
	var g := Breakdown.gold(state, viewing_faction_id)
	var income: int = g.total - f.gold
	var spend: Dictionary = orders.spendable() if orders != null and orders.faction_id == viewing_faction_id else {"queued": 0}
	if int(spend.queued) > 0:
		# 12-23 (the play branch): with the Chronicle open the top bar is narrower, and this longer line ran under the rivals' plaque
		# and cut the ruler's line off. There it drops "per turn"; the hover has the whole sum either way.
		var narrow: bool = hud != null and hud.chronicle_open
		gold_label.text = ("Gold %d left of %d   (+%d)" if narrow else "Gold %d left of %d   (+%d per turn)") % [int(spend.left), int(spend.treasury), income]
		gold_label.tooltip_text = TooltipText.plain("Gold left to spend this turn", "%s: your queued orders take their gold when the turn ends." % orders.spendable_sum()) \
			+ "\n\n" + TooltipText.from_breakdown(g)
	else:
		gold_label.text = "Gold %d   (+%d per turn)" % [f.gold, income]
		gold_label.tooltip_text = TooltipText.from_breakdown(g)
	var candle := WaxRules.candle_ahead(state, viewing_faction_id, (int(spend.left) if int(spend.queued) > 0 else f.gold) + income)  # 12-31
	if not candle.is_empty():
		gold_label.text = "%s   %s" % [gold_label.text.replace(" per turn", ""), candle.line]
		gold_label.tooltip_text = "%s\n%s\n\n%s" % [candle.tip, WaxRules.candle_tip(state), gold_label.tooltip_text]
	# the sum, and what keeping the armies costs; the rules behind it are the codex page's. It ran off the bottom of the screen (players, round 4)
	gold_label.tooltip_text = TooltipText.capped(gold_label.tooltip_text, GOLD_LINES)
	CodexLink.attach(gold_label, TooltipText.codex_for("gold", g), request_codex)  # the hover ends with its codex entry, whichever it is


## An accepted order (`reason` empty): order_queued, then `follow` (march, recruit) just after it.
func _order_sound(reason: String, follow: String) -> void:
	if not reason.is_empty():
		return
	GameAudio.sfx("order_queued")
	if not follow.is_empty():
		GameAudio.sfx(follow, 0.12)


func _orders_changed() -> void:
	if not _march_ordering:
		disarm_move()  # newcomer round 10 (t16): an order that is not a march ends picking one
	if arrow_layer:
		arrow_layer.queue_redraw()
	clear_preview()
	_follow_vanished_army()
	_update_gold_label()  # playtest note 8: the gold left to spend, at once
	_show_mustered_badges()
	_update_map_marks()
	_show_details()
	if ruler_panel != null and ruler_panel.visible:
		ruler_panel.refresh()  # a queued or cancelled sacrifice shows there
	_sync_board()
	_refresh_order_marks()
	orders_changed.emit()


## Playtest notes 4 and 10 (12-22): the 2D map's army badges follow the queued musters, as the 3D board's plates do: a merged army is one
## badge at once, a split two (ProvinceRegion.show_own_armies; only the viewer's own badges change).
func _show_mustered_badges() -> void:
	if state == null or viewing_faction_id.is_empty():
		return
	var board := board_state()
	var seats := seat_order()
	for id in regions:
		var region := regions[id] as ProvinceRegion
		if region != null and region.show_own_armies(board, seats, viewing_faction_id):
			region._apply_text_floor()  # the new badges take the board's least text size (UI-FIT)


## Newcomer round 2 (turn 19): "Merge all" merged the selected army into its partner, the army was gone from the board those orders
## leave, and its card closed under the pointer; the player's next click, where March had been, fell through to the board, which
## glided to a far province and opened its card. Whenever an order makes the selected army vanish (Merge all, a transfer of all its
## fighters, cancelling the muster that formed it), the selection moves to the army its fighters went to (its muster partner),
## else your biggest army still in that province, else the province itself, so the card stays open where it was.
## Returns the id the selection moved to ("" when nothing moved).
## Newcomer round 2: true for a click at `global` (viewport coordinates) where the selection card stood a moment ago and has just
## closed or shrunk (SelectionCards.swallows_click): the board and the 2D map ignore it, so it can't land there as a surprise.
func click_swallowed(global: Vector2) -> bool:
	return cards != null and cards.swallows_click(global)


func _follow_vanished_army() -> String:
	if selected_army_id.is_empty() or state == null or orders == null or board_army(selected_army_id) != null:
		return ""
	var gone := selected_army_id
	var board := board_state()
	var next := ""
	var partner := String(orders.muster_partners.get(gone, ""))
	var pa: Army = board.find_army(partner) if not partner.is_empty() else null
	if pa != null and pa.owner == viewing_faction_id and pa.location == selected_province_id:
		next = partner
	else:
		var best := -1
		for a in board.armies:
			if a.owner == viewing_faction_id and a.location == selected_province_id and a.units.size() > best:
				best = a.units.size()
				next = a.id
	selected_army_id = next
	if cards != null and cards.visible:  # a card the player closed stays closed
		_announce_selection(false)
	return next if not next.is_empty() else selected_province_id


## UX-4: the tray's tokens and the 2D map's order marks follow the orders (the 3D board's marks follow board.sync(), above). Their numbers
## are places in orders(), so every change of the list, and a new turn, rebuilds them.
func _refresh_order_marks() -> void:
	if hud != null:
		hud.tray_slot().refresh(orders)
	if order_marks_2d != null:
		order_marks_2d.refresh()


## The map marks that follow the orders: King's Roads destinations for the selected army and the
## provinces Sworn Vassals will take (both from the rules, through OrdersController).
func _update_map_marks() -> void:
	_update_road_targets()
	_update_vassal_marks()
	_update_province_rule_marks()
	_update_fortify_ghosts()
	_update_defense_chips()


## 12-22 (province defense): the shield on each of the viewer's provinces follows a queued raise ("2 > 3"), on both boards.
func _update_defense_chips() -> void:
	if state == null or orders == null or not DefenseRules.any_levies(state):
		return
	for id in regions:
		var chip: DefenseChip = regions[id].defense_chip
		if chip != null and is_instance_valid(chip):
			chip.set_raised(state, 1 if maxi(orders.defend_index(id), orders.raid_index(id)) >= 0 else 0)
	if board != null and board.overlay != null and board.overlay.has_method("set_defense_raised"):
		board.overlay.set_defense_raised(state, orders)


## M3c S-3: a scaffold ghost on the plate of each province the viewer has a Fortify order for. Only the viewer's
## own orders: another seat's never show.
func _update_fortify_ghosts() -> void:
	if state == null or orders == null or not state.sieges:
		return
	for id in regions:
		var i := orders.fortify_index(id)
		regions[id].set_fortify_ghost(i >= 0, orders.order_texts()[i] if i >= 0 else "")


## With one of your armies selected, marks every province two steps away that a click would reach by
## the King's Roads (OrdersController.road_destinations), naming the way through.
func _update_road_targets() -> void:
	if state == null or orders == null:
		return
	var targets := {}
	var army := board_army(selected_army_id)
	if army != null and army.owner == viewing_faction_id:
		targets = orders.road_destinations(army.id)
	for id in regions:
		var vias: Array = targets.get(id, [])
		var via_name := ""
		var rule := "King's Roads"
		if not vias.is_empty():
			via_name = state.find_province(vias[0]).name
			rule = orders.road_rule_name(army.id, id, vias[0])  # M4-2: or Forest Stride
		regions[id].set_road_target(not vias.is_empty(), via_name, rule)


## Marks the province each faction's Sworn Vassals will take at the end of the turn (Forecast.vassal,
## counting your queued moves), with the forecast in its tooltip.
func _update_vassal_marks() -> void:
	if state == null or orders == null:
		return
	var marks := {}  # province id -> [forecast]
	for v in orders.vassal_forecasts():
		if String(v.province).is_empty():
			continue
		if not marks.has(v.province):
			marks[v.province] = []
		marks[v.province].append(v)
	var seats := seat_order()
	for id in regions:
		var list: Array = marks.get(id, [])
		if list.is_empty():
			regions[id].set_vassal_mark(-2, "")
			continue
		var texts := []
		for v in list:
			texts.append(v.text)
		# Two factions after one province: it joins nobody, so the mark is the neutral one.
		var seat := -1 if list.size() > 1 else UiPalette.seat_index(state, list[0].faction, seats)
		regions[id].set_vassal_mark(seat, TooltipText.plain(RulerRules.mandate_name(LeaderRules.vassal_mandate(state, String(list[0].faction))),
			" ".join(texts) + " " + RulesCodex.text(String(RulerRules.mandate_data(LeaderRules.vassal_mandate(state, String(list[0].faction))).codex))))


## The transformations' province rules (M4-2, §9.4): a sprout on each province the Wild Spreads grows at
## the end of the turn, and the heal forecast on each army Hallowed Land or the Forges heals, from
## OrdersController.province_rule_forecasts (the rules' own picks).
func _update_province_rule_marks() -> void:
	if state == null or orders == null:
		return
	var wild := {}  # province id -> [forecast texts]
	for pr in orders.province_rule_forecasts():
		for pick in pr.spread:
			if not wild.has(pick.province):
				wild[pick.province] = []
			wild[pick.province].append(String(pick.text))
		for army_id in pr.by_army:
			var a := state.find_army(String(army_id))
			if a != null and regions.has(a.location):
				regions[a.location].set_heal_note(String(army_id), String(pr.by_army[army_id].text))
	for id in regions:
		var texts: Array = wild.get(id, [])
		regions[id].set_wild_mark("" if texts.is_empty() else TooltipText.plain("The Wild Spreads",
			" ".join(texts) + " " + RulesCodex.text("wild_spreads")))


## One arrow per queued move, from the army's province to its destination. A road move (King's Roads)
## bends through the province it goes through, which gets a small ring.
func _draw_order_arrows() -> void:
	if orders == null or state == null:
		return
	for o in orders.orders():
		if not (o is MoveOrder):
			continue
		var army := board_army(o.army_id)  # ARM-1: the arrow of a new army starts where its split happened
		if army == null or not MapLayout.has_position(army.location) or not MapLayout.has_position(o.to):
			continue
		var a := MapLayout.position_of(army.location)
		var b := MapLayout.position_of(o.to)
		if o.is_road_move() and MapLayout.has_position(o.via) and state.find_province(o.via) != null:
			var v := _via_bend(a, b, o.via)
			var first := (v - a).normalized()
			_draw_shaft(a + first * 34.0, v)
			arrow_layer.draw_circle(v, 12.0, UiPalette.KEYLINE_HALO)
			arrow_layer.draw_circle(v, 8.0, UiPalette.SELECTION)
			arrow_layer.draw_circle(v, 4.0, UiPalette.GILT)
			a = v
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var start := a + dir * (14.0 if o.is_road_move() else 34.0)
		var tip := b - dir * 34.0
		var base := tip - dir * 26.0
		_draw_shaft(start, base)
		arrow_layer.draw_colored_polygon(PackedVector2Array([tip + dir * 3.0, base + side * 17.0, base - side * 17.0]), UiPalette.KEYLINE_HALO)
		arrow_layer.draw_colored_polygon(PackedVector2Array([tip, base + side * 13.0, base - side * 13.0]), UiPalette.SELECTION)


## Where a road move's arrow bends inside the province it goes through: off its centre, towards the
## side the arrow comes from and goes to, so the province's name and income stay readable.
func _via_bend(from: Vector2, to: Vector2, via_id: String) -> Vector2:
	var centre := MapLayout.position_of(via_id)
	var r := MapLayout.radius_of(state.find_province(via_id))
	var toward := ((from + to) / 2.0) - centre
	if toward.length() < 1.0:
		toward = Vector2(0, 1)  # straight through: pass below the labels instead
	return centre + toward.normalized() * r * 0.72


func _draw_shaft(from: Vector2, to: Vector2) -> void:
	arrow_layer.draw_line(from, to, UiPalette.KEYLINE_HALO, 13.0, true)
	arrow_layer.draw_line(from, to, UiPalette.SELECTION, 7.0, true)


## What the selection shows changed (an order, a new state, the close-up): the selection host's presenter rebuilds. A card the
## player closed stays closed.
func _show_details() -> void:
	_bind()
	selection_host.refresh()


## A tray token, or an order's mark on the board, was clicked (UX-4): focuses the order's place (the province is selected and the board
## glides there) and opens the order's card, with Change (where the order allows it) and Cancel. A realm order has no place: just its
## card. The army is unselected first, so focusing a place can never read as the second click of a two-click move.
## `glide`: the camera goes to its place (the tray's tokens). A coin on the board is in sight already: the view stays (players, round 1, t6-t11:
## "map zoomed in uninvited. 3rd time").
func show_order(index: int, glide: bool = true) -> void:
	_bind()
	if orders == null or state == null or casting():
		return
	var list := orders.orders()
	if index < 0 or index >= list.size():
		return
	var place := OrderMarks.place_of(orders, index)
	if not place.is_empty() and state.find_province(place) != null:
		selected_army_id = ""
		if glide:
			focus_province(place)
		else:
			select_province(place, false)
	cards.open_order(list[index])


## Tells the selection host what is selected. `force` is a click: the card opens even if it was closed, and even for the same
## selection again. Without it (a new state) a closed card stays closed.
func _announce_selection(force: bool) -> void:
	var army: Army = board_army(selected_army_id) if state != null else null
	var province: Province = state.find_province(selected_province_id) if state != null else null
	var kind := ""
	var id := ""
	if province != null:
		kind = "province"
		id = province.id
		if army != null and army.location == province.id:
			kind = "army"
			id = army.id
	if kind.is_empty():
		selection_host.clear()
	elif not force and kind == selection_host.kind() and id == selection_host.id():
		selection_host.refresh()
	elif kind == "army":
		selection_host.show_army(id, selected_province_id)
	else:
		selection_host.show_province(id)


## UiCancel's "card" step, the card's close button: hides the card and puts your army back to unselected, so a click on a
## neighbouring province can never give an order from a card that is not there. The province stays selected (the close-up
## depends on it).
func dismiss_selection_card() -> void:
	_bind()
	cards.dismiss()
	if not cards.visible:
		clear_preview()  # the army it was for is unselected: its forecast goes with it
	if not cards.visible and not selected_army_id.is_empty():
		selected_army_id = ""
		_update_road_targets()
		_sync_board()


func _on_back_pressed() -> void:
	if intercept_back:
		if table() != null and table().menu_slid_under():
			return  # a click meant for the Chronicle's ×, which Menu has just slid under (TableHud.menu_slid_under)
		back_requested.emit()
		return
	get_tree().change_scene_to_file(TITLE_SCENE)
