extends "res://tests/test_case.gd"
## Newcomer round 16: the capital fell to an army seen coming for four turns, and nothing said so. ThreatWatch says "the Clans can reach
## your capital in N turns with about M" two and three turns out: when it speaks, when it keeps quiet, what it may know, how often.

const CROWN := "kingdom"
const CLANS := "beasts"
const GAME_SCENE := "res://ui/game_screen.tscn"
const Fx := preload("res://tests/siege_fixtures.gd")


## The Twin Isle with `n` Tuskers of the Clans at a province `steps` from Crownkeep (their own start 5 away, past the horizon).
func _coming(n: int, steps: int, seed_: int = 5) -> GameState:
	var s := GameState.with_rulers(seed_)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, _at(s, steps), Fx.units("tuskers", n)]))
	return s


func _at(s: GameState, steps: int) -> String:
	var d := FogRules.distances(s, "crownkeep", 5)
	for p in s.provinces:
		if int(d.get(p.id, 99)) == steps and p.owner != CROWN:
			return p.id
	for p in s.provinces:
		if int(d.get(p.id, 99)) == steps:
			return p.id
	return ""


func test_an_army_two_turns_away_that_could_take_the_capital_is_named() -> void:
	for steps in [2, 3]:
		var s := _coming(40, steps)
		var list := ThreatWatch.threats(s, CROWN)
		assert_eq(list.size(), 1, "one rival on the way")
		var t: Dictionary = list[0]
		assert_eq(int(t.turns), steps)
		assert_eq(int(t.fighters), 40)
		assert_eq(String(t.title), "The Clans can reach Crownkeep in %d turns" % steps)
		assert_true(String(t.text).begins_with("The Clans can reach Crownkeep, your capital, in %d turns with about 40 fighters (all of them at " % steps), t.text)
		assert_true(String(t.text).contains("likely loss"), "and what that would mean now: %s" % t.text)
		assert_true(String(t.text).contains("Bring an army home"), "and what can be done: %s" % t.text)


func test_it_keeps_quiet_when_it_should() -> void:
	assert_eq(ThreatWatch.threats(_coming(1, 2), CROWN), [], "a lone fighter is no threat")
	assert_eq(ThreatWatch.threats(_coming(40, 4), CROWN), [], "beyond the horizon")
	assert_eq(ThreatWatch.threats(_coming(40, 1), CROWN), [], "next door is this turn's danger, which has its own line")
	assert_false(Forecast.dangers(_coming(40, 1), CROWN, "crownkeep").is_empty(), "and it does")
	var lost := _coming(40, 2)
	lost.find_province("crownkeep").owner = CLANS
	assert_eq(ThreatWatch.threats(lost, CROWN), [], "no capital left to reach")


func test_the_board_is_not_touched() -> void:
	var s := _coming(40, 2)
	var before := JSON.stringify(s.to_dict())
	ThreatWatch.threats(s, CROWN)
	assert_eq(JSON.stringify(s.to_dict()), before, "a forecast changes nothing")


func test_under_fog_it_knows_only_what_the_viewer_sees() -> void:
	var s := _coming(40, 3)
	s.setup_fog([])
	var at := s.find_army("beasts-9").location
	var view := FogRules.view_state(s, CROWN, {}, {})
	var sees := String(FogRules.sight(s, CROWN).get(at, FogRules.VEILED)) != FogRules.VEILED
	assert_eq(not ThreatWatch.threats(view, CROWN).is_empty(), sees, "named only when it is seen")
	for a in view.armies:
		if a.owner == CLANS:
			a.seen = {"level": FogData.MEMORY, "turn": 1}
	view.current_turn += 1  # another board
	assert_eq(ThreatWatch.threats(view, CROWN), [], "an army only remembered never counts")


func test_it_is_told_once_and_again_when_nearer_or_bigger() -> void:
	var told := {}
	var t := {"rival": CLANS, "turns": 3, "fighters": 20}
	assert_eq(ThreatWatch.news([t], told, 5).size(), 1, "news")
	assert_eq(ThreatWatch.news([t], told, 6).size(), 0, "not twice")
	assert_eq(ThreatWatch.news([{"rival": CLANS, "turns": 3, "fighters": 29}], told, 7).size(), 0, "a few more is not news")
	assert_eq(ThreatWatch.news([{"rival": CLANS, "turns": 3, "fighters": 30}], told, 8).size(), 1, "half as many again is")
	assert_eq(ThreatWatch.news([{"rival": CLANS, "turns": 2, "fighters": 30}], told, 9).size(), 1, "nearer is")
	assert_eq(ThreatWatch.news([], told, 10).size(), 0)
	assert_eq(ThreatWatch.news([{"rival": CLANS, "turns": 2, "fighters": 30}], told, 11).size(), 0, "a turn out of sight doesn't make it news")
	assert_eq(ThreatWatch.news([{"rival": CLANS, "turns": 2, "fighters": 30}], told, 11 + ThreatWatch.FORGET_AFTER + 1).size(), 1, "long gone and back does")


func test_the_turn_start_says_it_and_the_chronicle_keeps_it() -> void:
	var s := _coming(40, 2)
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	assert_eq(game.load_game(SaveGame.make(GameSession.new(s, [CROWN, CLANS], 21), {}, SaveGame.MANUAL, "Test", 0)), "")
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	assert_true(game.notice_panel.visible)
	assert_true(game.notice_title.text.contains("The Clans can reach Crownkeep in 2 turns"), game.notice_title.text)
	assert_true(game.notice_label.text.contains("about 40 fighters"), game.notice_label.text)
	assert_eq(game.announce_threats(), "", "once a turn")
	var needs := ChronicleModel.needs(game.session.state_for(CROWN), CROWN, 0).filter(func(n): return String(n.kind) == "threat")
	assert_eq(needs.size(), 1)
	var item: Dictionary = ChronicleModel.need_items(needs, s, 0)[0]
	assert_eq(String(item.headline), "The Clans can reach Crownkeep in 2 turns")
	assert_eq(String(item.codex), "threat_watch", "its codex entry exists")
	game.free()


## Players, round 5 (Candlewake, t24): 52 of the Crown two turns off, armies of the player's own beside the capital, and not a word.
func test_armies_of_yours_beside_the_capital_do_not_silence_it() -> void:
	var s := _coming(40, 2)
	var i := 0
	for pid in s.find_province("crownkeep").neighbors:
		i += 1
		var p := s.find_province(pid)
		if s.armies.any(func(a): return a.location == pid):
			s.armies = s.armies.filter(func(a): return a.location != pid)
		p.owner = CROWN
		s.armies.append(Fx.army(s, ["kingdom-9%d" % i, CROWN, pid, Fx.units("spearmen", 1)]))
	assert_true(s.deep_copy([]) != null, "fixture: a board a game allows")
	var list := ThreatWatch.threats(s, CROWN)
	assert_eq(list.size(), 1, "still named")
	if list.size() == 1:
		assert_true(String(list[0].text).contains("likely loss"), list[0].text)


func test_every_way_in_can_be_tested_even_past_forts() -> void:
	var s := _coming(40, 2)
	for pid in s.find_province("crownkeep").neighbors:
		Fx.set_fort(s, pid, 1)
	assert_eq(ThreatWatch.threats(s, CROWN).size(), 1)
