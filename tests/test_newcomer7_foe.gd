extends "res://tests/test_case.gd"
## Newcomer round 7 (docs/newcomer/round7.md: the Crown against the Candlewake computer, "fighting them felt like fighting any other
## faction with odd unit names"). Facing the Candlewake:
##   1. first contact: the card (FoePrimer) when a person not playing them first sees their army or land, fog-true, once a game, linked
##      to the codex, with a "Fighting the Candlewake" page;
##   2. their mechanics, visible within fog: a seen army's flame on its card and plate hover ("flame unknown" and why when glimpsed),
##      the Wake on a province's hover, and their rituals and rising dead in your report when you saw where they happened;
##   3. the march forecast and the danger line each name their scenario at their head;
##   4. a merge's emptied army is said on the merge's line, and a ruler lost in battle is a notice the turn it falls;
##   5. the mage's recruit hover says its reason once; a trait's hover names the units as they are called now.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const GAME_SCENE := "res://ui/game_screen.tscn"
const ALL := {"rulers": true, "paths": true, "magic": true, "sieges": true}


func _create(seats: Array, flags: Dictionary = ALL) -> GameState:
	var errors := []
	var s := GameState.create(31, seats, flags, {}, errors)
	assert_eq(errors, [], "%s builds" % [seats])
	return s


func _game(config: Dictionary) -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(config)
	return game


func _wake_army(s: GameState) -> Army:
	for a in s.armies:
		if a.owner == WAKE and a.ruler == null:
			return a
	return null


func _crown_army(s: GameState) -> Army:
	for a in s.armies:
		if a.owner == CROWN and a.ruler == null:
			return a
	return null


# --- 1. first contact -----------------------------------------------------------------------------

func test_the_card_says_how_they_fight_and_how_to_beat_them_in_the_rules_numbers() -> void:
	var s := _create([CROWN, WAKE])
	assert_true(FoePrimer.applies(s, CROWN), "the Crown face a faction that keeps a flame")
	assert_false(FoePrimer.applies(s, WAKE), "the Candlewake themselves have their own card")
	assert_false(FoePrimer.applies(_create([CROWN, CLANS]), CROWN), "nobody keeps a flame: no card")
	var lines := FoePrimer.lines(s, CROWN, WAKE)
	var by := {}
	for l in lines:
		by[String(l.term)] = String(l.text)
		assert_true(RulesCodex.ENTRIES.has(String(l.key)), "%s links a codex page that exists (%s)" % [l.term, l.key])
	for term in ["Their flame", "To beat them", "Their harbours", "The Wake", "Their rituals", "The dead rise"]:
		assert_true(by.has(term), "a line for %s: %s" % [term, by.keys()])
	assert_true(String(by.get("Their flame", "")).contains("from 0 to %d" % WickRules.base_cap(WAKE)) and String(by.get("Their flame", "")).contains("hits harder")
		and String(by.get("Their flame", "")).contains("gutters"), String(by.get("Their flame", "")))
	assert_true(String(by.get("To beat them", "")).contains("cold") and String(by.get("To beat them", "")).contains("wait outside their harbours"),
		String(by.get("To beat them", "")))
	assert_true(String(by.get("The Wake", "")).contains("after %d turns" % MarkRules.threshold(s, WAKE, 2))
		and String(by.get("The Wake", "")).contains("Deep Wake") and String(by.get("The Wake", "")).contains("every %d turns" % int(MarkRules.risen_rule(s, WAKE).every)),
		"the Wake's numbers are the rules': %s" % by.get("The Wake", ""))
	assert_true(String(by.get("Their rituals", "")).contains("Kindle") and String(by.get("Their rituals", "")).contains("Candlemass"), String(by.get("Their rituals", "")))
	var bb := FoePrimer.bbcode(s, CROWN, WAKE)
	assert_true(bb.contains("[url=%s]" % FoePrimer.CODEX), "it links the whole page")
	assert_eq(String(RulesCodex.entry(FoePrimer.CODEX).get("title", "")), "Fighting the Candlewake")
	assert_true(RulesCodex.shown_for(FoePrimer.CODEX, [CROWN, WAKE]) and not RulesCodex.shown_for(FoePrimer.CODEX, [CROWN, CLANS]),
		"the page is in the codex of a game with the Candlewake only")
	assert_eq(FoePrimer.title(s, WAKE), "First contact: the Candlewake")


func test_first_contact_is_fog_true() -> void:
	var s := _create([CROWN, WAKE], {"rulers": true, "fog": true})
	var start := FogRules.view_state(s, CROWN)
	assert_eq(FoePrimer.sighting(start, CROWN), {}, "on turn 1 the Crown see nothing of the Candlewake")
	assert_eq(FoePrimer.first_contact(start, null, CROWN), {}, "so no card")
	var a := _wake_army(s)
	a.location = "thornvale"  # two steps from Crownkeep's fort: glimpsed
	var now := FogRules.view_state(s, CROWN)
	var seen := FoePrimer.sighting(now, CROWN)
	assert_eq([String(seen.get("faction", "")), String(seen.get("province", "")), String(seen.get("what", ""))], [WAKE, "thornvale", "army"],
		"a glimpsed army is a sighting")
	assert_eq(FoePrimer.first_contact(now, start, CROWN).get("province", ""), "thornvale", "the first time: contact")
	assert_eq(FoePrimer.first_contact(now, now, CROWN), {}, "seen the turn before already: not first contact")
	assert_true(FoePrimer.seen_line(now, seen).contains("Thornvale"), FoePrimer.seen_line(now, seen))


func test_the_card_shows_once_in_a_game_and_links_its_page() -> void:
	GameSettings.mark_hint_seen(WickPrimer.HINT)
	var game := _game({"players": [CROWN, WAKE], "seed": 31, "ai": {WAKE: "normal"}, "rulers": true})
	if game.notice_panel.visible and not game.foe_card_up():
		game._on_notice_ok()  # anything else up first: the card waits for it
	assert_true(game.foe_card_up(), "without fog the Candlewake are in sight from turn 1: the card is up")
	assert_eq(game.notice_title.text, "First contact: the Candlewake")
	assert_true(game.notice_links.visible and not game.notice_label.visible)
	var text := game.notice_links.get_parsed_text()
	for words in ["Their flame", "To beat them", "Their harbours", "Fighting the Candlewake"]:
		assert_true(text.contains(words), "%s: %s" % [words, text])
	assert_true(game.notice_links.text.contains("[url=fighting_the_candlewake]"), "the page is a link")
	assert_eq(game.notice_ok.text, "Got it")
	game.show_notice("Game saved", "A notice over it.")
	assert_false(game.foe_card_up(), "another notice covers it")
	game._on_notice_ok()
	assert_true(game.foe_card_up(), "and it comes back when that one closes")
	game._on_notice_ok()
	assert_false(game.notice_panel.visible)
	assert_eq(game.announce_first_contact(), "", "once a game")
	game.free()
	GameSettings.reset_hint(WickPrimer.HINT)


# --- 2. their mechanics, visible within fog --------------------------------------------------------

func test_a_seen_army_shows_its_flame_and_a_glimpsed_one_says_unknown() -> void:
	var s := _create([CROWN, WAKE], {"rulers": true, "fog": true})
	var a := _wake_army(s)
	a.flame = 3
	a.location = "westwatch"
	_crown_army(s).location = "westwatch"  # the Crown stand there: clear sight
	var clear := FogRules.view_state(s, CROWN)
	var seen: Army = null
	for x in clear.armies:
		if x.owner == WAKE and x.ruler == null:
			seen = x
	assert_true(seen != null and seen.flame == 3, "in clear sight the stand-in carries its flame")
	assert_true(FoePrimer.flame_words(clear, seen).begins_with("Flame 3 (hot: its regulars hit harder, +2 attack)"), FoePrimer.flame_words(clear, seen))
	assert_eq(FoePrimer.flame_short(seen), "flame 3 (hot: hits harder)")
	a.location = "thornvale"
	_crown_army(s).location = "crownkeep"
	var glimpse := FogRules.view_state(s, CROWN)
	for x in glimpse.armies:
		if x.owner == WAKE and x.ruler == null:
			assert_eq(x.flame, -1, "glimpsed: no flame in the view")
			assert_true(FoePrimer.flame_words(glimpse, x).begins_with("Flame unknown: you only glimpse this army"), FoePrimer.flame_words(glimpse, x))
	a.flame = 0
	assert_true(FoePrimer.flame_words(s, a).begins_with("Flame 0 (guttering"), FoePrimer.flame_words(s, a))
	assert_eq(FoePrimer.flame_words(s, RulerRules.ruler_army(s, WAKE)), "", "a ruler's army keeps no flame")


func test_the_army_card_and_plate_of_a_seen_foe_say_its_flame() -> void:
	GameSettings.mark_hint_seen(WickPrimer.HINT)
	var game := _game({"players": [CROWN, WAKE], "seed": 31, "ai": {WAKE: "normal"}, "rulers": true})
	var s := game.map.state
	var foe := _wake_army(s)
	game.map.select_army(foe.id)
	var line := game.map.cards.find_child("FlameLabel", true, false) as Label
	assert_true(line != null, "the foe's card has a flame line")
	if line != null:
		assert_true(line.text.begins_with("Flame %d (" % foe.flame), line.text)
		assert_eq(String(line.get_meta(CodexLink.META, "")), FoePrimer.CODEX, "linked to Fighting the Candlewake")
	var region = game.map.regions.get(foe.location)
	var badge: Control = region.army_box.get_node_or_null("Army_%s" % foe.id.validate_node_name())
	assert_true(badge != null and String(badge.tooltip_text).contains("Flame %d (" % foe.flame), "its badge's hover says it: %s" % (badge.tooltip_text if badge else ""))
	game.free()
	GameSettings.reset_hint(WickPrimer.HINT)


func test_a_province_hover_names_its_wake() -> void:
	var s := _create([CROWN, WAKE])
	var cap := s.find_province(s.find_faction(WAKE).capital)
	assert_true(FoePrimer.wake_words(s, cap.id, CROWN).begins_with("The Wake: Deep Wake (a harbour for them, and the dead rise here)"),
		FoePrimer.wake_words(s, cap.id, CROWN))
	assert_true(FoePrimer.wake_words(s, cap.id, WAKE).contains("a harbour for your armies"), "its owner reads it as theirs")
	assert_eq(FoePrimer.wake_words(s, "crownkeep", CROWN), "", "unmarked land says nothing")
	s.marks["thornvale"] = {"mark": {"faction": WAKE, "since_turn": MarkRules.end_clock(s) - 1 - MarkRules.threshold(s, WAKE, 2)}}
	assert_true(FoePrimer.wake_words(s, "thornvale", CROWN).begins_with("The Wake: The Wake-Line (a harbour for them"), FoePrimer.wake_words(s, "thornvale", CROWN))


func test_a_ritual_and_the_dead_rising_in_sight_are_in_the_report() -> void:
	var s := _create([CROWN, WAKE], {"rulers": true, "paths": true, "magic": true, "fog": true})
	var cast := {"type": "ritual_cast", "phase": "rituals", "provinces": ["ironspike"], "factions": [WAKE], "armies": ["x"], "cause": "cast_order",
		"numbers": {"ritual": "kindle", "until_turn": 0, "global": false, "gold": 10}, "text": "secret", "codex": "spell_kindle"}
	var shown := FogRules.filter_events([cast], CROWN, s, s)
	assert_eq(shown, [], "Ironspike out of the Crown's sight: nothing")
	var a := _wake_army(s)
	a.location = "thornvale"
	cast.provinces = ["highcrag"]
	shown = FogRules.filter_events([cast], CROWN, s, s)
	assert_eq(shown.size(), 1, "cast in the Crown's sight: a line")
	if shown.size() == 1:
		assert_eq(String(shown[0].type), "ritual_seen")
		assert_true(String(shown[0].text).begins_with("You saw the Candlewake cast Kindle at Highcrag.") and String(shown[0].text).contains("1 flame"), shown[0].text)
		assert_eq(String(shown[0].codex), "spell_kindle", "its ? opens the spell")
		assert_false(shown[0].numbers.has("gold"), "only the safe numbers")
	var risen := {"type": "risen", "phase": "wake", "provinces": ["highcrag"], "factions": [WAKE], "armies": [],
		"numbers": {"province": "highcrag", "army": "candlewake-9", "unit": String(MarkRules.risen_rule(s, WAKE).unit), "count": 1, "joined": true}, "text": "secret",
		"codex": "the_wake"}
	shown = FogRules.filter_events([risen], CROWN, s, s)
	assert_eq(shown.size(), 1, "the dead rising in sight: a line")
	if shown.size() == 1:
		assert_eq(String(shown[0].type), "risen_seen")
		assert_true(String(shown[0].text).begins_with("The dead rose for the Candlewake at Highcrag"), shown[0].text)
		assert_eq(shown[0].armies, [], "no army id")
	var clans := risen.duplicate(true)
	clans.factions = [CLANS]
	assert_eq(FogRules.filter_events([clans], CROWN, s, s), [], "only a faction that keeps a flame")
	var items := ChronicleModel.build({"turn": 3, "events": FogRules.filter_events([cast], CROWN, s, s), "fog": true}, FogRules.view_state(s, CROWN), CROWN)
	assert_eq(items.size(), 1, "the Chronicle has a card for it")
	if items.size() == 1:
		assert_eq(String(items[0].headline), "The Candlewake cast Kindle at Highcrag")


# --- 3. which scenario a forecast is for ---------------------------------------------------------

func test_the_danger_line_names_its_scenario_first() -> void:
	var s := _create([CROWN, WAKE])
	var p := s.find_province("crownkeep")
	var text := Forecast._danger_text(s, CROWN, p, {"who": "about 10 fighters of the Candlewake", "kind": "attack", "capital": false,
		"odds": {"label": "likely loss", "wins": 1, "samples": 6}})
	assert_true(text.begins_with("Danger, if they attack you here: likely loss"), text)
	assert_eq(MoveGlance.IF_YOU_MARCH, "If you march to")


# --- 4. merges and a lost ruler ------------------------------------------------------------------

func test_a_merges_emptied_army_is_said_on_the_merge_line() -> void:
	var s := _create([CROWN, CLANS], {})
	var ids := s.armies.filter(func(a): return a.owner == CROWN).map(func(a): return a.id)
	var merged := {"type": "armies_merged", "phase": "orders", "provinces": ["crownkeep"], "factions": [CROWN], "armies": [ids[0], "kingdom-9"],
		"numbers": {"from": "kingdom-9", "to": ids[0], "units": [], "commander": "", "engines": 0, "commander_left": false}, "text": "", "codex": "muster"}
	var gone := {"type": "army_disbanded", "phase": "orders", "provinces": ["crownkeep"], "factions": [CROWN], "armies": ["kingdom-9"],
		"numbers": {"army": "kingdom-9"}, "text": "", "codex": "muster"}
	var rows := TurnReportText.rows([merged, gone], s, CROWN)
	assert_eq(rows.size(), 1, "one line, not a separate disbanding")
	assert_true(String(rows[0].text).contains("Its banner is folded"), rows[0].text)
	assert_eq(TurnReportText.rows([gone], s, CROWN).size(), 1, "an army disbanded for another reason keeps its line")


func test_a_ruler_lost_in_battle_is_a_notice() -> void:
	var s := _create([CROWN, CLANS], {"rulers": true})
	var died := {"type": "ruler_died", "phase": "battles", "provinces": ["thornvale"], "factions": [CROWN], "armies": ["kingdom-r"],
		"numbers": {"name": "the Ever-Regent"}, "text": "The Ever-Regent fell when the Aurel Crown lost the battle at Thornvale.", "codex": "ruler_death"}
	var n := GameScreen.ruler_lost_notice([died], s, CROWN)
	assert_eq(String(n.get("title", "")), "Your ruler fell at Thornvale")
	assert_true(String(n.text).begins_with(died.text) and String(n.text).contains("no ruler ability"), n.text)
	assert_eq(GameScreen.ruler_lost_notice([died], s, CLANS), {}, "a rival's ruler is not your notice")


# --- 5. small breakages ---------------------------------------------------------------------------

func test_a_trait_hover_names_the_units_as_they_are_called_now() -> void:
	assert_eq(TooltipText.trait_title("Pall (Wickwardens)", ["Combwardens"]), "Pall (Combwardens)")
	assert_eq(TooltipText.trait_title("Pall (Wickwardens)", []), "Pall (Wickwardens)")
	var s := _create([CROWN, WAKE])
	var pall_unit := ""
	for ut in s.find_faction(WAKE).unit_types:
		if ut.trait_id == AutoBattleResolver.PALL:
			pall_unit = ut.id
	var roster := {"units": [{"id": pall_unit, "name": "Combwardens", "count": 4}], "commanders": []}
	assert_eq(TooltipText.trait_holders(s, WAKE, roster, AutoBattleResolver.PALL), ["Combwardens"])


func test_a_locked_mages_recruit_hover_says_its_reason_once() -> void:
	GameSettings.mark_hint_seen(WickPrimer.HINT)
	var game := _game({"players": [CROWN, CLANS], "seed": 31, "ai": {CLANS: "normal"}, "rulers": true, "paths": true, "magic": true, "sieges": true})
	game.map.select_province("crownkeep")
	var mage := String(MagicRules.mage_data(CROWN).id)
	var b := game.map.cards.find_child("Recruit_%s" % mage, true, false) as Button
	assert_true(b != null, "the mage's row is there")
	if b != null:
		var flat := " ".join(b.tooltip_text.replace("\n", " ").split(" ", false))
		assert_eq(flat.count("knows a spell"), 1, "the reason once: %s" % flat)
	game.free()
	GameSettings.reset_hint(WickPrimer.HINT)
