class_name DeepResearch
## "Research: Deep" (12-22, docs/design-notes/tech-trees-1222.md): the rules of the deep research trees (data/deep_paths.gd,
## DeepPathData). Pure functions over GameState: no nodes, no scenes, no randomness. A proposal behind a switch that is off by
## default: GameState.deep_research, the new game screen's "Research: Deep". In a game without it every function here reads
## "not deep" and nothing changes. In a game with it, a faction that has a deep tree (DeepPathData.TREES) researches that tree
## and nothing else: today's path nodes and arcana are not bought there, they come with the deep nodes that grant them, so every
## rule, text and picture of a granted node is today's own. A faction without a deep tree plays today's tree in the same game.
## AscensionRules (the research order, phase and prices), RulerRules (mandates by research, prices), SiegeRules (recruit limits,
## the capture wait, the palisade's price), DefenseRules (the levy's numbers), FogRules (sight) and TurnResolver (healing) read it.
##
##   is_deep(state, fid)                 the faction researches a deep tree in this game
##   node_ids(fid), node(id), is_node(id), step(id), road_of(id), roads(fid), road(fid, road id)
##   opened_roads(state, fid), sworn_road(state, fid), identity(state, fid), identity_line(state, fid)
##   list_price(id, pace), breadth(state, fid), price(state, fid, id), price_lines(state, fid, id)
##   node_state(state, fid, id)          as AscensionRules.node_state: {"state", "code", "reason"}
##   granted_by(fid, today's node id)    the deep node that grants it, or ""
##   effect_sum / effect_max / effect_min / has_effect(state, fid, key)
##   research_parts(state, fid)          the deep economy's parts of research a turn (AscensionRules.research_rate)
##   heal_step(state, fid, fought)       the mending nodes, in the research phase

const KIND_PREFIX := "deep_"

## A bench lever, never set by the game: when not empty, only these factions research their deep trees in a deep game, so one
## faction's tree can be measured against the others' trees of today (tools/autoplay/research_trace.gd --only).
static var only_factions: Array = []

static var _by_id := {}
static var _granted := {}


# --- data lookups ---------------------------------------------------------------------------------

static func has_tree(faction_id: String) -> bool:
	return DeepPathData.TREES.has(faction_id)


static func tree(faction_id: String) -> Dictionary:
	return DeepPathData.TREES.get(faction_id, {})


## True when `faction_id` researches a deep tree in this game: the switch is on, the game has paths, and the faction has one.
static func is_deep(state: GameState, faction_id: String) -> bool:
	return state != null and state.deep_research and state.paths and has_tree(faction_id) \
		and (only_factions.is_empty() or only_factions.has(faction_id))


static func _index() -> void:
	if not _by_id.is_empty():
		return
	for fid in DeepPathData.TREES:
		var t: Dictionary = DeepPathData.TREES[fid]
		for n in t.common:
			_add(fid, n, {})
		for r in t.roads:
			for n in r.nodes:
				_add(fid, n, r)


static func _add(fid: String, n: Dictionary, r: Dictionary) -> void:
	var copy: Dictionary = n.duplicate(true)
	copy["faction"] = fid
	copy["kind"] = KIND_PREFIX + String(n.step)
	copy["requires"] = []  # the deep rules are node_state's; AscensionRules.validate reads these two as "nothing"
	copy["requires_any"] = 0
	copy["branch"] = ""
	copy["cost"] = int(DeepPathData.PRICES.quick[String(n.step)])
	copy["codex"] = String(r.get("codex", "deep_research"))
	copy["road_name"] = String(r.get("name", ""))
	_by_id[String(n.id)] = copy
	for g in n.grants:
		_granted["%s/%s" % [fid, String(g)]] = String(n.id)


## The deep node with this id (with "faction", "kind" "deep_<step>", "cost" Quick's list price, "codex"), or {}.
static func node(node_id: String) -> Dictionary:
	_index()
	if not LeaderRules.shown.is_empty() and _by_id.has(node_id):
		return LeaderRules.node_words(_by_id[node_id])  # 12-31: words only: what a step gives where a mandate is another leader's own
	return _by_id.get(node_id, {})


static func is_node(node_id: String) -> bool:
	_index()
	return _by_id.has(node_id)


## The faction's deep node ids: the Common Lore, then each road in order.
static func node_ids(faction_id: String) -> Array:
	var out := []
	var t := tree(faction_id)
	for n in t.get("common", []):
		out.append(String(n.id))
	for r in t.get("roads", []):
		for n in r.nodes:
			out.append(String(n.id))
	return out


static func step(node_id: String) -> String:
	return String(node(node_id).get("step", ""))


## "Opening", "Work", "Oath", "Becoming", "Height" or "Common Lore".
static func step_name(node_id: String) -> String:
	return String(DeepPathData.STEP_NAMES.get(step(node_id), ""))


static func road_of(node_id: String) -> String:
	return String(node(node_id).get("road", ""))


static func roads(faction_id: String) -> Array:
	return tree(faction_id).get("roads", [])


static func road(faction_id: String, road_id: String) -> Dictionary:
	for r in roads(faction_id):
		if String(r.id) == road_id:
			return r
	return {}


## The node of `road_id` at `step_id` (the first one, for the two Works), or "".
static func road_node(faction_id: String, road_id: String, step_id: String) -> String:
	for n in road(faction_id, road_id).get("nodes", []):
		if String(n.step) == step_id:
			return String(n.id)
	return ""


## The nodes of `road_id` at `step_id` (two for the Works).
static func road_nodes(faction_id: String, road_id: String, step_id: String) -> Array:
	var out := []
	for n in road(faction_id, road_id).get("nodes", []):
		if String(n.step) == step_id:
			out.append(String(n.id))
	return out


## The deep node that grants today's node `legacy_id` to `faction_id`, or "".
static func granted_by(faction_id: String, legacy_id: String) -> String:
	_index()
	return String(_granted.get("%s/%s" % [faction_id, legacy_id], ""))


# --- reading a game -------------------------------------------------------------------------------

## Whether all a node brings is magic (spells, mastery): in a game without magic it only opens or carries on its road.
static func only_spells(node_id: String) -> bool:
	var n := node(node_id)
	return not n.is_empty() and not Array(n.grants).is_empty() and Dictionary(n.effects).is_empty() and Array(n.grants).all(func(g): return AscensionRules.is_arcana(String(g)))


static func _done(state: GameState, faction_id: String) -> Array:
	return AscensionRules.researched(state, faction_id) if is_deep(state, faction_id) else []


## The roads the faction has opened (a road is open once any node of it is researched), in the order opened.
static func opened_roads(state: GameState, faction_id: String) -> Array:
	var out := []
	for nid in _done(state, faction_id):
		var rid := road_of(String(nid))
		if not rid.is_empty() and not out.has(rid):
			out.append(rid)
	return out


## The road the faction swore (the road of the Oath it researched), or "".
static func sworn_road(state: GameState, faction_id: String) -> String:
	for nid in _done(state, faction_id):
		if step(String(nid)) == DeepPathData.OATH:
			return road_of(String(nid))
	return ""


## Who the faction is: its sworn road's identity ("the Iron Crown"), or "" before its Oath.
static func identity(state: GameState, faction_id: String) -> String:
	return String(road(faction_id, sworn_road(state, faction_id)).get("identity", ""))


## The "you are here" line of the research panel: "You are the Iron Crown. Next on your road: Living Iron." or, before the
## Oath, "Unsworn. Furthest along: the Forge Road (2 of 3 steps to its Oath)."
static func identity_line(state: GameState, faction_id: String) -> String:
	if not is_deep(state, faction_id):
		return ""
	var sworn := sworn_road(state, faction_id)
	var done := _done(state, faction_id)
	if not sworn.is_empty():
		var next := ""
		for n in road(faction_id, sworn).nodes:
			if not done.has(String(n.id)):
				next = String(n.name)
				break
		var who := "You are %s." % identity(state, faction_id)
		return who + (" Next on your road: %s." % next if not next.is_empty() else " Your road is walked to its end.")
	var best := ""
	var best_n := 0
	for r in roads(faction_id):
		var n := 0
		for nd in r.nodes:
			if [DeepPathData.OPENING, DeepPathData.WORK].has(String(nd.step)) and done.has(String(nd.id)):
				n += 1
		if n > best_n:
			best_n = n
			best = String(r.name)
	if best.is_empty():
		return "Unsworn. Open a road: its Oath says who you are."
	return "Unsworn. Furthest along: %s (%d of 2 steps to its Oath)." % [best, mini(best_n, 2)]


# --- prices ---------------------------------------------------------------------------------------

static func _prices(pace: String) -> Dictionary:
	return DeepPathData.PRICES.get(PaceData.resolve(pace), DeepPathData.PRICES.quick)


## Prices are set for a land of this many provinces (Noonfork). On a bigger land there is more to hold, so more research and
## more deeds: every research price and every Oath-track price is multiplied by provinces / LAND_BASE (never below 1).
const LAND_BASE := 18


## `price` as a land of this game's size pays it: price x provinces / LAND_BASE on a bigger land, rounded to the nearest
## `step` (5 for research, 1 for the deed currency); the price itself on a land of LAND_BASE provinces or fewer.
static func land_price(state: GameState, price: int, step: int = 5) -> int:
	var n: int = state.provinces.size() if state != null else LAND_BASE
	if n <= LAND_BASE or price <= 0:
		return price
	return maxi(step, PortableMath.round_i(float(price) * n / LAND_BASE / step) * step)


## "half again" for a land of 27 or 28 provinces, "a third again", "twice", or "" on a land that changes no price.
static func land_words(provinces: int) -> String:
	if provinces <= LAND_BASE:
		return ""
	return "%d%% more" % PortableMath.round_i(100.0 * (provinces - LAND_BASE) / LAND_BASE)


## What `node_id` costs at `pace` before Breadth.
static func list_price(node_id: String, pace: String = "") -> int:
	return int(_prices(pace).get(step(node_id), 0))


## Breadth: what every node costs more, for the roads the faction has opened beyond its first.
static func breadth(state: GameState, faction_id: String) -> int:
	if not is_deep(state, faction_id):
		return 0
	return int(_prices(state.pace).breadth) * maxi(0, opened_roads(state, faction_id).size() - 1)


## True when `node_id` costs the faction nothing: it gives a mandate's rule and the faction's ruler already holds that mandate.
static func is_free(state: GameState, faction_id: String, node_id: String) -> bool:
	var mid := LeaderRules.granted(state, faction_id, String(node(node_id).get("effects", {}).get("mandate", "")))
	if mid.is_empty():
		return false
	var f := state.find_faction(faction_id)
	return f != null and f.mandates.has(mid)


## What `faction_id` pays for `node_id` now: its list price at the game's pace plus Breadth; nothing for a free node.
static func price(state: GameState, faction_id: String, node_id: String) -> int:
	if is_free(state, faction_id, node_id):
		return 0
	return land_price(state, list_price(node_id, state.pace)) + breadth(state, faction_id)


## The price in lines, for the card's breakdown: [{"label", "value", "note"}], adding up to price().
static func price_lines(state: GameState, faction_id: String, node_id: String) -> Array:
	if is_free(state, faction_id, node_id):
		return [{"label": "Your ruler already holds %s" % RulerRules.mandate_name(LeaderRules.granted(state, faction_id, String(node(node_id).effects.mandate))), "value": 0,
			"note": "so this costs nothing"}]
	var lines := [{"label": "%s %s" % [_a(step_name(node_id)), step_name(node_id)], "value": land_price(state, list_price(node_id, state.pace)),
		"note": "its price at this game's pace" + (", on a land of %d provinces (%s than on 18)" % [state.provinces.size(),
			land_words(state.provinces.size())] if state.provinces.size() > LAND_BASE else "")}]
	var extra := breadth(state, faction_id)
	if extra > 0:
		lines.append({"label": "Breadth", "value": extra, "note": "%d for every road you have opened beyond your first (%d opened)" % [
			int(_prices(state.pace).breadth), opened_roads(state, faction_id).size()]})
	return lines


## What opening `node_id`'s road would add to every later price, or 0 when the road is open already or it would be the first:
## the warning on an Opening's card.
static func breadth_if_opened(state: GameState, faction_id: String, node_id: String) -> int:
	var rid := road_of(node_id)
	var opened := opened_roads(state, faction_id)
	if rid.is_empty() or opened.has(rid) or opened.is_empty():
		return 0
	return int(_prices(state.pace).breadth)


## Everything the faction's tree costs at list price at the game's pace (all 28 nodes).
static func tree_total(state: GameState, faction_id: String) -> int:
	var total := 0
	for nid in node_ids(faction_id):
		total += land_price(state, list_price(String(nid), state.pace))
	return total


# --- node states (the research order's rule) ------------------------------------------------------

## The state of deep node `node_id` for `faction_id`, as AscensionRules.node_state gives it for today's nodes.
static func node_state(state: GameState, faction_id: String, node_id: String) -> Dictionary:
	var n := node(node_id)
	var f := state.find_faction(faction_id)
	var done := _done(state, faction_id)
	var name := String(n.name)
	if done.has(node_id):
		var turn := AscensionRules.researched_turn(state, faction_id, node_id)
		return _st(AscensionRules.RESEARCHED, "already_researched", "%s is already researched (done at the end of turn %d)." % [name, turn])
	var rid := String(n.road)
	var st := String(n.step)
	var sworn := sworn_road(state, faction_id)
	if [DeepPathData.OATH, DeepPathData.BECOMING, DeepPathData.HEIGHT].has(st) and not sworn.is_empty() and sworn != rid:
		var oath := road_node(faction_id, sworn, DeepPathData.OATH)
		return _st(AscensionRules.CLOSED, "closed", "Closed: you swore %s on turn %d, and one Oath closes the Oath, Becoming and Height of every other road for the rest of the game." % [
			String(node(oath).name), AscensionRules.researched_turn(state, faction_id, oath)])
	var missing := ""
	if st == DeepPathData.WORK:
		missing = _first_missing(done, [road_node(faction_id, rid, DeepPathData.OPENING)])
	elif st == DeepPathData.OATH:
		missing = _first_missing(done, [road_node(faction_id, rid, DeepPathData.OPENING)])
		if missing.is_empty() and not paid_by_deeds(state, faction_id, node_id):  # on two tracks an Oath needs only its Opening
			var works := road_nodes(faction_id, rid, DeepPathData.WORK)
			if not works.any(func(w): return done.has(w)):
				return _st(AscensionRules.NEEDS, "needs_prerequisite", "%s needs one of its road's Works first: %s or %s." % [name,
					String(node(works[0]).name), String(node(works[1]).name)])
	elif st == DeepPathData.BECOMING:
		missing = _first_missing(done, [road_node(faction_id, rid, DeepPathData.OATH)])
	elif st == DeepPathData.HEIGHT:
		missing = _first_missing(done, [road_node(faction_id, rid, DeepPathData.BECOMING)] + road_nodes(faction_id, rid, DeepPathData.WORK))
	if not missing.is_empty():
		return _st(AscensionRules.NEEDS, "needs_prerequisite", "%s needs %s first. %s costs %d research; you have %d and gain %d a turn." % [
			name, String(node(missing).name), String(node(missing).name), price(state, faction_id, missing), f.research_points,
			int(AscensionRules.research_rate(state, faction_id).rate)])
	if f.research_target == node_id or (f.oath_target == node_id and paid_by_deeds(state, faction_id, node_id)):
		return _st(AscensionRules.RESEARCHING, "", "")
	return _st(AscensionRules.AVAILABLE, "", "")


## Why today's node `legacy_id` can't be chosen by a faction on a deep tree: it comes with a deep node.
static func legacy_state(state: GameState, faction_id: String, legacy_id: String) -> Dictionary:
	var by := granted_by(faction_id, legacy_id)
	var name := AscensionRules.node_name(legacy_id)
	if by.is_empty():
		return _st(AscensionRules.CLOSED, "deep_absent", "%s is not part of the deep tree this game plays." % name)
	return _st(AscensionRules.CLOSED, "deep_granted", "%s comes with %s (%s) in this game: research that." % [name, String(node(by).name),
		String(node(by).road_name) if not String(node(by).road_name).is_empty() else "Common Lore"])


static func _first_missing(done: Array, needed: Array) -> String:
	for nid in needed:
		if not String(nid).is_empty() and not done.has(String(nid)):
			return String(nid)
	return ""


## The nodes an Oath closes when sworn: the Oath, Becoming and Height of the faction's other roads (node ids).
static func closed_by(faction_id: String, oath_id: String) -> Array:
	var out := []
	for r in roads(faction_id):
		if String(r.id) == road_of(oath_id):
			continue
		for n in r.nodes:
			if [DeepPathData.OATH, DeepPathData.BECOMING, DeepPathData.HEIGHT].has(String(n.step)):
				out.append(String(n.id))
	return out


# --- effects --------------------------------------------------------------------------------------

static func has_effect(state: GameState, faction_id: String, key: String) -> bool:
	for nid in _done(state, faction_id):
		if node(String(nid)).get("effects", {}).has(key):
			return true
	return false


static func effect_sum(state: GameState, faction_id: String, key: String) -> int:
	var out := 0
	for nid in _done(state, faction_id):
		out += int(node(String(nid)).get("effects", {}).get(key, 0))
	return out


## The largest value of `key` over the researched nodes, or `fallback` when none has it.
static func effect_max(state: GameState, faction_id: String, key: String, fallback: int = 0) -> int:
	var out := fallback
	var found := false
	for nid in _done(state, faction_id):
		var fx: Dictionary = node(String(nid)).get("effects", {})
		if fx.has(key):
			out = int(fx[key]) if not found else maxi(out, int(fx[key]))
			found = true
	return out


## The smallest value of `key` over the researched nodes, or `fallback` when none has it.
static func effect_min(state: GameState, faction_id: String, key: String, fallback: int = 0) -> int:
	var out := fallback
	var found := false
	for nid in _done(state, faction_id):
		var fx: Dictionary = node(String(nid)).get("effects", {})
		if fx.has(key):
			out = int(fx[key]) if not found else mini(out, int(fx[key]))
			found = true
	return out


## The researched node that has effect `key` (the first), or "": for a number's breakdown line.
static func effect_node(state: GameState, faction_id: String, key: String) -> String:
	for nid in _done(state, faction_id):
		if node(String(nid)).get("effects", {}).has(key):
			return String(nid)
	return ""


## The mandates whose rule the faction has by research (King's Highways: King's Roads), without holding them.
static func granted_mandates(state: GameState, faction_id: String) -> Array:
	var out := []
	for nid in _done(state, faction_id):
		var mid := LeaderRules.granted(state, faction_id, String(node(String(nid)).get("effects", {}).get("mandate", "")))  # 12-31: never another leader's own
		if not mid.is_empty() and not out.has(mid):
			out.append(mid)
	return out


## The researched node `faction_id` has mandate `mandate_id`'s rule by, where its ruler doesn't hold the mandate; "" otherwise.
static func mandate_node(state: GameState, faction_id: String, mandate_id: String) -> String:
	var f := state.find_faction(faction_id)
	if f == null or mandate_id.is_empty() or f.mandates.has(mandate_id):
		return ""
	for nid in _done(state, faction_id):
		if LeaderRules.granted(state, faction_id, String(node(String(nid)).get("effects", {}).get("mandate", ""))) == mandate_id:
			return String(nid)
	return ""


## Kept power the faction's researched nodes gave its ruler in all (the Great Charter).
static func power_granted(state: GameState, faction_id: String) -> int:
	return effect_sum(state, faction_id, "ruler_power")


## How many recruits a fort of `level` owned by `faction_id` takes a turn: the pace's number (PaceData.recruits), read a level
## up with the Ring of Keeps, plus the nodes that add recruits to every fort, or to keeps and citadels.
static func fort_recruits(state: GameState, faction_id: String, level: int) -> int:
	var base := PaceData.recruits(state.pace, level)
	if level <= 0 or not is_deep(state, faction_id):
		return base
	if has_effect(state, faction_id, "fort_recruits_as_next"):
		base = PaceData.recruits(state.pace, mini(level + 1, FortData.MAX_LEVEL))
	base += effect_sum(state, faction_id, "fort_recruits")
	if level == 1:
		base += effect_sum(state, faction_id, "palisade_recruits")
	if level >= 2:
		base += effect_sum(state, faction_id, "keep_recruits")
	return base


## The price parts of the deep nodes on a recruit of `ut` (RulerRules.price_mods adds them): the commander's price (Captains'
## Commissions, Lords Lieutenant) and the siege engine's (Siege Foundry).
static func price_parts(state: GameState, faction_id: String, ut: UnitType) -> Array:
	var out := []
	if ut == null or not is_deep(state, faction_id):
		return out
	for nid in _done(state, faction_id):
		var fx: Dictionary = node(String(nid)).get("effects", {})
		var value := 0
		if ut.is_commander and fx.has("commander_cost"):
			value = int(fx.commander_cost)
		elif ut.is_commander and fx.has("commander_cost_div"):
			value = -(ut.cost - ut.cost / int(fx.commander_cost_div))
		elif SiegeRules.is_engine(ut) and fx.has("engine_cost"):
			value = int(fx.engine_cost) - ut.cost
		if value != 0:
			out.append({"key": AscensionRules.PART_PREFIX + String(nid), "node": String(nid), "name": String(node(String(nid)).name),
				"value": value, "note": "research: %s" % String(node(String(nid)).name), "codex": String(node(String(nid)).codex), "mandate": ""})
	return out


## The deep nodes' parts on what `province` earns its owner (AscensionRules.income_parts adds them): the King's Peace, n gold
## where no army of another faction (the Free Holds and levies aside) stands in the province or next to it; and tolls
## (fort_income), n gold in a province with a fort.
static func income_parts(state: GameState, province: Province) -> Array:
	var out := []
	if province == null or province.owner.is_empty() or not is_deep(state, province.owner):
		return out
	var fid := province.owner
	var tolls := effect_sum(state, fid, "fort_income")
	if tolls > 0 and province.has_fort:
		out.append(_income_part(effect_node(state, fid, "fort_income"), "tolls", tolls, "tolls: every fort of yours earns %d more gold" % tolls))
	var peace := effect_max(state, fid, "kings_peace")
	if peace > 0:
		var near := {province.id: true}
		for other in province.neighbors:
			near[String(other)] = true
		var quiet := true
		for a in state.armies:
			if a.owner != fid and near.has(a.location) and not IndependentData.is_independent(a.owner) and not DefenseData.is_levy(a.id):
				quiet = false
		if quiet:
			var paid := tapered(state, province, peace, func(_p): return true)
			out.append(_income_part(effect_node(state, fid, "kings_peace"), "the King's Peace", paid,
				"the King's Peace: no enemy army stands here or next door" + ("" if paid == peace else " (half: it pays in full in your first %d provinces)" % int(DeepPathData.TAPER[fid].full))))
	return out


## What a per-province rule worth `n` pays in `province` on a deep tree (DeepPathData.TAPER): `n` in the first provinces the
## owner holds that `counts` (a Callable on a Province) is true for, by id, and half after. `n` itself for a faction with no row.
static func tapered(state: GameState, province: Province, n: int, counts: Callable) -> int:
	var row: Dictionary = DeepPathData.TAPER.get(province.owner, {})
	if row.is_empty() or not is_deep(state, province.owner) or n <= 0:
		return n
	var before := 0
	for p in state.provinces:
		if p.owner == province.owner and p.id < province.id and counts.call(p):
			before += 1
	return n if before < int(row.full) else n / 2


## How many provinces a rule that pays the capital for every province counts, of `owned`, on a deep tree: the first tithe_full
## in full and half of the rest (rounded down). `owned` for a faction with no row.
static func tithe_count(state: GameState, faction_id: String, owned: int) -> int:
	var row: Dictionary = DeepPathData.TAPER.get(faction_id, {})
	if row.is_empty() or not is_deep(state, faction_id):
		return owned
	return mini(owned, int(row.tithe_full)) + maxi(0, owned - int(row.tithe_full)) / 2


static func _income_part(nid: String, name: String, value: int, note: String) -> Dictionary:
	return {"key": AscensionRules.PART_PREFIX + nid, "node": nid, "name": name, "value": value, "note": note,
		"codex": String(node(nid).codex), "mandate": ""}


## Under fog, how far a province `faction_id` owns sees (Beacon Towers), or `fallback`.
static func owned_sight(state: GameState, faction_id: String, fallback: int) -> int:
	return maxi(fallback, effect_max(state, faction_id, "owned_sight")) if is_deep(state, faction_id) else fallback


## Turns after a capture before a fort `faction_id` took takes recruits (March Law), or FortData.CAPTURE_WAIT.
static func capture_wait(state: GameState, faction_id: String) -> int:
	if is_deep(state, faction_id) and has_effect(state, faction_id, "capture_wait"):
		return effect_min(state, faction_id, "capture_wait")
	return FortData.CAPTURE_WAIT


## The lowest fort level at which `faction_id` hires a commander (Captains' Commissions), or 2 (a keep).
static func commander_fort_level(state: GameState, faction_id: String) -> int:
	return effect_min(state, faction_id, "commander_fort_level", 2) if is_deep(state, faction_id) else 2


## What a Fortify order building fort level `to` costs `faction_id` (March Wardens: the palisade), or the level's own price.
static func fortify_cost(state: GameState, faction_id: String, to: int) -> int:
	var base := int(FortData.level(to).cost)
	if to == 1 and is_deep(state, faction_id) and has_effect(state, faction_id, "palisade_cost"):
		return mini(base, effect_min(state, faction_id, "palisade_cost"))
	return base


## Province defense: the level a levy of `faction_id` grows to by itself (Watch Rolls), or DefenseData.NATURAL.
static func levy_natural(state: GameState, faction_id: String) -> int:
	return mini(DefenseData.CAP, maxi(DefenseData.NATURAL, effect_max(state, faction_id, "levy_natural"))) if is_deep(state, faction_id) \
		else DefenseData.NATURAL


## Province defense: the level land `faction_id` captures starts with (March Law), or 0.
static func levy_capture_start(state: GameState, faction_id: String) -> int:
	return mini(DefenseData.CAP, effect_max(state, faction_id, "levy_capture_start")) if is_deep(state, faction_id) else 0


# --- research a turn (the deep economy) -----------------------------------------------------------

## The parts of research a turn for a faction on a deep tree: its capital, its land at half weight, its own source, and its
## ruler holding court. [{"key", "name", "value", "note"}], as AscensionRules.research_rate's parts.
static func research_parts(state: GameState, faction_id: String) -> Array:
	var f := state.find_faction(faction_id)
	var cap := state.find_province(f.capital)
	var cap_name: String = cap.name if cap else "your capital"
	var held := cap != null and cap.owner == faction_id
	var others := 0
	var forts := 0
	var own: Dictionary = DeepPathData.OWN.get(faction_id, {})
	for p in state.provinces:
		if p.owner != faction_id:
			continue
		if p.id != f.capital:
			others += 1
		if own.has("fort_level") and p.fort_level >= int(own.fort_level):
			forts += 1
	var r := DeepPathData.RESEARCH
	var parts := [
		{"key": "capital", "name": "%s (capital)" % cap_name, "value": int(r.capital) if held else 0,
			"note": "%d while you hold your capital" % int(r.capital) if held else "not held: your capital yields research only while you hold it"},
		{"key": "provinces", "name": "%d other %s" % [others, "province" if others == 1 else "provinces"], "value": others / int(r.land_per),
			"note": "1 research for every %d provinces you own besides the capital" % int(r.land_per)},
	]
	if is_tracks(state, faction_id) and not bool(DeepPathData.OATH_TRACK[faction_id].get("own_research", true)):
		own = {}  # 12-23: on two tracks the faction's deeds pay its Oath track, not its research
	if own.has("fort_level"):
		parts.append({"key": String(own.id), "name": "%s (%d)" % [String(own.name), forts], "value": forts * int(own.per), "note": String(own.text)})
	elif own.has("mark_stage"):
		var need := MarkData.stage_index(faction_id, String(own.mark_stage))
		var deep := 0
		for p in state.provinces:
			var mark: Dictionary = Dictionary(state.marks.get(p.id, {})).get("mark", {})
			if p.owner == faction_id and need > 0 and String(mark.get("faction", "")) == faction_id and MarkRules.stage_now(state, p.id) >= need:
				deep += 1
		parts.append({"key": String(own.id), "name": "%s (%d)" % [RulerRules._cap(String(own.name)), deep], "value": deep * int(own.per), "note": String(own.text)})
	var court := 0
	var ruler := RulerRules.ruler_army(state, faction_id)
	if ruler != null and ((held and ruler.location == f.capital) or LeaderRules.open_court(state, faction_id, ruler.location)):  # 12-31: Open Court, any fort
		court = int(r.court)
	var prize := NeutralRules.research_part(state, faction_id)  # the neutrals lane's prize provinces pay on a deep tree too
	if not prize.is_empty():
		parts.append(prize)
	var place := "a fort of yours (Open Court)" if LeaderRules.on(state) and RulerRules.has_mandate(state, faction_id, "open_court") else "your capital"
	parts.append({"key": "court", "name": "Your ruler holds court", "value": court,
		"note": "%d while your ruler ends the turn in %s" % [int(r.court), place] if court > 0
			else "your ruler is not in %s: %d a turn while it is" % [place, int(r.court)]})
	return parts


# --- the Candlewake's harbours and dead -----------------------------------------------------------

## Whether `province_id` shelters `faction_id`'s flames by a deep node (WickRules.harbour adds it): land it captured in the last
## turns (Lamp-Posts), land next to a fort of its own (the Beacon Chain), or any land of its own (the Noon That Never Ended).
static func harbour(state: GameState, faction_id: String, province_id: String) -> bool:
	if not is_deep(state, faction_id):
		return false
	var p := state.find_province(province_id)
	if p == null or p.owner != faction_id:
		return false
	if has_effect(state, faction_id, "own_land_harbour"):
		return true
	var turns := effect_max(state, faction_id, "captured_harbour")
	if turns > 0 and p.owned_since > 0 and state.current_turn + 1 <= p.owned_since + turns:
		return true
	if has_effect(state, faction_id, "fort_ring_harbour"):
		for nid in p.neighbors:
			var q := state.find_province(String(nid))
			if q != null and q.owner == faction_id and q.fort_level > 0:
				return true
	return false


## Whether `army` keeps its flame on an idle turn wherever it stands (Wick-Trimmers: an army led by a commander).
static func army_sheltered(state: GameState, army: Army) -> bool:
	return army != null and army.commander != null and is_deep(state, army.owner) and has_effect(state, army.owner, "commander_harbour")


## How often the dead rise for `faction_id` (MarkRules.risen_rule's "every"), with Lych-Ways: the sooner of the two.
static func risen_every(state: GameState, faction_id: String, every: int) -> int:
	return mini(every, effect_min(state, faction_id, "risen_every", every)) if is_deep(state, faction_id) else every


## The stage number candlebeasts are poured from (MarkRules.pour_reason's `need`), with the Long Procession: the earlier one.
static func pour_stage(state: GameState, faction_id: String, need: int) -> int:
	if not is_deep(state, faction_id):
		return need
	for nid in _done(state, faction_id):
		var stage := String(node(String(nid)).get("effects", {}).get("pour_stage", ""))
		if not stage.is_empty():
			need = mini(need, MarkData.stage_index(faction_id, stage))
	return need


# --- the Oath track (12-23, "Research: Two tracks") -----------------------------------------------

const OATH_STEPS := [DeepPathData.OATH, DeepPathData.BECOMING, DeepPathData.HEIGHT]


## True when `faction_id` pays its Oath, Becoming and Height in its deed currency in this game.
static func is_tracks(state: GameState, faction_id: String) -> bool:
	return is_deep(state, faction_id) and state.oath_track and DeepPathData.OATH_TRACK.has(faction_id)


static func is_oath_step(node_id: String) -> bool:
	return OATH_STEPS.has(step(node_id))


## The deed currency's name for `faction_id` ("Fealty"), or "".
static func renown_name(faction_id: String) -> String:
	return String(DeepPathData.OATH_TRACK.get(faction_id, {}).get("name", ""))


static func renown(state: GameState, faction_id: String) -> int:
	var f := state.find_faction(faction_id)
	return f.renown if f != null and is_tracks(state, faction_id) else 0


## What Oath-track step `node_id` costs `faction_id` in its deed currency.
static func oath_price(faction_id: String, node_id: String, pace: String = PaceData.STANDARD) -> int:
	var rows: Dictionary = DeepPathData.OATH_TRACK.get(faction_id, {}).get("prices", {})
	return int(Dictionary(rows.get(PaceData.resolve(pace), rows.get(PaceData.QUICK, {}))).get(step(node_id), 0))


## True when `node_id` is bought with the deed currency by `faction_id` in this game.
static func paid_by_deeds(state: GameState, faction_id: String, node_id: String) -> bool:
	return is_oath_step(node_id) and is_tracks(state, faction_id)


## True while a rival holds more land than `faction_id` (deeds then count double where the row says so).
static func behind_on_land(state: GameState, faction_id: String) -> bool:
	var mine := 0
	var most := 0
	var counts := {}
	for p in state.provinces:
		if not p.owner.is_empty():
			counts[p.owner] = int(counts.get(p.owner, 0)) + 1
	mine = int(counts.get(faction_id, 0))
	for other in counts:
		if String(other) != faction_id and state.find_faction(String(other)) != null:
			most = maxi(most, int(counts[other]))
	return mine < most


## What `faction_id` earns in its deed currency this turn, from the turn's `events` and the land as it stands (`turn` as
## players count it): {"gain", "parts": [{"name", "value"}], "doubled", "name"} ({} when it earns none or has no Oath track).
static func deeds(state: GameState, faction_id: String, events: Array, turn: int) -> Dictionary:
	if not is_tracks(state, faction_id):
		return {}
	var row: Dictionary = DeepPathData.OATH_TRACK[faction_id]
	var pay: Dictionary = row.deeds
	var f := state.find_faction(faction_id)
	var held := 0
	for p in state.provinces:
		if p.owner == faction_id and p.owned_since > 0 and turn - p.owned_since == int(row.hold_turns):
			held += 1
	var count := {"held": held, "palisade": 0, "keep": 0, "home_win": 0, "rival_win": 0, "hold_win": 0, "took": 0, "tempo": 0, "sack": 0,
		"hot_win": 0, "risen": 0}
	var recent := false  # a province taken in the two turns before this one
	for p in state.provinces:
		if p.owner == faction_id and p.owned_since > 0 and turn - p.owned_since >= 1 and turn - p.owned_since <= 2:
			recent = true
	var flame_cap := WickRules.cap(state, faction_id) if WickRules.has_wick(faction_id) else -1
	for e in events:
		var type := String(e.get("type", ""))
		var fids: Array = e.get("factions", [])
		var n: Dictionary = e.get("numbers", {})
		if type == "fort_built" and not fids.is_empty() and String(fids[0]) == faction_id:
			count["keep" if int(n.get("level", 0)) >= 2 else "palisade"] += 1
		elif (type == "battle" or type == "border_battle") and String(n.get("winner", "")) == faction_id \
				and not e.get("armies", []).any(func(aid): return DefenseData.is_levy(String(aid))):
			if fids.has(IndependentData.FACTION_ID):
				if turn <= int(row.get("hold_win_until", 0)):
					count.hold_win += 1
			else:
				count.rival_win += 1
			if type == "battle" and String(n.get("defender", "")) == faction_id:
				count.home_win += 1
			for aid in e.get("armies", []):
				var army := state.find_army(String(aid))
				if flame_cap > 0 and army != null and army.owner == faction_id and army.flame >= flame_cap:
					count.hot_win += 1
					break
		elif type == "captured" and not fids.is_empty() and String(fids[0]) == faction_id:
			count.took += 1
			if recent:
				count.tempo += 1
			if fids.size() > 1 and int(n.get("fort_level", 0)) > 0 and not IndependentData.is_independent(String(fids[1])):
				count.sack += 1
		elif (type == "risen" or type == "harvest") and not fids.is_empty() and String(fids[0]) == faction_id:
			count.risen = mini(int(row.get("risen_cap", 1)), int(count.risen) + int(n.get("count", 1)))
	var words := {"held": ["province held %d turns" % int(row.hold_turns), "provinces held %d turns" % int(row.hold_turns)],
		"palisade": ["palisade raised", "palisades raised"], "keep": ["keep raised", "keeps raised"],
		"home_win": ["battle won defending", "battles won defending"], "rival_win": ["battle won against a rival", "battles won against rivals"],
		"hold_win": ["Free Hold beaten", "Free Holds beaten"], "took": ["province taken", "provinces taken"],
		"tempo": ["taken hard on the last", "taken hard on the last"], "sack": ["rival's fort taken", "rival's forts taken"],
		"hot_win": ["battle won at the flame's cap", "battles won at the flame's cap"], "risen": ["turn the dead rose", "turns the dead rose"]}
	var parts := []
	for key in count:
		if int(count[key]) > 0 and int(pay.get(key, 0)) > 0:
			parts.append({"name": "%d %s" % [int(count[key]), String(words[key][0 if int(count[key]) == 1 else 1])],
				"value": int(count[key]) * int(pay[key])})
	var doubled := bool(row.get("behind_double", false)) and behind_on_land(state, faction_id) and not parts.is_empty()
	if doubled:
		for part in parts:
			part.value = int(part.value) * 2
	var cap := state.find_province(f.capital)
	if int(row.get("floor_every", 0)) > 0 and turn % int(row.floor_every) == 0 and cap != null and cap.owner == faction_id:
		parts.append({"name": "your capital stands", "value": 1})
	parts.append_array(NeutralRules.deed_parts(state, faction_id))  # 12-23 (Neutrals: Landmarks): a deed site it owns, never doubled
	var gain := 0
	for part in parts:
		gain += int(part.value)
	return {"gain": gain, "parts": parts, "doubled": doubled, "name": String(row.name)} if gain > 0 else {}


## "The Aurel Crown earned 5 Fealty: 2 provinces held 3 turns 4, your capital stands 1." (with "counted double" when behind).
static func deeds_text(state: GameState, faction_id: String, info: Dictionary) -> String:
	var bits := []
	for part in info.parts:
		bits.append("%s %d" % [String(part.name), int(part.value)])
	return "The %s earned %d %s: %s%s." % [state.find_faction(faction_id).faction_name, int(info.gain), String(info.name), ", ".join(bits),
		" (deeds counted double: a rival holds more land)" if bool(info.doubled) else ""]


## The Oath-track step for `faction_id` this turn, in place: when its Oath target is one it may take and its deed currency
## covers the price, the price is paid and the step is taken; the next step of the road becomes the target. Returns {"done"
## (node id or ""), "cost", "applied"}.
static func oath_step(state: GameState, faction_id: String, turn: int) -> Dictionary:
	var out := {"done": "", "cost": 0, "applied": {}}
	if not is_tracks(state, faction_id):
		return out
	var f := state.find_faction(faction_id)
	var target := f.oath_target
	if target.is_empty() or not AscensionRules.check_research(state, faction_id, target).is_empty():
		return out
	var cost := land_price(state, oath_price(faction_id, target, state.pace), 1)
	if mode(faction_id) == "tide":
		if level(state, faction_id) < mark(state, faction_id, target):
			return out
	else:
		if f.renown < cost:
			return out
		f.renown -= cost
	out.applied = AscensionRules.apply_node(state, faction_id, target, turn)
	out.done = target
	out.cost = cost
	f.oath_target = next_oath_step(state, faction_id)
	return out


static func mode(faction_id: String) -> String:
	return String(DeepPathData.OATH_TRACK.get(faction_id, {}).get("mode", ""))


## The deed currency as it stands for `faction_id`: what is banked, and for a tide the Wake as it stands on top.
static func level(state: GameState, faction_id: String) -> int:
	var f := state.find_faction(faction_id)
	if f == null or not is_tracks(state, faction_id):
		return 0
	var out := f.renown
	if mode(faction_id) == "tide":
		var row: Dictionary = DeepPathData.OATH_TRACK[faction_id]
		for p in state.provinces:
			var m: Dictionary = Dictionary(state.marks.get(p.id, {})).get("mark", {})
			if p.owner != faction_id or p.id == f.capital or String(m.get("faction", "")) != faction_id:
				continue
			var stage := MarkRules.stage_now(state, p.id)
			out += int(row.get("deep_wake", 0)) if stage >= 3 else (int(row.get("wake_line", 0)) if stage == 2 else 0)
	return out


## What `node_id` needs of the deed currency: its price, and for a tide its mark (the prices up to it added together).
static func mark(state: GameState, faction_id: String, node_id: String) -> int:
	var pace: String = state.pace if state != null else PaceData.STANDARD
	if mode(faction_id) != "tide":
		return land_price(state, oath_price(faction_id, node_id, pace), 1)
	var total := 0
	for st in OATH_STEPS:
		total += land_price(state, oath_price(faction_id, road_node(faction_id, road_of(node_id), String(st)), pace), 1)
		if String(st) == step(node_id):
			break
	return total


## After the turn's deeds are added: a faction that cannot hoard keeps no more than the price of the step it is saving toward
## (its Oath's, with none chosen).
static func trim_hoard(state: GameState, faction_id: String) -> void:
	if not is_tracks(state, faction_id) or mode(faction_id) != "no_hoard":
		return
	var f := state.find_faction(faction_id)
	var target := f.oath_target
	if target.is_empty():
		target = next_oath_step(state, faction_id)
	if target.is_empty():
		target = road_node(faction_id, String(roads(faction_id)[0].id), DeepPathData.OATH)  # no road yet: an Oath's price
	var most := land_price(state, oath_price(faction_id, target, state.pace), 1)
	f.renown = mini(f.renown, most)


## The next step of the faction's sworn road on the Oath track it has not taken, or "".
static func next_oath_step(state: GameState, faction_id: String) -> String:
	var road_id := sworn_road(state, faction_id)
	if road_id.is_empty():
		return ""
	var done := _done(state, faction_id)
	for st in OATH_STEPS:
		var nid := road_node(faction_id, road_id, String(st))
		if not nid.is_empty() and not done.has(nid):
			return nid
	return ""


## The top bar's line: "Fealty 14 · Living Iron at 14", "Fealty 6 · no Oath chosen", "Fealty 3 · your road is walked".
static func track_line(state: GameState, faction_id: String) -> String:
	if not is_tracks(state, faction_id):
		return ""
	var f := state.find_faction(faction_id)
	var head := "%s %d" % [renown_name(faction_id), level(state, faction_id)]
	if not f.oath_target.is_empty():
		return "%s · %s at %d" % [head, String(node(f.oath_target).name), mark(state, faction_id, f.oath_target)]
	if not sworn_road(state, faction_id).is_empty():
		return "%s · your road is walked" % head
	return "%s · no Oath chosen" % head


## The deed most worth naming to `faction_id` now, from the land as it stands: {"text" ("Hold Ashford 1 more turn"), "gain"}
## (the gain doubled while a rival holds more land, where the row says so). {} without an Oath track.
static func next_deed(state: GameState, faction_id: String) -> Dictionary:
	if not is_tracks(state, faction_id):
		return {}
	var row: Dictionary = DeepPathData.OATH_TRACK[faction_id]
	var pay: Dictionary = row.deeds
	var f := state.find_faction(faction_id)
	var text := ""
	var gain := 0
	var turn := state.current_turn + 1  # the turn being played, as players count it
	if pay.has("held"):
		var best: Province = null
		for p in state.provinces:
			if p.owner == faction_id and p.owned_since > 0 and turn - p.owned_since <= int(row.hold_turns) \
					and (best == null or p.owned_since < best.owned_since):
				best = p
		if best != null:
			var left: int = int(row.hold_turns) - (turn - int(best.owned_since)) + 1  # this turn's end counts
			text = "Hold %s %d more turn%s" % [best.name, left, "" if left == 1 else "s"]
			gain = int(pay.held)
		else:
			text = "Raise a palisade"
			gain = int(pay.get("palisade", 0))
	elif pay.has("rival_win"):
		if turn <= int(row.get("hold_win_until", 0)) / 2:
			text = "Beat a Free Hold"
			gain = int(pay.get("hold_win", 0))
		else:
			text = "Win a battle against a rival"
			gain = int(pay.rival_win)
	elif mode(faction_id) == "tide":
		for p in state.provinces:
			var m: Dictionary = Dictionary(state.marks.get(p.id, {})).get("mark", {})
			if p.owner != faction_id or p.id == f.capital or String(m.get("faction", "")) != faction_id:
				continue
			var stage := MarkRules.stage_now(state, p.id)
			if stage < 2 and gain < int(row.get("wake_line", 0)):
				text = "Bring %s to the Wake-Line" % p.name
				gain = int(row.get("wake_line", 0))
			elif stage == 2:
				text = "Bring %s to Deep Wake" % p.name
				gain = int(row.get("deep_wake", 0)) - int(row.get("wake_line", 0))
		if text.is_empty():
			return {"text": "Win a battle at your flame's cap", "gain": _doubled(state, faction_id, int(pay.get("hot_win", 0)))}
		return {"text": text, "gain": gain}  # the Wake as it stands is never doubled
	return {"text": text, "gain": _doubled(state, faction_id, gain)}


static func _doubled(state: GameState, faction_id: String, gain: int) -> int:
	var row: Dictionary = DeepPathData.OATH_TRACK.get(faction_id, {})
	return gain * 2 if bool(row.get("behind_double", false)) and behind_on_land(state, faction_id) else gain


## The Oath track as the research panel's column shows it: {"name" ("Fealty"), "held", "mode", "steps": [{"node", "step",
## "name", "price", "state" ("done", "chosen", "ready", "open"), "line"}], "deed": next_deed(), "deed_line", "text"}. The steps
## are those of the road sworn, else of the road whose Oath is chosen, else the bare step names. {} without an Oath track.
static func oath_column(state: GameState, faction_id: String) -> Dictionary:
	if not is_tracks(state, faction_id):
		return {}
	var f := state.find_faction(faction_id)
	var coin := renown_name(faction_id)
	var held := level(state, faction_id)
	var tide := mode(faction_id) == "tide"
	var road_id := sworn_road(state, faction_id)
	var named := not road_id.is_empty() or not f.oath_target.is_empty()
	if road_id.is_empty():
		road_id = road_of(f.oath_target) if not f.oath_target.is_empty() else String(tree(faction_id).roads[0].id)
	var done := _done(state, faction_id)
	var steps := []
	for st in OATH_STEPS:
		var nid := road_node(faction_id, road_id, String(st))
		var price := mark(state, faction_id, nid)
		var what := String(node(nid).name) if named else String(DeepPathData.STEP_NAMES.get(String(st), st))
		var state_id := "open"
		var line := "%s · %s%d" % [what, "at " if tide else "", price]
		if done.has(nid):
			state_id = "done"
			line = "%s · done" % what
		elif f.oath_target == nid:
			state_id = "ready" if held >= price else "chosen"
			line = "%s · %d of %d" % [what, mini(held, price), price]
		steps.append({"node": nid if named else "", "step": String(st), "name": what, "price": price, "state": state_id, "line": line})
	var deed := next_deed(state, faction_id)
	return {"name": coin, "held": held, "mode": mode(faction_id), "steps": steps, "deed": deed,
		"deed_line": "%s: +%d %s" % [String(deed.text), int(deed.gain), coin] if int(deed.get("gain", 0)) > 0 else "",
		"text": String(DeepPathData.OATH_TRACK[faction_id].text)}


# --- spoils (the research phase) ------------------------------------------------------------------

## Under fog, how far an army of `faction_id` sees at least (Crows and Runners), or `fallback`.
static func army_sight(state: GameState, faction_id: String, fallback: int) -> int:
	return maxi(fallback, effect_max(state, faction_id, "army_sight")) if is_deep(state, faction_id) else fallback


## The research `faction_id` takes from this turn's `events` by its own source, where that is a source paid by deeds (the
## Clans' Trophies): for every battle it won against a rival's army, per_kill for each enemy unit lost, at most cap a battle;
## and for every rival's fort it captured, fort. Trophy Poles multiplies it. Battles against the Free Holds or a levy pay
## nothing. Returns {"research", "battles", "units", "forts", "name"} ({} when there is nothing).
static func spoils(state: GameState, faction_id: String, events: Array) -> Dictionary:
	var own: Dictionary = DeepPathData.OWN.get(faction_id, {})
	if not is_deep(state, faction_id) or not own.has("per_kill"):
		return {}
	var factor := maxi(1, effect_max(state, faction_id, "trophy_factor"))
	var out := {"research": 0, "battles": 0, "units": 0, "forts": 0, "name": String(own.name)}
	for e in events:
		var type := String(e.get("type", ""))
		var fids: Array = e.get("factions", [])
		var n: Dictionary = e.get("numbers", {})
		if (type == "battle" or type == "border_battle") and String(n.get("winner", "")) == faction_id:
			var rival := false
			for other in fids:
				if String(other) != faction_id and state.find_faction(String(other)) != null and not IndependentData.is_independent(String(other)):
					rival = true
			if e.get("armies", []).any(func(aid): return DefenseData.is_levy(String(aid))):
				rival = false
			var lost := int(n.get("units_lost", 0))
			if rival and lost > 0:
				out.battles += 1
				out.units += lost
				out.research += mini(int(own.cap), lost * int(own.per_kill)) * factor
		elif type == "captured" and not fids.is_empty() and String(fids[0]) == faction_id and fids.size() > 1 \
				and int(n.get("fort_level", 0)) > 0 and not IndependentData.is_independent(String(fids[1])):
			out.forts += 1
			out.research += int(own.fort) * factor
	return out if int(out.research) > 0 else {}


## "Trophies: the Thornmane Clans took 7 research from 2 battles won (9 enemy units lost) and a fort taken."
static func spoils_text(state: GameState, faction_id: String, info: Dictionary) -> String:
	var bits := []
	if int(info.battles) > 0:
		bits.append("%d %s won (%d enemy %s lost)" % [int(info.battles), "battle" if int(info.battles) == 1 else "battles",
			int(info.units), "unit" if int(info.units) == 1 else "units"])
	if int(info.forts) > 0:
		bits.append("%s taken" % ("a fort" if int(info.forts) == 1 else "%d forts" % int(info.forts)))
	return "%s: the %s took %d research from %s." % [String(info.name), state.find_faction(faction_id).faction_name, int(info.research),
		" and ".join(bits)]


# --- mending (the research phase) -----------------------------------------------------------------

## The mending nodes' healing for `faction_id` this turn, applied in place: wounded regular units heal max hp / n in a fort of
## the faction's, max hp / n elsewhere on its land, and with Hospitallers max hp / n wherever an army stands that fought no
## battle this turn (`fought`: {army id: true}); with Lick Wounds max hp / n in an army that won one (`won`); the best share that applies, at least 1 hit point, never above the maximum.
## Cursed fighters heal from nothing (MagicRules.can_heal). Returns {"fighters", "total", "provinces", "armies", "names", "healed"} ({}
## when the faction has no mending node).
static func heal_step(state: GameState, faction_id: String, fought: Dictionary, won: Dictionary = {}) -> Dictionary:
	if not is_deep(state, faction_id):
		return {}
	var fort_div := effect_min(state, faction_id, "heal_fort_div")
	var land_div := effect_min(state, faction_id, "heal_land_div")
	var idle_div := effect_min(state, faction_id, "heal_idle_div")
	var win_div := effect_min(state, faction_id, "heal_win_div")
	var harbour_div := effect_min(state, faction_id, "heal_harbour_div")
	if fort_div <= 0 and land_div <= 0 and idle_div <= 0 and win_div <= 0 and harbour_div <= 0:
		return {}
	var out := {"fighters": 0, "total": 0, "provinces": [], "armies": [], "names": [], "healed": []}
	var sorted: Array = state.armies.duplicate()
	sorted.sort_custom(func(a, b): return a.id < b.id)
	for a in sorted:
		if a.owner != faction_id or DefenseData.is_levy(a.id):
			continue
		var p := state.find_province(a.location)
		if p == null or not MagicRules.can_heal(state, faction_id, p.id):
			continue
		var div := 0
		if p.owner == faction_id:
			div = fort_div if p.has_fort and fort_div > 0 else land_div
		if idle_div > 0 and not fought.has(a.id) and (div <= 0 or idle_div < div):
			div = idle_div
		if win_div > 0 and won.has(a.id) and (div <= 0 or win_div < div):
			div = win_div
		if harbour_div > 0 and WickRules.harbour(state, faction_id, p.id) and (div <= 0 or harbour_div < div):
			div = harbour_div
		if div <= 0:
			continue
		for u in a.units:
			if u.type.is_ruler:
				continue
			var mx := RulerRules.unit_max_hp(state, u)
			if u.current_hp >= mx:
				continue
			var after := mini(mx, u.current_hp + maxi(1, mx / div))
			out.healed.append({"army": a.id, "province": p.id, "unit": u.type.id, "name": u.type.name, "commander": false,
				"before": u.current_hp, "after": after, "max": mx})
			out.total += after - u.current_hp
			out.fighters += 1
			u.current_hp = after
			if not out.provinces.has(p.id):
				out.provinces.append(p.id)
				out.names.append(p.name)
			if not out.armies.has(a.id):
				out.armies.append(a.id)
	return out if int(out.fighters) > 0 else {}


## "Field Surgeons: 5 wounded units of the Aurel Crown healed 9 hit points at Crownkeep and Stonegate."
static func healed_text(state: GameState, faction_id: String, info: Dictionary) -> String:
	var names := []
	for key in ["heal_fort_div", "heal_idle_div", "heal_win_div", "heal_harbour_div"]:
		var nid := effect_node(state, faction_id, key)
		if not nid.is_empty():
			names.append(String(node(nid).name))
	var f := state.find_faction(faction_id)
	return "%s: %d wounded %s of the %s healed %d hit points at %s." % [" and ".join(names), int(info.fighters),
		"unit" if int(info.fighters) == 1 else "units", f.faction_name, int(info.total), _and_list(info.names)]


# --- text -----------------------------------------------------------------------------------------

## What swearing `oath_id` closes, in one sentence for the lock-in preview.
static func closes_text(faction_id: String, oath_id: String) -> String:
	var names := []
	for r in roads(faction_id):
		if String(r.id) != road_of(oath_id):
			names.append(String(r.name))
	return "Swearing it closes the Oath, Becoming and Height of %s for the rest of the game. Their Openings and Works stay open." % _and_list(names)


static func _st(state_name: String, code: String, reason: String) -> Dictionary:
	return {"state": state_name, "code": code, "reason": reason}


static func _a(word: String) -> String:
	return "An" if word.substr(0, 1) in ["A", "E", "I", "O", "U"] else "A"


static func _and_list(items: Array) -> String:
	if items.size() <= 1:
		return String(items[0]) if items.size() == 1 else ""
	return "%s and %s" % [", ".join(items.slice(0, items.size() - 1)), String(items[items.size() - 1])]
