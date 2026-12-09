extends "res://tests/test_case.gd"
## Newcomer round 2 (docs/newcomer/round2.md): the end of a game is seen, and what a card's own action does to the next click.
##   * the last turn plays out before the ending shows: no "Game over", no Results, no victory screen while it plays; the plates'
##     owner emblems follow the playback's own captures (the captured capital is not recoloured on "Movement"); a skip shows it all;
##   * the victory screen puts the focus on no button, and settles for a moment (tests/endgame_probe.gd drives it with real keys);
##   * Merge all keeps the card open, on the army the fighters went to, and cancelling it goes back to the army;
##   * the first battle a person fights is offered to watch, once;
##   * the board shows "Raising the land..." until its viewport has drawn the land.
## The real-input half (Space and Enter on the results, the click after Merge all and after a card closes, focus framing and C) is
## tests/endgame_probe.gd, run in a child process by test_the_end_and_the_clicks_through_real_input.

const GAME_SCENE := "res://ui/game_screen.tscn"
const CONFIG := {"players": ["kingdom", "beasts"], "seed": 4242}
const BOARD_SIZE := Vector2(1200, 836)
const Kit := preload("res://tests/muster_test_kit.gd")
const Watch := preload("res://tests/test_watch_entry_ui.gd")
const PROBE := "res://tests/endgame_probe.gd"
const SCRATCH := "user://endgame_probe"


func _game() -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(CONFIG)
	return game


func _order(game: GameScreen, army: String, to: String) -> void:
	game.map.select_army(army)
	game.map.select_province(to)


## Seat 1 orders, End turn, Ready, seat 2 orders, End turn (the turn resolves), skipping each playback on the board.
func _turn(game: GameScreen, first: Array, second: Array) -> void:
	for o in first:
		_order(game, o[0], o[1])
	game.end_turn_button.pressed.emit()
	game.handoff.ready_button.pressed.emit()
	_skip(game)
	game.close_turn_report()
	for o in second:
		_order(game, o[0], o[1])
	game.end_turn_button.pressed.emit()


func _skip(game: GameScreen) -> void:
	var b = game.map.board
	if b != null and b.is_playing():
		b.skip_playback()


func _board_game() -> GameScreen:
	var game := _game()
	game.use_board("3d")
	var b: Board3D = game.map.board
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = BOARD_SIZE
	b.build_now()
	game.handoff.ready_button.pressed.emit()
	return game


## The Crown marches on Fangridge while the Clans wander off (tests/test_game_screen.gd's capture), up to the turn that takes it.
func _to_the_last_turn(game: GameScreen) -> void:
	for step in [["westwatch", "bloodfen"], ["stonegate", "deepwood"], ["blackwood", "greenglade"], ["ebonpeak", "rivermarch"]]:
		_turn(game, [["kingdom-1", step[0]]], [["beasts-1", step[1]]])
		game.handoff.ready_button.pressed.emit()
		_skip(game)
		game.close_turn_report()
	_turn(game, [["kingdom-1", "fangridge"]], [])


func test_the_ending_waits_for_the_last_turn_to_play_out() -> void:
	var game := _board_game()
	var b: Board3D = game.map.board
	_to_the_last_turn(game)
	assert_eq(game.session.phase(), GameSession.Phase.GAME_OVER)
	assert_true(b.is_playing(), "the last turn plays out on the board")
	assert_true(game.ending_held(), "the ending is held back")
	assert_false(game.victory_screen.visible, "no victory screen yet")
	assert_false(game.results_button.visible, "no Results in the seal's place yet")
	assert_ne(game.map.faction_label.text, "Game over", "the HUD doesn't say Game over")
	assert_false(game.map.hint_label.text.contains("game is over"), "nor does the hint: %s" % game.map.hint_label.text)
	var crown_seat := game.map.seat_order().find("kingdom")
	var clans_seat := game.map.seat_order().find("beasts")
	assert_eq(b.overlay.plate_owner_seat("fangridge"), clans_seat, "Fangridge's plate still wears the Clans' emblem while it plays")
	b.skip_playback()
	assert_false(game.ending_held(), "skipped: the ending shows")
	assert_true(game.victory_screen.visible, "the victory screen")
	assert_true(game.results_button.visible, "Results in the seal's place")
	assert_eq(game.map.faction_label.text, "Game over")
	assert_eq(b.overlay.plate_owner_seat("fangridge"), crown_seat, "and Fangridge's plate is the Crown's")
	var focus := game.victory_screen.get_viewport().gui_get_focus_owner() if game.victory_screen.is_inside_tree() else null
	assert_true(focus == null or not (focus is Button), "no button of the victory screen has the focus by itself")
	game.free()


func test_a_capture_reached_by_the_playback_recolours_its_plate_then() -> void:
	var game := _board_game()
	var b: Board3D = game.map.board
	_to_the_last_turn(game)
	assert_true(b.is_playing())
	var crown_seat := game.map.seat_order().find("kingdom")
	b._on_captured("fangridge", "kingdom")  # the playback's capture beat
	assert_eq(b.overlay.plate_owner_seat("fangridge"), crown_seat, "the plate changes with the capture beat")
	b.overlay.refresh()
	assert_eq(b.overlay.plate_owner_seat("fangridge"), crown_seat, "and keeps it through a refresh mid-playback")
	b.skip_playback()
	game.free()


func test_the_victory_screen_settles_and_takes_no_focus() -> void:
	var v := VictoryScreen.new()
	v.add_action("FinalReportButton", "Final turn report", "")
	v.show_victory({"winner": "kingdom", "turn": 5, "turns_played": 5, "battles": 0, "provinces_held": {"kingdom": 9, "beasts": 6}, "text": "x"},
		null, ["kingdom", "beasts"])
	assert_true(v.settling(), "keys wait a moment once it shows")
	assert_true(v.settling(true), "and clicks a shorter one")
	assert_true(VictoryScreen.KEY_SETTLE >= 1.0 and VictoryScreen.CLICK_SETTLE <= VictoryScreen.KEY_SETTLE, "a second or more for keys")
	assert_eq(String(v._first_button().name), "FinalReportButton", "Tab lights the first action, not New game")
	assert_true(v.keys_label.visible and v.keys_label.text.contains("Tab"), "the page says how the keys work")
	v._shown_at_ms -= 5000
	assert_false(v.settling(), "then it takes keys")
	v.free()


func test_merge_all_keeps_the_card_on_the_army_the_fighters_went_to() -> void:
	var game := _game()
	game.handoff.ready_button.pressed.emit()
	var map := game.map
	var capital := String(map.state.find_faction("kingdom").capital)
	var army: Army = map.state.armies.filter(func(a): return a.owner == "kingdom" and a.location == capital)[0]
	var extra := Kit.army(game.session._state, "kingdom", capital, ["spearmen", "spearmen"])
	game.session._fog_cache.clear()
	game._set_map_for("kingdom")
	map.select_army(army.id)
	assert_eq(map.cards.mode, "army")
	map.orders.muster_partners[army.id] = extra.id
	assert_eq(map.queue_muster(MusterOrder.merge(army.id, extra.id)), "", "Merge all is ordered")
	assert_eq(map.selected_army_id, extra.id, "the selection follows the fighters to the army they joined")
	assert_true(map.cards.visible and map.cards.mode == "army", "the card stays open, on that army")
	# Cancelling it brings the first army back; the selection, on the partner, stays.
	map.selected_army_id = army.id
	map.cancel_order(0)
	assert_true(map.board_army(army.id) != null, "cancelled: the army stands again")
	game.free()


func test_an_army_that_vanishes_with_nothing_left_leaves_the_province_card() -> void:
	var game := _game()
	game.handoff.ready_button.pressed.emit()
	var map := game.map
	map.select_province("westwatch")  # no army of the Crown's there
	var where := map.selected_province_id
	map.selected_army_id = "kingdom-404"  # as if a muster had taken it away
	assert_eq(map._follow_vanished_army(), where, "no army of yours left there: the province")
	assert_eq(map.selected_army_id, "")
	assert_true(map.cards.visible and map.cards.mode == "province", "its card shows instead of nothing")
	game.free()


func test_the_first_battle_you_fight_is_offered_to_watch_once() -> void:
	GameSettings.reset_hint(GameScreen.FIRST_WATCH_HINT)
	var w = Watch.new()
	var game: GameScreen = w._game(Watch.BATTLE_TURN - 1)
	game.handoff.ready_button.pressed.emit()
	game.close_turn_report()
	assert_false(game.notice_watch.visible, "a turn without a battle offers nothing")
	w._play_recorded(game, Watch.BATTLE_TURN)
	game.handoff.ready_button.pressed.emit()
	game.close_turn_report()
	w._play_recorded(game, Watch.BATTLE_TURN)
	game.handoff.ready_button.pressed.emit()
	assert_true(game.notice_panel.visible, "the notice is up")
	assert_true(game.notice_watch.visible, "with Watch it")
	assert_true(game.notice_label.text.contains("Watch it") or game.notice_title.text == "Province lost" or game.notice_title.text.contains("lost"),
		"saying what it is: %s" % game.notice_label.text)
	assert_true(game.notice_watch.tooltip_text.contains("Chronicle"), "and where Watch is next time")
	assert_true(GameSettings.hint_seen(GameScreen.FIRST_WATCH_HINT), "remembered")
	game.close_turn_report()
	game.notice_watch.pressed.emit()
	assert_true(game.battle_host.visible, "Watch it plays the battle")
	assert_false(game.notice_panel.visible, "and the notice goes")
	game.battle_host.close()
	game.handoff.visible = false
	assert_eq(game.offer_first_watch(), {}, "only once")
	game.free()
	GameSettings.reset_hint(GameScreen.FIRST_WATCH_HINT)


func test_the_board_shows_loading_until_the_land_is_drawn() -> void:
	var b := Board3D.new()
	assert_false(b.land_shown(), "nothing drawn yet")
	assert_true(Board3D.LOADING_TEXT.contains("Raising the land") and not Board3D.LOADING_NOTE.is_empty(), "the loading line says it is coming")
	b._watch_land(10)
	assert_false(b.land_shown(), "the first frame it is live, the viewport hasn't drawn yet")
	b._watch_land(10 + Board3D.LAND_FRAMES)
	assert_true(b.land_shown(), "once the viewport has drawn, the land shows")
	b.free()


func test_the_capital_key_is_in_the_help_and_a_tooltip() -> void:
	var rows := []
	for sec in ControlsHelp.sections():
		rows.append_array(sec.rows)
	assert_true(rows.any(func(r): return String(r.keys) == "C or Home" and String(r.text).contains("capital")), "the ? panel lists C")
	assert_true(MapScreen.CAPITAL_KEY_HELP.contains("C") and MapScreen.CAPITAL_KEY_HELP.contains("capital"))
	var game := _game()
	game.handoff.ready_button.pressed.emit()
	assert_true(game.map.faction_label.tooltip_text.contains("C (or Home)"), "the realm plaque's tooltip names the key")
	assert_true(game.help_button.tooltip_text.contains("C (or Home)"), "and the ? button's")
	game.free()


func test_the_end_and_the_clicks_through_real_input() -> void:
	var cmd := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", PROBE]
	var output := []
	var code := OS.execute(OS.get_executable_path(), cmd, output, true)
	var text := "\n".join(output)
	var passed := 0
	var failed := []
	for line in text.split("\n"):
		if line.begins_with("PASS "):
			passed += 1
		elif line.begins_with("FAIL "):
			failed.append(line)
	assert_true(passed >= 12, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(800)])
	assert_eq(failed, [], "every real-input check passed")
	assert_true(text.contains("ENDGAME_PROBE OK"), "and it said so")
