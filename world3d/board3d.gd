class_name Board3D
extends Control
## The 3D board (M3a.1, design/3D_DIRECTION.md 3.3): the game's map drawn as the 3D world under the
## map screen's own 2D UI. The world (world_view.gd: the land, sea, fortresses, villages; armies.gd: the
## armies as formations of miniatures) renders into a SubViewport that this Control draws in the map
## screen's map area, under the top bar, the side panel and every overlay. The 2D over it (names,
## incomes, count plates, order arrows, clash markers, the playback bar) is board_overlay.gd, projected
## from 3D every frame at native resolution.
##
## The map screen stays the one place that knows the game: the board picks what is under the mouse
## (the territory id of the land at the unprojected point, or the army formation under it) and calls
## the map's own select_province / select_army / preview_move / request_codex, so every signal, order
## and tooltip works as on the 2D map. The map calls sync() whenever its state, selection or orders
## change; the board mirrors them on the ground (shader highlights) and in the yard (ghost recruits).
##
## The board only reads the game: GameState, the turn's events and the orders. It never resolves a turn
## or changes a state (tests/test_board3d.gd checks the state is deep-equal before and after).
##
## Camera: drag (or the middle button) pans with the ground under the hand, the wheel zooms to the
## cursor with the pitch easing from 60 degrees over the whole map to 42 close in, WASD or the arrows
## pan, double-click glides to a province, C (or Home) to your capital, F frames the whole map, L
## switches Look A (Bright Cel) and Look B (lit painted). The whole map is framed on start.
## Playback: play_turn(before, events, after) plays the turn on the land (armies.gd) in the report's
## phases, under their captions (Movement, Battles, Captures, Recruits), with a sound at each beat
## (march, clash, strike, fall, the capture fanfare, recruit: GameAudio.sfx, varied by the beat's index,
## never by a random number); Space or a click skips it; its speed is a setting
## (GameSettings.playback_speed). A capture's new colour sweeps out from the arriving column.
##
## Planning (M3a.2, the viewing player's own orders only, so nothing of another seat's ever shows):
## queued recruits stand as ghosts in the yard slots they will take, armies ordered to march gather at
## their gate (or their stage's edge) facing the road, and the yard closes ranks behind them.
##
## Forts and sieges (M3c S-4, #102; design/M3C_SIEGES.md §10): in a game with sieges every stand draws the forts
## from the state (world_view.gd show_forts: kits by level, damage looks, scaffolding, chevrons; armies.gd the yards,
## the packed garrisons and the camp rings), a turn's fort beats play in their phases with a dust burst at the walls
## (and a rule-bound shake at a breach, off with reduced motion), and the viewer's own queued Fortify orders stand as
## ghost scaffolds, never another seat's and never while the board is hidden behind a handoff.
##
## Fog of war (M5-3, #114; design/M5_MAGIC_FOG.md §12.1): in a fog game the map screen holds the viewer's view, never the
## truth (M5-2), and the board draws only that: the ground's veil from the Vision.WIDTH x 1 vision texture beside the owner wash
## (clear, glimpsed, out of sight and never seen: world3d/vision.gd, the ground shader), a rival's armies as the view's
## stand-ins (blocks from the rounded counts, under a "≈20" plate), remembered armies as grey ghosts in their own material
## (a step fainter every 2 turns), a rival's yard with only what the view shows in it, the playback from the viewer's own
## report (a rival column marching out of sight walks to the border and fades; a ritual from a hidden caster starts at its
## target), and sound only for beats the viewer can see. A hotseat handoff rebuilds the board for the next seat while the
## cover is up (stand() rewrites the vision texture and the armies at once). With fog off nothing here changes.
##
## The fortress close-up (M3a.2, design/3D_DIRECTION.md 8.3): View fortress in the recruit panel, or a
## double-click on a fortress, swoops the camera down into the yard (turned to look in through the gate);
## each queued recruit appears there at once as a ghost. Esc, zooming out, F, C or selecting another
## province leaves it.
##
## Rendering: the SubViewport renders only while the board is visible and not covered (cover_check:
## the handoff cover, a modal overlay); covered, it keeps its last frame. The quality ladder steps down
## by itself after 3 seconds under 40 fps (world_view.gd set_quality).

signal ready_to_show
signal playback_started
signal playback_finished
signal playback_skipped ## ticket 06: the player skipped the playback (a click or Space), so the game can count them
## The fortress close-up opened on a province, or closed ("").
signal closeup_changed(province_id: String)

const Terrain3D := preload("res://world3d/terrain3d.gd")
const WorldView := preload("res://world3d/world_view.gd")
const Armies := preload("res://world3d/armies.gd")
const BoardOverlay := preload("res://world3d/board_overlay.gd")
const Playback := preload("res://world3d/playback.gd")
const Models := preload("res://world3d/models.gd")
const Muster := preload("res://world3d/muster.gd")
const Choreo := preload("res://world3d/choreo.gd")
const Stands := preload("res://world3d/stands.gd")
const Trays := preload("res://world3d/trays.gd")
const SiegeBoard := preload("res://world3d/siege_board.gd")
const Vision := preload("res://world3d/vision.gd")
const EnchantDecals := preload("res://world3d/enchant_decals.gd")
const SpellPlan := preload("res://world3d/spell_plan.gd")
const WakeLook := preload("res://world3d/wake_look.gd") ## CW-8: the Wake on the land

const SPAN_NEAR := 70.0
const PITCH_FAR := 60.0
const PITCH_NEAR := 42.0
const FOV := 30.0
const DRAG_START := 6.0 ## pixels before a press becomes a pan
## What "the whole map" frames (design units): the active map's board and a margin (1012 x 618 on the Twin Isle).
static func land() -> Rect2:
	return Rect2(Vector2(-6, -6), MapRegistry.board_size(active_map) + Vector2(12, 18))
const FOCUS_ZOOM := 0.55
## Newcomer round 2: a province focused from a list, the Chronicle or C is framed with its neighbours round it, a step further out
## than a double-click's FOCUS_ZOOM (at that one, from the Chronicle, the player felt "zoomed in and off to the side").
const FRAME_ZOOM := 0.4
const PINCH_ZOOM := 1.5 ## zoom per unit of a pinch's factor (a 1.05 spread is about one wheel click)
const SCROLL_ZOOM := 0.02 ## zoom per unit of a two-finger scroll's delta (macOS sends a few units an event)
const MAX_PX := 2.0 ## the 3D renders at most at 2 physical pixels per screen pixel
const SEA_VEIL := Color("#244E6E")
const CLOSE_PITCH := 52.0 ## the fortress close-up's pitch (design 8.1: about 35); the gate side is cut away so the walls never hide the yard
const CLOSE_SPAN := 56.0 ## the close-up frames the yard, its gate and the camp's edge
const CLOSE_MIN_SPAN := 34.0
const BATTLE_ZOOM := 0.8 ## the playback camera leans in this far on each battle
## UI-POLISH-1 (#239): the turn's action is framed with its neighbours, at most this close, and the camera settles back there when the
## playback ends: it stayed leaned in on the last battle, so a turn began on a hillside with no sense of where it was.
const ACTION_ZOOM_MAX := 0.45
const MIN_FIG_PX := 26.0 ## a man-sized figure never stands shorter than this on the board (design 6.1: 24 px at 1080p)
const MAX_PIECE_SCALE := 3.2 ## past this the blocks pile into each other: the far-zoom stand's job (design 6.1)

static var _terrain: RefCounted = null ## the active map's baked land (null while it bakes)
static var _task := -1
## Maps: the land is baked once per map and kept ({map id: land}); the board draws the active map's (use_map, set by GameScreen to
## the shown game's map; the default, the Twin Isle, until then). The battle stage reads the same land (terrain_now).
static var _lands := {}
static var active_map: String = MapRegistry.DEFAULT
static var _task_map: String = ""
static var look := "cel" ## Look A by default (PR #81); L switches for the session
## #125: where the board's camera stood last (its rig), so a battle opened from it dives from there onto the
## province (BattleStage3D); {} before the board has shown.
static var view_rig := {}

var map: Control = null ## the MapScreen this board serves
var wv: Node3D ## world_view.gd
var armies: Node3D ## armies.gd
var decals: EnchantDecals ## M5-9 (#120): the enchantments' decals and the turn's magic beats (world3d/enchant_decals.gd)
var stands: Node3D ## stands.gd (#125): the far-zoom army stands
var trays: Node3D ## trays.gd (#125): the forest armies' movement trays
var overlay: Control ## board_overlay.gd
var prepared := false
var cover_check: Callable = Callable() ## true while something covers the board (it then stops rendering)
var shown: GameState = null ## the state the board stands
var seats: Array = []
var zoom := 0.0 ## 0 the whole map, 1 all the way in
var goal := {} ## the rig the camera eases to
var hover_id := "" ## the province under the mouse
var hover_army := "" ## the army formation under the mouse
var _hover_plate := "" ## the army whose plate is under the mouse (no march forecast there)
var auto_quality := true
var fps_samples: Array = [] ## (perf probes) recent frame times
var _vp: SubViewport
var _px := 1.0
var _span_fit := 600.0
var _action_goal := {}  ## the frame of this turn's action (_frame_action): where the camera settles when the playback ends
var _action_zoom := 0.0
## Newcomer round 1 ("the camera resets on the new turn", zoomed in on the capital, and the player zoomed out the same way every
## turn): the camera as the player left it when the playback began, where it returns when the playback ends, unless
## `stay_on_action` (set by the game screen for a turn that needs the player there: a province of theirs lost) keeps it on the action.
var _pre_play := {}
var stay_on_action := false
var _fit_rect := Rect2() ## UX-1: where the whole-map framing goes, in this board's pixels (empty: the whole board)
var _fit_rect_board := Vector2.ZERO ## the board's size when _fit_rect was set (a new window size always refits: set_fit_rect)
var _fit_target := Vector2.ZERO ## the ground point the whole-map camera looks at (the land's centre, slid so it lands in _fit_rect)
var _fit_size := Vector2.ZERO
var _press := false
var _drag := false
var _press_pos := Vector2.ZERO
var _drag_ground := Vector2.ZERO
var _flash := {} ## province id -> 0..1, the focus flash
var _slow := 0.0
var _live := false
var _playing := false
var closeup := "" ## the fortress whose yard the close-up shows ("" none)
var _pre_closeup := {} ## the camera before the close-up: {"goal", "zoom"}
var sounds: Array = [] ## (tests) the beats' sounds this board asked for, in order
var rituals_played: Array = [] ## (tests, M5-3) the ritual beats the playback fired: [{"from", "at", "ritual"}]
var vision_levels := {} ## M5-3: province id -> "clear" | "glimpse" | "veiled" | "never" as the ground shows it now ({} without fog)
var _play_after: GameState = null ## the state the playing turn ends on (its sight takes the ground at the re-form)
var _viewer := "" ## M5-3: whose view the board stood last (a fog game): a change is a hotseat handoff (_new_seat)
var shakes := 0 ## (tests) the breach shakes the board played
var _shake_t := 0.0 ## M3c S-4: a breach's camera shake, seconds left
var _shake_limit := BattleFx.ShakeLimiter.new()


func _init() -> void:
	name = "Board3D"
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	tooltip_text = " " ## the real text comes from _get_tooltip (what is under the mouse)
	set_meta(CodexLink.META, TooltipText.codex_for("province"))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ensure_viewport()
	if _terrain == null and _task < 0:
		prebake()
	set_process(true)


## Starts baking the active map's land on a worker thread (once a run per map; a map's land is the same every game). The title
## screen's autoload calls it at start-up, so a game's board is ready at once.
static func prebake() -> void:
	if _terrain != null or _task >= 0:
		return
	_task_map = active_map
	_task = WorkerThreadPool.add_task(_bake, false, "the 3D board's land")


## Maps: the board draws map `map_id` from now on ("" the default). Its land is the one baked before, or it starts baking. A board
## already built for another map keeps it: GameScreen replaces the board.
static func use_map(map_id: String) -> void:
	var id := MapRegistry.resolve(map_id)
	if id == active_map:
		return
	active_map = id
	_terrain = _lands.get(id)
	if _terrain == null:
		prebake()


## The land, its placement (trees, cottages, grain) and the model table's meshes, all pure: done off
## the main thread so the window stays live (design/3D_DIRECTION.md 3.3).
static func _bake() -> void:
	_bake_map(_task_map)


static func _bake_map(map_id: String) -> void:
	var t: RefCounted = Terrain3D.build(2.5, MapRegistry.land_noise(map_id), map_id)
	WorldView.plan_of(t)
	for f in FactionData.rows():  # CW gaps: the Candlewake's colour party too (their kits fall back to the shared rows)
		for kind in ["fortress", "fort", "camp"]:
			Models.building_model(kind, String(f.id))
		for extra in ["bearer", "musician"]:
			Models.figure_mesh(extra, true, "ready", String(f.id))
	for extra in ["bearer", "musician"]:
		Models.figure_mesh(extra, true, "ready", IndependentData.FACTION_ID)  # IND-2: the Free Holds' colour party
	for type_id in (Models.table().get("figures", {}) as Dictionary).keys():
		Models.pose_meshes(type_id)
	for kind in (Models.table().get("buildings", {}) as Dictionary).keys():
		for path in Models.building_variants(String(kind)):
			Models.model_at(String(path))
	for old in _lands.keys():  # a new land is made for one game: keep only the latest, or a long sitting piles them up
		if MapGen.is_id(old) and old != map_id and old != active_map:
			_lands.erase(old)
	_lands[map_id] = t
	if map_id == active_map:
		_terrain = t


## The active map's baked land, waiting for the bake if it is under way (tests, and build_now()).
static func terrain_now() -> RefCounted:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _terrain == null:
		_terrain = _lands.get(active_map)
	if _terrain == null:
		_bake_map(active_map)
	return _terrain


## True where the two provinces touch on the land drawn now with a ridge between them (Terrain3D.ridges); false before the land is baked.
static func ridge_between(a: String, b: String) -> bool:
	return _terrain != null and _terrain.ridge_between(a, b)


## Builds the world at once (tests and tools; the game builds it when the land is baked).
func build_now() -> void:
	_ensure_viewport()
	terrain_now()
	_land_shown = true  ## tests and tools draw (or read) the board at once: no loading veil
	if not prepared:
		_build_world()


func _ensure_viewport() -> void:
	if _vp != null:
		return
	_vp = SubViewport.new()
	_vp.name = "World"
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_2X
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_vp.size = Vector2i(maxi(int(size.x), 64), maxi(int(size.y), 64))
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)


func _build_world() -> void:
	wv = WorldView.new()
	wv.name = "WorldView"
	_vp.add_child(wv)
	wv.setup(_terrain, look)
	if not wv.rejected.is_empty():
		return  ## UX-7: a map wider than the province textures (WorldView.width_error): nothing is built, the board stays unprepared
	wv.set_effects(true)
	armies = Armies.new()
	armies.name = "Armies"
	armies.wv = wv
	wv.add_child(armies)
	armies.captured.connect(_on_captured)
	armies.capture_swept.connect(_on_capture_swept)
	armies.beat.connect(_on_beat)
	armies.clash_started.connect(_on_clash_started)
	armies.playback_finished.connect(_on_playback_finished)
	armies.fort_beat.connect(_on_fort_beat)
	armies.reform_started.connect(_on_reform_started)
	armies.ritual_beat.connect(_on_ritual_beat)
	decals = EnchantDecals.new() ## M5-9: ritual beats, enchantment decals, a Bastion's fort
	decals.setup(wv, armies)
	decals.set_rung(SpellPlan.rung_of(wv.quality, RenderingServer.get_current_rendering_method() == "gl_compatibility"))
	wv.add_child(decals)
	armies.magic_beat.connect(decals.on_beat)
	stands = Stands.new()
	stands.wv = wv
	wv.add_child(stands)
	trays = Trays.new()
	trays.wv = wv
	wv.add_child(trays)
	overlay = BoardOverlay.new()
	overlay.board = self
	overlay.modulate.a = 1.0 if _land_shown else 0.0  ## newcomer round 2: the plates wait for the land (over the veil they read as broken)
	add_child(overlay)
	prepared = true
	_fit_viewport(true)
	fit_whole(true)
	sync()
	ready_to_show.emit()
	queue_redraw()


# ------------------------------------------------------------------ following the map

## The map screen's state, selection or orders changed: mirror them. A playback in progress keeps the
## armies as they march (the board ends on the state after anyway).
func sync() -> void:
	if not prepared or map == null:
		return
	## Playtest note 10 (12-22, the owner: "Merging armies should be instantaneous"): the board stands the armies as the viewer's queued
	## musters leave them (MapScreen.board_state, the board every order is already planned on), so a merge is one formation under one
	## plate the moment it is ordered and a split is two; cancelling the muster stands them back. It stood the turn's start until the
	## turn resolved, so a merge looked like nothing had happened. With no muster queued the two are the same state.
	var st: GameState = map.board_state() if map.has_method("board_state") else map.state
	if st != null and st != shown and not _playing:
		stand(st)
	if not closeup.is_empty() and map.selected_province_id != closeup:
		exit_closeup()
	_sync_marks()
	_sync_plan()
	if overlay != null:
		overlay.refresh()


## Stands `st` on the board at once: owners, fortresses and armies.
func stand(st: GameState) -> void:
	shown = st
	seats = map.seat_order() if map != null else UiPalette.seat_order(st)
	var who: String = st.view_of if Vision.active(st) else ""
	if not who.is_empty() and not _viewer.is_empty() and who != _viewer:
		_new_seat(st, who)
	_viewer = who
	armies.show_state(st, seats)
	_paint_owners(st)
	_sync_vision(st)


## M5-3 (§2.9): a hotseat handoff: the next seat's board is the next seat's, from its first frame. The camera leaves where the last
## seat was looking (it would say what that seat was watching) for the new seat's own capital, with no flash or close-up left over.
func _new_seat(st: GameState, who: String) -> void:
	exit_closeup(true)
	hover_id = ""
	hover_army = ""
	_flash.clear()
	var f := st.find_faction(who)
	if f != null:
		focus_on(f.capital, true)
		_flash.clear()


## M5-3: the viewer's sight on the ground. In a fog game (st is a view, FogView.active) the vision texture takes the sight level
## of every province, from the view alone and the map's memory of the viewer; otherwise the ground is untouched. Written whenever a
## state is stood, so a hotseat handoff's rebuild under the cover leaves no trace of the last seat's.
func _sync_vision(st: GameState) -> void:
	if wv == null:
		return
	if st == null or not Vision.active(st) or map == null:
		vision_levels = {}
		wv.clear_vision()
	else:
		vision_levels = Vision.levels(st, st.view_of, map.fog_memory)
		wv.set_vision(vision_levels)
	if overlay != null:
		overlay.update_sight() ## the plates' sight lines follow the ground's


## M5-3: the province's sight level on the ground now ("clear" in a game without fog).
func vision_of(province_id: String) -> String:
	return String(vision_levels.get(province_id, FogRules.CLEAR))


func _paint_owners(st: GameState) -> void:
	if decals != null:
		decals.sync(st) ## M5-9: the enchantments' decals and a Bastion's fort, before the forts take their owners' colours
	var cols := {}
	for p in st.provinces:
		if not p.owner.is_empty():
			cols[p.id] = UiPalette.owner_color(st, p.owner, seats)
	wv.set_owners(cols)
	## M3c S-4: the forts of a game with sieges as the state has them (an empty table puts the map's back)
	var fcols := {}
	for f in st.factions:
		fcols[f.id] = UiPalette.owner_color(st, f.id, seats)
	wv.show_forts(wv.table_of(st), fcols)
	for id in wv.fortresses.keys():
		var p := st.find_province(id)
		wv.set_fortress_colour(id, UiPalette.owner_color(st, p.owner, seats) if p != null and not p.owner.is_empty() else UiPalette.NEUTRAL)
	for id in wv.forts.keys():
		var p2 := st.find_province(id)
		wv.set_fort_colour(id, UiPalette.owner_color(st, p2.owner, seats) if p2 != null and not p2.owner.is_empty() else UiPalette.NEUTRAL)
	wv.set_wake(WakeLook.of(st)) ## CW-8: the Wake on the land (marks are public), over the forts as they now stand
	wv.set_landmarks(st) ## 12-30: the Counting Stones stand on their land
	wv.set_pillars(st) ## 1 Jan: the pillars of wax, rising and standing
	wv.set_rites(st) ## 12-23: the light on a Noonmark where a ruler ascends


func _sync_marks() -> void:
	var sel: String = map.selected_province_id
	wv.set_highlights(sel, hover_id)
	var road := {}
	var move := {}
	for id in map.regions.keys():
		if map.regions[id].road_target:
			road[id] = true
	var st: GameState = map.state
	var army: Army = map.board_army(map.selected_army_id) if st != null else null  # ARM-1: it may be one a queued muster forms
	if army != null and army.owner == map.viewing_faction_id and map.orders != null and not _playing:
		var here := st.find_province(army.location)
		if here != null:
			for n in here.neighbors:
				move[n] = true
	if map.casting():  ## M5-8: the cast dialog lights the provinces in range and rings its target (the move glow and the ring)
		move = map.cast_lit()
		road = map.cast_ringed()
	## provinces the rules turned to forest since the land was baked (the Wild Spreads)
	var grown := {}
	if st != null:
		var t = wv.terrain
		for p in st.provinces:
			var i: int = t.index_of(p.id)
			if i >= 0 and p.terrain == "forest" and t.terrain_of[i] != "forest":
				grown[p.id] = true
	wv.set_marks(road, move, _flash, grown)


## The viewing player's plan on the board (their own orders only): queued recruits as ghosts in the
## slots they will take, armies ordered to march gathered at their gate.
func _sync_plan() -> void:
	if _playing:
		return
	var ctx := plan_of_orders()
	armies.show_plan(ctx)
	_sync_fortify_ghosts(ctx)


## M3c S-4: the viewer's own queued Fortify orders as ghost scaffolds, while the board can be seen.
func _sync_fortify_ghosts(ctx: Dictionary) -> void:
	if wv == null:
		return
	var sites: Dictionary = ctx.get("fortify", {}) if _seen() and not _covered() else {}
	var st: GameState = map.state if map != null else null
	var col: Color = UiPalette.owner_color(st, String(ctx.get("owner", "")), seats) if st != null and ctx.has("owner") else Color.WHITE
	wv.set_fortify_ghosts(sites, col)


## The plan the viewing player's orders draw: {"departing": {army id: {"to", "via"}}, "ghosts":
## [{"province", "owner", "types"}], "owner"}. Never another seat's orders: the map's OrdersController
## is the viewing faction's own.
func plan_of_orders() -> Dictionary:
	var st: GameState = map.state if map != null else null
	if map == null or map.orders == null or st == null or map.viewing_faction_id.is_empty():
		return {}
	var fid: String = map.viewing_faction_id
	var f := st.find_faction(fid)
	if f == null:
		return {}
	var by_place := {}
	var order: Array = []
	var departing := {}
	var fortify := {}
	for o in map.orders.orders():
		if o is MoveOrder:
			var a: Army = map.board_army(o.army_id)  # ARM-1: an army a queued muster forms departs too (it has no formation to gather yet)
			if a != null and a.owner == fid:
				departing[o.army_id] = {"to": o.to, "via": o.via if o.is_road_move() else ""}
			continue
		if o is FortifyOrder:
			## M3c S-4: a ghost scaffold where the fort will rise (the next level: a palisade, or a keep on one)
			var fp := st.find_province(o.province)
			if fp != null and st.sieges:
				fortify[o.province] = SiegeBoard.kind_of(mini(fp.fort_level + 1, FortData.MAX_BUILT))
			continue
		if not (o is RecruitOrder):
			continue
		var where := f.capital
		if o.is_with_ruler():
			var ra := RulerRules.ruler_army(st, fid)
			where = ra.location if ra != null else ""
		elif st.sieges:
			## M3c S-4: a recruit at any fort the faction holds stands as a ghost in that fort's yard
			where = SiegeRules.recruit_place(st, f, TurnResolver.recruit_at(st, f, o))
		if where.is_empty():
			continue
		if not by_place.has(where):
			by_place[where] = []
			order.append(where)
		by_place[where].append(o.unit_type_id)
	var ghosts: Array = []
	for where in order:
		ghosts.append({"province": where, "owner": fid, "types": by_place[where]})
	var ctx := {}
	if not departing.is_empty():
		ctx["departing"] = departing
	if not ghosts.is_empty():
		ctx["ghosts"] = ghosts
	if not fortify.is_empty():
		ctx["fortify"] = fortify
	if not ctx.is_empty():
		ctx["owner"] = fid
	return ctx


# ------------------------------------------------------------------ turn playback

## Plays a resolved turn on the land: the board stands `before`, then the armies march, fight and
## re-form as `events` say, ending on `after`. Returns false (nothing plays) when the board isn't
## ready; the caller then just shows the state after.
func play_turn(before: GameState, events: Array, after: GameState) -> bool:
	if not prepared or before == null or after == null:
		return false
	# ARM-1: a muster runs first in the orders phase, before anyone moves, so the turn's marches start from the armies as the
	# musters left them: an army a split formed is seen marching the same turn (the same state when the turn held no muster)
	var start := Playback.muster_start(before, events)
	var plan := Playback.plan(start, events, after)
	if Playback.is_empty(plan):
		return false
	exit_closeup(true)
	shown = start
	_play_after = after
	seats = map.seat_order() if map != null else UiPalette.seat_order(after)
	armies.speed = float(GameSettings.load_from().playback_speed)
	armies.seats = seats
	wv.clear_sweeps()
	wv.clear_fx()
	wv.set_fortify_ghosts({})
	_paint_owners(before)
	_sync_vision(before) ## M5-3: the veil of the turn's start; the state after's sight takes the ground at the re-form
	_playing = true
	armies.play(plan, start, after)
	decals.begin_play() ## M5-9
	_pre_play = {"goal": goal.duplicate(), "zoom": zoom}
	_frame_action(plan, before)
	_sync_marks()
	if overlay != null:
		overlay.begin_playback(plan, after)
	playback_started.emit()
	return true


## The height the playback bar and the phase caption take at the top of the framing area (logical pixels).
const PLAY_CHROME_H := 150.0


## Glides the camera to frame the turn's action: its battles and the columns marching to them; with no
## battle, the viewing player's own columns; else every column (the whole map when it all moves). UI-POLISH-1: with the neighbours of
## every province in it, so the action is seen in its place, and no closer than ACTION_ZOOM_MAX.
func _frame_action(plan: Dictionary, before: GameState = null) -> void:
	var t = wv.terrain
	var pts: Array = []
	var fighting := {}
	for b in plan["battles"]:
		for pid in b["provinces"]:
			if t.index_of(pid) >= 0:
				pts.append(t.centre_of(pid))
		for aid in b["armies"]:
			fighting[aid] = true
	## M3c S-4: a siege's beats are action too
	for fb in plan.get("forts", []):
		if fb["phase"] == "sieges" and t.index_of(fb["province"]) >= 0:
			pts.append(t.centre_of(fb["province"]))
			for aid in fb.get("armies", []):
				fighting[aid] = true
	var me: String = map.viewing_faction_id if map != null else ""
	## Playtest note 11 (12-22: "I moved all my units out of the fort, and then ... I didn't see any animation on my screen"): a province
	## that changes hands is action too, with the column that walks into it, whoever's it is. With no battle the frame was the
	## viewer's own columns alone, so a rival marching into the fort they had just left was framed only by luck.
	## Only the viewer's own changes of hands (a province it lost or took): a rival taking a third party's land far away is not the
	## viewer's action, and would widen every frame to the whole map.
	var taken := {}
	for c in plan.get("captures", []):
		var was: Province = before.find_province(String(c["province"])) if before != null else null
		if me.is_empty() or (String(c["owner"]) != me and (was == null or was.owner != me)):
			continue
		taken[c["province"]] = true
		if t.index_of(c["province"]) >= 0:
			pts.append(t.centre_of(c["province"]))
	for pass_i in 3:
		for m in plan["marches"]:
			var into_taken: bool = not (m["hops"] as Array).is_empty() and taken.has((m["hops"] as Array).back())
			var take: bool = (pass_i == 0 and (fighting.has(m["army"]) or into_taken)) or (pass_i == 1 and m["owner"] == me) or pass_i == 2
			if not take:
				continue
			for pid in m["hops"]:
				if t.index_of(pid) >= 0:
					pts.append(t.centre_of(pid))
		if not pts.is_empty() and (pass_i > 0 or plan["marches"].any(func(m): return fighting.has(m["army"])) or not plan["battles"].is_empty()):
			break
	if pts.is_empty():
		_action_goal = {}
		return
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	for p in action_neighbours(pts):
		box = box.expand(p)
	box = box.grow(60.0)
	var aspect: float = size.x / maxf(size.y, 1.0)
	var span: float = maxf(box.size.y * 1.2, box.size.x / maxf(aspect, 0.5))
	var z: float = clampf((log(maxf(span, SPAN_NEAR)) - log(_span_fit)) / (log(SPAN_NEAR) - log(_span_fit)), 0.0, ACTION_ZOOM_MAX)
	zoom = z
	goal = rig_for(box.get_center(), z)
	## Playtest note 11: the action is framed in the part of the board the playback bar and its caption leave free (they stand at
	## the top of the framing area, and stood over the very province the rival marched from).
	var free := framing_area()
	if free.has_area() and free.size.y > PLAY_CHROME_H * 2.0:
		goal = _framed_in(box.get_center(), z, Rect2(free.position + Vector2(0, PLAY_CHROME_H), free.size - Vector2(0, PLAY_CHROME_H)))
	_action_goal = goal.duplicate()
	_action_zoom = z


## The centres of the provinces next to the action's (`pts`, centres): the action's place on the map.
func action_neighbours(pts: Array) -> Array:
	var out := []
	if map == null or map.state == null:
		return out
	var t = wv.terrain
	for p in map.state.provinces:
		if not pts.has(t.centre_of(p.id)):
			continue
		for n in p.neighbors:
			if t.index_of(n) >= 0:
				out.append(t.centre_of(n))
	return out


## UI-POLISH-1: when the playback ends, the camera eases back from its last battle, unless the player moved it meanwhile (a pan or a
## zoom drops the frame) or a close-up is open. Newcomer round 1: it eases back to where the player had it before the playback, so
## the view they set up is theirs every turn; only with `stay_on_action` (a province of theirs lost) does it settle on the turn's
## action and its neighbours.
func settle_on_action() -> void:
	if _action_goal.is_empty() or not closeup.is_empty():
		_action_goal = {}
		_pre_play = {}
		return
	if stay_on_action or _pre_play.is_empty():
		zoom = _action_zoom
		goal = _action_goal.duplicate()
	else:
		zoom = float(_pre_play.zoom)
		goal = (_pre_play.goal as Dictionary).duplicate()
	_action_goal = {}
	_pre_play = {}


func is_playing() -> bool:
	return _playing


func skip_playback() -> void:
	if _playing:
		playback_skipped.emit()
		armies.skip()


func set_playback_speed(v: float) -> void:
	armies.speed = v
	var s := GameSettings.load_from()
	if s.set_playback_speed(int(v)):
		s.save()


## A beat of the playback: its sound (Choreo.sound_for: the kind, varied by the beat's index). Sound only
## reads the beat; it never changes the board or the game.
func _on_beat(kind: String, index: int) -> void:
	var ev := Choreo.sound_for(kind, index)
	if ev.is_empty():
		return
	if not sound_seen(armies.beat_province):
		return ## M5-3: sound only for what the viewer sees (nothing out of sight is heard)
	sounds.append(ev)
	GameAudio.sfx(ev)


## M5-3 (§2.9, §12.1): whether a beat at `province_id` may be heard: always without fog, and for a beat with no place; in a fog game
## when the viewer saw the province (in clear sight or glimpsed) at the start of the turn or sees it now.
func sound_seen(province_id: String) -> bool:
	if province_id.is_empty() or not Vision.active(shown if shown != null else (map.state if map != null else null)):
		return true
	return _seen_level(province_id, shown) or _seen_level(province_id, _play_after)


func _seen_level(province_id: String, st: GameState) -> bool:
	if st == null or not Vision.active(st):
		return false
	var level := String(FogRules.sight(st, st.view_of).get(province_id, FogRules.VEILED))
	return level != FogRules.VEILED


## M5-3: a ritual's beat plays (Playback.plan's "rituals"): where it starts and falls. M5-9 draws the effects from Armies.magic_beat (EnchantDecals); the board keeps this beat for its tests.
func _on_ritual_beat(from: String, at: String, ritual: String, _index: int) -> void:
	rituals_played.append({"from": from, "at": at, "ritual": ritual})


## M5-3: the re-form begins: the state after's sight takes the ground (the veil lifts where the viewer now sees, and falls where it no longer does).
func _on_reform_started() -> void:
	if _play_after != null:
		_sync_vision(_play_after)


## A battle's exchange begins: the playback camera leans in on it (it eases there; any pan takes over).
func _on_clash_started(_label: String) -> void:
	var cl: Array = armies.clashes_now()
	if cl.is_empty():
		return
	var at: Vector3 = cl[cl.size() - 1]["at"]
	zoom = maxf(zoom, BATTLE_ZOOM)
	goal = rig_for(Vector2(at.x, at.z) + Vector2(0, 6), zoom)


## Whether the board and every control above it are shown (in the tree or not: tests build it headless).
func _seen() -> bool:
	var n: Node = self
	while n != null:
		if n is CanvasItem and not (n as CanvasItem).visible:
			return false
		n = n.get_parent()
	return true


## The camera cuts to a fort whose beat plays off screen. "Crownkeep falls", the end of the game, was read over Tansyhold, where the last
## battle had left it (players, round 5, Clans t18). A player who panned keeps the view they took.
func _lean_to_fort(at: Vector3) -> void:
	if not _playing or _action_goal.is_empty() or not closeup.is_empty():
		return
	var p := project3(at)
	var free: Rect2 = Rect2(Vector2.ZERO, size).grow(-60.0)
	if not free.has_point(p):
		goal = rig_for(Vector2(at.x, at.z) + Vector2(0, 6), zoom)
		_snap_rig()  # a cut: a glide across the land was still under way when the words had gone


## M3c S-4: a fort beat plays (§10.2): dust at the walls where the siege strikes, a rubble burst and a rule-bound
## camera shake where they are breached (M3 §4.5: off with reduced motion or screen shake off, at most one every
## BattleFx.SHAKE_SPACING), masons' dust at a repair, smoke where scaffolding falls. Cosmetic: it never changes anything.
func _on_fort_beat(province_id: String, kind: String, _index: int) -> void:
	var wp: Array = wv.wall_point(province_id, armies.state)
	if wp.is_empty():
		return
	var at: Vector3 = wp[0]
	var r: float = wp[1]
	if kind in ["breach", "siege_over"]:  # masons at work elsewhere are not worth leaving a fallen capital for
		_lean_to_fort(at)
	match kind:
		"siege", "wall_hit":
			wv.burst(at, r * 0.35, 3.0, 10, 1.3)
		"breach":
			wv.burst(at, r * 0.6, 5.0, 18, 1.8, Color(0.72, 0.66, 0.58))
			var fx := BattleFx.settings()
			_shake_limit.enabled = bool(fx.get("screen_shake", true)) and not bool(fx.get("reduced_motion", false))
			if _shake_limit.allow(Time.get_ticks_msec() / 1000.0):
				_shake_t = 0.5
				shakes += 1
		"repair", "built", "scaffold":
			wv.burst(at, r * 0.3, 2.4, 8, 1.1, Color(0.86, 0.82, 0.74))
		"razed":
			wv.burst(at, r * 0.45, 3.6, 14, 1.6, Color(0.45, 0.42, 0.40))


## A capture's sweep begins: the wash's old colour stays outside a front running out from `from`.
func _on_capture_swept(province_id: String, _owner_id: String, from: Vector2) -> void:
	wv.start_sweep(province_id, from, wv.old_owner_colour(province_id))


func _on_captured(province_id: String, owner_id: String) -> void:
	var st: GameState = shown
	var c: Color = UiPalette.owner_color(st, owner_id, seats) if st != null else UiPalette.NEUTRAL
	wv.paint_owner(province_id, c, not owner_id.is_empty())
	if wv.fortresses.has(province_id):
		wv.set_fortress_colour(province_id, c)
	wv.set_fort_colour(province_id, c)
	if overlay != null:
		overlay.plate_owner(province_id, owner_id)  # newcomer round 2: the plate's emblem changes with the capture, not before


func _on_playback_finished() -> void:
	decals.end_play() ## M5-9: a Bastion's scaffolding comes down; its fort stands from the state
	_playing = false
	_play_after = null
	wv.clear_sweeps()
	shown = armies.state
	if shown != null:
		_paint_owners(shown)
		_sync_vision(shown)
	if overlay != null:
		overlay.end_playback()
	settle_on_action()
	if map != null and map.state != null and map.state != shown:
		stand(map.state)
	_sync_marks()
	_sync_plan()
	if overlay != null:
		overlay.refresh()
	playback_finished.emit()


# ------------------------------------------------------------------ what the camera sees

## A map point (design units) on the land, to this board's local pixels (Vector2(-99999) behind).
func project(p: Vector2, lift: float = 0.0) -> Vector2:
	if not prepared:
		return Vector2(-99999, -99999)
	var s: Vector2 = wv.project(p, lift)
	return s / _scale() if s.x > -99990 else s


func project3(v: Vector3) -> Vector2:
	if not prepared:
		return Vector2(-99999, -99999)
	var s: Vector2 = wv.project3(v)
	return s / _scale() if s.x > -99990 else s


## A local pixel onto the ground (design units), refined over the hills.
func unproject(local: Vector2) -> Vector2:
	return wv.unproject(local * _scale()) if prepared else Vector2.ZERO


func _scale() -> Vector2:
	if _vp == null or size.x < 1.0 or size.y < 1.0:
		return Vector2.ONE
	return Vector2(_vp.size) / size


## The province under a local pixel ("" for the sea or off the land).
func province_at(local: Vector2) -> String:
	if not prepared:
		return ""
	var g := unproject(local)
	if not Rect2(Terrain3D.ORIGIN, wv.terrain.extent).has_point(g):
		return ""
	return wv.terrain.province_at(g)


## Newcomer round 13 (ticket 16): the province the pointer means at a local pixel, the one hover, tooltip and click all take: the
## province whose name plate is under it (the plate is drawn over the land and its tooltip names its own province), else the land's.
## Before, the plate's tooltip named the plate's province while the hover, the march preview and the click took the land under the
## plate: a neighbour's, where a plate overhangs its border.
func pick_province(local: Vector2) -> String:
	var on_plate := plate_province_at(local)
	return on_plate if not on_plate.is_empty() else province_at(local)


## The province whose name plate is under a local pixel ("" for none).
func plate_province_at(local: Vector2) -> String:
	if not prepared or overlay == null or not overlay.has_method("province_plate_at"):
		return ""
	return String(overlay.province_plate_at(get_global_transform() * local))


## The army formation under a local pixel ("" for none): the formation whose figures' screen box holds
## the point (the smallest when several do), so a click on an army picks it even where a hill stands
## in front of its ground.
func army_at(local: Vector2) -> String:
	if not prepared or _playing:
		return ""
	var best := ""
	var best_area := 1.0e18
	for id in armies.armies.keys():
		if String(id).begins_with("~"):
			continue
		var r := army_rect(id)
		if r.size.x <= 0.0 or not r.has_point(local):
			continue
		var area: float = r.size.x * r.size.y
		if area < best_area:
			best_area = area
			best = id
	return best


## An army formation's box on screen (local pixels), a little padded; empty when nothing of it stands.
func army_rect(id: String) -> Rect2:
	var pts: Array = stands.points(id) if stands != null and stands.k > 0.5 else armies.army_points(id)
	if pts.is_empty():
		return Rect2()
	var lo := Vector2(1.0e9, 1.0e9)
	var hi := Vector2(-1.0e9, -1.0e9)
	for pair in pts:
		for v in pair:
			var s := project3(v)
			if s.x < -99990:
				continue
			lo = lo.min(s)
			hi = hi.max(s)
	if hi.x < lo.x:
		return Rect2()
	return Rect2(lo, hi - lo).grow(5.0)


## Where an army's count plate stands (local pixels), or Vector2(-99999) when nothing of it stands.
func army_plate_point(id: String) -> Vector2:
	var a: Vector3 = stands.anchor(id) if stands != null and stands.k > 0.5 else armies.army_anchor(id)
	if a.x < -9999:
		return Vector2(-99999, -99999)
	return project3(a)


# ------------------------------------------------------------------ the camera

func rig_for(target: Vector2, z: float, yaw := 0.0) -> Dictionary:
	var span: float = exp(lerpf(log(_span_fit), log(SPAN_NEAR), z))
	var pitch: float = lerpf(PITCH_FAR, PITCH_NEAR, z)
	var h: float = maxf(wv.terrain.height_at(target), 0.0) * smoothstep(0.2, 0.6, z)
	return {"target": Vector3(target.x, h, target.y), "pitch": pitch, "yaw": yaw, "fov": FOV, "span": span}


## Frames the whole map in the board (fit on start, F).
func fit_whole(instant: bool = false) -> void:
	if not closeup.is_empty():
		wv.set_cutaway(closeup, false)
		wv.set_yard_light(false)
		closeup = ""
		closeup_changed.emit("")
	zoom = 0.0
	goal = rig_for(_fit_target, 0.0)
	if instant:
		_snap_rig()


## Glides the camera to a province (a double-click, a turn report line), at least at the default zoom.
## Newcomer round 2 (turn 11): focusing from a list or the Chronicle left the province zoomed in and off to the side, centred on the
## window behind the card and the Chronicle. With `area` (the Table's framing area, in this board's local pixels: right of the card
## column, left of the Chronicle, between the plaques and the tray) the province is put in the middle of that area, at FRAME_ZOOM
## exactly (the province with its neighbours round it), wherever the camera was. Without it (a double-click), as before.
func focus_on(province_id: String, instant: bool = false, area: Rect2 = Rect2()) -> void:
	if not prepared or wv.terrain.index_of(province_id) < 0:
		return
	if not closeup.is_empty():
		exit_closeup(true)
	zoom = FRAME_ZOOM if area.has_area() else maxf(zoom, FOCUS_ZOOM)
	var at: Vector2 = wv.terrain.centre_of(province_id) + Vector2(0, 6)
	goal = rig_for(at, zoom)
	if area.has_area():
		goal = _framed_in(at, zoom, area)
	_flash[province_id] = 1.0
	if instant:
		_snap_rig()


## The rig at zoom `z` under which the map point `at` is seen in the middle of `area` (local pixels): the camera's ground point is
## moved by what the area's middle shows instead of `at`, twice (the hills under the camera shift it a little the first time).
func _framed_in(at: Vector2, z: float, area: Rect2) -> Dictionary:
	var rig := rig_for(at, z)
	if size.x < 1.0 or size.y < 1.0:
		return rig
	var keep: Dictionary = wv.rig.duplicate()
	var look := at
	for i in 2:
		wv.rig = rig.duplicate()
		wv.apply_rig()
		var seen: Vector2 = wv.unproject(area.get_center() * _scale())
		look += at - seen
		rig = rig_for(look, z)
	wv.rig = keep
	wv.apply_rig()
	return rig


## The Table's framing area (where the board shows the map uncovered) in this board's local pixels, or an empty rect.
func framing_area() -> Rect2:
	if map == null or not map.has_method("table") or not is_inside_tree():
		return Rect2()
	var hud: Control = map.table()
	if hud == null or not hud.has_method("framing_area") or not (hud.has_method("has_layout") and hud.has_layout()):
		return Rect2()
	var r: Rect2 = hud.framing_area()
	var inv := get_global_transform().affine_inverse()
	return Rect2(inv * r.position, r.size).intersection(Rect2(Vector2.ZERO, size))


## Playtest note 1 (12-22): the focus flash alone, for a pick from the Armies panel: the eye finds the province, the camera stays.
func flash(province_id: String) -> void:
	if prepared and wv.terrain.index_of(province_id) >= 0:
		_flash[province_id] = 1.0


## UI-FIT (#237): a selected province whose centre is outside `area` (the Table's framing area: under the card it opens, a plaque, the
## tray, the Chronicle, or off the screen) glides to the middle of the screen, which is in the framing area at every size, at the zoom
## it is at. Zoomed all the way out the whole-map framing already holds every province, and a close-up or a playback is left alone.
func keep_in_view(province_id: String, area: Rect2) -> void:
	if not prepared or wv.terrain.index_of(province_id) < 0 or not closeup.is_empty() or _playing or zoom <= 0.001:
		return
	if area.has_point(project(wv.terrain.centre_of(province_id))):
		return
	goal = rig_for(wv.terrain.centre_of(province_id) + Vector2(0, 6), zoom)


## C or Home: the viewing player's capital.
func focus_capital() -> void:
	if map == null or map.state == null:
		return
	var f: Faction = map.state.find_faction(map.viewing_faction_id)
	if f != null:
		focus_on(f.capital, false, framing_area())  ## newcomer round 2: framed in the uncovered map, at FRAME_ZOOM


func _snap_rig() -> void:
	wv.rig = goal.duplicate()
	wv.apply_rig()


## A press on the board (a click, the start of a drag) stops a glide where the camera stands. Newcomer round 14 (ticket 17): the press
## snapped the camera to the glide's end (a double-click's, or a selection framed in view), so the click picked whatever was under the
## pointer after the jump, not what the player pressed on. The overlay's plates and chips call it too: a press they take never reaches
## the board, and the plate the player pressed on slid away from under the pointer.
func stop_glide() -> void:
	goal = wv.rig.duplicate()
	wv.apply_rig()


# ------------------------------------------------------------------ the fortress close-up (M3a.2)

## True while the fortress close-up is on.
func in_closeup() -> bool:
	return not closeup.is_empty()


## True when `province_id` has a fortress yard the close-up can show.
func can_closeup(province_id: String) -> bool:
	return prepared and wv.fortresses.has(province_id)


## Swoops the camera into the yard of the fortress at `province_id` (View fortress, a double-click):
## turned to look in through the gate, steep enough that the walls never hide a block. The recruit panel
## stays 2D beside it; queued recruits stand as ghosts in their slots. Returns false when there is none.
func enter_closeup(province_id: String, instant: bool = false) -> bool:
	if not can_closeup(province_id) or _playing:
		return false
	if closeup.is_empty():
		_pre_closeup = {"goal": goal.duplicate(), "zoom": zoom, "board": size, "fit_rect": _fit_rect}
	if not closeup.is_empty() and closeup != province_id:
		wv.set_cutaway(closeup, false)
	closeup = province_id
	goal = closeup_rig(province_id)
	zoom = 1.0
	wv.set_cutaway(province_id, true)
	wv.set_yard_light(true)
	if instant:
		_snap_rig()
	if overlay != null:
		overlay.refresh()
	closeup_changed.emit(province_id)
	return true


## Leaves the close-up: the camera goes back where it was, north up again.
func exit_closeup(instant: bool = false) -> void:
	if closeup.is_empty():
		return
	wv.set_cutaway(closeup, false)
	wv.set_yard_light(false)
	closeup = ""
	var back: Dictionary = _pre_closeup.get("goal", {})
	if back.is_empty():
		back = rig_for(land().get_center(), 0.0)
	goal = back.duplicate()
	goal["yaw"] = 0.0
	zoom = float(_pre_closeup.get("zoom", 0.0))
	## Ticket 16 (the Table's geometry at 125%): the whole-map view kept from before the close-up was framed for the window and the
	## framing area of then. Where the window changed size meanwhile, or the area is no longer a superset of the old one (a panel
	## opened), that view can leave land under the card: the whole map is framed afresh for now. Where nothing changed, or the area
	## only grew (the Chronicle closed: set_fit_rect keeps the camera then), the camera goes back exactly where it was.
	if zoom <= 0.001:
		var was_board: Vector2 = _pre_closeup.get("board", size)
		var was_fit: Rect2 = _pre_closeup.get("fit_rect", _fit_rect)
		if was_board != size or not _fit_rect.encloses(was_fit):
			goal = rig_for(_fit_target, 0.0)
	if instant:
		_snap_rig()
	if overlay != null:
		overlay.refresh()
	closeup_changed.emit("")


## The close-up's rig for a fortress: over its yard's slots, a little toward the gate (the gathered
## columns and the camp's edge in view), the camera on the gate's side looking in.
func closeup_rig(province_id: String) -> Dictionary:
	var fr: Dictionary = armies.yard_frame(province_id)
	var size: Vector2 = Muster.grid_size(fr["grid"])
	var facing: Vector2 = wv.fortresses[province_id]["gate_dir"]
	var c: Vector2 = (fr["o"] as Vector2) + (fr["z"] as Vector2) * (size.y * 0.5) + facing * 9.0
	var t = wv.terrain
	var y: float = t.stage_h[t.index_of(province_id)] + float(wv.fortresses[province_id]["floor"])
	return {"target": Vector3(c.x, y, c.y), "pitch": CLOSE_PITCH, "yaw": rad_to_deg(atan2(facing.x, facing.y)), "fov": FOV, "span": CLOSE_SPAN}


## UX-1 (§1.3): the part of the board the whole-map framing fits the land into: the Table's safe area right of its details card
## (TableHud.framing_area), in this board's pixels. The board itself stays full-bleed under the plaques; only where the land first
## sits changes. An empty rect frames the whole board, as before.
func set_fit_rect(r: Rect2) -> void:
	if r == _fit_rect:
		return
	## Newcomer round 13 (t29, ticket 16): closing the Chronicle widened the area and the whole-map camera refitted to it at once, so the
	## land jumped under the pointer and the next click (aimed at an army) hit Ashgate. Where the area only grew (a panel closed, the
	## board the same size) the land framed for the old area is still all in view: the camera stays put, and F (or zooming out) fits
	## the wider area. A narrower area (the Chronicle opening) or a new window size still refits, so no land is left under a panel.
	var grew := _fit_rect.size.x >= 64.0 and _fit_rect.size.y >= 64.0 and r.encloses(_fit_rect) and size == _fit_rect_board
	_fit_rect = r
	_fit_rect_board = size
	if not prepared:
		return
	_compute_fit()
	if grew:
		_refit_in = REFIT_AFTER  # not under the pointer: once no button has been pressed for a moment (_watch_refit)
		return
	if zoom <= 0.001 and closeup.is_empty() and not _playing:
		fit_whole(true)


## Players, round 3 (Candlewake at the Large size, turns 1 and 2): "closing the battle leaves the map tiny, half of the screen empty sea". The
## Chronicle opens by itself at a turn's start and the land kept that narrow framing for the whole turn. It glides to the wider area once
## REFIT_AFTER seconds have passed without a press, so a click on its way lands where it was aimed; a map zoomed by hand is left alone.
const REFIT_AFTER := 1.5
var _refit_in := -1.0


func _watch_refit(delta: float) -> void:
	if _refit_in < 0.0:
		return
	if zoom > 0.001 or not closeup.is_empty() or _playing:
		_refit_in = -1.0
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_refit_in = REFIT_AFTER
		return
	_refit_in -= delta
	if _refit_in < 0.0:
		fit_whole()


func _fit_area() -> Rect2:
	var whole := Rect2(Vector2.ZERO, size)
	if _fit_rect.size.x < 64.0 or _fit_rect.size.y < 64.0:
		return whole
	var area := _fit_rect.intersection(whole)
	return area if area.size.x >= 64.0 and area.size.y >= 64.0 else whole


## The ground point to look at so the whole land's centre lands on the centre of `area` (the camera's rig at the whole-land
## framing is set; the target slides a few times, the projection being nearly flat at the far pitch).
func _centred_target(area: Rect2) -> Vector2:
	var c := land().get_center()
	if area.get_center().distance_to(size * 0.5) < 0.5:
		return c
	var t := c
	for i in 4:
		wv.rig = rig_for(t, 0.0)
		wv.apply_rig()
		t += c - unproject(area.get_center())
	return t


## The span that fits the whole land in the framing area at the far pitch.
func _compute_fit() -> void:
	if not prepared or size.x < 8 or size.y < 8:
		return
	var area := _fit_area()
	## the margin the land's corners keep from the framing area: 8 px for the whole board, 20 px when the Table frames the map, so
	## the name plates of the provinces at the edge (about 50 px either side of their centres) stay inside the area too
	var m := 8.0 if _fit_rect.size.x < 64.0 else 20.0
	var lo := 200.0
	var hi := 3000.0
	var keep: Dictionary = wv.rig.duplicate()
	for i in 22:
		var mid: float = (lo + hi) * 0.5
		_span_fit = mid
		var look := _centred_target(area)
		wv.rig = rig_for(look, 0.0)
		wv.apply_rig()
		var ok := true
		for c in [land().position, Vector2(land().end.x, land().position.y), Vector2(land().position.x, land().end.y), land().end]:
			var s: Vector2 = wv.project3(Vector3(c.x, 0.0, c.y)) / _scale()
			if s.x < area.position.x + m or s.y < area.position.y + m or s.x > area.end.x - m or s.y > area.end.y - m:
				ok = false
				break
		if ok:
			hi = mid
		else:
			lo = mid
	_span_fit = hi
	_fit_target = _centred_target(area)
	wv.rig = keep
	wv.apply_rig()


func _move_goal(v: Vector2) -> void:
	_action_goal = {}  # the player took the camera: the playback's end leaves it where they put it
	var t: Vector3 = goal["target"]
	var p := Vector2(clampf(t.x + v.x, land().position.x, land().end.x), clampf(t.z + v.y, land().position.y, land().end.y))
	var h: float = maxf(wv.terrain.height_at(p), 0.0) * smoothstep(0.2, 0.6, zoom)
	goal["target"] = Vector3(p.x, h, p.y)


## A trackpad's zoom as a zoom step like the wheel's (0.07 a click): a pinch, or a two-finger scroll, which macOS
## sends as gestures instead of wheel clicks (playtest 10-10: zoom did nothing on a MacBook). Spreading the fingers
## or scrolling up zooms in. 0.0 for any other event, or a scroll with no vertical part.
static func trackpad_zoom(event: InputEvent) -> float:
	if event is InputEventMagnifyGesture:
		return clampf(((event as InputEventMagnifyGesture).factor - 1.0) * PINCH_ZOOM, -0.07, 0.07)
	if event is InputEventPanGesture:
		return clampf(-(event as InputEventPanGesture).delta.y * SCROLL_ZOOM, -0.07, 0.07)
	return 0.0


func zoom_at(local: Vector2, dz: float) -> void:
	if not closeup.is_empty():
		## in the close-up the wheel leans in a little; zooming out leaves it
		if dz < 0.0:
			exit_closeup()
		else:
			goal["span"] = maxf(CLOSE_MIN_SPAN, float(goal["span"]) * 0.9)
		return
	## zoom to the cursor: the ground under it stays under it
	_action_goal = {}
	_snap_rig()
	var g0 := unproject(local)
	zoom = clampf(zoom + dz, 0.0, 1.0)
	var t: Vector3 = goal["target"]
	goal = rig_for(Vector2(t.x, t.z), zoom, float(goal["yaw"]))
	for i in 3:
		_snap_rig()
		var g1 := unproject(local)
		_move_goal(g0 - g1)
	_snap_rig()


func _camera(delta: float) -> void:
	var pan := Vector2.ZERO
	if _keys_allowed():
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			pan.y -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			pan.y += 1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			pan.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			pan.x += 1
	if pan != Vector2.ZERO:
		## screen directions, whichever way the camera is turned (the close-up turns it)
		var yr: float = deg_to_rad(float(goal["yaw"]))
		var right := Vector2(cos(yr), -sin(yr))
		var back := Vector2(sin(yr), cos(yr))
		var v: Vector2 = (right * pan.x + back * pan.y).normalized()
		_move_goal(v * float(goal["span"]) * 0.85 * delta)
	var k: float = 1.0 - exp(-delta * 7.0)
	var r: Dictionary = wv.rig
	r["target"] = (r["target"] as Vector3).lerp(goal["target"], k)
	r["span"] = exp(lerpf(log(float(r["span"])), log(float(goal["span"])), k))
	r["pitch"] = lerpf(r["pitch"], goal["pitch"], k)
	r["yaw"] = float(r["yaw"]) + wrapf(float(goal["yaw"]) - float(r["yaw"]), -180.0, 180.0) * k
	## M3c S-4: a breach's shake (a short decaying wobble of the camera's target; the rig itself never drifts)
	var shake := Vector3.ZERO
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)
		var amp: float = float(r["span"]) * 0.006 * (_shake_t / 0.5)
		var tt: float = Time.get_ticks_msec() / 1000.0
		shake = Vector3(sin(tt * 61.0), 0.0, cos(tt * 47.0)) * amp
	r["target"] = (r["target"] as Vector3) + shake
	wv.apply_rig()
	r["target"] = (r["target"] as Vector3) - shake
	view_rig = r.duplicate()
	## far out the figures stand taller (toy scale) so every army reads as a marker over the map, and a
	## man-sized figure never stands shorter than MIN_FIG_PX on screen (design 6.1, piece scale)
	var z: float = clampf((log(float(r["span"])) - log(_span_fit)) / (log(SPAN_NEAR) - log(_span_fit)), 0.0, 1.0)
	var px_per_unit: float = size.y / maxf(float(r["span"]), 1.0)
	var min_scale: float = clampf(MIN_FIG_PX / (Armies.Kit.FIG * maxf(px_per_unit, 0.01)), 1.0, MAX_PIECE_SCALE)
	armies.set_fig_scale(maxf(lerpf(2.4, 1.0, smoothstep(0.0, 0.8, z)), min_scale))
	## #125: where even piece scale leaves a man-sized figure too small to read, the armies become stands
	## (stands.gd, with hysteresis); the figures blend away as the stands grow in
	var was_k: float = stands.k
	armies.set_blend(stands.step(delta, Armies.Kit.FIG * armies.fig_scale * px_per_unit, px_per_unit, armies))
	if overlay != null and absf(stands.k - was_k) > 0.0001:
		overlay.refresh() ## the count plates ride the stands
	## #125: in the woods every block stands on a tray in its owner's colour (trays.gd)
	trays.step(armies)
	## the model woods and rocks only at the near zoom, on the upper quality rungs (hysteresis): from the
	## default zoom they put two million triangles on screen for little you can see (measured)
	if wv.prop_models and (z < 0.76 or wv.quality >= 2):
		wv.set_prop_models(false)
	elif not wv.prop_models and z > 0.82 and wv.quality < 2:
		wv.set_prop_models(true)
	## the figures' shadows only from the default zoom in (hysteresis)
	if armies.fig_shadows and z < 0.4:
		armies.set_fig_shadows(false)
		wv.set_building_shadows(false)
	elif not armies.fig_shadows and z > 0.46:
		armies.set_fig_shadows(true)
		wv.set_building_shadows(true)
	## the woods' ink outlines only close in (hysteresis, so a zoom never flickers them)
	if wv.prop_outlines and z < 0.62:
		wv.set_prop_outlines(false)
	elif not wv.prop_outlines and z > 0.68:
		wv.set_prop_outlines(true)
	## Look A borrows Look B's glossy sea close in (the director's call on PR #81)
	if wv.look == "cel":
		wv.wmat.set_shader_parameter("toon", 1.0 - smoothstep(0.55, 0.9, z))


func _keys_allowed() -> bool:
	if not is_visible_in_tree() or _covered():
		return false
	var fo := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return not (fo is LineEdit or fo is TextEdit)


func _covered() -> bool:
	return cover_check.is_valid() and bool(cover_check.call())


# ------------------------------------------------------------------ frame

func _process(delta: float) -> void:
	if not prepared:
		if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_terrain = _lands.get(active_map)
			if _terrain == null:
				prebake()  ## Maps: the bake that finished was another map's: bake this one, the window staying live
		if _task < 0 and _terrain != null:
			terrain_now()
			_build_world()
		queue_redraw()
		return
	var live := is_visible_in_tree() and not _covered()
	if not live and not wv.fortify_ghosts().is_empty():
		wv.set_fortify_ghosts({}) ## M3c S-4: covered or hidden (a hotseat handoff), no private scaffold ghost is drawn
	if live != _live:
		_live = live
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_ONCE
	if not live:
		return
	_watch_refit(delta)
	_watch_land()
	_fit_viewport()
	if overlay != null and (hover_id != "" or _playing):
		overlay.queue_redraw()
	_camera(delta)
	if not wv.sweeps.is_empty():
		wv.step_sweeps(armies.frame_step * armies.speed if _playing else delta)  # the playback's clock: the wall's (Armies.wall_step)
	wv.step_fx(armies.frame_step * armies.speed if _playing else delta)
	if not _flash.is_empty():
		for id in _flash.keys():
			_flash[id] = float(_flash[id]) - delta * 1.6
			if float(_flash[id]) <= 0.0:
				_flash.erase(id)
		_sync_marks()
	fps_samples.append(delta)
	if fps_samples.size() > 240:
		fps_samples.pop_front()
	_watch_speed(delta)


func _fit_viewport(force: bool = false) -> void:
	var s: float = 1.0
	if is_inside_tree():
		s = get_viewport().get_final_transform().get_scale().x
	_px = clampf(s, 1.0, MAX_PX)
	var want := Vector2i(maxi(int(size.x * _px), 64), maxi(int(size.y * _px), 64))
	if _vp.size != want:
		_vp.size = want
		force = true
	wv.view_size = Vector2(_vp.size)
	if force or _fit_size != size:
		_fit_size = size
		queue_redraw() ## the viewport's texture is drawn once per size; its frames update by themselves
		_compute_fit()
		if zoom <= 0.001:
			fit_whole(true)


func _watch_speed(delta: float) -> void:
	## a slower machine sheds the dearest effects a step at a time: under 40 fps for 3 s together
	if not auto_quality or wv.quality >= 3:
		return
	if delta > 1.0 / 40.0:
		_slow += delta
	else:
		_slow = maxf(0.0, _slow - delta * 0.5)
	if _slow > 3.0:
		_slow = 0.0
		set_quality_rung(wv.quality + 1)


## A quality rung (world_view.gd set_quality: the ladder steps down by itself, _watch_speed). From
## Armies.MUSICIAN_OFF_RUNG down the musicians stand down from every colour party (#125, #92's cost); the
## bearers stay (they carry the banners).
func set_quality_rung(q: int) -> void:
	wv.set_quality(q)
	if decals != null:
		decals.set_rung(SpellPlan.rung_of(wv.quality, RenderingServer.get_current_rendering_method() == "gl_compatibility")) ## M5-9: the effects thin with the ladder
	Armies.set_flicker(Armies.flicker_at(wv.quality, bool(BattleFx.settings().get("reduced_motion", false))))  # CW-8: the wick flames
	var keep := Armies.musicians_at(wv.quality)
	if keep == Armies.musicians:
		return
	Armies.musicians = keep
	if shown != null and not _playing:
		armies.show_state(shown, seats, plan_of_orders())
		if overlay != null:
			overlay.refresh()


## Newcomer round 2 (turn 1): the map was black for its first seconds. Once the world was built the board drew its viewport's
## texture at once, before the viewport had rendered a frame (it renders from the next frame on, and the first one, compiling the
## shaders, can take seconds on a slow or software renderer), so the player saw black and took it for broken. The sea veil and the
## loading line stay until the viewport has rendered LAND_FRAMES frames while shown (land_shown()).
const LAND_FRAMES := 2
const LOADING_TEXT := "Raising the land..."
const LOADING_NOTE := "The map appears in a moment."
var _land_from := -1  ## Engine.get_frames_drawn() when the viewport first rendered live (-1: not yet)
var _land_shown := false


## True once the board's viewport has drawn the land (until then the board shows the sea veil and "Raising the land...").
func land_shown() -> bool:
	return _land_shown


func _watch_land(frames: int = -1) -> void:
	if _land_shown:
		return
	var now := frames if frames >= 0 else Engine.get_frames_drawn()
	if _land_from < 0:
		_land_from = now
	elif now - _land_from >= LAND_FRAMES:
		_land_shown = true
		if overlay != null:
			overlay.modulate.a = 1.0
		queue_redraw()


func _draw() -> void:
	if prepared and _land_shown:
		draw_texture_rect(_vp.get_texture(), Rect2(Vector2.ZERO, size), false)
		return
	draw_rect(Rect2(Vector2.ZERO, size), SEA_VEIL)
	var f := get_theme_default_font()
	var w: float = f.get_string_size(LOADING_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	draw_string(f, Vector2((size.x - w) * 0.5, size.y * 0.5), LOADING_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UiPalette.TEXT_PRIMARY)
	var w2: float = f.get_string_size(LOADING_NOTE, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(f, Vector2((size.x - w2) * 0.5, size.y * 0.5 + 34.0), LOADING_NOTE, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiPalette.TEXT_SECONDARY)


# ------------------------------------------------------------------ input

func _gui_input(event: InputEvent) -> void:
	if not prepared:
		return
	var dz := trackpad_zoom(event)
	if dz != 0.0:
		zoom_at((event as InputEventGesture).position, dz)
		accept_event()
		return
	if event is InputEventPanGesture or event is InputEventMagnifyGesture:
		accept_event()  ## a sideways two-finger scroll: nothing to do, but the board keeps it
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			zoom_at(mb.position, 0.07 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -0.07)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and map != null and map.has_method("click_swallowed") and map.click_swallowed(get_global_transform() * mb.position):
				_press = false  ## newcomer round 2: where a card just closed or shrank, a click does nothing on the board
				_drag = false
				accept_event()
				return
			if mb.pressed:
				_press = true
				_drag = false
				_press_pos = mb.position
				stop_glide()
				_drag_ground = unproject(mb.position)
				if mb.double_click and not _playing:
					var pid := pick_province(mb.position)
					if can_closeup(pid):
						if map != null and map.selected_province_id != pid:
							map.select_province(pid)
						enter_closeup(pid)
					elif not pid.is_empty():
						focus_on(pid)
			else:
				if _press and not _drag:
					click(mb.position)
				_press = false
				_drag = false
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_press = mb.pressed
			_drag = mb.pressed
			if mb.pressed:
				stop_glide()
				_drag_ground = unproject(mb.position)
			accept_event()
		elif CodexLink.is_open_click(mb) and not march_tip(_province_under(mb.position)).is_empty():
			# "Like every strategy game" (players of rounds 1 and 2, and two of the first-game lane's): with an army picked, a right-click on another
			# province marches there. It opened the Codex over the whole screen. Everywhere else it still does.
			stop_glide()
			map.select_province(_province_under(mb.position))
			accept_event()
		elif CodexLink.is_open_click(mb):
			var key := codex_key_at(mb.position)
			if not key.is_empty() and map != null:
				map.request_codex(key)
			elif map != null and map.get("ui_cancel") != null:
				map.ui_cancel.cancel(true)  ## UX-1 (§1.4): a right-click on empty board closes the topmost thing, like Esc
			accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _press and not _drag and mm.position.distance_to(_press_pos) > DRAG_START:
			_drag = true
		if _drag:
			## the ground under the hand stays under the hand
			_snap_rig()
			var now := unproject(mm.position)
			_move_goal(_drag_ground - now)
			_snap_rig()
		else:
			hover(mm.position)


## A click on the board (also what tests and tools call): skips a playback; otherwise selects the army
## formation under it, or the province. With one of your armies selected, a click on another
## province's army (or its land) orders the move there, exactly as on the 2D map.
func click(local: Vector2) -> void:
	if _playing:
		skip_playback()
		return
	if map == null:
		return
	var on_plate := plate_province_at(local)  ## a province's name plate is over the figures and the land: it is what was clicked
	var aid := army_at(local) if on_plate.is_empty() else ""
	if not aid.is_empty():
		click_army(aid)
		return
	var pid := on_plate if not on_plate.is_empty() else province_at(local)
	if not pid.is_empty():
		map.select_province(pid)


## An army formation or its count plate was clicked. Its plate (`plate`) is the army's own handle: it selects that army, and clicked
## again the next army in its province (MapScreen.click_army_plate, newcomer round 3). Its figures stand on its land: with one of your
## armies selected elsewhere, a click on them orders the march there, as a click on the land does.
func click_army(aid: String, plate: bool = false, cycle: bool = true) -> void:
	if map == null or map.state == null:
		return
	var army: Army = map.board_army(aid)  # the formation clicked stands on the board the queued musters leave (note 10)
	if army == null:
		army = map.state.find_army(aid)
	if army == null:
		return
	if plate and map.has_method("click_army_plate"):
		map.click_army_plate(aid, cycle)  ## `cycle`: BoardOverlay.plate_cycles (a folded group's lead only)
		return
	var mover: Army = map.board_army(map.selected_army_id)  # ARM-1: the selected army may be one a queued muster forms
	if mover != null and mover.owner == map.viewing_faction_id and mover.location != army.location:
		map.select_province(army.location) ## your army is selected: this orders the move there
	elif map.has_method("click_army_plate"):
		map.click_army_plate(aid)
	else:
		map.select_army(aid)


## The mouse is over `local`: the province and army under it, the ground's hover band, the move preview.
func hover(local: Vector2) -> void:
	var on_plate := plate_province_at(local)  ## ticket 16: the plate's province, as its tooltip and a click there say
	var pid := on_plate if not on_plate.is_empty() else province_at(local)
	var aid := army_at(local) if on_plate.is_empty() else ""
	hover_army = aid
	set_meta(CodexLink.META, TooltipText.codex_for("army_units") if not aid.is_empty() else TooltipText.codex_for("province"))
	## newcomer round 3: an army's plate selects its army (click_army), so over a plate no march is forecast, unless a destination is
	## being picked (then the plate's province is one)
	var plate := ""
	if overlay != null and map != null and not (map.get("cards") != null and map.cards.marching):
		plate = overlay.army_plate_at(get_global_transform() * local)
	if pid == hover_id and plate == _hover_plate:
		return
	hover_id = pid
	_hover_plate = plate
	if map != null:
		if not plate.is_empty():
			map.clear_preview()
		elif pid.is_empty():
			map.leave_preview()  ## UX-3: the forecast stays (dimmer) in the card, so the pointer can travel to its "i"
		else:
			map.preview_move(pid)
		_sync_marks()
	if overlay != null:
		overlay.queue_redraw()


func codex_key_at(local: Vector2) -> String:
	if plate_province_at(local).is_empty() and not army_at(local).is_empty():
		return TooltipText.codex_for("army_units")
	if not pick_province(local).is_empty():
		return TooltipText.codex_for("province")
	return ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and prepared:
		hover_army = ""
		if not hover_id.is_empty():
			hover_id = ""
			_hover_plate = ""
			if map != null:
				map.leave_preview()
			_sync_marks()


## The tooltip of whatever is under the mouse: an army's breakdown (as its 2D badge), or the province's
## (as its 2D region), with the 3D board's marks in words and the income breakdown.
func _get_tooltip(at_position: Vector2) -> String:
	if not prepared or map == null or map.state == null:
		return ""
	var on_plate := plate_province_at(at_position)
	var aid := army_at(at_position) if on_plate.is_empty() else ""
	if not aid.is_empty():
		var there: Army = map.board_army(aid)
		var marching := march_tip(there.location) if there != null else ""
		return marching if not marching.is_empty() else overlay.army_brief(aid)
	var pid := on_plate if not on_plate.is_empty() else province_at(at_position)
	if pid.is_empty():
		return ""
	var marching := march_tip(pid)
	if not marching.is_empty():
		return marching
	return BoardOverlay.without_marks(overlay.province_tooltip(pid))  # newcomer round 17: it hid the neighbours; the plate and the "?" keep the marks


func _province_under(local: Vector2) -> String:
	var on_plate := plate_province_at(local)
	return on_plate if not on_plate.is_empty() else province_at(local)


## While a march waits for its province and `pid` could be it: two short lines, what the place is and what a click does; "" otherwise.
## Players of three rounds, and the first-game lane's six: the hover box covered the provinces to choose from, and over an army it said
## "Click to select this army" where a click orders the march. The forecast is in the army's card.
func march_tip(pid: String) -> String:
	if map == null or map.state == null or not map.has_method("move_armed") or not map.move_armed() or map.state.find_province(pid) == null:
		return ""
	var mover: Army = map.board_army(map.selected_army_id)
	if mover == null or mover.owner != map.viewing_faction_id or mover.location == pid:
		return ""
	var place: String = overlay.province_tooltip(pid).split("\n\n")[0]
	var can := bool(map.orders.move_forecast(mover.id, pid).get("ok", false)) if map.orders != null else false
	return "%s\n%s" % [place, "Click to march here (its forecast is in the army's card)." if can \
		else "This army has its march already." if map.orders != null and not map.orders.march_target(mover.id).is_empty() else "This army can't reach it this turn."]


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or not prepared or not _keys_allowed():
		return
	match k.keycode:
		KEY_ESCAPE:
			## UX-1 (§1.4): Esc is the map screen's one cancel: it closes the topmost thing (a card, a lens) before the
			## close-up. The screen's own handler gets the key; nothing is decided here.
			pass
		KEY_SPACE:
			if _playing:
				skip_playback()
				get_viewport().set_input_as_handled()
		KEY_C, KEY_HOME:
			exit_closeup(true)
			focus_capital()
			get_viewport().set_input_as_handled()
		KEY_F:
			fit_whole()
			get_viewport().set_input_as_handled()
		KEY_L:
			look = "painted" if wv.look == "cel" else "cel"
			wv.set_look(look)
			wv.set_effects(true)
			get_viewport().set_input_as_handled()
		KEY_EQUAL, KEY_KP_ADD:
			zoom_at(size * 0.5, 0.1)
			get_viewport().set_input_as_handled()
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom_at(size * 0.5, -0.1)
			get_viewport().set_input_as_handled()


## Mean frames per second over the recent frames (perf probes).
func measured_fps() -> float:
	if fps_samples.is_empty():
		return 0.0
	var sum := 0.0
	for d in fps_samples:
		sum += float(d)
	return float(fps_samples.size()) / maxf(sum, 0.0001)
