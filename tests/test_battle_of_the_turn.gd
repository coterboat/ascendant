extends "res://tests/test_case.gd"
## The battle of the turn (owner-approved polish, 2026-12-10; newcomer round 2: "Battles were text only for me; I saw no fight"):
##   * the pure rule (BattleOfTheTurn.pick): your capital, then your ruler, then your biggest by fighters, then the biggest you only saw;
##     ties to more fighters, then report order; the same report always picks the same battle;
##   * its words (highlight, marker_text): who fought where, who won, the losses on each side; on the last turn, while the ending is held
##     back, no winner, no losses;
##   * the turn report opens on it, above every row (none hidden), with a Watch that asks for that battle; the Chronicle's Read too;
##   * the map's Watch markers: one per battle of the viewer's report, the chosen one marked, a click plays it, none behind the handoff
##     cover, none while the turn plays out on the board (and so none before the last turn's ending), gone once the next turn's report
##     replaces this one;
##   * the codex has the entry.
## On the recorded game whose turn 5 has two battles (tests/test_watch_entry_ui.gd's).

const GAME_SCENE := "res://ui/game_screen.tscn"
const RECORDS := "res://tests/fixtures/main_records.json"
const GAME := "m1_greedy_vs_ai"
const BATTLE_TURN := 5
const BOARD_SIZE := Vector2(1200, 836)
const CROWN := "kingdom"
const CLANS := "beasts"


# --- fixtures -------------------------------------------------------------------------------------

static func _full_record() -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(RECORDS))
	for g in data.games:
		if String(g.name) == GAME:
			return g.record.duplicate(true)
	return {}


func _session(turns: int = BATTLE_TURN) -> GameSession:
	var rec := _full_record()
	rec.history = rec.history.slice(0, turns)
	var loaded := GameSession.from_record(rec)
	assert_eq(loaded.errors, [], "the recorded game loads")
	return loaded.session


func _game(turns: int = BATTLE_TURN) -> GameScreen:
	var session := _session(turns)
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	assert_eq(game.load_game(SaveGame.make(session, {}, SaveGame.MANUAL, "Test", 0)), "", "the game loads")
	return game


## A battle event shaped like the resolver's: `sides` [[faction, name, fighters, lost, ruler?]].
static func _battle(pid: String, sides: Array, winner: String, type: String = "battle") -> Dictionary:
	var srs := []
	var factions := []
	for s in sides:
		factions.append(s[0])
		var sr := {"faction": s[0], "name": s[1], "fighters_start": s[2], "fighters_lost": s[3]}
		if s.size() > 4 and s[4]:
			sr["ruler"] = {"name": "A ruler", "fell": s.size() > 5 and s[5]}
		srs.append(sr)
	return {"type": type, "phase": "battles", "provinces": [pid], "factions": factions, "armies": [], "text": "A battle at %s." % pid,
		"numbers": {"winner": winner, "report": {"sides": srs, "place": "of %s (plains)" % pid}}}


func _flat(s: String) -> String:
	return s.replace("\n", " ")


# --- the rule -------------------------------------------------------------------------------------

func test_the_capital_then_the_ruler_then_the_biggest() -> void:
	var st := GameState.new(7)
	var cap := st.find_faction(CROWN).capital
	var big := _battle("westwatch", [[CROWN, "Aurel Crown", 14, 3], [CLANS, "Thornmane Clans", 12, 12]], CROWN)
	var ruler := _battle("stonegate", [[CROWN, "Aurel Crown", 6, 1, true], [CLANS, "Thornmane Clans", 5, 5]], CROWN)
	var home := _battle(cap, [[CROWN, "Aurel Crown", 3, 3], [CLANS, "Thornmane Clans", 4, 1]], CLANS)
	var events := [big, ruler, home]
	var p := BattleOfTheTurn.pick(events, CROWN, st)
	assert_eq(p.reason, "capital", "a battle at your capital comes first, however small")
	assert_true(p.event == home)
	p = BattleOfTheTurn.pick([big, ruler], CROWN, st)
	assert_eq(p.reason, "ruler", "then one your ruler fought")
	assert_true(p.event == ruler)
	p = BattleOfTheTurn.pick([big, _battle("blackwood", [[CROWN, "Aurel Crown", 4, 0], [CLANS, "Thornmane Clans", 2, 2]], CROWN)], CROWN, st)
	assert_eq(p.reason, "yours")
	assert_true(p.event == big, "then your biggest by fighters")
	assert_eq(p.fighters, 26)
	# The Clans read the same report: the Crown's capital is not theirs, the Crown's ruler is not theirs.
	p = BattleOfTheTurn.pick([big, ruler], CLANS, st)
	assert_eq(p.reason, "yours")
	assert_true(p.event == big, "for the Clans it is just their biggest")
	assert_eq(BattleOfTheTurn.pick([], CROWN, st), {}, "no battle, no pick")
	assert_eq(BattleOfTheTurn.pick([{"type": "moved", "provinces": ["westwatch"]}], CROWN, st), {}, "only battles count")


func test_ties_break_to_more_fighters_then_report_order() -> void:
	var st := GameState.new(7)
	var a := _battle("westwatch", [[CROWN, "Aurel Crown", 5, 1], [CLANS, "Thornmane Clans", 5, 5]], CROWN)
	var b := _battle("stonegate", [[CROWN, "Aurel Crown", 6, 1], [CLANS, "Thornmane Clans", 4, 4]], CROWN)
	var c := _battle("blackwood", [[CROWN, "Aurel Crown", 7, 1], [CLANS, "Thornmane Clans", 4, 4]], CROWN)
	assert_true(BattleOfTheTurn.pick([a, b], CROWN, st).event == a, "ten fighters each: the one listed first")
	assert_true(BattleOfTheTurn.pick([b, a], CROWN, st).event == b, "the report's own order decides")
	assert_true(BattleOfTheTurn.pick([a, b, c], CROWN, st).event == c, "more fighters first")
	for k in 5:
		assert_eq(BattleOfTheTurn.pick([a, b, c], CROWN, st).index, 2, "the same report picks the same battle, every time")


func test_a_battle_you_only_saw_counts_last() -> void:
	var st := GameState.new(7)
	var theirs := _battle("westwatch", [[CLANS, "Thornmane Clans", 30, 3], ["free_holds", "Free Holds", 20, 20]], CLANS)
	var mine := _battle("stonegate", [[CROWN, "Aurel Crown", 2, 0], [CLANS, "Thornmane Clans", 1, 1]], CROWN)
	assert_true(BattleOfTheTurn.pick([theirs, mine], CROWN, st).event == mine, "your own small battle before a big one you only saw")
	var p := BattleOfTheTurn.pick([theirs], CROWN, st)
	assert_eq(p.reason, "seen", "a battle you saw (it is in your own report) counts when you fought none")
	assert_true(_flat(String(BattleOfTheTurn.highlight(p, CROWN, st).why)).contains("you saw it"))
	# Nobody in particular (watch mode, the end of the game): every battle, capitals and rulers first.
	var cap := st.find_faction(CLANS).capital
	var at_cap := _battle(cap, [[CROWN, "Aurel Crown", 3, 3], [CLANS, "Thornmane Clans", 4, 1]], CLANS)
	assert_eq(BattleOfTheTurn.pick([theirs, mine, at_cap], "", st).reason, "capital")
	assert_true(BattleOfTheTurn.pick([theirs, mine], "", st).event == theirs, "for nobody in particular, simply the biggest")


func test_under_fog_the_report_holds_only_the_battles_you_saw() -> void:
	# Battles are shown whole to the sides that fought them and to nobody else (FogData), so a reader's own report, which the pick reads,
	# never holds a battle they didn't see.
	assert_eq(String(FogData.AUDIENCE["battle"].others), "none")
	assert_eq(String(FogData.AUDIENCE["border_battle"].others), "none")


func test_the_highlight_says_who_where_who_won_and_the_losses() -> void:
	var st := GameState.new(7)
	var e := _battle("westwatch", [[CROWN, "Aurel Crown", 14, 3, true, true], [CLANS, "Thornmane Clans", 12, 12]], CROWN)
	var p := BattleOfTheTurn.pick([e], CROWN, st)
	var h := BattleOfTheTurn.highlight(p, CROWN, st)
	assert_eq(h.title, "Battle of the turn: Westwatch")
	assert_eq(h.fought, "Aurel Crown (you) (14 fighters) against Thornmane Clans (12 fighters) fought at Westwatch.")
	assert_eq(h.result, "You won.")
	assert_eq(h.tone, "win")
	assert_eq(h.losses, ["Aurel Crown lost 3 of 14 fighters, and its ruler fell.", "Thornmane Clans lost 12 of 12 fighters."])
	assert_eq(h.province, "westwatch")
	assert_true(_flat(h.tooltip).contains("Every other result is listed below it"), h.tooltip)
	var lost := BattleOfTheTurn.highlight(BattleOfTheTurn.pick([e], CLANS, st), CLANS, st)
	assert_eq(lost.result, "Aurel Crown won: you lost.")
	assert_eq(lost.tone, "loss")
	var border := _battle("westwatch", [[CROWN, "Aurel Crown", 2, 0], [CLANS, "Thornmane Clans", 1, 1]], CROWN, "border_battle")
	border.provinces = ["westwatch", "stonegate"]
	assert_eq(BattleOfTheTurn.place(border, st), "on the border between Westwatch and Stonegate")
	assert_eq(BattleOfTheTurn.place(e, null), "at westwatch", "without a state, the report's own place")
	# A battle without a report (the test rules write none) names the winner by its faction's name, never its id.
	var bare := {"type": "battle", "provinces": ["westwatch"], "factions": [CROWN, CLANS], "numbers": {"winner": CLANS}}
	var hb := BattleOfTheTurn.highlight(BattleOfTheTurn.pick([bare], "", st), "", st)
	assert_eq(hb.result, "%s won." % st.find_faction(CLANS).faction_name)
	assert_false(_flat(hb.tooltip).contains(CLANS), "no raw id: %s" % hb.tooltip)


func test_on_the_last_turn_the_held_ending_names_no_winner() -> void:
	var st := GameState.new(7)
	var cap := st.find_faction(CLANS).capital
	var e := _battle(cap, [[CROWN, "Aurel Crown", 9, 2], [CLANS, "Thornmane Clans", 4, 4]], CROWN)
	var h := BattleOfTheTurn.highlight(BattleOfTheTurn.pick([e], CROWN, st), CROWN, st, true)
	assert_true(h.held)
	assert_eq(h.losses, [], "no losses while the ending is held")
	assert_eq(h.tone, "")
	for k in ["title", "fought", "result", "tooltip", "why"]:
		var t := _flat(String(h[k])).to_lower()
		assert_false(t.contains("won") or t.contains("lost") or t.contains("game over") or t.contains("captured"), "%s gives nothing away: %s" % [k, t])
	assert_eq(h.result, "Watch it to see how it ended.")
	var m := BattleOfTheTurn.marker_text(e, CROWN, st, true, true)
	assert_false(_flat(m.tooltip).to_lower().contains(" won"), "nor does the marker's hover: %s" % m.tooltip)


func test_the_codex_explains_it() -> void:
	assert_true(RulesCodex.ENTRIES.has(BattleOfTheTurn.CODEX))
	var t := RulesCodex.text(BattleOfTheTurn.CODEX)
	for word in ["capital", "ruler", "biggest", "saw", "Watch marker", "next turn starts", "below it", "ending"]:
		assert_true(t.contains(word), "the entry says '%s'" % word)


# --- the report and the Chronicle -------------------------------------------------------------------

func test_the_report_opens_on_it_and_lists_every_row_below() -> void:
	var session := _session()
	assert_eq(session.acknowledge_handoff(), "")
	var battles := session.battle_events()
	assert_eq(battles.size(), 2, "turn 5 had two battles")
	var panel := TurnReportPanel.new()
	panel.show_report(session)
	var viewer := session.current_player()
	var chosen := BattleOfTheTurn.pick(session.turn_report_for(viewer).events, viewer, session.state_for(viewer))
	assert_false(chosen.is_empty())
	assert_true(panel.highlight.visible, "the battle of the turn heads the report")
	var box := panel.highlight.get_parent()
	assert_true(box.get_children().find(panel.highlight) < box.get_children().find(panel.rows_and_notes), "above the rows")
	assert_eq(panel.highlight.title_label.text, BattleOfTheTurn.highlight(chosen, viewer, session.state_for(viewer)).title)
	assert_false(panel.highlight.watch_button.disabled, "its Watch plays it")
	assert_true(panel.highlight.result_label.text.contains("won"), panel.highlight.result_label.text)
	assert_eq(panel.watch_buttons().size(), 2, "every battle keeps its own row and Watch")
	var rows := panel.event_rows().size()
	var want := TurnReportText.rows(session.turn_report_for(viewer).events, session.state_for(viewer), viewer).filter(
		func(r): return String(r.event.get("type", "")) != "game_over").size()
	assert_eq(rows, want, "no row hidden")
	var asked := []
	panel.watch_requested.connect(func(e: Dictionary): asked.append(e))
	panel.highlight.watch_button.pressed.emit()
	assert_eq(asked.size(), 1)
	assert_true(GameScreen.same_battle(asked[0], chosen.event), "the highlight's Watch asks for its own battle")
	var focus := []
	panel.province_focus_requested.connect(func(pid: String): focus.append(pid))
	panel.highlight.map_button.pressed.emit()
	assert_eq(focus, [String(chosen.event.provinces[0])])
	# Held: no winner, and no banner.
	panel.hold_ending = true
	panel.show_report(session)
	assert_eq(panel.highlight.result_label.text, "Watch it to see how it ended.")
	assert_false(panel.highlight.losses_label.visible)
	assert_false(panel.victory_box.visible)
	# A turn with no battle: no highlight.
	panel.hold_ending = false
	panel.show_report_data({"turn": 3, "header": "Turn 3", "events": []})
	assert_false(panel.highlight.visible)
	panel.free()


func test_the_chronicle_opens_on_it_too() -> void:
	var game := _game()
	game.handoff.ready_button.pressed.emit()
	var hud := game.chronicle_hud
	hud.open()
	var col := hud.column
	assert_true(col.highlight.visible, "the Chronicle's Read starts with the battle of the turn")
	assert_eq(col.highlight.get_parent().get_child(0), col.highlight, "at its top")
	var asked := []
	col.watch_requested.connect(func(e: Dictionary): asked.append(e))
	col.highlight.watch_button.pressed.emit()
	assert_eq(asked.size(), 1, "its Watch asks for the battle")
	game.free()


# --- the map's Watch markers ---------------------------------------------------------------------------

func test_every_battle_gets_a_watch_marker_after_the_handoff() -> void:
	var game := _game()
	assert_true(game.handoff.visible)
	assert_eq(game.refresh_watch_markers(), [], "nothing behind the handoff cover")
	game.handoff.ready_button.pressed.emit()
	var list := game.refresh_watch_markers()
	var battles: Array = BattleOfTheTurn.battles(game.session.turn_report_for(game.viewer()).events)
	assert_eq(list.size(), battles.size(), "one marker per battle")
	assert_true(bool(list[0].chosen), "the battle of the turn's first")
	assert_eq(list.filter(func(m): return bool(m.chosen)).size(), 1, "and only it is marked so")
	for m in list:
		var b: Button = game.watch_markers.marker(String(m.province))
		assert_true(b != null, "a marker at %s" % m.province)
		assert_eq(b.text, "Watch")
		assert_false(b.disabled)
		assert_eq(b.mouse_filter, Control.MOUSE_FILTER_STOP, "the marker takes the click")
		assert_true(_flat(b.tooltip_text).contains("Click to watch it play back"), b.tooltip_text)
		assert_true(_flat(b.tooltip_text).contains("won"), "its hover says who won: %s" % b.tooltip_text)
	var first: Button = game.watch_markers.marker(String(list[0].province))
	assert_true(_flat(first.tooltip_text).contains("This is the battle of the turn"))
	first.pressed.emit()
	assert_true(game.battle_host.visible, "a click plays the battle")
	game.battle_host.close()
	game.free()


func test_markers_wait_for_the_board_and_go_with_the_next_turn() -> void:
	var game := _game(BATTLE_TURN - 1)
	game.use_board("3d")
	var b: Board3D = game.map.board
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = BOARD_SIZE
	b.build_now()
	game.handoff.ready_button.pressed.emit()
	assert_eq(game.refresh_watch_markers(), [], "the loaded game's last turn had no battle")
	var rec := _full_record()
	for k in 2:
		var orders := OrderBook.orders_from_dict(rec.history[BATTLE_TURN - 1].orders)
		for o in orders.get(game.session.current_player(), []):
			assert_eq(game.session.queue_order(o), "", "the recorded order is accepted")
		assert_eq(game.end_turn(), "")
		if game.handoff.visible:
			assert_eq(game.refresh_watch_markers(), [], "none behind the cover")
			game.handoff.ready_button.pressed.emit()
	assert_eq(game.session.battle_events().size(), 2, "turn 5's two battles")
	assert_true(b.is_playing(), "the turn plays out on the board")
	assert_eq(game.refresh_watch_markers(), [], "no marker while it plays: it would give the battles away")
	b.skip_playback()
	var list := game.refresh_watch_markers()
	assert_eq(list.size(), 2, "the markers come when it ends")
	assert_true(game.watch_markers.visible)
	# The next turn: both seats end it with no orders; the new report replaces the markers.
	for k in 2:
		assert_eq(game.end_turn(), "")
		if game.handoff.visible:
			game.handoff.ready_button.pressed.emit()
		if b.is_playing():
			assert_eq(game.refresh_watch_markers(), [], "the next turn starts: they go")
			b.skip_playback()
	var after := game.refresh_watch_markers()
	assert_eq(after.size(), BattleOfTheTurn.battles(game.session.turn_report_for(game.viewer()).events).size(), "the new turn's own battles only")
	game.free()


func test_while_the_last_turn_plays_out_nothing_gives_the_ending_away() -> void:
	var game := _game()
	game.handoff.ready_button.pressed.emit()
	assert_false(game.refresh_watch_markers().is_empty(), "the markers stand")
	game._ending_held = true  # as _show_game_over holds the ending while the last turn plays out on the board
	game._update_hud()
	assert_eq(game.refresh_watch_markers(), [], "no marker while the ending is held")
	assert_true(game.report_button.disabled, "the turn report waits for the playback too")
	assert_true(_flat(game.report_button.tooltip_text).contains("plays out on the board first"), game.report_button.tooltip_text)
	game._end_game_over_hold()
	game._update_hud()
	assert_false(game.refresh_watch_markers().is_empty(), "the hold over, they come back")
	assert_false(game.report_button.disabled)
	game.free()
