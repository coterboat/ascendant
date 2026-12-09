extends "res://tests/test_case.gd"
## Newcomer round 1 (docs/newcomer/round1.md): the game tells the player what needs them, and refuses bad orders at once.
##   - a province you lose is a notice that stays until you press OK (or end the turn), and heads the turn report;
##   - the recruit forecast names the army a recruit joins after this turn's marches, and says why it forms a new army;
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


# --- where a recruit goes (item 5) ----------------------------------------------------------------------------------

## A game with rulers where only the Crown's ruler stands at Crownkeep, plus `extra` armies of the Crown there.
func _ruler_alone(extra: int = 0) -> GameState:
	var s := GameState.with_rulers(21)
	var capital := s.find_faction(CROWN).capital
	var ruler: Army = null
	for a in s.armies.duplicate():
		if a.owner != CROWN:
			continue
		if a.ruler != null:
			ruler = a
		else:
			s.armies.erase(a)
	assert_true(ruler != null, "the Crown has a ruler on the map")
	ruler.location = capital
	for i in extra:
		var a := Army.new()
		a.id = "kingdom-%d" % (50 + i)
		a.owner = CROWN
		a.location = capital
		a.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(CROWN), "spearmen"), CROWN))
		s.armies.append(a)
	return s


func test_the_recruit_forecast_says_where_recruits_gather_and_why() -> void:
	var s := _ruler_alone()
	var fc := Forecast.recruit_at(s, CROWN, "spearmen")
	assert_true(fc.ok, fc.reason)
	assert_eq(fc.joins, "")
	assert_true(String(fc.text).contains("they form a new army there. Your ruler travels alone, so recruits never join the ruler's army"), fc.text)
	# An army staying there takes them; one marching out doesn't, and the forecast says so, as the turn does.
	var kept := _ruler_alone(1)
	assert_eq(String(Forecast.recruit_at(kept, CROWN, "spearmen").joins), "kingdom-50")
	var nid := String(kept.find_province(kept.find_faction(CROWN).capital).neighbors[0])
	var away := MoveOrder.new("kingdom-50", nid)
	assert_eq(OrderBook.check_order(kept, CROWN, away, []), {}, "the march is legal")
	var gone := Forecast.recruit_at(kept, CROWN, "spearmen", "", [away])
	assert_eq(gone.joins, "", "the army marching out takes no recruits")
	assert_true(String(gone.text).contains("marches out first (marches come before recruits)"), gone.text)
	var r := TurnResolver.resolve(kept, {CROWN: [away, RecruitOrder.new("spearmen")]}, TurnResolver.seed_for_turn(kept))
	var ev: Array = r.events.filter(func(e): return e.type == "recruited")
	assert_eq(ev.size(), 1)
	assert_true(bool(ev[0].numbers.new_army), "forecast equals result: a new army formed")
	assert_ne(String(ev[0].armies[0]), "kingdom-50")
