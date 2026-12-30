extends "res://tests/test_case.gd"
## 12-22, the owner's ask: "little announcement panels like how the old Total War games work... if something noteworthy happens, I would
## like to see a little modal pop up in the middle of the screen. One big example would be I just researched the Oath of the Forge."
## Herald (which events, what words), HeraldPanel (the one component), HeraldHud (when, for whom) and the setting.

const GAME_SCENE := "res://ui/game_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"


func _state(players: Array = [CROWN, CLANS], flags: Dictionary = {}) -> GameState:
	var all := {"rulers": true, "paths": true, "sieges": true, "magic": true}
	all.merge(flags, true)
	var errors := []
	var s := GameState.create(7, players, all, {}, errors, "noonfork" if players.size() > 2 else "")
	assert_true(s != null, "the game sets up: %s" % ", ".join(errors))
	return s


func _event(type: String, provinces: Array, factions: Array, numbers: Dictionary, cause: String = "") -> Dictionary:
	return {"type": type, "phase": "", "provinces": provinces, "factions": factions, "armies": [], "cause": cause, "numbers": numbers,
		"text": "", "codex": ""}


func _one(s: GameState, viewer: String, e: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var items := Herald.build({"turn": 3, "events": [e]}, s, viewer, opts)
	return items[0] if items.size() == 1 else {}


## A session where `fid` swears `oath` as fast as the rules allow (a full pool), played `turns` turns.
func _sworn_session(fid: String, other: String, oath: String, turns: int, flags: Dictionary = {}) -> GameSession:
	var s := _state([fid, other], flags)
	s.find_faction(fid).research_points = 500
	var plan := []
	for nid in AscensionRules.node_ids(fid):
		if AscensionRules.is_ordinary(nid) and plan.size() < 2 and (AscensionRules.node_data(nid).requires as Array).is_empty():
			plan.append(nid)
	plan.append(oath)
	var session := GameSession.new(s, [fid, other], 7)
	assert_eq(session.queue_research_plan(plan), "")
	for t in turns:
		_turn(session)
	return session


func _turn(session: GameSession) -> void:
	for seat in session.players().size():
		session.end_turn()
		if session.phase() == GameSession.Phase.HANDOFF:
			session.acknowledge_handoff()


func _panels(session: GameSession, viewer: String) -> Array:
	return Herald.build(session.turn_report_for(viewer), session.state_for(viewer), viewer, {"before": session.view_before(viewer)})


# --- what is said ---------------------------------------------------------------------------------------------

func test_the_oath_of_the_forge_says_what_it_unlocked() -> void:
	var session := _sworn_session(CROWN, CLANS, "crown_oath_forge", 3)
	var items := _panels(session, CROWN)
	assert_eq(items.size(), 1)
	var oath: Dictionary = items[0]
	assert_eq(String(oath.title), "The Oath of the Forge is sworn")
	assert_eq(oath.lines, ["Deep Mines: every hills province you own earns 4 more gold.",
		"Next: Living Iron. Knights become Iron Knights. The Iron Colossus joins your roster."])
	assert_eq(String(oath.tier), "major")
	assert_eq(String(oath.image), "oath_sworn")
	assert_eq(String(oath.action), "research")
	assert_eq(String(oath.chronicle), "t3.e%d" % _index(session.turn_report_for(CROWN).events, "oath_sworn"))
	_turn(session)
	var became: Dictionary = _panels(session, CROWN)[0]
	assert_eq(String(became.title), "You are Living Iron")
	assert_eq(became.lines, ["Knights become Iron Knights. The Iron Colossus joins your roster.", "New rule on your land: the Forges."])
	assert_eq(became.portrait, {"unit": "iron_colossus", "faction": CROWN}, "the new unit's painted card is the picture")
	# the rival is told too, in fewer words, and never what the Crown researches in between
	var seen: Dictionary = _panels(session, CLANS)[0]
	assert_eq(String(seen.title), "The Aurel Crown are Living Iron now")
	assert_eq(seen.lines, ["Knights become Iron Knights. The Iron Colossus joins their army."])


func _index(events: Array, type: String) -> int:
	for i in events.size():
		if String(events[i].type) == type:
			return i
	return -1


func test_research_done_is_a_minor_panel_of_ones_own_only() -> void:
	var session := _sworn_session(CROWN, CLANS, "crown_oath_forge", 1)
	var mine := _panels(session, CROWN)
	assert_eq(mine.size(), 1)
	assert_eq(String(mine[0].title), "Drillyard researched")
	assert_eq(mine[0].lines, ["Spearmen +3 maximum hit points.", "Next: Market Charters."], "the queue's next project is named")
	assert_eq(String(mine[0].tier), "minor")
	assert_eq(String(mine[0].action), "", "something is queued: nothing to choose")
	assert_eq(_panels(session, CLANS), [], "a rival's research is its own business, with fog off too")
	assert_eq(Herald.for_mode(mine, "major"), [], "Major only leaves research out")
	assert_eq(Herald.for_mode(mine, "all").size(), 1)
	assert_eq(Herald.for_mode(mine, "off"), [])
	# with nothing queued behind it, the panel offers the research panel
	var s := _state()
	s.find_faction(CROWN).research_points = 50
	var solo := GameSession.new(s, [CROWN, CLANS], 7)
	assert_eq(solo.queue_research("crown_drillyard"), "")
	_turn(solo)
	var alone: Dictionary = _panels(solo, CROWN)[0]
	assert_eq(alone.lines[1], "Unless you choose: Arbalests next.", "nothing is queued: it says what research goes on to by itself")
	assert_eq(String(alone.action), "research")
	assert_eq(String(alone.action_text), "Choose next")


func test_every_path_node_fits_the_panel() -> void:
	var count := 0
	for pair in [[CROWN, CLANS], [CLANS, CROWN], [WAKE, CLANS]]:
		var fid := String(pair[0])
		for side in AscensionRules.branches_for(fid):
			var session := _sworn_session(fid, String(pair[1]), String(AscensionRules.branch_data(side).oath), 0)
			for t in 8:
				_turn(session)
				for viewer in pair:
					for it in _panels(session, String(viewer)):
						count += 1
						assert_true(String(it.title).length() <= 48, "a title is a few words: %s" % String(it.title))
						assert_true((it.lines as Array).size() >= 1 and (it.lines as Array).size() <= Herald.MAX_LINES, "one or two lines: %s" % [it.lines])
						for line in it.lines:
							assert_true(String(line).length() <= Herald.MAX_LINE, "a short line (%d): %s" % [String(line).length(), line])
							assert_false(String(line).contains("{") or String(line).contains("_"), "no raw name: %s" % line)
	assert_true(count >= 40, "panels were read: %d" % count)


func test_an_ordinary_battle_or_province_makes_no_panel() -> void:
	var s := _state()
	var battle := _event("battle", ["rivermarch"], [CROWN, CLANS], {"winner": CROWN, "destroyed": [], "report": {"summary": ""}})
	assert_eq(Herald.build({"turn": 3, "events": [battle]}, s, CROWN), [], "an ordinary win stays in the report")
	var capture := _event("captured", ["rivermarch"], [CROWN, CLANS], {"income": 3, "is_capital": false})
	assert_eq(Herald.build({"turn": 3, "events": [battle, capture]}, s, CROWN), [], "and so does an ordinary province")
	assert_eq(Herald.build({"turn": 3, "events": [capture]}, s, CLANS), [])
	for type in ["income", "recruited", "army_moved", "research_gained", "ruler_healed", "sacrificed"]:
		assert_eq(Herald.build({"turn": 3, "events": [_event(type, [], [CROWN], {})]}, s, CROWN), [], type)


func test_capitals_forts_rulers_and_rivals_out() -> void:
	var s := _state()
	var crown_cap := String(s.find_faction(CROWN).capital)
	var clans_cap := String(s.find_faction(CLANS).capital)
	var cap_name := s.find_province(clans_cap).name
	var took := _one(s, CROWN, _event("captured", [clans_cap], [CROWN, CLANS], {"is_capital": true, "fort_level": 2}))
	assert_eq(String(took.title), "%s is yours" % cap_name)
	assert_eq(took.lines, ["You took the capital of the Thornmane Clans.", "They cannot recruit until they retake it."])
	assert_eq([String(took.tier), String(took.tone), String(took.action), String(took.province)], ["major", "good", "map", clans_cap])
	var lost := _one(s, CLANS, _event("captured", [clans_cap], [CROWN, CLANS], {"is_capital": true}))
	assert_eq(String(lost.title), "%s has fallen" % cap_name)
	assert_eq(lost.lines, ["The Aurel Crown took your capital.", "You cannot recruit until you retake it."])
	assert_eq(String(lost.tone), "bad")
	var fort := _one(s, CROWN, _event("captured", ["rivermarch"], [CROWN, CLANS], {"fort_level": 1, "recruit_from": 6}))
	assert_eq(String(fort.title), "The palisade at Rivermarch is yours")
	assert_eq(fort.lines, ["It recruits for you from turn 6."])
	assert_eq(String(fort.tier), "minor")
	var fort_lost := _one(s, CLANS, _event("captured", ["rivermarch"], [CROWN, CLANS], {"fort_level": 2}))
	assert_eq(String(fort_lost.title), "The keep at Rivermarch is lost")
	assert_eq(String(fort_lost.tier), "major")
	assert_eq(_one(s, CROWN, _event("captured", ["rivermarch"], [CROWN], {"fort_level": 1})), {}, "a fort nobody held is a province like another")
	# a ruler slain: its portrait, the battle's report behind Show me
	var fight := _event("battle", [crown_cap], [CROWN, CLANS], {"winner": CLANS, "destroyed": [], "report": {"summary": "x"}})
	var died := _event("ruler_died", [crown_cap], [CROWN], {"ruler": "aurel_king", "name": "King Corvane I", "successor_turn": 6})
	var mine := Herald.build({"turn": 3, "events": [fight, died]}, s, CROWN)
	assert_eq(mine.size(), 1)
	assert_eq(String(mine[0].title), "King Corvane I has fallen")
	assert_eq(mine[0].lines, ["Your ruler died in battle at %s." % s.find_province(crown_cap).name, "Your successor arrives at the end of turn 6."])
	assert_eq(mine[0].portrait, {"ruler": "aurel_king", "name": "King Corvane I"})
	assert_eq(String(mine[0].action), "battle")
	assert_eq(mine[0].battle, fight)
	var theirs := Herald.build({"turn": 3, "events": [fight, died]}, s, CLANS)[0] as Dictionary
	assert_eq(String(theirs.title), "King Corvane I is slain")
	assert_eq(theirs.lines[0], "The ruler of the Aurel Crown died in battle at %s." % s.find_province(crown_cap).name)
	assert_eq(String(theirs.tone), "good")
	# three seats: the capital's fall is said once, as the rival going out
	var three := _state([CROWN, CLANS, WAKE])
	var wake_cap := String(three.find_faction(WAKE).capital)
	assert_eq(_one(three, CROWN, _event("captured", [wake_cap], [CROWN, WAKE], {"is_capital": true})), {})
	three.find_faction(WAKE).out_turn = 3
	var out := _one(three, CROWN, _event("faction_out", [], [WAKE], {"capital": wake_cap, "by": CROWN, "armies": 2, "provinces": 4}))
	assert_eq(String(out.title), "The Candlewake are out of the game")
	assert_eq(out.lines, ["You took %s. Their armies leave the board." % three.find_province(wake_cap).name, "Now it is you against the Thornmane Clans."])
	var watched := _one(three, CLANS, _event("faction_out", [], [WAKE], {"capital": wake_cap, "by": CROWN}))
	assert_eq(watched.lines[0], "The Aurel Crown took %s. Their lands stand empty." % three.find_province(wake_cap).name)
	assert_eq(_one(three, WAKE, _event("faction_out", [], [WAKE], {"capital": wake_cap, "by": CROWN})), {}, "you are out: the game says so itself")


func test_a_rivals_greater_working_and_the_land_win() -> void:
	var s := _state()
	var greater := ""
	var lesser := ""
	for id in MagicData.SPELLS:
		var sp: Dictionary = MagicData.SPELLS[id]
		if not bool(sp.get("battle", false)) and String(sp.tier) == "III" and greater.is_empty():
			greater = String(id)
		if not bool(sp.get("battle", false)) and String(sp.tier) == "II" and lesser.is_empty():
			lesser = String(id)
	var cast := _one(s, CROWN, _event("ritual_cast", [], [CLANS], {"ritual": greater, "until_turn": 9}))
	assert_eq(String(cast.title), "The Thornmane Clans cast %s" % String(MagicData.SPELLS[greater].name))
	assert_true(String(cast.lines[0]).begins_with("A greater working of "), String(cast.lines[0]))
	assert_true(String(cast.lines[0]).ends_with(", in effect through turn 9."), String(cast.lines[0]))
	assert_eq(String(cast.tier), "major")
	assert_eq(_one(s, CLANS, _event("ritual_cast", [], [CLANS], {"ritual": greater})), {}, "your own casting is no news to you")
	assert_eq(_one(s, CROWN, _event("ritual_cast", [], [CLANS], {"ritual": lesser})), {}, "a lesser ritual stays in the Chronicle")
	# the land win drawing near: the state of the board, handed over by the game screen (Forecast.land_alert)
	var land := Herald.build({"turn": 3, "events": []}, s, CROWN, {"land": {"stage": "close", "mine": false, "faction": CLANS, "title": "", "text": ""}})
	assert_eq(land.size(), 1)
	assert_eq(String(land[0].title), "The Thornmane Clans are close to a win by land")
	assert_eq(land[0].lines, ["They hold %d of %d provinces and need %d." % [LandWin.land(s, CLANS), s.provinces.size(), LandWin.need(s)]])
	assert_eq(String(land[0].tier), "major")
	var own := Herald.build({"turn": 3, "events": []}, s, CROWN, {"land": {"stage": "close", "mine": true, "faction": CROWN}})
	assert_eq(String(own[0].title), "You are close to a win by land")


func test_a_prize_taken_and_any_new_event_is_a_row_of_data() -> void:
	# the neutrals lane's public event (NeutralRules.prize_event), read by its numbers alone: inert until that lane is merged
	var s := _state()
	var e := _event("prize_taken", ["rivermarch"], [CLANS], {"prize": "noonmark", "name": "the Sun-Nail", "gold": 4, "research": 2, "first": true, "guard": true, "turn": 3})
	var seen := _one(s, CROWN, e)
	assert_eq(String(seen.title), "The Sun-Nail falls to the Thornmane Clans")
	assert_eq(seen.lines, ["It pays them 4 gold and 2 research a turn.", "They broke its guard at Rivermarch."])
	assert_eq([String(seen.tier), String(seen.action), String(seen.province)], ["major", "map", "rivermarch"])
	var mine := _one(s, CLANS, e)
	assert_eq(String(mine.title), "The Sun-Nail is yours")
	assert_eq(mine.lines, ["It pays you 4 gold and 2 research a turn.", "You broke its guard at Rivermarch."])
	var quiet := _one(s, CROWN, _event("prize_taken", ["rivermarch"], [CLANS], {"name": "the Sun-Nail", "gold": 4, "guard": false}))
	assert_eq(quiet.lines, ["It pays them 4 gold a turn."], "taken unguarded: one line")
	var lost := _one(s, CROWN, _event("prize_taken", ["rivermarch"], [CLANS, CROWN], {"name": "the Sun-Nail", "gold": 4}))
	assert_eq(String(lost.title), "The Sun-Nail is lost")
	assert_eq(lost.lines, ["The Thornmane Clans took it at Rivermarch."])
	assert_eq(_one(s, CROWN, _event("hold_mended", ["rivermarch"], [], {"kind": "den"})), {}, "a garrison mending is the Chronicle's")
	# a landmark found or taken would be one row: its words from the event's own numbers ({n_name}), its picture named by the event
	var rules: Array = Herald.RULES
	var row := ["landmark_found", "you", "minor", 52, "good", "province_taken", "", "{n_name} discovered", "{n_gives}", "", "map"]
	assert_eq(row.size(), (rules[0] as Array).size(), "a row is eleven cells")
	var f := Herald.fields(_event("landmark_found", ["rivermarch"], [CROWN], {"name": "the Glass Orchard", "gives": "Your mages learn faster here.",
		"picture": "res://assets/ui/paths/path_kingdom.webp"}), "you", {"state": s, "viewer": CROWN, "turn": 3, "events": [], "before": null})
	assert_eq(Herald._fill(String(row[7]), f), "the Glass Orchard discovered")
	assert_eq(Herald._fill(String(row[8]), f), "Your mages learn faster here.")
	assert_eq(String(f.picture), "res://assets/ui/paths/path_kingdom.webp")
	assert_eq(Herald.variant(_event("landmark_found", [], [CLANS, CROWN], {}), {"state": s, "viewer": CROWN}), "lost")
	var panel := HeraldPanel.new()
	panel.present([{"id": "l", "title": "T", "lines": ["L"], "image": "province_taken", "kind": "land", "picture": String(f.picture)}])
	assert_eq(String(panel.art_slot.get_child(0).name), "Picture", "the event's own painting is the panel's picture")
	panel.free()


func test_landmarks_found_and_great_hosts_broken() -> void:
	# the neutrals lane's events (rules/neutral_rules.gd on claude/ascendant-neutrals-1222), read by their numbers alone
	var s := _state()
	var found := _event("landmark_found", ["rivermarch"], [CROWN], {"landmark": "ledger", "name": "a hold's ledger", "how": "battle", "research": 10, "turn": 3})
	var mine := _one(s, CROWN, found)
	assert_eq(String(mine.title), "You found a hold's ledger")
	assert_eq(mine.lines, ["Found at Rivermarch, after the battle there.", "It gives you 10 research, once."])
	assert_eq([String(mine.tier), String(mine.action)], ["major", "map"])
	var theirs := _one(s, CLANS, found)
	assert_eq(String(theirs.title), "The Aurel Crown found a hold's ledger")
	assert_eq(theirs.lines, ["Found at Rivermarch, after the battle there."], "what it paid them is not a second line")
	assert_eq(String(theirs.tier), "minor")
	assert_eq(String(mine.picture), "res://assets/ui/landmarks/ledger.webp", "12-30: the landmark's own picture")
	assert_eq(Herald.LANDMARK_ART % "ledger", "res://assets/ui/landmarks/ledger.webp", "where an accepted one goes")
	var great := _event("host_broken", ["rivermarch"], [CLANS], {"host": "barrow_watch", "name": "the Barrow Watch", "tier": 4, "strongbox": 30, "spoils": true})
	assert_eq(String(_one(s, CLANS, great).title), "You broke the Barrow Watch")
	assert_eq(_one(s, CLANS, great).lines, ["Its strongbox paid you 30 gold."])
	assert_eq(String(_one(s, CROWN, great).title), "The Thornmane Clans broke the Barrow Watch")
	var lesser := _event("host_broken", ["rivermarch"], [CLANS], {"host": "x", "name": "the Ford Guard", "tier": 3, "strongbox": 10})
	assert_eq(_one(s, CLANS, lesser), {}, "a lesser host is a headline in the Chronicle, not a panel")
	for quiet in ["host_grew", "landmark_rested", "hold_mended"]:
		assert_eq(_one(s, CROWN, _event(quiet, ["rivermarch"], [CROWN], {"name": "x"})), {}, "%s is a line at most" % quiet)


func test_a_commander_that_fell_with_its_army() -> void:
	var s := _state()
	var before := s.deep_copy([])
	var led: Army = null
	for a in before.armies:
		if a.owner == CROWN and a.commander != null:
			led = a
	assert_true(led != null, "the Crown starts with a led army")
	var fight := _event("battle", [led.location], [CROWN, CLANS], {"winner": CLANS, "destroyed": [led.id], "report": {"summary": "x"}})
	var mine := Herald.build({"turn": 3, "events": [fight]}, s, CROWN, {"before": before})
	assert_eq(mine.size(), 1)
	assert_eq(String(mine[0].title), "Your %s is slain" % led.commander.type.name)
	assert_true(String(mine[0].lines[0]).ends_with(" was destroyed at %s." % before.find_province(led.location).name), String(mine[0].lines[0]))
	assert_eq([String(mine[0].tier), String(mine[0].action)], ["minor", "battle"])
	var theirs := Herald.build({"turn": 3, "events": [fight]}, s, CLANS, {"before": before})
	assert_eq(String(theirs[0].title), "A rival %s is slain" % led.commander.type.name)
	assert_eq(Herald.build({"turn": 3, "events": [fight]}, s, CROWN), [], "without the turn's start nobody is named")
	led.commander = null
	assert_eq(Herald.build({"turn": 3, "events": [fight]}, s, CROWN, {"before": before}), [], "an army with no commander is an army lost: the report's")


func test_several_in_a_turn_come_most_important_first() -> void:
	var s := _state()
	var clans_cap := String(s.find_faction(CLANS).capital)
	var events := [
		_event("research_done", [], [CROWN], {"node": "crown_drillyard"}),
		_event("captured", ["rivermarch"], [CROWN, CLANS], {"fort_level": 1, "recruit_from": 6}),
		_event("ruler_died", [clans_cap], [CLANS], {"ruler": "fang_chieftain", "name": "Chief Gorrak", "successor_turn": 6}),
		_event("captured", [clans_cap], [CROWN, CLANS], {"is_capital": true}),
	]
	var items := Herald.build({"turn": 3, "events": events}, s, CROWN)
	assert_eq(items.map(func(it): return "%s/%s" % [it.key, it.variant]),
		["captured/capital_taken", "ruler_died/rival", "captured/fort_taken", "research_done/own"])
	assert_eq(Herald.for_mode(items, "major").size(), 2)
	var ids := {}
	for it in items:
		ids[String(it.id)] = true
	assert_eq(ids.size(), 4, "each has its own id")
	for r in Herald.RULES:
		assert_true(["major", "minor"].has(String(r[2])) and ChronicleModel.IMAGES.has(String(r[5])), "a rule names a tier and a painted medallion: %s" % [r])
		assert_true(String(r[6]).is_empty() or GameAudio.new().has_event(String(r[6])), "and only a sound the game has: %s" % String(r[6]))
	assert_true(Herald.covers("major", "ruler_died") and not Herald.covers("major", "research_done") and Herald.covers("all", "research_done"))
	assert_false(Herald.covers("off", "ruler_died"))


func test_under_fog_a_seat_is_told_only_what_its_own_report_holds() -> void:
	var session := _sworn_session(CROWN, CLANS, "crown_oath_forge", 0, {"fog": true})
	var told := []
	for t in 4:
		_turn(session)
		for it in _panels(session, CLANS):
			told.append(it)
			var own_events: Array = session.turn_report_for(CLANS).events
			var at := int(String(it.chronicle).get_slice(".e", 1))
			assert_true(at >= 0 and at < own_events.size() and String(own_events[at].type) == String(it.key), "each panel comes from an event of the seat's own report")
			for line in [it.title] + it.lines:
				assert_false(String(line).contains("Drillyard") or String(line).contains("Market Charters") or String(line).contains("Deep Mines"), "nothing private: %s" % line)
	assert_eq(told.map(func(it): return String(it.key)), ["oath_sworn", "transformed"], "the Oath and the change are public; the research between is not")


# --- the component --------------------------------------------------------------------------------------------

func _items(n: int) -> Array:
	var out := []
	for i in n:
		out.append({"id": "t1.x.%d" % i, "title": "Title %d" % i, "lines": ["One.", "Two.", "Three is never shown."], "image": "research_done",
			"kind": "realm", "action": "map" if i == 0 else "", "action_text": "Show me" if i == 0 else "", "chronicle": "t1.e%d" % i if i < 2 else ""})
	return out


func test_the_panel_shows_one_at_a_time_with_n_of_m_and_skip() -> void:
	var panel := HeraldPanel.new()
	panel.key_guard_ms = 0
	var seen := []
	var done := [0]
	panel.shown.connect(func(it): seen.append(String(it.id)))
	panel.finished.connect(func(): done[0] += 1)
	panel.present(_items(3))
	assert_true(panel.visible)
	assert_eq(panel.title_label.text, "Title 0")
	assert_eq(panel.lines_box.get_child_count(), 2, "title plus two lines at most")
	assert_eq(panel.count_label.text, "1 of 3")
	assert_true(panel.skip_button.visible and panel.skip_button.text == "Skip the rest (2)")
	assert_true(panel.action_button.visible and panel.action_button.text == "Show me")
	assert_true(panel.more_button.visible)
	assert_eq(panel.ok_button.text, "Continue · Enter")
	assert_true(panel.handle_key(KEY_ENTER), "Enter is Continue")
	assert_eq(panel.title_label.text, "Title 1")
	assert_false(panel.action_button.visible, "no action where none applies")
	assert_true(panel.handle_key(KEY_SPACE), "and Space")
	assert_eq(panel.count_label.text, "3 of 3")
	assert_false(panel.skip_button.visible, "nothing left to skip on the last")
	assert_false(panel.more_button.visible)
	assert_eq(panel.ok_button.text, "OK · Enter")
	assert_false(panel.handle_key(KEY_A), "other keys are not its own")
	assert_true(panel.handle_key(KEY_ESCAPE), "and Esc")
	assert_false(panel.visible)
	assert_eq(done[0], 1)
	assert_eq(seen, ["t1.x.0", "t1.x.1", "t1.x.2"])
	assert_false(panel.handle_key(KEY_ENTER), "closed, it takes no key")
	panel.present(_items(3))
	panel.skip_button.pressed.emit()
	assert_false(panel.visible)
	assert_eq(panel.skipped, 2)
	assert_eq(done[0], 2)
	panel.present(_items(1))
	assert_false(panel.count_label.visible, "one alone has no count")
	assert_false(panel.skip_button.visible)
	panel.free()


func test_a_key_pressed_as_the_panel_comes_up_does_not_close_it() -> void:
	var panel := HeraldPanel.new()
	panel.key_guard_ms = 60000
	panel.present(_items(2))
	assert_true(panel.handle_key(KEY_SPACE), "the key is taken (the map under it never sees it)")
	assert_eq(panel.title_label.text, "Title 0", "but the Space that skipped the playback is not this panel's Continue")
	panel.key_guard_ms = 0
	panel.handle_key(KEY_SPACE)
	assert_eq(panel.title_label.text, "Title 1")
	panel.free()


func test_the_panels_buttons_ask_and_close() -> void:
	var panel := HeraldPanel.new()
	var asked := []
	panel.action_requested.connect(func(it): asked.append("action %s" % String(it.id)))
	panel.read_more_requested.connect(func(it): asked.append("more %s" % String(it.id)))
	panel.present(_items(2))
	panel.action_button.pressed.emit()
	assert_false(panel.visible, "Show me closes the panel: the map is the thing to look at")
	panel.present(_items(2))
	panel.more_button.pressed.emit()
	assert_eq(asked, ["action t1.x.0", "more t1.x.0"])
	# the pictures: a painted medallion, or the portrait the panel names
	panel.present([{"id": "a", "title": "T", "lines": ["L"], "image": "oath_sworn", "kind": "realm"}])
	assert_true(panel.art_slot.get_child(0) is NoticeMedallion and (panel.art_slot.get_child(0) as NoticeMedallion).has_art(), "the painted medallion")
	panel.present([{"id": "b", "title": "T", "lines": ["L"], "image": "transformed", "kind": "realm", "portrait": {"unit": "iron_colossus", "faction": CROWN}}])
	assert_true(panel.art_slot.get_child(0) is Art.PortraitCard and panel.art_slot.get_child(0).texture != null, "the new unit's portrait")
	panel.present([{"id": "c", "title": "T", "lines": ["L"], "image": "ruler_fallen", "kind": "rulers", "portrait": {"ruler": "aurel_king", "name": "King Corvane I"}}])
	assert_true(panel.art_slot.get_child(0).ruler)
	panel.free()


# --- on the game screen ---------------------------------------------------------------------------------------

func _game(config: Dictionary = {}) -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	var full := {"players": [CROWN, CLANS], "seed": 21, "paths": true}
	full.merge(config, true)
	game.start_game(full)
	return game


## Gives the Crown a full research pool in the running game (the session's own state, as tests/test_land_alert.gd reaches it).
func _boost(game: GameScreen, points: int) -> void:
	game.session._state.find_faction(CROWN).research_points = points
	game.session._fog_cache = {}
	game.map.state = game.session.state_for(CROWN)


## Ends the turn for every seat (two people: Ready on each cover).
func _play_turn(game: GameScreen, ready: bool = true) -> void:
	for seat in game.session.players().size():
		if game.session.is_computer(game.session.current_player()):
			continue
		game.end_turn()
		if ready and game.handoff.visible:
			game.handoff.ready_button.pressed.emit()


func test_the_panel_comes_after_the_cover_for_the_seat_it_is_for_and_once() -> void:
	HeraldSettings.default_mode = "all"
	var game := _game()
	_boost(game, 50)
	assert_eq(game.research_hud.queue("crown_drillyard"), "")
	game.end_turn()
	game.handoff.ready_button.pressed.emit()  # seat 2 gives its orders
	assert_false(game.herald_hud.is_up(), "nothing to tell before a turn has resolved")
	game.end_turn()  # the turn resolves; the cover for seat 1 is up
	assert_true(game.handoff.visible)
	assert_false(game.herald_hud.is_up(), "never in front of the handover screen")
	assert_eq(game.herald_hud.pending(), [], "and nobody is at the controls to be told")
	game.handoff.ready_button.pressed.emit()
	assert_true(game.herald_hud.is_up(), "seat 1 is told once the cover is gone")
	var panel := game.herald_hud.panel
	assert_eq(panel.title_label.text, "Drillyard researched")
	var over := game.herald_hud.layer.layer
	assert_true(over > game.overlays.layer and over < (game.handoff.get_parent() as CanvasLayer).layer, "over every overlay (the turn's report too), under the cover")
	panel.key_guard_ms = 0
	panel.handle_key(KEY_ENTER)
	assert_false(game.herald_hud.is_up())
	game.announce_turn_start()
	assert_false(game.herald_hud.is_up(), "told once")
	game.end_turn()
	game.handoff.ready_button.pressed.emit()
	assert_false(game.herald_hud.is_up(), "seat 2 is not told seat 1's research")
	game.free()
	HeraldSettings.default_mode = "off"


func test_a_panel_up_at_the_handoff_goes_with_its_seat() -> void:
	HeraldSettings.default_mode = "all"
	var game := _game()
	_boost(game, 50)
	game.research_hud.queue("crown_drillyard")
	_play_turn(game)
	assert_true(game.herald_hud.is_up())
	game.herald_hud.panel.present([])
	game.announce_turn_start()
	game.herald_hud._told = {}
	game.herald_hud.announce()
	assert_true(game.herald_hud.is_up())
	game.end_turn()  # with the panel still up (a test can; a person can't click through it)
	assert_true(game.handoff.visible)
	assert_false(game.herald_hud.is_up(), "nothing of one player's news is left on screen for the next")
	game.free()
	HeraldSettings.default_mode = "off"


func test_the_setting_all_major_only_off_and_the_old_notice() -> void:
	for mode in ["all", "major", "off"]:
		HeraldSettings.default_mode = mode
		var game := _game({"ai": {CLANS: "easy"}})
		_boost(game, 500)
		assert_eq(game.research_hud.queue_plan(["crown_drillyard", "crown_charters", "crown_oath_forge"]), "")
		var titles := []
		for t in 4:
			game.end_turn()
			if game.herald_hud.is_up():
				titles.append_array(game.herald_hud.panel.items.map(func(it): return String(it.title)))
				game.herald_hud.panel.skip_rest()
		var expected := {"all": ["Drillyard researched", "Market Charters researched", "The Oath of the Forge is sworn", "You are Living Iron"],
			"major": ["The Oath of the Forge is sworn", "You are Living Iron"], "off": []}
		assert_eq(titles, expected[mode], "Announcements: %s" % mode)
		# the turn-start notice of the transformation stays down while a panel says it, and is back when the panels are off
		assert_eq(game.notice_title.text.contains("Knights → Iron Knights"), mode == "off", "%s: the notice reads '%s'" % [mode, game.notice_title.text])
		game.free()
	HeraldSettings.default_mode = "off"


func test_show_me_and_read_more_go_there() -> void:
	HeraldSettings.default_mode = "all"
	var game := _game({"ai": {CLANS: "easy"}})
	_boost(game, 50)
	game.research_hud.queue("crown_drillyard")
	game.end_turn()
	var hud := game.herald_hud
	assert_true(hud.is_up())
	assert_eq(hud.panel.action_button.text, "Choose next", "nothing is queued behind Drillyard")
	hud.panel.action_button.pressed.emit()
	assert_false(hud.is_up())
	assert_true(game.research_hud.panel != null and game.research_hud.panel.visible, "Choose next opens the research panel")
	game.research_hud.close_all()
	hud._told = {}
	hud.announce()
	var id := String(hud.panel.current().chronicle)
	hud.panel.more_button.pressed.emit()
	assert_true(game.chronicle_hud.is_open(), "Read more opens the Chronicle")
	assert_true(game.chronicle_hud.items().any(func(it): return String(it.id) == id), "which holds the card it names (%s)" % id)
	hud._on_action({"action": "map", "province": "rivermarch"})
	assert_eq(game.map.selected_army_id, "")
	game.free()
	HeraldSettings.default_mode = "off"


func test_a_loaded_game_does_not_tell_its_last_turn_again() -> void:
	HeraldSettings.default_mode = "all"
	var game := _game({"ai": {CLANS: "easy"}})
	_boost(game, 50)
	game.research_hud.queue("crown_drillyard")
	game.end_turn()
	assert_true(game.herald_hud.is_up())
	game.herald_hud.panel.skip_rest()
	var save := SaveGame.make(game.session, SaveGame.computer_snapshot(game.computer, game.session), "manual", "test", 0)
	var again := load(GAME_SCENE).instantiate() as GameScreen
	assert_eq(again.load_game(JSON.parse_string(JSON.stringify(save))), "")
	assert_false(again.herald_hud.is_up(), "the turn was told before it was saved")
	assert_eq(again.herald_hud.pending(), [])
	game.free()
	again.free()
	HeraldSettings.default_mode = "off"


func test_the_land_win_is_a_panel_instead_of_a_notice() -> void:
	HeraldSettings.default_mode = "major"
	var was_map := Board3D.active_map  # a game of three, on Noonfork, as tests/test_land_alert.gd sets one up
	var was_land: RefCounted = Board3D._terrain
	Board3D.active_map = "noonfork"
	Board3D._terrain = null
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	var s := _state([CROWN, CLANS, WAKE], {"land_win": true})
	for p in s.provinces:
		if LandWin.land(s, CLANS) >= LandWin.need(s) - 1:
			break
		if p.owner.is_empty():
			p.owner = CLANS
			var kept: Array[Army] = []
			for a in s.armies:
				if a.location != p.id:
					kept.append(a)
			s.armies = kept
	var session := GameSession.new(s, [CROWN, CLANS, WAKE], 7, StubBattleResolver.new(), {CLANS: "normal", WAKE: "normal"})
	assert_eq(game.load_game(SaveGame.make(session, SaveGame.computer_snapshot(AISeat.new(session, 7), session), SaveGame.MANUAL, "Land", 0)), "")
	assert_true(game.herald_hud.is_up(), "a rival one province short of the land win is told in the middle of the screen")
	if game.herald_hud.is_up():
		assert_eq(game.herald_hud.panel.title_label.text, "The Thornmane Clans are close to a win by land")
		assert_eq(game.herald_hud.panel.lines_box.get_child_count(), 1)
	assert_false(game.notice_title.text.contains("close to a win"), "and not a second time in the notice: %s" % game.notice_title.text)
	game.free()
	Board3D.active_map = was_map
	Board3D._terrain = was_land
	HeraldSettings.default_mode = "off"


func test_the_settings_panel_has_the_one_setting() -> void:
	var path := "user://herald_settings_test_%d.cfg" % OS.get_process_id()
	var gs := GameSettings.new(path)
	gs.save()
	var panel := SettingsPanel.new()
	panel.open(gs)
	assert_eq(panel.herald_picker.item_count, 3)
	assert_eq([panel.herald_picker.get_item_text(0), panel.herald_picker.get_item_text(1), panel.herald_picker.get_item_text(2)], ["All", "Major only", "Off"])
	assert_eq(panel.herald_picker.selected, Herald.MODES.find(HeraldSettings.default_mode))
	assert_true(panel.set_announcements("major"))
	assert_eq(HeraldSettings.load_from(path).mode, "major", "saved at once")
	assert_eq(GameSettings.load_from(path).window_mode, gs.window_mode, "the other settings are kept")
	assert_false(panel.set_announcements("loud"))
	assert_eq(HeraldSettings.new("user://no_such_file.cfg").mode, HeraldSettings.default_mode)
	panel.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
