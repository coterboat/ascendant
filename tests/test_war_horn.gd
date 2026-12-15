extends "res://tests/test_case.gd"
## The war horn and the ruler's face on its army (owner-approved polish, 2026-12-10, docs/cloud-run-1209.md):
##   - the horn's line: a visible enemy army that outclasses yours and can reach your capital or your ruler's army, with what you see of
##     it (≈ under a glimpse) and yours there; it heads the existing danger notice (no second notice) and explains itself on hover;
##   - it sounds once per threat, again only when the threat grows, and on a siege of your capital; it reads only the viewer's view;
##   - the ruler's face: on your ruler's army's plate and card, with what losing it costs from the succession rule; a rival ruler's
##     only while it is seen, never a remembered ghost.

const CROWN := "kingdom"
const CLANS := "beasts"
const GAME_SCENE := "res://ui/game_screen.tscn"
const MAP_SCENE := "res://ui/map_screen.tscn"
const Fx := preload("res://tests/siege_fixtures.gd")


## Crownkeep (the ruler's army in it) with `n` Tuskers of the Clans next door at Westwatch.
func _threatened(n: int = 30, rulers: bool = true) -> GameState:
	var s := GameState.with_rulers(5) if rulers else GameState.new(5)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", n)]))
	return s


func _screen(s: GameState) -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	var session := GameSession.new(s, [CROWN, CLANS], 21)
	assert_eq(game.load_game(SaveGame.make(session, {}, SaveGame.MANUAL, "Test", 0)), "", "the prepared game loads")
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	return game


func _ours(s: GameState, pid: String) -> int:
	return WarHorn.fighters_at(s, CROWN, pid)


# --- the horn's line ----------------------------------------------------------------------------------

func test_the_line_names_who_how_many_where_and_yours_there() -> void:
	var s := _threatened()
	var list := WarHorn.threats(s, CROWN)
	assert_eq(list.size(), 1, "one threat: the Clans at Westwatch")
	var t: Dictionary = list[0]
	assert_eq(String(t.line), "War horn: the Clans' army 30 can reach Crownkeep and your ruler; yours there %d" % _ours(s, "crownkeep"))
	assert_eq(int(t.fighters), 30)
	assert_false(bool(t.approx), "no fog: the exact number")
	assert_true(WarHorn.threats(s, CLANS).is_empty(), "the Clans hear no horn for an army they outclass")


func test_no_horn_when_yours_are_far_stronger() -> void:
	assert_true(WarHorn.threats(_threatened(1), CROWN).is_empty(), "a lone Tusker never sounds it")


func test_a_ruler_away_from_the_capital_is_named_as_your_ruler() -> void:
	var s := _threatened(0)
	s.armies.erase(s.find_army("beasts-9"))
	var ruler := RulerRules.ruler_army(s, CROWN)
	ruler.location = "westwatch"
	s.find_province("westwatch").owner = CROWN
	var p := s.find_province("westwatch")
	var next := ""
	for nid in p.neighbors:
		if String(nid) != "crownkeep" and not s.armies.any(func(a): return a.location == String(nid)):
			next = String(nid)
			break
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, next, Fx.units("tuskers", 20)]))
	var lines := WarHorn.threats(s, CROWN).map(func(t): return String(t.line))
	assert_true(lines.any(func(l): return l.contains("can reach your ruler at Westwatch; yours there 1")), "%s" % [lines])


func test_under_fog_it_reads_only_the_view_and_says_a_glimpse() -> void:
	var s := _threatened(23)
	s.setup_fog([])
	var view := FogRules.view_state(s, CROWN, {}, {})
	assert_true(FogView.active(view), "a fog view")
	var list := WarHorn.threats(view, CROWN)
	assert_false(list.is_empty(), "the Clans next door are seen")
	var t: Dictionary = list[0]
	var ids := view.armies.map(func(a): return a.id)
	assert_false(ids.has("beasts-9"), "the view holds a stand-in, not the true army")
	var stand_in: Army = null
	for a in view.armies:
		if a.owner == CLANS and a.location == "westwatch":
			stand_in = a
	if String(stand_in.seen.get("level", "")) == FogRules.GLIMPSE:
		assert_true(bool(t.approx), "a glimpse is an estimate")
		assert_true(String(t.line).contains("army ≈%s can reach" % FogView.about(stand_in.seen.total)), "the plate's number: %s" % t.line)
	else:
		assert_true(String(t.line).contains("army 23 can reach"), "clear sight: exact, %s" % t.line)
	# Fog-true: an army the view does not hold can't sound it, whatever the truth is.
	for a in view.armies.filter(func(x): return x.owner != CROWN):
		view.armies.erase(a)
	assert_true(WarHorn.threats(view, CROWN).is_empty(), "nothing seen, no horn")
	# The danger notice reads the view: no truth accessor in ui/war_horn.gd or ui/ruler_face.gd.
	for path in ["res://ui/war_horn.gd", "res://ui/ruler_face.gd"]:
		var text := FileAccess.get_file_as_string(path)
		for truth in ["session.state()", ".turn_report()", ".battle_events()", "FogRules.OBSERVER"]:
			assert_false(text.contains(truth), "%s reads no %s" % [path, truth])


func test_a_glimpse_counts_a_province_pool_once() -> void:
	var s := _threatened(0, false)
	var a := Army.new()
	a.id = "seen-beasts-westwatch"
	a.owner = CLANS
	a.location = "westwatch"
	a.seen = {"level": FogRules.GLIMPSE, "total": {"shown": 25, "low": 22, "high": 28}}
	var b := Army.new()
	b.id = "seen-beasts-westwatch-b"
	b.owner = CLANS
	b.location = "westwatch"
	b.seen = a.seen.duplicate(true)
	s.armies.append(a)
	s.armies.append(b)
	var seen := WarHorn.seen_size(s, [a.id, b.id])
	assert_eq(int(seen.fighters), 25, "one rounded total for the province's pool")
	assert_true(bool(seen.approx))
	assert_eq(int(seen.armies), 2)


# --- once per threat ----------------------------------------------------------------------------------

func test_it_sounds_once_per_threat_and_again_when_it_grows() -> void:
	var sounded := {}
	var t := {"key": "crownkeep|beasts", "fighters": 20}
	assert_true(WarHorn.should_sound([t], sounded), "a new threat sounds")
	assert_false(WarHorn.should_sound([t], sounded), "the same threat next turn: silent")
	assert_false(WarHorn.should_sound([{"key": "crownkeep|beasts", "fighters": 18}], sounded), "smaller: silent")
	assert_true(WarHorn.should_sound([{"key": "crownkeep|beasts", "fighters": 30}], sounded), "it grew: it sounds again")
	assert_true(WarHorn.should_sound([{"key": "crownkeep|beasts", "fighters": 30}, {"key": "westwatch|candlewake", "fighters": 5}], sounded), "a new one sounds")
	assert_false(WarHorn.should_sound([], sounded), "nothing: silent")
	assert_true(sounded.is_empty(), "a threat that went away is forgotten")
	assert_true(WarHorn.should_sound([{"key": "crownkeep|beasts", "fighters": 30}], sounded), "and sounds if it comes back")


func test_the_horn_is_in_audio_json_on_the_effects_bus_with_an_existing_file() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameAudio.MANIFEST_PATH))
	var e: Dictionary = data.events.get(WarHorn.EVENT, {})
	assert_false(e.is_empty(), "war_horn is an event")
	assert_eq(String(e.bus), "SFX", "the Effects volume and mute apply")
	assert_eq(String(e.file), String(data.events.rout_horn.file), "it reuses the rout horn's file (no new audio)")


func test_the_codex_has_the_horn() -> void:
	assert_true(RulesCodex.ENTRIES.has(WarHorn.CODEX))
	assert_true(RulesCodex.text(WarHorn.CODEX).contains("once per threat"))
	assert_true(WarHorn.tooltip().begins_with("War horn"))


# --- on the screen: the danger notice's headline, the sound, the siege -----------------------------------

func test_the_danger_notice_is_headed_by_the_horn_and_sounds_it_once() -> void:
	var audio := GameAudio.new()
	audio.quiet = true
	GameAudio.current = audio
	var game := _screen(_threatened())
	# The load's own turn start already sounded it ("Game loaded · War horn: ..."): start this turn start afresh.
	game._on_notice_ok()
	game._dangers_noticed.clear()
	game._horns_sounded.clear()
	game._horn_turn = ""
	game.horn_plays = 0
	var text := game.announce_dangers()
	assert_false(text.is_empty(), "the danger notice is up")
	assert_true(game.notice_title.text.begins_with("War horn: the Clans' army 30 can reach Crownkeep"), game.notice_title.text)
	assert_false(game.notice_title.text.contains("Danger at"), "one headline, not two notices: %s" % game.notice_title.text)
	assert_true(game.notice_title.tooltip_text.begins_with("War horn"), "the plate explains itself on hover")
	assert_eq(game.notice_title.mouse_filter, Control.MOUSE_FILTER_STOP, "and takes the mouse for it")
	assert_eq(game.horn_plays, 1, "the horn sounded")
	assert_true(audio.history.has(WarHorn.EVENT), "through the game's audio: %s" % [audio.history])
	# The next turn start with the same threat: the notice again, the horn not.
	game._dangers_noticed.clear()
	game._horn_turn = ""
	assert_false(game.announce_dangers().is_empty())
	assert_true(game.notice_title.text.contains("War horn"), "the headline stays the horn's line")
	assert_eq(game.horn_plays, 1, "the same threat does not sound twice")
	# Another notice clears the horn's hover.
	game.show_notice("Game saved", "Saved.")
	assert_eq(game.notice_title.tooltip_text, "", "only the horn's plate has the horn's hover")
	GameAudio.current = null
	audio.free()
	game.free()


func test_a_besieged_capital_sounds_the_horn() -> void:
	var s := GameState.with_sieges(99, {}, {"rulers": false})
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "crownkeep", Fx.units("tuskers", 30), 1]))
	s.next_army_ids = {"kingdom": 20, "beasts": 20}
	var p := s.find_province("crownkeep")
	p.walls = 4
	p.siege_since = 1
	s.current_turn = 2
	var game := _screen(s)
	game._on_notice_ok()
	game._capital_sieges_noticed.clear()
	game._horn_turn = ""
	game.horn_plays = 0
	assert_false(game.announce_capital_siege().is_empty(), "the siege notice is up")
	assert_true(game.notice_title.text.begins_with("Danger at Crownkeep"), game.notice_title.text)
	assert_eq(game.horn_plays, 1, "the siege sounds the horn")
	assert_true(game.notice_title.tooltip_text.begins_with("War horn"), "its headline says why on hover")
	game.announce_dangers()
	assert_eq(game.horn_plays, 1, "once per turn start, siege and danger together")
	game.free()


# --- the ruler's face ----------------------------------------------------------------------------------

func test_your_rulers_army_shows_its_face_with_what_losing_it_costs() -> void:
	var s := GameState.with_rulers(5)
	var ruler := RulerRules.ruler_army(s, CROWN)
	assert_true(RulerFace.shows_face(s, CROWN, ruler))
	assert_false(RulerFace.shows_face(s, CROWN, s.find_army("kingdom-1")), "an army with no ruler has no face")
	var f := s.find_faction(CROWN)
	var next := RulerRules.successor_for(f.ruler_type, f.kept_power, f.ruler_generation)
	var line := RulerFace.loss_line(s, CROWN, ruler)
	assert_true(line.contains(RulerRules.current_name(s, CROWN) + " falls with it"), line)
	assert_true(line.contains("kept power now %d" % f.kept_power), "the kept power lost: %s" % line)
	assert_true(line.contains("at Crownkeep %d turns later with" % next.delay) and line.contains("%d kept power" % next.kept_power),
		"the successor, from the rule: %s" % line)
	# Each kind says its own succession.
	for kind in [["mortal", "is crowned at"], ["undying", "re-forms at"], ["god", "the god returns at"]]:
		for r in RulerData.RULERS:
			if String(r.kind) == kind[0] and String(r.faction) == CROWN:
				f.ruler_type = String(r.id)
				assert_true(RulerFace.loss_line(s, CROWN, ruler).contains(String(kind[1])), "%s: %s" % [kind[0], RulerFace.loss_line(s, CROWN, ruler)])
	assert_true(line.contains("only while Crownkeep holds"), "the capital must hold (crown_successor): %s" % line)


func test_a_rival_ruler_shows_its_face_only_while_seen() -> void:
	var s := GameState.with_rulers(5)
	var theirs := RulerRules.ruler_army(s, CLANS)
	assert_true(RulerFace.shows_face(s, CROWN, theirs), "no fog: seen")
	assert_false(RulerFace.loss_line(s, CROWN, theirs).contains("kept power"), "a rival's kept power is not said")
	theirs.seen = {"level": FogRules.GLIMPSE}
	assert_true(RulerFace.shows_face(s, CROWN, theirs), "glimpsed: seen")
	theirs.seen = {"level": FogData.MEMORY, "turn": 1}
	assert_false(RulerFace.shows_face(s, CROWN, theirs), "a remembered ghost: no face")
	assert_eq(RulerFace.loss_line(s, CROWN, theirs), "")
	# In a fog view, the Clans' ruler far away is not on the view at all.
	var t := GameState.with_rulers(5)
	t.setup_fog([])
	var view := FogRules.view_state(t, CROWN, {}, {})
	for a in view.armies:
		if a.owner == CLANS and a.ruler != null:
			assert_ne(String(a.seen.get("level", "")), "", "a rival ruler on the view is a sighting")
	assert_false(view.armies.any(func(a): return a.owner == CLANS and a.ruler != null and a.location == RulerRules.ruler_army(t, CLANS).location \
		and not FogRules.sight(t, CROWN).has(a.location)), "never one fog hides")


func test_the_map_badge_and_the_card_wear_the_face() -> void:
	var s := GameState.with_rulers(5)
	var ruler := RulerRules.ruler_army(s, CROWN)
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, CROWN)
	var region = map.regions.get(ruler.location)
	var badge: Control = region.army_box.get_node("Army_%s" % ruler.id.validate_node_name())
	assert_true(badge.get_node_or_null("RulerFace") != null, "the face on the badge")
	assert_true(badge.tooltip_text.begins_with(RulerFace.HOVER_TITLE), "its hover leads with the cost")
	var rival := RulerRules.ruler_army(s, CLANS)
	var rbadge: Control = map.regions.get(rival.location).army_box.get_node("Army_%s" % rival.id.validate_node_name())
	assert_true(rbadge.tooltip_text.begins_with(RulerFace.RIVAL_HOVER_TITLE), "a seen rival's: theirs")
	map.select_army(ruler.id)
	var chips := map.details.find_children("Chip_ruler", "", true, false)
	assert_false(chips.is_empty(), "the card's ruler portrait")
	assert_true(String((chips[0] as Control).tooltip_text).begins_with(RulerFace.HOVER_TITLE), "its hover says what losing it costs")
	map.free()
