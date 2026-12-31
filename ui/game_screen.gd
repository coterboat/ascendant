class_name GameScreen
extends Control
## The one main screen of a hotseat game (#6, #7, #8). It hosts the MapScreen for the player at the
## controls and fills the Table over it (UX-1, #194; design/UX_WAR_TABLE.md §1): the system row's Research, Magic, Ruler,
## Chronicle, Turn report, Lenses, Codex and ? buttons, the opponent plaque and Menu, the End turn seal (Results takes its place
## at the end of a game). On top of the map it shows the turn report at the start of each player's turn, the battle report
## viewer, the codex, the victory screen and the handoff cover between players.
## Everything goes through GameSession: this screen reads the session and calls its API. It never
## changes rules state itself and holds no rules math. The map's orders are backed by the session's
## order books (OrdersController in session mode), and every forecast comes from Forecast.
##
## Layers, bottom to top:
##   the map (this Control): the board, the Table, the first-game guide (#282: over the Table, under the map's own panels, such
##             as the Rulers panel, which cover it when they open), and the notice beside it (#290: "Game saved", "Game loaded",
##             in the same place, under the realm plaque; the map's panels and every overlay cover it, and it never blocks the map)
##   Overlays (CanvasLayer 10): victory screen, turn report, battle report viewer, codex, setup errors,
##             quit confirmation, the game menu, the save dialog, the load screen and settings. Each opens
##             on top of whatever is already open (_raise), so the codex opened from a report's "?" sits
##             above the report, and closing it shows the report again.
##   HandoffLayer (CanvasLayer 20): the handoff cover, above everything, so nothing leaks between players.
##
## Saving (SaveGame, SaveStore): the game saves itself at the start of every turn, once the last turn
## has resolved and before any computer seat plans the new one (and at the start of turn 1); the store
## keeps the last three autosaves. Menu (top right, or Esc) has Save game (name it, or keep the
## timestamped default), Load game, Settings and Quit to title. A save is always the game as it stood at
## the start of the turn, with the computer's dice from that moment, so orders queued during a turn are
## not saved: the save dialog, the quit question and the load notice all say so. Loading (load_game)
## replays the save into a new session; a hotseat game comes back behind the handoff cover.
##
## Codex links (#8): every number on the map (and in the reports and the victory screen) names its
## codex entry in its tooltip; right-click or F1 while hovering opens the codex there (CodexLink).
## Colours follow the seat: the map, the battle report and the victory screen get the session's seat
## order (UiPalette).
##
## Computer seats (#35): config "ai" ({faction id: "easy" or "normal"}) gives seats to the computer.
## One AISeat plays them for the whole game (one AIPlayer and one seeded RNG per seat). After every
## End turn (and at the start) it plays each computer seat that is due, so with one human there is no
## handoff at all: the human ends the turn, the computer gives its orders from the start-of-turn state
## (never seeing the human's), the turn resolves and the human gets the turn report, with the
## computer's notes for that turn in a collapsible section. A computer in seat 1 plays at the start of
## each turn, before the human, from the same start-of-turn state. The opponent plaque (top right) names the computer
## faction with its "Computer (Normal)" tag. Two humans play exactly as before. With no human seat at
## all (watch mode), End turn becomes Next turn and plays one whole turn per press.
##
## Sound (GameAudio, through its static shortcuts; it never sees the session): the map theme and the map
## bed while a game runs, end_turn on End turn, turn_start on the handoff cover and when a new turn
## starts for the only human, the turn report's headline cues (GameAudio.report_cues) as each new report
## opens, battle music and bed over the ducked map theme while the battle report viewer is open, and the
## victory or defeat sting with the victory screen (GameAudio.ending_sting). Buttons click by themselves.
##
## API:
##   start_game(config)   config = {"players": [faction ids in seat order], "seed": int, "ai": {faction id:
##                        level}}. "ai" is optional (absent: every seat is human). #184: "temperaments" ({faction id:
##                        "normal" or "aggressive"}, AISeat.temperaments_for) gives computer seats their style; without it
##                        every computer plays "normal", as before. Missing keys get
##                        default_config() values: the Crown and the Clans, and a random seed. A game seats two of the
##                        three factions (CW-0, #251): starting_state builds it through GameState.create.
##                        A system is in the game only when the config asks for it (MVP-2, #163: the new game screen and
##                        Quick start ask for all six, NewGameScreen.default_systems; a config without the keys is the
##                        basic game, byte for byte as before): "rulers": true, or "builds": {faction id: build or preset
##                        id}, "paths", "sieges", "magic", "fog", "independents", or the `-- --rulers` (and so on)
##                        command-line switches for playtests (starting_state()). Maps: "map" names the map (MapRegistry
##                        id; absent, the default Twin Isle, as every config before maps), map_of().
##                        If the screen enters the tree without start_game(), it starts a default game.
##   load_game(save)      plays on from a save (SaveGame): "" or why it can't be loaded, in plain words.
##                        Used by SceneFlow.make_loaded_game and by Menu > Load game (in place).
##   save_game(name)      Menu > Save game: a manual save. "" or why not. autosave() is the turn-start one.
##   open_menu()          the Menu button and Esc: Resume, Save game, Load game, Settings, Quit to title.
##   end_turn()           hands off to the next player, or resolves the turn. With computer seats, the computer then plays at
##                        once. In watch mode: next_turn().
##   seal()               UX-5: the End turn seal: with review before sealing on (plan_hud), it opens the Chronicle's Plan first and
##                        the Plan's own seal calls end_turn(); otherwise it is end_turn().
##   next_turn()          watch mode only: both computers give their orders and the turn resolves.
##   open_turn_report()   the Turn report button and the Chronicle's Full report: the last resolved turn's report, through the
##                        ReportHost, as today's modal (the Chronicle is the presenter and hands it back: open_report()).
##   chronicle_hud        UX-6 (§5.2): the Chronicle's Read side (ChronicleHud): the notification medallions, the right-hand column, pins
##                        and dismissals outside the game, the unread badge on the Chronicle button. When a turn's report is ready it
##                        calls report_ready_effects(context) (the cues, the player's battles, the turn marked seen) instead of the
##                        modal opening; open_battle_report(event) is the card's Battle report.
##   open_controls_help() the ? button: every key and mouse binding (ControlsHelp).
##   report_host          the report seam (UX-1): turn resolved, report ready, opened, closed (ReportHost).
##   watch_battles(events, start = 0) -> String   M3-5: plays battle events (report order) in the battle
##                        host, from events[start]; "" or why not (no game, behind the handoff cover).
##   watch_battle(event) -> String   M3-5: one battle, with the report's other battles as its queue.
##   open_codex(key)      the Codex button, a report's "?", a right-click on a linked number.
##   show_results()       the Results button once the game is over: the victory screen again.
##   open_ruler_panel()   the Ruler button (M2-6, games with rulers only): the map's ruler panel.
##   seal_nudging()       true while the End turn seal pulses: a new player (fewer than two turns ended in this
##                        installation) with an order queued.
## Esc (and a right-click on empty board) go through the map's one dispatcher, map.ui_cancel (UiCancel, §1.4); this screen
## registers its overlays as the "modal" layer and the menu as the last step.
##   session              the GameSession being played. Read it; act through the API above.
##   computer             the AISeat playing the computer seats (it has none in a hotseat game).
##   save_store           where saves go (SaveStore, user://saves unless set before the game starts).
##   next_scene           the screen this one switched to (SceneFlow), e.g. the title after "New game".
##
## Forts and sieges (M3c S-3, #101): `chronicle` (SiegeChronicle) keeps what the game has seen from each resolved
## turn's report (and is rebuilt from the record when a game loads): the turn report's first-siege sentences,
## once per player, and the victory screen's forts built, sieges won and storms.
##
## The 3D board (M3a.1): with Settings "Board: 3D world" (the default), the map is drawn as the 3D world
## (Board3D, world3d/board3d.gd) once this screen is in the tree; "2D map" keeps the 2D board. After a
## turn resolves, its moves, battles and captures play out on the board (from the start-of-turn state
## and the report's events) before the turn report opens. The board stops rendering while the handoff
## cover or a modal overlay covers it. use_board("3d" / "2d") switches it (tests and tools).
## M3a.2: the turn's start is kept with its report (_replay), so every hotseat seat sees the playback
## behind its own handoff, and the report's "Watch this turn again" (watch_turn_again) plays it once more.
##
## Watching battles (M3-5, #60): one BattleHost on the Overlays layer plays every battle playback. The turn
## report's Watch buttons and "Watch your battles (N)", and the battle report viewer's Watch, open it
## (watch_battle(event), watch_battles(events, start)); its Full report opens the viewer over it. With
## Settings "Watch my battles at the start of each turn" on, the player's battles start by themselves once
## the turn's board playback has finished and the report has opened, after any handoff, once per player and
## turn (never in watch mode, or for a loaded game's last turn). Nothing is watched behind the handoff cover,
## and a handoff closes the battle screen. The viewer's side gets the victory or defeat sting (watch_viewer).
##
## Fog of war (M5-2, #113; design/M5_MAGIC_FOG.md §2.1, §2.8, §2.9, §12.1): every screen reads the session through
## viewer() and the per-viewer accessors (state_for, turn_report_for, view_before, memory, intel): the map, its panels and
## tooltips, the Table, the turn report (with its fog header and "what you didn't see"), the battle screens (only
## battles you fought), the board's playback (from view_before, through your own report) and the report's sound. The
## truth is read only on the observer paths: viewer() picks the observer in watch mode and once the game is over (the
## fog lifts), the victory screen, saving and loading, and rebuilding the log of a battle you fought (tests/test_fog_ui.gd
## scans for it). In a hotseat fog game the cover adds its fog line, Ready rebuilds the next seat's screen and clears
## the board's kept frame before the cover lifts (handoff_log records it), and the playback is silent but for the
## ambient bed, because the other player is in the room. The computer's notes name its hidden armies, so under fog they
## wait until the game is over. With fog off every accessor is the truth and nothing here changes.

const SCENE := "res://ui/game_screen.tscn"
const CODEX_SCENE := "res://ui/codex_panel.tscn"
## Sound timing: turn_start lands just after End turn's sound, the report's cues after turn_start.
const TURN_START_DELAY := 0.45
const REPORT_CUE_DELAY := 1.1
## M3-5: the z_index of an overlay opened over the battle screen (above its result card and legend).
const OVER_BATTLE_Z := BattleHost.OVER_Z
## MVP-3 (#177): how dark the turn report's backdrop is (it was 0.45, which left the card's text half readable).
const REPORT_DIM := 0.82
## The Ruler button's help (without fog).
const RULER_HELP := "Your ruler and the enemy ruler, every number explained, with the mandates each side has and how succession works. In the fog, a rival's are the ones you have seen. Your living ruler can sacrifice power for a new mandate here."

var session: GameSession = null
var computer: AISeat = null  # plays the computer seats of `session`
var config := {}  # the config the running game was started with (defaults filled in)
var next_scene: Node = null  # the screen this one handed over to (SceneFlow.switch)
var save_store: SaveStore = null  # SaveStore.new() unless set before start_game / load_game
var autosave_enabled := true
var loaded_header := {}  # the header of the save this game was loaded from ({} for a new game)

# Nodes. Bound or built by _bind(), so the screen also works before it is in the tree (tests).
var map: MapScreen
var overlays: CanvasLayer  # every modal above the map; the last one opened is on top
var handoff: HandoffScreen  # on its own CanvasLayer above everything else
var end_turn_button: Button  # the seal: "End turn" and the order count
var report_button: Button  # the system row's Turn report: today's modal report (the Chronicle's Full report opens it too)
var codex_button: Button
var help_button: Button  # the system row's ?: every key and mouse binding
var chronicle_button: Button  # the system row's Chronicle (UX-6): it opens the column
## The battle of the turn (owner-approved polish, 2026-12-10): a Watch marker on the map at every battle of the turn the viewer saw, once the
## turn's playback has ended and until the next turn starts (refresh_watch_markers).
var watch_markers: WatchMarkers
var chronicle_hud: ChronicleHud  # UX-6 (§5.2): the Chronicle's Read side: medallions, the column, pins; the ReportHost's presenter
var plan_hud: PlanHud  # UX-5 (§5.3): the Chronicle's Plan side: your orders as sentences, the checks, the seal's review
var lenses_button: Button  # a placeholder for UX-7: the lenses
var results_button: Button  # only once the game is over: it takes the seal's place
var ruler_button: Button  # M2-6: opens the ruler panel; only in a game with rulers
var research_hud: ResearchHud  # M4-4: the research chip, the research panel and the lock-in preview
var herald_hud: HeraldHud  # 12-22: the announcement panels (a path sworn, a capital taken, a ruler slain), after the turn has played
var guide_hud: GuideHud  # 12-23: the guide of a guided first game (data/first_game.gd); idle in every other
var first_game_guide: FirstGameGuide  # MVP-1 (#141): the card with the first turn's three steps (turn 1 of a first game)
var report_overlay: Control
var report_panel: TurnReportPanel
var battle_viewer: BattleReportViewer
var battle_host: BattleHost  # M3-5: every battle playback
var codex: CodexPanel
var victory_screen: VictoryScreen
var last_battle_button: Button  # 12-23: on the results screen, hidden when the last turn had no battle that can be watched
var error_overlay: Control
var error_title: Label
var error_label: Label
var quit_overlay: Control
var empty_turn_overlay: Control  # players, round 2: "End turn with no orders?" (ask_empty_turn)
var empty_turn_never: CheckBox
var opponent_box: HBoxContainer  # the opponent plaque (top right): each rival with its banner, name and tag (#35)
var report_host := ReportHost.new()  # UX-1: the report lifecycle seam; this screen's modal report is its default presenter
var help_overlay: Control  # the ? panel: every key and mouse binding
var menu_overlay: Control  # Menu: Resume, Save game, Load game, Settings, Quit to title
var menu_text: Label
var menu_save_button: Button
var save_overlay: Control  # the save dialog
var save_name_edit: LineEdit
var save_note: Label
var save_error: Label
var load_screen: LoadScreen
var settings_panel: SettingsPanel
var quit_text: Label
var notice_panel: PanelContainer  # "Game saved", "Game loaded": in the map, over the Table and under its panels (#290)
var notice_title: Label
var notice_label: Label
var notice_ok: Button
var notice_watch: Button  # newcomer round 2: "Watch it" on the first battle you fought (offer_first_watch)
var notice_links: RichTextLabel  # newcomer round 6: the Candlewake's first-turn card, one line a term, each linked to its codex page
var _notice_battle := {}
var _report_seen := 0  # the last turn report shown to the only human, so each one opens once
var _snapshot := {}  # SaveGame.computer_snapshot from the start of the turn being played
var _turn_start_turns := -1  # session.turns_played() when the current turn started (and was autosaved)
var _last_autosave_turn := 0  # the turn the last autosave was made at the start of (0: none)
var _audio_turn := 0  # the turn turn_start last sounded for
var _battle_audio := false  # the battle report viewer's music is on
var _ending_held := false  # newcomer round 2: the last turn of a finished game still plays out; the ending waits (_show_game_over)
var _bound := false
var _opponents_key := ""  # the viewer and turn the opponent plaque was built for
var _turn_from := -1  # M3a.1: current_turn when the turn being resolved started (M5-2: its state is view_before)
var _played_for := {}  # M3a.1: faction id -> the report turn already played out on the board for them
var _replay := {}  # M3a.2: {"turn"}: the last resolved turn, played for every seat and by "Watch this turn again"
## M5-2: one entry per handoff, {"seat", "faction", "covered", "frame_cleared"}: the next seat's screen was rebuilt, and
## the board's kept frame cleared, while the cover was still up (§2.9).
var handoff_log: Array = []
## M5-2: every "what you didn't see" of the game so far ([{"turn", "faction", "text"}]), for the victory screen; from
## turn _fog_missed_from on (a loaded game replays the earlier turns when the game ends).
var fog_missed: Array = []
var _fog_missed_from := 1
var _fog_missed_turns := {}
var _turn_notice := false  # newcomer round 3: the notice is the turn start's (turn_notice_up)
var _notice_shown_at := 0  # newcomer round 5: when the notice came up (Time.get_ticks_usec), for Esc's newest-first
var _fog_hint_up := false  # M5-2: the notice shows the first fog turn's hint (its button says Got it)
var notice_links_tip := ""
var _primer_up := false  # newcomer round 6: the notice shows the Candlewake's first-turn card (WickPrimer; its button says Got it)
var _foe_up := {}  # newcomer round 7: the first-contact card the notice shows ({"viewer", "seen"}; FoePrimer), {} when it shows another
var _foe_pending := {}  # newcomer round 7: the first-contact card waiting for the notice up to close ({"viewer", "seen"})
var _foe_shown := {}  # "<faction id>|<session>" -> true: the first-contact card came, once a game for each person
var _rulers_lost_noticed := {}  # "<faction id>|<report turn>|<session>" -> true
var _auto_watched := {}  # M3-5: faction id -> the report turn whose battles auto-watch already played for them
var chronicle := SiegeChronicle.new()  # M3c S-3: the first-siege sentences and the victory screen's siege numbers


func _ready() -> void:
	_bind()
	if session == null:
		start_game(default_config())
	_apply_board_setting()
	FactionSkin.set_source(self)  # 12-22: the interface wears the look of the faction at the controls (skin_faction)


func _exit_tree() -> void:
	FactionSkin.clear_source(self)
	WaxWords.show_for(false)  # 12-31


## 12-22 faction looks: whose look the interface wears now. The faction of the person at the controls (viewer()); the one person's
## own once their game against the computer is over; "" behind the handoff cover, in watch mode and once a game for several people
## is over. It follows viewer(), so it says nothing the handoff cover hasn't: whose turn it is.
func skin_faction() -> String:
	if session == null or session.phase() == GameSession.Phase.INVALID:
		return ""
	var v := viewer()
	if session.players().has(v):
		return v
	if session.human_seats() == 1 and not is_watching():  # nobody in particular is looking: the one person's game keeps their look
		for fid in session.players():
			if not session.is_computer(String(fid)):
				return String(fid)
	return ""


## The Crown and the Clans (FactionData.LEGACY_PAIR: a game seats two, CW-0) and a random seed: the basic game, with no
## system. It is what a game screen shown with no game starts (the editor's Run Current Scene, tests); a player's defaults
## live in the new game screen and Quick start.
static func default_config() -> Dictionary:
	return {"players": FactionData.LEGACY_PAIR.duplicate(), "seed": randi()}


## Starts a new hotseat game. See the class comment for `game_config`.
func start_game(game_config: Dictionary = {}) -> void:
	_bind()
	config = default_config()
	config.merge(game_config, true)
	config.players = Array(config.players).duplicate()
	config.seed = int(config.seed)
	var ai := {}
	var ai_errors := []
	if config.get("ai") is Dictionary:
		for fid in config.ai:
			ai[String(fid)] = String(config.ai[fid])
	elif config.get("ai") != null:
		ai_errors.append("The computer seats must be listed as faction and level, like Thornmane Clans: Normal.")
	if ai.is_empty():
		config.erase("ai")  # a hotseat game's config stays {"players", "seed"}
	else:
		config.ai = ai
	var temperaments := {}  # #184: each computer seat's style (NewGameScreen rolls it from the seed); none: every one Steady
	if config.get("temperaments") is Dictionary:
		for fid in config.temperaments:
			temperaments[String(fid)] = String(config.temperaments[fid])
	elif config.get("temperaments") != null:
		ai_errors.append("The computer's styles must be listed as faction and style, like Thornmane Clans: Aggressive.")
	_reset_screens()
	_start_audio()
	loaded_header = {}
	_turn_from = -1
	_played_for = {}
	fog_missed = []
	_fog_missed_from = 1
	_fog_missed_turns = {}
	_auto_watched = {}
	chronicle = SiegeChronicle.new()
	# The state's seed and the game seed are the same, so GameSession's turn seeds match TurnResolver's.
	var state_errors := []  # CW-0: why GameState.create could not seat these players with these systems, if it couldn't
	session = GameSession.new(starting_state(config, state_errors), config.players, config.seed, AutoBattleResolver.new(), ai,
		temperaments)
	computer = AISeat.new(session, config.seed)
	map.session = session
	_build_opponent_tag()
	if session.phase() == GameSession.Phase.INVALID or not ai_errors.is_empty():
		_show_setup_errors(ai_errors + state_errors + session.setup_errors())
		return
	_turn_start_turns = -1
	_check_turn_start()  # the turn-1 autosave, before a computer in seat 1 plans
	guide_hud.begin()
	_advance()
	guide_hud.welcome()


## Plays on from `save` (SaveGame): the record is replayed into a new session at the start of the
## saved turn, and each computer seat gets its dice back, so the game goes on exactly as it would have.
## A game with two people opens on the handoff cover; otherwise the player at the controls gets the
## last turn's report and a notice that orders given during the turn were not saved. Returns "" or why
## the save can't be loaded, in plain words (the running game, if any, is then left as it was).
func load_game(save: Dictionary) -> String:
	_bind()
	var restored := SaveGame.restore(save, AutoBattleResolver.new())
	if not restored.errors.is_empty():
		return SaveGame.error_text(restored.errors)
	_reset_screens()
	_turn_from = -1
	_played_for = {}
	_start_audio()
	config = restored.config
	loaded_header = restored.header
	session = restored.session
	computer = restored.computer
	chronicle = SiegeChronicle.rebuild(session.record(), AutoBattleResolver.new())  # M3c S-3: empty without sieges
	map.session = session
	_build_opponent_tag()
	# M3-5: a loaded game doesn't auto-watch the battles of the turn it was saved after.
	_auto_watched = {}
	for fid in session.players():
		_auto_watched[String(fid)] = _report_turn()
	fog_missed = []
	_fog_missed_from = session.turns_played() + 1
	_fog_missed_turns = {}
	# The save is the start of this turn: it counts as this turn's autosave.
	_turn_start_turns = session.turns_played()
	_snapshot = SaveGame.computer_snapshot(computer, session)
	_last_autosave_turn = session.turn_number()
	var saved_name := String(loaded_header.get("name", "your save"))
	# First, so the turn's own notices (a danger, a lost province) are added to it rather than wiped by it.
	show_notice("Game loaded", "\"%s\": the start of turn %d. %s" % [saved_name, session.turn_number(), SaveGame.ORDERS_NOTE])
	guide_hud.begin(true)
	_advance()
	return ""


## Saves the game as it stood at the start of this turn, under `save_name` ("" gives "Saved <date and
## time>"). Returns "" or why it could not be saved.
func save_game(save_name: String = "") -> String:
	var why := _cannot_save()
	if not why.is_empty():
		return why
	var result := _store().write(SaveGame.make(session, _snapshot, SaveGame.MANUAL, save_name, _now()))
	return String(result.error)


## The start-of-turn autosave. Returns "" or why it could not be saved.
func autosave() -> String:
	var why := _cannot_save()
	if not why.is_empty():
		return why
	var result := _store().write(SaveGame.make(session, _snapshot, SaveGame.AUTO, "", _now()))
	if String(result.error).is_empty():
		_last_autosave_turn = session.turn_number()
	return String(result.error)


## "" when the game can be saved now, otherwise why not.
func _cannot_save() -> String:
	if session == null or session.phase() == GameSession.Phase.INVALID:
		return "There is no game to save."
	if session.is_over() and _ending_held:  # it told the ending before the capital fell on screen (players, round 5, Candlewake t25)
		return "The turn is still playing out. Save when it is done."
	if session.is_over():
		return "The game is over, so there is nothing left to save."
	return ""


func _store() -> SaveStore:
	if save_store == null:
		save_store = SaveStore.new()
	return save_store


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


## A new turn has started when the session has resolved more turns than when the last one started:
## take the computer's snapshot for saves (no computer seat has planned the new turn yet) and autosave.
func _check_turn_start() -> void:
	if session == null or session.turns_played() == _turn_start_turns:
		return
	_turn_start_turns = session.turns_played()
	_snapshot = SaveGame.computer_snapshot(computer, session)
	_sync_chronicle()
	if _turn_start_turns > 0:
		report_host.notify_resolved(_turn_start_turns)  # UX-1: the report seam hears that a turn resolved
	if autosave_enabled and not session.is_over():
		var why := autosave()
		if not why.is_empty():
			show_notice("Autosave failed", why)


## M3c S-3: the chronicle counts the turn that just resolved (each turn once). An observer path (the victory screen's
## numbers): it reads the whole report; what a player is taught comes from their own report (TurnReportPanel).
## M5-2: in a fog game it also keeps each player's "what you didn't see" of the turn, for the victory screen.
func _sync_chronicle() -> void:
	if session != null and session.turn_report().turn > 0:
		var report := session.turn_report()
		chronicle.add_turn(int(report.turn), report.events)
		if session.state().fog and not _fog_missed_turns.has(int(report.turn)) and int(report.turn) >= _fog_missed_from:
			_fog_missed_turns[int(report.turn)] = true
			fog_missed.append_array(FogView.missed_of_turn(session))


## A game starts or loads: the map theme and the map bed (crossfading from whatever played before).
func _start_audio() -> void:
	_audio_turn = 0
	GameAudio.set_people(skin_faction())
	GameAudio.music("music_map")
	GameAudio.ambiance("amb_map")


## turn_start, once per turn for the player at the controls (the handoff cover sounds it in a hotseat
## game). True when it sounded.
func _cue_turn_start() -> bool:
	GameAudio.set_people(skin_faction())  # in a hotseat game the music goes with the seat
	if session.turn_number() == _audio_turn:
		return false
	_audio_turn = session.turn_number()
	GameAudio.sfx("turn_start", TURN_START_DELAY)
	return true


## The headline cues of the report that just opened (GameAudio.report_cues), from `delay_s`: the viewer's own report.
## M5-2: none in a hotseat fog game, where the other player is in the room (§2.9).
func _cue_report(delay_s: float) -> void:
	if _hotseat_fog():
		return
	GameAudio.report(_report().get("events", []), delay_s)


## The starting state for `game_config`: the M1 game, or with rulers when the config asks for them
## ("rulers": true, or "builds") or the game was launched with `-- --rulers`; with paths (M4-1) when it has
## "paths": true or the game was launched with `-- --paths`; with forts and sieges (M3c) when it has "sieges": true or
## the game was launched with `-- --sieges`; with magic (M5-5, paths and rulers included) when it has "magic": true or
## the game was launched with `-- --magic`; and with fog of war (M5-1) on top of any of these when it has "fog": true
## or the game was launched with `-- --fog`; and with Free Holds garrisons (IND-1) when it has "independents": true or the
## game was launched with `-- --independents`. Factions without a build get their balanced preset. Null when a build is
## illegal (the session then explains).
## CW-0 (#251, design/CANDLEWAKE.md §1.1): the game seats the config's players (seated_players) through GameState.create,
## which builds the Crown and the Clans with the frozen legacy constructors exactly as this did before, and any other pair
## through its generic path. A config whose players can't be seated together gets the Crown and the Clans, as every game did
## before, and GameSession says what is wrong with the list in its own words. When GameState.create refuses (a faction that
## can't play a system yet), the reasons go to `errors`.
static func starting_state(game_config: Dictionary, errors = []) -> GameState:
	var args := OS.get_cmdline_user_args()
	var flags := {}
	for key in ["rulers", "paths", "sieges", "magic", "fog", "independents", "land_win", "officers", "casters", "led_march", "leaders"]:  # 12-31: "leaders", named leaders; 12-22: "officers", hired commanders; 12-30: "led_march", units march only when led
		flags[key] = (true if game_config.get(key, false) else false) or args.has("--" + key)
	flags["defense"] = (true if game_config.get("defense", false) else false) or args.has("--defense")  # 12-22: province defense (the new game screen ticks it)
	flags["defense_strong"] = (true if game_config.get("defense_strong", false) else false) or args.has("--defense_strong")  # stronger levies, off
	flags["defense_delay"] = (true if game_config.get("defense_delay", false) else false) or args.has("--defense_delay")  # design B, off
	flags["harvest"] = str(game_config.get("harvest", ""))  # 12-22: a harvest design (DeadData), or `-- --harvest=<id>`; "" as the game ships
	flags["healing"] = str(game_config.get("healing", ""))  # 12-23: resting and mending (MendData); the new game screen asks for it, `-- --healing=off` turns it off
	flags["livelihoods"] = str(game_config.get("livelihoods", ""))  # 12-30: LivelihoodRules, or `-- --livelihoods=on`
	flags["upkeep"] = str(game_config.get("upkeep", ""))  # 12-23: UpkeepRules, or `-- --upkeep=<rule>`, `-- --upkeep=off`
	flags["deep_research"] = (true if game_config.get("deep_research", false) else false) or args.has("--deep-research")  # 12-22: Research: Deep
	flags["oath_track"] = (true if game_config.get("oath_track", false) else false) or args.has("--oath-track")  # 12-23: Research: Two tracks
	flags["pace"] = str(game_config.get("pace", ""))  # 12-22: the pace (PaceData), or `-- --pace=<id>`; "" is Quick, as before paces
	flags["ending"] = str(game_config.get("ending", ""))  # 12-23: how it ends (RiteData), or `-- --ending=ascension`
	flags["neutrals"] = str(game_config.get("neutrals", ""))  # 12-22: the set of neutral holders (NeutralData), or `-- --neutrals=<id>`
	for arg in args:
		if arg.begins_with("--livelihoods="):
			flags["livelihoods"] = arg.trim_prefix("--livelihoods=")
		if arg.begins_with("--upkeep="):
			flags["upkeep"] = arg.trim_prefix("--upkeep=")
		if arg.begins_with("--healing="):
			flags["healing"] = arg.trim_prefix("--healing=")
		if arg.begins_with("--harvest="):
			flags["harvest"] = arg.trim_prefix("--harvest=")
		if arg.begins_with("--ending="):
			flags["ending"] = arg.trim_prefix("--ending=")
		if arg.begins_with("--pace="):
			flags["pace"] = arg.trim_prefix("--pace=")
		if arg.begins_with("--neutrals="):
			flags["neutrals"] = arg.trim_prefix("--neutrals=")
	if game_config.has("builds"):
		flags.rulers = true  # builds, even none, ask for rulers, as they always have
	var builds = game_config.get("builds", {})
	var state := GameState.create(int(game_config.get("seed", 0)), seated_players(game_config), flags,
		builds if builds is Dictionary else {}, errors, map_of(game_config))
	var guided := FirstGameSetup.scenario_of_config(game_config)  # 12-23: a guided first game sets its own small board
	if state != null and not guided.is_empty() and not FirstGameSetup.prepare(state, guided, errors):
		return null
	return state


## Maps: the map `game_config` names ("map": a MapRegistry id), "" for the default (a config without the key, as every config before
## maps). A name that isn't a map is passed on, so GameState.create refuses it in its own words.
static func map_of(game_config: Dictionary) -> String:
	var m = game_config.get("map", "")
	return String(m) if m is String or m is StringName else ""


## The players `game_config` seats (CW-0): its "players" when they can be seated together (GameState.seating_problems: two
## different factions this game has), otherwise the Crown and the Clans (FactionData.LEGACY_PAIR).
static func seated_players(game_config: Dictionary) -> Array:
	var players = game_config.get("players")
	if players is Array and players.all(func(fid): return fid is String or fid is StringName) \
			and GameState.seating_problems(players, {}, {}, map_of(game_config)).is_empty():
		return players.map(func(fid): return String(fid))
	return FactionData.LEGACY_PAIR.duplicate()


## UX-5: the End turn seal. With review before sealing on, it opens the Plan first (PlanHud.seal). Returns "" or why it could not.
func seal() -> String:
	return plan_hud.seal() if plan_hud != null else end_turn()


## Ends the current player's turn. Returns "" or the session's reason it could not.
func end_turn() -> String:
	if session == null:
		return "No game is running."
	if is_watching():
		return next_turn()
	_turn_from = session.turn_number() - 1  # M3a.1: the board plays the turn from its start if this End turn resolves it
	var why := session.end_turn()
	if not why.is_empty():
		map.set_hint(why)
		return why
	GameAudio.sfx("end_turn")
	_note_turn_ended()
	_check_turn_start()  # the last seat's End turn resolved the turn: autosave before a computer plans
	_close_overlays()
	notice_panel.visible = false
	_advance()
	return ""


## Watch mode (no human seat): every computer seat gives its orders and the turn resolves, then the
## turn report opens. Returns "" or why it could not.
func next_turn() -> String:
	if not is_watching():
		return "Next turn is only for games where the computer plays every seat."
	_close_overlays()
	_turn_from = session.turn_number() - 1
	GameAudio.sfx("end_turn")
	computer.play(session)
	_check_turn_start()
	if session.is_over():
		_show_game_over()
		return ""
	_show_watch()
	_open_report_when_played(TURN_START_DELAY)
	return ""


## True while nobody but the computer plays (watch mode) and the game is running.
func is_watching() -> bool:
	return session != null and session.human_seats() == 0 and session.is_computer_turn()


## Shows the last resolved turn's report on top. Does nothing before the first turn is resolved. UX-1: through the ReportHost,
## whose presenter is this screen's modal report until UX-6's Chronicle registers (the Turn report button, the victory screen's
## Final turn report and every call site come here).
func open_turn_report() -> void:
	_bind()
	report_host.open()


## The ReportHost's presenter (the modal report): opens the last resolved turn's report. True when it opened.
func open_report() -> bool:
	_bind()
	if session == null or _report_turn() == 0:
		return false
	# The computer's notes are those of the turn the report shows, which has resolved (AISeat.report_notes).
	_sync_chronicle()
	report_panel.chronicle = chronicle  # M3c S-3: the first-siege sentences
	report_panel.hold_ending = _ending_held  # the battle of the turn: the ending waits for the last turn's playback
	report_panel.show_report(session, _computer_notes(), viewer())  # M5-2: the viewer's report
	_keep_replay()
	report_panel.set_watch_again(can_watch_again())
	_report_seen = maxi(_report_seen, _report_turn())
	_raise(report_overlay)
	report_host.notify_opened(_report_turn())
	return true


func close_report() -> void:
	_hide_report_overlay()


func is_report_open() -> bool:
	return report_overlay != null and report_overlay.visible


## The ReportHost's "the report is ready", for a presenter that is this screen: the modal opens at once, sounds its headline cues and starts
## the battles the person fought when Settings ask. The Chronicle (UX-6) is the presenter in a game with someone playing, and decides for
## itself what ready means (a medallion, an auto-open for a battle); it calls this for watch mode and for the "full report" setting.
func on_report_ready(_turn: int, context: Dictionary) -> void:
	open_report()
	report_ready_effects(context)


## What a ready report does besides showing itself: the turn counts as seen, its headline cues sound, and the player's battles start when
## Settings ask (auto_watch). The Chronicle calls this when it presents the report instead of the modal.
func report_ready_effects(context: Dictionary) -> void:
	_report_seen = maxi(_report_seen, _report_turn())
	_cue_report(float(context.get("cue_delay", 0.2)))
	auto_watch()


## Hides the modal report (and tells the report host it closed, once).
func _hide_report_overlay() -> void:
	if report_overlay != null and report_overlay.visible:
		report_overlay.visible = false
		report_host.notify_closed(_report_turn())


## The computer's notes for the report (AISeat.report_notes). M5-2: under fog they name its hidden armies and plans, so
## while a person is looking (the game isn't over) each computer seat shows only why they are hidden (§2.9).
func _computer_notes() -> Array:
	if computer == null:
		return []
	if map.state == null or not map.state.fog or session.is_over() or session.human_seats() == 0:
		return computer.report_notes(session)  # no fog, or nobody but the computer plays, or the fog has lifted
	var out := []
	var players := session.players()
	for fid in session.computer_seats():
		var f := map.state.find_faction(String(fid))
		out.append({"faction": fid, "faction_name": f.faction_name if f else "The computer", "seat": players.find(fid),
			"level": session.computer_level(String(fid)), "temperament": session.computer_temperament(String(fid)),
			"notes": [FogView.NOTES_HIDDEN], "hidden": true})
	return out


# --- whose eyes (M5-2, fog of war) ---------------------------------------------------------------------

## Whose eyes the screen shows (§2.1): the person at the controls (the seat giving orders in a hotseat game, the only
## person in a game against the computer), FogRules.OBSERVER when nobody in particular is looking (watch mode, and once
## the game is over: the fog lifts), and "" behind the handoff cover. The one place the screen picks the observer.
func viewer() -> String:
	if session == null or session.phase() == GameSession.Phase.INVALID:
		return ""
	if session.is_over() or session.human_seats() == 0:
		return FogRules.OBSERVER
	if session.human_seats() == 1:
		for fid in session.players():
			if not session.is_computer(String(fid)) and not session.is_out(String(fid)):  # three seats: the person still in
				return String(fid)
	if session.phase() == GameSession.Phase.ORDERS and not session.is_computer(session.current_player()):
		return session.current_player()
	return ""


## The last resolved turn's report as viewer() reads it (GameSession.turn_report_for).
func _report() -> Dictionary:
	return session.turn_report_for(viewer()) if session != null else {}


## The last resolved turn (0 before the first): the report's turn, which is public.
func _report_turn() -> int:
	return int(_report().get("turn", 0))


## Shows the game on the map as `faction_id` sees it ("" for nobody in particular: viewer()'s eyes, the observer in watch
## mode and at game over): its view, with what it remembers and knows and its view at the start of the last turn.
func _set_map_for(faction_id: String) -> void:
	var eyes := faction_id if not faction_id.is_empty() else viewer()
	var st := session.state_for(eyes)
	RulesCodex.shown_factions = session.players()  # CW gaps: tooltips name this game's capitals (the Long Vigil)
	if st != null:
		RulesCodex.shown_officers = st.officers  # 12-22: the Codex quotes the tuned commander prices in such a game
		RulesCodex.shown_led_march = st.led_march  # 12-30: and says that units march only when led
		RulesCodex.shown_harvest = st.harvest  # 12-22: the harvest design's own words, "" as the game ships
		WaxWords.show_for(WaxRules.is_waxen(st, eyes), get_tree().root if is_inside_tree() else null)  # 12-31: a player who lives by wax reads "wax"
		PaceData.shown = st.pace  # 12-22: the Codex quotes this game's research costs and recruit limits
		RulesCodex.shown_upkeep = st.upkeep  # 12-23
		RulesCodex.shown_livelihoods = st.livelihoods  # 12-30
		LeaderRules.show_for(st)  # 12-31
		_use_map(st.map_id)
	var fog := st != null and st.is_view
	map.set_fog(session.memory(eyes) if fog else {}, session.intel(eyes) if fog else {}, session.view_before(eyes) if fog else null)
	map.dead_news = DeadRules.news(_report().get("events", [])) if st != null and DeadRules.on(st) else {}  # 12-22
	map.set_state(st, faction_id)


## A hotseat game with fog (§2.9): the playback and the report make no sound but the ambient bed.
func _hotseat_fog() -> bool:
	return session != null and session.human_seats() > 1 and map.state != null and map.state.fog


func close_turn_report() -> void:
	_bind()
	report_host.close()


## Opens the codex on top of everything open, at `key` when given. Closing it shows what was under it.
func open_codex(key: String = "") -> void:
	_bind()
	_raise(codex)
	if map.state != null:
		codex.set_factions(map.state.factions.map(func(f): return f.id))  # #285: this game's factions' own entries (a view lists them all)
	codex.open(key)


## The Ruler button (M2-6): the map's ruler panel, your ruler and the enemy's, with the sacrifice dialog.
func open_ruler_panel() -> void:
	_bind()
	map.open_ruler_panel()


## The battle of the game's last turn (BattleOfTheTurn), {} when there was none or it can't be watched.
func _last_battle() -> Dictionary:
	if session == null or not session.is_over():
		return {}
	var e: Dictionary = BattleOfTheTurn.pick(_report().get("events", []), viewer(), map.state).get("event", {})
	return e if not e.is_empty() and BattleHost.watch_problem(e, true).is_empty() else {}


## The victory screen again (the Results button after "View the map").
func show_results() -> void:
	_bind()
	_sync_chronicle()
	victory_screen.siege_stats = chronicle.stats()  # M3c S-3: forts built, sieges won, storms
	victory_screen.fog_lift = _fog_lift_data()  # M5-2: the fog lifts
	last_battle_button.visible = not _last_battle().is_empty()
	if session != null and victory_screen.show_for(session):
		_raise(victory_screen)


# --- the turn cycle -------------------------------------------------------------------------------

## After a seat ends its turn, and at the start: the computer plays every computer seat that is due
## (not in watch mode, where Next turn does), then the screen shows whoever acts next. With one human,
## each newly resolved turn's report opens as their turn starts; there is no handoff to wait behind.
func _advance() -> void:
	if session.human_seats() > 0:
		computer.play(session)
		_check_turn_start()  # a computer in the last seat resolved the turn
		# 12-23 (the play branch): the computer stops when a turn resolves, so that the turn start is saved before any computer plans
		# the next one. With a computer in the last seat and another in the first (a person in the middle seat of a game of three),
		# the first seat is due again: it plays now. Before, the screen fell into "Watching" and the person's next End turn ended that
		# computer's turn for it, with no orders.
		if session.phase() == GameSession.Phase.ORDERS and session.is_computer_turn():
			computer.play(session)
			_check_turn_start()
	match session.phase():
		GameSession.Phase.HANDOFF:
			_show_handoff()
		GameSession.Phase.ORDERS:
			if session.is_computer_turn():
				_show_watch()
				return
			_show_current_player()
			_announce_when_played()
			var new_turn := _cue_turn_start()
			if session.human_seats() == 1 and _report_turn() > _report_seen:
				_open_report_when_played(REPORT_CUE_DELAY if new_turn else 0.2)
		GameSession.Phase.GAME_OVER:
			_show_game_over()

## The current player's ORDERS phase: their map (their view, in a fog game), their orders, their capital selected for
## recruiting. `play`: the last turn plays out on the board (false while the handoff cover is still up).
func _show_current_player(play: bool = true) -> void:
	var fid := session.current_player()
	map.visible = true
	map.selected_army_id = ""
	map.selected_province_id = ""
	_set_map_for(fid)
	if play:
		_play_on_board(fid)
	var f := map.state.find_faction(fid)
	var capital: Province = map.state.find_province(f.capital) if f else null
	if capital and capital.owner == fid and not guide_hud.guided():  # 12-23: a guided first game opens on the map alone, one thing at a time
		if play and map.board != null and map.board.is_playing():
			# newcomer round 5: the capital's card, up during the playback, read "Walls 0 of 9, breached" while the board still stood the
			# turn's start; like the notices, it comes when the playback ends (unless the player picked something meanwhile)
			var cap_id := capital.id
			var t := session.turn_number()
			map.board.playback_finished.connect(func():
				if session != null and session.current_player() == fid and session.turn_number() == t and map.selected_province_id.is_empty() \
						and map.selected_army_id.is_empty():
					map.select_province(cap_id, false), CONNECT_ONE_SHOT)
		else:
			map.select_province(capital.id, false)  # newcomer round 1: selected for recruiting, the camera left where the player put it
	_fog_hint()
	show_wick_primer()
	_update_hud()


## The turn start's notices: a province lost, a danger, research going on by itself, a transformation, the first battle's Watch.
func announce_turn_start() -> void:
	if herald_hud != null:
		herald_hud.begin()  # 12-22: the noteworthy news comes as a centred panel (announce(), last); its own notices stay down
	announce_rite()  # 12-23: an Ascension begun, or in its last turn
	announce_land()  # the land win: a rival that wins when this turn ends, or you do
	announce_rivals_out()  # three seats: first, it changes the game more than anything else this turn
	announce_capital_siege()  # newcomer round 6: a siege of your capital, or its breach, is the loudest news of a turn
	announce_losses()
	announce_ruler_lost()  # newcomer round 7: a ruler lost in battle, said the turn it happens
	announce_dangers()
	announce_threats()  # newcomer round 16: an army two or three turns from the capital, before it is at the gates
	announce_auto_research()
	announce_transformation()
	offer_first_watch()  # last: its Watch button joins whatever notice is up
	announce_first_contact()  # newcomer round 7: a card of its own, after whatever notice is up
	GuideHints.tell(self)  # 12-23: a first-time hint, only when nothing else is up
	if herald_hud != null:
		herald_hud.announce()


## 12-22: an announcement panel tells news of this event type this turn (HeraldHud.covers), so its turn-start notice stays down.
func _heralded(type: String) -> bool:
	return herald_hud != null and herald_hud.covers(type)


## Newcomer round 5 (start of turn: the notice, the Chronicle and the playback, 3-4 dismissals; "Province lost" up while the playback was
## still on Movement): the turn start's notices wait for the board's playback, like the report and the Chronicle do, so the playback
## gives nothing away and plays under nothing but its bar; then one Esc or Space clears the notice and a Chronicle the turn opened.
func _announce_when_played() -> void:
	if map.board != null and map.board.is_playing():
		var seat := session.current_player()
		var t := session.turn_number()
		map.board.playback_finished.connect(func():
			if session != null and session.phase() == GameSession.Phase.ORDERS and session.current_player() == seat and session.turn_number() == t:
				announce_turn_start(), CONNECT_ONE_SHOT)
		return
	announce_turn_start()


## Newcomer round 1 (Stonegate on turn 20 and Bloodfen on turn 29 were lost and noticed only from the map's colour, the Chronicle being
## dismissed every turn): when the turn that just resolved took provinces from the person at the controls, a notice says so and stays
## until they press OK or end the turn, once per seat and turn. Returns the notice's text, or "" when nothing was lost.
var _losses_noticed := {}  # "<faction id>|<report turn>|<session>" -> true


func announce_losses() -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var report := session.turn_report_for(fid)
	var key := "%s|%d|%d" % [fid, int(report.get("turn", 0)), session.get_instance_id()]  # a loaded game is a new session
	if int(report.get("turn", 0)) <= 0 or _losses_noticed.has(key):
		return ""
	var lost := ChronicleModel.lost_provinces(report.get("events", []), fid, map.state)
	if lost.is_empty():
		return ""
	_losses_noticed[key] = true
	var lines := PackedStringArray()
	for l in lost:
		lines.append(String(l.text))
	var text := "%s Its income and recruits are theirs now; the turn report and the Chronicle say how." % " ".join(lines) if lost.size() == 1 \
		else "%s Their income and recruits are theirs now; the turn report and the Chronicle say how." % " ".join(lines)
	var title := "Province lost" if lost.size() == 1 else "%d provinces lost" % lost.size()
	if turn_notice_up():
		_add_notice(title, text)  # newcomer round 20: it wiped the notice before it, a rival one turn from winning by land
	else:
		show_notice(title, text)
	_mark_turn_notice()
	var own := session.state_for(fid).find_faction(fid)
	if own != null and lost.any(func(l): return String(l.province) == own.capital):
		sound_war_horn()  # the war horn: your capital fell
	return text


## Newcomer round 6 (t38: the siege of the capital was noticed only on its second turn): at the start of the turn on which a siege of the
## capital of the person at the controls begins, and again on the turn its walls are found down, a notice that waits for OK says who
## besieges it, with how many, and what can be done, with the odds (FortView: the fort panel's own): holding a storm and a sally while
## the walls stand, holding through the breach once they are down. Titled as the Danger notices are ("Danger at Crownkeep: walls down"),
## and it takes the capital's danger line's place that turn. Once per siege and stage (a new siege announces again). Read from the
## person's own view (fog-safe). Returns the notice's text, or "".
var _capital_sieges_noticed := {}  # "<faction id>|<province>|<siege since>|<besieged or breached>|<session>" -> true
var _capital_siege_now := ""  # the capital this turn's siege notice named ("" for none): its danger notice would only repeat it


func announce_capital_siege() -> String:
	_capital_siege_now = ""
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var seen := session.state_for(fid)
	var n := capital_siege_notice(seen, fid)
	if n.is_empty():
		return ""
	var key := "%s|%s|%d|%s|%d" % [fid, String(n.province), int(n.since), String(n.stage), session.get_instance_id()]
	if _capital_sieges_noticed.has(key):
		return ""
	_capital_sieges_noticed[key] = true
	_capital_siege_now = String(n.province)
	_add_notice(String(n.title), String(n.text))
	sound_war_horn()  # the war horn: a siege of the capital, or its breach (once per siege and stage, as the notice)
	return String(n.text)


## The capital siege notice for `viewer` on its own view `state`: {"title", "text", "province", "since", "stage" ("besieged" or
## "breached")}, or {} while its capital stands unbesieged. Pure: tests read it without a screen.
static func capital_siege_notice(state: GameState, viewer: String) -> Dictionary:
	var f := state.find_faction(viewer) if state != null else null
	var p := state.find_province(f.capital) if f != null else null
	if p == null or p.owner != viewer or not state.sieges or p.fort_level <= 0 or not SiegeRules.siege_stands(state, p.id):
		return {}
	var outside := SiegeRules.besiegers(state, p.id)
	var who := FortView.besieger_name(state, p.id)
	var force := "%s, %s" % [TooltipText.count(outside.size(), "army", "armies"), TooltipText.count(SiegeRules.troops(outside), "fighter")]
	var engines := SiegeRules.engines_of(outside)
	if engines > 0:
		force += " and %s" % SiegeRules.engines_text(SiegeRules.besieging_faction(state, p.id), engines)
	var stake := Forecast.capital_stake_text(state, viewer)
	if p.walls <= 0:
		var hold := FortView.odds_text(FortView.siege_odds("breach", state, viewer, p.id, []))
		var text := "The walls of %s, your capital, are down, with the %s outside (%s). The battle through the breach comes on its own this turn, in the open; your fighters from inside keep +%d cover." % [
			p.name, who, force, FortData.COVER_DEFENSE]
		if not hold.is_empty():
			text += " Your odds of holding: %s." % hold
		text += " Hold and fight it, bring a relief army in, or march out and give it up. %s The fort panel (select %s) has the odds." % [stake, p.name]
		return {"title": "Danger at %s: walls down" % p.name, "text": text, "province": p.id, "since": p.siege_since, "stage": "breached"}
	var fc := FortView.siege_forecast(state, viewer, p.id, [])
	var dmg := SiegeRules.siege_damage_at(state, p.id)
	var turn := state.current_turn + 1
	var end := SiegeRules.breach_turn(p.walls, int(dmg.total), turn)
	# Players, round 1 (Crown, t15): the best warning in the game was one block of about 90 words. A line a fact; the fort panel has the sums.
	var lines := PackedStringArray(["The %s besiege %s, your capital: %s." % [who, p.name, force],
		"Its walls (%d) reach 0 %s, %s." % [p.walls, TurnReportText.reader_end(end, turn), FortView.IF_THEY_STAY]])
	# the ruler's line only where it changes the verdict, or is the only sally there is
	var with_ruler: Dictionary = fc.get("sally_ruler_odds", {})
	var led: bool = bool(with_ruler.get("ok", false)) and String(with_ruler.get("label", "")) != String((fc.get("sally_odds", {}) as Dictionary).get("label", ""))
	for row in [["You, if they storm this turn", fc.get("storm_odds", {})], ["If you sally out without your ruler" if led else "If you sally out", fc.get("sally_odds", {})],
			["If you sally out with your ruler", with_ruler if led else {}]]:
		var odds: Dictionary = row[1]
		if bool(odds.get("ok", false)) and odds.has("label"):
			lines.append("%s: %s." % [row[0], Forecast.odds_tight(odds)])
	lines.append("Hold (nobody comes out: the default), sally, or send relief, from the fort panel (select %s). %s" % [p.name, stake])
	var text := "\n".join(lines)
	return {"title": "Danger at %s: besieged" % p.name, "text": text, "province": p.id, "since": p.siege_since, "stage": "besieged"}


## Newcomer round 7 (t05: the Ever-Regent fell in a battle on turn 5, and "1 ruler lost" on the end screen was the first the player knew):
## on the turn a battle cost the person at the controls their ruler, a notice that waits for OK says where it fell, what happens next (the
## report's own sentence: the successor, where and when) and what it costs until then. Once per seat and turn. Returns its text, or "".
func announce_ruler_lost() -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var report := session.turn_report_for(fid)
	var key := "%s|%d|%d" % [fid, int(report.get("turn", 0)), session.get_instance_id()]
	if int(report.get("turn", 0)) <= 0 or _rulers_lost_noticed.has(key):
		return ""
	var n := ruler_lost_notice(report.get("events", []), session.state_for(fid), fid)
	if n.is_empty() or _heralded("ruler_died"):  # 12-22: an announcement panel says it
		return ""
	_rulers_lost_noticed[key] = true
	_add_notice(String(n.title), String(n.text))
	return String(n.text)


## The ruler-lost notice for `viewer` from its report's `events` on its view `state`: {"title", "text"}, or {} when its ruler didn't fall.
## Pure: tests read it without a screen.
static func ruler_lost_notice(events: Array, state: GameState, viewer: String) -> Dictionary:
	for e in events:
		if String((e as Dictionary).get("type", "")) != "ruler_died" or Array(e.get("factions", [])).is_empty() or String(e.factions.front()) != viewer:
			continue
		var provinces: Array = e.get("provinces", [])
		var places := provinces.map(func(pid): return TurnResolver._province_name(state, String(pid)))
		var where := " and ".join(places) if not places.is_empty() else "in battle"
		var name := RulerRules._cap(String(e.get("numbers", {}).get("name", "your ruler")))
		var text := "%s Until the successor comes you have no ruler ability, no ruler in battle and no sacrifice; your mandates stay. The Ruler panel and the codex's Rulers page say more." % String(
			e.get("text", ""))
		if LeaderRules.on(state):
			text += " Its signature sleeps too."  # 12-31
		return {"title": "Your ruler fell at %s" % where, "text": text, "name": name}
	return {}


## Newcomer round 7 (the Crown against the Candlewake: "fighting them felt like fighting any other faction with odd unit names"): the first
## time the person at the controls sees an army or the land of a rival that keeps a flame (FoePrimer.first_contact, on their own view:
## fog-true), a card of its own in the notice, like the Candlewake's own first-turn card: where they were seen, their flame and how it
## moves, how to beat them, their harbours, the Wake, their rituals and the rising dead, each term a link to its codex page, and the
## "Fighting the Candlewake" page. Once a game for each person; it waits for any notice already up (its OK brings it). Returns its text.
func announce_first_contact() -> String:
	if session == null or guide_hud.guided() or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var key := "%s|%d" % [fid, session.get_instance_id()]
	if not _foe_shown.has(key):
		var seen := FoePrimer.first_contact(session.state_for(fid), session.view_before(fid), fid)
		if seen.is_empty():
			return _show_foe_when_free()
		_foe_shown[key] = true
		_foe_pending = {"viewer": fid, "seen": seen}
	return _show_foe_when_free()


## The first-contact card, when one waits and no other notice is up. Returns its text ("" when it didn't show).
func _show_foe_when_free() -> String:
	if _foe_pending.is_empty() or session == null or session.phase() != GameSession.Phase.ORDERS:
		return ""
	var fid := String(_foe_pending.viewer)
	if session.current_player() != fid or (notice_panel != null and notice_panel.visible):
		return ""
	var card := _foe_pending
	_foe_pending = {}
	var st := session.state_for(fid)
	var seen: Dictionary = card.seen
	show_notice(FoePrimer.title(st, String(seen.faction)), "")
	notice_label.visible = false
	notice_links.text = FoePrimer.bbcode(st, fid, String(seen.faction), seen)
	notice_links.visible = true
	_foe_up = card
	notice_ok.text = "Got it"
	notice_ok.tooltip_text = TooltipText.plain("Got it", "Hide this card. Each word in it opens its codex page; the codex's \"%s\" page has it all." % String(
		RulesCodex.entry(FoePrimer.CODEX).get("title", "")))
	return notice_links.get_parsed_text()


## True while the notice shows the first-contact card.
func foe_card_up() -> bool:
	return not _foe_up.is_empty() and notice_panel != null and notice_panel.visible


## Newcomer round 2 (t19: the capital, 22 units and the ruler behind a 9/9 citadel, fell in one turn to an army the plates showed only as
## "≈20"; t10: the ruler died in a fight the player didn't know it was in): when an enemy army the person can see could take their
## capital, or beat the armies holding it or their ruler's army (ChronicleModel.danger_needs: Forecast.dangers on their own view), a
## notice says so at the start of their turn, with the odds in the one format, once per seat and turn. Returns its text, or "".
var _dangers_noticed := {}  # "<faction id>|<turn>|<session>" -> true


func announce_dangers() -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var key := "%s|%d|%d" % [fid, session.turn_number(), session.get_instance_id()]  # a loaded game is a new session
	if _dangers_noticed.has(key):
		return ""
	_dangers_noticed[key] = true
	var seen := session.state_for(fid)  # the person's own view (fog-safe), whatever the map shows yet
	var needs := ChronicleModel.danger_needs(seen, fid)
	if not _capital_siege_now.is_empty():
		needs = needs.filter(func(n): return String(n.province) != _capital_siege_now)  # newcomer round 6: the siege notice said it, with odds
	if needs.is_empty():
		return ""
	var places := []
	for n in needs:
		var name := seen.find_province(String(n.province)).name
		if not places.has(name):
			places.append(name)
	# The war horn (owner-approved polish, 12-10): the notice's headline is the horn's one line, its biggest threat in what you can see;
	# the horn itself sounds once per threat, and again only when it grows (WarHorn.should_sound).
	var horns := WarHorn.threats(seen, fid)
	if not _capital_siege_now.is_empty():
		horns = horns.filter(func(t): return String(t.province) != _capital_siege_now)
	var horn_key := "%s|%d" % [fid, session.get_instance_id()]
	if not _horns_sounded.has(horn_key):
		_horns_sounded[horn_key] = {}
	if WarHorn.should_sound(horns, _horns_sounded[horn_key]):
		sound_war_horn()
	# The notice keeps to the danger and its odds; what losing the ruler costs stays in the Chronicle's Needs you (a ten-line notice
	# squeezed the province card under it to a sliver).
	var ruler_cost := Forecast.ruler_loss_short(seen, fid)
	var lines := []
	for n in needs:
		# Players, round 1: two dangers in full were a wall of about 120 words over the province card. A line each, the short one the army
		# card says; the numbers, the ranges and the kinds are in the Chronicle's Needs you.
		var t := String(n.get("short", n.text)).replace(" could attack here.", " could attack %s." % seen.find_province(String(n.province)).name)
		if not ruler_cost.is_empty() and String(n.text).ends_with(" " + ruler_cost):
			t += " Your ruler fights there."
		lines.append(t)
	var text := "%s\nMove armies in or out before you end the turn. All the numbers: the Chronicle's Needs you." % "\n".join(lines)
	var title := WarHorn.headline(horns)
	_add_notice(title if not title.is_empty() else "Danger at %s" % RulerRules._and_list(places), text)
	if not title.is_empty():
		_horn_plate()
	return text


## Newcomer round 16 (the capital fell on turn 18 to an army seen for four turns): when enemy armies you can see could be at your capital
## in two or three turns, with enough to take it from what holds it now (ThreatWatch), a notice says so with the turns, the number and
## the odds. Once per rival, and again only when it comes nearer or grows by half; the Chronicle's Needs you keeps it meanwhile.
var _threats_told := {}  # "<faction id>|<session>" -> ThreatWatch.news' memory
var _threats_noticed := {}  # "<faction id>|<turn>|<session>" -> true


func announce_threats() -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var key := "%s|%d|%d" % [fid, session.turn_number(), session.get_instance_id()]
	if _threats_noticed.has(key):
		return ""
	_threats_noticed[key] = true
	var seat := "%s|%d" % [fid, session.get_instance_id()]
	if not _threats_told.has(seat):
		_threats_told[seat] = {}
	var fresh := ThreatWatch.news(ThreatWatch.threats(session.state_for(fid), fid), _threats_told[seat], session.turn_number())
	if fresh.is_empty():
		return ""
	var text := "\n".join(fresh.map(func(t): return String(t.text)))
	_add_notice(String(fresh[0].title), text)
	return text


## The war horn: threat key -> the size it last sounded at, per seat and session (WarHorn.should_sound).
var _horns_sounded := {}  # "<faction id>|<session>" -> {"<province>|<rival>": size}
var _horn_turn := ""  # "<faction id>|<turn>|<session>" the horn last sounded on: once per turn start, however many things call it
var horn_plays := 0  # how many times the horn has sounded in this screen (tests)


## Sounds the war horn, at most once per seat and turn start (a siege and a danger the same turn are one call), and gives the notice's
## headline the horn's hover.
func sound_war_horn() -> void:
	var key := "%s|%d|%d" % [session.current_player(), session.turn_number(), session.get_instance_id()] if session != null else ""
	if key == _horn_turn:
		_horn_plate()
		return
	_horn_turn = key
	horn_plays += 1
	WarHorn.sound()
	_horn_plate()


## The notice's headline explains the horn on hover, and right-click opens its codex page.
func _horn_plate() -> void:
	_bind()
	notice_title.tooltip_text = WarHorn.tooltip()
	notice_title.mouse_filter = Control.MOUSE_FILTER_STOP
	if not notice_title.has_meta(&"horn_linked"):
		notice_title.set_meta(&"horn_linked", true)
		notice_title.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and not notice_title.tooltip_text.is_empty():
				open_codex(WarHorn.CODEX))


## Newcomer round 2 (research went on by itself for ten turns, and the player learned it from the results screen): the first time the
## person's research carried on by itself (GameSession.first_auto_research), the next turn's start says so once, in plain words, with
## how to change it. Returns its text, or "".
var _auto_research_noticed := {}  # "<faction id>|<session>" -> true


func announce_auto_research() -> String:
	if session == null or guide_hud.guided() or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var key := "%s|%d" % [fid, session.get_instance_id()]
	if _auto_research_noticed.has(key):
		return ""
	var first := session.first_auto_research(fid)
	if first.is_empty() or int(first.turn) != int(session.turn_report_for(fid).get("turn", 0)):
		return ""
	_auto_research_noticed[key] = true
	var text := PathView.auto_research_text(String(first.node))
	_add_notice("Research went on by itself", text)
	return text


## Newcomer round 3: after the Oath's transformation the player's Spearmen became Sunspears and the recruit list changed, and only the
## Chronicle (closed: it opens by itself for setbacks and choices) said so. The turn that transformed the person's people names each
## renamed unit, old → new, in the turn-start notice (AscensionRules.transformation_notice), once per seat and turn. Returns its text.
var _transformations_noticed := {}  # "<faction id>|<report turn>|<session>" -> true


func announce_transformation() -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var report := session.turn_report_for(fid)
	var key := "%s|%d|%d" % [fid, int(report.get("turn", 0)), session.get_instance_id()]
	if int(report.get("turn", 0)) <= 0 or _transformations_noticed.has(key):
		return ""
	for e in report.get("events", []):
		var factions: Array = (e as Dictionary).get("factions", [])
		if factions.is_empty() or String(factions[0]) != fid:
			continue
		var n := AscensionRules.transformation_notice(e)
		if n.is_empty() or _heralded("transformed"):  # 12-22: an announcement panel says it
			continue
		_transformations_noticed[key] = true
		_add_notice(String(n.title), String(n.text))
		return String(n.text)
	return ""


## The land win: while a faction holds the two thirds, each turn start says who wins when, and what stops it (LandWin.countdown), once
## per seat and turn, with the war horn when it is a rival. Before that, once each time a faction comes within LandWin.NEAR of the share,
## that it is close, and every turn a rival stays one province short (Forecast.land_alert, on the person's own view). Returns the notice's text, or "".
var _land_noticed := {}
var _land_close := {}  # "<faction id>|<session>" -> the faction last said to be close, until nobody is


func announce_land() -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var c := Forecast.land_alert(session.state_for(fid), fid)
	var key := "%s|%d|%d" % [fid, session.turn_number(), session.get_instance_id()]
	var seat_key := "%s|%d" % [fid, session.get_instance_id()]
	if c.is_empty():
		_land_close.erase(seat_key)
		return ""
	# newcomer round 21: a rival one province short is said every turn it stays so, not only on the way there
	var one_short := not bool(c.mine) and LandWin.land(map.state, String(c.faction)) >= LandWin.need(map.state) - 1
	if _land_noticed.has(key) or (String(c.stage) == "close" and not one_short and String(_land_close.get(seat_key, "")) == String(c.faction)):
		return ""
	_land_noticed[key] = true
	_land_close[seat_key] = String(c.faction)
	if herald_hud == null or not herald_hud.take_land(c):  # 12-22: an announcement panel says it instead, when Settings show them
		_add_notice(String(c.title), String(c.text))
	if String(c.stage) == "count" and not bool(c.mine):
		sound_war_horn()
	return String(c.text)


## Three seats (EliminationRules): a rival that went out last turn, in plain words, once per seat and turn: "A rival is out" (or "You
## put a rival out" when you took the capital), the report's sentence, and who is left. Returns the notice's text ("" for none).
var _outs_noticed := {}  # "<faction id>|<report turn>|<session>" -> true


func announce_rivals_out() -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var report := session.turn_report_for(fid)
	var key := "%s|%d|%d" % [fid, int(report.get("turn", 0)), session.get_instance_id()]
	if int(report.get("turn", 0)) <= 0 or _outs_noticed.has(key):
		return ""
	var lines := []
	var took := false
	for e in report.get("events", []):
		if String((e as Dictionary).get("type", "")) != EliminationRules.EVENT:
			continue
		var factions: Array = e.get("factions", [])
		took = took or (factions.size() > 1 and String(factions[1]) == fid)
		lines.append(String(e.get("text", "")))
	if lines.is_empty() or _heralded("faction_out"):  # 12-22: an announcement panel says it
		return ""
	_outs_noticed[key] = true
	var left := session.standing_players().filter(func(other): return String(other) != fid)
	var names := left.map(func(other): return "the " + TurnResolver._faction_name(map.state, String(other)))
	var tail := "Now it is you against %s: the last one standing wins%s." % [RulerRules._and_list(names),
		", or the first to win by land" if LandWin.in_play(map.state) else (", or the first to ascend" if RiteRules.in_play(map.state) else "")] if not names.is_empty() else ""
	var text := " ".join(lines) + ("\n\n" + tail if not tail.is_empty() else "")
	_add_notice("You put a rival out" if took else "A rival is out", text)
	return text


## Three seats: when no person is left in the game, the computers play on and the screen watches; the notice says why, once.
var _out_watch_noticed := -1  # the session instance the "you are out" notice was shown for


func _announce_out_watch() -> void:
	if session == null or _out_watch_noticed == session.get_instance_id() or session.fallen_order().is_empty():
		return
	var gone := session.players().filter(func(fid): return not session.is_computer(String(fid)) and session.is_out(String(fid)))
	if gone.is_empty():
		return  # a game the computer plays every seat of from the start: plain watch mode
	_out_watch_noticed = session.get_instance_id()
	var lines := []
	for o in session.fallen_order():
		if gone.has(String(o.faction)):
			lines.append(EliminationRules.out_text(session.state_for(String(o.faction)), String(o.faction), String(o.by), 0, 0))
	var wins := "the first of them to ascend wins, or the last one standing" if RiteRules.in_play(map.state) else "the last one standing wins"
	# 12-23, a fresh player: their capital fell and all they saw was a box in the corner. In the middle of the screen, with the battle to see.
	if gone.size() == 1 and herald_hud != null and HeraldSettings.load_from().mode != "off":
		var fall := Herald.knocked_out(session.state_for(String(gone[0])), String(gone[0]), " ".join(lines), wins, _report().get("events", []))
		if map.board != null and map.board.is_playing():  # they see it fall first
			var told := session
			map.board.playback_finished.connect(func():
				if session == told and is_watching():
					herald_hud.present_own([fall]), CONNECT_ONE_SHOT)
		else:
			herald_hud.present_own([fall])
		return
	show_notice("You are out of the game", "%s The others play on without you, and %s: press Next turn to watch the rest, or leave from the Menu." % \
		[" ".join(lines), wins])


## Shows a turn-start notice, or adds to the one already up (a lost province, a danger, research going on by itself can come together).
func _add_notice(title: String, text: String) -> void:
	_bind()
	if _notice_offer == "skip_playback":  # news outranks the offer: it steps down and is made on a turn with nothing to tell (players, round 1:
		GameSettings.reset_hint(SKIP_OFFER_HINT)  # "Skip playbacks? · War horn ..." in one card, and its button gone)
		_skip_streak = SKIP_OFFER_AFTER
		notice_panel.visible = false
		_notice_offer = ""
	if notice_panel.visible and not _fog_hint_up and not _primer_up and not notice_label.text.is_empty():
		var horn := not notice_title.tooltip_text.is_empty()  # the war horn's notice, stacked on: its headline keeps its hover
		show_notice(joined_title(notice_title.text, title), "%s\n\n%s" % [notice_label.text, text])
		if horn:
			_horn_plate()
	else:
		show_notice(title, text)
	_mark_turn_notice()


## Two notices in one: both headlines while they are short, else the first and that there is more. A bad turn's three made a headline of
## six lines over a notice taller than the window (12-24, a fresh player of the first-game lane).
const TITLE_MOST := 90
const TITLE_MORE := " · and more below"


static func joined_title(first: String, next: String) -> String:
	if first.ends_with(TITLE_MORE):
		return first
	var both := "%s · %s" % [first, next]
	return both if both.length() <= TITLE_MOST else first + TITLE_MORE


## The notice now up is the turn start's: its OK says the key that closes it, with a Chronicle that opened by itself.
func _mark_turn_notice() -> void:
	_turn_notice = true
	notice_ok.text = "OK · Esc"
	notice_ok.tooltip_text = TooltipText.plain("OK", "Hide this notice. Esc or Space does the same, and closes the Chronicle too when it opened by itself this turn.")


## M5-2 (§11.1): the first fog turn's one-line hint, until a player presses Got it (remembered in the settings). Only
## on the game's first turn, before any report (the hint is for the first turn only).
const FOG_HINT := "Fog of war is on. You see exactly where you own land or stand; next to that you glimpse armies roughly (two away from forts, commanders, rulers and scouts); beyond, only what you saw last."


func _fog_hint() -> void:
	if not FogView.active(map.state) or _report_turn() > 0 or GameSettings.hint_seen("fog"):
		return
	if first_game_guide != null:
		# MVP-3 (#177): one card at a time. The first-game guide has a fog line that says the same, and when it is up the
		# banner would stack beside it (covering the board hint and the research panel's tabs).
		first_game_guide.sync(session, map.state)
		if first_game_guide.explains_fog():
			return
	show_notice("Fog of war", FOG_HINT)
	_fog_hint_up = true
	notice_ok.text = "Got it"


## Newcomer round 6 (the Candlewake were taught in fragments over 40 turns): on the first turn of a person who plays a faction that keeps
## a flame, the notice is their card (WickPrimer): flame and what it does in a fight, how it rises and falls, guttering, harbours, the
## Wake and Deep Wake, rituals and how to get a caster, a line each, every term a link to its codex page. It waits for Got it (or
## Esc), and is remembered in the settings (WickPrimer.HINT) like the fog hint: once per installation, until Settings' "Show the
## first-game guide again". It waits for the fog hint when that is up. Returns the card's text ("" when it didn't show).
func show_wick_primer() -> String:
	if session == null or guide_hud.guided() or map.state == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	if _report_turn() > 0 or GameSettings.hint_seen(WickPrimer.HINT) or not WickPrimer.applies(map.state, fid):
		return ""
	if _fog_hint_up or (notice_panel != null and notice_panel.visible and _primer_up):
		return ""
	show_notice(WickPrimer.title(map.state, fid), "")
	notice_label.visible = false
	notice_links.text = WickPrimer.bbcode(map.state, fid)
	notice_links.visible = true
	_primer_up = true
	notice_ok.text = "Got it"
	notice_ok.tooltip_text = TooltipText.plain("Got it", "Hide this card for good. Each word in it opens its codex page, and the Codex button in the top bar has them all. Settings' \"Show the first-game guide again\" brings it back.")
	return notice_links.get_parsed_text()


## True while the notice shows the Candlewake's first-turn card.
func wick_primer_up() -> bool:
	return _primer_up and notice_panel != null and notice_panel.visible


## The Candlewake's card is closed (Got it, Esc, or a notice in its place): remembered, and its lines hidden.
func _primer_gone() -> void:
	if notice_links != null:
		notice_links.visible = false
	_foe_up = {}  # newcomer round 7: the first-contact card shares the links
	if _primer_up:
		_primer_up = false
		GameSettings.mark_hint_seen(WickPrimer.HINT)


## Watch mode: the map seen by nobody in particular, waiting for Next turn.
func _show_watch() -> void:
	map.visible = true
	map.selected_army_id = ""
	map.selected_province_id = ""
	_set_map_for("")
	_play_on_board("")
	map.faction_label.text = "Watching"
	map.faction_label.tooltip_text = TooltipText.plain("Watching the computer play",
		"The computer plays every seat, so you only watch. Press Next turn to have each computer give its orders and resolve the turn. The turn report shows what each one was thinking.")
	CodexLink.attach(map.faction_label, "computer_opponent", open_codex)
	if session != null and not session.fallen_order().is_empty() and session.players().any(func(fid): return not session.is_computer(String(fid))):
		map.faction_label.text = "Out · watching"  # three seats: the person is out, the computers play on
		map.faction_label.tooltip_text = TooltipText.plain("You are out of the game", "%s Press Next turn to watch the rest." % RulesCodex.text("faction_out"))
		CodexLink.attach(map.faction_label, "faction_out", open_codex)
		_announce_out_watch()
	_update_hud()


## Covers everything and hides the map until the next player presses Ready.
func _show_handoff() -> void:
	battle_host.close()  # M3-5: nothing is watched behind the handoff cover
	map.clear_preview()
	map.visible = false
	handoff.fog = map.state != null and map.state.fog  # M5-2: the cover's fog line
	if handoff.show_for(session):
		_audio_turn = session.turn_number()
		GameAudio.sfx("turn_start", TURN_START_DELAY)
	_update_hud()


## M5-2 (§2.9): Ready was pressed and the cover is still up: the next seat's board, overlays and panels are rebuilt
## now, and the board's kept frame is cleared, so the first frame the next player sees is theirs.
func _rebuild_under_cover() -> void:
	_close_overlays()
	codex.forget()
	_show_current_player(false)
	var cleared := _clear_kept_frame()
	handoff_log.append({"seat": session.current_seat(), "faction": session.current_player(), "covered": handoff.visible,
		"frame_cleared": cleared and handoff.visible})


## The 3D board keeps the last frame it drew while it is covered (Board3D: its SubViewport stops updating). After a
## handoff that frame is the last seat's, so its viewport is told to clear and draw once more, from the new seat's
## board, before the cover lifts. The 2D map keeps no frame. True when done.
func _clear_kept_frame() -> bool:
	if map.board == null:
		return true
	for vp in map.board.find_children("*", "SubViewport", true, false):
		(vp as SubViewport).render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		(vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	map.board.queue_redraw()
	return true


## The cover is down (after _rebuild_under_cover): the last turn plays on the board, then the report opens.
func _on_handoff_acknowledged() -> void:
	_play_on_board(session.current_player())
	_announce_when_played()
	if _report_turn() > 0:
		_open_report_when_played(0.2)


## The battle of the turn's Watch markers (WatchMarkers): one at each battle of the viewer's own report of the last resolved turn, the battle
## of the turn's the larger. None while the turn still plays out on the board (they come when it ends, so they give nothing away: on the
## game's last turn the ending waits for its playback, ending_held), behind the handoff cover, or before the first turn. They stay until
## the next turn's report replaces this one. Returns what it shows ([{"event", "province", "title", "tooltip", "chosen", "why"}]).
func refresh_watch_markers() -> Array:
	if watch_markers == null:
		return []
	var board = map.board if map != null else null
	if board != null and is_instance_valid(board) and not board.playback_finished.is_connected(_on_board_played):
		board.playback_finished.connect(_on_board_played)
	var list := []
	var eyes := viewer()
	var shown: bool = session != null and session.phase() != GameSession.Phase.INVALID and not eyes.is_empty() and not handoff.visible \
		and not _ending_held and map.state != null and not (board != null and is_instance_valid(board) and board.is_playing())
	if shown and _report_turn() > 0:
		var events: Array = _report().get("events", [])
		var chosen := BattleOfTheTurn.pick(events, eyes, map.state)
		var who := watch_viewer()
		for e in BattleOfTheTurn.battles(events):
			var provinces: Array = e.get("provinces", [])
			if provinces.is_empty():
				continue
			var is_chosen: bool = not chosen.is_empty() and same_battle(chosen.event, e)
			var words := BattleOfTheTurn.marker_text(e, eyes, map.state, is_chosen)
			var why := BattleHost.watch_problem(e, true)
			if why.is_empty():
				why = BattleHost.fog_problem(e, who, map.state.fog)
			var m := {"event": e, "province": String(provinces[0]), "title": words.title, "tooltip": words.tooltip, "chosen": is_chosen, "why": why}
			if is_chosen:
				list.push_front(m)
			else:
				list.append(m)
	watch_markers.set_battles(list)
	return list


func _on_board_played() -> void:
	refresh_watch_markers()


## The final map, seen by nobody in particular, under the victory screen.
## Newcomer round 2 (turn 19): the HUD read "Game over" and Results stood in the seal's place while the last turn was still on
## "Movement", which gave the ending away. While the last turn plays out on the board the ending is held back (ending_held()): the
## HUD reads as during any turn's playback, and the game-over line, Results and the victory screen come when the playback reaches
## its end or is skipped. (The board's plates follow the playback's own captures, BoardOverlay.begin_playback.)
func _show_game_over() -> void:
	map.visible = true
	map.selected_army_id = ""
	map.selected_province_id = ""
	_set_map_for("")  # the observer: the fog lifts
	var played := _play_on_board("")
	_battle_audio = false
	if played:
		## the last turn plays out on the board first, then the game-over line, the sting and the victory screen
		_ending_held = true
		map.faction_label.text = "Playing out"
		map.faction_label.tooltip_text = TooltipText.plain("The turn plays out", "The turn that just resolved plays out on the board. Skip (Space) jumps to its end.")
		_update_hud()
		map.board.playback_finished.connect(_end_game_over_hold, CONNECT_ONE_SHOT)
	else:
		_end_game_over_hold()


## True while the last turn of a finished game still plays out on the board, before the ending is shown.
func ending_held() -> bool:
	return _ending_held


const FINALE_LOOK := 2.5  # seconds on the Noonmark before the panel


func _end_game_over_hold() -> void:
	_ending_held = false
	if session == null or not session.is_over():
		return
	map.faction_label.text = "Game over"
	map.faction_label.tooltip_text = TooltipText.plain("Game over", "Nobody gives orders any more. The map shows the final positions.")
	CodexLink.attach(map.faction_label, TooltipText.codex_for("draw" if session.victory().get("draw", false) else "game_over"), open_codex)
	_update_hud()
	GameAudio.music(GameAudio.ending_sting(session.victory(), session.players(), session.computer_seats()))
	var last := Herald.finale(map.state, _only_person(), String(session.victory().get("winner", ""))) if session.human_seats() > 0 and HeraldSettings.load_from().mode != "off" else {}
	if last.is_empty() or herald_hud == null:
		_show_victory(session.victory())
		return
	# 12-23, a fresh player ("oh, it's over?"): an Ascension that ended says so, and why, on a panel of its own before the results
	var told := session
	if map.board != null and is_inside_tree() and DisplayServer.get_name() != "headless":
		# and it ends on the map: the camera goes to the Noonmark, where the count has reached 0
		map.focus_province.call_deferred(String(last.province))
		await get_tree().create_timer(FINALE_LOOK).timeout
		if session != told or not session.is_over():
			return
	herald_hud.present_own([last])
	herald_hud.panel.finished.connect(func():
		if session == told and session.is_over():
			_show_victory(session.victory()), CONNECT_ONE_SHOT)


## The seat of the only person at the table, once the game is over; "" for several, or none.
func _only_person() -> String:
	var people: Array = session.players().filter(func(f): return not session.is_computer(String(f)))
	return String(people[0]) if people.size() == 1 else ""


## Clicking a report line closes the report and shows that province on the map.
func _on_report_focus(province_id: String) -> void:
	close_turn_report()
	map.selected_army_id = ""  # so the click can't be taken as a move order for a selected army
	map.focus_province(province_id)


## Players, round 2 (Clans, t7: "LOST A WHOLE TURN", a click on End turn with no order given and no question asked): the seal asks before it
## ends a turn with no orders, until "Don't ask again" is ticked. True when the question is up and the turn waits.
const EMPTY_TURN_HINT := "empty_turn"
static var asks_empty_turn := true  ## tests/runner.gd turns it off: its games end many turns with no orders


func ask_empty_turn() -> bool:
	if not asks_empty_turn or session == null or session.phase() != GameSession.Phase.ORDERS or is_watching() or not session.current_orders().is_empty() \
			or GameSettings.hint_seen(EMPTY_TURN_HINT):
		return false
	empty_turn_never.set_pressed_no_signal(false)
	_raise(empty_turn_overlay)
	return true


func _build_empty_turn() -> void:
	var o := _overlay("EmptyTurn", Vector2(620, 0))
	empty_turn_overlay = o[0]
	var title := _label("EmptyTurnTitle", 30, UiPalette.GILT)
	title.text = "End the turn with no orders?"
	o[1].add_child(title)
	var text := _label("EmptyTurnText", 20, UiPalette.TEXT_PRIMARY)
	text.text = "You have given none: your armies stay where they are and nobody is recruited."
	o[1].add_child(text)
	empty_turn_never = CheckBox.new()
	empty_turn_never.name = "EmptyTurnNever"
	empty_turn_never.text = "Don't ask again"
	empty_turn_never.focus_mode = Control.FOCUS_NONE
	empty_turn_never.tooltip_text = TooltipText.plain("Don't ask again", "End turn then ends a turn with no orders at once.")
	o[1].add_child(empty_turn_never)
	var row := _button_row(o[1])
	_overlay_button(row, "BackToTurnButton", "Back to my turn", func(): _answer_empty_turn(false), "Nothing has happened yet.")
	_overlay_button(row, "EndEmptyTurnButton", "End turn", func(): _answer_empty_turn(true), "End the turn as it is.")


func _answer_empty_turn(go: bool) -> void:
	empty_turn_overlay.visible = false
	if empty_turn_never.button_pressed:
		GameSettings.mark_hint_seen(EMPTY_TURN_HINT)
	if go:
		end_turn()


func _on_quit_requested() -> void:
	if session == null or session.is_over() or session.phase() == GameSession.Phase.INVALID:
		_go_to_title()
		return
	quit_text.text = _saved_text() + " Orders you have given this turn are not saved."
	_raise(quit_overlay)


## "The game saved itself at the start of turn 4." (or that it has not been saved yet).
func _saved_text() -> String:
	if session != null and _last_autosave_turn == session.turn_number():
		return "The game saved itself at the start of turn %d." % _last_autosave_turn
	return "This turn has not been saved."


# --- the menu, saving and loading -----------------------------------------------------------------

## The Menu button (and Esc with nothing open): Resume, Save game, Load game, Settings, Quit to title.
func open_menu() -> void:
	_bind()
	var why := _cannot_save()
	menu_save_button.disabled = not why.is_empty()
	menu_save_button.tooltip_text = why if not why.is_empty() else "Save this game under a name of your choice. %s" % SaveGame.ORDERS_NOTE
	menu_text.text = why
	if why.is_empty():
		menu_text.text = "Turn %d. %s" % [session.turn_number(),
			"Autosaved when it began." if _last_autosave_turn == session.turn_number() else "Not saved yet."]
	_raise(menu_overlay)
	_place_menu()


## The menu's panel, right-aligned under the Menu button (inside the window), whatever opened it. Placed again when its height
## settles (its wrapped line knows its height only once it has its width).
func _place_menu() -> void:
	var panel := menu_overlay.find_child("Panel", true, false) as Control
	if panel == null or not menu_overlay.visible:
		return
	var window := get_viewport_rect().size if is_inside_tree() else Vector2(1600, 900)
	var anchor := Rect2(window.x - TableHud.PLAQUE_MARGIN.x, 0.0, 0.0, TableLayout.TOP_RIGHT_H - TableLayout.GAP)
	var button := map.back_button if map != null else null
	if button != null and button.is_inside_tree() and button.is_visible_in_tree():
		anchor = button.get_global_rect()
	panel.size = Vector2(MENU_W, 0.0)  # as small as its content lets it
	var x := clampf(anchor.end.x - panel.size.x, TableLayout.GAP, maxf(window.x - panel.size.x - TableLayout.GAP, TableLayout.GAP))
	var y := clampf(maxf(anchor.end.y + TableLayout.GAP, TableLayout.TOP_RIGHT_H), TableLayout.GAP, maxf(window.y - panel.size.y - TableLayout.GAP, TableLayout.GAP))
	panel.position = Vector2(x, y)


## A press anywhere off the menu closes it. On the board it goes no further (it was most likely meant for the board under the dim); on a
## button (Research, Chronicle, a card's March...) it presses that button too. Newcomer round 5 (turn 19): with the Menu open by mistake, a
## click on Research only closed the Menu, and read as "the first click did nothing".
func _on_menu_dim_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed:
		var dim := menu_overlay.get_node("Dim") as Control
		var at := dim.get_global_transform() * mb.position
		close_menu()
		dim.accept_event()
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var b := button_at(at)
		if b != null and b != map.back_button:
			if b.toggle_mode:
				b.button_pressed = not b.button_pressed
			else:
				b.pressed.emit()


## The enabled button drawn at global point `at` outside the menu (the last one in tree order, as drawn on top), or null. A button
## clipped away (scrolled out of its card) is not there.
func button_at(at: Vector2) -> BaseButton:
	var found: BaseButton = null
	for n in find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if b.disabled or not b.is_visible_in_tree() or b.mouse_filter == Control.MOUSE_FILTER_IGNORE or menu_overlay.is_ancestor_of(b):
			continue
		if not b.get_global_rect().has_point(at):
			continue
		var clipped := false
		var up := b.get_parent()
		while up != null and up != self:
			if up is Control and (up as Control).clip_contents and not (up as Control).get_global_rect().has_point(at):
				clipped = true
				break
			up = up.get_parent()
		if not clipped:
			found = b
	return found


func close_menu() -> void:
	menu_overlay.visible = false


## Menu > Save game: the dialog with a name box (empty keeps the timestamped default).
func open_save_dialog() -> void:
	_bind()
	var why := _cannot_save()
	if not why.is_empty():
		show_notice("Can't save", why)
		return
	save_name_edit.text = ""
	save_name_edit.placeholder_text = SaveGame.default_name(SaveGame.MANUAL, _now())
	save_note.text = "Saves the game as it stood at the start of turn %d. Orders you have given this turn are not saved: when you load it, turn %d starts again from the beginning." % [
		session.turn_number(), session.turn_number()]
	save_error.visible = false
	_raise(save_overlay)
	if save_name_edit.is_inside_tree():
		save_name_edit.grab_focus.call_deferred()


## The save dialog's Save button (or Enter in the name box).
func confirm_save() -> String:
	var typed := save_name_edit.text.strip_edges()
	var why := save_game(typed)
	if not why.is_empty():
		save_error.text = why
		save_error.visible = true
		return why
	save_overlay.visible = false
	menu_overlay.visible = false
	show_notice("Game saved", "Saved as \"%s\". %s" % [typed if not typed.is_empty() else save_name_edit.placeholder_text, SaveGame.ORDERS_NOTE])
	return ""


## Menu > Load game: every save; loading one replaces this game (load_game).
func open_load_screen() -> void:
	_bind()
	_raise(load_screen)
	load_screen.open(_store())


func _on_load_requested(save: Dictionary) -> void:
	var why := load_game(save)
	if not why.is_empty():
		load_screen.show_error(why)


func open_settings() -> void:
	_bind()
	_raise(settings_panel)
	settings_panel.open()


## A small notice under the realm plaque that never blocks the map. OK hides it, and so does End turn.
func show_notice(title: String, text: String) -> void:
	_bind()
	if not _foe_up.is_empty() and notice_panel.visible:
		_foe_pending = _foe_up  # newcomer round 7: a notice over the first-contact card: the card comes back when it closes
	_primer_gone()  # newcomer round 6: a notice over the Candlewake's card ends it (it was read, or the turn moved on)
	notice_title.text = title
	notice_title.tooltip_text = ""  # the war horn's hover is the horn notice's alone (_horn_plate)
	notice_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_label.text = text
	notice_label.visible = true
	notice_panel.visible = true
	_fog_hint_up = false
	_turn_notice = false
	_notice_shown_at = Time.get_ticks_usec()
	notice_ok.text = "OK · Esc"
	notice_ok.tooltip_text = TooltipText.plain("OK", "Hide this notice. Esc does the same.")
	notice_watch.visible = false
	notice_watch.text = "Watch it"
	notice_watch.custom_minimum_size.x = 96
	_notice_offer = ""
	_notice_battle = {}


## Newcomer round 2: the player never found that a battle can be watched ("battles are text only, no visible fight"); Watch was on
## each battle's Chronicle card and in the reports. The first time a person at the controls has fought a battle, at the start of
## their next turn the notice says so with a "Watch it" button (beside the "Province lost" notice when that one is up). Once per
## installation (the settings' hint FIRST_WATCH_HINT). Returns the battle offered ({} when nothing was).
const FIRST_WATCH_HINT := "first_battle_watch"
const FIRST_WATCH_TEXT := "Your armies fought at %s. Every battle can be watched as a fight on the field: Watch it plays this one. Later battles have Watch on their Chronicle card and in the turn report, and Settings can play your battles at each turn's start."


func offer_first_watch() -> Dictionary:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return {}
	if guide_hud.guided() or GameSettings.hint_seen(FIRST_WATCH_HINT) or GameSettings.load_from().auto_watch_battles:  # auto-watch plays them anyway
		return {}
	var fid := session.current_player()
	var report := session.turn_report_for(fid)
	var mine := BattleHost.watchable(BattleHost.battles_of(report.get("events", []), fid), true)
	if mine.is_empty():
		return {}
	var battle: Dictionary = mine[0]
	var where := ""
	var provinces: Array = battle.get("provinces", [])
	if not provinces.is_empty() and map.state != null:
		var p := map.state.find_province(String(provinces[0]))
		where = p.name if p != null else ""
	GameSettings.mark_hint_seen(FIRST_WATCH_HINT)
	_add_notice("Your first battle", FIRST_WATCH_TEXT % (where if not where.is_empty() else "the border"))  # stacks under a loss or a danger
	_notice_battle = battle.duplicate(true)
	notice_watch.visible = true
	notice_watch.tooltip_text = TooltipText.plain("Watch the battle", "Play %s back as a fight on the field, round by round. Watching never changes anything; Esc goes back to the map. Every battle you fight has Watch on its Chronicle card and in the turn report." % (
		"the battle at %s" % where if not where.is_empty() else "this battle"))
	return _notice_battle


func _on_notice_watch() -> void:
	if _notice_offer == "skip_playback":  # ticket 06: "Skip them"
		var gs := GameSettings.load_from()
		gs.skip_playback = true
		gs.save()
		_on_notice_ok()
		return
	var battle := _notice_battle
	_on_notice_ok()
	if not battle.is_empty():
		watch_battle(battle)


## Newcomer round 3: a turn-start notice (a province lost, a danger, research going on by itself, a first battle) is up. Game saved,
## Game loaded and the fog hint are not (Esc still closes them, newest first: notice_on_top).
func turn_notice_up() -> bool:
	return notice_panel != null and notice_panel.visible and _turn_notice


## Any notice is up (a turn start's, Game saved, Game loaded, the fog hint).
func notice_up() -> bool:
	return notice_panel != null and notice_panel.visible


## Newcomer round 5 (turn 23: the Chronicle had stayed open from the last turn's Plan, so Esc closed it and the "Danger at Crownkeep" notice
## that came up after it stayed): Esc closes the newest thing first. True while a notice is up and came after the Chronicle opened (or the
## Chronicle is shut).
func notice_on_top() -> bool:
	if not notice_up():
		return false
	if chronicle_hud == null or not chronicle_hud.is_open():
		return true
	return _notice_shown_at >= int(chronicle_hud.opened_at)


func chronicle_opened_by_itself() -> bool:
	return chronicle_hud != null and chronicle_hud.is_open() and bool(chronicle_hud.opened_by_itself)


## Newcomer round 3 ("after every turn: dismiss the popup, close the Chronicle, zoom back out, re-find my armies"): the notice's OK, Esc
## and Space close the turn's notice and, when the turn opened it, the Chronicle, together. A Chronicle the player opened stays.
func dismiss_turn_start() -> void:
	if chronicle_opened_by_itself():
		chronicle_hud.close()
	if notice_panel != null and notice_panel.visible:
		_on_notice_ok()


## Esc on a notice: the turn start's closes as its OK does (dismiss_turn_start); any other as its own OK.
func _close_notice() -> void:
	if turn_notice_up():
		dismiss_turn_start()
	else:
		_on_notice_ok()


## The notice's button: OK hides it; on the first fog turn's hint it is Got it, and the hint never shows again.
func _on_notice_ok() -> void:
	notice_panel.visible = false
	_turn_notice = false
	notice_watch.visible = false
	notice_watch.text = "Watch it"
	notice_watch.custom_minimum_size.x = 96
	_notice_offer = ""
	_notice_battle = {}
	var fog_was_up := _fog_hint_up
	if _fog_hint_up:
		_fog_hint_up = false
		GameSettings.mark_hint_seen("fog")
	_primer_gone()
	if fog_was_up:
		show_wick_primer()  # newcomer round 6: the Candlewake's card waited for the fog hint
	_show_foe_when_free()  # newcomer round 7: the first-contact card waited for this notice


func _go_to_title() -> void:
	_switch(SceneFlow.make_title())


## "New game" on the victory screen: the new game screen (over the title, where Back leads), set up
## for a rematch: the same players in the same seats, and a new seed.
func _go_to_new_game() -> void:
	_switch(SceneFlow.make_title(true, config))


func _switch(next: Node) -> void:
	next_scene = next
	SceneFlow.switch(self, next)


func _close_overlays() -> void:
	_hide_report_overlay()
	battle_host.close()
	battle_viewer.visible = false
	_set_battle_audio(false)
	quit_overlay.visible = false
	empty_turn_overlay.visible = false
	menu_overlay.visible = false
	save_overlay.visible = false
	load_screen.visible = false
	settings_panel.visible = false
	help_overlay.visible = false
	if codex.visible:
		codex.close()


## Before a game starts or loads: nothing of the last game stays on screen.
func _reset_screens() -> void:
	_close_overlays()
	victory_screen.visible = false
	error_overlay.visible = false
	handoff.visible = false
	notice_panel.visible = false
	_report_seen = 0


## Shows an overlay above every other overlay: the last one opened is always on top.
## M3-5: the battle screen draws its result card, why panel and legend with a raised z_index, so an
## overlay opened over it (the report viewer, the codex, the settings) is lifted above those
## (OVER_BATTLE_Z), and raising the battle screen again puts every overlay back level.
func _raise(overlay: Control) -> void:
	overlays.move_child(overlay, overlays.get_child_count() - 1)
	overlay.visible = true
	if overlay == battle_host:
		for c in overlays.get_children():
			if c is CanvasItem:
				(c as CanvasItem).z_index = 0
	elif battle_host != null:
		overlay.z_index = OVER_BATTLE_Z if battle_host.visible else 0


## F1 over a number linked to the codex opens its entry (right-click is handled by the link itself).
## Esc on the codex is the codex panel's own business (CodexPanel.handle_cancel).
func _input(event: InputEvent) -> void:
	if not is_inside_tree():
		return
	# Esc while a hover tooltip shows over the map: Godot's GUI would take the press to hide the tooltip and the march pick (or the
	# card, the lens...) would stay, so the one cancel runs here, before the GUI, and hides the tooltip too (UiCancel's header).
	# A modal panel on top (research, a battle, the load screen) keeps its own Esc handling.
	if event.is_action_pressed("ui_cancel") and session != null and not map.ui_cancel.is_open("modal") \
			and UiCancel.tooltip_up(get_viewport()):
		UiCancel.hide_tooltip(get_viewport())
		_unhandled_input(event)
		get_viewport().set_input_as_handled()
		return
	if not CodexLink.is_open_key(event):
		return
	var key := CodexLink.key_at(get_viewport().gui_get_hovered_control())
	if not key.is_empty():
		get_viewport().set_input_as_handled()
		open_codex(key)


## The visible overlay drawn on top, or null.
func _top_overlay() -> Control:
	for i in range(overlays.get_child_count() - 1, -1, -1):
		var overlay := overlays.get_child(i) as Control
		if overlay != null and overlay.visible:
			return overlay
	return null


## Esc: the map's one dispatcher (UiCancel, §1.4) closes the topmost thing, one per press: a modal (the overlays here, the map's
## ruler panel and dialogs), march targeting, the Chronicle, the selection card, a lens, the board's close-up, and with
## nothing left it opens the menu. Panels with an Esc handler of their own (research, settings, the load screen, the battle
## screens) still close themselves first when they are on top; the codex asks the dispatcher. Under the handoff cover Esc does nothing.
func _unhandled_input(event: InputEvent) -> void:
	if handoff.visible or session == null:
		return
	# Space, when nothing else took it (the board skips a playback with it), is the turn start's other key: it closes the notice and
	# a Chronicle that opened by itself, as the notice's OK says.
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_SPACE and (turn_notice_up() or chronicle_opened_by_itself()) \
			and not _modal_open():
		dismiss_turn_start()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("ui_cancel"):
		return
	if not map.ui_cancel.cancel().is_empty() and is_inside_tree():
		get_viewport().set_input_as_handled()


## The "modal" layer's provider: something on the Overlays layer is open.
func _modal_open() -> bool:
	return overlays != null and _top_overlay() != null


## Closes the topmost overlay. The victory screen and the setup error stay (they have their own buttons): they take the Esc and
## nothing closes.
func _close_top_modal() -> void:
	var top := _top_overlay()
	if top == null or top == victory_screen or top == error_overlay:
		return
	if top == codex:
		codex.close()
	elif top == settings_panel:
		settings_panel.close()
	elif top == load_screen:
		if load_screen.confirm_overlay.visible:
			load_screen.cancel_delete()
		else:
			load_screen.back()
	elif top == battle_host:
		battle_host.close()
	elif top == battle_viewer:
		battle_viewer.close()
	elif top == report_overlay:
		close_turn_report()
	elif research_hud != null and top == research_hud.preview:
		research_hud.preview.visible = false
	elif research_hud != null and top == research_hud.panel:
		research_hud.panel.close()
	else:
		top.visible = false  # the quit question, the menu, the save dialog, the ? panel


## This screen's layers in the map's UiCancel: its overlays (above the map's own panels) and the menu as the last step.
func _register_cancel_layers() -> void:
	map.ui_cancel.register("modal", _modal_open, _close_top_modal, 100)
	# Newcomer round 3: after every turn the player closed the notice, then the Chronicle, one by one. The turn's notice is part of the
	# "chronicle" step (the turn's news): one Esc closes both when the Chronicle opened by itself; a Chronicle the player opened closes
	# first on its own; the notice alone closes before the card (the capital's card is up at every turn start).
	map.ui_cancel.register("chronicle", func(): return turn_notice_up() and chronicle_opened_by_itself(), dismiss_turn_start, 10)
	# Newcomer round 5: newest first. A notice that came up after the Chronicle opened closes before it (any notice: Game saved, the fog
	# hint...); the Chronicle's own provider (priority 0) closes a Chronicle opened after the notice; the notice closes after it.
	map.ui_cancel.register("chronicle", notice_on_top, _close_notice, 5)
	map.ui_cancel.register("chronicle", notice_up, _close_notice, -10)
	map.ui_cancel.set_menu_opener(func(): if session != null: open_menu())
	codex.cancel_router = func(): map.ui_cancel.cancel()


# --- the real screens (#7, #8) ----------------------------------------------------------------------

## The battle report viewer over whatever is open (the turn report, the Chronicle), for a battle event of the viewer's report.
func open_battle_report(event: Dictionary) -> void:
	_show_battle_report(event)


## Whose battles a report explains: viewer(), or, once the game is over, the one person who played it.
func _reader() -> String:
	var people := session.players().filter(func(fid): return not session.is_computer(String(fid))) if session != null else []
	return String(people[0]) if people.size() == 1 else viewer()


## The battle report viewer on top of the turn report, coloured by seat.
func _show_battle_report(event: Dictionary) -> void:
	_bind()
	var state: GameState = map.state if session else null  # M5-2: the viewer's own view
	var seats: Array = session.players() if session else []
	battle_viewer.show_event(event, state, seats, ForecastMiss.for_session(session, event, _reader()))
	_raise(battle_viewer)
	_set_battle_audio(true, ArmyValue.battle_size(event.get("numbers", {}).get("log", {}), state))


## Battle music and bed over the ducked map theme while the battle report viewer is open.
func _set_battle_audio(on: bool, size := 0.0) -> void:
	if on == _battle_audio:
		return
	_battle_audio = on
	GameAudio.battle(on, size)


func _on_battle_viewer_visibility() -> void:
	if not battle_viewer.visible:
		_set_battle_audio(false)


## M5-2 (§2.1): the victory screen's "the fog lifts", from the observer once the game is over: what every faction
## really had, and every "what you didn't see" of the game. A loaded game replays its record for the turns before it
## was loaded. {} while the game runs, or without fog.
func _fog_lift_data() -> Dictionary:
	if session == null or not session.is_over():
		return {}
	var truth := session.state_for(FogRules.OBSERVER)
	if truth == null or not truth.fog:
		return {}
	if _fog_missed_from > 1:
		var earlier := replay_missed(session.record(), _fog_missed_from - 1)
		fog_missed = earlier + fog_missed
		_fog_missed_from = 1
	return FogView.lift(truth, session.players(), fog_missed)


## Every "what you didn't see" of the first `up_to` turns of a saved game (FogView.missed_of_turn), replayed from its
## record through a session's own order checks, every seat played by hand. Nothing in the game changes.
static func replay_missed(game_record: Dictionary, up_to: int = 0) -> Array:
	var out := []
	var errors := []
	var start := GameState.from_dict(game_record.get("start_state", {}), errors)
	if start == null:
		return out
	var players: Array = game_record.get("players", [])
	var s := GameSession.new(start, players, Serial.to_int(game_record.get("game_seed", 0)), AutoBattleResolver.new())
	var history: Array = game_record.get("history", [])
	for i in history.size():
		if (up_to > 0 and i >= up_to) or s.is_over() or s.phase() == GameSession.Phase.INVALID:
			break
		var orders := OrderBook.orders_from_dict(history[i].get("orders", {}), [])
		for k in players.size():
			if s.phase() == GameSession.Phase.HANDOFF:
				s.acknowledge_handoff()
			if s.phase() != GameSession.Phase.ORDERS:
				break
			for o in orders.get(s.current_player(), []):
				s.queue_order(o)
			s.end_turn()
		out.append_array(FogView.missed_of_turn(s))
	var computers: Dictionary = game_record.get("ai", {})  # the replay seats nobody at the computer: its rows go here
	return out.filter(func(m): return not computers.has(String(m.faction)))


## The victory screen over the final map.
func _show_victory(_victory: Dictionary) -> void:
	_bind()
	show_results()
	guide_hud.ended(_victory)  # 12-23: a guided first game ends with its own card over the results


func _show_setup_errors(errors: Array) -> void:
	map.visible = false
	error_title.text = "This game could not start"
	error_label.text = " ".join(PackedStringArray(errors))
	_raise(error_overlay)
	_update_hud()


# --- HUD ------------------------------------------------------------------------------------------

func _update_hud() -> void:
	refresh_watch_markers()
	if research_hud:
		research_hud.refresh()  # M4-4: the chip, and the research panel follows the seat
	if herald_hud:
		herald_hud.refresh()  # 12-22: an announcement panel follows the seat too
	if chronicle_hud:
		chronicle_hud.refresh()  # UX-6: the Chronicle follows the seat (a hotseat handoff clears it) and the needs
	if plan_hud:
		plan_hud.refresh()  # UX-5: the Plan follows the seat's orders
	if first_game_guide:
		first_game_guide.sync(session if not guide_hud.guided() else null, map.state)  # MVP-1: ticks from the viewer's own orders; hidden behind the cover
		guide_hud.refresh()
	var watching := is_watching()
	var playing: bool = session != null and session.phase() == GameSession.Phase.ORDERS and not watching
	var n: int = session.current_orders().size() if playing else 0
	var over: bool = session != null and session.is_over() and not _ending_held  # newcomer round 2: not before the replay ends
	var hud := map.table()
	# The seal: "End turn" and the order count (UX-1; it was the top bar's "End turn (2 orders)"). Results takes its place at the
	# end of a game.
	end_turn_button.disabled = not (playing or watching)
	end_turn_button.text = "End turn\n%s" % _count(n, "order") if playing else "End turn"
	end_turn_button.tooltip_text = _end_turn_tooltip(n)
	if playing and plan_hud != null and plan_hud.review_on():
		end_turn_button.tooltip_text += "\n\n" + TooltipText.wrap_text("Review before sealing is on: the seal opens your orders in the Chronicle's Plan first, each with its forecast, and you seal them there. Settings, or the Plan's foot, turns it off.")
	if watching:
		end_turn_button.text = "Next turn"
		end_turn_button.tooltip_text = TooltipText.plain("Next turn", "Each computer gives its orders from the map as it stands now, without seeing the other's, and the turn resolves. The turn report then shows what happened and what each computer was thinking.")
	end_turn_button.visible = not over
	results_button.visible = over
	hud.set_seal_pulse(playing and n > 0 and not _seal_learned())  # a new player: a gentle nudge once an order is queued
	if plan_hud != null:
		plan_hud.dress_seal()  # UX-9: while the Plan shows, the seal points at the Plan's (and that one pulses)
	_refresh_opponents()
	var has_report: bool = session != null and _report_turn() > 0
	report_button.disabled = not has_report or _ending_held  # newcomer round 2: the last turn's report waits for its playback
	var report_help := "Read again what happened last turn. Click a line to see it on the map."
	if not has_report:
		report_help = "Nothing has happened yet. The report of each turn appears here once every player has ended the turn."
	elif _ending_held:
		report_help = "The turn that just resolved plays out on the board first; its report comes when it ends. Skip (Space) jumps to its end."
	report_button.tooltip_text = TooltipText.plain("Turn report", report_help)
	ruler_button.visible = session != null and map.state != null and RulerRules.has_rulers(map.state) \
		and session.phase() != GameSession.Phase.INVALID
	if ruler_button.visible:  # M5-2: under fog, builds are learned, not public
		ruler_button.tooltip_text = TooltipText.plain("Ruler", "Your ruler with every number explained, and what you know of the enemy's: under fog of war their mandates and kept power are learned by seeing or fighting them, and they may have more. Your living ruler can sacrifice power for a new mandate here.") \
			if FogView.active(map.state) else TooltipText.plain("Ruler", RULER_HELP)
	if session == null or map.state == null or session.phase() == GameSession.Phase.INVALID:
		return
	map.turn_label.text = "Turn %d" % (session.turn_number() - (1 if map.told != null and not session.is_over() else 0))  # while the last turn plays out, it is still that turn
	map.turn_label.tooltip_text = _turn_tooltip()
	CodexLink.attach(map.turn_label, TooltipText.codex_for("turn"), open_codex)
	# The tray's one line of "what to do now" (two lines at most); the tooltip says the rest. The ? panel has all of it.
	if watching:
		map.set_hint("Watching the computer play both sides. Press Next turn to play a turn.",
			TooltipText.plain("Watching", "Nobody but the computer plays in this game. Next turn plays one turn; the turn report shows what each computer was thinking. Hover any number to see where it comes from."))
	elif playing and guide_hud.guided():
		map.set_hint(guide_hud.goal_line(), _orders_help())
	elif playing and session.human_seats() == 1:
		# Against the computer the seat count means nothing to the player, and the opponent plaque needs the room.
		map.set_hint(ControlsHelp.QUICK, _orders_help())
	elif playing:
		map.set_hint("Player %d of %d: select an army, then click a neighboring province to move it there. Select your capital to recruit." % [
			session.current_seat(), session.players().size()], _orders_help())
	elif _ending_held:
		map.set_hint("The turn plays out on the board. Skip (Space) jumps to its end.",
			TooltipText.plain("The turn plays out", "The turn that just resolved plays out on the board: the marches, then the battles, the sieges and the captures. Skip (Space), or a click on the board, jumps to its end."))
	elif over:
		map.set_hint("The game is over. Results shows the summary; Turn report shows the last turn.",
			TooltipText.plain("Game over", "Results shows who won and the game in numbers. Turn report shows how the last turn went. The map shows the final positions; hover any number to see where it comes from."))


## UX-1: the End turn seal pulses for a new player: someone who has ended fewer than two turns in this installation.
const SEAL_HINTS := ["seal_turn_1", "seal_turn_2"]
var _seal_turns := -1  # turns a person has ended, from the settings' hints (-1: not read yet)


## True while the seal pulses (a person gives orders, one is queued, and they are still new to the game).
func seal_nudging() -> bool:
	return _bind_ok() and map.table().seal_pulsing()


func _bind_ok() -> bool:
	_bind()
	return map != null


func _seal_learned() -> bool:
	if _seal_turns < 0:
		_seal_turns = 0
		for h in SEAL_HINTS:
			if GameSettings.hint_seen(h):
				_seal_turns += 1
	return _seal_turns >= SEAL_HINTS.size()


## A person ended a turn with the seal: after two the pulse is learned for good (remembered in the settings' hints).
func _note_turn_ended() -> void:
	if _seal_learned():
		return
	GameSettings.mark_hint_seen(SEAL_HINTS[_seal_turns])
	_seal_turns += 1


## The tray hint's tooltip during orders: the whole how-to, which doesn't fit in the tray (the ? panel has it too).
func _orders_help() -> String:
	var how := ControlsHelp.HOW_TO_ORDER
	if session.human_seats() == 1 and not session.computer_seats().is_empty():
		return TooltipText.plain("You give orders as %s" % session.current_player_name(), how)
	return TooltipText.plain("Player %d of %d: %s gives orders" % [session.current_seat(), session.players().size(), session.current_player_name()], how)


## "the computer (Thornmane Clans, Normal)" for every computer seat but the current one, joined.
func _computer_names() -> String:
	var names := []
	var state := map.state
	if state == null:
		return ""
	for fid in session.players():
		if session.is_computer(fid) and fid != session.current_player():
			var f := state.find_faction(fid)
			names.append("the computer (%s, %s)" % [f.faction_name if f else "an unknown faction", AISeat.level_name(session.computer_level(fid))])
	return " and ".join(names)


func _end_turn_tooltip(n: int) -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS:
		var idle := "The game is over, so there are no more turns." if session and session.is_over() and not _ending_held else "Nobody is giving orders right now."
		return TooltipText.plain("End turn", idle)
	var seat := session.current_seat()
	var players := session.players()
	var text := "End your turn with %s queued. " % _count(n, "order")
	if session.human_seats() == 1 and not session.computer_seats().is_empty():
		var names := _computer_names()
		text += "%s%s gives its orders from the map as it stood at the start of this turn, never seeing yours, and all orders resolve together as soon as you end your turn. Then the turn report shows what happened." % [
			names.left(1).to_upper(), names.substr(1)]
		return TooltipText.plain("End turn", text)
	if seat < players.size():
		var next: Faction = map.state.find_faction(players[seat]) if map.state else null
		text += "The screen is then covered so you can pass the computer to player %d (%s), whose orders stay hidden from you. Nothing happens until the last player ends their turn." % [
			seat + 1, next.faction_name if next else "the next player"]
	else:
		text += "You are the last player this turn, so everyone's orders resolve together as soon as you end it."
	return TooltipText.plain("End turn", text)


## The session's 1-based turn, with the game seed so the game can be replayed.
func _turn_tooltip() -> String:
	var state := map.state
	# The seed opens its own paragraph so the wrapping never splits it.
	var seed_text := "\n\n" + TooltipText.wrap_text("Game seed %d. Start a game with the same players and this seed, give the same orders, and every turn and battle plays out the same." % config.seed)
	if session.is_over() and _ending_held:  # newcomer round 2: the ending is not given away before the replay reaches it
		return TooltipText.plain("Turn %d" % session.turn_number(), "The turn that just resolved plays out on the board.") + seed_text
	if session.is_over():
		return TooltipText.plain("Turn %d" % session.turn_number(), "The game ended on turn %d." % session.turn_number()) + seed_text
	var who := "Player %d of %d is giving orders. %s" % [session.current_seat(), session.players().size(), RulesCodex.text("hotseat")]
	if not session.computer_seats().is_empty():
		who = "Every seat gives its orders for this turn from the same start-of-turn map, and nobody sees anyone else's. %s" % RulesCodex.text("phase_order")
	var b := {"title": "Turn %d" % session.turn_number(),
		"description": who,
		"lines": [{"label": "Turns resolved so far", "value": state.current_turn, "note": ""},
			{"label": "This turn", "value": session.turn_number() - state.current_turn, "note": "the turn being ordered now"}],
		"total_label": "Turn being played", "total": session.turn_number()}
	return TooltipText.from_breakdown(b) + seed_text


## "no orders", "1 order", "3 orders".
static func _count(n: int, noun: String) -> String:
	return "no %ss" % noun if n == 0 else TooltipText.count(n, noun)


# --- building the screen --------------------------------------------------------------------------

## Finds the scene's nodes, builds the HUD and overlays and wires their signals, once.
func _bind() -> void:
	if _bound:
		return
	_bound = true
	map = $Map
	overlays = $Overlays
	handoff = $HandoffLayer/Handoff
	handoff.uncovering.connect(_rebuild_under_cover)  # M5-2: rebuilt while the cover is up
	handoff.acknowledged.connect(_on_handoff_acknowledged)
	map.intercept_back = true
	map.cover_check = _board_covered  # playtest note 1: no R or N of the Armies view under the handoff cover or a modal
	map.back_requested.connect(open_menu)
	map.orders_changed.connect(_update_hud)
	map.codex_requested.connect(open_codex)
	report_host.set_presenter(self)  # UX-1: the modal report is the report host's presenter until UX-6
	_build_hud()
	_build_overlays()
	_register_cancel_layers()
	first_game_guide = FirstGameGuide.new()  # over the board and the Table, under the map's own panels and every overlay layer
	first_game_guide.codex_requested.connect(open_codex)
	map.add_over_table(first_game_guide)  # #282: the Rulers panel (and the map's other panels) cover it when they open
	map.table().hang("guide", first_game_guide)  # the Table places it under the realm plaque, inside the safe area
	guide_hud = GuideHud.new(self)  # 12-23: in a guided first game its card has that place instead
	add_child(guide_hud)


func _build_hud() -> void:
	var hud := map.table()
	# The seal (bottom right of the tray): End turn with the order count, and Results in its place at the end of a game.
	results_button = _hud_button("ResultsButton", "Results", show_results)
	results_button.tooltip_text = TooltipText.plain("Results", "The game is over: see who won, the turns played, the battles and the provinces each side held.")
	results_button.add_theme_color_override("font_color", UiPalette.GILT)
	results_button.add_theme_font_size_override("font_size", 18)
	results_button.custom_minimum_size = Vector2(TableHud.SEAL_W, 58)
	results_button.visible = false
	hud.add_seal_item(results_button)
	end_turn_button = _hud_button("EndTurnButton", "End turn", seal)
	end_turn_button.custom_minimum_size = Vector2(TableHud.SEAL_W, 58)
	end_turn_button.add_theme_font_size_override("font_size", 18)
	end_turn_button.add_theme_color_override("font_color", UiPalette.GILT)
	hud.add_seal_item(end_turn_button)
	# The system row, under the realm plaque: today's panels as they are (modal, with their dimmers), as icon buttons (UiIcons),
	# icons only below 1600 logical width; the tooltips name them.
	ruler_button = _hud_button("RulerButton", "Ruler", open_ruler_panel)
	ruler_button.tooltip_text = TooltipText.plain("Ruler", RULER_HELP)
	ruler_button.visible = false
	CodexLink.attach(ruler_button, "ruler", open_codex)
	hud.add_system_button("ruler", ruler_button)
	chronicle_hud = ChronicleHud.new(self)  # UX-6: the Chronicle button, the medallion stack and the column; it becomes the report host's presenter
	chronicle_button = chronicle_hud.button
	watch_markers = WatchMarkers.new()  # the battle of the turn: a Watch marker at each battle on the map
	watch_markers.map = map
	watch_markers.watch_requested.connect(func(e: Dictionary): watch_battle(e))
	watch_markers.codex_requested.connect(func(key: String): open_codex(key))
	hud.register_piece_source(watch_markers.buttons)  # the markers take the mouse by design
	hud.add_child(watch_markers)
	hud.move_child(watch_markers, 0)  # under every plaque and card, and under the Chronicle's numbered discs
	plan_hud = PlanHud.new(self)  # UX-5: the Plan page in the Chronicle's second tab; the seal asks it first
	report_button = _hud_button("TurnReportButton", "Turn report", open_turn_report)
	hud.add_system_button("report", report_button)
	lenses_button = map.lens_ui.button  # UX-7: the map screen's lenses (LensUi) made it, with its picker
	codex_button = _hud_button("CodexButton", "Codex", open_codex.bind(""))
	codex_button.tooltip_text = TooltipText.plain("Codex", "Every rule of the game in plain language, searchable. Right-click a number, or hover it and press F1, to open the codex at the rule behind it.")
	hud.add_system_button("codex", codex_button)
	help_button = hud.make_system_button("help", "?", TooltipText.plain("Keys and mouse", "Every key and mouse binding, and how to give orders. C (or Home) brings the map back to your capital; F shows the whole map."), open_controls_help)
	help_button.custom_minimum_size.x = 34
	for b in [ruler_button, report_button, codex_button]:
		b.add_theme_font_size_override("font_size", 15)
	map.back_button.text = "Menu"
	map.back_button.tooltip_text = TooltipText.plain("Menu",
		"Save the game, load another, change the settings or quit to the title screen (Esc). The game also saves itself at the start of every turn.")
	# The rivals, top right: each with its banner, name and tag (#35); filled per game and per viewer (_refresh_opponents).
	opponent_box = HBoxContainer.new()
	opponent_box.name = "OpponentTag"
	opponent_box.add_theme_constant_override("separation", 10)
	opponent_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opponent_box.visible = false
	hud.opponent_slot.add_child(opponent_box)
	hud.compact_changed.connect(func(_on): _refresh_opponent_labels())
	research_hud = ResearchHud.new(self)  # M4-4: the research chip (paths games only)
	herald_hud = HeraldHud.new(self)  # 12-22: the announcement panels


## The opponent plaque (top right, §1.3): every rival with its banner, emblem and name, a tag under them ("Computer (Normal)" for the
## computer, "Player 2" for a person in a hotseat game) and, in a fog game, a "last seen" line (in the name's tooltip when the
## window is under 1600 logical wide). A click-through to its codex entry is the right-click on any of it. Rebuilt whenever
## the viewer or the turn changes (a hotseat handoff shows the next player's rivals).
func _build_opponent_tag() -> void:
	_opponents_key = ""
	_refresh_opponents()


func _refresh_opponents() -> void:
	var hud := map.table()
	var key := ""
	if session != null and session.phase() != GameSession.Phase.INVALID and not session.is_over():
		key = "%d|%s|%d|%s" % [session.get_instance_id(), viewer(), session.turn_number(), str(map.state != null and FogView.active(map.state))]
	if key == _opponents_key:
		_refresh_opponent_labels()
		return
	_opponents_key = key
	for c in opponent_box.get_children():
		opponent_box.remove_child(c)
		c.queue_free()
	opponent_box.visible = false
	hud.opponent_panel.visible = false
	if key.is_empty():
		return
	var eyes := viewer()
	var state := session.state_for(eyes)  # names only, which are public
	if state == null:
		return
	var players := session.players()
	var any_computer := false
	for i in players.size():
		var fid := String(players[i])
		if fid == eyes:
			continue
		var f := state.find_faction(fid)
		var faction_name := f.faction_name if f else "An unknown faction"
		var computer_seat := session.is_computer(fid)
		any_computer = any_computer or computer_seat
		var stack := VBoxContainer.new()
		stack.name = "Seat%d" % (i + 1)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_theme_constant_override("separation", 1)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		opponent_box.add_child(stack)
		var line := HBoxContainer.new()
		line.name = "Line"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 4)
		stack.add_child(line)
		if opponent_box.get_child_count() > 1 or session.human_seats() > 0:
			var vs := Label.new()
			vs.name = "Versus"
			vs.text = "vs"
			vs.custom_minimum_size = Vector2(24, 0)
			vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vs.add_theme_font_size_override("font_size", 15)
			vs.add_theme_color_override("font_color", UiPalette.TEXT_SECONDARY)
			line.add_child(vs)
		var banner := Art.banner_card(fid, 26.0)  # UI-FIT (#237): with its words at the floor, the plaque still clears the system row
		banner.name = "RivalBanner"
		line.add_child(banner)
		var emblem := SeatEmblem.new(i, SeatEmblem.Look.TOKEN, 16.0)
		emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(emblem)
		var name_label := Label.new()
		name_label.name = "OpponentName"
		name_label.text = faction_name
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.add_theme_color_override("font_color", UiPalette.seat_color(i).lightened(0.3))
		name_label.set_meta("seat_help", TooltipText.plain("%s is played by the computer" % faction_name, AISeat.tag_help(faction_name,
			session.computer_level(fid), session.computer_temperament(fid)))
			if computer_seat else TooltipText.plain("%s is played by a person" % faction_name,
				"Player %d, at the same screen: orders stay hidden between turns behind the cover. %s" % [i + 1, RulesCodex.text("hotseat")]))
		if players.size() == 2:  # players, round 3: the way to win stood nowhere on the board
			name_label.set_meta("seat_help", "%s\n\n%s" % [FirstGameGuide.win_text(state, players[1 - i]), String(name_label.get_meta("seat_help"))])
		name_label.tooltip_text = String(name_label.get_meta("seat_help"))
		CodexLink.attach(name_label, "computer_opponent" if computer_seat else "hotseat", open_codex)
		line.add_child(name_label)
		var tag: Label
		if computer_seat:
			tag = VictoryScreen.computer_tag(faction_name, session.computer_level(fid), open_codex, session.computer_temperament(fid))
		else:
			tag = _player_tag(i, faction_name)
		if f != null and f.out_turn > 0:
			_mark_out(name_label, tag, banner, state, f)  # three seats: a rival that is out reads as out
		tag.add_theme_font_size_override("font_size", 15)
		SkinBox.flat_of(tag.get_theme_stylebox("normal")).content_margin_top = 0  # the flat itself, whatever look it wears (12-22)
		SkinBox.flat_of(tag.get_theme_stylebox("normal")).content_margin_bottom = 1
		# The tag and, in a fog game, the "last seen" line share the row under the name (the plaque is 72 px tall at most).
		var under := HBoxContainer.new()
		under.name = "Under"
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		under.add_theme_constant_override("separation", 8)
		stack.add_child(under)
		under.add_child(tag)
		var seen := Label.new()
		seen.name = "LastSeen"
		seen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seen.add_theme_font_size_override("font_size", 15)
		seen.add_theme_color_override("font_color", UiPalette.TEXT_SECONDARY)
		seen.set_meta("rival", fid)
		under.add_child(seen)
	if players.size() >= 3 and opponent_box.get_child_count() > 0:
		opponent_box.add_child(_standings_chip())  # newcomer round 6: who is ahead in a game of three, and do the rivals fight each other
	opponent_box.visible = opponent_box.get_child_count() > 0
	hud.opponent_panel.visible = opponent_box.visible
	CodexLink.attach(hud.opponent_panel, "computer_opponent" if any_computer else "hotseat", open_codex)
	_refresh_opponent_labels()


## Newcomer round 6: the Standings chip at the end of the opponent plaque in a game of three. Its hover (Standings.text, refreshed with the
## plaque's labels) is each faction's land, its gold and the fighters you see of it, who has the most land, the battles you saw or heard of
## between your two rivals, and how a game of three is won; right-click or F1 opens the codex page.
func _standings_chip() -> Button:
	var b := Button.new()
	b.name = "StandingsChip"
	b.text = "Standings"
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", UiPalette.LINK)
	b.add_theme_color_override("font_hover_color", UiPalette.GILT)
	b.pressed.connect(toggle_standings)  # newcomer round 8 (t15): a click shows the standings; the codex stays on right-click or F1
	CodexLink.attach(b, "standings", open_codex)
	return b


## Newcomer round 8 (t15): clicking "Standings" opened the codex page, which said to hover. A click opens (or closes) a small panel under
## the chip with the hover's own words (standings_text), which stays until you click elsewhere or press it again.
func toggle_standings() -> void:
	var chip := opponent_box.get_node_or_null("StandingsChip") as Button
	if chip == null:
		return
	var pop := chip.get_node_or_null("StandingsPanel") as PopupPanel
	if pop != null and pop.visible:
		pop.hide()
		return
	if pop != null and Time.get_ticks_msec() - int(pop.get_meta("hidden_at", -1000)) < 400:
		return  # the click on the chip itself closed it (a click outside a popup closes it): that click meant "close"
	if pop == null:
		pop = PopupPanel.new()
		pop.name = "StandingsPanel"
		pop.set_meta(FactionSkin.OFF_META, true)  # players, round 2 (Clans, t15): the skin's parchment under this panel's own cream words
		pop.popup_hide.connect(func(): pop.set_meta("hidden_at", Time.get_ticks_msec()))
		var style := StyleBoxFlat.new()
		style.bg_color = UiPalette.PANEL_RAISED
		style.border_color = UiPalette.GILT
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		style.set_content_margin_all(14)
		pop.add_theme_stylebox_override("panel", style)
		var label := Label.new()
		label.name = "StandingsText"
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(440, 0)
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
		pop.add_child(label)
		chip.add_child(pop)
	var text := pop.get_node("StandingsText") as Label
	text.text = "Standings, as far as you know\n\n%s\n\nRight-click or F1 for the codex page." % standings_text()
	if not chip.is_inside_tree():
		pop.visible = true  # a screen built off the tree (a test): nothing to place it on
		return
	var at := chip.get_screen_position() + Vector2(0, chip.size.y + 4)
	var plaque := map.table().opponent_panel as Control
	if plaque != null and plaque.is_visible_in_tree():
		at.y = maxf(at.y, plaque.get_screen_position().y + plaque.size.y + 6)  # under the whole plaque, not over its tags
	var width := 472
	var screen := get_viewport().get_visible_rect().size
	at.x = clampf(at.x + chip.size.x - width, 8.0, maxf(8.0, screen.x - width - 8))
	pop.popup(Rect2i(Vector2i(at), Vector2i(width, 0)))


## The standings panel's words while it is open, "" when it is not (a test and a shot read it).
func standings_panel_text() -> String:
	var chip := opponent_box.get_node_or_null("StandingsChip") as Button
	var pop := chip.get_node_or_null("StandingsPanel") as PopupPanel if chip != null else null
	return (pop.get_node("StandingsText") as Label).text if pop != null and pop.visible else ""


## The Standings chip's hover now ("" without a chip).
func standings_text() -> String:
	if session == null or map.state == null:
		return ""
	return Standings.text(map.state, viewer(), session.players(), session.rival_battles(viewer()), session.rival_captures(viewer()))


## Three seats: a rival that is out of the game on the opponent plaque: its name dimmed and struck through, its banner faded, and
## its tag "Out, turn 9", whose tooltip says who took its capital (EliminationRules).
func _mark_out(name_label: Label, tag: Label, banner: Control, state: GameState, f: Faction) -> void:
	var dim := UiPalette.TEXT_SECONDARY
	name_label.add_theme_color_override("font_color", dim)
	name_label.text = strike(f.faction_name)
	banner.modulate = Color(1, 1, 1, 0.35)
	tag.name = "OutTag"
	tag.text = "Out, turn %d" % f.out_turn
	var why := EliminationRules.out_text(state, f.id, f.out_by, 0, 0)
	tag.tooltip_text = CodexLink.with_link(TooltipText.plain("%s are out of the game" % f.faction_name,
		"%s %s" % [why, RulesCodex.text("faction_out")]), "faction_out")
	CodexLink.attach(tag, "faction_out", open_codex)
	name_label.set_meta("seat_help", TooltipText.plain("%s are out of the game" % f.faction_name, why))
	name_label.tooltip_text = String(name_label.get_meta("seat_help"))
	CodexLink.attach(name_label, "faction_out", open_codex)


## `text` struck through (each character followed by a combining long stroke), for a name that is out of the game.
static func strike(text: String) -> String:
	var out := ""
	for c in text:
		out += c + (char(0x0336) if c != " " else "")
	return out


## A person's tag under a rival's name in a hotseat game: "Player 2", in the computer tag's chip.
func _player_tag(seat_index: int, faction_name: String) -> Label:
	var tag := VictoryScreen.computer_tag(faction_name, "normal")
	tag.name = "PlayerTag"
	tag.text = "Player %d" % (seat_index + 1)
	tag.tooltip_text = TooltipText.plain(tag.text, "%s is played by a person at this screen. %s" % [faction_name, RulesCodex.text("hotseat")])
	CodexLink.attach(tag, "hotseat", open_codex)
	return tag


## Every rival's "last seen" line (fog games): shown under the name at 1600 logical width and over, in the name's tooltip below.
func _refresh_opponent_labels() -> void:
	var hud := map.table()
	var chip := opponent_box.get_node_or_null("StandingsChip") as Button
	var standing_rows := {}
	if chip != null:
		var body := Array(standings_text().split("\n")).map(func(l): return TooltipText.wrap_text(String(l)))
		chip.tooltip_text = CodexLink.with_link("Standings, as far as you know\n\n%s" % "\n".join(body), "standings")
		for r in Standings.rows(map.state, viewer(), session.players()):
			standing_rows[String(r.faction)] = r
	var rites := RiteRules.in_play(map.state)  # 12-23: the Ascension's count takes the land win's line
	var land := {}
	if session != null and not session.is_over():
		land = RiteRules.status_line(map.state, viewer()) if rites else LandWin.status_line(map.state, viewer())
	hud.land_label.visible = not land.is_empty()
	if not land.is_empty():
		hud.land_label.text = String(land.text)
		hud.land_label.add_theme_color_override("font_color", UiPalette.NEGATIVE if bool(land.alarm) else UiPalette.GILT)
		var win_codex := RiteRules.CODEX if rites else LandWin.CODEX
		var win_more := "Winning by land"
		var win_text := RulesCodex.text(LandWin.CODEX)
		if rites:
			var count := RiteRules.countdown(map.state, viewer())
			win_more = "The Ascension" if count.is_empty() else String(count.title)
			win_text = RiteRules.rule_text(map.state) if count.is_empty() else String(count.text)
		hud.land_label.tooltip_text = CodexLink.with_link(TooltipText.plain(win_more, win_text), win_codex)
		CodexLink.attach(hud.land_label, win_codex, open_codex)
	hud.fit_opponents()
	for stack in opponent_box.get_children():
		var seen := stack.find_child("LastSeen", true, false) as Label
		var name_label := stack.find_child("OpponentName", true, false) as Label
		if seen == null or name_label == null:
			continue
		var text := _remember_seen(last_seen_text(map.state, viewer(), String(seen.get_meta("rival")), map.fog_memory), String(seen.get_meta("rival")))
		seen.text = text
		seen.visible = not text.is_empty() and not hud.compact
		var tip := String(name_label.get_meta("seat_help", ""))
		if not text.is_empty():
			tip = "%s\n\n%s" % [tip, TooltipText.wrap_text("%s: %s. Under fog of war you see only what your armies and land can see." % [name_label.text, text])]
		var row: Dictionary = standing_rows.get(String(seen.get_meta("rival")), {})
		if not row.is_empty():
			tip = "%s\n\n%s" % [tip, TooltipText.wrap_text("Standing: %s. Hover Standings for everyone." % Standings.short(row))]
		name_label.tooltip_text = tip
		CodexLink.attach(name_label, "computer_opponent" if session != null and session.is_computer(String(seen.get_meta("rival"))) else "hotseat", open_codex)


## viewer -> rival -> the last turn this screen showed the viewer that rival "in sight now".
var _rival_seen := {}


## Newcomer round 17 (t5): a rival "in sight now" on turn 4 was "not seen yet" on turn 5: its army was glimpsed, walked away and left no
## ghost, so the board remembered nothing. The line remembers what it said itself (a loaded game starts that memory again).
func _remember_seen(text: String, rival: String) -> String:
	var mine: Dictionary = _rival_seen.get_or_add(viewer(), {})
	if text == "in sight now":
		mine[rival] = map.state.current_turn
	elif text == "not seen yet" and mine.has(rival):
		return "last seen turn %d" % int(mine[rival])
	return text


## What `viewer` knows of when rival `fid` was last seen (a fog game; "" without fog): "in sight now" while any of their armies
## or land is in clear sight or glimpsed, "last seen turn 6" (the end of turn 6) from the latest sighting remembered, and "not
## seen yet". It reads the viewer's own view and memory, never the truth.
static func last_seen_text(view: GameState, viewer_id: String, rival: String, memory: Dictionary) -> String:
	if view == null or not FogView.active(view) or view.find_faction(rival) == null or view.find_faction(rival).out_turn > 0:
		return ""  # three seats: a rival that is out is not looked for
	var latest := 0
	for a in view.armies:
		if a.owner != rival:
			continue
		var level := String(a.seen.get("level", FogRules.CLEAR)) if FogView.is_stand_in(a) else FogRules.CLEAR
		if level == FogRules.CLEAR or level == FogRules.GLIMPSE:
			return "in sight now"
		latest = maxi(latest, int(a.seen.get("turn", 0)))
	for p in view.provinces:
		if p.owner != rival:
			continue
		var level := FogView.vision_level(view, viewer_id, p.id, memory)
		if level == FogRules.CLEAR or level == FogRules.GLIMPSE:
			return "in sight now"
		latest = maxi(latest, int(memory.get("provinces", {}).get(p.id, {}).get("seen_turn", 0)))
	return "last seen turn %d" % latest if latest > 0 else "not seen yet"


func _hud_button(node_name: String, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(func(): action.call())
	return b


func _build_overlays() -> void:
	# Bottom to top when nothing has been raised yet: victory screen, turn report, battle report,
	# codex, setup errors, quit confirmation.
	victory_screen = VictoryScreen.new()
	victory_screen.new_game_requested.connect(_go_to_new_game)
	victory_screen.title_requested.connect(_go_to_title)
	victory_screen.codex_requested.connect(open_codex)
	victory_screen.add_action("FinalReportButton", "Final turn report",
		"Read the report of the last turn, which ended the game.").pressed.connect(open_turn_report)
	victory_screen.add_action("ViewMapButton", "View the map",
		"Close this and look at the final map. Results (where End turn was) brings this back.").pressed.connect(
			func(): victory_screen.visible = false)
	last_battle_button = victory_screen.add_action("LastBattleButton", "Watch the last battle",
		"Watch the battle that mattered most on the turn that ended the game. This screen comes back when it closes.")
	last_battle_button.pressed.connect(func(): watch_battle(_last_battle()))
	overlays.add_child(victory_screen)

	report_overlay = _report_overlay()

	battle_host = BattleHost.new()  # M3-5: under the report viewer and the codex it opens
	battle_host.rebuild_with = func(e: Dictionary) -> Dictionary: return rebuild_battle_log(session, e)
	battle_host.codex_requested.connect(open_codex)
	battle_host.report_requested.connect(_show_battle_report)
	overlays.add_child(battle_host)

	battle_viewer = BattleReportViewer.new()
	battle_viewer.can_rebuild = true
	battle_viewer.codex_requested.connect(open_codex)
	battle_viewer.closed.connect(_set_battle_audio.bind(false))
	battle_viewer.visibility_changed.connect(_on_battle_viewer_visibility)
	battle_viewer.watch_requested.connect(func(e: Dictionary):
		battle_viewer.close()
		watch_battle(e))
	overlays.add_child(battle_viewer)

	codex = load(CODEX_SCENE).instantiate()
	codex.name = "Codex"
	codex.visible = false
	# The codex panel's default background lets the map show through its text; use the opaque panel.
	var codex_bg := codex.get_node_or_null("Background") as PanelContainer
	if codex_bg:
		codex_bg.add_theme_stylebox_override("panel", UiPalette.panel_style())
	overlays.add_child(codex)

	var e := _overlay("SetupErrors", Vector2(820, 0), 0.55)
	error_overlay = e[0]
	error_title = _label("ErrorTitle", 40, UiPalette.GILT)
	e[1].add_child(error_title)
	error_label = _label("ErrorText", 22, UiPalette.TEXT_PRIMARY)
	e[1].add_child(error_label)
	_overlay_button(_button_row(e[1]), "ErrorTitleButton", "Back to title", _go_to_title, "Go back to the title screen.")

	var q := _overlay("QuitConfirm", Vector2(640, 0))
	quit_overlay = q[0]
	var qtitle := _label("QuitTitle", 30, UiPalette.GILT)
	qtitle.text = "Quit to the title screen?"
	q[1].add_child(qtitle)
	quit_text = _label("QuitText", 20, UiPalette.TEXT_PRIMARY)
	quit_text.text = "This turn has not been saved."
	q[1].add_child(quit_text)
	var qrow := _button_row(q[1])
	_overlay_button(qrow, "KeepPlayingButton", "Keep playing", func(): quit_overlay.visible = false, "Go back to the game.")
	_overlay_button(qrow, "ConfirmQuitButton", "Quit to title", _go_to_title, "Leave this game for the title screen. Continue on the title screen brings back the latest save.")

	_build_empty_turn()
	_build_menu()
	_build_save_dialog()
	_build_help()

	load_screen = LoadScreen.new()
	load_screen.load_requested.connect(_on_load_requested)
	overlays.add_child(load_screen)

	settings_panel = SettingsPanel.new()
	settings_panel.closed.connect(_apply_board_setting)
	overlays.add_child(settings_panel)

	_build_notice()


## The width of the menu's dropdown.
const MENU_W := 340.0


## Menu: Resume, Save game, Load game, Settings, Quit to title.
## Newcomer playtest (12-09, turn 33): Esc with nothing open opened the menu, centred over the board, and the player's next click,
## meant for Crownkeep, landed on "Load game". The menu now drops down under the Menu button that opens it (top right, where the board
## is never clicked), over a lighter dim, and a click anywhere off it closes it and does nothing else: a click meant for the map
## after an Esc can only close the menu. (A delay before the menu took clicks would not have helped: that click came 2 s after the
## Esc.) Esc still opens it with nothing open (UiCancel, §1.4), and closes it again.
func _build_menu() -> void:
	var m := _overlay("GameMenu", Vector2(MENU_W, 0), 0.3)
	menu_overlay = m[0]
	var panel := (m[1] as Control).get_parent() as Control
	var center := panel.get_parent()
	center.remove_child(panel)
	center.name = "CenterUnused"
	center.queue_free()
	var drop := Control.new()  # the dropdown's place: its panel is put under the Menu button each time it opens (_place_menu)
	drop.name = "Drop"
	drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_overlay.add_child(drop)
	drop.add_child(panel)
	panel.add_theme_stylebox_override("panel", UiPalette.panel_style(20))
	(menu_overlay.get_node("Dim") as Control).gui_input.connect(_on_menu_dim_input)
	panel.minimum_size_changed.connect(func(): _place_menu.call_deferred())
	var title := _label("MenuTitle", 34, UiPalette.GILT)
	title.text = "Menu"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m[1].add_child(title)
	menu_text = _label("MenuText", 17, UiPalette.TEXT_SECONDARY)
	menu_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m[1].add_child(menu_text)
	_menu_button(m[1], "ResumeButton", "Resume", close_menu, "Back to the game (Esc).")
	menu_save_button = _menu_button(m[1], "SaveGameButton", "Save game", open_save_dialog, "")
	_menu_button(m[1], "LoadGameButton", "Load game", open_load_screen, "Play on from a saved game instead of this one.")
	_menu_button(m[1], "SettingsButton", "Settings", open_settings, "Window or fullscreen, how big the interface is drawn, and the sound volumes.")
	_menu_button(m[1], "QuitToTitleButton", "Quit to title", _on_quit_requested, "Leave this game for the title screen. You are asked to confirm first.")


## The ? panel (UX-1, §1.3): every key and mouse binding and today's hint text in full, from ControlsHelp (and, on the 3D board,
## the board's own legend text). Filled each time it opens, so a lens key or a game's own lines are there.
func _build_help() -> void:
	var h := _overlay("ControlsHelp", Vector2(860, 0))
	help_overlay = h[0]
	var title := _label("HelpTitle", 30, UiPalette.GILT)
	title.text = "Keys and mouse"
	h[1].add_child(title)
	var scroll := ScrollContainer.new()
	scroll.name = "HelpScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 430)
	h[1].add_child(scroll)
	var body := VBoxContainer.new()
	body.name = "HelpBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	_overlay_button(_button_row(h[1]), "CloseHelpButton", "Close", func(): help_overlay.visible = false, "Close this list (Esc).")


## Opens the ? panel: every key and mouse binding, the how-to, and the board's legend.
func open_controls_help() -> void:
	_bind()
	var body := help_overlay.find_child("HelpBody", true, false) as VBoxContainer
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var lens_keys := []
	for id in map.lens_host.ids():
		lens_keys.append([OS.get_keycode_string(map.lens_host.key_of(id)), map.lens_host.title_of(id)])
	for section in ControlsHelp.sections(lens_keys):
		var head := _label("HelpHeading", 20, UiPalette.GILT)
		head.text = String(section.title)
		body.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 4)
		body.add_child(grid)
		for row in section.rows:
			var keys := _label("HelpKeys", 16, UiPalette.TEXT_PRIMARY)
			keys.text = String(row.keys)
			keys.custom_minimum_size = Vector2(250, 0)
			keys.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			grid.add_child(keys)
			var what := _label("HelpText", 16, UiPalette.TEXT_SECONDARY)
			what.text = String(row.text)
			what.custom_minimum_size = Vector2(500, 0)
			what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(what)
	var legend := _board_legend()
	if not legend.is_empty():
		var head := _label("HelpHeading", 20, UiPalette.GILT)
		head.text = "What the 3D board shows"
		body.add_child(head)
		var text := _label("HelpLegend", 15, UiPalette.TEXT_SECONDARY)
		text.text = legend
		body.add_child(text)
	_raise(help_overlay)


## The 3D board's own legend (what its colours, figures and marks mean), when the board is up; "" on the 2D map.
func _board_legend() -> String:
	if map.board == null or map.board.get("overlay") == null:
		return ""
	return String(map.board.overlay.legend_text())


func _menu_button(box: VBoxContainer, node_name: String, text: String, action: Callable, tooltip: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.tooltip_text = tooltip
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func(): action.call())
	box.add_child(b)
	return b


## The save dialog: a name (empty keeps the timestamped default), what is saved, Cancel and Save.
func _build_save_dialog() -> void:
	var d := _overlay("SaveDialog", Vector2(640, 0))
	save_overlay = d[0]
	var title := _label("SaveTitle", 32, UiPalette.GILT)
	title.text = "Save game"
	d[1].add_child(title)
	save_name_edit = LineEdit.new()
	save_name_edit.name = "SaveNameEdit"
	save_name_edit.custom_minimum_size = Vector2(0, 46)
	save_name_edit.add_theme_font_size_override("font_size", 20)
	save_name_edit.max_length = 60
	save_name_edit.tooltip_text = "Name this save, or leave it empty to name it after the date and time."
	save_name_edit.text_submitted.connect(func(_t: String): confirm_save())
	d[1].add_child(save_name_edit)
	save_note = _label("SaveNote", 17, UiPalette.TEXT_SECONDARY)
	d[1].add_child(save_note)
	save_error = _label("SaveError", 18, UiPalette.NEGATIVE)
	save_error.visible = false
	d[1].add_child(save_error)
	var row := _button_row(d[1])
	_overlay_button(row, "CancelSaveButton", "Cancel", func(): save_overlay.visible = false, "Don't save.")
	_overlay_button(row, "ConfirmSaveButton", "Save", func(): confirm_save(), "Save the game under this name.")


## The notice: a title, a line and OK, under the realm plaque. #290: it hangs where the first-game guide does (MapScreen.add_over_table),
## over the board and the Table and under the map's own panels and every overlay, so a panel opened after it (Settings, the Codex, the
## Rulers panel) covers it. It sat on its own CanvasLayer (15), over the overlays (10), and covered Settings' title and first rows.
func _build_notice() -> void:
	notice_panel = PanelContainer.new()
	notice_panel.name = "Notice"
	notice_panel.set_meta(FactionSkin.NO_CREST_META, true)  # right under the system row (players, round 1)
	notice_panel.set_meta(FactionSkin.NO_FOOT_META, true)  # and right above the guide or a card
	notice_panel.visible = false
	var style := UiPalette.panel_style(16)
	style.border_color = UiPalette.GILT
	notice_panel.add_theme_stylebox_override("panel", style)
	map.add_over_table(notice_panel)
	map.table().hang("notice", notice_panel)  # UX-1: under the realm plaque, inside the board's safe area (TableHud)
	# The title and OK share a row and the text has the whole width under them: the notice lives in the Table's left column (400 px),
	# and a shorter notice leaves the selection card more room under it.
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	notice_panel.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	column.add_child(head)
	notice_title = _label("NoticeTitle", 20, UiPalette.GILT)
	notice_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(notice_title)
	var ok := Button.new()
	ok.name = "NoticeOkButton"
	ok.text = "OK"
	ok.custom_minimum_size = Vector2(96, 32)  # "OK · Esc" or "Got it": the same width, so OK never moves between notices
	ok.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # newcomer round 3: at the top, so a title on two lines doesn't move it
	ok.add_theme_font_size_override("font_size", 16)
	ok.tooltip_text = "Hide this notice."
	ok.pressed.connect(func(): dismiss_turn_start() if _turn_notice else _on_notice_ok())
	notice_watch = Button.new()
	notice_watch.name = "NoticeWatchButton"
	notice_watch.text = "Watch it"
	notice_watch.custom_minimum_size.x = 96
	notice_watch.custom_minimum_size = Vector2(96, 32)
	notice_watch.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	notice_watch.add_theme_font_size_override("font_size", 16)
	notice_watch.add_theme_color_override("font_color", UiPalette.GILT)
	notice_watch.visible = false
	notice_watch.pressed.connect(_on_notice_watch)
	head.add_child(notice_watch)
	head.add_child(ok)
	notice_ok = ok
	notice_label = _label("NoticeText", 17, UiPalette.TEXT_PRIMARY)
	column.add_child(notice_label)
	# Newcomer round 6: the Candlewake's first-turn card (WickPrimer), a line a term, each term a link to its codex page.
	notice_links = RichTextLabel.new()
	notice_links.name = "NoticeLinks"
	notice_links.bbcode_enabled = true
	notice_links.fit_content = true
	notice_links.scroll_active = false
	notice_links.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_links.custom_minimum_size = Vector2(360, 0)
	notice_links.add_theme_font_size_override("normal_font_size", UiPalette.TYPE_FLOOR)
	notice_links.add_theme_constant_override("paragraph_separation", 4)
	notice_links.add_theme_color_override("default_color", UiPalette.TEXT_PRIMARY)
	notice_links.add_theme_color_override("meta_color", UiPalette.LINK)
	notice_links.meta_clicked.connect(func(meta: Variant): open_codex(String(meta)))
	notice_links.meta_hover_started.connect(func(meta: Variant):
		var more := WickPrimer.detail(map.state, session.current_player(), String(meta)) if session != null and _primer_up else ""
		if session != null and not _foe_up.is_empty():
			more = FoePrimer.detail(map.state, session.current_player(), String(_foe_up.seen.faction), String(meta))
		notice_links.tooltip_text = more if not more.is_empty() else notice_links_tip)
	notice_links.meta_hover_ended.connect(func(_meta: Variant): notice_links.tooltip_text = notice_links_tip)
	notice_links_tip = TooltipText.plain("Your people", "Hover an underlined word for its numbers, or click it to open its codex page. Got it hides this card for good; the Codex button in the top bar has every page.")
	notice_links.tooltip_text = notice_links_tip
	notice_links.visible = false
	column.add_child(notice_links)


## The turn report panel in a modal frame with a footer: a hint and a Close button.
func _report_overlay() -> Control:
	# MVP-3 (#177): dim enough that what the box doesn't cover (the card's half-cut lines down its edge) stays quiet.
	var overlay := _overlay_base("ReportOverlay", REPORT_DIM)
	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.custom_minimum_size = Vector2(1040, 760)
	box.add_theme_constant_override("separation", 0)
	center.add_child(box)
	PanelFit.attach(box, center)  # MVP-3 (#177): at 125% the 760 px box is taller than the 720 px viewport: it shrinks to fit
	report_panel = TurnReportPanel.new()
	report_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	report_panel.province_focus_requested.connect(_on_report_focus)
	report_panel.battle_report_requested.connect(func(e: Dictionary): _show_battle_report(e))
	report_panel.codex_requested.connect(open_codex)
	report_panel.watch_again_requested.connect(func(): watch_turn_again())
	report_panel.watch_requested.connect(func(e: Dictionary): watch_battle(e))
	report_panel.watch_battles_requested.connect(func(events: Array): watch_battles(events))
	box.add_child(report_panel)
	var footer := PanelContainer.new()
	footer.name = "Footer"
	var style := StyleBoxFlat.new()
	style.bg_color = TurnReportPanel.BACKGROUND  # matches the report panel, opaque
	style.border_color = UiPalette.PANEL_BORDER
	style.border_width_top = 1
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 12
	style.content_margin_bottom = 16
	footer.add_theme_stylebox_override("panel", style)
	box.add_child(footer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	footer.add_child(row)
	var hint := _label("ReportHint", 16, UiPalette.TEXT_SECONDARY)
	hint.text = "Click a line to see it on the map. Battles have a full report, and ? explains the rule behind a line. Reopen this from Turn report in the system row."
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(hint)
	var close := Button.new()
	close.name = "CloseReportButton"
	close.text = "Close"
	close.custom_minimum_size = Vector2(140, 44)
	close.add_theme_font_size_override("font_size", 20)
	close.tooltip_text = "Close the report and give your orders."
	close.pressed.connect(close_turn_report)
	row.add_child(close)
	return overlay


## A hidden full-screen overlay: a dim backdrop that swallows clicks.
func _overlay_base(node_name: String, dim_alpha: float) -> Control:
	var overlay := Control.new()
	overlay.name = node_name
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, dim_alpha)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	overlays.add_child(overlay)
	return overlay


## An overlay with a centred panel. Returns [overlay, the panel's VBoxContainer].
func _overlay(node_name: String, panel_size: Vector2, dim_alpha: float = 0.6) -> Array:
	var overlay := _overlay_base(node_name, dim_alpha)
	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = panel_size
	panel.add_theme_stylebox_override("panel", UiPalette.panel_style(28))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	return [overlay, box]


func _button_row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	return row


func _overlay_button(row: HBoxContainer, node_name: String, text: String, action: Callable, tooltip: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.tooltip_text = tooltip
	b.custom_minimum_size = Vector2(150, 44)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(func(): action.call())
	row.add_child(b)
	return b


func _label(node_name: String, font_size: int, color: Color) -> Label:
	font_size = maxi(font_size, UiPalette.TYPE_FLOOR)  # UI-FIT (#237): nothing the player reads below the floor
	var l := Label.new()
	l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


# --- the 3D board (M3a.1) ---------------------------------------------------------------------------

## Draws the map as the 3D world ("3d") or the 2D map ("2d"). The 3D board needs a viewport, so outside
## the tree (headless tests that never add the screen) the map stays 2D.
func use_board(kind: String) -> void:
	_bind()
	if kind == "3d" and map.board == null:
		var b := Board3D.new()
		b.cover_check = _board_covered
		map.set_board(b)
	elif kind != "3d" and map.board != null:
		map.set_board(null)


## Maps: the screens draw the map this game is on: the 2D layout (MapLayout), the Codex's forts list (RulesCodex.shown_map) and the
## 3D board, whose land is baked per map (Board3D.use_map): a board built for another map is replaced by one for this map.
func _use_map(map_id: String) -> void:
	RulesCodex.shown_map = MapRegistry.resolve(map_id)
	MapLayout.use_map(map_id)
	if Board3D.active_map == MapRegistry.resolve(map_id):
		return
	Board3D.use_map(map_id)
	if map.board != null:
		map.set_board(null)
		_apply_board_setting()


## Settings "Board" (default 3D), when the screen enters the tree and when the settings close.
func _apply_board_setting() -> void:
	if not is_inside_tree():
		return
	use_board(GameSettings.load_from().board)


## True while the handoff cover or a modal overlay hides the board (it then stops rendering).
func _board_covered() -> bool:
	return handoff.visible or _top_overlay() != null


## If the turn just resolved hasn't been played out for `faction_id` yet, plays it on the 3D board: from
## the start-of-turn state, through the report's events, to the state the map now shows. True if it plays.
## M5-2: the turn as `viewer()` saw it (§2.8, §12.1): from its view at the turn's start (view_before), through its own
## report, to the map it now shows. In a hotseat fog game the playback is silent but for the ambient bed (§2.9).
func _play_on_board(faction_id: String) -> bool:
	_keep_replay()
	if map.board == null or session == null or not can_watch_again():
		return false
	var report := _report()
	if int(_played_for.get(faction_id, 0)) == int(report.turn):
		return false
	_played_for[faction_id] = int(report.turn)
	return _play_turn(report, not session.is_over())  # 12-23, a fresh player: the turn that ends the game always plays, whatever Settings skip


## Ticket 06 (12-17): round 6's player skipped the playback every turn and the game never learned it. After three skips running, one
## notice offers to skip them from now on ("Skip it from now on"; asked once, remembered; Settings has "Skip the turn playback" to undo it,
## and Watch this turn again still plays a turn). With it on, a resolved turn goes straight to its report.
const SKIP_OFFER_AFTER := 3
const SKIP_OFFER_HINT := "skip_playback_offer"
const SKIP_OFFER_TEXT := "You have skipped the last three turn playbacks. Skip them from now on? Each turn then goes straight to its report. Settings, under Turn playback, has \"Skip it\" to change your mind, and Watch this turn again, on the report, still plays a turn."
var _skip_streak := 0
var _notice_offer := ""


## One turn's playback has ended, `skipped` or watched to the end: counts the skips running, and on the third offers (once, ever) to skip
## them from now on. True when the offer was made.
func note_playback(skipped: bool) -> bool:
	if not skipped:
		_skip_streak = 0
		return false
	_skip_streak += 1
	if session != null and session.players().filter(func(fid): return not session.is_computer(String(fid))).size() > 1:
		return false  # one person's "Skip them" took the other's playback away too, unasked (players, round 3, two at one computer)
	if guide_hud.guided() or _skip_streak < SKIP_OFFER_AFTER or GameSettings.hint_seen(SKIP_OFFER_HINT) or GameSettings.load_from().skip_playback:
		return false
	if turn_notice_up():
		return false  # not on top of the turn's news: the next quiet turn
	GameSettings.mark_hint_seen(SKIP_OFFER_HINT)
	_add_notice("Skip playbacks?", SKIP_OFFER_TEXT)
	_notice_offer = "skip_playback"
	notice_watch.text = "Skip them"
	notice_watch.custom_minimum_size.x = 110
	notice_watch.visible = true
	notice_watch.tooltip_text = TooltipText.plain("Skip the turn playback", "From now on each turn goes straight to its report and the map. Settings, under Turn playback, has \"Skip it\" to turn it off again.")
	return true


## The realm plaque and the Magic chip wait for the playback, like the report and the notices do (MapScreen.set_told).
func _tell_as_it_plays(before: GameState) -> void:
	map.set_told(before)
	map.turn_label.text = "Turn %d" % (session.turn_number() - (0 if session.is_over() else 1))
	if research_hud == null:
		return
	research_hud.refresh()
	map.board.playback_finished.connect(func():
		map.set_told(null)
		if session != null:
			map.turn_label.text = "Turn %d" % session.turn_number()
		research_hud.refresh(), CONNECT_ONE_SHOT)


func _play_turn(report: Dictionary, count_skips: bool = false) -> bool:
	var before := session.view_before(viewer())
	if before == null:
		return false
	var hush := _hotseat_fog()
	GameAudio.hush(hush)
	if "stay_on_action" in map.board:
		# Newcomer round 1: the camera goes back where the player left it after the playback. It stayed on the action when the turn
		# took a province of theirs, and newcomer round 3 found it left zoomed in after every loss, with the armies to find again: it
		# goes back every turn now. The loss is in the notice, and the Chronicle's card for it shows the place on the map.
		map.board.set("stay_on_action", false)
	var played: bool = map.board.play_turn(before, report.events, map.state)
	if played:
		_tell_as_it_plays(before)
	if played and count_skips:
		if GameSettings.load_from().skip_playback:
			map.board.skip_playback.call_deferred()  # ticket 06: the player asked for the report at once
		else:
			var tally := {"skipped": false}
			map.board.playback_skipped.connect(func(): tally.skipped = true, CONNECT_ONE_SHOT)
			map.board.playback_finished.connect(func(): note_playback(bool(tally.skipped)), CONNECT_ONE_SHOT)
	if hush and played:
		map.board.playback_finished.connect(func(): GameAudio.hush(false), CONNECT_ONE_SHOT)
	elif hush:
		GameAudio.hush(false)
	return played


## M3a.2: notes the turn the report describes, the first time it is seen after resolving here (a loaded game's last
## turn is not played), for every seat's playback and replays.
func _keep_replay() -> void:
	if session == null or _turn_from < 0:
		return
	var turn := _report_turn()
	if turn > 0 and int(_replay.get("turn", 0)) != turn and _turn_from == turn - 1:
		_replay = {"turn": turn}


## True when the last resolved turn can be played on the 3D board (it resolved while this screen was up).
func can_watch_again() -> bool:
	return map != null and map.board != null and session != null and _report_turn() > 0 \
		and int(_replay.get("turn", 0)) == _report_turn()


## "Watch this turn again" (the turn report's button): closes the report, plays the turn on the board
## once more from its start, and opens the report again when it ends. Returns false when it can't.
func watch_turn_again() -> bool:
	if not can_watch_again():
		return false
	close_turn_report()
	if not _play_turn(_report()):
		open_turn_report()
		return false
	map.board.playback_finished.connect(func():
		if session != null and _report_turn() > 0:
			open_turn_report(), CONNECT_ONE_SHOT)
	return true


## The turn's report is ready to show (with its headline cues after `cue_delay` seconds), after the board's playback when one
## is running: the report host tells its presenter (the modal report opens, then the player's battles auto-watch when Settings
## ask, M3-5).
func _open_report_when_played(cue_delay: float) -> void:
	if map.board != null and map.board.is_playing():
		map.board.playback_finished.connect(func():
			if session != null and _report_turn() > 0:
				report_host.notify_ready(_report_turn(), {"cue_delay": 0.2}), CONNECT_ONE_SHOT)
		return
	report_host.notify_ready(_report_turn(), {"cue_delay": cue_delay})


# --- watching battles (M3-5) ----------------------------------------------------------------------

## Plays `events` (battle events, in report order) in the battle host from events[start], over whatever is
## open (the turn report, which shows again when it closes). "" or why not.
func watch_battles(events: Array, start: int = 0) -> String:
	_bind()
	if session == null or session.phase() == GameSession.Phase.INVALID:
		return "No game is running."
	if handoff.visible:
		return "Battles can't be watched behind the handoff cover."
	var why := battle_host.open(events, start, session, watch_viewer(), map.state)  # M5-2: the viewer's own view
	if why.is_empty():
		_raise(battle_host)
	return why


## Plays one battle of the last report, with the report's other battles that can be watched as its queue.
func watch_battle(event: Dictionary) -> String:
	_bind()
	if session == null:
		return "No game is running."
	var battles := BattleHost.watchable(BattleHost.battles_of(_report().get("events", []), ""), true)  # M5-2: your report's
	for i in battles.size():
		if same_battle(battles[i], event):
			return watch_battles(battles, i)
	return watch_battles([event])


## Whether two battle events are the same battle of the report (copies of it): same text, same provinces.
static func same_battle(a: Dictionary, b: Dictionary) -> bool:
	return String(a.get("text", "")) == String(b.get("text", "")) and Array(a.get("provinces", [])) == Array(b.get("provinces", []))


## Whose side the battle screen takes for its victory and defeat stings: the only person at the table, or
## the player giving orders now in a hotseat game; "" for nobody in particular (watch mode, a finished
## hotseat game).
func watch_viewer() -> String:
	if session == null:
		return ""
	if session.human_seats() == 1:
		for fid in session.players():
			if not session.is_computer(String(fid)):
				return String(fid)
	if session.phase() == GameSession.Phase.ORDERS and not session.is_computer(session.current_player()):
		return session.current_player()
	return ""


## Settings "Watch my battles at the start of each turn": once the new turn's report has opened (after the
## board's playback and any handoff), the player at the controls watches their battles, once per turn.
## Never in watch mode, behind the handoff cover, or when they fought none. True when it started.
func auto_watch() -> bool:
	if session == null or handoff.visible or session.phase() != GameSession.Phase.ORDERS or is_watching():
		return false
	var fid := session.current_player()
	var turn := _report_turn()
	if session.is_computer(fid) or turn <= 0 or int(_auto_watched.get(fid, 0)) >= turn:
		return false
	if not GameSettings.load_from().auto_watch_battles:
		return false
	_auto_watched[fid] = turn
	var mine := BattleHost.watchable(BattleHost.battles_of(_report().get("events", []), fid), true)
	if mine.is_empty():
		return false
	return watch_battles(mine).is_empty()


## Rebuilds the log of a battle of the last turn that isn't kept, from the game record (BattleLog.regenerate),
## and checks it against the battle's report (BattleLog.cross_check). {"log", "errors"}: "log" is {} with the
## plain reason when it can't. The battle host calls this (rebuild_with); the record is a copy, so nothing
## in the game changes.
static func rebuild_battle_log(game_session: GameSession, event: Dictionary) -> Dictionary:
	if game_session == null:
		return {"log": {}, "errors": [BattleHost.NOT_KEPT]}
	var report := game_session.turn_report()
	var k := -1
	var n := 0
	for e in report.events:
		if not GameSession.BATTLE_TYPES.has(String(e.get("type", ""))):
			continue
		if same_battle(e, event):
			k = n
			break
		n += 1
	if k < 0:
		return {"log": {}, "errors": ["This battle isn't in the last turn's report, so its playback can't be rebuilt."]}
	var out := BattleLog.regenerate(game_session.record(), int(report.turn), k)
	if (out.log as Dictionary).is_empty():
		return {"log": {}, "errors": out.errors if not out.errors.is_empty() else [BattleHost.NOT_KEPT]}
	var numbers: Dictionary = event.get("numbers", {})
	if not BattleLog.cross_check(out.log, numbers.get("report", {})).is_empty():
		return {"log": {}, "errors": ["The rebuilt playback doesn't match this battle's report, so it isn't shown."]}
	return {"log": out.log, "errors": []}


# --- 12-23: the Ascension (RiteRules, docs/cloud-run-1223-ending.md) ---------------------------------------------------------------

## The turn start's word on a rite that runs: the war horn when it is a rival's and new, or in its last turn; and, when the announcement
## panels don't tell it (Settings), a notice on those turns. The line under the rivals counts it every turn. Returns the notice's text, or "".
var _rite_noticed := {}


func announce_rite() -> String:
	if session == null or session.phase() != GameSession.Phase.ORDERS or session.is_computer(session.current_player()):
		return ""
	var fid := session.current_player()
	var view := session.state_for(fid)
	var c := RiteRules.countdown(view, fid)
	if c.is_empty():
		return ""
	var key := "%s|%d|%d" % [fid, session.turn_number(), session.get_instance_id()]
	var fresh := int(RiteRules.rite_of(view, String(c.faction)).began) == view.current_turn
	if _rite_noticed.has(key) or not (fresh or int(c.left) == 1):
		return ""
	_rite_noticed[key] = true
	if not bool(c.mine):
		sound_war_horn()
	if _heralded("rite_began"):
		return ""
	_add_notice(String(c.title), String(c.text))
	return String(c.text)
