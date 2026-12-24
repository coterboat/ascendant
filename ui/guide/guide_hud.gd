class_name GuideHud
extends Node
## 12-23 (docs/cloud-run-1223-firstgame.md): the guide of the guided first games on the game screen: it keeps GuideScript told of what the
## player does, shows the step due on GuideCard and points at the thing with GuidePointer. In any other game it is idle, and the old
## first-game card (FirstGameGuide) has its place.
##
## It gives no order and changes no rule. Hooks in GameScreen: _bind makes it, start_game and load_game call begin(), _update_hud calls
## refresh(), _show_victory calls ended(). Between those it looks again a few times a second, since a selection, a march being picked
## and an open panel are no events of the game.
##
## The guide's place (what is done and skipped) is kept in the settings file's [first_game] section, so a loaded game goes on with it.

const SECTION := "first_game"
const LOOK_S := 0.15
const LAYER := 14  # over GameScreen's Overlays (10), under the announcement panels (15) and the handoff cover (20)

var game: GameScreen
var script_: GuideScript = null  # null in a game that is not guided
var card: GuideCard
var layer: CanvasLayer
var pointer: GuidePointer
var farewell: GuideFarewell = null
var _did := {}
var _turn := 0
var _facts := {}
var _wait := 0.0
var _scrolled := ""
var _shown := ""


func _init(p_game: GameScreen) -> void:
	name = "GuideHud"
	game = p_game
	card = GuideCard.new()
	card.skip_pressed.connect(skip_step)
	card.stop_pressed.connect(stop)
	card.resume_pressed.connect(resume)
	card.page_pressed.connect(_on_page)
	game.map.add_over_table(card)
	layer = CanvasLayer.new()
	layer.name = "GuideLayer"
	layer.layer = LAYER
	add_child(layer)
	pointer = GuidePointer.new()
	layer.add_child(pointer)


func guided() -> bool:
	return script_ != null


## A game begins on this screen. `loaded`: a save, whose guide goes on from the settings file.
func begin(loaded: bool = false) -> void:
	script_ = null
	_did = {}
	_turn = 0
	_shown = ""
	card.visible = false
	pointer.clear()
	if farewell != null:
		farewell.visible = false
	var s := game.session
	if s == null or s.phase() == GameSession.Phase.INVALID:
		return
	var humans := s.players().filter(func(f): return not s.is_computer(f))
	var scenario := FirstGameSetup.scenario_of(s.state_for(String(humans[0])), humans) if humans.size() == 1 else ""
	game.map.table().hang("guide", card if not scenario.is_empty() else game.first_game_guide)
	if scenario.is_empty():
		return
	script_ = GuideScript.new(scenario)
	if loaded:
		script_.restore(_load())
	game.plan_hud.first_game = false  # one lesson at a time: End turn ends the turn here


## The tray's line in a guided game: what wins it. The card says what to do now.
func goal_line() -> String:
	return String(FirstGameData.CARD.goal).format(script_.names(_look_quietly()))


func _look_quietly() -> Dictionary:
	return {"state": game.map.state, "fid": game.session.current_player()}


## The panel that opens a guided game, once, on turn 1.
func welcome() -> void:
	if not guided() or game.session.turn_number() != 1 or game.herald_hud == null:
		return
	var row: Dictionary = FirstGameData.WELCOME.get(script_.scenario, {})
	if row.is_empty():
		return
	refresh()
	var names := script_.names(_facts)
	game.herald_hud.present_own([{"id": "guide.welcome", "key": "guide", "title": String(row.title).format(names),
		"lines": Array(row.lines).map(func(l): return String(l).format(names)), "image": String(row.image), "kind": "news", "tone": "good",
		"sound": "", "action": "", "chronicle": ""}])


## The Research button's "!" waits for its own lesson: until then it only pulls the eye off the thing being taught.
func hushes_research() -> bool:
	if not guided() or script_.stopped:
		return false
	var lesson := script_.step("research")
	return lesson.is_empty() or (not script_.settled("research") and game.session.turn_number() < int(lesson.get("from", 1)))


func skip_step() -> void:
	var s := script_.current(_facts) if guided() else {}
	if s.is_empty():
		return
	script_.skip(String(s.id))
	_save()
	refresh()


func stop() -> void:
	if guided():
		script_.stopped = true
		_save()
		refresh()


func resume() -> void:
	if guided():
		script_.stopped = false
		_save()
		refresh()


func _on_page() -> void:
	var s := script_.current(_facts) if guided() else {}
	if not String(s.get("codex", "")).is_empty():
		game.open_codex(String(s.codex))


## Looks at the game, ticks what was done, and shows the step due.
func refresh() -> void:
	if not guided():
		return
	_facts = _look()
	if _facts.is_empty():
		card.visible = false
		pointer.clear()
		return
	if not script_.note(_facts).is_empty():
		_save()
	if script_.stopped:
		card.show_stopped()
		pointer.clear()
		return
	var s := script_.current(_facts)
	var before := card.say_label.text
	if s.is_empty():
		card.show_step(script_.idle_words(_facts), "", script_.count(), false, false)
	else:
		card.show_step(script_.words(s, _facts), script_.words(s, _facts, "more"), script_.count(), true, not String(s.get("codex", "")).is_empty())
	if card.say_label.text != before:
		game.map.table().queue_layout()
	_shown = String(s.get("id", ""))
	_point()


## The step on the card now ("" while idle, stopped or not guided).
func showing() -> String:
	return _shown if guided() and card.visible and not script_.stopped else ""


## The guided game is over: the last steps tick, the card goes, and the farewell card comes over the victory screen. `victory` is the ending the game screen shows.
func ended(victory: Dictionary) -> void:
	if not guided():
		return
	var s := game.session
	var fid := String(s.players().filter(func(f): return not s.is_computer(f))[0])
	var facts := {"state": s.state_for(fid), "fid": fid, "turn": s.turn_number(), "over": true,
		"events": s.turn_report_for(fid).get("events", [])}
	script_.note(facts)
	_save()
	card.visible = false
	pointer.clear()
	GameSettings.mark_hint_seen(GameSettings.HINT_FIRST_GAME)  # the first full game after this one needs no first-turn card
	if farewell == null:
		farewell = GuideFarewell.new()
		farewell.play_requested.connect(func(who: String): game._switch(SceneFlow.make_game(NewGameScreen.full_game_config(who))))
		farewell.lesson_requested.connect(func(id: String): game._switch(SceneFlow.make_game(FirstGameSetup.config(id))))
		farewell.title_requested.connect(func(): game._go_to_title())
		game.overlays.add_child(farewell)
	farewell.show_for(script_.scenario, String(victory.get("winner", "")) == fid, script_.names(facts))
	game._raise(farewell)


func _process(delta: float) -> void:
	if not guided():
		return
	_wait += delta
	if _wait >= LOOK_S:
		_wait = 0.0
		refresh()
	elif card.visible and pointer.visible:
		_point()


## The facts GuideScript reads, or {} while the player is not giving orders (the turn plays out, a computer's turn, the end).
func _look() -> Dictionary:
	var s := game.session
	if s == null or s.phase() != GameSession.Phase.ORDERS or s.is_computer_turn() or game.map.state == null or game.map.orders == null \
			or (game.map.board != null and (game.map.board.is_playing() or (DisplayServer.get_name() != "headless" and not game.map.board.land_shown()))):
		return {}
	var turn := s.turn_number()
	if turn != _turn:
		if _turn > 0 and game.map.board != null and game.map.board.prepared:
			game.map.board.fit_whole(true)  # the playback leaves the camera on the last fight; the next thing to do may be off the screen. At once, not a glide: three fresh players clicked a thing that slid away
		_turn = turn
		_did = {}
	if game.battle_host.visible or game.battle_viewer.visible:
		_did["watched"] = true
	if game.chronicle_hud.is_open():
		_did["chronicle"] = true
	var fid := s.current_player()
	return {"state": game.map.state, "board": game.map.board_state(), "fid": fid, "turn": turn, "orders": s.current_orders(),
		"events": s.turn_report_for(fid).get("events", []) if turn > 1 else [], "army": game.map.selected_army_id,
		"province": game.map.selected_province_id, "marching": game.map.cards.marching, "gold": int(game.map.orders.gold_after_recruits().gold_after),
		"did": _did}


# --- the pointer ----------------------------------------------------------------------------------------

func _point() -> void:
	if not is_inside_tree() or _facts.is_empty() or _busy():
		pointer.clear()
		return
	pointer.still = bool(BattleFx.settings().get("reduced_motion", false)) if not pointer.visible else pointer.still
	var top := game._top_overlay()
	var list: Array = script_.points(_shown, _facts)
	var panel := game.research_hud.panel if game.research_hud != null else null
	if panel != null and top == panel and not ["research", "queue"].has(_shown):
		# opened before its lesson: it may as well be picked now; after that, the way back
		var free: bool = not script_.step("research").is_empty() and not script_.settled("research")
		list = [["pick", "", "pick"]] if free or game.research_hud.asks_for_pick() else [["close_research", "", "close"]]
	for p in list:
		var spot := _spot(String(p[0]), String(p[1]), top)
		if not spot.is_empty():
			if String(p[0]) == "plate" and game.map.move_armed() and not game.map.cards.marching:
				game.map.disarm_move()  # the click the guide asks for opens the place's card: it must not send the selected army there
			pointer.point_at(spot.rect, "" if spot.get("bare", false) else String(FirstGameData.POINTS[spot.get("say", p[2])]), bool(spot.get("round", false)), spot.get("clear_of", Rect2()),
				_plates(spot.rect) if ["army", "province", "plate"].has(String(p[0])) else [])
			return
	pointer.clear()


## The army plates on the map but the one pointed at, so the pointer's tag covers no other army.
func _plates(but: Rect2) -> Array:
	var board = game.map.board
	if board == null or board.overlay == null or not board.overlay.has_method("army_plate_rects"):
		return []
	return board.overlay.army_plate_rects().filter(func(r): return not (r as Rect2).intersects(but))


## Something covers the table that the guide has nothing to say about: a battle, an announcement, the menu.
func _busy() -> bool:
	if game.herald_hud != null and game.herald_hud.is_up():
		return true
	var top := game._top_overlay()
	if top == null:
		return game.map.ui_cancel.is_open("modal")  # the map's own windows: the Rulers panel, the cast dialog
	return (game.research_hud == null or top != game.research_hud.panel)


## {"rect", "round"} of a thing on the screen now, or {} when it isn't there.
func _spot(kind: String, arg: String, top: Control) -> Dictionary:
	if top != null and not ["pick", "queue", "close_research"].has(kind):
		return {}
	match kind:
		"province":
			var at: Vector2 = game.watch_markers.point_of(arg)
			return {"rect": Rect2(at - Vector2(30, 30), Vector2(60, 60)), "round": true} if at.x > -9999.0 else {}
		"army":
			return _army_spot(arg)
		"plate":
			var board = game.map.board
			var plate: Rect2 = board.overlay.province_plate_rect(arg) if board != null and board.overlay != null and board.overlay.has_method("province_plate_rect") else Rect2()
			return {"rect": plate} if plate.size.x > 0.0 else _spot("province", arg, null)
		"card", "storm":
			var overlay = game.map.board.overlay if game.map.board != null else null
			if kind == "storm" and overlay != null and overlay.has_method("storm_button_rect"):
				var over: Rect2 = overlay.storm_button_rect(arg)
				if over.size.x > 0.0:
					return {"rect": over}  # the button over the fort, which the card's words name; the card's own tick when it is not there
			var button := game.map.cards.find_child(arg if kind == "card" else "StormNowToggle", true, false) as Control
			var spot := _control_spot(button)
			if not spot.is_empty():
				spot["clear_of"] = game.map.cards.get_global_rect()  # the tag stands outside the card, so it hides none of its words
				spot["bare"] = beside(spot.rect, _card_buttons())  # the tag would hang on that button instead: the ring alone, then
			return spot
		"seal":
			return _control_spot(game.end_turn_button)
		"research":
			return _control_spot(game.research_hud.chip)
		"watch":
			for b in game.watch_markers.buttons():
				if (b as Control).is_visible_in_tree():
					return _control_spot(b)
		"pick":
			var spot := _first_of(game.research_hud.panel.buttons) if top != null else {}
			if not spot.is_empty():
				spot["clear_of"] = spot.rect
			return spot
		"queue":
			var spot := _first_of(game.research_hud.panel.queue_buttons) if top != null else {}
			if not spot.is_empty():
				spot["clear_of"] = spot.rect  # beside it: the other button stands right above
			return spot
		"close_research":
			return _control_spot(game.research_hud.panel.close_button)
	return {}


func _army_spot(id: String) -> Dictionary:
	var board = game.map.board
	if board != null and board.overlay != null and board.overlay.has_method("army_plate_rect"):
		var r: Rect2 = board.overlay.army_plate_rect(id)
		if r.size.x > 0.0:
			return {"rect": r}
	var a := game.map.board_army(id)
	if a != null and board != null and board.overlay != null and board.overlay.has_method("stack_chip_rect"):
		var chip: Rect2 = board.overlay.stack_chip_rect(id)
		if chip.size.x > 0.0:
			return {"rect": chip, "say": "stack"}  # several armies here: the plate is folded into the "+N"
	return _spot("province", a.location, null) if a != null else {}


## The first button of a {node: button} set that can be pressed and is in view; when none is in view, the first is scrolled there.
func _first_of(set_: Dictionary) -> Dictionary:
	var first: Control = null
	for key in set_:
		var b := set_[key] as Button
		if b == null or not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree() or AscensionRules.is_oath(String(key)):
			continue
		var r := _seen_rect(b)
		if r.size.y >= b.size.y * 0.8:
			return {"rect": r}
		if first == null:
			first = b
	return _control_spot(first)


## Whether one of `others` stands to the right of `rect` on its row.
static func beside(rect: Rect2, others: Array) -> bool:
	return others.any(func(o): return o.position.x >= rect.end.x and absf(o.get_center().y - rect.get_center().y) < rect.size.y * 0.5)


## Where the buttons in view on the selection's card are.
func _card_buttons() -> Array:
	return game.map.cards.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.get_global_rect())


func _control_spot(c: Control) -> Dictionary:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree() or (c is BaseButton and (c as BaseButton).disabled):
		return {}
	if c is BaseButton and (c as BaseButton).toggle_mode and (c as BaseButton).button_pressed:
		return {}  # already open or ticked: pressing it again would undo it
	var r := _seen_rect(c)
	if r.size.y >= c.size.y * 0.6 and r.size.x > 4.0:
		return {"rect": r}
	var key := "%s|%d" % [c.name, c.get_instance_id()]
	if _scrolled != key:  # once a target, so the player's own scrolling is never fought
		_scrolled = key
		var up := c.get_parent()
		while up != null and not up is ScrollContainer:
			up = up.get_parent()
		if up != null:
			(up as ScrollContainer).ensure_control_visible(c)
	return {}


## The part of `c` its scroll boxes leave in view.
static func _seen_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var up := c.get_parent()
	while up is Control:
		if up is ScrollContainer or (up as Control).clip_contents:
			r = r.intersection((up as Control).get_global_rect())
		up = up.get_parent()
	return r


# --- kept between sittings --------------------------------------------------------------------------------

func _save() -> void:
	var cfg := ConfigFile.new()
	var path := GameSettings.default_path
	var existed := FileAccess.file_exists(path)
	if existed:
		cfg.load(path)
	GameSettings.stamp_new_file(cfg, existed)
	cfg.set_value(SECTION, "guide", script_.to_dict())
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	cfg.save(path)


func _load() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(GameSettings.default_path) != OK:
		return {}
	var d = cfg.get_value(SECTION, "guide", {})
	return d if d is Dictionary else {}
