extends "res://tests/test_case.gd"
## Newcomer round 1 (docs/newcomer/round1.md): the game tells the player what needs them, and refuses bad orders at once.
##   - a province you lose is a notice that stays until you press OK (or end the turn), and heads the turn report;
## Played headless on a real game screen, in the M1 style.

const GAME_SCENE := "res://ui/game_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"


func _screen(s: GameState, players: Array = [CROWN, CLANS]) -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	var session := GameSession.new(s, players, 21)
	assert_eq(game.load_game(SaveGame.make(session, {}, SaveGame.MANUAL, "Test", 0)), "", "the prepared game loads")
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	return game


## A Clans army and a province next to it where nobody stands, made the Crown's: {"state", "army", "province"}.
func _exposed_province() -> Dictionary:
	var s := GameState.new(21)
	for a in s.armies:
		if a.owner != CLANS:
			continue
		for nid in s.find_province(a.location).neighbors:
			var p := s.find_province(String(nid))
			var empty := true
			for b in s.armies:
				if b.location == p.id:
					empty = false
			var capital := false
			for f in s.factions:
				if f.capital == p.id:
					capital = true
			if empty and not capital:
				p.owner = CROWN
				return {"state": s, "army": a.id, "province": p.id}
	return {}


# --- a lost province (item 2) ---------------------------------------------------------------------------------------

func test_a_province_you_lose_is_a_notice_that_stays_and_heads_the_report() -> void:
	var ex := _exposed_province()
	assert_false(ex.is_empty(), "a province next to a Clans army")
	var game := _screen(ex.state)
	var name := (ex.state as GameState).find_province(ex.province).name
	assert_eq(game.session.current_player(), CROWN)
	assert_eq(game.end_turn(), "")
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	assert_eq(game.session.current_player(), CLANS)
	assert_eq(game.session.queue_move(String(ex.army), String(ex.province)), "")
	assert_eq(game.end_turn(), "")
	assert_true(game.handoff.visible, "hotseat: the cover before the Crown's turn")
	assert_false(game.notice_panel.visible, "nothing is said under the cover")
	game.handoff.ready_button.pressed.emit()
	assert_eq(game.session.current_player(), CROWN)
	assert_eq((game.session.state().find_province(ex.province) as Province).owner, CLANS, "the Clans took it")
	assert_true(game.notice_panel.visible, "the notice is up")
	assert_eq(game.notice_title.text, "Province lost")
	assert_true(game.notice_label.text.begins_with("%s was taken by the Clans." % name), game.notice_label.text)
	assert_eq(game.announce_losses(), "", "once per seat and turn")
	game._update_hud()
	assert_true(game.notice_panel.visible, "it stays until OK")
	game.open_turn_report()
	var lost := game.report_panel.lost_box
	assert_true(lost != null, "the turn report names it")
	if lost != null:
		assert_eq(lost.get_index(), 0, "at the very top")
		var line := lost.get_child(0) as Button
		assert_eq(line.text, "Province lost: %s was taken by the Clans." % name)
	game.close_turn_report()
	game.notice_ok.pressed.emit()
	assert_false(game.notice_panel.visible, "OK hides it")
	# The Clans' seat lost nothing: no notice for them.
	assert_eq(game.end_turn(), "")
	game.handoff.ready_button.pressed.emit()
	assert_eq(game.session.current_player(), CLANS)
	assert_false(game.notice_panel.visible, "the taker is told nothing of the kind")
	game.free()
