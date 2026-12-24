extends "res://tests/test_case.gd"
## Newcomer round 6 (docs/newcomer/round6.md: the Candlewake in a game of three on Noonfork), the teaching and naming fixes:
##   1. the Candlewake's first-turn card (WickPrimer in the turn-start notice): flame, rising and falling, guttering, harbours, the
##      Wake, rituals and how to get a caster, each term a link to its codex page; the flame on the army card, linked to Wick;
##   2. how to get a caster: the "no caster" refusal says how, and the recruit list greys a locked mage with how to unlock it;
##   3. one name per unit: the portrait cards say what the faction calls the unit now (a transformation renames it);
##   4. deliberate stand-ins: a small placeholder card carries a two-letter monogram, distinct across the Candlewake's roster;
##   5. a notice when your capital is newly besieged or breached, with who, how many and the odds, and the breach's holding odds
##      in the fort panel;
##   6. the fort panel counts armies it can't tell apart instead of repeating them;
##   7. the Merge button says which army goes into which and that the army merged in can't march this turn.
## Settings go to the runner's temporary file: the tests that touch the card's hint leave it unseen.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const GAME_SCENE := "res://ui/game_screen.tscn"
const Fixtures := preload("res://tests/siege_fixtures.gd")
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


# --- 1. the Candlewake's first-turn card ----------------------------------------------------------

func test_the_card_has_a_linked_line_for_each_thing_to_know() -> void:
	var s := _create([WAKE, CLANS])
	assert_true(WickPrimer.applies(s, WAKE), "the Candlewake keep a flame")
	assert_false(WickPrimer.applies(s, CLANS), "the Clans keep none: no card")
	assert_eq(WickPrimer.lines(s, CLANS), [], "no lines for them")
	var lines := WickPrimer.lines(s, WAKE)
	var terms := lines.map(func(l): return String(l.term))
	assert_eq(terms, ["Flame", "Rising and falling", "Guttering", "Harbours", "The Wake", "Rituals"], "one line a thing, in order")
	for l in lines:
		assert_true(RulesCodex.ENTRIES.has(String(l.key)), "%s links a codex page that exists (%s)" % [l.term, l.key])
		assert_true(String(l.text).length() < 330, "%s stays a few lines: %s" % [l.term, l.text])
	var by := {}
	for l in lines:
		by[String(l.term)] = String(l.text)
	assert_true(by["Flame"].contains("from 0 to 3") and by["Flame"].contains("-1 at 0") and by["Flame"].contains("+2 at 3"),
		"what flame does in a fight, in the rules' numbers: %s" % by["Flame"])
	assert_true(by["Rising and falling"].contains("a win raises") and by["Rising and falling"].contains("harbour"), by["Rising and falling"])
	assert_true(by["Harbours"].contains("forts you own") and by["Harbours"].contains("starves"), "why waiting outside one starves it: %s" % by["Harbours"])
	assert_true(by["The Wake"].contains("Wake-Line") and by["The Wake"].contains("Deep Wake") and by["The Wake"].contains("after %d turns" % MarkRules.threshold(s, WAKE, 2)),
		"the Wake-Line's turns come from the rules: %s" % by["The Wake"])
	assert_true(by["Rituals"].contains("Chandler's Apprentices") and by["Rituals"].contains("To get Chandler's Apprentices") \
		and by["Rituals"].contains("Magic tab") and by["Rituals"].contains("recruit them"), "how to get a caster: %s" % by["Rituals"])
	var bb := WickPrimer.bbcode(s, WAKE)
	for key in ["wick", "guttering", "harbour", "the_wake", "ritual"]:
		assert_true(bb.contains("[url=%s]" % key), "the %s line is a link" % key)
	# players, round 1: the card was "a wall of about 200 words". What it shows is a glance; the numbers are each line's hover.
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.text = bb
	var shown := label.get_parsed_text()  # what a player reads: a tag that doesn't parse shows up here
	label.free()
	assert_true(shown.split(" ", false).size() <= 90, "%d words: %s" % [shown.split(" ", false).size(), shown])
	assert_false(shown.contains("["), shown)
	var flame := WickPrimer.detail(s, WAKE, "wick").replace("\n", " ")
	assert_true(flame.contains("-1 at 0 up to") and flame.contains("A win raises it"), "the numbers are in the word's hover: %s" % flame)
	assert_eq(WickPrimer.title(s, WAKE), "Your people: the Candlewake")


func test_without_magic_the_card_has_no_rituals_line() -> void:
	var s := _create([WAKE, CLANS], {"rulers": true})
	var terms := WickPrimer.lines(s, WAKE).map(func(l): return String(l.term))
	assert_false(terms.has("Rituals"), "no magic, no rituals: %s" % [terms])
	assert_true(terms.has("Flame") and terms.has("Harbours"))


func test_a_person_playing_the_candlewake_gets_the_card_on_turn_one() -> void:
	GameSettings.reset_hint(WickPrimer.HINT)
	var game := _game({"players": [WAKE, CLANS], "seed": 31, "ai": {CLANS: "normal"}, "rulers": true, "paths": true, "magic": true, "sieges": true})
	assert_true(game.wick_primer_up(), "the card is up on turn 1")
	assert_eq(game.notice_title.text, "Your people: the Candlewake")
	assert_true(game.notice_links.visible and not game.notice_label.visible, "the linked lines show, the plain line doesn't")
	assert_true(game.notice_links.get_parsed_text().contains("Harbours:"), game.notice_links.get_parsed_text())
	assert_eq(game.notice_ok.text, "Got it")
	game.notice_ok.pressed.emit()
	assert_false(game.notice_panel.visible, "Got it closes it")
	assert_true(GameSettings.hint_seen(WickPrimer.HINT), "and it is remembered")
	assert_eq(game.show_wick_primer(), "", "never again once read")
	game.free()
	GameSettings.reset_hint(WickPrimer.HINT)


func test_a_crown_game_has_no_card() -> void:
	GameSettings.reset_hint(WickPrimer.HINT)
	var game := _game({"players": [CROWN, CLANS], "seed": 31, "ai": {CLANS: "normal"}, "rulers": true})
	assert_false(game.wick_primer_up(), "no flame, no card")
	assert_false(game.notice_links.visible)
	assert_false(GameSettings.hint_seen(WickPrimer.HINT), "and its hint stays unseen")
	game.free()


func test_the_codex_table_names_the_candlewake_words() -> void:
	for kind in ["flame", "harbour", "guttering", "wake", "deep_wake"]:
		var key := TooltipText.codex_for(kind)
		assert_true(RulesCodex.ENTRIES.has(key), "%s links %s" % [kind, key])


func test_the_army_card_says_the_flame_and_links_wick() -> void:
	GameSettings.reset_hint(WickPrimer.HINT)
	GameSettings.mark_hint_seen(WickPrimer.HINT)
	var game := _game({"players": [WAKE, CLANS], "seed": 31, "ai": {CLANS: "normal"}, "rulers": true})
	var s := game.map.state
	var army: Army = null
	for a in s.armies:
		if a.owner == WAKE and a.ruler == null:
			army = a
	assert_true(army != null, "the Candlewake have a regular army")
	game.map.select_army(army.id)
	var card := game.map.cards.find_child("FlameLabel", true, false) as Label
	assert_true(card != null, "the army card has a flame line")
	if card != null:
		assert_true(card.text.begins_with("Flame %d: its regulars fight at" % army.flame), card.text)
		assert_eq(String(card.get_meta(CodexLink.META, "")), "wick", "linked to Wick")
		assert_true(card.tooltip_text.contains("harbour"), "the hover says what a harbour does")
	game.free()
	GameSettings.reset_hint(WickPrimer.HINT)


# --- 2. how to get a caster -----------------------------------------------------------------------

func test_the_no_caster_refusal_says_how_to_get_one() -> void:
	var s := _create([WAKE, CLANS])
	var how := MagicRules.how_to_get_mage(s, WAKE)
	assert_true(how.begins_with("To get Chandler's Apprentices, research a spell first"), how)
	assert_true(how.contains("Magic tab") and how.contains("recruit them at a fort of yours"), how)
	# Once a spell is known, only where to recruit them.
	var f := s.find_faction(WAKE)
	f.researched.append({"node": "draw_the_warmth", "turn": 1})
	assert_true(MagicRules.knows_a_spell(s, WAKE), "a spell is known")
	how = MagicRules.how_to_get_mage(s, WAKE)
	assert_true(how.begins_with("To get Chandler's Apprentices, recruit them at a fort of yours"), how)
	assert_false(how.contains("research"), how)
	# The refusal itself.
	f.researched.append({"node": "wax_skin", "turn": 1})
	f.researched.append({"node": "raise_the_snuffed", "turn": 1})
	var army: Army = null
	for a in s.armies:
		if a.owner == WAKE and a.ruler == null:
			army = a
	f.gold = 500
	var check := MagicRules.check_cast(s, WAKE, CastOrder.new("raise_the_snuffed", army.id, army.location, CastOrder.GOLD, 3))
	assert_eq(String(check.get("code", "")), "no_caster", str(check))
	assert_true(String(check.reason).contains("To get Chandler's Apprentices, recruit them"), String(check.reason))


func test_the_recruit_list_says_where_to_research_a_locked_mage() -> void:
	var reason := "The Chandler's Apprentices can be recruited once the Candlewake knows a spell. Research Draw the Warmth or Wax Skin (10 research). Half-Death's own Draw the Warmth doesn't count."
	var shown := RecruitSection.mage_locked_reason(reason)
	assert_true(shown.contains("(10 research) in the Magic tab (the Magic button in the top bar)."), shown)
	assert_true(shown.ends_with("Half-Death's own Draw the Warmth doesn't count."), shown)
	assert_eq(RecruitSection.mage_locked_reason("Some other reason."), "Some other reason.")


# --- 3 and 4. one name per unit; deliberate stand-ins ---------------------------------------------

func test_portrait_cards_take_the_name_the_faction_uses_now() -> void:
	var s := _create([WAKE, CLANS])
	var f := s.find_faction(WAKE)
	for ut in f.unit_types:
		if ut.id == "wickwardens":
			ut.name = "Combwardens"  # as the Golden Wake renames them
	assert_eq(Art.unit_display_name(s, WAKE, "wickwardens"), "Combwardens", "the game's name")
	assert_eq(Art.unit_display_name(null, WAKE, "wickwardens"), "Wickwardens", "the data's without a game")
	var card := Art.portrait_card("wickwardens", Vector2(96, 128), WAKE, Art.Crop.FULL, Color(0, 0, 0, 0), "Combwardens")
	assert_eq(card.label, "Combwardens")
	assert_eq(card.initial, "C")
	assert_eq(card.short, "Co")
	card.free()
	var plain := Art.portrait_card("wickwardens", Vector2(40, 40), WAKE)
	assert_eq(plain.label, "Wickwardens", "without a name, the data's, as before")
	plain.free()


func test_the_report_recruit_line_card_names_the_unit_as_the_event_does() -> void:
	var e := {"type": "recruited", "factions": [WAKE], "text": "The Candlewake recruited Combwardens at the Long Vigil."}
	assert_eq(TurnReportPanel.recruited_unit(e), "wickwardens")
	assert_eq(TurnReportPanel.recruited_unit_name(e), "Combwardens")
	assert_eq(TurnReportPanel.recruited_unit_name({"type": "moved"}), "")


func test_the_candlewakes_monograms_tell_their_types_apart() -> void:
	var names := []
	for u in FactionData.row(WAKE).unit_types:
		names.append(String(u.name))
	names.append(String(FactionData.row(WAKE).commander.name))
	names.append(String(MagicRules.mage_data(WAKE).name))
	names.append_array(["Combwardens", "Amber Saints", "Red Gleaners", "Pyre-Walkers"])  # the transformations' names
	var seen := {}
	for n in names:
		var m := Art.monogram(String(n))
		assert_eq(m.length(), 2, "%s: two letters (%s)" % [n, m])
		assert_false(seen.has(m), "%s and %s share %s" % [n, seen.get(m, ""), m])
		seen[m] = n
	assert_eq(Art.monogram("Chandler's Apprentices"), "Ch")
	assert_eq(Art.monogram("Hundred-Wick"), "Hu")


func test_the_army_cards_chips_carry_the_name_and_monogram() -> void:
	var s := _create([WAKE, CLANS])
	var army: Army = null
	for a in s.armies:
		if a.owner == WAKE and a.ruler == null:
			army = a
	var strip := UnitStrip.make(s, army, Vector2(40, 40))
	for chip in strip.chips():
		var card: Art.PortraitCard = null
		for c in chip.get_children():
			if c is Art.PortraitCard:
				card = c
		assert_true(card != null, "a chip holds its card")
		if card != null and not card.has_art():
			assert_eq(card.label, chip.unit_ref.type.name, "named as the game names it")
			assert_eq(card.short, Art.monogram(chip.unit_ref.type.name), "with its two letters")
	strip.free()


# --- 5. the capital siege notice, and the breach's odds ---------------------------------------------

## The Candlewake's capital besieged by seven Clans armies (`walls` its walls, -1 whole), the garrison a Candlewake army inside.
func _besieged(walls: int = -1) -> GameState:
	var s := _create([WAKE, CLANS], {"rulers": true, "sieges": true})
	var cap := s.find_faction(WAKE).capital
	var p := s.find_province(cap)
	if walls >= 0:
		p.walls = walls
	for i in 7:
		s.armies.append(Fixtures.army(s, [s.new_army_id(CLANS), CLANS, cap, Fixtures.units("tuskers", 3)]))
	s.current_turn = 1  # the siege began on turn 1, the turn just played
	p.siege_since = 1
	return s


func test_a_besieged_capital_gets_a_notice_with_who_how_many_and_what_to_do() -> void:
	var s := _besieged()
	var n: Dictionary = GameScreen.capital_siege_notice(s, WAKE)
	assert_false(n.is_empty(), "a siege of the capital is news")
	var cap := s.find_province(s.find_faction(WAKE).capital)
	assert_eq(String(n.title), "Danger at %s: besieged" % cap.name)
	assert_eq(String(n.stage), "besieged")
	var text := String(n.text)
	assert_true(text.contains("Thornmane Clans") and text.contains("7 armies, 21 fighters"), "who and how many: %s" % text)
	assert_true(text.split("\n").size() >= 4 and text.length() < 420, "a line a fact (%d letters): %s" % [text.length(), text])
	assert_true(text.contains("reach 0"), "when the walls fall: %s" % text)
	assert_true(text.contains("Hold") and text.contains("sally") and text.contains("relief"), "what you can do: %s" % text)
	assert_true(text.contains("You, if they storm this turn: ") and text.contains("If you sally out: "), "with the odds: %s" % text)
	assert_true(text.contains("If %s falls" % cap.name), "what is at stake: %s" % text)
	assert_true(GameScreen.capital_siege_notice(s, CLANS).is_empty(), "the besiegers get no capital notice")


func test_a_breached_capital_gets_its_own_notice_with_the_holding_odds() -> void:
	var s := _besieged(0)
	var n: Dictionary = GameScreen.capital_siege_notice(s, WAKE)
	assert_eq(String(n.stage), "breached", "a new stage, a new notice")
	assert_eq(String(n.title), "Danger at %s: walls down" % s.find_province(s.find_faction(WAKE).capital).name)
	assert_true(String(n.text).contains("Your odds of holding:"), String(n.text))
	assert_true(String(n.text).contains("march out"), String(n.text))


func test_no_notice_for_a_capital_nobody_besieges() -> void:
	var s := _create([WAKE, CLANS], {"rulers": true, "sieges": true})
	assert_true(GameScreen.capital_siege_notice(s, WAKE).is_empty())


# --- 6. the fort panel counts armies it can't tell apart -----------------------------------------

func test_armies_that_go_by_the_same_words_are_counted() -> void:
	var s := _besieged()
	var cap := s.find_faction(WAKE).capital
	var outside := SiegeRules.besiegers(s, cap)
	var named := FortView.army_list(s, outside)
	assert_eq(named.count("the Clans' "), 7, "numbered armies are each named: %s" % named)
	var unnamed := []
	for a in outside:
		var copy := Army.new()
		copy.owner = a.owner
		copy.location = a.location
		copy.id = "x"  # an army the viewer can't number reads "an army of the Thornmane Clans"
		unnamed.append(copy)
	assert_eq(FortView.army_list(s, unnamed), "7 Thornmane Clans armies", "counted once, not repeated")
	assert_eq(FortView.army_list(s, [unnamed[0]]), "an army of Thornmane Clans", "one is one")


# --- 7. Merge says it costs the march ---------------------------------------------------------------

func test_merge_says_which_army_goes_into_which_and_that_it_costs_the_march() -> void:
	# playtest note 10 (12-22): a merge is at once and costs no turn; the label said "· no march", which read as a turn wasted
	assert_eq(MusterBoard.merge_label("the Crown's 2nd"), "Merge into the Crown's 2nd · they march as one")
	var text := MusterBoard.merge_text("the Crown's 3rd", "the Crown's 2nd")
	assert_true(text.begins_with("Merge everything in this army into your partner army: the Crown's 3rd (this army) goes into the Crown's 2nd"), text)
	assert_true(text.contains("march the Crown's 2nd this turn and everyone goes"), text)
	assert_true(MusterBoard.merge_text("the Crown's 3rd", "").contains("march it this turn and everyone goes"))
