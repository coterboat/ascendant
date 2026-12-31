class_name AscensionRules
## Research and the paths of ascension (M4, design/M4_ASCENSION.md §2, §3; M4-1, #66). Pure functions over
## GameState and data/paths.gd (PathData): no nodes, no scenes, no randomness. This is the single source
## the resolver, Forecast, Breakdown, RulerRules' unit, income and price numbers, the AI and every screen
## read, so a number can never disagree with itself. Player-facing text: RulesCodex "research*", "path*",
## "node_*", "fork", "oath", "lock_in", "transformation", "forsworn" and the Oaths' economy rules.
##
## Paths are OPT-IN at game setup (§1.3): GameState.with_paths(seed, builds) is the rulers game plus a path
## for every faction (GameState.paths). In any other game every function here reads "no paths": no parts,
## no research, no events, so M1 and M2 games are byte-identical to before.
##
## Reading a faction's path (for M4-2 .. M4-6):
##   has_paths(state)                          the game has paths
##   researched(state, fid)                    node ids, in the order done; researched_turn(state, fid, nid)
##   has_node(state, fid, nid), branch(state, fid)   the sworn side ("celestial_host", ...) or ""
##   research_points(state, fid), research_target(state, fid)   the pool and the target ("" for none).
##                                             The target is PRIVATE (§3.3): only its own faction's screens
##                                             may show it, and no event names it.
##   research_rate(state, fid)                 {"rate", "parts", "capital_held", "others", "text", "short", "gained_short"}
##   node_state(state, fid, nid)               {"state", "code", "reason"}: researched, researching,
##                                             available, needs (with the missing node) or closed (and why)
##   check_research(state, fid, nid)           {} or {"code", "reason"}: the ResearchOrder rule
##   available_nodes(state, fid), path_complete(state, fid)
##   eta(cost, pool, rate)                     turns, counting this one as 1 (§2.3); -1 at rate 0
## The research phase (TurnResolver._research_phase calls these, for each faction in id order):
##   research_step(state, fid, turn)           gain, then complete the target if paid for (in place)
##   apply_node(state, fid, nid, turn)         record it, swear the Oath, apply the §3.4 hp rule
##   set_target(state, fid, nid)               the orders phase, after check_research
##   with_nodes(state, fid, ids)               a copy with those nodes applied (previews, tests)
## Number effects (RulerRules.unit_stats, unit_max_hp, price_mods and province_income_parts add these):
##   unit_parts(state, fid, ut)                {"hp"|"attack"|"defense"|"morale": [part]}, regular units only
##   unit_hp_bonus(state, fid, ut)             the sum of the hp parts
##   price_parts(state, fid, ut)               [part] on the recruit price (Remount Stables, Living Iron)
##   income_parts(state, province)             [part] on a province's income (Market Charters, Tithe of
##                                             Light, Deep Mines, Bounty of the Wild)
##   A part is {"key": "path_<node id>", "node", "name", "value", "note", "codex", "mandate": ""}. ("mandate"
##   is empty so AutoBattleResolver._unit_mods, which keys parts by mandate, reads it without error; M4-3
##   keys path parts by "key".)
## Text: gained_text (and gained_line, as the report reads it), done_text, sworn_text, effect_preview, rate_text, closed_reason.
## Transformations on the map (M4-2, #67; §3.4, §4, §6):
##   apply_node also changes the roster: rename in place (same id), new_unit_type joins it
##   transformation(state, fid), people_name, unit_title, base_unit_name, province_rule
##   opened_mandates, forsworn_by, opening_node        RulerRules.available_mandates / sacrifice_check read these
##   blood_levy_divisor, arrival_hp, arrival_text      Blood Levy (price_parts has its price part)
##   capture_gold, raided_text                         Raiding Parties (TurnResolver's capture phase)
##   has_forest_stride, forest_stride_why              Forest Stride (TurnResolver._check_road_move)
##   wild_spread_picks, heal_targets, province_rules_step, after_research   the research phase's province
##                                                     rules and their forecasts (Forecast.province_rules)
##   transformed_text, wild_spread_text, healed_text, province_rule_sentence, terrain_note

const RESEARCHED := "researched"
const RESEARCHING := "researching"
const AVAILABLE := "available"
const NEEDS := "needs"
const CLOSED := "closed"
## A path part's key, and its factor id in battle reports: "path_crown_arbalests".
const PART_PREFIX := "path_"
## The unit stats a path part can change in unit_parts ("cost" goes through price_parts).
const UNIT_STATS := ["hp", "attack", "defense", "morale"]
## Player-facing words for the unit stats a node changes.
const STAT_WORDS := {"hp": "maximum hit points", "attack": "attack", "defense": "defense", "morale": "morale"}

static var _nodes_by_id := {}


# --- data lookups ---------------------------------------------------------------------------------

## The faction's path: {"id", "name", "codex", "nodes"}, or {} for a faction without one. CW-4: the Candlewake's is in
## PathData.PREVIEW_PATHS, behind their preview; the shipped PATHS stay as they are.
static func path_data(faction_id: String) -> Dictionary:
	return PathData.PATHS.get(faction_id, PathData.PREVIEW_PATHS.get(faction_id, {}))


## "the Sunstone Path", or "" for a faction without one.
static func path_name(faction_id: String) -> String:
	return String(path_data(faction_id).get("name", ""))


## The node ids of the faction's path, in data order (the panel's order).
static func node_ids(faction_id: String) -> Array:
	var out := []
	for n in path_data(faction_id).get("nodes", []):
		out.append(n.id)
	return out


## The node with this id, with its "faction" added, or {}. M5-5: the arcana's nodes (MagicData.ARCANA, each
## faction's magic research) are found here too, through this lookup; their kinds ("spell", "mastery") are their own,
## so is_ordinary, requires_any, node_ids and path_complete still count path nodes only.
static func node_data(node_id: String) -> Dictionary:
	if _nodes_by_id.is_empty():
		for table in [PathData.PATHS, PathData.PREVIEW_PATHS]:  # CW-4: the Candlewake's path too
			for fid in table:
				for n in table[fid].nodes:
					var copy: Dictionary = n.duplicate(true)
					copy["faction"] = fid
					_nodes_by_id[n.id] = copy
		for table in [MagicData.ARCANA, MagicData.PREVIEW_ARCANA]:  # CW-5: the Candlewake's arcana too
			for fid in table:
				for n in table[fid]:
					var copy: Dictionary = n.duplicate(true)
					copy["faction"] = fid
					_nodes_by_id[n.id] = copy
	if not _nodes_by_id.has(node_id) and DeepResearch.is_node(node_id):  # 12-22: the deep trees' nodes (DeepPathData)
		return DeepResearch.node(node_id)
	return _nodes_by_id.get(node_id, {})


## True for an arcana node (a spell or a mastery node, M5-5), false for a path node.
static func is_arcana(node_id: String) -> bool:
	var kind := node_kind(node_id)
	return kind == MagicData.SPELL or kind == MagicData.MASTERY_KIND


## The faction's arcana node ids (§4 of design/M5_MAGIC_FOG.md), in the Magic tab's order.
static func arcana_ids(faction_id: String) -> Array:
	return MagicRules.arcana_ids(faction_id)


static func node_name(node_id: String) -> String:
	return String(node_data(node_id).get("name", "an unknown node"))


## What `node_id` costs in research at `pace` (GameState.pace; PaceData prices a node by its kind, and "" is Quick, the node's own
## "cost"). A rule passes the pace of the state it resolves; a screen with no state at hand passes PaceData.shown.
static func node_cost(node_id: String, pace: String = "") -> int:
	if DeepResearch.is_node(node_id):
		return DeepResearch.list_price(node_id, pace)  # 12-22: a deep node's list price; price() adds Breadth
	var n := node_data(node_id)
	return PaceData.research_cost(pace, PaceData.research_key(n), int(n.get("cost", 0)))


## What `faction_id` pays for `node_id` in this game now: node_cost at the game's pace, and for a deep node Breadth on top
## (DeepResearch.price). Rules and forecasts that know the faction read this.
static func price(state: GameState, faction_id: String, node_id: String) -> int:
	if DeepResearch.is_node(node_id) and DeepResearch.is_deep(state, faction_id):
		return DeepResearch.price(state, faction_id, node_id)
	return node_cost(node_id, state.pace if state != null else "")


## The nodes `faction_id` researches in this game, in the panel's order: its deep tree in a game that plays one
## (DeepResearch.is_deep), else node_ids.
static func nodes_for(state: GameState, faction_id: String) -> Array:
	return DeepResearch.node_ids(faction_id) if DeepResearch.is_deep(state, faction_id) else node_ids(faction_id)


static func node_kind(node_id: String) -> String:
	return String(node_data(node_id).get("kind", ""))


## "tier I", "tier II", "Oath" or "transformation"; for the arcana "tier I spell", "tier II ritual", "mastery" or
## "tier III greater working".
static func kind_name(node_id: String) -> String:
	if is_arcana(node_id):
		return String(MagicData.KIND_NAMES.get(String(node_data(node_id).get("tier", "")), ""))
	if DeepResearch.is_node(node_id):
		return DeepResearch.step_name(node_id)
	return String(PathData.KIND_NAMES.get(node_kind(node_id), ""))


static func is_ordinary(node_id: String) -> bool:
	return PathData.ORDINARY.has(node_kind(node_id))


static func is_oath(node_id: String) -> bool:
	return node_kind(node_id) == PathData.OATH


static func node_effects(node_id: String) -> Dictionary:
	return node_data(node_id).get("effects", {})


## The node as running text: "the Oath of the Dawn" (Oaths take "the"), "Drillyard".
static func node_ref(node_id: String) -> String:
	return "the " + node_name(node_id) if is_oath(node_id) else node_name(node_id)


static func branch_data(branch_id: String) -> Dictionary:
	return PathData.BRANCHES.get(branch_id, PathData.PREVIEW_BRANCHES.get(branch_id, {}))


## The sides of `faction_id`'s fork, in data order: the shipped table's, then the preview's (CW-4: the Candlewake's).
static func branches_for(faction_id: String) -> Array:
	var out := []
	for table in [PathData.BRANCHES, PathData.PREVIEW_BRANCHES]:
		for b in table:
			if String(table[b].faction) == faction_id:
				out.append(String(b))
	return out


## The people a side of the fork makes: "Celestial Host".
static func branch_name(branch_id: String) -> String:
	return String(branch_data(branch_id).get("name", ""))


## The side as running text: "the Celestial Host", "Living Iron".
static func branch_ref(branch_id: String) -> String:
	return String(branch_data(branch_id).get("ref", branch_name(branch_id)))


## The other side of the faction's fork ("" when `branch_id` isn't one of its sides).
static func other_branch(faction_id: String, branch_id: String) -> String:
	if String(branch_data(branch_id).get("faction", "")) != faction_id:
		return ""
	for b in branches_for(faction_id):
		if b != branch_id:
			return b
	return ""


## An Oath's economy rule name ("Tithe of Light"), or "".
static func economy_rule_name(node_id: String) -> String:
	return String(economy_rule_data(node_id).get("name", ""))


## An Oath's economy rule {"name", "codex"} (PathData.ECONOMY_RULES; CW-4: the Candlewake's preview ones), or {}.
static func economy_rule_data(node_id: String) -> Dictionary:
	return PathData.ECONOMY_RULES.get(node_id, PathData.PREVIEW_ECONOMY_RULES.get(node_id, {}))


## A transformation's new unit as data (PathData.NEW_UNITS; CW-4: the Candlewake's preview ones), or {}.
static func new_unit_data(unit_id: String) -> Dictionary:
	return PathData.NEW_UNITS.get(unit_id, PathData.PREVIEW_NEW_UNITS.get(unit_id, {}))


static func is_new_unit(unit_id: String) -> bool:
	return not new_unit_data(unit_id).is_empty()


## A transformation's province rule as data {"name", "codex"} (PathData.PROVINCE_RULES; CW-4: the preview's), or {}.
static func province_rule_data(rule_id: String) -> Dictionary:
	return PathData.PROVINCE_RULES.get(rule_id, PathData.PREVIEW_PROVINCE_RULES.get(rule_id, {}))


## CW-4: the sum of an integer path effect `key` over `faction_id`'s researched nodes (0 without paths): wake_sooner,
## wake_gold, flare_damage, harvest_bonus.
static func effect_int(state: GameState, faction_id: String, key: String) -> int:
	var out := 0
	for nid in researched(state, faction_id):
		out += int(node_effects(nid).get(key, 0))
	return out


## CW-4: the largest of an integer path effect `key` over the researched nodes, or 0: flame_cap, idle_loss, pyre_roads.
static func effect_max(state: GameState, faction_id: String, key: String) -> int:
	var out := 0
	for nid in researched(state, faction_id):
		out = maxi(out, int(node_effects(nid).get(key, 0)))
	return out


## CW-4: a dictionary path effect `key` from the researched nodes (the last one researched that has it), or {}: risen,
## siphon_heal.
static func effect_dict(state: GameState, faction_id: String, key: String) -> Dictionary:
	var out := {}
	for nid in researched(state, faction_id):
		var v = node_effects(nid).get(key)
		if v is Dictionary:
			out = v
	return out


# --- reading a game -------------------------------------------------------------------------------

static func has_paths(state: GameState) -> bool:
	return state != null and state.paths


## Node ids the faction has researched, in the order done ([] without paths).
static func researched(state: GameState, faction_id: String) -> Array:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	if f == null:
		return []
	var out := []
	for r in f.researched:
		out.append(String(r.get("node", "")))
	return out


static func has_node(state: GameState, faction_id: String, node_id: String) -> bool:
	return researched(state, faction_id).has(node_id)


## The turn at whose end the node was done, or 0 when it isn't researched.
static func researched_turn(state: GameState, faction_id: String, node_id: String) -> int:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	if f == null:
		return 0
	for r in f.researched:
		if String(r.get("node", "")) == node_id:
			return int(r.get("turn", 0))
	return 0


## The side of the fork the faction swore to ("celestial_host", ...), or "" before its Oath.
static func branch(state: GameState, faction_id: String) -> String:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	return f.path_branch if f else ""


static func research_points(state: GameState, faction_id: String) -> int:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	return f.research_points if f else 0


## The faction's research target, or "". Private to that faction (§3.3).
static func research_target(state: GameState, faction_id: String) -> String:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	return f.research_target if f else ""


## M5-5: true when nothing at all is left to research: the path is complete and, in a game with magic, every arcana
## node is researched or closed too. Research is then sold for gold, in magic games only (MagicRules.research_sold).
static func all_complete(state: GameState, faction_id: String) -> bool:
	if not path_complete(state, faction_id):
		return false
	if not MagicRules.has_magic(state):
		return true
	if DeepResearch.is_deep(state, faction_id):
		return true  # 12-22: on a deep tree the arcana come with the roads
	for nid in arcana_ids(faction_id):
		var st := String(node_state(state, faction_id, nid).state)
		if st != RESEARCHED and st != CLOSED:
			return false
	return true


## True when nothing is left to research: every node is researched or closed (§2.2: "Path complete").
static func path_complete(state: GameState, faction_id: String) -> bool:
	if not has_paths(state) or path_data(faction_id).is_empty():
		return false
	for nid in nodes_for(state, faction_id):
		if DeepResearch.paid_by_deeds(state, faction_id, nid):
			continue  # 12-23: research buys none of the Oath track there
		var st := String(node_state(state, faction_id, nid).state)
		if st != RESEARCHED and st != CLOSED:
			return false
	return true


## The names of the path's steps `faction_id` has still to do before path_complete says yes, in the tree's order (12-23: two fresh players who
## had their transformation could not tell why the path did not count as finished).
static func steps_left(state: GameState, faction_id: String) -> Array:
	var out := []
	if has_paths(state) and not path_data(faction_id).is_empty():
		for nid in nodes_for(state, faction_id):
			if not DeepResearch.paid_by_deeds(state, faction_id, nid) and not String(node_state(state, faction_id, nid).state) in [RESEARCHED, CLOSED]:
				out.append(node_name(nid))
	return out


# --- research per turn (§2.1) ---------------------------------------------------------------------

## What `faction_id` gains in this turn's research phase, from the provinces it owns as `state` stands:
## PathData.RESEARCH.capital for its capital, if it holds it, and RESEARCH.province for every other
## province it owns. The research phase runs after captures and Sworn Vassals, so it counts those.
## Returns {"rate", "capital_held", "capital_name", "others", "parts": [{"key", "name", "value", "note"}],
## "text" ("Research 9 a turn: Crownkeep 5 (your capital) and 4 from 4 other provinces"), "short"
## ("Crownkeep 5, 4 other provinces 4"), "gained_short"}. While no other province pays research, the player's words name
## the capital alone: "Research 5 a turn: Crownkeep 5 (your capital)" and "Crownkeep 5" (#281: "Crownkeep 5, 0 other
## provinces 0" read like a typo). "gained_short" is the research_gained sentence's list (gained_text), which names both
## parts whatever they pay, as every recorded game's digest has it. Rate 0 without paths.
static func research_rate(state: GameState, faction_id: String) -> Dictionary:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	if f == null:
		return {"rate": 0, "capital_held": false, "capital_name": "", "others": 0, "parts": [], "text": "", "short": "",
			"gained_short": ""}
	var cap := state.find_province(f.capital)
	var cap_name: String = cap.name if cap else "your capital"
	var held := cap != null and cap.owner == faction_id
	var others := 0
	for p in state.provinces:
		if p.owner == faction_id and p.id != f.capital:
			others += 1
	var cap_value := int(PathData.RESEARCH.capital) if held else 0
	var per := int(PathData.RESEARCH.province)
	var parts := [
		{"key": "capital", "name": "%s (capital)" % cap_name, "value": cap_value,
			"note": "%d while you hold your capital" % int(PathData.RESEARCH.capital) if held
				else "not held: your capital yields research only while you hold it"},
		{"key": "provinces", "name": _count(others, "other province", "other provinces"), "value": others * per,
			"note": "%d research for each province you own besides the capital" % per},
	]
	var rate := cap_value + others * per
	if DeepResearch.is_deep(state, faction_id):  # 12-22: the deep economy: land at half weight, the faction's own source, court
		parts = DeepResearch.research_parts(state, faction_id)
		rate = 0
		var bits := []
		for part in parts:
			rate += int(part.value)
			if int(part.value) > 0:
				bits.append("%s %d" % [String(part.name), int(part.value)])
		var listed := ", ".join(bits) if not bits.is_empty() else "nothing"
		return {"rate": rate, "capital_held": held, "capital_name": cap_name, "others": others, "parts": parts,
			"text": "Research %d a turn: %s" % [rate, listed], "short": listed, "gained_short": listed}
	var provinces := _count(others, "other province", "other provinces")
	var gained_short := "%s %d, %s %d" % [cap_name, cap_value, provinces, others * per]
	var text := "Research %d a turn: %s %d (your capital%s)" % [rate, cap_name, cap_value, "" if held else ", not held"]
	var short := "%s %d" % [cap_name, cap_value]
	if others * per > 0:
		text += " and %d from %s" % [others * per, provinces]
		short = gained_short
	var noon := NeutralRules.research_part(state, faction_id)  # 12-22: the Noonmarks it holds (none in a game as it ships)
	var court := LeaderRules.court_part(state, faction_id)  # 12-31: Open Court, on the short trees
	if not court.is_empty():
		parts.append(court)
		if int(court.value) > 0:
			rate += int(court.value)
			text = "Research %d a turn%s and %d from Open Court" % [rate, text.substr(text.find(":")), int(court.value)]
			gained_short += ", Open Court %d" % int(court.value)
			short = gained_short
	if not noon.is_empty():
		parts.append(noon)
		rate += int(noon.value)
		text = "Research %d a turn%s and %d from %s" % [rate, text.substr(text.find(":")), int(noon.value), String(noon.name)]
		gained_short += ", %s %d" % [String(noon.name), int(noon.value)]
		short = gained_short
	return {"rate": rate, "capital_held": held, "capital_name": cap_name, "others": others, "parts": parts,
		"text": text, "short": short, "gained_short": gained_short}


## The rate in one line for reasons and forecasts: "you gain 7 a turn".
static func rate_text(state: GameState, faction_id: String) -> String:
	return "you gain %d a turn" % int(research_rate(state, faction_id).rate)


# --- node states and the research order (§2.2, §3.1, §3.3) ----------------------------------------

## The state of `node_id` for `faction_id` now: {"state", "code", "reason"}.
##   researched    done ("Drillyard is already researched (done at the end of turn 3).")
##   researching   the current target, still legal
##   available     legal to research now
##   needs         a prerequisite is missing; code "needs_prerequisite" or "needs_two" (an Oath's any two)
##   closed        the other side of the fork, closed by the Oath it swore; or no node at all (codes
##                 "no_paths", "unknown_faction", "unknown_node", "foreign_node")
## Reasons are plain language for the panel and for a rejected ResearchOrder (§2.2):
##   "Arbalests needs Drillyard first. Drillyard costs 10 research; you have 4 and gain 7 a turn."
static func node_state(state: GameState, faction_id: String, node_id: String) -> Dictionary:
	var f := state.find_faction(faction_id)
	if f == null:
		return _st(CLOSED, "unknown_faction", "Those orders are for a faction that is not in this game.")
	if not has_paths(state):
		return _st(CLOSED, "no_paths", "This game has no paths, so there is nothing to research. Tick Paths when you set up a new game to play with them.")
	var n := node_data(node_id)
	if n.is_empty():
		return _st(CLOSED, "unknown_node", "'%s' is not something to research in this game." % node_id)
	if is_arcana(node_id) and not MagicRules.has_magic(state):  # M5-5: the arcana are magic's research
		return _st(CLOSED, "no_magic", "%s is magic, and this game is played without magic. Tick Magic when you set up a new game to play with it." % node_name(node_id))
	if DeepResearch.is_deep(state, faction_id) and String(n.faction) == faction_id:  # 12-22: a deep tree's own rules
		if DeepResearch.is_node(node_id):
			return DeepResearch.node_state(state, faction_id, node_id)
		if not has_node(state, faction_id, node_id):
			return DeepResearch.legacy_state(state, faction_id, node_id)  # today's nodes come with the deep ones there
	elif DeepResearch.is_node(node_id) and String(n.faction) == faction_id:
		return _st(CLOSED, "not_deep", "%s belongs to the deep research tree, and this game plays without it. Pick Research: Deep when you set up a new game." % node_name(node_id))
	if String(n.faction) != faction_id:
		return _st(CLOSED, "foreign_node", "%s is on the path of the %s, not of the %s." % [_cap(node_ref(node_id)),
			_faction_name(state, String(n.faction)), f.faction_name])
	var done_turn := researched_turn(state, faction_id, node_id)
	if has_node(state, faction_id, node_id):
		return _st(RESEARCHED, "already_researched", "%s is already researched (done at the end of turn %d)." % [
			_cap(node_ref(node_id)), done_turn] if done_turn > 0 else "%s is already researched." % _cap(node_ref(node_id)))
	var sworn := f.path_branch
	if not String(n.branch).is_empty() and not sworn.is_empty() and String(n.branch) != sworn:
		return _st(CLOSED, "closed", closed_reason(state, faction_id))
	var opener := String(n.get("oath_branch", ""))  # M5-5: only its school's aligned Oath opens a greater working
	if not opener.is_empty() and not sworn.is_empty() and opener != sworn:
		return _st(CLOSED, "closed", "Closed: you swore %s on turn %d, and only %s opens %s, the greater working of %s." % [
			node_ref(String(branch_data(sworn).get("oath", ""))), researched_turn(state, faction_id, String(branch_data(sworn).get("oath", ""))),
			node_ref(String(branch_data(opener).get("oath", ""))), node_name(node_id), MagicRules.school_name(String(n.get("school", "")))])
	var missing := []
	for r in n.requires:
		if not has_node(state, faction_id, String(r)):
			missing.append(String(r))
	if not missing.is_empty():
		var first := String(missing[0])
		return _st(NEEDS, "needs_prerequisite", "%s needs %s first. %s costs %d research; you have %d and gain %d a turn." % [
			_cap(node_ref(node_id)), node_ref(first), _cap(node_ref(first)), price(state, faction_id, first), f.research_points,
			int(research_rate(state, faction_id).rate)])
	var any := int(n.get("requires_any", 0))
	if any > 0:
		var ordinary := []
		var done := []
		for nid in node_ids(faction_id):
			if is_ordinary(nid):
				ordinary.append(node_name(nid))
				if has_node(state, faction_id, nid):
					done.append(node_name(nid))
		if done.size() < any:
			var have := "you have researched none yet" if done.is_empty() \
				else "you have researched %d: %s" % [done.size(), _and_list(done)]
			return _st(NEEDS, "needs_two", "%s needs any %d of the %d ordinary nodes first (%s); %s." % [
				_cap(node_ref(node_id)), any, ordinary.size(), _and_list(ordinary), have])
	if f.research_target == node_id:
		return _st(RESEARCHING, "", "")
	return _st(AVAILABLE, "", "")


## Why the other side of the fork is closed: "Closed: you swore the Oath of the Dawn on turn 5, so the
## Oath of the Forge and Living Iron are closed for the rest of the game." "" before an Oath.
static func closed_reason(state: GameState, faction_id: String) -> String:
	var sworn := branch(state, faction_id)
	if sworn.is_empty():
		return ""
	var oath := String(branch_data(sworn).get("oath", ""))
	var other := other_branch(faction_id, sworn)
	return "Closed: you swore %s on turn %d, so %s and %s are closed for the rest of the game." % [node_ref(oath),
		researched_turn(state, faction_id, oath), node_ref(String(branch_data(other).get("oath", ""))), branch_ref(other)]


## {} when `faction_id` may make `node_id` its research target now (a ResearchOrder is legal), otherwise
## {"code", "reason"}: the game has paths, the node is on the faction's path, not yet researched, not
## closed by an Oath it swore, and all its prerequisites were researched by the start of this turn.
## Choosing the node that already is the target is legal (and changes nothing).
static func check_research(state: GameState, faction_id: String, node_id: String) -> Dictionary:
	var st := node_state(state, faction_id, node_id)
	if st.state == AVAILABLE or st.state == RESEARCHING:
		return {}
	return {"code": st.code, "reason": st.reason}


## The nodes the faction may research now (available or the current target), in data order.
static func available_nodes(state: GameState, faction_id: String) -> Array:
	var out := []
	for nid in nodes_for(state, faction_id):
		if check_research(state, faction_id, nid).is_empty():
			out.append(nid)
	return out


## The node research carries on to when the faction has nothing chosen (newcomer round 1: picks piled up unseen; the brief's
## busywork rule: a sensible default): the next node along the line it researched last, or "" when there is none and the
## player must choose. The line is the latest researched node that is not an Oath or a transformation: a node that needs it
## comes first (Drillyard, then Arbalests); then the rest of the same line (another ordinary path node; an arcana node of the
## same school); the cheapest first, then data order. Never an Oath or a transformation: a lock-in is always the player's own
## choice. "" while a target is set, before anything is researched, or when the line is finished. GameSession.end_turn
## queues it as an ordinary ResearchOrder for a person who ends a turn with nothing chosen, so it is recorded and replays.
static func carry_on(state: GameState, faction_id: String) -> String:
	if not has_paths(state) or state.find_faction(faction_id) == null or not research_target(state, faction_id).is_empty():
		return ""
	var done := researched(state, faction_id)
	var last := ""
	for i in range(done.size() - 1, -1, -1):
		var nid := String(done[i])
		if not is_oath(nid) and node_kind(nid) != PathData.TRANSFORMATION:
			last = nid
			break
	if last.is_empty():
		return ""
	if DeepResearch.is_deep(state, faction_id):  # 12-22: carry on along the road researched last, never onto an Oath or past it
		for nid in DeepResearch.node_ids(faction_id):
			if DeepResearch.road_of(nid) == DeepResearch.road_of(last) and DeepResearch.step(nid) != DeepPathData.OATH \
					and DeepResearch.step(nid) != DeepPathData.BECOMING and not DeepResearch.paid_by_deeds(state, faction_id, nid) \
					and check_research(state, faction_id, nid).is_empty():
				return nid
		return ""
	var ids := node_ids(faction_id)
	if MagicRules.has_magic(state):
		ids = ids + arcana_ids(faction_id)
	var best := ""
	var best_key := []
	for i in ids.size():
		var nid := String(ids[i])
		if is_oath(nid) or node_kind(nid) == PathData.TRANSFORMATION or not check_research(state, faction_id, nid).is_empty():
			continue
		var rank := -1
		if (node_data(nid).get("requires", []) as Array).has(last):
			rank = 0
		elif _same_line(last, nid):
			rank = 1
		if rank < 0:
			continue
		var key := [rank, node_cost(nid, state.pace), i]
		if best.is_empty() or _key_less(key, best_key):
			best = nid
			best_key = key
	return best


## True when `a` and `b` are on the same line of research: both ordinary path nodes, or arcana of one school.
static func _same_line(a: String, b: String) -> bool:
	if is_arcana(a) and is_arcana(b):
		return String(node_data(a).get("school", "")) == String(node_data(b).get("school", ""))
	return is_ordinary(a) and is_ordinary(b)


static func _key_less(a: Array, b: Array) -> bool:
	for i in a.size():
		if int(a[i]) != int(b[i]):
			return int(a[i]) < int(b[i])
	return false


## Turns until a node costing `cost` is done with `pool` saved and `rate` a turn, counting the turn being
## ordered as 1 (§2.3): 1 when the pool already covers it, otherwise ceil((cost - pool) / rate). The
## research phase gains before it pays, so a node is done at the end of turn now + eta - 1. -1 when the
## rate is 0 and the pool falls short (it is never done at this rate).
static func eta(cost: int, pool: int, rate: int) -> int:
	if pool >= cost:
		return 1
	if rate <= 0:
		return -1
	return int(ceil(float(cost - pool) / float(rate)))


## What is still to research to become `side`'s people (M4 §9.1; M5-8: the Magic tab's "delays your transformation"
## reads it too): {"need" (research), "lines" ([{"label", "value", "note"}]: the cheapest ordinary nodes the Oath still
## needs, the Oath and the transformation, only for what is not researched yet), "parts" (the same as short words)}, or
## {} when the side is closed to the faction or already transformed.
static func road_need(state: GameState, faction_id: String, side: String) -> Dictionary:
	var oath := String(branch_data(side).get("oath", ""))
	var trans := String(branch_data(side).get("transformation", ""))
	if has_node(state, faction_id, trans) or node_state(state, faction_id, trans).state == CLOSED:
		return {}
	var lines := []
	var parts := []
	var need := 0
	if not has_node(state, faction_id, oath):
		var done := 0
		for nid in researched(state, faction_id):
			if is_ordinary(nid):
				done += 1
		var missing := maxi(0, int(node_data(oath).get("requires_any", 0)) - done)
		if missing > 0:
			var costs := []
			for nid in node_ids(faction_id):
				if is_ordinary(nid) and not has_node(state, faction_id, nid):
					costs.append(node_cost(nid, state.pace))
			costs.sort()
			var sum := 0
			for i in mini(missing, costs.size()):
				sum += int(costs[i])
			lines.append({"label": "Ordinary nodes still needed (%d, the cheapest)" % missing, "value": sum,
				"note": "the Oath needs any two ordinary nodes first"})
			parts.append("ordinary %d" % sum)
			need += sum
		lines.append({"label": node_name(oath), "value": node_cost(oath, state.pace), "note": "the lock-in"})
		parts.append("Oath %d" % node_cost(oath, state.pace))
		need += node_cost(oath, state.pace)
	lines.append({"label": node_name(trans), "value": node_cost(trans, state.pace), "note": "the transformation"})
	parts.append("%d" % node_cost(trans, state.pace))
	need += node_cost(trans, state.pace)
	return {"need": need, "lines": lines, "parts": parts}


## The first ResearchOrder in `orders`, or null. With `state` and `faction_id`, the one that spends research: in a game of two tracks an
## Oath step is paid in deeds and has an order of its own beside it (queued_oath).
static func queued_research(orders: Array, state: GameState = null, faction_id: String = "") -> ResearchOrder:
	for o in orders:
		if o is ResearchOrder and (state == null or not DeepResearch.paid_by_deeds(state, faction_id, o.node_id)):
			return o
	return null


## Two tracks: the order that chooses the Oath step `faction_id`'s deeds go to, or null. Players, round 4 (Crown): a research chosen in the
## same turn threw the Oath out, though the two are paid in different things and go on side by side.
static func queued_oath(orders: Array, state: GameState, faction_id: String) -> ResearchOrder:
	for o in orders:
		if o is ResearchOrder and DeepResearch.paid_by_deeds(state, faction_id, o.node_id):
			return o
	return null


# --- the research phase (§2.2 steps 1-3, §3.3, §3.4) ----------------------------------------------

## Makes `node_id` the faction's research target. The orders phase calls it after check_research.
## Nothing moves: the pool simply saves toward the new target (§2.2).
static func set_target(state: GameState, faction_id: String, node_id: String) -> void:
	var f := state.find_faction(faction_id)
	if f != null and has_paths(state):
		if DeepResearch.paid_by_deeds(state, faction_id, node_id):
			f.oath_target = node_id  # 12-23 (two tracks): an Oath-track step is its own target; research goes on beside it
			f.research_queue.erase(node_id)
			return
		f.research_target = node_id
		f.research_queue.erase(node_id)  # the node at the front is no longer waiting behind it


# --- the research queue (12-22, the owner's ask: "queue up research in case your research spills over") ------------
# Research was never lost (§2.2: the pool keeps what a node leaves over). What was missing: when a node was done the
# target stood empty until the player chose again. The queue is the list of nodes to research after the target, in
# order; the research phase that completes a node makes the next one the target at once (advance_queue), so the pool
# that is left over is already saving toward it. Nothing about the pace changes: still one pool, one node at a time, at
# most one node done a turn. Private like the target: no event names it, and FogRules drops it from a rival's view.

## The node ids queued after the faction's target, in order. Private to that faction.
static func research_queue(state: GameState, faction_id: String) -> Array:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	return f.research_queue.duplicate() if f else []


## "Arbalests, Market Charters": the names of `ids`, for a sentence.
static func queue_names(ids: Array) -> String:
	return ", ".join(ids.map(func(nid): return node_name(String(nid))))


## {} when `queue` may wait behind `target` as the faction's research queue, otherwise {"code", "reason"}. Each node, in
## order, must be researchable once the target and everything ahead of it are done: so a node may be queued behind its own
## prerequisite, a transformation behind its Oath, and nothing behind an Oath that closes it. No node twice.
static func check_queue(state: GameState, faction_id: String, target: String, queue: Array) -> Dictionary:
	if queue.is_empty():
		return {}
	# What will be researched by the time each queued node's turn comes: what is done now, the target, and the queue ahead of it;
	# and the side sworn by then. The same tests as node_state, on that future, without copying the game.
	var done := {}
	for r in researched(state, faction_id):
		done[String(r)] = true
	var sworn := branch(state, faction_id)
	var ahead := [target]
	done[target] = true
	if is_oath(target):
		sworn = String(node_data(target).branch)
	for q in queue:
		var nid := String(q)
		if ahead.has(nid):
			return {"code": "queued_twice", "reason": "%s is already in your research queue." % _cap(node_ref(nid))}
		var now := node_state(state, faction_id, nid)
		if now.state == RESEARCHED or (now.state == CLOSED and String(now.code) != "closed"):
			return {"code": "queue_" + String(now.code), "reason": String(now.reason)}  # done, or not a node of this faction's game
		var n := node_data(nid)
		var opener := String(n.get("oath_branch", ""))
		if not sworn.is_empty() and ((not String(n.branch).is_empty() and String(n.branch) != sworn) or (not opener.is_empty() and opener != sworn)):
			return {"code": "queue_closed", "reason": String(now.reason) if now.state == CLOSED
				else "%s can't wait there in your research queue: the Oath ahead of it in the queue closes it." % _cap(node_ref(nid))}
		var code := ""
		for r in n.requires:
			if not done.has(String(r)):
				code = "queue_needs_prerequisite"
		var any := int(n.get("requires_any", 0))
		if code.is_empty() and any > 0:
			var ordinary := 0
			for id in done:
				if is_ordinary(String(id)):
					ordinary += 1
			if ordinary < any:
				code = "queue_needs_two"
		if not code.is_empty():
			return {"code": code, "reason": "%s can't wait there in your research queue: what it needs is not researched and not ahead of it in the queue. %s" % [
				_cap(node_ref(nid)), String(now.reason)]}
		ahead.append(nid)
		done[nid] = true
		if is_oath(nid):
			sworn = String(n.branch)
	return {}


## The whole ResearchOrder rule: its target (check_research) and, when the order sets one, its queue (check_queue).
static func check_research_order(state: GameState, faction_id: String, order: ResearchOrder) -> Dictionary:
	var check := check_research(state, faction_id, order.node_id)
	if check.is_empty() and order.sets_queue:
		check = check_queue(state, faction_id, order.node_id, order.queue)
	return check


## Sets what the faction researches after its target. The orders phase calls it after check_research_order.
static func set_queue(state: GameState, faction_id: String, queue: Array) -> void:
	var f := state.find_faction(faction_id)
	if f != null and has_paths(state):
		f.research_queue = []
		for nid in queue:
			if String(nid) != f.research_target and not f.research_queue.has(String(nid)):
				f.research_queue.append(String(nid))


## The research phase's queue step: drops queued nodes that are done, closed or now the target; then, if the faction has no
## target it can research, the first queued node it can research becomes the target. Returns that node, or "".
static func advance_queue(state: GameState, faction_id: String) -> String:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	if f == null or f.research_queue.is_empty():
		return ""
	var has_target := not f.research_target.is_empty() and check_research(state, faction_id, f.research_target).is_empty()
	var kept := []
	var started := ""
	for q in f.research_queue:
		var nid := String(q)
		var st := String(node_state(state, faction_id, nid).state)
		if nid == f.research_target or st == RESEARCHED or st == CLOSED:
			continue
		if not has_target and st == AVAILABLE:
			f.research_target = nid
			has_target = true
			started = nid
			continue
		kept.append(nid)
	f.research_queue = kept
	return started


## The faction's research plan as it will stand once `orders` are in: [target, then the queue], [] with nothing chosen. The
## queued ResearchOrder in `orders` (if it passes) sets the target, and the queue when it carries one. Own screens only.
static func plan(state: GameState, faction_id: String, orders: Array = []) -> Array:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	if f == null:
		return []
	var target := f.research_target
	var queue := f.research_queue.duplicate()
	var o := queued_research(orders, state, faction_id)
	if o != null and check_research_order(state, faction_id, o).is_empty():
		target = o.node_id
		queue = o.queue.duplicate() if o.sets_queue else queue
	var out := []
	if not target.is_empty() and not has_node(state, faction_id, target):
		out.append(target)
	for nid in queue:
		if not out.has(String(nid)) and not has_node(state, faction_id, String(nid)):
			out.append(String(nid))
	return out


## The plan with `node_id` first: the rest of plan(state, faction_id, orders) waits behind it, in order, less whatever could not
## wait there (a node that needed one now behind it, a side the node's Oath closes).
static func plan_with_head(state: GameState, faction_id: String, node_id: String, orders: Array = []) -> Array:
	var out := [node_id]
	for nid in plan(state, faction_id, orders):
		if String(nid) != node_id and check_queue(state, faction_id, node_id, out.slice(1) + [nid]).is_empty():
			out.append(String(nid))
	return out


## {} when `node_id` may join the end of plan(state, faction_id, orders), otherwise {"code", "reason"}.
static func check_enqueue(state: GameState, faction_id: String, node_id: String, orders: Array = []) -> Dictionary:
	var now := plan(state, faction_id, orders)
	if now.is_empty():
		return check_research(state, faction_id, node_id)
	if now.has(node_id):
		return {"code": "queued_twice", "reason": "%s is already in your research queue." % _cap(node_ref(node_id))}
	return check_queue(state, faction_id, String(now[0]), now.slice(1) + [node_id])


## One faction's research phase, applied to `state` in place, for the turn `turn` (1-based): the pool
## gains research_rate; then, if the target is paid for, its cost is paid and it is done (apply_node).
## At most one node a turn. The target then becomes empty, except after an Oath: its transformation
## becomes the target at once. Points left over stay in the pool, and so do points gained with no target.
## 12-22: with a research queue (research_queue), the next queued node becomes the target in the same phase (advance_queue).
## Returns {"faction", "rate", "short", "gained_short" (research_rate's), "parts", "pool_before", "gained", "pool_after",
## "target_before", "done" (node id or ""), "cost", "sworn" (the branch an Oath swore, or ""), "target_after", "applied"
## (apply_node's result, or {})}. Nothing happens without paths ({"rate": 0, "done": ""}).
static func research_step(state: GameState, faction_id: String, turn: int) -> Dictionary:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	if f == null:
		return {"faction": faction_id, "rate": 0, "gained": 0, "done": "", "sworn": "", "applied": {}}
	var rate := research_rate(state, faction_id)
	var before := f.research_points
	f.research_points += int(rate.rate)
	advance_queue(state, faction_id)  # 12-22: nothing chosen (or a target an Oath closed) and something queued: it starts now
	var target := f.research_target
	var out := {"faction": faction_id, "rate": int(rate.rate), "short": rate.short, "gained_short": rate.gained_short,
		"parts": rate.parts.duplicate(true), "pool_before": before, "gained": int(rate.rate), "pool_after": f.research_points,
		"target_before": target, "done": "", "cost": 0, "sworn": "", "target_after": target, "applied": {}}
	if DeepResearch.paid_by_deeds(state, faction_id, target):
		f.oath_target = target  # 12-23: a research target left from before the game's two tracks moves to the Oath track
		f.research_target = ""
		target = ""
	if target.is_empty() or not check_research(state, faction_id, target).is_empty():
		_sell_research(state, f, out)  # M5-5: with nothing left to research, research becomes gold
		return out
	var cost := price(state, faction_id, target)
	if f.research_points < cost:
		return out
	f.research_points -= cost
	out.applied = apply_node(state, faction_id, target, turn)
	out.done = target
	out.cost = cost
	f.research_target = ""
	if is_oath(target):
		out.sworn = String(node_data(target).branch)
		f.research_target = String(branch_data(out.sworn).get("transformation", ""))
	elif DeepResearch.step(target) == DeepPathData.OATH:  # 12-22: a deep Oath: its road's Becoming is the target at once
		f.research_target = DeepResearch.road_node(faction_id, DeepResearch.road_of(target), DeepPathData.BECOMING)
	advance_queue(state, faction_id)  # 12-22: the next queued node starts in the same phase; the pool left over is already its
	out.pool_after = f.research_points
	out.target_after = f.research_target
	_sell_research(state, f, out)
	return out


## M5-5 (design/M5_MAGIC_FOG.md §4): once nothing is left to research, in a game with magic, the pool is sold at
## MagicData.RESEARCH_SOLD research a gold, rounded down, the spare points carried. Adds "sold" (MagicRules.
## research_sold, plus "pool") to the research step's result when anything was sold.
static func _sell_research(state: GameState, f: Faction, out: Dictionary) -> void:
	if not MagicRules.has_magic(state) or not all_complete(state, f.id):
		return
	var sold := MagicRules.research_sold(f.research_points)
	if int(sold.gold) <= 0:
		return
	sold["pool"] = f.research_points
	f.research_points = int(sold.left)
	f.gold += int(sold.gold)
	out["sold"] = sold
	out.pool_after = f.research_points


## Records `node_id` as researched at the end of `turn` and starts its effects (§3.4): an Oath swears its
## side (path_branch), which closes the other side; a transformation changes the roster (M4-2: the
## changed unit is renamed in place, keeping its id, so every unit of that type on the map is the changed
## unit at once, and the new unit joins the roster); the units already on the map change at once: a part
## raising maximum hp raises current hp by as much, one lowering it lowers current hp by as much, never
## below 1. Does not check legality (research_step does). Returns {"node", "turn", "branch",
## "units_changed", "hp_total" (current hp gained or lost in all), "renamed" ({type id: {"from", "to"}}),
## "new_unit" (the type id added to the roster, or "")}.
static func apply_node(state: GameState, faction_id: String, node_id: String, turn: int) -> Dictionary:
	var f := state.find_faction(faction_id)
	var before := []
	for a in state.armies:
		if a.owner != faction_id:
			continue
		for u in a.units:
			before.append([u, RulerRules.unit_max_hp(state, u)])
	f.researched.append({"node": node_id, "turn": turn})
	if is_oath(node_id):
		f.path_branch = String(node_data(node_id).branch)
	var roster := _apply_roster(f, node_id)
	var changed := 0
	var total := 0
	for pair in before:
		var u: Unit = pair[0]
		var delta: int = RulerRules.unit_max_hp(state, u) - int(pair[1])
		if delta == 0:
			continue
		var old := u.current_hp
		u.current_hp = maxi(1, old + delta)
		changed += 1
		total += u.current_hp - old
	var out := {"node": node_id, "turn": turn, "branch": f.path_branch, "units_changed": changed, "hp_total": total,
		"renamed": roster.renamed, "new_unit": roster.new_unit}
	if DeepResearch.is_node(node_id):  # 12-22: a deep node brings today's nodes it grants, and the Great Charter its power
		var granted := []
		for g in node_data(node_id).get("grants", []):
			if not has_node(state, faction_id, String(g)) and (not is_arcana(String(g)) or MagicRules.has_magic(state)):
				granted.append({"node": String(g), "applied": apply_node(state, faction_id, String(g), turn)})
		out["granted"] = granted
		var swears := String(node_effects(node_id).get("swears", ""))
		if not swears.is_empty():
			f.path_branch = swears  # the Oath of Blood: the side of today's fork, without today's Oath node (its rule moved)
		out["branch"] = f.path_branch
		var power := int(node_effects(node_id).get("ruler_power", 0))
		if power > 0 and f.has_ruler():
			var before_power := f.kept_power
			f.kept_power = mini(RulerData.POWER_POOL, f.kept_power + power)
			out["power_gained"] = f.kept_power - before_power
			RulerRules.refresh_ruler(state, faction_id)
	return out


## The roster change of a transformation (§3.4, §4; M4-2): each `rename` renames that roster entry in place
## (its id, stats and trait stay; the stat parts come through unit_parts), and `new_unit` joins the roster
## (PathData.NEW_UNITS, recruitable from the next turn). Returns {"renamed": {type id: {"from", "to"}},
## "new_unit": type id or ""}. Nothing changes for a node without these effects.
static func _apply_roster(f: Faction, node_id: String) -> Dictionary:
	var fx := node_effects(node_id)
	var renamed := {}
	var names: Dictionary = fx.get("rename", {})
	for type_id in names:
		for ut in f.unit_types:
			if ut.id == String(type_id):
				renamed[ut.id] = {"from": ut.name, "to": String(names[type_id])}
				ut.name = String(names[type_id])
	# CW-4: a node that changes Flare or Siphon rewrites those units' trait words with the new number (Brighter Flare's 3, Red
	# Gleaners' 2), so the roster says what the battle does.
	if fx.has("flare_damage") or fx.has("siphon_heal"):
		var burn := AutoBattleResolver.FLARE_DAMAGE
		for r in f.researched:
			burn += int(node_effects(String(r.get("node", ""))).get("flare_damage", 0))
		var heal: Dictionary = fx.get("siphon_heal", {})
		for ut in f.unit_types:
			if ut.trait_id == AutoBattleResolver.FLARE and fx.has("flare_damage"):
				ut.trait_description = AutoBattleResolver.flare_words(burn)
			elif ut.trait_id == AutoBattleResolver.SIPHON and heal.has(ut.id):
				ut.trait_description = AutoBattleResolver.siphon_words(int(heal[ut.id]))
	var added := ""
	var new_id := String(fx.get("new_unit", ""))
	if not new_id.is_empty() and TurnResolver.recruitable_type(f, new_id) == null:
		var ut := new_unit_type(new_id)
		if ut != null:
			f.unit_types.append(ut)
			added = new_id
	return {"renamed": renamed, "new_unit": added}


## A copy of `state` with `ids` researched by `faction_id`, in order, as the research phase would apply
## them at the end of `turn` (default: the state's current turn), without paying for them or checking
## them. For previews (M4-4's lock-in preview) and tests. `state` is never changed.
static func with_nodes(state: GameState, faction_id: String, ids: Array, turn: int = -1) -> GameState:
	var copy := state.deep_copy([])
	if copy == null or not has_paths(copy):
		return copy
	for nid in ids:
		apply_node(copy, faction_id, String(nid), copy.current_turn if turn < 0 else turn)
	return copy


# --- number effects (§3.2) ------------------------------------------------------------------------

## The path parts on a regular unit type's stats: {"hp": [part], "attack": [...], "defense": [...],
## "morale": [...]}, one part per researched node with a `unit` effect on that type, in the order done.
## Empty for commanders, rulers and games without paths. RulerRules.unit_stats adds these.
static func unit_parts(state: GameState, faction_id: String, ut: UnitType) -> Dictionary:
	var out := {"hp": [], "attack": [], "defense": [], "morale": []}
	if ut == null or ut.is_commander or ut.is_ruler or ut.summoned or not has_paths(state):  # M5-5: never summoned creatures
		return out
	for nid in researched(state, faction_id):
		var bonus: Dictionary = node_effects(nid).get("unit", {}).get(ut.id, {})
		for stat in UNIT_STATS:
			if bonus.has(stat):
				out[stat].append(_part(nid, int(bonus[stat]), "path: %s, %s" % [node_name(nid), kind_name(nid)]))
	return out


## The sum of the path's hp parts on `ut` (RulerRules.unit_max_hp adds it).
static func unit_hp_bonus(state: GameState, faction_id: String, ut: UnitType) -> int:
	var total := 0
	for p in unit_parts(state, faction_id, ut).hp:
		total += int(p.value)
	return total


## The path parts on the recruit price of `ut`: a `unit` effect's "cost" (Remount Stables -4 on Knights,
## Living Iron +4) and Blood Levy (M4-2, §4.5: cost / 4 of the type's base cost, rounded down, comes off,
## as its own part like Muster Grounds). Regular units only. RulerRules.price_mods adds these, so every
## price on screen and the recruitment phase include them.
static func price_parts(state: GameState, faction_id: String, ut: UnitType) -> Array:
	var out := []
	if ut == null or ut.is_commander or ut.is_ruler or not has_paths(state):
		return out
	for nid in researched(state, faction_id):
		var bonus: Dictionary = node_effects(nid).get("unit", {}).get(ut.id, {})
		if bonus.has("cost"):
			out.append(_part(nid, int(bonus.cost), "path: %s, %s" % [node_name(nid), kind_name(nid)]))
		var levy := int(node_effects(nid).get("blood_levy", 0))
		if levy > 0:
			out.append(_part(nid, -floori(float(ut.cost) / levy), "%s: %s off every regular recruit's price (%d), rounded down" % [
				_part_name(nid), _fraction_word(levy), ut.cost]))
	return out


## The path parts on what `province` earns its owner (§3.2): Market Charters, Deep Mines and Bounty of the
## Wild (income_terrain, by the province's terrain) and Tithe of Light (tithe_per_province, at the owner's
## capital: n gold for every province the owner holds, the capital included). [] for a neutral province
## or a game without paths. RulerRules.province_income_parts adds these (and keeps the total at 0 or more).
static func income_parts(state: GameState, province: Province) -> Array:
	var out := []
	if province == null or province.owner.is_empty() or not has_paths(state):
		return out
	var fid := province.owner
	var f := state.find_faction(fid)
	for nid in researched(state, fid):
		var fx := node_effects(nid)
		var by_terrain: Dictionary = fx.get("income_terrain", {})
		if by_terrain.has(province.terrain):
			var n := int(by_terrain[province.terrain])
			var full := n
			n = DeepResearch.tapered(state, province, n, func(p): return p.terrain == province.terrain)  # 12-23: deep trees only
			var part := _part(nid, n, "%s: every %s province you own earns %d %s%s" % [_part_name(nid), province.terrain,
				absi(full), "more" if full >= 0 else "less", "" if n == full else " (half here: in full in your first %d)" % int(DeepPathData.TAPER[fid].full)])
			out.append(part)
		if fx.has("tithe_per_province") and f != null and province.id == f.capital:
			var owned := 0
			for p in state.provinces:
				if p.owner == fid:
					owned += 1
			var per := int(fx.tithe_per_province)
			var counted := DeepResearch.tithe_count(state, fid, owned)  # 12-23: deep trees only
			out.append(_part(nid, per * counted, "%s: %d gold for each of your %s%s" % [_part_name(nid), per,
				_count(owned, "province", "provinces"), "" if counted == owned else " (the first %d in full, the rest as half)" % int(DeepPathData.TAPER[fid].tithe_full)]))
	out.append_array(DeepResearch.income_parts(state, province))  # 12-22: the deep nodes' gold (the King's Peace, tolls)
	return out


## The name a part shows ("Market Charters", "Tithe of Light") for a part key or a node id.
static func part_name(key_or_node: String) -> String:
	return _part_name(key_or_node.trim_prefix(PART_PREFIX))


## The RulesCodex entry for a part key or node id: an Oath's economy rule entry, otherwise the node's.
static func part_codex(key_or_node: String) -> String:
	var nid := key_or_node.trim_prefix(PART_PREFIX)
	if not economy_rule_data(nid).is_empty():
		return String(economy_rule_data(nid).codex)
	return String(node_data(nid).get("codex", "path_node"))


## The one-sentence rule behind a path part (Breakdown's income tooltips): the node's one-line effect.
static func part_rule(key_or_node: String) -> String:
	var nid := key_or_node.trim_prefix(PART_PREFIX)
	var n := node_data(nid)
	if n.is_empty():
		return ""
	var rule := economy_rule_name(nid)
	if not rule.is_empty():
		return "%s (%s): %s" % [rule, node_ref(nid), String(n.text).get_slice(": ", 1)]
	return "%s (path): %s" % [node_name(nid), String(n.text)]


# --- text -----------------------------------------------------------------------------------------

## The research_gained sentence (§9.5), public, so it never names the target (§3.3): "The Aurel Crown
## gained 9 research (Crownkeep 5, 4 other provinces 4)." It is the event's own text, which every recorded game's digest has,
## so it lists both parts (the step's "gained_short") even when no other province pays; players read gained_line (#281).
static func gained_text(state: GameState, faction_id: String, step: Dictionary) -> String:
	return "%s gained %d research (%s)." % [_cap(_the_faction(state, faction_id)), int(step.get("gained", 0)),
		String(step.get("gained_short", step.get("short", "")))]


## A research_gained event's sentence as players read it (#281), from the event: its own text without a part that pays
## nothing, as research_rate's "short" leaves it out. "The Thornmane Clans gained 5 research (Fangridge 5)." where the
## record says "(Fangridge 5, 0 other provinces 0)". The event itself is not changed.
static func gained_line(e: Dictionary) -> String:
	var text := String(e.get("text", ""))
	for part in e.get("numbers", {}).get("parts", []):
		if part is Dictionary and String(part.get("key", "")) == "provinces" and int(part.get("value", 0)) == 0:
			text = text.replace(", %s 0)." % String(part.get("name", "")), ").")
	return text


## The research_done sentence (§9.5) for a node `faction_id` just completed in `state` (the state after
## it): "Arbalests researched: the Aurel Crown's Crossbowmen now have 13 attack (was 11)." A node whose
## effect has no number to show reads "Raiding Parties researched by the Thornmane Clans: when their armies
## capture ...". `applied` is apply_node's result, for the units already on the map.
static func done_text(state: GameState, faction_id: String, node_id: String, applied: Dictionary = {}) -> String:
	if DeepResearch.is_node(node_id):  # 12-22: "Dawn Chapels researched by the Aurel Crown (Opening, the Dawn Road): Teaches Sunlance. ..."
		var where := String(node_data(node_id).get("road_name", ""))
		return "%s researched by %s (%s%s): %s" % [node_name(node_id), _the_faction(state, faction_id), DeepResearch.step_name(node_id),
			", %s" % where if not where.is_empty() else "", String(node_data(node_id).text)]
	var effect := _effects_now(state, faction_id, node_id, true)
	var fx := node_effects(node_id)
	var text := "%s researched: %s." % [node_name(node_id), effect]
	if not (fx.has("unit") or fx.has("income_terrain") or fx.has("tithe_per_province")):
		text = "%s researched by %s: %s." % [node_name(node_id), _the_faction(state, faction_id), effect]
	var changed := int(applied.get("units_changed", 0))
	if changed > 0:
		var total := int(applied.get("hp_total", 0))
		text += " %s already on the map %s %d hit points in all." % [_cap(_count(changed, "unit", "units")),
			"gained" if total >= 0 else "lost", absi(total)]
	return text


## The oath_sworn sentence (§5): "The Aurel Crown swore the Oath of the Dawn and set out to become the
## Celestial Host. Living Iron is closed to them for the rest of the game. Tithe of Light: Crownkeep now
## earns 1 more gold for every province they own (+7 now). Researching next: Celestial Host, about 3 turns."
static func sworn_text(state: GameState, faction_id: String, node_id: String) -> String:
	var side := String(node_data(node_id).get("branch", ""))
	var other := other_branch(faction_id, side)
	var who := _cap(_the_faction(state, faction_id))
	var text := "%s swore %s and set out to become %s. %s is closed to them for the rest of the game. %s." % [who,
		node_ref(node_id), branch_ref(side), _cap(branch_ref(other)), _effects_now(state, faction_id, node_id, true)]
	var next := String(branch_data(side).get("transformation", ""))
	var f := state.find_faction(faction_id)
	if f != null and f.research_target == next:
		var n := eta(price(state, faction_id, next), f.research_points, int(research_rate(state, faction_id).rate))
		text += " Researching next: %s, %s." % [node_name(next), "at this pace never" if n < 0
			else "about %s" % _count(n, "turn", "turns")]
	return text


## What `node_id` will give `faction_id` once done, with its numbers now (forecasts, the panel), as a
## clause: "your Crossbowmen have 13 attack", "your Knights cost 16 gold", "every plains province you own
## earns 2 more gold (+4 gold a turn now, from Crownkeep and Rivermarch)". Effects that later tickets put
## into play use the node's one-line text.
static func effect_preview(state: GameState, faction_id: String, node_id: String) -> String:
	if DeepResearch.is_node(node_id):
		return String(node_data(node_id).get("text", ""))  # 12-22: a deep node's own sentence
	var copy := with_nodes(state, faction_id, [node_id])
	if copy == null:
		return String(node_data(node_id).get("text", ""))
	return _effects_now(copy, faction_id, node_id, false)


## The node's effects in `state` (where it is researched), as a clause. `past` is for the turn report:
## it names the faction and adds "(was N)" ("the Aurel Crown's Crossbowmen now have 13 attack (was 11)");
## otherwise it speaks to the faction ("your Crossbowmen have 13 attack").
static func _effects_now(state: GameState, faction_id: String, node_id: String, past: bool) -> String:
	var fx := node_effects(node_id)
	var f := state.find_faction(faction_id)
	var clauses := []
	var units: Dictionary = fx.get("unit", {})
	for type_id in units:
		var ut: UnitType = TurnResolver.recruitable_type(f, String(type_id)) if f else null
		if ut == null:
			continue
		var us := RulerRules.unit_stats(state, faction_id, ut.id)
		var has := []
		var verbs := []
		for stat in ["hp", "attack", "defense", "morale"]:
			if units[type_id].has(stat):
				var now := int(us[stat])
				has.append("%d %s%s" % [now, STAT_WORDS[stat], " (was %d)" % (now - int(units[type_id][stat])) if past else ""])
		if not has.is_empty():
			verbs.append("have %s" % _and_list(has))
		if units[type_id].has("cost"):
			var price := int(us.cost)
			verbs.append("cost %d gold%s" % [price, " (was %d)" % (price - int(units[type_id].cost)) if past else ""])
		var whose := "%s %s" % [RulerRules._possessive(_the_faction(state, faction_id)), ut.name] if past else "your %s" % ut.name
		clauses.append("%s %s%s" % [whose, "now " if past else "", _and_list(verbs)])
	var income := 0
	var where := []
	for p in state.provinces:
		if p.owner != faction_id:
			continue
		for part in income_parts(state, p):
			if String(part.node) == node_id and int(part.value) != 0:
				income += int(part.value)
				if not where.has(p.name):
					where.append(p.name)
	var rule := economy_rule_name(node_id)
	var terrains: Dictionary = fx.get("income_terrain", {})
	if not terrains.is_empty():
		var words := []
		for t in terrains:
			var n := int(terrains[t])
			if words.is_empty():
				words.append("every %s province %s %s %d %s gold" % [t, "of %s" % _the_faction(state, faction_id) if past else "you own",
					"now earns" if past else "earns", absi(n), "more" if n >= 0 else "less"])
			else:
				words.append("every %s province %d %s" % [t, absi(n), "more" if n >= 0 else "less"])
		var now_text := "%+d gold a turn now%s" % [income, ", from %s" % _and_list(where) if not where.is_empty() else ""]
		var phrase := ", and ".join(words)
		if past:
			clauses.append("%s%s (%s)" % ["%s: " % rule if not rule.is_empty() else "", phrase, now_text])
		else:
			clauses.append("%s (%s%s)" % [phrase, "%s, " % rule if not rule.is_empty() else "", now_text])
	if fx.has("tithe_per_province"):
		var cap: Province = state.find_province(f.capital) if f else null
		var cap_name: String = cap.name if cap else "your capital"
		if past:
			clauses.append("%s: %s now earns %d more gold for every province they own (%+d now)" % [rule, cap_name,
				int(fx.tithe_per_province), income])
		else:
			clauses.append("%s earns %d more gold for every province you own (%s, %+d now)" % [cap_name,
				int(fx.tithe_per_province), rule, income])
	clauses.append_array(_wake_clauses(state, faction_id, node_id, past))  # CW-4: the Candlewake's path, in numbers
	if clauses.is_empty() or fx.has("capture_gold") or fx.has("blood_levy") or fx.has("forest_stride") or fx.has("new_unit"):
		var text := String(node_data(node_id).get("text", "")).trim_suffix(".")
		if is_oath(node_id):
			text = text.get_slice(". ", 1)  # "Blood Levy: your regular recruits ..."
			if not past and text.contains(": "):
				text = "%s (%s)" % [text.get_slice(": ", 1), text.get_slice(": ", 0)]
		if past:
			text = text.replace("Your ", "Their ").replace("your ", "their ").replace(" you ", " they ")
		if text.begins_with("When ") or text.begins_with("Your ") or text.begins_with("Their "):
			text = text.substr(0, 1).to_lower() + text.substr(1)
		clauses.append(text)
	return "; ".join(clauses)


## CW-4 (design/CANDLEWAKE.md §6.4): the clauses of a Candlewake node's own effects, every number read from `state` (where the
## node is researched) against what it was without it: the Wake's gold and the Wake-Line's threshold (Meadow Wake, Sitting Up
## Early), Pyre Roads' flame, the Long Sleep's risers, the Red Wake's flame and burn-down, Siphon, Flare and the Swelling.
static func _wake_clauses(state: GameState, faction_id: String, node_id: String, past: bool) -> Array:
	var fx := node_effects(node_id)
	var out := []
	var your := "their" if past else "your"
	var rule := economy_rule_name(node_id)
	var head := "%s: " % rule if not rule.is_empty() else ""
	if fx.has("wake_gold") or fx.has("wake_sooner"):
		var bits := []
		if fx.has("wake_gold"):
			var was := int(MarkData.stage(faction_id, MarkData.stage_index(faction_id, WickRules.PYRE_STAGE)).get("gold", 0))
			bits.append("%s Wake pays %+d gold a province instead of %d" % [your, int(fx.wake_gold), was])
		if fx.has("wake_sooner"):
			var line := MarkData.stage_index(faction_id, WickRules.PYRE_STAGE)
			var now := MarkRules.threshold(state, faction_id, line)
			# cwbal: the threshold without this node's own "sooner" (another node's may already have brought it to 1 turn held)
			var others := AscensionRules.effect_int(state, faction_id, "wake_sooner") - int(fx.wake_sooner)
			var was := maxi(1, int(MarkData.stage(faction_id, line).held) - maxi(0, others))
			if was == now:  # cwbal: already at the soonest, 1 turn held
				bits.append("%s already reach the Wake-Line after %d %s held, the soonest it comes" % ["they" if past else "you", now,
					"turn" if now == 1 else "turns"])
			else:
				bits.append("%s reach the Wake-Line after %d %s held instead of %d" % ["they" if past else "you", now,
					"turn" if now == 1 else "turns", was])
		out.append(head + ", and ".join(bits))
	if fx.has("pyre_roads"):
		out.append("%sa win in a province of %s at the Wake-Line or deeper gives %+d flame instead of +1, never above flame %d" % [
			head, "theirs" if past else "yours", int(fx.pyre_roads), WickRules.cap(state, faction_id)])
	var sleep: Dictionary = fx.get("risen", {})
	if not sleep.is_empty():
		var base: Dictionary = MarkData.row(faction_id).get("risen", {})
		var rid := String(Dictionary(fx.get("province_rule", {})).get("id", ""))
		var name := String(province_rule_data(rid).get("name", "")) if not rid.is_empty() else ""
		out.append("%sthe dead rise from %s too, every %d turns instead of %d" % ["%s: " % name if not name.is_empty() else "",
			MarkRules.stage_name(faction_id, MarkData.stage_index(faction_id, String(sleep.get("from", "")))), int(sleep.every),
			int(base.get("every", 0))])
	if fx.has("flame_cap"):
		var base_cap := WickRules.base_cap(faction_id)
		out.append("%s flame burns to flame %d instead of %d: above %d it drops to %d unless it wins, even in a harbour" % [your,
			int(fx.flame_cap), base_cap, base_cap, base_cap])
	if fx.has("idle_loss"):
		out.append("an army of %s idle outside a harbour loses %d flame instead of 1" % ["theirs" if past else "yours", int(fx.idle_loss)])
	var siphon: Dictionary = fx.get("siphon_heal", {})
	for type_id in siphon:
		var ut := TurnResolver.recruitable_type(state.find_faction(faction_id), String(type_id))
		var who := ut.name if ut != null else String(type_id)
		out.append("%s %s%s Siphon heals %d instead of %d" % [your, who, "'" if who.ends_with("s") else "'s", int(siphon[type_id]),
			AutoBattleResolver.SIPHON_HEAL])
	if fx.has("flare_damage"):
		out.append("a Hundred-Wick's Flare deals %d damage instead of %d" % [WickRules.flare_damage(state, faction_id),
			WickRules.flare_damage(state, faction_id) - int(fx.flare_damage)])
	if fx.has("harvest_bonus"):
		out.append("every Harvest raises %s more (the Swelling)" % ("one" if int(fx.harvest_bonus) == 1 else str(int(fx.harvest_bonus))))
	return out


# --- transformations on the map (M4-2, #67; design/M4_ASCENSION.md §3.4, §4, §6) -------------------
# The roster change (apply_node), Blood Levy, Raiding Parties, Forest Stride, the province rules (the Wild
# Spreads, Hallowed Land, the Forges) and the mandates a transformation opens and forswears. Dread Lands and
# the new traits work in battle (AutoBattleResolver, M4-3). TurnResolver, Forecast, RulerRules and the
# screens read these, so a forecast and its result come from the same function.

const FOREST := "forest"
const HALLOWED_LAND := "hallowed_land"
const FORGES := "forges"
const WILD_SPREADS := "wild_spreads"
const DREAD_LANDS := "dread_lands"
const TIMES_WORDS := {1: "once", 2: "twice", 3: "three times"}


## A new unit's UnitType (§4.1-4.4), from PathData.NEW_UNITS, or null.
static func new_unit_type(unit_id: String) -> UnitType:
	var d: Dictionary = new_unit_data(unit_id)
	if d.is_empty():
		return null
	var ut := UnitType.new()
	ut.id = unit_id
	ut.name = String(d.name)
	ut.hp = int(d.hp)
	ut.attack = int(d.attack)
	ut.defense = int(d.defense)
	ut.morale = int(d.morale)
	ut.cost = int(d.cost)
	ut.trait_id = String(d.trait)
	ut.trait_description = String(AutoBattleResolver.TRAIT_TEXT.get(ut.trait_id, ""))  # M4-3: the rules' own text, as data/factions.gd
	return ut


## The roster name a unit type had before any transformation ("Spearmen" for "spearmen"), from the faction
## data; the new units' own names; or the id.
static func base_unit_name(faction_id: String, type_id: String) -> String:
	for f in FactionData.rows():
		if f.id != faction_id:
			continue
		for u in f.unit_types:
			if u.id == type_id:
				return String(u.name)
		if f.commander.id == type_id:
			return String(f.commander.name)
	return String(new_unit_data(type_id).get("name", type_id))


## The faction's researched transformation node, or "".
static func transformation(state: GameState, faction_id: String) -> String:
	for nid in researched(state, faction_id):
		if node_kind(nid) == PathData.TRANSFORMATION:
			return nid
	return ""


## The people the faction has become ("Celestial Host"), or "" before its transformation (§9.1).
static func people_name(state: GameState, faction_id: String) -> String:
	var nid := transformation(state, faction_id)
	return branch_name(String(node_data(nid).get("branch", ""))) if not nid.is_empty() else ""


## A changed unit's full name for tooltips: "Sunspears (Spearmen of the Celestial Host)"; any other unit's
## name as it is.
static func unit_title(state: GameState, faction_id: String, ut: UnitType) -> String:
	if ut == null:
		return ""
	var base := base_unit_name(faction_id, ut.id)
	if base == ut.name or is_new_unit(ut.id):
		return ut.name
	return "%s (%s of %s)" % [ut.name, base, branch_ref(branch(state, faction_id))]


## The faction's province rule now (§3.2 province_rule): {"id", "value", "node", "name", "codex"} of its
## researched transformation, or {} before one.
static func province_rule(state: GameState, faction_id: String) -> Dictionary:
	for nid in researched(state, faction_id):
		var r: Dictionary = node_effects(nid).get("province_rule", {})
		if not r.is_empty():
			var rid := String(r.get("id", ""))
			var data: Dictionary = province_rule_data(rid)
			return {"id": rid, "value": int(r.get("value", 0)), "node": nid, "name": String(data.get("name", rid)),
				"codex": String(data.get("codex", "transformation"))}
	return {}


## The value of the first mandate field `key` the faction owns (data/mandates.gd), or `fallback`.
static func mandate_value(state: GameState, faction_id: String, key: String, fallback: int) -> int:
	for mid in RulerRules.mandates_in_force(state, faction_id):
		var md := RulerRules.mandate_data(mid)
		if md.has(key):
			return int(md[key])
	return fallback


# Mandates opened and forsworn (§6) ------------------------------------------------------------------

## The mandates the faction's researched transformation opens for sacrifice ([] before one).
static func opened_mandates(state: GameState, faction_id: String) -> Array:
	var out := []
	for nid in researched(state, faction_id):
		var mid := String(node_effects(nid).get("opens_mandate", ""))
		if not mid.is_empty():
			out.append(mid)
	return out


## The transformation that forswore `mandate_id` for the faction, or "" (§6: it can no longer be bought by
## sacrifice; a mandate already owned stays).
static func forsworn_by(state: GameState, faction_id: String, mandate_id: String) -> String:
	for nid in researched(state, faction_id):
		if String(node_effects(nid).get("forswears", "")) == mandate_id:
			return nid
	return ""


## The transformation that opens a path mandate (MandateData.PATH_MANDATES "path"), or "".
static func opening_node(mandate_id: String) -> String:
	return String(RulerRules.mandate_data(mandate_id).get("path", ""))


# Blood Levy (§4.5) -----------------------------------------------------------------------------------

## Blood Levy's divisor for the faction (4: a quarter), or 0 without it.
static func blood_levy_divisor(state: GameState, faction_id: String) -> int:
	for nid in researched(state, faction_id):
		var n := int(node_effects(nid).get("blood_levy", 0))
		if n > 0:
			return n
	return 0


## The hp a recruit of `ut` arrives with when its maximum is `max_hp`: the maximum, or under Blood Levy
## (regular units only) max_hp - floor(max_hp / 4), never below 1. The recruitment phase and the recruit
## forecast both call this.
static func arrival_hp(state: GameState, faction_id: String, ut: UnitType, max_hp: int) -> int:
	var n := blood_levy_divisor(state, faction_id)
	if n <= 0 or ut == null or ut.is_commander or ut.is_ruler or ut.summoned:  # M5-5: summoned creatures arrive whole
		return max_hp
	return maxi(1, max_hp - floori(float(max_hp) / n))


## "They arrive wounded, 11 of 14 hit points (Blood Levy: a quarter missing, rounded down), so Berserk is
## already on." for a recruit arriving below its maximum; "" otherwise.
static func arrival_text(ut: UnitType, hp: int, max_hp: int, divisor: int) -> String:
	if ut == null or hp >= max_hp:
		return ""
	var text := "They arrive wounded, %d of %d hit points (Blood Levy: %s missing, rounded down)" % [hp, max_hp, _fraction_word(divisor)]
	if ut.trait_id == "Berserk":
		text += ", so Berserk is already on"
	return text + "."


# Raiding Parties (§3.6) ------------------------------------------------------------------------------

## What the faction's armies take when they capture `province` (not by Sworn Vassals): {"gold" (n x its
## base income), "times", "node"}, or {"gold": 0} without Raiding Parties.
static func capture_gold(state: GameState, faction_id: String, province: Province) -> Dictionary:
	if province == null:
		return {"gold": 0, "times": 0, "node": ""}
	var best := {"gold": 0, "times": 0, "node": ""}
	for nid in researched(state, faction_id):
		var n := int(node_effects(nid).get("capture_gold", 0))
		if n > int(best.times):  # the most any researched node gives (12-22: Plunder Rights' three over Raiding Parties' two)
			best = {"gold": n * province.income, "times": n, "node": nid}
	return best


## "twice its income".
static func times_text(times: int) -> String:
	return "%s its income" % String(TIMES_WORDS.get(times, "%d times" % times))


## The raided sentence (§9.5): "Raiding Parties: the Thornmane Clans took 18 gold from Rivermarch (twice
## its income). Gold: 31 → 49."
static func raided_text(state: GameState, faction_id: String, province: Province, raid: Dictionary, before: int, after: int) -> String:
	return "%s: %s took %d gold from %s (%s). Gold: %d → %d." % [node_name(String(raid.node)), _the_faction(state, faction_id),
		int(raid.gold), province.name, times_text(int(raid.times)), before, after]


# Forest Stride (§4.8) --------------------------------------------------------------------------------

static func has_forest_stride(state: GameState, faction_id: String) -> bool:
	for nid in researched(state, faction_id):
		if bool(node_effects(nid).get("forest_stride", false)):
			return true
	return false


## True when the faction's path has Forest Stride at all (to mention it in a rejection).
static func path_has_forest_stride(faction_id: String) -> bool:
	for nid in node_ids(faction_id):
		if bool(node_effects(nid).get("forest_stride", false)):
			return true
	return false


## Why Forest Stride doesn't allow a road move through `via` into `dest` for the faction ("" when it does):
## both forest, and `via` owned at the start of the turn (`state`). Adjacency is TurnResolver's check.
static func forest_stride_why(state: GameState, faction_id: String, via: Province, dest: Province) -> String:
	if not has_forest_stride(state, faction_id):
		return "Only a faction with Forest Stride can move through a forest into another forest."
	if via.terrain != FOREST:
		return "Forest Stride runs only through a forest you owned at the start of the turn, and %s is %s." % [via.name, via.terrain]
	if via.owner != faction_id:
		return "Forest Stride runs only through a forest you owned at the start of the turn, and %s is not yours." % via.name
	if dest.terrain != FOREST:
		return "Forest Stride ends only in another forest, and %s is %s." % [dest.name, dest.terrain]
	return ""


# The Wild Spreads (§4.6) -----------------------------------------------------------------------------

## How many provinces the Wild Spreads grows for the faction this turn: the rule's value (1), or Deep Roots'
## "wild_spreads" (2); 0 without the Thorn Wild.
static func wild_spread_count(state: GameState, faction_id: String) -> int:
	var rule := province_rule(state, faction_id)
	if String(rule.get("id", "")) != WILD_SPREADS:
		return 0
	return maxi(int(rule.value), mandate_value(state, faction_id, "wild_spreads", 0))


## The provinces the Wild Spreads turns to forest, in order, as `state` stands, without changing it (§4.6):
## each pick is, among the provinces the faction owns that are not forest, not a capital and next to a
## forest it owns, the one with the highest base income, ties to the first by id; the next pick counts the
## first as forest (Deep Roots). `count` < 0 uses wild_spread_count. Returns [{"province", "name",
## "from_terrain", "grown_from": [the forest ids it owns next to it, sorted]}].
static func wild_spread_picks(state: GameState, faction_id: String, count: int = -1) -> Array:
	if count < 0:
		count = wild_spread_count(state, faction_id)
	var out := []
	if count <= 0:
		return out
	var forest := {}
	for p in state.provinces:
		if p.terrain == FOREST:
			forest[p.id] = true
	var provinces: Array = state.provinces.duplicate()
	provinces.sort_custom(func(a, b): return a.id < b.id)
	for i in count:
		var best: Province = null
		var from := []
		for p in provinces:
			if p.owner != faction_id or forest.has(p.id) or p.is_capital:
				continue
			var near := []
			for n in p.neighbors:
				var q := state.find_province(String(n))
				if q != null and q.owner == faction_id and forest.has(q.id):
					near.append(q.id)
			if near.is_empty():
				continue
			if best == null or p.income > best.income:  # id order, so a tie keeps the first
				best = p
				near.sort()
				from = near
		if best == null:
			break
		forest[best.id] = true
		out.append({"province": best.id, "name": best.name, "from_terrain": best.terrain, "grown_from": from})
	return out


## What a province's terrain says about the Wild (tooltips, §9.2): "grown by the Wild Spreads; it was
## hills" for a forest that was not forest on the map at the start, "" otherwise. `map_id` is the game's map (GameState.map_id;
## "" the default): the terrain a province started with is that map's.
static func terrain_note(province: Province, map_id: String = "") -> String:
	if province == null or province.terrain != FOREST:
		return ""
	var start := MapRegistry.row(map_id, province.id)
	if not start.is_empty() and String(start.terrain) != FOREST:
		return "grown by the Wild Spreads; it was %s" % String(start.terrain)
	return ""


## The wild_spread sentence (§4.6): "The Thorn Wild spread into Bloodfen. It is forest now: whoever holds it
## defends with +2 defense (instead of nothing on plains), and Knights charge there for +3 instead of +4."
static func wild_spread_text(state: GameState, faction_id: String, pick: Dictionary) -> String:
	return "%s spread into %s. It is forest now, for the rest of the game: %s" % [_cap(branch_ref(branch(state, faction_id))),
		String(pick.name), forest_change_text(String(pick.from_terrain))]


## What turning from `from_terrain` to forest changes in battle, from AutoBattleResolver's numbers.
static func forest_change_text(from_terrain: String) -> String:
	var forest: Dictionary = AutoBattleResolver.TERRAIN.get(FOREST, {})
	var was: Dictionary = AutoBattleResolver.TERRAIN.get(from_terrain, {})
	var was_parts := []
	if int(was.get("defense", 0)) > 0:
		was_parts.append("+%d defense" % int(was.defense))
	if int(was.get("attack", 0)) > 0:
		was_parts.append("+%d attack" % int(was.attack))
	var was_text := "nothing on %s" % from_terrain if was_parts.is_empty() else "the %s' %s" % [from_terrain, " and ".join(was_parts)]
	return "whoever holds it defends with +%d defense (instead of %s), and Knights charge there for +%d instead of +%d." % [
		int(forest.get("defense", 0)), was_text, AutoBattleResolver.CHARGE_DAMAGE_FOREST, AutoBattleResolver.CHARGE_DAMAGE]


# Hallowed Land and the Forges (§4.7) ----------------------------------------------------------------

## Who Hallowed Land or the Forges heals in this turn's research phase, as `state` stands, without changing
## it: each wounded unit and commander of the faction in a province it owns (the Forges: with a fort), unless a
## rival's curse lies on it (M5-6: cursed fighters heal from nothing).
## Rulers heal on their own and are skipped. Returns {} without either rule, otherwise {"rule", "name",
## "codex", "amount" (hp each; 0 means to full), "healed": [{"army", "province", "unit" (type id), "name",
## "commander", "before", "after", "max"}], "fighters", "total", "provinces" ([ids, sorted]), "armies"}.
static func heal_targets(state: GameState, faction_id: String) -> Dictionary:
	return _heal_plan(state, faction_id).info


static func _heal_plan(state: GameState, faction_id: String) -> Dictionary:
	var rule := province_rule(state, faction_id)
	var rid := String(rule.get("id", ""))
	if rid != HALLOWED_LAND and rid != FORGES:
		return {"info": {}, "units": []}
	var amount := 0
	if rid == HALLOWED_LAND:
		amount = int(rule.value) * maxi(1, mandate_value(state, faction_id, "heal_multiplier", 1))
	var healed := []
	var units := []
	var provinces := []
	var armies := []
	var total := 0
	var sorted: Array = state.armies.duplicate()
	sorted.sort_custom(func(a, b): return a.id < b.id)
	for a in sorted:
		if a.owner != faction_id:
			continue
		var p := state.find_province(a.location)
		if p == null or p.owner != faction_id or (rid == FORGES and not p.has_fort):
			continue
		if not MagicRules.can_heal(state, faction_id, p.id):
			continue  # M5-6 (design/M5_MAGIC_FOG.md §6.3): cursed fighters heal from nothing
		var fighters: Array = a.units.duplicate()
		if a.commander != null:
			fighters.append(a.commander)
		for u in fighters:
			var mx := RulerRules.unit_max_hp(state, u)
			if u.current_hp >= mx:
				continue
			var after := mx if amount <= 0 else mini(mx, u.current_hp + amount)
			healed.append({"army": a.id, "province": p.id, "unit": u.type.id, "name": u.type.name,
				"commander": u.type.is_commander, "before": u.current_hp, "after": after, "max": mx})
			units.append(u)
			total += after - u.current_hp
			if not provinces.has(p.id):
				provinces.append(p.id)
			if not armies.has(a.id):
				armies.append(a.id)
	provinces.sort()
	return {"info": {"rule": rid, "name": String(rule.name), "codex": String(rule.codex), "amount": amount,
		"healed": healed, "fighters": healed.size(), "total": total, "provinces": provinces, "armies": armies}, "units": units}


## The path_healed sentence (§9.5): "Hallowed Land: 5 wounded fighters of the Aurel Crown healed 13 hit points
## at Highcrag and Thornvale." / "The Forges: 3 wounded fighters of the Aurel Crown healed to full at Stonegate
## (+17 hit points)."
static func healed_text(state: GameState, faction_id: String, info: Dictionary) -> String:
	var names := []
	for pid in info.get("provinces", []):
		var p := state.find_province(String(pid))
		names.append(p.name if p else String(pid))
	var who := "%s of %s" % [_count(int(info.fighters), "wounded fighter", "wounded fighters"), _the_faction(state, faction_id)]
	if int(info.amount) <= 0:
		return "%s: %s healed to full at %s (+%d hit points)." % [_cap(String(info.name)), who, _and_list(names), int(info.total)]
	return "%s: %s healed %d hit points at %s (up to %d each)." % [_cap(String(info.name)), who, int(info.total), _and_list(names), int(info.amount)]


# The research phase's province rules (§2.2 step 4, §7) -----------------------------------------------

## One faction's transformation province rules in its research phase, in place, after research_step: the
## Wild Spreads (each pick becomes forest for good), then Hallowed Land or the Forges. Returns {"spread":
## [wild_spread_picks], "healed": heal_targets' info, or {}}.
static func province_rules_step(state: GameState, faction_id: String) -> Dictionary:
	if not has_paths(state):
		return {"spread": [], "healed": {}}
	var spread := wild_spread_picks(state, faction_id)
	for pick in spread:
		state.find_province(String(pick.province)).terrain = FOREST
	var plan := _heal_plan(state, faction_id)
	var info: Dictionary = plan.info
	if not info.is_empty():
		for i in plan.units.size():
			plan.units[i].current_hp = int(info.healed[i].after)
	return {"spread": spread, "healed": info}


## The state as it will stand after `faction_id`'s research step this turn, for forecasts of the province
## rules (§3.4: a transformation that completes this turn works in this turn's research phase): `state`
## itself unless the queued ResearchOrder in `orders` (or else the current target) is a transformation
## that this turn's research pays for, then a copy with the step applied. The board is read as it stands.
## Only for the faction's own screens: it reads its private target.
static func after_research(state: GameState, faction_id: String, orders: Array = []) -> GameState:
	var f: Faction = state.find_faction(faction_id) if has_paths(state) else null
	if f == null:
		return state
	var target := f.research_target
	var queued := queued_research(orders, state, faction_id)
	if queued != null and check_research(state, faction_id, queued.node_id).is_empty():
		target = queued.node_id
	if target.is_empty() or node_kind(target) != PathData.TRANSFORMATION or not check_research(state, faction_id, target).is_empty():
		return state
	if f.research_points + int(research_rate(state, faction_id).rate) < price(state, faction_id, target):
		return state
	var copy := state.deep_copy([])
	if copy == null:
		return state
	set_target(copy, faction_id, target)
	research_step(copy, faction_id, copy.current_turn + 1)
	return copy


# The transformed event (§9.5) ------------------------------------------------------------------------

## Newcomer round 3 ("Spearmen became Sunspears and the recruit list changed with no notice I saw"): the turn-start notice of a
## transformation of the viewer's that renamed or added units, from its transformed event (TurnResolver: numbers.renamed
## {type id: {"from", "to"}}, numbers.new_unit, numbers.own_text). {"title": "Spearmen → Sunspears", "text"}, or {} when it renamed
## and added nothing.
static func transformation_notice(event: Dictionary) -> Dictionary:
	if String(event.get("type", "")) != "transformed":
		return {}
	var numbers: Dictionary = event.get("numbers", {})
	var renamed: Dictionary = numbers.get("renamed", {})
	var pairs := []
	var names := []
	for type_id in renamed:
		var r: Dictionary = renamed[type_id]
		pairs.append("%s → %s" % [String(r.get("from", "")), String(r.get("to", ""))])
		names.append(String(r.get("to", "")))
	var new_unit := String(numbers.get("new_unit", ""))
	if pairs.is_empty() and new_unit.is_empty():
		return {}
	var title := ", ".join(pairs) if not pairs.is_empty() else "New in your roster"
	var text := String(numbers.get("own_text", event.get("text", "")))
	if not pairs.is_empty():
		text += " The units in your armies changed with it, and the recruit list shows %s in their place." % RulerRules._and_list(names)
	return {"title": title, "text": text}


## The transformed sentence for a transformation `faction_id` just completed in `state` (the state after
## it). `own` speaks to the faction ("Your people have become the Celestial Host. Your Spearmen are
## Sunspears now ..."), otherwise to the rival ("The Aurel Crown has become the Celestial Host. Their ...").
## `turn` is the turn it completed at the end of; the new unit can be recruited from the next.
static func transformed_text(state: GameState, faction_id: String, node_id: String, turn: int, own: bool) -> String:
	var fx := node_effects(node_id)
	var f := state.find_faction(faction_id)
	var side := String(node_data(node_id).get("branch", ""))
	var their := "your" if own else "their"
	var they := "you" if own else "they"
	var sentences := []
	sentences.append("Your people have become %s." % branch_ref(side) if own
		else "%s has become %s." % [_cap(_the_faction(state, faction_id)), branch_ref(side)])
	var renames: Dictionary = fx.get("rename", {})
	var units: Dictionary = fx.get("unit", {})
	for type_id in renames:
		var us := RulerRules.unit_stats(state, faction_id, String(type_id))
		var bits := []
		for stat in ["hp", "attack", "defense", "morale", "cost"]:
			if units.get(type_id, {}).has(stat) and us.get("ok", false):
				bits.append(_stat_bit(stat, int(us[stat])))
		sentences.append("%s %s are %s now%s." % [_cap(their), base_unit_name(faction_id, String(type_id)), String(renames[type_id]),
			" (%s)" % ", ".join(bits) if not bits.is_empty() else ""])
	var new_id := String(fx.get("new_unit", ""))
	if not new_id.is_empty() and f != null:
		var us := RulerRules.unit_stats(state, faction_id, new_id)
		if us.get("ok", false):
			var cap := state.find_province(f.capital)
			var ut := TurnResolver.recruitable_type(f, new_id)
			sentences.append("%s can recruit %s (%s, %s, %s, %d gold, %s) at %s from turn %d." % [_cap(they), String(us.name),
				_stat_bit("hp", int(us.hp)), _stat_bit("attack", int(us.attack)), _stat_bit("defense", int(us.defense)), int(us.cost),
				ut.trait_id, cap.name if cap else "the capital", turn + 1])
	var rule := province_rule(state, faction_id)
	if not rule.is_empty():
		sentences.append(province_rule_sentence(state, faction_id, own))
	var opens := String(fx.get("opens_mandate", ""))
	var forswears := String(fx.get("forswears", ""))
	if not opens.is_empty() or not forswears.is_empty():
		var bits := []
		if not opens.is_empty():
			bits.append("%s can now be bought by sacrifice" % RulerRules.mandate_name(opens))
		if not forswears.is_empty():
			var kept := " (%s keep the one %s have)" % [they, they] if RulerRules.has_mandate(state, faction_id, forswears) else ""
			bits.append("%s can't%s" % [RulerRules.mandate_name(forswears), kept])
		sentences.append("%s." % "; ".join(bits))
	return " ".join(sentences)


## The province rule in one sentence, with the faction's numbers now: "Your wounded heal 3 hit points each
## turn in every province you own (Hallowed Land)." `own` false speaks of "their". "" without one.
static func province_rule_sentence(state: GameState, faction_id: String, own: bool = true) -> String:
	var rule := province_rule(state, faction_id)
	var their := "Your" if own else "Their"
	var you := "you" if own else "they"
	match String(rule.get("id", "")):
		HALLOWED_LAND:
			var amount := int(heal_amount(state, faction_id))
			return "%s wounded heal %d hit points each turn in every province %s own (Hallowed Land)." % [their, amount, you]
		FORGES:
			return "%s wounded heal to full each turn in every province with a fort %s own (the Forges)." % [their, you]
		WILD_SPREADS:
			var n := wild_spread_count(state, faction_id)
			return "Each turn %s next to %s forests turns to forest for good (the Wild Spreads)." % [
				"one province %s own" % you if n == 1 else "%d provinces %s own" % [n, you], their.to_lower()] + DenRules.path_text(state, faction_id, own)
		DREAD_LANDS:
			return "Invaders have %d less morale in province battles on %s land (Dread Lands), not on top of a ruler's Dread." % [int(rule.value), their.to_lower()] + DenRules.path_text(state, faction_id, own)
	return ""


## Hallowed Land's heal per fighter for the faction now (Hymn of Dawn doubles it), or 0.
static func heal_amount(state: GameState, faction_id: String) -> int:
	var rule := province_rule(state, faction_id)
	if String(rule.get("id", "")) != HALLOWED_LAND:
		return 0
	return int(rule.value) * maxi(1, mandate_value(state, faction_id, "heal_multiplier", 1))


static func _stat_bit(stat: String, value: int) -> String:
	match stat:
		"hp":
			return "%d hp" % value
		"cost":
			return "%d gold" % value
	return "%s %d" % [stat, value]


## "a quarter", "a third", "a fifth" for a divisor.
static func _fraction_word(divisor: int) -> String:
	match divisor:
		2:
			return "half"
		3:
			return "a third"
		4:
			return "a quarter"
		5:
			return "a fifth"
	return "1/%d" % divisor


# --- validation (GameState.validate) --------------------------------------------------------------

## Checks the path rules a state must keep (§11): without paths, no faction has research; with paths,
## every faction has a ruler (paths need rulers) and a path, its pool is 0 or more, its researched nodes
## are its own, each once, each after its prerequisites, done on turns 0 .. current_turn in order, at most
## one Oath, path_branch is that Oath's side, and its target is legal. Appends plain-language messages to
## `errors` (or push_error when it isn't an Array). M5-1: for a rival in a player's view (GameState.view_relaxes)
## the prerequisites and the turn order of `researched` are relaxed: a view holds the heralded nodes and the ones it
## learned, by the turn it learned them (design/M5_MAGIC_FOG.md §2.7).
static func validate(state: GameState, errors = null) -> bool:
	var ok := true
	for f in state.factions:
		var name := f.faction_name if not f.faction_name.is_empty() else "A faction"
		if not state.paths:
			if f.research_points != 0 or not f.research_target.is_empty() or not f.researched.is_empty() or not f.path_branch.is_empty() \
					or not f.research_queue.is_empty():
				_report(errors, "%s has research, but this game has no paths." % name)
				ok = false
			for ut in f.unit_types:
				if is_new_unit(ut.id):
					_report(errors, "%s can recruit %s, but this game has no paths, and only a transformation brings them." % [name, ut.name])
					ok = false
			continue
		if not f.has_ruler():
			_report(errors, "%s has no ruler, but paths need rulers: a game with paths gives every faction a ruler." % name)
			ok = false
		if path_data(f.id).is_empty():
			_report(errors, "%s has no path in this game." % name)
			ok = false
			continue
		if f.research_points < 0:
			_report(errors, "%s has %d research saved, but research is never below 0." % [name, f.research_points])
			ok = false
		for q in f.research_queue:  # 12-22: only nodes it could ever research wait in the queue
			var qn := node_data(String(q))
			if qn.is_empty() or String(qn.faction) != f.id:
				_report(errors, "%s has '%s' in its research queue, which is not on its path." % [name, String(q)])
				ok = false
		var seen := {}
		var last_turn := 0
		var oaths := []
		for r in f.researched:
			var nid := String(r.get("node", ""))
			var turn := int(r.get("turn", 0))
			var n := node_data(nid)
			if n.is_empty() or String(n.faction) != f.id:
				_report(errors, "%s has researched '%s', which is not on its path." % [name, nid])
				ok = false
				continue
			if seen.has(nid):
				_report(errors, "%s has researched %s twice. Each node is researched once." % [name, node_ref(nid)])
				ok = false
			var relaxed := state.view_relaxes(f.id)  # M5-1 (§2.7): a view knows only some of a rival's nodes
			if state.deep_research and not DeepResearch.granted_by(f.id, nid).is_empty():
				relaxed = true  # 12-22: on a deep tree today's nodes come with the deep ones, whatever today's tree asks first
			for req in n.requires:
				if not seen.has(String(req)) and not relaxed:
					_report(errors, "%s has researched %s without %s before it." % [name, node_ref(nid), node_ref(String(req))])
					ok = false
			if int(n.get("requires_any", 0)) > 0 and not relaxed:
				var ordinary := 0
				for d in seen:
					if is_ordinary(d):
						ordinary += 1
				if ordinary < int(n.requires_any):
					_report(errors, "%s has researched %s with only %d ordinary nodes before it; it needs %d." % [
						name, node_ref(nid), ordinary, int(n.requires_any)])
					ok = false
			if turn < 0 or turn > state.current_turn or (turn < last_turn and not relaxed):
				_report(errors, "%s has researched %s on turn %d, which is out of order (this is turn %d)." % [
					name, node_ref(nid), turn, state.current_turn])
				ok = false
			last_turn = maxi(last_turn, turn)
			if is_oath(nid):
				oaths.append(nid)
			seen[nid] = true
		if oaths.size() > 1:
			_report(errors, "%s has sworn two Oaths. Swearing one closes the other for the rest of the game." % name)
			ok = false
		var expected := String(node_data(String(oaths[0])).branch) if oaths.size() == 1 else ""
		for d in seen:  # 12-22: a deep Oath that swears a side of today's fork itself (DeepPathData "swears")
			if oaths.is_empty() and DeepResearch.is_node(String(d)) and not String(node_effects(String(d)).get("swears", "")).is_empty():
				expected = String(node_effects(String(d)).swears)
		if state.deep_research and state.view_relaxes(f.id) and expected.is_empty():
			expected = f.path_branch  # 12-22: a view may know the side a rival swore without the deep Oath that swore it
		if f.path_branch != expected:
			_report(errors, "%s is sworn to '%s', but its Oaths say %s." % [name, f.path_branch,
				"it swore to %s" % branch_ref(expected) if not expected.is_empty() else "it has sworn none"])
			ok = false
		if not f.research_target.is_empty() and f.path_branch == expected:
			var check := check_research(state, f.id, f.research_target)
			if not check.is_empty():
				_report(errors, "%s is researching something it can't: %s" % [name, String(check.reason)])
				ok = false
		if not _validate_roster(f, seen, name, errors):
			ok = false
	return ok


## The roster agrees with the researched transformations, both ways (§11, M4-2): for every transformation
## on the faction's path, researched means its changed unit carries the new name and its new unit is on the
## roster; not researched means neither. `done` holds the researched node ids.
static func _validate_roster(f: Faction, done: Dictionary, name: String, errors) -> bool:
	var ok := true
	for nid in node_ids(f.id):
		var fx := node_effects(nid)
		var has := done.has(nid)
		var renames: Dictionary = fx.get("rename", {})
		for type_id in renames:
			var ut := TurnResolver.recruitable_type(f, String(type_id))
			if ut == null:
				continue
			var new_name := String(renames[type_id])
			if has and ut.name != new_name:
				_report(errors, "%s has become %s, so its %s should be called %s, but they are called %s." % [name,
					branch_ref(String(node_data(nid).branch)), base_unit_name(f.id, ut.id), new_name, ut.name])
				ok = false
			elif not has and ut.name == new_name:
				_report(errors, "%s's %s are called %s, but it has not researched %s, which renames them." % [name,
					base_unit_name(f.id, ut.id), new_name, node_ref(nid)])
				ok = false
		var new_id := String(fx.get("new_unit", ""))
		if new_id.is_empty():
			continue
		var on_roster := TurnResolver.recruitable_type(f, new_id) != null
		var unit_name := String(new_unit_data(new_id).get("name", new_id))
		if has and not on_roster:
			_report(errors, "%s has become %s, but %s are not on its roster." % [name, branch_ref(String(node_data(nid).branch)), unit_name])
			ok = false
		elif not has and on_roster:
			_report(errors, "%s can recruit %s, but it has not researched %s, which brings them." % [name, unit_name, node_ref(nid)])
			ok = false
	return ok


# --- helpers --------------------------------------------------------------------------------------

static func _part(node_id: String, value: int, note: String) -> Dictionary:
	return {"key": PART_PREFIX + node_id, "node": node_id, "name": _part_name(node_id), "value": value, "note": note,
		"codex": part_codex(node_id), "mandate": ""}


## An Oath's part is named for its economy rule ("Deep Mines"); every other node's for itself.
static func _part_name(node_id: String) -> String:
	var rule := economy_rule_name(node_id)
	return rule if not rule.is_empty() else node_name(node_id)


static func _st(state_name: String, code: String, reason: String) -> Dictionary:
	return {"state": state_name, "code": code, "reason": reason}


static func _count(n: int, singular: String, plural: String) -> String:
	return "%d %s" % [n, singular if n == 1 else plural]


static func _faction_name(state: GameState, faction_id: String) -> String:
	var f := state.find_faction(faction_id)
	return f.faction_name if f else RulerRules._faction_display(faction_id)


## "the Aurel Crown": faction names take "the" in running text.
static func _the_faction(state: GameState, faction_id: String) -> String:
	return "the " + _faction_name(state, faction_id)


static func _cap(text: String) -> String:
	return RulerRules._cap(text)


static func _and_list(items: Array) -> String:
	return RulerRules._and_list(items)


static func _report(errors, msg: String) -> void:
	if errors is Array:
		errors.append(msg)
	else:
		push_error(msg)
