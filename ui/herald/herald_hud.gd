class_name HeraldHud
extends RefCounted
## 12-22 announcement panels on the game screen: the host of HeraldPanel, with the smallest hooks in GameScreen (one line builds it,
## announce_turn_start() calls begin() first and announce() last, _update_hud calls refresh()).
##
## WHEN: announce_turn_start() runs once the turn has resolved and its marches have played on the board, after the handoff cover in a
## hot-seat game, so a panel is never on top of the playback and never in front of the cover (it has a layer of its own between the
## Overlays layer and the HandoffLayer). If a battle is being watched then (Settings: watch my battles), the panels wait for it to close.
## WHAT: Herald.build over the VIEWER'S own report and view (GameSession.turn_report_for / state_for / view_before), so a seat is only
## told what it may know. Each panel is told once per seat and game; a loaded game does not tell its last turn again.
## The setting (HeraldSettings: All / Major only / Off) is read each turn. While it shows a kind of news, the game screen's turn-start
## notice for the same news stays down (covers(), take_land()): said once, not twice.

const LAYER := 15  # between GameScreen's Overlays (10) and HandoffLayer (20)

var game: GameScreen
var layer: CanvasLayer = null
var panel: HeraldPanel = null
var _told := {}  # "<faction id>|<session>" -> {panel id: true}
var _land := {}  # the land alert announce_land() handed over this turn start
var _session_id := 0
var _loaded_turn := 0  # the report turn a loaded game came back at: already told before it was saved
var _seat := ""  # whose panels are up


func _init(p_game: GameScreen) -> void:
	game = p_game


func mode() -> String:
	return HeraldSettings.load_from().mode


## The person at the controls while they give orders; "" otherwise (the cover, a computer's turn, watch mode, game over).
func viewer() -> String:
	var s := game.session
	if s == null or s.phase() != GameSession.Phase.ORDERS or game.is_watching() or game.handoff.visible:
		return ""
	var fid := s.current_player()
	return "" if s.is_computer(fid) or not s.players().has(fid) else fid


## Whether the panels tell news of event type `type` now (Herald.covers): the game screen then leaves its own notice of it down.
const MOST := 2  ## the announcements a turn's start shows


func covers(type: String) -> bool:
	return not viewer().is_empty() and Herald.covers(mode(), type)


## announce_turn_start()'s first line: a new turn start, nothing handed over yet.
func begin() -> void:
	_land = {}


## announce_land(): the land alert it would put in a notice. True when a panel takes it instead.
func take_land(alert: Dictionary) -> bool:
	if not covers("land"):
		return false
	_land = alert.duplicate(true)
	return true


## The panels this seat has not been told yet, in order, as the setting allows.
func pending() -> Array:
	var fid := viewer()
	if fid.is_empty():
		return []
	_sync_session()
	var s := game.session
	var report := s.turn_report_for(fid)
	var all := Herald.build(report, s.state_for(fid), fid, {"before": s.view_before(fid) if int(report.get("turn", 0)) > 0 else null, "land": _land})
	var told: Dictionary = _told.get(_key(fid), {})
	var loaded_prefix := "t%d." % _loaded_turn
	return Herald.for_mode(all, mode()).filter(func(it): return not told.has(String(it.id)) \
		and not (_loaded_turn > 0 and String(it.id).begins_with(loaded_prefix) and String(it.key) != "land"))


## announce_turn_start()'s last line: shows what is pending. Returns the panels it shows now ([] for none, or while they wait for a
## battle being watched to close).
func announce() -> Array:
	var items := pending()
	if items.is_empty():
		return []
	if game.battle_host != null and game.battle_host.visible:
		var seat := viewer()
		var turn := game.session.turn_number()
		game.battle_host.visibility_changed.connect(func():
			if not game.battle_host.visible and viewer() == seat and game.session.turn_number() == turn:
				announce(), CONNECT_ONE_SHOT)
		return []
	_ensure_panel()
	_seat = viewer()
	# Players, round 2 (all three: "up to six popups at the start of a turn"): the most important few (Herald.build ranks them), and the rest
	# are told in the Chronicle, where each has its card.
	var rest := items.slice(MOST)
	items = items.slice(0, MOST)
	for it in rest:
		_told[_key(_seat)] = _told.get(_key(_seat), {})
		_told[_key(_seat)][String(it.get("id", ""))] = true
	panel.present(items, rest.size())
	return items


## 12-23: panels that are not news of the turn (the guide's welcome to a first game): shown as they are, whatever the setting says,
## since the player asked for them.
func present_own(items: Array) -> void:
	_ensure_panel()
	_seat = viewer()
	panel.present(items)


func is_up() -> bool:
	return panel != null and panel.visible


## GameScreen._update_hud: the panels follow the seat, like the research panel: gone on the cover, at game over, for another player.
func refresh() -> void:
	if is_up() and viewer() != _seat:
		panel.present([])


## A battle that starts by itself while a panel is up (Settings: watch my battles) is the one thing the panels wait for: those not
## yet read come back when the battle screen closes.
func _on_battle_visibility() -> void:
	if game.battle_host.visible and is_up():
		_held = panel.items.slice(panel.index)
		_held_seat = _seat
		panel.present([])
	elif not game.battle_host.visible and not _held.is_empty():
		var held := _held
		_held = []
		if viewer() == _held_seat and not is_up():
			_seat = _held_seat
			panel.present(held)


var _held: Array = []
var _held_seat := ""


func _ensure_panel() -> void:
	if panel != null:
		return
	# Its own layer, above the Overlays layer (so the turn's report, opened by itself after it, is under it) and under the HandoffLayer
	# (so nothing of it is ever in front of the cover between two players).
	layer = CanvasLayer.new()
	layer.name = "HeraldLayer"
	layer.layer = LAYER
	game.add_child(layer)
	panel = HeraldPanel.new()
	panel.shown.connect(_on_shown)
	panel.action_requested.connect(_on_action)
	panel.read_more_requested.connect(_on_read_more)
	layer.add_child(panel)
	# Players, round 2 (Candlewake, t10): the panel lay over half the war horn's notice, both of them text. One at a time: the notice waits.
	panel.visibility_changed.connect(func(): game.notice_panel.modulate.a = 0.0 if is_up() else 1.0)
	if game.battle_host != null:
		game.battle_host.visibility_changed.connect(_on_battle_visibility)


func _key(fid: String) -> String:
	return "%s|%d" % [fid, game.session.get_instance_id()]


func _sync_session() -> void:
	var id := game.session.get_instance_id()
	if id == _session_id:
		return
	_session_id = id
	_loaded_turn = game._report_turn() if not game.loaded_header.is_empty() else 0


## A panel came up: it is told, and its sting sounds unless the turn report's cues have just played it (GameAudio.report_cues), or
## another player is in the room of a hot-seat fog game.
func _on_shown(item: Dictionary) -> void:
	var fid := viewer()
	if fid.is_empty():
		return
	var key := _key(fid)
	if not _told.has(key):
		_told[key] = {}
	_told[key][String(item.get("id", ""))] = true
	var sound := String(item.get("sound", ""))
	if sound.is_empty() or sound == "war_horn" or game._hotseat_fog():
		return  # the war horn is the land notice's own (GameScreen.sound_war_horn), once a turn
	if GameAudio.report_cues(game.session.turn_report_for(fid).get("events", [])).has(sound):
		return
	GameAudio.sfx(sound)


func _on_action(item: Dictionary) -> void:
	match String(item.get("action", "")):
		"battle":
			game.open_battle_report(item.get("battle", {}))
		"map":
			game.map.selected_army_id = ""  # so the click can't be taken as a move order for a selected army
			game.map.focus_province(String(item.get("province", "")))
		"research":
			if game.research_hud != null:
				game.research_hud.open_panel()


func _on_read_more(item: Dictionary) -> void:
	if game.chronicle_hud != null:
		game.chronicle_hud.open(String(item.get("chronicle", "")))
