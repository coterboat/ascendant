extends "res://tests/test_case.gd"
## 12-23 (docs/cloud-run-1223-firstgame.md): the guided first game on the real screens, headless:
## - it is offered on the title and the new game screen, and starts;
## - the guide's card has the first-turn card's place, follows the player's clicks and orders, can be skipped, stopped and brought back;
## - a normal game never has it, and has the first-time hints instead, unless Settings turned them off;
## - a loaded save goes on with the guide where it was; the end shows the farewell card, whose buttons start full games.

const CROWN := "kingdom"
const CLANS := "beasts"


func _game(config: Dictionary) -> GameScreen:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(config)
	return game


func _first(scenario: String = "crown") -> GameScreen:
	var game := _game(FirstGameSetup.config(scenario))
	if game.herald_hud.is_up():
		game.herald_hud.panel.skip_rest()
	game.guide_hud.refresh()
	return game


## A game on a map other than the first bakes that map's land on a worker: let it finish, or the run can't end (tests/test_middle_seat.gd).
func _let_the_land_finish() -> void:
	Board3D.use_map("")
	MapLayout.use_map("")  # the tests after these draw the first map again
	RulesCodex.shown_map = MapRegistry.DEFAULT
	var until := Time.get_ticks_msec() + 120000
	while Board3D._task >= 0 and not WorkerThreadPool.is_task_completed(Board3D._task) and Time.get_ticks_msec() < until:
		RenderingServer.force_sync()
		OS.delay_msec(2)


func test_the_title_and_the_new_game_screen_offer_it() -> void:
	var title := load("res://ui/title_screen.tscn").instantiate() as TitleScreen
	title._bind()
	assert_eq(title.first_game_button.text, String(FirstGameData.MENU.button))
	assert_true(title.first_game_button.get_index() < title.new_game_button.get_index(), "above New game")
	title.first_game_button.pressed.emit()
	var game := title.next_scene as GameScreen
	assert_true(game != null and game.guide_hud.guided(), "it starts the guided game")
	assert_eq(game.session.players(), [CLANS, CROWN], "the Crown sits second: the blue seat, like its banner")
	game.free()
	title.open_new_game()
	assert_eq(title.new_game_screen.guided_buttons.keys(), FirstGameData.SCENARIOS.keys(), "the new game screen has a button for each")
	title.new_game_screen.guided_buttons["crown"].pressed.emit()
	game = title.next_scene as GameScreen
	assert_true(game.guide_hud.guided())
	game.free()
	title.free()
	_let_the_land_finish()


func test_it_opens_with_one_panel_and_one_card() -> void:
	var game := _game(FirstGameSetup.config("crown"))
	assert_true(game.herald_hud.is_up(), "the welcome")
	assert_true(game.herald_hud.panel.title_label.text == String(FirstGameData.WELCOME.crown.title))
	game.herald_hud.panel.advance()
	game.guide_hud.refresh()
	assert_true(game.guide_hud.card.visible)
	assert_eq(game.guide_hud.showing(), "read")
	assert_false(game.research_hud.asks_for_pick(), "the Research button does not nag before its lesson")
	assert_false(game.first_game_guide.visible, "the old first-turn card stays down")
	assert_false(game.notice_up(), "and no notice is up")
	assert_eq(game.map.selected_province_id, "", "the map opens with no card on it")
	assert_false(game.plan_hud.review_on(), "End turn ends the turn")
	game.free()
	_let_the_land_finish()


func test_every_lesson_opens_without_the_old_notices() -> void:
	for scenario in FirstGameData.SCENARIOS:
		var game := _first(scenario)
		assert_eq(game.guide_hud.showing(), "read", "%s: the guide speaks" % scenario)
		assert_false(game.notice_up(), "%s: and nobody else does" % scenario)
		game.free()
	_let_the_land_finish()


func test_the_card_follows_the_player_and_can_be_skipped_stopped_and_brought_back() -> void:
	var game := _first()
	var hud := game.guide_hud
	game.map.select_army("kingdom-1")
	hud.refresh()
	assert_eq(hud.showing(), "march")
	assert_eq(game.map.queue_move("kingdom-1", "millbrook"), "")
	assert_eq(hud.showing(), "seal", "an order refreshes the card by itself")
	hud.card.stop_pressed.emit()
	assert_eq(hud.showing(), "")
	assert_true(hud.card.resume_button.visible and not hud.card.say_label.visible, "stopped, only the way back is left")
	hud.card.resume_pressed.emit()
	assert_eq(hud.showing(), "seal")
	hud.card.skip_pressed.emit()
	assert_ne(hud.showing(), "seal")
	assert_eq(game.end_turn(), "")
	hud.refresh()
	assert_eq(hud.showing(), "result")
	assert_false(game.chronicle_hud.is_open(), "the Chronicle waits to be opened")
	assert_false(hud.card.more_label.visible)
	hud.card.why_button.pressed.emit()
	assert_true(hud.card.more_label.visible, "Why? says why, on the card")
	hud.card.page_button.pressed.emit()
	assert_true(game.codex.visible, "and the page is one more click")
	game.free()
	_let_the_land_finish()


func test_a_normal_game_has_no_guide_and_the_hints_instead() -> void:
	GameSettings.mark_hint_seen(GameSettings.HINT_FIRST_GAME)
	var config := {"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "easy"}, "rulers": true, "officers": true, "healing": MendData.default_rules()}
	var game := _game(config)
	assert_false(game.guide_hud.guided())
	assert_false(game.guide_hud.card.visible)
	game.notice_panel.visible = false
	var army := game.map.state.find_army("kingdom-1")
	army.units[0].current_hp = 1
	army.units[1].current_hp = 1
	assert_eq(GuideHints.tell(game), "wounded")
	assert_true(game.notice_up() and game.notice_title.text == String(FirstGameData.HINTS.wounded.title))
	assert_eq(GuideHints.tell(game), "", "never over another notice")
	game.dismiss_turn_start()
	assert_eq(GuideHints.tell(game), "", "and once only")
	GameSettings.reset_hint("first_wounded")
	GameSettings.set_hints_on(false)
	assert_eq(GuideHints.tell(game), "", "off is off")
	GameSettings.set_hints_on(true)
	assert_eq(GuideHints.tell(game), "wounded")
	GameSettings.reset_hint("first_wounded")
	GameSettings.reset_hint(GameSettings.HINT_FIRST_GAME)
	game.free()


func test_a_loaded_save_goes_on_with_the_guide() -> void:
	var game := _first()
	game.map.select_army("kingdom-1")
	game.guide_hud.refresh()
	assert_eq(game.map.queue_move("kingdom-1", "millbrook"), "")
	assert_eq(game.end_turn(), "")
	game.guide_hud.refresh()
	game.guide_hud.skip_step()
	var save := SaveGame.make(game.session, SaveGame.computer_snapshot(game.computer, game.session), SaveGame.MANUAL, "Lesson", 0)
	var again := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	again.autosave_enabled = false
	assert_eq(again.load_game(save), "")
	assert_true(again.guide_hud.guided(), "the save knows it is the lesson")
	again.guide_hud.refresh()
	assert_true(again.guide_hud.script_.settled("march") and again.guide_hud.script_.settled("result"), "what was done and skipped stays so")
	assert_eq(again.guide_hud.showing(), "hire")
	again.free()
	game.free()
	_let_the_land_finish()


func test_the_end_shows_the_factions_and_starts_a_full_game() -> void:
	var game := _first()
	game.guide_hud.ended({"winner": CROWN})
	var card := game.guide_hud.farewell
	assert_true(card.visible)
	assert_eq(card.play_buttons.keys(), ["kingdom", "beasts", "candlewake"], "a full game as any of the three")
	assert_true(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "the first full game needs no first-turn card")
	for fid in card.play_buttons:
		var config := NewGameScreen.full_game_config(fid)
		assert_eq(config.players[0], fid)
		assert_false(config.ai.has(fid), "%s is the person's" % fid)
		assert_true(GameScreen.starting_state(config) != null, "%s: a legal game" % fid)
	card.results_button.pressed.emit()
	assert_false(card.visible, "the results are under it")
	GameSettings.reset_hint(GameSettings.HINT_FIRST_GAME)
	game.free()
	_let_the_land_finish()


func test_a_tag_never_hangs_on_the_button_beside_the_one_it_means() -> void:
	var march := Rect2(100, 440, 110, 40)
	assert_false(GuideHud.beside(march, [march]), "alone on its row")
	assert_false(GuideHud.beside(march, [march, Rect2(400, 500, 180, 40)]), "the row below is out of the way")
	assert_true(GuideHud.beside(march, [march, Rect2(400, 440, 180, 40)]), "Cancel muster stands between March and the tag: the ring alone, then")


func test_the_pointers_tag_stays_on_the_screen() -> void:
	var screen := Vector2(1280, 720)
	var tag := Vector2(130, 32)
	for ring in [Rect2(0, 0, 90, 40), Rect2(1200, 0, 80, 40), Rect2(1100, 660, 180, 58), Rect2(10, 300, 90, 36), Rect2(0, 0, 1280, 720)]:
		for clear_of in [Rect2(), Rect2(80, 200, 400, 460)]:
			var at := GuidePointer.tag_spot(ring, tag, screen, clear_of)
			assert_true(Rect2(Vector2.ZERO, screen).encloses(Rect2(at, tag)) or ring.size == screen, "%s, clear of %s: %s" % [ring, clear_of, at])
