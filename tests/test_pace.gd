extends "res://tests/test_case.gd"
## The pace of play (PaceData; docs/cloud-run-1222-pace.md): one table sets what research costs and how many recruits a fort takes a
## turn. Quick is the game as it was, number for number; a game without a pace is Quick; the rules, the forecasts, the computer and
## the Codex all read the game's own pace; saves carry it; the new game screen picks it.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const ALL := {"rulers": true, "paths": true, "magic": true, "sieges": true}


func _state(pace: String = "", players: Array = [CROWN, CLANS]) -> GameState:
	var errors := []
	var flags := ALL.duplicate()
	if not pace.is_empty():
		flags["pace"] = pace
	var s := GameState.create(11, players, flags, {}, errors)
	assert_eq(errors, [], "the game is created")
	return s


func _all_nodes() -> Array:
	var out := []
	for fid in FactionData.ids():
		out.append_array(AscensionRules.node_ids(fid))
		out.append_array(AscensionRules.arcana_ids(fid))
	return out


func test_quick_is_the_game_as_it_was() -> void:
	assert_true(_all_nodes().size() >= 3 * 16, "every faction's path and arcana are checked")
	for nid in _all_nodes():
		var own := int(AscensionRules.node_data(nid).cost)
		assert_eq(AscensionRules.node_cost(nid, PaceData.QUICK), own, "%s costs its own cost at Quick" % nid)
		assert_eq(AscensionRules.node_cost(nid), own, "and with no pace")
		assert_eq(AscensionRules.node_cost(nid, "no such pace"), own, "and with a pace this version doesn't have")
	for lv in FortData.LEVELS:
		assert_eq(SiegeRules.recruit_limit(int(lv.level), PaceData.QUICK), int(lv.recruits), "a %s takes what it always took" % lv.name)
		assert_eq(SiegeRules.recruit_limit(int(lv.level)), int(lv.recruits))


func test_every_pace_prices_every_node_and_fort() -> void:
	assert_eq(PaceData.ORDER, PaceData.PRESETS.keys(), "the picker's order is the table's")
	assert_true(PaceData.exists(PaceData.DEFAULT))
	for pace in PaceData.ORDER:
		var row: Dictionary = PaceData.PRESETS[pace]
		assert_false(String(row.name).is_empty(), "%s has a name" % pace)
		assert_true(PaceData.line(pace).begins_with("%s: " % row.name) and not PaceData.line(pace).contains("\n"), "and one line")
		var n := RulesCodex.pace_numbers(pace)
		assert_eq(PaceData.tree_total(pace), int(n.path_total) + int(n.arcana_total), "the line's sum is the Codex's")
		assert_eq(Array(row.recruits).size(), FortData.LEVELS.size(), "%s: a number for every fort level" % pace)
		for nid in _all_nodes():
			assert_true(Dictionary(row.research).has(PaceData.research_key(AscensionRules.node_data(nid))), "%s prices %s" % [pace, nid])


## The opening is as brisk at every pace: the first picks cost the same, and a palisade takes as many recruits.
func test_the_opening_is_the_same_at_every_pace() -> void:
	for pace in PaceData.ORDER:
		for key in ["tier1", "spell_I"]:
			assert_eq(PaceData.research_cost(pace, key, -1), PaceData.research_cost(PaceData.QUICK, key, -1), "%s: %s" % [pace, key])
		assert_eq(PaceData.recruits(pace, 1), PaceData.recruits(PaceData.QUICK, 1))


## Slower paces are steeper toward the deep nodes, not uniformly dearer: along the path and along a school, each kind's price over
## Quick's is no less than the kind before it, and the deepest spell is well dearer. Standard leaves the path itself at Quick's prices.
func test_slower_paces_are_steeper_toward_the_deep_nodes() -> void:
	var quick: Dictionary = PaceData.PRESETS.quick.research
	for pace in [PaceData.STANDARD, PaceData.LONG]:
		var now: Dictionary = PaceData.PRESETS[pace].research
		for chain in [["tier1", "tier2", "oath", "transformation"], ["spell_I", "spell_II", "mastery", "spell_III"]]:
			var last := 0.0
			for key in chain:
				var ratio := float(now[key]) / float(quick[key])
				assert_true(ratio >= last and ratio >= 1.0, "%s: %s costs %.2f of Quick's, no less than the node before it" % [pace, key, ratio])
				last = ratio
		assert_true(float(now.spell_III) / float(quick.spell_III) > 1.5, "%s: the greater working is well dearer than Quick's" % pace)
		assert_true(PaceData.tree_total(pace) > PaceData.tree_total(PaceData.QUICK))
		for level in [2, 3]:
			assert_true(PaceData.recruits(pace, level) <= PaceData.recruits(PaceData.QUICK, level))
			assert_true(PaceData.recruits(pace, level) > PaceData.recruits(pace, level - 1), "%s: a bigger fort still takes more" % pace)
	assert_true(PaceData.tree_total(PaceData.LONG) > PaceData.tree_total(PaceData.STANDARD))


func test_a_game_without_a_pace_is_quick_and_saves_as_before() -> void:
	var s := _state()
	assert_eq(s.pace, "")
	assert_false(s.to_dict().has("pace"), "no key: the save is what it always was")
	var quick := _state(PaceData.QUICK)
	assert_eq(quick.pace, "", "Quick is stored as no pace")
	assert_eq(JSON.stringify(quick.to_dict()), JSON.stringify(s.to_dict()))
	var errors := []
	assert_true(GameState.create(11, [CROWN, CLANS], {"pace": "glacial"}, {}, errors) == null)
	assert_true(String(errors[0]).contains("glacial"), "an unknown pace is refused in words")


func test_a_pace_is_saved_loaded_and_seen_in_a_view() -> void:
	var s := _state(PaceData.STANDARD)
	assert_eq(s.pace, PaceData.STANDARD)
	var d := s.to_dict()
	assert_eq(d.get("pace"), PaceData.STANDARD)
	var errors := []
	var back := GameState.from_dict(d, errors)
	assert_eq(errors, [])
	assert_eq(back.pace, PaceData.STANDARD)
	d["pace"] = "glacial"
	assert_true(GameState.from_dict(d, errors) == null)
	assert_true(String(errors[0]).contains("glacial"))
	var old := _state().to_dict()
	assert_eq(GameState.from_dict(old, []).pace, "", "a save from before paces loads at Quick")
	var fog := GameState.create(11, [CROWN, CLANS], ALL.merged({"fog": true, "pace": PaceData.LONG}), {}, [])
	assert_eq(FogRules.view_state(fog, CROWN).pace, PaceData.LONG, "a player's view plays the game's pace")


## Research at Long (whose path is dearer): a tier I node is done as soon as at Quick, a tier II node only when the pool holds Long's price, and
## the forecast and the state's reason quote the same price.
func test_research_costs_what_the_pace_says() -> void:
	var std := PaceData.PRESETS.long.research
	for pace in ["", PaceData.LONG]:
		var s := _state(pace)
		var f := s.find_faction(CROWN)
		var rate := int(AscensionRules.research_rate(s, CROWN).rate)
		f.research_points = 10 - rate
		AscensionRules.set_target(s, CROWN, "crown_drillyard")
		var step := AscensionRules.research_step(s, CROWN, 1)
		assert_eq(step.done, "crown_drillyard", "a tier I node costs 10 at every pace")
		assert_eq(f.research_points, 0)
		AscensionRules.set_target(s, CROWN, "crown_arbalests")
		var cost := 15 if pace.is_empty() else int(std.tier2)
		assert_eq(AscensionRules.node_cost("crown_arbalests", s.pace), cost)
		var fc := Forecast.research(s, CROWN, [])
		assert_eq(int(fc.cost), cost, "the forecast quotes the pace's price")
		assert_eq(int(fc.eta), AscensionRules.eta(cost, 0, rate))
		f.research_points = cost - rate - 1
		assert_eq(AscensionRules.research_step(s, CROWN, 2).done, "", "one point short of the pace's price")
		f.research_points = cost - rate
		step = AscensionRules.research_step(s, CROWN, 3)
		assert_eq(step.done, "crown_arbalests")
		assert_eq(int(step.cost), cost)
		assert_true(String(AscensionRules.node_state(s, CROWN, "crown_oath_dawn").state) == AscensionRules.AVAILABLE)
		assert_eq(int(PathView.card(s, CROWN, "crown_oath_dawn").cost), 20 if pace.is_empty() else int(std.oath), "the card's price")


## The research queue's forecast (the announce lane's) adds up the pace's prices.
func test_the_research_queue_forecast_reads_the_pace() -> void:
	for pace in ["", PaceData.LONG]:
		var s := _state(pace)
		AscensionRules.set_target(s, CROWN, "crown_drillyard")
		AscensionRules.set_queue(s, CROWN, ["crown_arbalests"])
		var plan := Forecast.research_plan(s, CROWN)
		assert_eq(plan.size(), 2)
		assert_eq(int(plan[1].cost), AscensionRules.node_cost("crown_arbalests", s.pace), "the queued node at %s" % PaceData.pace_name(pace))
		var rate := int(AscensionRules.research_rate(s, CROWN).rate)
		assert_eq(int(plan[1].eta), int(ceil(float(10 + int(plan[1].cost)) / rate)), "both nodes, one after the other")


## A citadel takes the pace's recruits a turn: the order past the limit is refused, and the breakdown says the limit.
func test_a_fort_takes_what_the_pace_says() -> void:
	for pace in ["", PaceData.STANDARD, PaceData.LONG]:
		var s := _state(pace)
		var f := s.find_faction(CROWN)
		f.gold = 1000
		var limit := PaceData.recruits(pace, FortData.MAX_LEVEL)
		assert_eq(int(Breakdown.recruit_limit(s, f.capital, CROWN).total), limit)
		var orders := []
		for i in limit + 1:
			orders.append(RecruitOrder.new("spearmen"))
		var priced: Array = TurnResolver.price_recruits(s, CROWN, orders).results
		assert_true(bool(priced[limit - 1].ok), "%s: recruit %d is taken" % [PaceData.pace_name(pace), limit])
		assert_false(bool(priced[limit].ok), "recruit %d is one too many" % (limit + 1))
		assert_true(String(priced[limit].reason).contains("%d" % limit), "and the refusal says the limit: %s" % priced[limit].reason)


## The Codex quotes the shown game's numbers: each node's own page its price, the fort pages their recruits, the sums their sums; and
## at Quick every page is the text it always was.
func test_the_codex_quotes_the_shown_pace() -> void:
	var was := PaceData.shown
	var plain := {}
	PaceData.shown = ""
	for id in RulesCodex.ENTRIES:
		plain[id] = RulesCodex.text(id)
		assert_eq(plain[id], RulesCodex.paced(plain[id], PaceData.QUICK), "Quick rewrites nothing")
	for pace in [PaceData.STANDARD, PaceData.LONG]:
		PaceData.shown = pace
		var n := RulesCodex.pace_numbers(pace)
		for nid in _all_nodes():
			var page := String(AscensionRules.node_data(nid).get("codex", ""))
			if page.is_empty() or not RulesCodex.ENTRIES.has(page):
				continue
			var cost := AscensionRules.node_cost(nid, pace)
			assert_true(RulesCodex.text(page).contains("%d research" % cost), "%s at %s says %d research: %s" % [page, pace, cost, RulesCodex.text(page).left(80)])
		assert_true(RulesCodex.text("recruit_at_forts").contains("a palisade %d, a keep %d, a citadel %d." % [n.r1, n.r2, n.r3]))
		assert_true(RulesCodex.text("path").contains("%d research in all" % n.path_total), RulesCodex.text("path"))
		assert_true(RulesCodex.text("arcana").contains("A whole school is %d research; everything a faction can learn is %d." % [n.school, n.arcana_total]))
		# no page is left quoting a research price that only Quick has
		var stale := RegEx.new()
		stale.compile("\\b(15|20|25|30|70|100|115) research\\b")
		for id in RulesCodex.ENTRIES:
			if id == "pace":
				continue  # the pace's own page quotes every pace
			var t := RulesCodex.text(id)
			var m := stale.search(t)
			if m != null and not [int(n.tier1), int(n.tier2), int(n.oath), int(n.transformation), int(n.spell_II), int(n.mastery), int(n.spell_III),
					int(n.path_total), int(n.school), int(n.arcana_total)].has(int(m.get_string(1))):
				fail("%s at %s still says '%s'" % [id, pace, m.get_string()])
		assert_true(RulesCodex.text("pace").contains("This game plays at %s." % PaceData.pace_name(pace)))
		for id in PaceData.ORDER:
			assert_true(RulesCodex.text("pace").contains(PaceData.line(id)), "the pace page has %s's line" % id)
	PaceData.shown = was


func test_the_new_game_screen_picks_the_pace() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	assert_eq(screen.pace(), PaceData.DEFAULT, "a new game starts at the default pace")
	assert_eq(screen.pace_picker.item_count, PaceData.ORDER.size())
	assert_eq(screen.pace_picker.get_item_text(screen.pace_picker.selected), "Pace: %s" % PaceData.pace_name(PaceData.DEFAULT))
	assert_eq(screen.config().get("pace"), PaceData.DEFAULT)
	assert_eq(screen.pace_picker.tooltip_text, CodexLink.with_link(NewGameScreen.pace_tooltip(), "pace"))
	for pace in PaceData.ORDER:
		assert_true(NewGameScreen.pace_tooltip().contains("%s:" % PaceData.pace_name(pace)), "the tooltip has %s's one line" % pace)
	screen.set_all_systems(false)
	assert_false(screen.config().has("pace"), "with no research and no forts the pace sets nothing, so the config carries none")
	assert_true(screen.pace_picker.disabled, "and the picker is greyed")
	screen.set_all_systems(true)
	assert_false(screen.pace_picker.disabled)
	assert_eq(screen.config().get("pace"), PaceData.DEFAULT)
	screen.set_pace(PaceData.QUICK)
	assert_false(screen.config().has("pace"), "Quick's config is the config from before paces")
	assert_eq(GameScreen.starting_state(screen.config()).pace, "")
	screen.set_pace(PaceData.LONG)
	assert_eq(GameScreen.starting_state(screen.config()).pace, PaceData.LONG)
	screen.free()


## A rematch plays the pace of the game it follows, and a game from before paces (no key) is rematched at Quick.
func test_a_rematch_keeps_the_pace() -> void:
	var s := _state(PaceData.LONG)
	var session := GameSession.new(s, [CROWN, CLANS], 11, StubBattleResolver.new())
	assert_eq(SaveGame.config_for(session, 11).get("pace"), PaceData.LONG)
	var old := GameSession.new(_state(), [CROWN, CLANS], 11, StubBattleResolver.new())
	assert_false(SaveGame.config_for(old, 11).has("pace"))
