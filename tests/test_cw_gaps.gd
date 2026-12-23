extends "res://tests/test_case.gd"
## The Candlewake's gaps after CW-7 (design/CANDLEWAKE.md §1.2): the places that read only the shipped rows
## (FactionData.FACTIONS) now read every row, so a Candlewake unit finds its name, faction, roster rank and recruit line; a
## battle's roads home read the game's capitals (the Candlewake's is derived); the codex's forts list names the Long Vigil where
## the Candlewake sit; and where their art hasn't landed (it waits on the owner's review), a portrait is a named placeholder
## card and a banner a pennant with the faction's initial. Every Crown–Clans text and lookup is as it was.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const FORT_ENTRIES := ["the_forges", "mandate_forge_tithe"]
const BattleFormation := preload("res://world3d/battle_formation.gd")


func _create(seats: Array) -> GameState:
	var errors := []
	var s := GameState.create(31, seats, {}, {}, errors)
	assert_eq(errors, [], "%s builds" % [seats])
	return s


# --- art ------------------------------------------------------------------------------------------

func test_candlewake_units_resolve_in_the_art_lookups() -> void:
	for u in FactionData.row(WAKE).unit_types:
		assert_eq(Art.unit_faction(String(u.id)), WAKE, "%s is the Candlewake's" % u.id)
		assert_eq(Art._unit_name(String(u.id)), String(u.name), "%s is called %s" % [u.id, u.name])
		assert_false(Art._is_commander(String(u.id)), "%s is no commander" % u.id)
	assert_eq(Art.unit_faction("lamplighter"), WAKE, "the Lamplighter is the Candlewake's")
	assert_eq(Art._unit_name("hundred_wick"), "Hundred-Wick", "the name, not the id capitalised")
	assert_true(Art._is_commander("lamplighter"), "the Lamplighter is a commander (framed in gilt)")
	# The shipped factions' lookups are as they were.
	assert_eq(Art.unit_faction("spearmen"), CROWN)
	assert_eq(Art.unit_faction("war_bear"), CLANS)
	assert_eq(Art._unit_name("knight_captain"), "Knight Captain")
	assert_true(Art._is_commander("warchief"))


func test_a_candlewake_portrait_without_art_is_a_named_placeholder() -> void:
	# 12-22: the owner approved the Candlewake's portraits (tests/test_art_in_1222.gd), so the placeholder is checked with the file
	# looked up as "not there", which is what a unit whose portrait has not landed still gets (the Tallow Stag, until its redo).
	var path := Art.PORTRAIT_PATH % [WAKE, "hundred_wick"]
	assert_true(Art.portrait("hundred_wick") != null, "the Hundred-Wick's portrait is in the game")
	Art._cache[path] = null
	var card := Art.portrait_card("hundred_wick", Vector2(96, 128))
	Art._cache.erase(path)
	assert_false(card.has_art(), "without its file a Candlewake portrait is a placeholder")
	assert_eq(card.label, "Hundred-Wick", "the placeholder writes the unit's name")
	assert_eq(card.initial, "H", "and its initial")
	assert_eq(card.frame, UiPalette.PANEL_BORDER.lightened(0.15), "a unit's keyline")
	var cmd := Art.portrait_card("lamplighter", Vector2(96, 128))
	assert_eq(cmd.frame, UiPalette.GILT, "a commander's card is framed in gilt")
	var crown := Art.portrait_card("spearmen", Vector2(96, 128))
	assert_true(crown.has_art(), "the Crown's art is drawn as before")
	card.free()
	cmd.free()
	crown.free()


func test_a_banner_without_art_carries_the_factions_initial() -> void:
	# 12-22: the Candlewake's banner is approved and in the game; the pennant is checked with the file looked up as "not there".
	var approved := Art.banner_card(WAKE, 120.0)
	assert_true(approved.has_art(), "the Candlewake flies its banner")
	approved.free()
	var path := Art.BANNER_PATH % WAKE
	Art._cache[path] = null
	var wake := Art.banner_card(WAKE, 120.0)
	Art._cache.erase(path)
	assert_false(wake.has_art(), "without its file a banner is a plain pennant")
	assert_eq(wake.initial, "C", "its pennant carries the Candlewake's initial")
	var crown := Art.banner_card(CROWN, 120.0)
	assert_true(crown.has_art(), "the Crown's banner art")
	var nobody := Art.banner_card("", 46.0)
	assert_eq(nobody.initial, "", "no faction, no initial")
	for c in [wake, crown, nobody]:
		c.free()


# --- the turn report ------------------------------------------------------------------------------

func test_the_turn_reports_recruit_line_names_a_candlewake_unit() -> void:
	var s := _create([CROWN, WAKE])
	s.find_faction(WAKE).gold = 200
	var r := TurnResolver.resolve(s, {WAKE: [RecruitOrder.new("gleaners"), RecruitOrder.new("hundred_wick")]}, 3,
		StubBattleResolver.new())
	var rec: Array = r.events.filter(func(e): return String(e.type) == "recruited")
	assert_eq(rec.size(), 2, "two recruits")
	var found := rec.map(func(e): return TurnReportPanel.recruited_unit(e))
	assert_eq(found, ["gleaners", "hundred_wick"], "each recruit line names its unit")
	var panel := TurnReportPanel.new()
	var row: HBoxContainer = panel._event_row(rec[1], String(rec[1].text))
	var card := row.get_child(0) as Art.PortraitCard
	assert_true(card != null, "the recruit line leads with the unit's card")
	if card != null:
		assert_eq(String(card.name), "Portrait_hundred_wick", "the Hundred-Wick's")
		assert_eq(card.label, "Hundred-Wick", "named on its placeholder")
	row.free()
	panel.free()


# --- the battle views -----------------------------------------------------------------------------

func _log(factions: Array, types: Array) -> Dictionary:
	var sides := []
	var fighters := []
	for si in factions.size():
		var ids := []
		for t in types[si]:
			ids.append(fighters.size())
			fighters.append({"id": fighters.size(), "side": si, "tier": 0, "role": "unit", "type": String(t)})
		sides.append({"index": si, "faction": String(factions[si]), "fighters": ids})
	return {"sides": sides, "fighters": fighters, "provinces": ["ebonpeak"]}


func test_the_battle_layout_ranks_a_candlewake_roster() -> void:
	var roster := []
	for u in FactionData.row(WAKE).unit_types:
		roster.append(String(u.id))
	roster.append("lamplighter")
	assert_eq(BattleLayout._roster(WAKE), roster, "the Candlewake's roster, host first")
	assert_eq(BattleFormation._roster(WAKE), roster, "the 3D stage's too")
	var log := _log([CROWN, WAKE], [["spearmen"], ["hundred_wick", "gleaners", "wickwardens"]])
	var tiers: Array = BattleLayout._ordered_tiers(log, 1)
	assert_eq(tiers[0].map(func(fid): return String(log.fighters[fid].type)), ["wickwardens", "gleaners", "hundred_wick"],
		"a Candlewake line stands in its roster's order, not the log's")
	assert_eq(BattleLayout._roster(CROWN), ["spearmen", "crossbowmen", "knights", "knight_captain"], "the Crown's as before")


func test_a_battle_reads_the_candlewakes_capital_from_the_game() -> void:
	assert_eq(BattleFormation.capitals_of(_log([CROWN, CLANS], [[], []])), {CROWN: "crownkeep", CLANS: "fangridge"}, "Crown–Clans")
	assert_eq(BattleFormation.capitals_of(_log([CROWN, WAKE], [[], []])), {CROWN: "crownkeep", WAKE: "fangridge"},
		"against the Crown the Candlewake hold Fangridge (the Long Vigil)")
	assert_eq(BattleFormation.capitals_of(_log([WAKE, CLANS], [[], []])), {CLANS: "fangridge", WAKE: "crownkeep"},
		"against the Clans, Crownkeep")
	assert_eq(BattleFormation.capitals_of(_log([WAKE, IndependentData.FACTION_ID], [[], []]), {"capitals": {WAKE: "fangridge"}}),
		{WAKE: "fangridge"}, "the game's own capitals when the stage has them (a Free Holds fight names no rival)")
	var s := _create([CROWN, WAKE])
	var t: RefCounted = Board3D.terrain_now()
	var caps := {CROWN: "crownkeep", WAKE: s.find_faction(WAKE).capital}
	assert_eq(BattleFormation.home_dir(t, "fangridge", WAKE, caps), Vector2.ZERO, "at home, no road home")
	assert_ne(BattleFormation.home_dir(t, "ebonpeak", WAKE, caps), Vector2.ZERO, "a Candlewake side knows its road home")
	assert_eq(BattleFormation.roads_home(t, "ebonpeak", WAKE, caps), 1, "Ebonpeak is a road from the Long Vigil")
	assert_eq(BattleFormation.home_dir(t, "ebonpeak", CLANS), BattleFormation.home_dir(t, "ebonpeak", CLANS, {}),
		"the Clans' road home is their row's, with or without the game's capitals")


# --- the codex --------------------------------------------------------------------------------------

func test_the_codex_phrase_is_the_maps_forts() -> void:
	var forts := []
	for p in MapData.PROVINCES:
		if p.has_fort:
			forts.append(String(p.name))
	forts.sort()
	var named := Array(RulesCodex.FORTS_PHRASE.replace(" and ", ", ").split(", "))
	named.sort()
	assert_eq(named, forts, "the phrase names every fort on the map")
	for key in FORT_ENTRIES:
		assert_true(RulesCodex.text_for(key, []).contains(RulesCodex.FORTS_PHRASE), "%s lists the forts" % key)


func test_the_codex_forts_follow_the_capital_name_in_every_pairing() -> void:
	var want := {
		"%s|%s" % [CROWN, CLANS]: RulesCodex.FORTS_PHRASE,
		"%s|%s" % [CLANS, CROWN]: RulesCodex.FORTS_PHRASE,
		"%s|%s" % [CROWN, WAKE]: "Crownkeep, Stonegate, Blackwood and the Long Vigil",
		"%s|%s" % [WAKE, CROWN]: "Crownkeep, Stonegate, Blackwood and the Long Vigil",
		"%s|%s" % [CLANS, WAKE]: "the Long Vigil, Stonegate, Blackwood and Fangridge",
		"%s|%s" % [WAKE, CLANS]: "the Long Vigil, Stonegate, Blackwood and Fangridge",
	}
	for k in want:
		var seats := String(k).split("|")
		assert_eq(RulesCodex.forts_named(Array(seats)), want[k], "the forts in a %s game" % k)
		for key in FORT_ENTRIES:
			var t := RulesCodex.text_for(key, Array(seats))
			assert_true(t.contains(String(want[k])), "%s in a %s game names %s" % [key, k, want[k]])
	for key in FORT_ENTRIES:
		var plain := String(RulesCodex.entry(key).text)
		assert_eq(RulesCodex.text_for(key, [CROWN, CLANS]), plain, "%s: a Crown–Clans game's text is the entry's own" % key)
		assert_eq(RulesCodex.text_for(key, []), plain, "%s: outside a game, the entry's own" % key)
		assert_eq(RulesCodex.text_for(key, [CROWN, CLANS, WAKE]), plain, "%s: the title's codex with the preview box ticked" % key)
	assert_true(RulesCodex.text_for("the_forges", [CROWN, WAKE]).begins_with("The province rule of Living Iron."), "the rest is unchanged")
	assert_eq(RulesCodex.text_for("province", [CROWN, WAKE]), RulesCodex.text_for("province", []), "an entry without the list")


func test_tooltips_and_the_codex_panel_name_the_shown_games_forts() -> void:
	var before := RulesCodex.shown_factions
	RulesCodex.shown_factions = [CROWN, WAKE]
	assert_true(RulesCodex.text("the_forges").contains("Blackwood and the Long Vigil"), "a tooltip in a Crown–Candlewake game")
	RulesCodex.shown_factions = [CROWN, CLANS]
	assert_eq(RulesCodex.text("the_forges"), String(RulesCodex.entry("the_forges").text), "a Crown–Clans game's tooltip")
	RulesCodex.shown_factions = before
	var panel: CodexPanel = load("res://ui/codex_panel.tscn").instantiate()
	panel.set_factions([WAKE, CLANS])
	panel.show_entry("mandate_forge_tithe")
	assert_true(panel.shown_text().contains("the Long Vigil, Stonegate, Blackwood and Fangridge"), "the codex page in a Clans–Candlewake game")
	panel.set_factions([CROWN, CLANS])
	panel.show_entry("the_forges")
	assert_true(panel.shown_text().contains(RulesCodex.FORTS_PHRASE), "and in a Crown–Clans game, as ever")
	panel.free()
