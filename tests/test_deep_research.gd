extends "res://tests/test_case.gd"
## "Research: Deep" (DeepPathData, DeepResearch; docs/design-notes/tech-trees-1222.md): a proposal behind a new-game switch that is
## off by default. The tree's shape, the Oath's lock, the prices and Breadth, the nodes of today's game that come with a deep node,
## the deep economy, each Crown node's own rule, saves, the computer's road, and that a game without the switch is untouched.

const CROWN := "kingdom"
const CLANS := "beasts"
const ALL := {"rulers": true, "paths": true, "magic": true, "sieges": true}


func _state(deep: bool = true, pace: String = "standard", extra: Dictionary = {}) -> GameState:
	var errors := []
	var flags := ALL.duplicate()
	flags["pace"] = pace
	if deep:
		flags["deep_research"] = true
	flags.merge(extra)
	var s := GameState.create(11, [CROWN, CLANS], flags, {}, errors)
	assert_eq(errors, [], "the game is created")
	return s


func _with(s: GameState, ids: Array, fid: String = CROWN) -> GameState:
	return AscensionRules.with_nodes(s, fid, ids)


func _id(name: String, fid: String = CROWN) -> String:
	for nid in DeepResearch.node_ids(fid):
		if String(DeepResearch.node(nid).name) == name:
			return nid
	assert_true(false, "the deep tree of %s has a node called %s" % [fid, name])
	return ""


func _c(name: String) -> String:
	return _id(name, CLANS)


func test_the_shape_of_a_tree() -> void:
	for fid in DeepPathData.TREES:
		var t: Dictionary = DeepPathData.TREES[fid]
		assert_eq(Array(t.common).size(), 4, "%s: four nodes of Common Lore" % fid)
		assert_eq(Array(t.roads).size(), 4, "%s: four roads" % fid)
		assert_eq(DeepResearch.node_ids(fid).size(), 28, "%s: 28 nodes" % fid)
		var seen := {}
		var kinds := {}
		for r in t.roads:
			kinds[String(r.kind)] = int(kinds.get(String(r.kind), 0)) + 1
			assert_true(RulesCodex.ENTRIES.has(String(r.codex)), "%s has a Codex page" % r.name)
			var steps := Array(r.nodes).map(func(n): return String(n.step))
			assert_eq(steps, ["opening", "work", "work", "oath", "becoming", "height"], "%s: its six steps in order" % r.name)
		assert_eq(kinds, {"transformation": 2, "great_work": 2}, "%s: two roads change the people and two keep them" % fid)
		for nid in DeepResearch.node_ids(fid):
			var n := DeepResearch.node(nid)
			assert_false(seen.has(nid), "%s is there once" % nid)
			seen[nid] = true
			assert_true(PathData.PATHS.get(fid, {}).get("nodes", []).all(func(old): return String(old.id) != nid), "%s is no id of today's path" % nid)
			assert_false(String(n.text).is_empty() or String(n.short).is_empty(), "%s says what it does, in full and in short" % nid)
			assert_true(String(n.short).split(" ").size() <= 6, "%s: its card's line is six words at most (%s)" % [nid, n.short])
			assert_true(String(n.short).length() <= 23, "%s: its card's line fits the card, 23 letters at most (%s)" % [nid, n.short])
			assert_true(RulesCodex.ENTRIES.has(String(n.codex)), "%s has a Codex page" % nid)
			assert_true(not Dictionary(n.effects).is_empty() or not Array(n.grants).is_empty(), "%s does something" % nid)
			for g in n.grants:
				assert_eq(String(AscensionRules.node_data(String(g)).get("faction", "")), fid, "%s grants a node of its own faction (%s)" % [nid, g])
				assert_eq(DeepResearch.granted_by(fid, String(g)), nid, "and only it grants %s" % g)


func test_every_node_of_todays_crown_tree_comes_with_a_deep_node() -> void:
	for nid in AscensionRules.node_ids(CROWN) + AscensionRules.arcana_ids(CROWN):
		assert_false(DeepResearch.granted_by(CROWN, nid).is_empty(), "%s comes with a deep node" % nid)


func test_prices_by_pace_and_the_codex_numbers() -> void:
	for pace in PaceData.ORDER:
		assert_true(DeepPathData.PRICES.has(pace), "%s prices the deep tree" % pace)
		for st in DeepPathData.STEPS:
			assert_true(int(DeepPathData.PRICES[pace][st]) > 0)
	var s := _state()
	assert_eq(DeepResearch.tree_total(s, CROWN), 1160, "the whole tree at Standard")
	assert_eq(DeepResearch.list_price(_id("Celestial Host"), "standard"), 60)
	assert_eq(AscensionRules.node_cost(_id("The Noon Choir"), "quick"), 60, "Quick's Height")
	var text := RulesCodex.text("deep_research")
	var p: Dictionary = DeepPathData.PRICES.standard
	assert_true(text.contains("an Opening cost %d, a Work %d, an Oath %d, a Becoming %d and a Height %d" % [p.opening, p.work, p.oath, p.becoming, p.height]), "the Codex quotes Standard's prices")
	assert_true(text.contains("adds %d to the price" % int(p.breadth)), "and Breadth")
	assert_true(text.contains("%d for your capital, 1 for every %d other provinces, %d while your ruler" % [DeepPathData.RESEARCH.capital, DeepPathData.RESEARCH.land_per, DeepPathData.RESEARCH.court]), "and the economy")


func test_off_by_default_and_a_game_without_it_is_todays() -> void:
	var s := _state(false)
	assert_false(s.deep_research)
	assert_false(DeepResearch.is_deep(s, CROWN))
	assert_eq(AscensionRules.nodes_for(s, CROWN), AscensionRules.node_ids(CROWN))
	assert_eq(String(AscensionRules.node_state(s, CROWN, _id("Dawn Chapels")).code), "not_deep", "a deep node can't be researched there")
	assert_true(AscensionRules.check_research(s, CROWN, "crown_drillyard").is_empty(), "and today's nodes can")
	assert_eq(int(AscensionRules.research_rate(s, CROWN).rate), 5, "research is the capital's 5")
	assert_false(s.to_dict().has("deep_research"), "and its save has no key")
	assert_eq(SiegeRules.recruit_limit_for(s, CROWN, 3), SiegeRules.recruit_limit(3, s.pace))


func test_a_faction_without_a_deep_tree_plays_todays_in_a_deep_game() -> void:
	var s := _state()
	assert_true(s.deep_research)
	if not DeepResearch.has_tree(CLANS):
		assert_false(DeepResearch.is_deep(s, CLANS))
		assert_true(AscensionRules.check_research(s, CLANS, "beasts_boar_hide").is_empty())
		assert_eq(AscensionRules.nodes_for(s, CLANS), AscensionRules.node_ids(CLANS))


func test_what_a_step_needs() -> void:
	var s := _state()
	assert_true(DeepResearch.is_deep(s, CROWN))
	assert_eq(String(AscensionRules.node_state(s, CROWN, "crown_drillyard").code), "deep_granted", "today's nodes are not bought on a deep tree")
	assert_true(String(AscensionRules.node_state(s, CROWN, "sunlance").reason).contains("Dawn Chapels"), "the reason names the node that brings it")
	for name in ["Field Surgeons", "Dawn Chapels", "Market Charters"]:
		assert_true(AscensionRules.check_research(s, CROWN, _id(name)).is_empty(), "%s needs nothing" % name)
	assert_eq(String(AscensionRules.check_research(s, CROWN, _id("Hospitallers")).code), "needs_prerequisite", "a Work needs its Opening")
	assert_eq(String(AscensionRules.check_research(s, CROWN, _id("Oath of the Dawn")).code), "needs_prerequisite")
	var opened := _with(s, [_id("Dawn Chapels")])
	assert_true(AscensionRules.check_research(opened, CROWN, _id("Hospitallers")).is_empty())
	assert_true(String(AscensionRules.check_research(opened, CROWN, _id("Oath of the Dawn")).reason).contains("one of its road's Works"))
	var worked := _with(opened, [_id("Hospitallers")])
	assert_true(AscensionRules.check_research(worked, CROWN, _id("Oath of the Dawn")).is_empty(), "an Oath needs its Opening and one Work")
	assert_false(AscensionRules.check_research(worked, CROWN, _id("Celestial Host")).is_empty(), "a Becoming needs its Oath")
	var sworn := _with(worked, [_id("Oath of the Dawn")])
	assert_true(AscensionRules.check_research(sworn, CROWN, _id("Celestial Host")).is_empty())
	var become := _with(sworn, [_id("Celestial Host")])
	assert_false(AscensionRules.check_research(become, CROWN, _id("The Noon Choir")).is_empty(), "a Height needs both Works")
	assert_true(AscensionRules.check_research(_with(become, [_id("The Dawn Office")]), CROWN, _id("The Noon Choir")).is_empty())


func test_one_oath_closes_the_far_half_of_the_other_roads() -> void:
	var s := _with(_state(), [_id("Dawn Chapels"), _id("Hospitallers"), _id("Remount Stables"), _id("Wardens of Law")])
	assert_true(AscensionRules.check_research(s, CROWN, _id("Oath of the Forge")).is_empty(), "before the Oath both are open")
	var sworn := _with(s, [_id("Oath of the Dawn")])
	assert_eq(DeepResearch.sworn_road(sworn, CROWN), "dawn")
	assert_eq(DeepResearch.identity(sworn, CROWN), "the Dawn Crown")
	assert_true(DeepResearch.identity_line(sworn, CROWN).begins_with("You are the Dawn Crown."))
	var closed := DeepResearch.closed_by(CROWN, _id("Oath of the Dawn"))
	assert_eq(closed.size(), 9, "nine nodes close")
	for nid in closed:
		assert_eq(String(AscensionRules.node_state(sworn, CROWN, nid).state), AscensionRules.CLOSED, "%s is closed" % nid)
	assert_true(String(AscensionRules.node_state(sworn, CROWN, _id("Living Iron")).reason).contains("Oath of the Dawn"))
	assert_true(AscensionRules.check_research(sworn, CROWN, _id("Siege Foundry")).is_empty(), "another road's Work stays open")
	assert_true(AscensionRules.check_research(sworn, CROWN, _id("Market Charters")).is_empty(), "and another road's Opening")
	assert_false(AscensionRules.path_complete(sworn, CROWN))
	assert_true(sworn.validate([]), "the state is valid")


func test_breadth() -> void:
	var s := _state()
	var chapels := _id("Dawn Chapels")
	assert_eq(AscensionRules.price(s, CROWN, chapels), 20, "the first road costs its list price")
	assert_eq(DeepResearch.breadth_if_opened(s, CROWN, chapels), 0, "and opening it adds nothing")
	var one := _with(s, [chapels])
	assert_eq(AscensionRules.price(one, CROWN, _id("Hospitallers")), 35, "one road open: no Breadth")
	assert_eq(DeepResearch.breadth_if_opened(one, CROWN, _id("Market Charters")), 10, "a second road's Opening warns of it")
	assert_eq(AscensionRules.price(one, CROWN, _id("Market Charters")), 20, "the Opening itself is paid before the road is open")
	var two := _with(one, [_id("Market Charters")])
	assert_eq(DeepResearch.breadth(two, CROWN), 10)
	assert_eq(AscensionRules.price(two, CROWN, _id("Hospitallers")), 45, "everything costs 10 more")
	assert_eq(AscensionRules.price(two, CROWN, _id("Field Surgeons")), 30, "the Common Lore too")
	assert_eq(AscensionRules.price(_with(two, [_id("March Wardens")]), CROWN, _id("Hospitallers")), 55, "a third road: 20 more")
	assert_eq(AscensionRules.price(_with(s, [_id("Field Surgeons")]), CROWN, chapels), 20, "Common Lore opens no road")
	var lines := DeepResearch.price_lines(two, CROWN, _id("Hospitallers"))
	var total := 0
	for l in lines:
		total += int(l.value)
	assert_eq(total, 45, "the breakdown adds up")


func test_a_deep_node_brings_todays_nodes() -> void:
	var s := _with(_state(), [_id("Dawn Chapels")])
	assert_true(AscensionRules.has_node(s, CROWN, "sunlance"), "Dawn Chapels brings Sunlance")
	assert_true(MagicRules.knows(s, CROWN, "sunlance"))
	var sworn := _with(s, [_id("The Dawn Office"), _id("Oath of the Dawn")])
	assert_eq(AscensionRules.branch(sworn, CROWN), "celestial_host", "the Oath of the Dawn swears today's side")
	var host := _with(sworn, [_id("Celestial Host")])
	assert_eq(AscensionRules.transformation(host, CROWN), "crown_celestial_host")
	assert_true(host.find_faction(CROWN).unit_types.any(func(ut): return ut.id == "seraphs"), "Seraphs join the roster")
	var top := _with(host, [_id("Hospitallers"), _id("The Noon Choir")])
	assert_true(MagicRules.knows(top, CROWN, "sunburst"))
	assert_true(AscensionRules.has_node(top, CROWN, "sun_mastery"))
	assert_true(top.validate([]), "the state is valid")
	var again := GameState.from_dict(top.to_dict(), [])
	assert_true(again != null and again.deep_research, "a save carries the switch")
	assert_eq(again.to_dict(), top.to_dict(), "and round-trips")
	var marcher := _with(_state(), [_id("March Wardens"), _id("Drillyard"), _id("Oath of the March")])
	assert_eq(AscensionRules.branch(marcher, CROWN), "", "a road that keeps the people swears no side of today's fork")
	assert_eq(DeepResearch.identity(marcher, CROWN), "the Marcher Crown")
	assert_true(marcher.validate([]))


func test_the_research_phase_buys_a_deep_node_and_tells_its_story() -> void:
	var s := _state()
	var f := s.find_faction(CROWN)
	f.research_points = 100
	var chapels := _id("Dawn Chapels")
	var r := TurnResolver.resolve(s, {CROWN: [ResearchOrder.new(chapels)], CLANS: []}, 5)
	var after: GameState = r.new_state
	assert_true(AscensionRules.has_node(after, CROWN, chapels))
	assert_true(AscensionRules.has_node(after, CROWN, "sunlance"))
	var done: Array = r.events.filter(func(e): return String(e.type) == "research_done" and Array(e.factions).has(CROWN))
	assert_eq(done.map(func(e): return String(e.numbers.node)), [chapels, "sunlance"], "the deep node, then what came with it")
	assert_eq(int(done[0].numbers.cost), 20)
	assert_eq(int(done[1].numbers.cost), 0, "what comes with it costs nothing")
	assert_true(String(done[0].text).contains("Opening, the Dawn Road"))
	var g := after.find_faction(CROWN)
	assert_eq(g.research_points, 100 + int(AscensionRules.research_rate(s, CROWN).rate) - 20)
	# the Oath: its road's Becoming is the target at once, and the Oath's own event is today's
	g.research_points = 200
	var r2 := TurnResolver.resolve(AscensionRules.with_nodes(after, CROWN, [_id("Hospitallers")]),
		{CROWN: [ResearchOrder.new(_id("Oath of the Dawn"))], CLANS: []}, 6)
	assert_eq(r2.new_state.find_faction(CROWN).research_target, _id("Celestial Host"))
	assert_eq(r2.events.filter(func(e): return String(e.type) == "oath_sworn").size(), 1, "the Oath is announced as today's is")


func test_the_deep_economy() -> void:
	var s := _state()
	var rate := AscensionRules.research_rate(s, CROWN)
	# the capital 5, no other land, the capital's citadel 1 (Scriptoria), the ruler at home 2
	assert_eq(int(rate.rate), 8, String(rate.text))
	assert_eq(rate.parts.map(func(p): return String(p.key)), ["capital", "provinces", "scriptoria", "court"])
	var f := s.find_faction(CROWN)
	var given := 0
	for p in s.provinces:
		if p.owner.is_empty() and p.fort_level == 0 and given < 3:
			p.owner = CROWN
			given += 1
	assert_eq(int(AscensionRules.research_rate(s, CROWN).rate), 9, "three more provinces: 1 for every two")
	var ruler := RulerRules.ruler_army(s, CROWN)
	for p in s.provinces:
		if p.owner == CROWN and p.id != f.capital:
			ruler.location = p.id
			break
	assert_eq(int(AscensionRules.research_rate(s, CROWN).rate), 7, "the ruler away: no court")
	if DeepResearch.has_tree(CLANS):
		assert_eq(int(AscensionRules.research_rate(s, CLANS).rate), 7, "the Clans: the capital 5 and the ruler at home 2; their own source is paid by deeds")
	else:
		assert_eq(int(AscensionRules.research_rate(s, CLANS).rate), 5, "a faction on today's tree gains as today")


func test_mending() -> void:
	var s := _with(_state(), [_id("Field Surgeons")])
	var f := s.find_faction(CROWN)
	var army: Army = null
	for a in s.armies:
		if a.owner == CROWN and not a.units.is_empty() and not a.units[0].type.is_ruler:
			army = a
	assert_true(army != null and army.location == f.capital, "the Crown's army starts in its citadel")
	var knight: Unit = null
	for u in army.units:
		if u.type.id == "knights":
			knight = u
	knight.current_hp = 2
	var healed := DeepResearch.heal_step(s, CROWN, {})
	assert_eq(knight.current_hp, 2 + 18 / 4, "a quarter of 18 in a fort")
	assert_eq(int(healed.total), 4)
	assert_eq(healed.healed[0].army, army.id)
	var no_node := _state()
	assert_true(DeepResearch.heal_step(no_node, CROWN, {}).is_empty(), "nothing without a mending node")
	# Hospitallers: on land that is not yours, an army that did not fight
	var away := _with(_state(), [_id("Dawn Chapels"), _id("Hospitallers")])
	var a2: Army = null
	for a in away.armies:
		if a.owner == CROWN and not a.units.is_empty() and not a.units[0].type.is_ruler:
			a2 = a
	for p in away.provinces:
		if p.owner.is_empty():
			a2.location = p.id
			break
	a2.units[0].current_hp = 1
	assert_true(DeepResearch.heal_step(away, CROWN, {a2.id: true}).is_empty(), "an army that fought does not heal there")
	assert_eq(a2.units[0].current_hp, 1)
	DeepResearch.heal_step(away, CROWN, {})
	assert_eq(a2.units[0].current_hp, 2, "a tenth, at least 1")


func test_forts_recruits_and_prices() -> void:
	var s := _state()
	var base3 := SiegeRules.recruit_limit(3, s.pace)
	var base2 := SiegeRules.recruit_limit(2, s.pace)
	var base1 := SiegeRules.recruit_limit(1, s.pace)
	assert_eq(SiegeRules.recruit_limit_for(_with(s, [_id("Quartermasters")]), CROWN, 3), base3 + 1)
	assert_eq(SiegeRules.recruit_limit_for(_with(s, [_id("Quartermasters")]), CROWN, 0), 0, "no fort, no recruits")
	assert_eq(SiegeRules.recruit_limit_for(_with(s, [_id("Quartermasters")]), CLANS, 3), base3, "only its owner's forts")
	var ring := _with(s, [_id("March Wardens"), _id("Drillyard"), _id("Oath of the March"), _id("The Ring of Keeps")])
	assert_eq(SiegeRules.recruit_limit_for(ring, CROWN, 1), base2, "a palisade as a keep")
	assert_eq(SiegeRules.recruit_limit_for(ring, CROWN, 2), base3, "a keep as a citadel")
	assert_eq(SiegeRules.recruit_limit_for(ring, CROWN, 3), base3)
	assert_eq(SiegeRules.capture_wait(ring, CROWN), 0, "March Law")
	assert_eq(SiegeRules.capture_wait(s, CROWN), FortData.CAPTURE_WAIT)
	assert_eq(DeepResearch.fortify_cost(ring, CROWN, 1), 10, "March Wardens' palisade")
	assert_eq(DeepResearch.fortify_cost(ring, CROWN, 2), int(FortData.level(2).cost), "a keep costs what it did")
	assert_eq(DeepResearch.fortify_cost(s, CROWN, 1), int(FortData.level(1).cost))
	var f := s.find_faction(CROWN)
	var captain := f.commander_type
	var ram := SiegeRules.engine_type(CROWN)
	assert_eq(RulerRules.recruit_price(_with(s, [_id("Captains' Commissions")]), CROWN, captain), RulerRules.recruit_price(s, CROWN, captain) - 10)
	assert_eq(DeepResearch.commander_fort_level(_with(s, [_id("Captains' Commissions")]), CROWN), 1)
	assert_eq(DeepResearch.commander_fort_level(s, CROWN), 2)
	assert_eq(RulerRules.recruit_price(_with(s, [_id("Remount Stables"), _id("Siege Foundry")]), CROWN, ram), 8)
	assert_eq(base1, SiegeRules.recruit_limit_for(s, CROWN, 1))


func test_mandates_by_research_and_the_great_charter() -> void:
	var s := _state()
	s.find_faction(CROWN).mandates.erase("kings_roads")  # whatever the default build holds, this ruler holds no King's Roads
	assert_false(RulerRules.has_road_moves(s, CROWN))
	var roads := _with(s, [_id("Market Charters"), _id("King's Highways")])
	assert_true(RulerRules.has_road_moves(roads, CROWN), "King's Highways gives road moves")
	assert_false(RulerRules.mandates(roads, CROWN).has("kings_roads"), "without holding the mandate")
	assert_true(roads.validate([]))
	var own := _with(s, [_id("March Wardens"), _id("Drillyard"), _id("Arbalests"), _id("Oath of the March"), _id("The Ring of Keeps"), _id("The King's Own")])
	assert_eq(int(RulerRules.battle_effects(own, CROWN).base_hit), int(RulerRules.mandate_data("drilled_ranks").base_hit), "the King's Own: Drilled Ranks' hit chance in battle")
	assert_eq(int(RulerRules.battle_effects(s, CROWN).base_hit), AutoBattleResolver.BASE_HIT)
	var f := s.find_faction(CROWN)
	f.mandates.append("kings_roads")
	assert_eq(AscensionRules.price(_with(s, [_id("Market Charters")]), CROWN, _id("King's Highways")), 0, "free for a ruler who holds King's Roads")
	f.mandates.erase("kings_roads")
	var kept := f.kept_power
	var charter := _with(s, [_id("Market Charters"), _id("King's Highways"), _id("Oath of the Writ"), _id("The Great Charter")])
	assert_eq(charter.find_faction(CROWN).kept_power, mini(RulerData.POWER_POOL, kept + 3), "the Great Charter: 3 kept power, never above the pool")
	assert_eq(DeepResearch.power_granted(charter, CROWN), 3)
	assert_true(charter.validate([]), "and the state is valid with the power it gave")


func test_gold_from_the_road_of_writs() -> void:
	var s := _state()
	var f := s.find_faction(CROWN)
	var cap := s.find_province(f.capital)
	var before := int(TurnResolver.income_of(s, CROWN).total)
	var tolls := _with(s, [_id("Market Charters"), _id("Watch Rolls")])
	var plains := 0
	for p in s.provinces:
		if p.owner == CROWN and p.terrain == "plains":
			plains += 1
	assert_eq(int(TurnResolver.income_of(tolls, CROWN).total), before + 2 * plains + 3, "Market Charters' plains and the citadel's tolls")
	var peace := _with(tolls, [_id("Oath of the Writ")])
	assert_eq(int(TurnResolver.income_of(peace, CROWN).total), before + 2 * plains + 3 + 2, "the King's Peace at a quiet capital")
	for a in peace.armies:
		if a.owner == CLANS:
			a.location = String(cap.neighbors[0])
			break
	assert_eq(int(TurnResolver.income_of(peace, CROWN).total), before + 2 * plains + 3, "an enemy next door breaks it")


func test_sight_and_levies() -> void:
	var s := _state(true, "standard", {"fog": true, "defense": true})
	assert_eq(DeepResearch.owned_sight(s, CROWN, 1), 1)
	assert_eq(DeepResearch.owned_sight(_with(s, [_id("Beacon Towers")]), CROWN, 1), 2)
	assert_eq(DeepResearch.levy_natural(s, CROWN), DefenseData.NATURAL)
	var rolls := _with(s, [_id("Market Charters"), _id("Watch Rolls")])
	assert_eq(DeepResearch.levy_natural(rolls, CROWN), 3)
	var p := rolls.find_province(rolls.find_faction(CROWN).capital)
	p.defense = 2
	p.defense_wait = DefenseData.GROW_TURNS - 1
	assert_eq(DefenseRules.next_level(rolls, p), 3, "the Watch grows to 3")
	DefenseRules.grow_step(rolls, {})
	assert_eq(p.defense, 3)
	var law := _with(s, [_id("March Wardens"), _id("Drillyard"), _id("Oath of the March")])
	assert_eq(DeepResearch.levy_capture_start(law, CROWN), 2)
	assert_eq(DeepResearch.levy_capture_start(s, CROWN), 0)


func test_the_computer_draws_a_road_and_walks_it() -> void:
	var s := _state()
	var taken := {}
	for game_seed in 60:
		for preset in ["warrior_king", "iron_crown", "regents_court"]:
			var road := AIPaths.choose_road(s, game_seed, 0, preset, CROWN)
			assert_eq(road, AIPaths.choose_road(s, game_seed, 0, preset, CROWN), "the same seed draws the same road")
			taken[road] = int(taken.get(road, 0)) + 1
	assert_eq(taken.size(), 4, "every road is drawn in some games: %s" % str(taken))
	for road in taken:
		assert_true(int(taken[road]) >= 12, "%s is drawn often enough (%d of 180)" % [road, int(taken[road])])
	for fid in DeepPathData.TREES:
		for r in DeepResearch.roads(fid):
			assert_true(AIPaths.DEEP_ROADS.has(String(r.id)), "the computer knows %s" % r.name)
			var seq := AIPaths.deep_sequence(fid, String(r.id))
			assert_eq(seq.size(), 4 + 6 + 9, "the plan holds every node a sworn faction can reach")
			assert_eq(seq.slice(0, 4).map(func(n): return DeepResearch.step(n)), ["opening", "work", "oath", "becoming"], "it goes straight down its road")
			var state := s if s.find_faction(fid) != null else _wake_state()
			for nid in seq:
				assert_eq(AIPaths.next_node(state, fid, seq), nid, "the plan is in an order the rules allow")
				state = _with(state, [nid], fid)
			assert_eq(DeepResearch.sworn_road(state, fid), String(r.id))
			assert_eq(AIPaths.choose_road(state, 1, 0, "", fid), String(r.id), "a sworn computer stays on its road")
			assert_true(AscensionRules.path_complete(state, fid), "and then nothing is left it can research")
			assert_true(state.validate([]), "and the state is valid")
	for preset in AIPaths.DEEP_LEANS:
		var fid := String(AIPaths.AI_PATHS[preset].faction)
		if DeepResearch.has_tree(fid):
			assert_false(DeepResearch.road(fid, String(AIPaths.DEEP_LEANS[preset].to)).is_empty(), "%s leans to a road of its faction" % preset)


func test_the_panel_shows_roads() -> void:
	var s := _with(_state(), [_id("Dawn Chapels")])
	var rows := PathView.deep_rows(s, CROWN)
	assert_eq(rows.size(), 5, "the Common Lore and four roads")
	assert_eq(rows[0].cards.size(), 4)
	assert_eq(rows[1].cards.size(), 6)
	var charters: Dictionary = rows[3].cards[0]
	assert_eq(String(charters.name), "Market Charters")
	assert_eq(int(charters.opens_breadth), 10, "an Opening that opens a second road says so")
	assert_true(bool(charters.can_research))
	var done: Dictionary = rows[1].cards[0]
	assert_eq(String(done.state), AscensionRules.RESEARCHED)
	var panel := ResearchPanel.new()
	panel.show_for(s, CROWN, [], true)
	assert_true(panel.cards.has(_id("The Noon Choir")), "all 28 cards are on the panel")
	assert_eq(panel.cards.size(), 28)
	assert_true(panel.buttons.has(_id("Market Charters")) and not panel.buttons.has(_id("Dawn Chapels")))
	assert_true(panel.find_child("Identity", true, false).text.begins_with("Unsworn."))
	panel.free()


func test_the_new_game_screen_picks_it() -> void:
	var screen := NewGameScreen.new()
	if screen.paths_on():  # 12-30 (Alex): a new game plays the new trees, Two tracks, unless another is picked
		assert_true(screen.deep_research() and screen.oath_track(), "Two tracks is what a new game starts on")
	screen.set_deep_research(true)
	if screen.paths_on():
		assert_eq(screen.config().get("deep_research", false), true)
	screen.set_deep_research(false)
	assert_false(screen.config().has("deep_research"))
	screen.free()


# --- the Thornmane Clans ---------------------------------------------------------------------------

## 1 Jan: a rival that saw the Great Raid's healing at work noted Feast of Victory as a mandate. Beside Tithe of Blood that is a board no
## game allows, so its own view stopped loading. What comes by research is learned as the step it came from.
func test_a_rule_by_research_is_seen_as_its_step_never_as_a_mandate() -> void:
	var s := _state(true, "standard", {"fog": true})
	s.find_faction(CLANS).mandates.assign(["iron_discipline", "tithe_of_blood"])
	s.find_faction(CLANS).kept_power = RulerData.POWER_POOL - RulerRules.mandate_cost("iron_discipline") - RulerRules.mandate_cost("tithe_of_blood")
	RulerRules.ruler_army(s, CLANS).ruler.current_hp = 20  # its hit points go with the power it keeps
	s = _with(s, [_c("The Great Raid")], CLANS)
	assert_true(bool(RulerRules.battle_effects(s, CLANS).feast_of_victory), "the Great Raid heals the winners")
	var seen: Array = RulerRules.battle_effects(s, CLANS).mandates.map(func(mid): return {"id": mid})
	assert_true(seen.any(func(m): return m.id == "feast_of_victory"), "a battle's report names it: %s" % [seen])
	var fight := {"type": "battle", "factions": [CLANS, CROWN], "numbers": {"report": {"sides": [{"faction": CLANS, "mandates": seen}]}, "log": {}}}
	assert_true(FogRules.BATTLE_TYPES.has("battle"))
	var intel := FogRules.learn(FogRules.new_intel(s, CROWN), CROWN, [fight], s)
	assert_false(intel[CLANS].mandates.has("feast_of_victory"), "not a mandate of its ruler's")
	assert_true(intel[CLANS].nodes.any(func(n): return n.node == _c("The Great Raid")), "but the step it came from")
	assert_true(intel[CLANS].mandates.has("iron_discipline"), "what its ruler holds is learned as before")
	intel[CLANS].mandates = ["feast_of_victory", "tithe_of_blood"]  # a game saved before this
	var view := FogRules.view_state(s, CROWN, {}, intel)
	assert_true(view != null, "the view loads")
	if view != null:
		assert_eq(Array(view.find_faction(CLANS).mandates), ["tithe_of_blood"])


func test_the_clans_blood_road_swears_without_todays_oath() -> void:
	var s := _state()
	var levy := _with(s, [_c("Blood Levy")], CLANS)
	assert_eq(AscensionRules.blood_levy_divisor(levy, CLANS), 5, "Blood Levy is the Opening's now")
	var tuskers := levy.find_faction(CLANS).unit_types[0]
	assert_eq(RulerRules.recruit_price(levy, CLANS, tuskers), RulerRules.recruit_price(s, CLANS, tuskers) - tuskers.cost / 5)
	var sworn := _with(levy, [_c("Blood-Letters"), _c("Oath of Blood")], CLANS)
	assert_eq(AscensionRules.branch(sworn, CLANS), "blood_pact", "the Oath of Blood swears today's side")
	assert_false(AscensionRules.has_node(sworn, CLANS, "beasts_oath_blood"), "without today's Oath node")
	assert_eq(RulerRules.recruit_price(sworn, CLANS, tuskers), RulerRules.recruit_price(levy, CLANS, tuskers), "so Blood Levy counts once")
	assert_true(RulerRules.has_mandate(sworn, CLANS, "red_harvest"), "Red Tithe is Red Harvest's rule")
	assert_true(sworn.validate([]), "the state is valid")
	var pact := _with(sworn, [_c("Blood Pact")], CLANS)
	assert_eq(AscensionRules.transformation(pact, CLANS), "beasts_blood_pact")
	assert_true(pact.validate([]))
	assert_eq(GameState.from_dict(pact.to_dict(), []).to_dict(), pact.to_dict(), "and it saves")


func test_trophies() -> void:
	var s := _state()
	var won := {"type": "battle", "factions": [CLANS, CROWN], "armies": ["beasts-1", "kingdom-1"], "numbers": {"winner": CLANS, "units_lost": 3}}
	assert_eq(int(DeepResearch.spoils(s, CLANS, [won]).research), 3, "1 for every enemy unit lost")
	assert_true(DeepResearch.spoils(s, CROWN, [won]).is_empty(), "only the Clans, only the winner")
	var big := {"type": "battle", "factions": [CLANS, CROWN], "armies": ["beasts-1", "kingdom-1"], "numbers": {"winner": CLANS, "units_lost": 9}}
	assert_eq(int(DeepResearch.spoils(s, CLANS, [big]).research), 5, "at most 5 a battle")
	var hold := {"type": "battle", "factions": [CLANS, IndependentData.FACTION_ID], "armies": ["beasts-1", "free-x"], "numbers": {"winner": CLANS, "units_lost": 4}}
	assert_true(DeepResearch.spoils(s, CLANS, [hold]).is_empty(), "nothing from the Free Holds")
	var levy := {"type": "battle", "factions": [CLANS, CROWN], "armies": ["beasts-1", DefenseData.ARMY_PREFIX + "x"], "numbers": {"winner": CLANS, "units_lost": 2}}
	assert_true(DeepResearch.spoils(s, CLANS, [levy]).is_empty(), "nothing from a levy")
	var fort := {"type": "captured", "factions": [CLANS, CROWN], "armies": ["beasts-1"], "numbers": {"fort_level": 2}}
	assert_eq(int(DeepResearch.spoils(s, CLANS, [won, fort]).research), 13, "10 for a rival's fort")
	var poles := _with(s, [_c("Raiding Parties"), _c("Trophy Poles")], CLANS)
	assert_eq(int(DeepResearch.spoils(poles, CLANS, [big, fort]).research), 30, "Trophy Poles: double")
	assert_true(DeepResearch.spoils_text(s, CLANS, DeepResearch.spoils(s, CLANS, [won, fort])).begins_with("Trophies: the Thornmane Clans took 13 research"))


func test_the_clans_own_rules() -> void:
	var s := _state()
	var f := s.find_faction(CLANS)
	var army: Army = null
	for a in s.armies:
		if a.owner == CLANS and not a.units.is_empty() and not a.units[0].type.is_ruler:
			army = a
	var licked := _with(s, [_c("Lick Wounds")], CLANS)
	var a2: Army = licked.find_army(army.id)
	var mx := RulerRules.unit_max_hp(licked, a2.units[0])
	a2.units[0].current_hp = 1
	assert_true(DeepResearch.heal_step(licked, CLANS, {a2.id: true}, {}).is_empty(), "an army that fought and did not win heals nothing")
	DeepResearch.heal_step(licked, CLANS, {a2.id: true}, {a2.id: true})
	assert_eq(a2.units[0].current_hp, 1 + maxi(1, mx / 10), "a winner heals a tenth more")
	var cap := s.find_province(f.capital)
	var raid := _with(s, [_c("Raiding Parties")], CLANS)
	assert_eq(int(AscensionRules.capture_gold(raid, CLANS, cap).times), 2)
	var plunder := _with(raid, [_c("Bone Fangs"), _c("Oath of the Raid")], CLANS)
	assert_eq(int(AscensionRules.capture_gold(plunder, CLANS, cap).times), 3, "Plunder Rights: three times")
	assert_true(RulerRules.battle_effects(_with(plunder, [_c("The Great Raid")], CLANS), CLANS).feast_of_victory, "the Great Raid: Feast of Victory's rule")
	var lodges := _with(s, [_c("War Lodges")], CLANS)
	assert_eq(SiegeRules.recruit_limit_for(lodges, CLANS, 1), SiegeRules.recruit_limit(1, s.pace) + 1)
	assert_eq(DeepResearch.fortify_cost(lodges, CLANS, 1), 10)
	var moot := _with(lodges, [_c("Boar Hide"), _c("Oath of the Moot"), _c("The High Moot")], CLANS)
	assert_true(RulerRules.battle_effects(moot, CLANS).iron_discipline, "the High Moot: Iron Discipline's rule")
	assert_eq(DeepResearch.army_sight(_with(s, [_c("Crows and Runners")], CLANS), CLANS, 1), 2)
	assert_eq(DeepResearch.army_sight(s, CLANS, 1), 1)
	var owned := 0
	for p in s.provinces:
		owned += int(p.owner == CLANS)
	assert_eq(int(TurnResolver.income_of(moot, CLANS).total), int(TurnResolver.income_of(lodges, CLANS).total) + owned, "Hearth-Right: a gold for every province")


# --- the Candlewake --------------------------------------------------------------------------------

const WAKE := "candlewake"


func _w(name: String) -> String:
	return _id(name, WAKE)


func _wake_state() -> GameState:
	var errors := []
	var flags := ALL.duplicate()
	flags.merge({"pace": "standard", "deep_research": true})
	var s := GameState.create(11, [CROWN, WAKE], flags, {}, errors)
	assert_eq(errors, [], "a Crown and Candlewake game is created")
	return s


func test_every_node_of_todays_candlewake_path_comes_with_a_deep_node() -> void:
	for nid in AscensionRules.node_ids(WAKE) + AscensionRules.arcana_ids(WAKE):
		assert_false(DeepResearch.granted_by(WAKE, nid).is_empty(), "%s comes with a deep node" % nid)


func test_the_candlewakes_own_rules() -> void:
	var s := _wake_state()
	assert_true(DeepResearch.is_deep(s, WAKE))
	var f := s.find_faction(WAKE)
	var rate := AscensionRules.research_rate(s, WAKE)
	assert_eq(rate.parts.map(func(p): return String(p.key)), ["capital", "provinces", "the_dead_remember", "court"])
	assert_eq(int(rate.parts[2].value), 1, "the capital stands in Deep Wake from the start: %s" % String(rate.text))
	var land := ""
	for p in s.provinces:
		if p.owner.is_empty() and p.fort_level == 0:
			p.owner = WAKE
			land = p.id
			break
	assert_false(WickRules.harbour(s, WAKE, land), "fresh land is no harbour")
	var noon := AscensionRules.with_nodes(s, WAKE, [_w("Lamp-Posts"), _w("Brighter Flare"), _w("Oath of the Lamp"), _w("The Beacon Chain"),
		_w("Wick-Trimmers"), _w("The Noon That Never Ended")])
	assert_true(WickRules.harbour(noon, WAKE, land), "the Noon That Never Ended: all your land is a harbour")
	assert_false(WickRules.harbour(noon, CROWN, land), "and nobody else's")
	assert_true(RulerRules.has_road_moves(noon, WAKE), "the Lit Way: two provinces through your own land")
	var led: Army = null
	for a in noon.armies:
		if a.owner == WAKE and a.commander != null:
			led = a
	assert_true(led != null and DeepResearch.army_sheltered(noon, led), "Wick-Trimmers: a led army keeps its flame")
	assert_false(DeepResearch.army_sheltered(s, s.find_army(led.id)))
	var chain := AscensionRules.with_nodes(s, WAKE, [_w("Lamp-Posts"), _w("Brighter Flare"), _w("Oath of the Lamp"), _w("The Beacon Chain")])
	var cap := chain.find_province(f.capital)
	for nid in cap.neighbors:
		var q := chain.find_province(String(nid))
		if q.owner.is_empty() and q.fort_level == 0:
			q.owner = WAKE
			assert_true(WickRules.harbour(chain, WAKE, q.id), "the Beacon Chain: land next to your fort is a harbour")
			break
	s.find_faction(WAKE).mandates.erase("kindling")  # whatever the default build holds, this ruler holds no Kindling
	assert_eq(WickRules.start_flame(s, WAKE), 1)
	var hot := AscensionRules.with_nodes(s, WAKE, [_w("Lych-Ways"), _w("Thicker Tallow"), _w("Oath of the Procession"), _w("The Long Procession"),
		_w("Grave-Gleaning"), _w("Nothing Wasted")])
	assert_eq(WickRules.start_flame(hot, WAKE), 2, "Nothing Wasted: Kindling's rule")
	assert_eq(int(MarkRules.risen_rule(hot, WAKE).every), 3, "Lych-Ways: every 3 turns")
	assert_eq(int(MarkRules.risen_rule(s, WAKE).every), int(MarkData.ROWS.candlewake.risen.every))
	assert_eq(DeepResearch.pour_stage(hot, WAKE, 3), MarkData.stage_index(WAKE, "wake_line"), "the Long Procession: candlebeasts on the Wake-Line")
	assert_eq(DeepResearch.pour_stage(s, WAKE, 3), 3)
	var wardens := hot.find_faction(WAKE).unit_types[0]
	assert_eq(RulerRules.recruit_price(hot, WAKE, wardens), 5, "Death-Duty: Tallow Levy's price")
	assert_eq(AscensionRules.effect_int(hot, WAKE, "harvest_bonus"), 1, "Grave-Gleaning: every Harvest raises one more")
	assert_true(hot.validate([]) and noon.validate([]), "the states are valid")
	var golden := AscensionRules.with_nodes(s, WAKE, [_w("Sitting Up Early"), _w("The Sealing"), _w("Oath of the Kept"), _w("Golden Wake")])
	assert_eq(AscensionRules.branch(golden, WAKE), "golden_wake")
	assert_true(MagicRules.knows(golden, WAKE, "wax_skin"))
	assert_true(golden.validate([]))


# --- Research: Two tracks (the Oath track on a deed currency) ------------------------------------------

func _tracks() -> GameState:
	return _state(true, "standard", {"oath_track": true})


func test_two_tracks_is_off_unless_asked_and_brings_the_deep_trees() -> void:
	assert_false(_state().oath_track, "a deep game is single-currency unless asked")
	assert_false(DeepResearch.is_tracks(_state(), CROWN))
	var s := _tracks()
	assert_true(s.oath_track and s.deep_research, "two tracks plays the deep trees")
	assert_true(DeepResearch.is_tracks(s, CROWN))
	assert_false(DeepResearch.is_tracks(s, CLANS) and not DeepPathData.OATH_TRACK.has(CLANS), "a faction without a row buys its whole tree with research")
	assert_true(RulesCodex.ENTRIES.has("oath_track"))
	var p: Dictionary = DeepPathData.OATH_TRACK[CROWN].prices.standard
	for pace in PaceData.ORDER:
		assert_true(DeepPathData.OATH_TRACK[CROWN].prices.has(pace), "%s prices the Oath track" % pace)
	assert_true(RulesCodex.text_for("deeds_kingdom", [CROWN]).contains("cost %d, %d and %d Fealty at Standard" % [p.oath, p.becoming, p.height]), "the Codex quotes the prices")
	for fid in DeepPathData.OATH_TRACK:
		assert_true(RulesCodex.ENTRIES.has("deeds_" + fid), "%s has its deeds page" % fid)
	assert_eq(int(AscensionRules.research_rate(s, CROWN).rate), 7, "no Scriptoria there: the capital 5 and the ruler at home 2")
	assert_false(s.to_dict().is_empty())
	assert_true(GameState.from_dict(s.to_dict(), []).oath_track, "a save carries it")


func test_an_oath_step_is_its_own_target_paid_in_fealty() -> void:
	var s := _with(_tracks(), [_id("Remount Stables"), _id("Siege Foundry")])
	var f := s.find_faction(CROWN)
	var oath := _id("Oath of the Forge")
	assert_true(DeepResearch.paid_by_deeds(s, CROWN, oath))
	assert_false(DeepResearch.paid_by_deeds(s, CROWN, _id("Siege Foundry")), "a Work is research")
	assert_eq(DeepResearch.oath_price(CROWN, oath), 10)
	AscensionRules.set_target(s, CROWN, _id("Field Surgeons"))
	AscensionRules.set_target(s, CROWN, oath)
	assert_eq(f.oath_target, oath, "the Oath is the Oath track's target")
	assert_eq(f.research_target, _id("Field Surgeons"), "and research goes on beside it")
	assert_eq(String(AscensionRules.node_state(s, CROWN, oath).state), AscensionRules.RESEARCHING)
	f.research_points = 500
	f.renown = 9
	var r1 := TurnResolver.resolve(s, {CROWN: [], CLANS: []}, 5)
	var a: GameState = r1.new_state
	assert_false(AscensionRules.has_node(a, CROWN, oath), "9 Fealty does not swear a 10 Fealty Oath, whatever the research")
	assert_true(AscensionRules.has_node(a, CROWN, _id("Field Surgeons")), "research was spent on research")
	a.find_faction(CROWN).renown = 24
	var r2 := TurnResolver.resolve(a, {CROWN: [], CLANS: []}, 6)
	var b: GameState = r2.new_state
	var g := b.find_faction(CROWN)
	assert_true(AscensionRules.has_node(b, CROWN, oath), "the Oath is sworn when the Fealty is there")
	assert_eq(AscensionRules.branch(b, CROWN), "living_iron")
	assert_eq(g.oath_target, _id("Living Iron"), "the Becoming is the next target")
	assert_eq(r2.events.filter(func(e): return String(e.type) == "oath_sworn").size(), 1, "and it is announced")
	assert_true(g.renown >= 14 and g.renown < 24, "10 was paid (and the floor may have paid in)")
	var r3 := TurnResolver.resolve(b, {CROWN: [], CLANS: []}, 7)
	assert_eq(AscensionRules.transformation(r3.new_state, CROWN), "crown_living_iron", "the Becoming follows when its 14 is there")
	assert_true(r3.new_state.validate([]))
	assert_eq(GameState.from_dict(r3.new_state.to_dict(), []).to_dict(), r3.new_state.to_dict(), "and it saves")


func test_fealty_is_earned_by_deeds() -> void:
	var s := _tracks()
	var f := s.find_faction(CROWN)
	assert_true(DeepResearch.deeds(s, CROWN, [], 1).is_empty(), "nothing on an odd turn with no deed")
	assert_eq(int(DeepResearch.deeds(s, CROWN, [], 2).gain), 1, "the floor: 1 every second turn while the capital stands")
	var land: Province = null
	for p in s.provinces:
		if p.owner.is_empty():
			land = p
			break
	land.owner = CROWN
	land.owned_since = 4
	assert_true(DeepResearch.deeds(s, CROWN, [], 5).is_empty(), "taken a turn ago: not yet held")
	var held := DeepResearch.deeds(s, CROWN, [], 7)
	assert_eq(int(held.gain), 2, "held 3 turns: 2")
	assert_true(DeepResearch.deeds_text(s, CROWN, held).contains("earned 2 Fealty"))
	var keep := {"type": "fort_built", "factions": [CROWN], "numbers": {"level": 2}}
	var pal := {"type": "fort_built", "factions": [CROWN], "numbers": {"level": 1}}
	var won := {"type": "battle", "factions": [CLANS, CROWN], "armies": ["a", "b"], "numbers": {"winner": CROWN, "defender": CROWN}}
	var away := {"type": "battle", "factions": [CLANS, CROWN], "armies": ["a", "b"], "numbers": {"winner": CROWN, "defender": CLANS}}
	assert_eq(int(DeepResearch.deeds(s, CROWN, [keep, pal, won, away], 9).gain), 4 + 3 + 2, "a keep 4, a palisade 3, a battle won defending 2; an attack pays nothing")
	for p in s.provinces:
		if p.owner.is_empty():
			p.owner = CLANS
	assert_true(DeepResearch.behind_on_land(s, CROWN))
	var behind := DeepResearch.deeds(s, CROWN, [keep], 10)
	assert_eq(int(behind.gain), 8 + 1, "behind on land: deeds count double, the floor does not")
	assert_true(bool(behind.doubled))
	assert_true(DeepResearch.deeds(s, CLANS, [keep], 10).is_empty() or DeepPathData.OATH_TRACK.has(CLANS))
	assert_true(DeepResearch.track_line(s, CROWN).begins_with("Fealty 0"))
	f.renown = 6
	f.oath_target = _id("Oath of the Forge")
	assert_eq(DeepResearch.track_line(s, CROWN), "Fealty 6 · Oath of the Forge at 10")


func test_the_computer_orders_its_oath_beside_its_research() -> void:
	var s := _tracks()
	assert_eq(DeepResearch.step(AIPaths.deep_order_for(s, CROWN, "forge")), "opening")
	assert_eq(AIPaths.deep_order_for(_with(s, [_id("Remount Stables")]), CROWN, "forge"), _id("Oath of the Forge"), "on two tracks an Oath needs only its Opening")
	assert_false(AscensionRules.check_research(_with(_state(), [_id("Remount Stables")]), CROWN, _id("Oath of the Forge")).is_empty(), "in a single-currency game it still needs a Work")
	var two := _with(s, [_id("Remount Stables"), _id("Wardens of Law")])
	assert_eq(AIPaths.deep_order_for(two, CROWN, "forge"), _id("Oath of the Forge"), "the Oath as soon as it may be chosen")
	AscensionRules.set_target(two, CROWN, _id("Oath of the Forge"))
	var next := AIPaths.deep_order_for(two, CROWN, "forge")
	assert_false(DeepResearch.is_oath_step(next), "then research goes on: %s" % next)
	assert_true(AscensionRules.check_research(two, CROWN, next).is_empty())
	var card := PathView.card(two, CROWN, _id("Living Iron"))
	assert_eq(String(card.currency), "Fealty")
	assert_eq(int(card.cost), 14)


func test_glory_cannot_be_hoarded_and_remembrance_is_a_tide() -> void:
	var s := _tracks()
	assert_true(DeepResearch.is_tracks(s, CLANS))
	var won := {"type": "battle", "factions": [CLANS, CROWN], "armies": ["a", "b"], "numbers": {"winner": CLANS, "defender": CROWN}}
	var hold := {"type": "battle", "factions": [CLANS, IndependentData.FACTION_ID], "armies": ["a", "b"], "numbers": {"winner": CLANS}}
	var took := {"type": "captured", "factions": [CLANS, CROWN], "armies": ["a"], "numbers": {"fort_level": 2}}
	assert_eq(int(DeepResearch.deeds(s, CLANS, [won, hold, took], 3).gain), 3 + 1 + 1 + 5, "a rival beaten 3, a Free Hold 1, a province 1, its fort 5")
	assert_false(DeepPathData.OATH_TRACK[CLANS].deeds.has("tempo"), "taking land fast is every faction's habit, so it is no deed of the Clans")
	assert_true(DeepResearch.deeds(s, CLANS, [hold], 11).is_empty(), "a Free Hold pays nothing after turn 10")
	var f := s.find_faction(CLANS)
	f.renown = 40
	DeepResearch.trim_hoard(s, CLANS)
	assert_eq(f.renown, 6, "Glory above the price of the next step (the Oath's 6) is lost")
	var crown := s.find_faction(CROWN)
	crown.renown = 40
	DeepResearch.trim_hoard(s, CROWN)
	assert_eq(crown.renown, 40, "Fealty is banked")
	var w := _wake_state()
	w.oath_track = true
	assert_eq(DeepResearch.mode(WAKE), "tide")
	assert_eq(DeepResearch.level(w, WAKE), 0, "the capital's own Deep Wake does not count")
	var oath := _w("Oath of the Kept")
	assert_eq(DeepResearch.mark(w, WAKE, oath), 10)
	assert_eq(DeepResearch.mark(w, WAKE, _w("Golden Wake")), 24)
	assert_eq(DeepResearch.mark(w, WAKE, _w("Candlemass")), 54)
	var ready := AscensionRules.with_nodes(w, WAKE, [_w("Sitting Up Early"), _w("The Sealing")])
	var wf := ready.find_faction(WAKE)
	AscensionRules.set_target(ready, WAKE, oath)
	wf.renown = 9
	assert_true(String(DeepResearch.oath_step(ready, WAKE, 1).done).is_empty(), "below the mark")
	wf.renown = 10
	assert_eq(String(DeepResearch.oath_step(ready, WAKE, 1).done), oath, "at the mark the step is taken")
	assert_eq(wf.renown, 10, "and nothing is spent")
	assert_eq(wf.oath_target, _w("Golden Wake"))


func test_a_bigger_land_costs_more_in_proportion() -> void:
	var s := _tracks()
	assert_true(s.provinces.size() <= DeepResearch.LAND_BASE, "the default map is no bigger than the land the prices were set on")
	assert_eq(DeepResearch.land_price(s, 35), 35, "so its prices are the table's")
	var big := _tracks()
	while big.provinces.size() < 27:
		var p := Province.new()
		p.id = "extra_%d" % big.provinces.size()
		p.name = p.id
		big.provinces.append(p)
	assert_eq(DeepResearch.land_price(big, 20), 30, "27 provinces: half again")
	assert_eq(DeepResearch.land_price(big, 35), 55, "to the nearest 5 (52.5)")
	assert_eq(DeepResearch.land_price(big, 10, 1), 15, "the Oath track to the nearest 1")
	assert_eq(AscensionRules.price(big, CROWN, _id("Dawn Chapels")), 30)
	assert_eq(DeepResearch.mark(big, CROWN, _id("Oath of the Forge")), 15)
	assert_eq(DeepResearch.land_words(27), "50% more")
	assert_eq(DeepResearch.land_words(18), "")
	assert_true(RulesCodex.text("deep_research").contains("provinces over 18"))


func test_the_crowns_gold_for_land_tapers_on_a_deep_tree() -> void:
	var s := _with(_state(), [_id("Market Charters")])
	var plain := GameState.create(11, [CROWN, CLANS], ALL, {}, [])
	var n := 0
	for i in 7:  # seven plains provinces of the Crown's, whatever the map made them
		for st in [s, plain]:
			st.provinces[i].terrain = "plains"
			st.provinces[i].owner = CROWN
		n += 1
	for i in range(7, s.provinces.size()):
		for st in [s, plain]:
			if st.provinces[i].terrain == "plains":
				st.provinces[i].terrain = "hills"
	var paid := 0
	for p in s.provinces:
		for part in AscensionRules.income_parts(s, p):
			if String(part.key) == "path_crown_charters":
				paid += int(part.value)
	assert_eq(paid, 2 * 4 + 1 * (n - 4), "Market Charters: 2 in the first four plains provinces, 1 in each after")
	assert_eq(DeepResearch.tithe_count(s, CROWN, 10), 6 + 2, "Tithe of Light counts the first six provinces and half the rest")
	assert_eq(DeepResearch.tithe_count(s, CLANS, 10), 10, "only a faction with a row tapers")
	assert_eq(DeepResearch.tithe_count(plain, CROWN, 10), 10, "and only on a deep tree")
	var today := AscensionRules.with_nodes(plain, CROWN, ["crown_charters"])
	var paid_today := 0
	for p in today.provinces:
		for part in AscensionRules.income_parts(today, p):
			paid_today += int(part.value)
	assert_eq(paid_today, 2 * n, "today's tree pays as it always did")


func test_the_panel_shows_the_oath_track_what_is_held_the_three_steps_and_the_next_deed() -> void:
	assert_eq(DeepResearch.oath_column(_state(), CROWN), {}, "a single-currency deep game has no Oath track to show")
	var s := _with(_tracks(), [_id("Remount Stables")])
	var bare := DeepResearch.oath_column(s, CROWN)
	assert_eq(bare.steps.map(func(st): return String(st.line)), ["Oath · 10", "Becoming · 14", "Height · 30"], "before a road is chosen: the steps and their prices")
	s.find_faction(CROWN).renown = 6
	AscensionRules.set_target(s, CROWN, _id("Oath of the Forge"))
	var col := DeepResearch.oath_column(s, CROWN)
	assert_eq(String(col.name), "Fealty")
	assert_eq(int(col.held), 6)
	assert_eq(col.steps.map(func(st): return String(st.line)), ["Oath of the Forge · 6 of 10", "Living Iron · 14", "The Iron Law · 30"])
	assert_eq(String(col.steps[0].state), "chosen")
	assert_eq(String(col.deed_line), "Raise a palisade: +3 Fealty", "nothing newly taken: the deed named is a palisade")
	var taken: Province = null
	for p in s.provinces:
		if p.owner.is_empty() or IndependentData.is_independent(p.owner):
			taken = p
			break
	taken.owner = CROWN
	s.current_turn = 4  # turn 5 is being played; taken on turn 3, it pays at the end of turn 6
	taken.owned_since = 3
	assert_eq(String(DeepResearch.oath_column(s, CROWN).deed_line), "Hold %s 2 more turns: +2 Fealty" % taken.name)
	var sworn := _with(s, [_id("Oath of the Forge")])
	assert_eq(String(DeepResearch.oath_column(sworn, CROWN).steps[0].line), "Oath of the Forge · done")
	var clans := DeepResearch.oath_column(s, CLANS)
	assert_eq(String(clans.name), "Glory")
	assert_true(String(clans.deed_line).ends_with("Glory"), "the Clans are told their own deed: %s" % String(clans.deed_line))
	var panel := ResearchPanel.new()
	panel.show_for(s, CROWN, [], true)
	var band := panel.find_child("OathTrack", true, false)
	assert_true(band != null, "the Oath track is in the panel's second column")
	assert_eq(band.find_child("Held", true, false).text, "Fealty: 6 held")
	assert_eq(band.find_child("Step_oath", true, false).text, "Oath of the Forge · 6 of 10")
	assert_true(band.find_child("NextDeed", true, false).text.begins_with("Hold "))
	assert_false(band.find_child("Held", true, false).tooltip_text.is_empty(), "how it is earned is on hover")
	panel.show_for(_state(), CROWN, [], true)
	assert_true(panel.find_child("OathTrack", true, false) == null, "and none in a single-currency game")
	panel.free()


## 12-30 (Alex, playing: "I am still seeing the older Magic trees"): on a deep tree the Magic tab is a book, not today's tree greyed out.
func test_the_magic_tab_is_a_spellbook_on_a_deep_tree() -> void:
	var s := _with(_state(), [_id("Dawn Chapels")])
	var seen := {}
	for col in MagicView.columns(s, CROWN):
		for c in col.cards:
			seen[String(c.node)] = String(c.state_line)
			assert_true(bool(c.get("page", false)), "%s is a page" % c.node)
	assert_eq(seen.sunlance, "Known")
	assert_true(String(seen.dawn_blessing).begins_with("Taught by The Dawn Office, on the Dawn Road"), String(seen.dawn_blessing))
	var panel := ResearchPanel.new()
	panel.show_for(s, CROWN, [], true)
	panel.show_magic()
	assert_eq(panel.title_label.text, "Magic: your spells")
	assert_eq(panel.buttons.size(), 0, "nothing is researched here")
	for nid in panel.cards:
		assert_true((panel.cards[nid] as Control).find_child("Cost", true, false) == null, "%s shows no price of today's tree" % nid)
	panel.show_for(_state(false), CROWN, [], true)
	panel.show_magic()
	assert_eq(panel.title_label.text, "Research: Magic (the arcana)", "today's tree keeps its own")
	assert_true(panel.buttons.size() > 0)
	panel.free()


## 12-30: the first games play the new trees without magic, and a step that only teaches a spell must not be sold as one there.
func test_a_spell_step_says_so_in_a_game_without_magic() -> void:
	var nid := _id("Dawn Chapels")
	assert_true(DeepResearch.only_spells(nid))
	assert_false(DeepResearch.only_spells(_id("Remount Stables")))
	assert_eq(String(PathView.card(_state(), CROWN, nid).short), "Teaches Sunlance")
	var bare := _state()
	bare.magic = false
	var plain := PathView.card(bare, CROWN, nid)
	assert_eq(String(plain.short), "Opens the road")
	assert_true(String(plain.detail).contains("without magic"), String(plain.detail))


func test_the_first_games_play_the_new_trees() -> void:
	for scenario in FirstGameData.SCENARIOS:
		var c := FirstGameSetup.config(scenario)
		assert_true(bool(c.get("deep_research", false)) and bool(c.get("oath_track", false)), "%s plays Two tracks" % scenario)
