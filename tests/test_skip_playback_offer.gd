extends "res://tests/test_case.gd"
## Ticket 06 (12-17): round 6's player skipped the turn playback every turn and the game never learned it. After three skips running the
## game offers, once, to skip them from now on (a notice with "Skip them"); Settings has the switch to undo it; the setting is
## remembered. (The movement part of a playback is capped at 4 s at 1x: tests/test_armies3d.gd.)

const GAME_SCENE := "res://ui/game_screen.tscn"
const VS_COMPUTER := {"players": ["kingdom", "beasts"], "seed": 4242, "ai": {"beasts": "normal"}}


func _game() -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(VS_COMPUTER)
	return game


func _fresh() -> void:
	GameSettings.reset_hint(GameScreen.SKIP_OFFER_HINT)
	var gs := GameSettings.load_from()
	gs.skip_playback = false
	gs.save()


func test_the_setting_is_off_by_default_and_remembered() -> void:
	var path := "user://test_skip_%d_%d.cfg" % [Time.get_ticks_usec(), randi()]
	assert_false(GameSettings.load_from(path).skip_playback, "off by default")
	var gs := GameSettings.load_from(path)
	gs.skip_playback = true
	assert_eq(gs.save(), "")
	assert_true(GameSettings.load_from(path).skip_playback, "saved and read back")
	var panel := SettingsPanel.new()
	panel.open(GameSettings.load_from(path))
	assert_true(panel.skip_toggle.button_pressed, "the panel shows it ticked")
	panel.set_skip_playback(false)
	assert_false(GameSettings.load_from(path).skip_playback, "unticking saves at once")
	assert_true(panel.skip_toggle.tooltip_text.replace("\n", " ").contains("Watch this turn again"), "and says what it does")
	panel.free()
	DirAccess.remove_absolute(path)


func test_three_skips_running_offer_it_once_and_a_watched_turn_starts_the_count_again() -> void:
	_fresh()
	var game := _game()
	assert_false(game.note_playback(true), "one skip")
	assert_false(game.note_playback(true), "two skips")
	assert_false(game.note_playback(false), "a turn watched to the end")
	assert_false(game.note_playback(true), "the count began again: one")
	assert_false(game.note_playback(true), "two")
	assert_true(game.note_playback(true), "three running: the offer")
	assert_true(game.notice_up(), "as a notice")
	assert_eq(game.notice_watch.text, "Skip them", "with its button")
	assert_true(game.notice_watch.visible)
	assert_true(game.notice_label.text.contains("Settings"), "that says where to undo it: %s" % game.notice_label.text)
	game.free()


func test_the_offer_is_made_once_ever_and_its_button_turns_the_playback_off() -> void:
	_fresh()
	var game := _game()
	for i in 3:
		game.note_playback(true)
	game._on_notice_watch()
	assert_true(GameSettings.load_from().skip_playback, "the button sets the setting")
	assert_false(game.notice_up(), "and closes the notice")
	assert_eq(game.notice_watch.text, "Watch it", "the button goes back to its other use")
	var gs := GameSettings.load_from()
	gs.skip_playback = false
	gs.save()
	for i in 6:
		assert_false(game.note_playback(true), "never offered again, however many skips")
	game.free()
	_fresh()


func test_nothing_is_offered_when_it_is_already_on() -> void:
	_fresh()
	var gs := GameSettings.load_from()
	gs.skip_playback = true
	gs.save()
	var game := _game()
	for i in 4:
		assert_false(game.note_playback(true))
	game.free()
	_fresh()
