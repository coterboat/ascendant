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


func _with(s: GameState, ids: Array) -> GameState:
	return AscensionRules.with_nodes(s, CROWN, ids)


func _id(name: String) -> String:
	for nid in DeepResearch.node_ids(CROWN):
		if String(DeepResearch.node(nid).name) == name:
			return nid
	assert_true(false, "the Crown's deep tree has a node called %s" % name)
	return ""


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
	for r in DeepResearch.roads(CROWN):
		var seq := AIPaths.deep_sequence(CROWN, String(r.id))
		assert_eq(seq.size(), 4 + 6 + 9, "the plan holds every node a sworn faction can reach")
		assert_eq(seq.slice(0, 4).map(func(n): return DeepResearch.step(n)), ["opening", "work", "oath", "becoming"], "it goes straight down its road")
		var state := s
		for nid in seq:
			assert_true(AscensionRules.check_research(state, CROWN, AIPaths.next_node(state, CROWN, seq)).is_empty())
			assert_eq(AIPaths.next_node(state, CROWN, seq), nid, "the plan is in an order the rules allow")
			state = _with(state, [nid])
		assert_eq(DeepResearch.sworn_road(state, CROWN), String(r.id))
		assert_eq(AIPaths.choose_road(state, 1, 0, "warrior_king", CROWN), String(r.id), "a sworn computer stays on its road")
		assert_true(AscensionRules.path_complete(state, CROWN), "and then nothing is left it can research")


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
	assert_false(screen.config().has("deep_research"), "off unless picked")
	screen.set_deep_research(true)
	if screen.paths_on():
		assert_eq(screen.config().get("deep_research", false), true)
	screen.set_deep_research(false)
	assert_false(screen.config().has("deep_research"))
	screen.free()
