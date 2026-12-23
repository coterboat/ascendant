class_name AIPaths
extends RefCounted
## The computer's research plan in a game with paths (M4, design/M4_ASCENSION.md §8.1; ticket M4-5, #70).
## Pure code: no nodes, no scenes, no state of its own. AIPlayer reads it every turn.
##
##   var side := AIPaths.choose_branch(game_seed, seat, "warrior_king", "kingdom")   # "celestial_host" | "living_iron"
##   var node := AIPaths.next_node(state, "kingdom", AIPaths.sequence("kingdom", "warrior_king", side))
##
## The plan, per build preset (AI_PATHS, the spec's `ai_path`): the listed ordinary nodes, then the chosen
## side's Oath, then its transformation, then the remaining ordinary nodes in data order. The computer gives
## a ResearchOrder only when its own target is empty or differs from the plan's next node, so most turns
## carry none (an Oath's transformation becomes the target by itself).
##
## The fork (choose_branch) is a weighted pick, the FIRST draw of its own stream,
## SeededRNG(AISeat.seat_seed(game_seed, seat) + BRANCH_SALT). It never touches the seat's RNG, so every
## draw the seat makes, and with it every M1/M2 computer game, is unchanged. It is a pure function of the
## seed, the seat and the preset, so it needs no saved AI state: a save, a replay or a test gets the same side.
##
## Privacy (§3.3): only the faction's OWN research target is ever read here. A rival's completed nodes and
## sworn side are public; its target is not, and nothing in ai/ reads it.
##
## Proposed by the director in the spec (§8.1). The spec puts `ai_path` in data/build_presets.gd; that file
## is outside the AI ticket's lane, so the same table lives here, keyed by preset id.

## Salt of the fork's random stream (§8.1): its own stream, never the seat RNG.
const BRANCH_SALT := 7

## Per build preset (data/build_presets.gd ids): the ordinary nodes taken before the fork, in order, and
## the weights of the two sides of the fork, [[branch id, weight], ...] in PathData.BRANCHES order.
const AI_PATHS := {
	"warrior_king": {"faction": "kingdom", "before": ["crown_drillyard", "crown_charters"],
		"weights": [["celestial_host", 1], ["living_iron", 1]]},
	"iron_crown": {"faction": "kingdom", "before": ["crown_charters", "crown_drillyard", "crown_stables"],
		"weights": [["celestial_host", 1], ["living_iron", 1]]},
	"regents_court": {"faction": "kingdom", "before": ["crown_drillyard", "crown_arbalests"],
		"weights": [["celestial_host", 1], ["living_iron", 1]]},
	"beast_god_unbound": {"faction": "beasts", "before": ["beasts_boar_hide", "beasts_raiding"],
		"weights": [["thorn_wild", 1], ["blood_pact", 1]]},
	"clan_moot": {"faction": "beasts", "before": ["beasts_raiding", "beasts_boar_hide", "beasts_forest_stride"],
		"weights": [["thorn_wild", 1], ["blood_pact", 1]]},
	"blood_of_the_fang": {"faction": "beasts", "before": ["beasts_boar_hide", "beasts_bone_fangs"],
		"weights": [["thorn_wild", 1], ["blood_pact", 1]]},
	# CW-6 (design/CANDLEWAKE.md §6, §8.7): the Candlewake's plans. Each preset leans to the side that suits its build, and each
	# side has a plan of its own ("sides"): the Golden Wake is economy and a sooner Wake (Sitting Up Early first, then the
	# Oath of the Kept, and by sacrifice the gold mandates); the Red Wake is momentum and flame 4 (Thicker Tallow first, Hungry
	# Gleaners after the transformation, and by sacrifice Kindling and Veteran Levies). "why" is the plan's reason, said in
	# the note when the Oath is sworn. Only these three presets have "sides": every other plan reads as it always did.
	"the_long_procession": {"faction": "candlewake", "before": ["wake_thicker_tallow", "wake_sitting_up_early"],
		"weights": [["golden_wake", 1], ["red_wake", 3]], "sides": {
			"golden_wake": {"why": "Half-Death keeps all its power, so the gold of Meadow Wake and a Wake that comes sooner buy the host it lacks"},
			"red_wake": {"why": "Half-Death marches with the host and Harvests its battles, and the Red Wake's flame 4 and the Swelling feed on every win"}}},
	"ninth_chandlers_vigil": {"faction": "candlewake", "before": ["wake_sitting_up_early", "wake_thicker_tallow"],
		"weights": [["golden_wake", 3], ["red_wake", 1]], "sides": {
			"golden_wake": {"why": "Mother Tallow keeps the capital and the build lives on gold, so Meadow Wake pays where the Wake cost and the Wake-Line comes sooner"},
			"red_wake": {"why": "Kindling lights every new army at flame 2, and the Red Wake carries a hot army on to flame 4"}}},
	"harvest_moot": {"faction": "candlewake", "before": ["wake_thicker_tallow", "wake_sitting_up_early"],
		"weights": [["golden_wake", 1], ["red_wake", 2]], "sides": {
			"golden_wake": {"why": "Iron Discipline holds the line while the Wake grows, and the Golden Wake makes it pay"},
			"red_wake": {"why": "Half-Death Harvests the battles it fights beside the host, and the Swelling raises one more from each"}}},
}

## CW-6: the plan of each side of the Candlewake's fork, for a preset with "sides" (above): the ordinary nodes before the Oath,
## the ordinary nodes after the transformation, in order, and the mandates the computer buys by sacrifice, first.
const SIDE_PLANS := {
	"golden_wake": {"before": ["wake_sitting_up_early", "wake_thicker_tallow"], "after": ["wake_hungry_gleaners", "wake_brighter_flare"],
		"sacrifices": ["heavy_tithes", "tallow_levy"], "aim": "economy and a sooner Wake"},
	"red_wake": {"before": ["wake_thicker_tallow", "wake_sitting_up_early"], "after": ["wake_hungry_gleaners", "wake_brighter_flare"],
		"sacrifices": ["kindling", "veteran_levies"], "aim": "momentum and flame 4"},
}


## M5-10 (#121, design/M5_MAGIC_FOG.md §10.2): the spec puts `ai_arcana` in data/build_presets.gd, which is outside the AI
## ticket's lane, so the same table lives here, keyed by preset id, as AI_PATHS does. "first": how many of the preset's
## ordinary nodes (AI_PATHS "before") it researches before its aligned school's tier I spell. The spec says after its first.
const AI_ARCANA := {
	"warrior_king": {"first": 1},
	"iron_crown": {"first": 1},
	"regents_court": {"first": 1},
	"beast_god_unbound": {"first": 1},
	"clan_moot": {"first": 1},
	"blood_of_the_fang": {"first": 1},
}


## The arcana plan of `preset_id`: {"first"}. A custom build gets the spec's default, after its first ordinary node.
static func arcana_plan_for(preset_id: String) -> Dictionary:
	return AI_ARCANA.get(preset_id, {"first": 1}).duplicate()


## The research plan of `preset_id` for `faction_id`: {"faction", "before", "weights"}. A custom build (no
## preset, or a preset of another faction) gets a stand-in: the faction's two tier I nodes in data order, and
## even weights over its two sides. {} for a faction without a path.
static func plan_for(preset_id: String, faction_id: String) -> Dictionary:
	var plan: Dictionary = AI_PATHS.get(preset_id, {})
	if not plan.is_empty() and String(plan.faction) == faction_id:
		return plan.duplicate(true)
	if AscensionRules.path_data(faction_id).is_empty():
		return {}
	var before := []
	for nid in AscensionRules.node_ids(faction_id):
		if AscensionRules.node_kind(nid) == PathData.TIER1:
			before.append(nid)
	var weights := []
	for b in AscensionRules.branches_for(faction_id):  # a custom build of any faction, the Candlewake's too: even odds
		weights.append([b, 1])
	return {"faction": faction_id, "before": before, "weights": weights}


## CW-6: the plan of side `branch_id` for `preset_id` (SIDE_PLANS, with the preset's "why"): {"before", "after", "sacrifices",
## "aim", "why"}, or {} when the preset's plan has no "sides" (every Crown and Clans plan, and a custom build).
static func side_plan_for(preset_id: String, faction_id: String, branch_id: String) -> Dictionary:
	var plan := plan_for(preset_id, faction_id)
	var sides: Dictionary = plan.get("sides", {})
	if not sides.has(branch_id) or not SIDE_PLANS.has(branch_id):
		return {}
	var out: Dictionary = SIDE_PLANS[branch_id].duplicate(true)
	out["why"] = String(sides[branch_id].get("why", ""))
	return out


## CW-6: the sacrifice picks of a preset that plans by side: the side's mandates first (SIDE_PLANS "sacrifices"), then the
## preset's own picks. `picks` as they are for every plan without "sides".
static func side_sacrifices(preset_id: String, faction_id: String, branch_id: String, picks: Array) -> Array:
	var sp := side_plan_for(preset_id, faction_id, branch_id)
	if sp.is_empty():
		return picks
	var out: Array = sp.sacrifices.duplicate()
	for m in picks:
		if not out.has(m):
			out.append(m)
	return out


## The side of the fork the computer in 0-based `seat` swears to (§8.1): a weighted pick over the plan's
## weights, made with the first draw of SeededRNG(AISeat.seat_seed(game_seed, seat) + BRANCH_SALT). "" for a
## faction without a path.
static func choose_branch(game_seed: int, seat: int, preset_id: String, faction_id: String) -> String:
	var weights: Array = plan_for(preset_id, faction_id).get("weights", [])
	var total := 0
	for w in weights:
		total += maxi(0, int(w[1]))
	if total <= 0:
		return ""
	var roll := SeededRNG.new(AISeat.seat_seed(game_seed, seat) + BRANCH_SALT).randi_range(0, total - 1)
	for w in weights:
		roll -= maxi(0, int(w[1]))
		if roll < 0:
			return String(w[0])
	return String(weights.back()[0])


## The chance of each side under the plan's weights, as a whole percentage: {branch id: pct}.
static func branch_odds(preset_id: String, faction_id: String) -> Dictionary:
	var weights: Array = plan_for(preset_id, faction_id).get("weights", [])
	var total := 0
	for w in weights:
		total += maxi(0, int(w[1]))
	var out := {}
	for w in weights:
		out[String(w[0])] = PortableMath.round_i(100.0 * maxi(0, int(w[1])) / maxf(1.0, float(total)))
	return out


## The whole research order for `preset_id` on side `branch_id` (§8.1): the listed ordinary nodes, the
## side's Oath and transformation, then the remaining ordinary nodes in data order. M5-10 (`magic`, a game with magic): the
## arcana join it (design/M5_MAGIC_FOG.md §10.2). The aligned school's tier I comes after the first ordinary node(s)
## (AI_ARCANA); after the transformation come the aligned tier II, tier III and mastery, then the remaining ordinary
## nodes, then the other school's tier I, tier II and mastery. Without `magic` the order is exactly the M4 one.
static func sequence(faction_id: String, preset_id: String, branch_id: String, magic: bool = false) -> Array:
	var plan := plan_for(preset_id, faction_id)
	if plan.is_empty():
		return []
	var side_plan := side_plan_for(preset_id, faction_id, branch_id)  # CW-6: {} for every plan without "sides"
	var out: Array = side_plan.get("before", plan.before).duplicate()
	var side := AscensionRules.branch_data(branch_id)
	var arcana := AIMagic.arcana_order(faction_id, branch_id) if magic else {}
	var aligned: Array = arcana.get("aligned", [])
	if not aligned.is_empty():
		out.insert(mini(int(arcana_plan_for(preset_id).first), out.size()), aligned[0])
	if not side.is_empty() and String(side.faction) == faction_id:
		out.append(String(side.oath))
		out.append(String(side.transformation))
	if not aligned.is_empty():
		out.append_array(aligned.slice(1))
	for nid in side_plan.get("after", []):
		if not out.has(nid):
			out.append(nid)
	for nid in AscensionRules.node_ids(faction_id):
		if AscensionRules.is_ordinary(nid) and not out.has(nid):
			out.append(nid)
	out.append_array(arcana.get("other", []))
	return out


## The first node of `seq` that the faction may research now (AscensionRules.check_research: available, or
## already its target), or "" when none is (the plan is done). Reads only the faction's own state.
static func next_node(state: GameState, faction_id: String, seq: Array) -> String:
	for nid in seq:
		if AscensionRules.check_research(state, faction_id, String(nid)).is_empty():
			return String(nid)
	return ""


## The node to order this turn, or "" for no ResearchOrder: the plan's next node, when the faction's own
## target is empty or another node. The side is the one the faction already swore, if any, else `branch_id`.
static func order_for(state: GameState, faction_id: String, preset_id: String, branch_id: String) -> String:
	if not AscensionRules.has_paths(state):
		return ""
	var sworn := AscensionRules.branch(state, faction_id)
	var want := next_node(state, faction_id, sequence(faction_id, preset_id, sworn if not sworn.is_empty() else branch_id, MagicRules.has_magic(state)))
	if want.is_empty() or want == AscensionRules.research_target(state, faction_id):
		return ""
	return want


## The nodes the faction completed at the end of `turn` (public: both turn reports named them), in order.
static func done_on(state: GameState, faction_id: String, turn: int) -> Array:
	var out := []
	for nid in AscensionRules.researched(state, faction_id):
		if AscensionRules.researched_turn(state, faction_id, nid) == turn:
			out.append(nid)
	return out


# --- Research: Deep (12-22, docs/design-notes/tech-trees-1222.md "The computer") -------------------------------------------------
# On a deep tree (DeepResearch.is_deep) the computer draws one of its faction's four roads and commits to it: the road's
# Opening, a Work, the Oath and the Becoming; then the mending node, the second Work, the rest of the Common Lore and the
# Height; then the Opening and Works of the road that pairs with it, and last the other roads' Openings and Works. The draw is
# weighted by the build (a road each preset leans to and one it leans from) and by the land round the capital, and it is the
# first draw of its own stream, as the fork's is, so a save, a replay or a test gets the same road.

## Salt of the road's random stream: its own stream, never the seat RNG nor the fork's.
const ROAD_SALT := 11
## Per build preset: the road it leans to and the road it leans from.
const DEEP_LEANS := {
	"warrior_king": {"to": "march", "from": "writ"},
	"iron_crown": {"to": "forge", "from": "dawn"},
	"regents_court": {"to": "dawn", "from": "march"},
	"beast_god_unbound": {"to": "blood", "from": "moot"},
	"clan_moot": {"to": "moot", "from": "grove"},
	"blood_of_the_fang": {"to": "raid", "from": "grove"},
	"the_long_procession": {"to": "snuffed", "from": "kept"},
	"ninth_chandlers_vigil": {"to": "kept", "from": "snuffed"},
	"harvest_moot": {"to": "procession", "from": "lamp"},
}
## Per road: the terrain round the capital that suits it (two or more such provinces among the capital and its neighbours
## raise its weight), and the road it pairs with once its own is walked.
const DEEP_ROADS := {
	"dawn": {"terrain": "", "pair": "writ"},
	"forge": {"terrain": "hills", "pair": "march"},
	"writ": {"terrain": "plains", "pair": "dawn"},
	"march": {"terrain": "", "pair": "forge"},
	"grove": {"terrain": "forest", "pair": "raid"},
	"blood": {"terrain": "", "pair": "moot"},
	"raid": {"terrain": "", "pair": "grove"},
	"moot": {"terrain": "", "pair": "blood"},
	"kept": {"terrain": "", "pair": "procession"},
	"snuffed": {"terrain": "", "pair": "lamp"},
	"procession": {"terrain": "", "pair": "kept"},
	"lamp": {"terrain": "", "pair": "snuffed"},
}
const ROAD_BASE := 2
const ROAD_LEAN := 3
const ROAD_LAND := 2


## The weight of each road for the computer in `faction_id` with `preset_id`: [[road id, weight], ...] in the tree's order.
## Every road keeps a weight of at least 1, so every road is taken in some games.
static func road_weights(state: GameState, faction_id: String, preset_id: String) -> Array:
	var lean: Dictionary = DEEP_LEANS.get(preset_id, {})
	var f := state.find_faction(faction_id)
	var cap := state.find_province(f.capital) if f != null else null
	var terrains := {}
	if cap != null:
		terrains[cap.terrain] = 1
		for nid in cap.neighbors:
			var p := state.find_province(String(nid))
			if p != null:
				terrains[p.terrain] = int(terrains.get(p.terrain, 0)) + 1
	var out := []
	for r in DeepResearch.roads(faction_id):
		var rid := String(r.id)
		var w := ROAD_BASE
		if String(lean.get("to", "")) == rid:
			w += ROAD_LEAN
		if String(lean.get("from", "")) == rid:
			w -= 1
		var land := String(DEEP_ROADS.get(rid, {}).get("terrain", ""))
		if not land.is_empty() and int(terrains.get(land, 0)) >= 2:
			w += ROAD_LAND
		out.append([rid, maxi(1, w)])
	return out


## The road the computer in 0-based `seat` commits to: the road it swore, else the first it opened, else a weighted draw
## (road_weights), the first draw of SeededRNG(AISeat.seat_seed(game_seed, seat) + ROAD_SALT).
static func choose_road(state: GameState, game_seed: int, seat: int, preset_id: String, faction_id: String) -> String:
	var sworn := DeepResearch.sworn_road(state, faction_id)
	if not sworn.is_empty():
		return sworn
	var opened := DeepResearch.opened_roads(state, faction_id)
	if not opened.is_empty():
		return String(opened[0])
	var weights := road_weights(state, faction_id, preset_id)
	var total := 0
	for w in weights:
		total += int(w[1])
	if total <= 0:
		return ""
	var roll := SeededRNG.new(AISeat.seat_seed(game_seed, seat) + ROAD_SALT).randi_range(0, total - 1)
	for w in weights:
		roll -= int(w[1])
		if roll < 0:
			return String(w[0])
	return String(weights.back()[0])


## The whole research order of a computer committed to `road_id` (see above).
static func deep_sequence(faction_id: String, road_id: String) -> Array:
	var common := []
	for n in DeepResearch.tree(faction_id).get("common", []):
		common.append(String(n.id))
	var works := DeepResearch.road_nodes(faction_id, road_id, DeepPathData.WORK)
	var out := [DeepResearch.road_node(faction_id, road_id, DeepPathData.OPENING)]
	out.append_array(works.slice(0, 1))
	out.append(DeepResearch.road_node(faction_id, road_id, DeepPathData.OATH))
	out.append(DeepResearch.road_node(faction_id, road_id, DeepPathData.BECOMING))
	out.append_array(common.slice(0, 1))
	out.append_array(works.slice(1))
	out.append_array(common.slice(1))
	out.append(DeepResearch.road_node(faction_id, road_id, DeepPathData.HEIGHT))
	var rest := [String(DEEP_ROADS.get(road_id, {}).get("pair", ""))]
	for r in DeepResearch.roads(faction_id):
		if String(r.id) != road_id and not rest.has(String(r.id)):
			rest.append(String(r.id))
	for rid in rest:
		if DeepResearch.road(faction_id, String(rid)).is_empty():
			continue
		out.append(DeepResearch.road_node(faction_id, String(rid), DeepPathData.OPENING))
		out.append_array(DeepResearch.road_nodes(faction_id, String(rid), DeepPathData.WORK))
	return out.filter(func(nid): return not String(nid).is_empty())


## The node to order this turn on a deep tree, or "" for no ResearchOrder (as order_for).
static func deep_order_for(state: GameState, faction_id: String, road_id: String) -> String:
	var seq := deep_sequence(faction_id, road_id)
	if DeepResearch.is_tracks(state, faction_id):
		# 12-23 (two tracks): the Oath track has its own target. With none set, the first step of the road it may take is ordered
		# (the Oath, as soon as its Opening and a Work are researched); research goes on along the rest of the plan.
		var f := state.find_faction(faction_id)
		if f.oath_target.is_empty():
			for st in DeepResearch.OATH_STEPS:
				var nid := DeepResearch.road_node(faction_id, road_id, String(st))
				if AscensionRules.check_research(state, faction_id, nid).is_empty():
					return nid
		seq = seq.filter(func(nid): return not DeepResearch.is_oath_step(String(nid)))
	var want := next_node(state, faction_id, seq)
	if want.is_empty() or want == AscensionRules.research_target(state, faction_id):
		return ""
	return want
