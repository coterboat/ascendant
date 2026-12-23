class_name NeutralData
## The kinds of neutral holder and the prize provinces (12-22, docs/cloud-run-1222-neutrals.md; the owner: "more varied neutral
## defenders ... neutral threats over really good provinces [that] take a really long time to get enough armies to be able to defeat").
## Data only, no rules and no scene: NeutralRules reads it.
##
## Lore (design/lore/writers-room/R3-synthesis.md §5, §7): the Free Holds are places that settled their own small things and owe
## defence to their neighbours, not to crowns; the Wildkin are beastfolk who refused the Thornmane god (badger, elk, hare); a
## Noonmark is where the making stopped mid-stroke, each pays research, and "most sit under a rich hold". So every kind here is a
## Free Hold of some sort (GameState's one neutral faction, IndependentData), and the prizes are Noonmarks.
##
## A game's SET (GameState.neutrals, chosen when the game is made, saved only when set):
##   ""          the game as it ships: every neutral province a Free Hold by its terrain and income (IndependentData), no prizes
##   "varied"    the kinds below, placed by plan()'s rule from the map's own shape
##   "shuffled"  the same kinds, placed by the game's seed (still alike for every seat: a kind goes to a province and its twins)
## A map whose rows name a "hold" or a "prize" (data/maps/highnoon.gd) keeps them in every set.
##
## A KIND is a roster and one trait: what its garrison does between your attacks. A beaten garrison is gone, whatever its kind,
## and none ever moves, recruits or takes land.
##   hold       Free Hold      keeps its wounds (today's rule)                                   tier 1-2
##   toll       Toll Company   Toll: each province next to it pays its owner TOLL_GOLD less       tier 1-2
##   den        Wildkin Den    Lick wounds: its living fighters are whole again each turn         tier 2
##   town       Hearth Town    Hearth League: one fallen fighter returns each turn                tier 3
##   noonwatch  Noonwatch      Stand again: whole again each turn, the fallen too                 tier 4
## TIER (1-4) is how big a force it takes, shown on the map before you commit; the forecast gives the real odds.
##
## A PRIZE is a province's own bonus for whoever owns it (Province.prize): gold and research a turn. Research counts only in a
## game with paths.

const CLASSIC := ""
const VARIED := "varied"
const SHUFFLED := "shuffled"
const LANDMARKS := "landmarks"  # 12-23: the kinds placed as "varied", held by guardian hosts (HostData), with landmarks (LandmarkData)
const SETS := [CLASSIC, VARIED, SHUFFLED, LANDMARKS]
const SET_NAMES := {CLASSIC: "Free Holds", VARIED: "Varied", SHUFFLED: "Shuffled", LANDMARKS: "Landmarks"}
const SET_LINES := {
	CLASSIC: "Every neutral province is held by a small Free Hold, as always.",
	VARIED: "Neutral holders come in five kinds and four strengths, and a Noonmark, a province worth far more, lies between the players under a guard that takes a built-up army.",
	SHUFFLED: "As Varied, but which province holds what is dealt from the game's seed (the same for every player's side of the map).",
	LANDMARKS: "As Varied, and more: named landmarks that pay whoever owns their province, some on the map under a guardian host, some found by fighting or holding the land; each host a set piece dealt a little differently each game.",
}

const HOLD := "hold"
const TOLL := "toll"
const DEN := "den"
const TOWN := "town"
const NOONWATCH := "noonwatch"

## A Noonwatch the rule places stands deeper the nearer it is to a capital (12-23: on generated lands a guard three moves out fell
## by turn 8 in 7 games of 60): GUARD_NEAR more fighters for each move nearer than GUARD_FAR. A map that names its own prizes
## keeps their own size.
const GUARD_FAR := 4
const GUARD_NEAR := 2
const TOLL_GOLD := 2  # what a Toll Company takes from each province next to it, each turn
const LEAGUE_RETURNS := 1  # fallen fighters a Hearth Town gets back each turn

## The fighters the new kinds add to the Free Holds' own (IndependentData.UNIT_TYPES). Stats follow FactionData's breakpoint rules
## (odd attack; defence, counting Shield Wall, at 4, 5, 8, 9, 12, 13). "look": the Free Holds figure and portrait it wears until
## it has art of its own (Art, Models).
const UNIT_TYPES: Array[Dictionary] = [
	{"id": "tollmen", "name": "Tollmen", "hp": 9, "attack": 13, "defense": 5, "morale": 7, "trait": "Skirmish", "look": "hill_slingers"},
	{"id": "elkhorns", "name": "Elkhorns", "hp": 20, "attack": 13, "defense": 5, "morale": 11, "trait": "Charge", "look": "wildkin"},
	{"id": "town_watch", "name": "Town Watch", "hp": 12, "attack": 9, "defense": 10, "morale": 11, "trait": "Shield Wall", "look": "free_spears"},
	{"id": "noonwardens", "name": "Noonwardens", "hp": 16, "attack": 13, "defense": 11, "morale": 13, "trait": "Shield Wall", "look": "free_spears"},
]

## Each kind: its name, its roster in order (a garrison of n takes the first n), how many stand there ("size"; "rich_size" from
## income RICH_FROM), whether a Hold Captain leads it, its tier ("rich_tier" likewise), its trait's id and name, the trait in a
## few words for the province card ("short") and in a sentence for the hovers ("line").
const RICH_FROM := 7
const KINDS := {
	HOLD: {"name": "Free Hold", "trait": "", "trait_name": "", "short": "keeps its wounds", "line": "Keeps its wounds: it never heals."},
	TOLL: {"name": "Toll Company", "units": ["tollmen", "hill_slingers", "tollmen", "tollmen"], "size": 3, "rich_size": 4,
		"captain": false, "tier": 1, "rich_tier": 2, "trait": "toll", "trait_name": "Toll", "short": "its neighbours pay their owners 2 gold less",
		"line": "Toll: while it stands, each province next to it pays its owner 2 gold less."},
	DEN: {"name": "Wildkin Den", "units": ["wildkin", "elkhorns", "wildkin", "elkhorns", "wildkin", "hill_slingers"], "size": 5, "rich_size": 6,
		"captain": false, "tier": 2, "rich_tier": 2, "trait": "lick", "trait_name": "Lick wounds", "short": "its living heal each turn",
		"line": "Lick wounds: its living fighters are whole again at each turn's end. The fallen stay fallen."},
	TOWN: {"name": "Hearth Town", "units": ["town_watch", "free_spears", "hill_slingers", "town_watch", "free_spears", "hill_slingers", "town_watch"],
		"size": 7, "rich_size": 7, "captain": true, "tier": 3, "rich_tier": 3, "trait": "league", "trait_name": "Hearth League", "short": "one fallen returns each turn",
		"line": "Hearth League: its neighbours send help. One fallen fighter returns at each turn's end."},
	NOONWATCH: {"name": "Noonwatch", "units": ["noonwardens", "noonwardens", "hill_slingers", "noonwardens", "town_watch", "hill_slingers",
			"noonwardens", "elkhorns", "hill_slingers", "noonwardens", "town_watch", "elkhorns", "noonwardens", "hill_slingers",
			"noonwardens", "elkhorns", "town_watch", "noonwardens", "hill_slingers", "noonwardens"],
		"size": 13, "rich_size": 13, "captain": true, "tier": 4, "rich_tier": 4, "trait": "stand_again", "trait_name": "Stand again", "short": "whole again each turn, the fallen too",
		"line": "Stand again: under a Noonmark the making is not spent. At each turn's end its wounded are whole and its fallen stand again."},
}
const TIER_WORDS := {1: "a small force", 2: "a real army", 3: "a strong army", 4: "a built-up host"}
const TIER_MAX := 4

## The prizes: {"name", "gold", "research" (a turn, for the owner), "guard" (how many fighters its Noonwatch has), "names" (what
## the Noonmarks of this sort on one map are called, in map order), "line"}.
const NOONMARK := "noonmark"
const HIGH_NOON := "high_noon"
const PRIZES := {
	NOONMARK: {"name": "Noonmark", "gold": 4, "research": 2, "guard": 13,
		"names": ["the Sun-Nail", "the Pouring", "the Upward Stair", "the Bridge of Two Dawns", "the Blank", "the Long Shadow"],
		"line": "A Noonmark: its owner earns 4 more gold and 2 more research each turn."},
	HIGH_NOON: {"name": "High Noonmark", "gold": 8, "research": 4, "guard": 18,
		"names": ["the Halfway Mountain"],
		"line": "A High Noonmark: its owner earns 8 more gold and 4 more research each turn."},
}


static func is_set(id: String) -> bool:
	return SETS.has(id)


static func kind(id: String) -> Dictionary:
	return KINDS.get(id, {})


static func prize(id: String) -> Dictionary:
	return PRIZES.get(id, {})


## The unit type ids of the garrison of a province of this kind, terrain and income, in order. `guard`: a prize's own size.
static func garrison_units(kind_id: String, terrain: String, income: int, guard: int = 0) -> Array:
	var row := kind(kind_id)
	if not row.has("units"):
		return IndependentData.garrison_units(terrain, income)
	var n: int = guard if guard > 0 else int(row.rich_size if income >= RICH_FROM else row.size)
	return Array(row.units).slice(0, mini(n, row.units.size()))


static func has_captain(kind_id: String, income: int) -> bool:
	var row := kind(kind_id)
	return bool(row.captain) if row.has("captain") else IndependentData.has_captain(income)


## 1 to 4: how big a force a garrison of this kind takes.
static func tier(kind_id: String, income: int) -> int:
	var row := kind(kind_id)
	if not row.has("tier"):
		return 1 if IndependentData.garrison_size(income) <= IndependentData.BASE_SIZE else 2
	return int(row.rich_tier if income >= RICH_FROM else row.tier)


## What a garrison of this kind is called in a province of this terrain: "Wildkin Den"; a Free Hold keeps its land's name.
static func garrison_name(kind_id: String, terrain: String) -> String:
	var row := kind(kind_id)
	return String(row.name) if row.has("units") else IndependentData.garrison_kind(terrain)


## The Free Holds figure a neutral fighter wears ("free_spears" for "town_watch"), or its own id.
static func look(unit_type_id: String) -> String:
	for u in UNIT_TYPES:
		if String(u.id) == unit_type_id:
			return String(u.look)
	return HostData.look(unit_type_id)


# --- placement ----------------------------------------------------------------------------------------

## Where the kinds and the prizes go on a map: {province id: {"hold": kind id, "prize": prize id or ""}} for every province that
## is no capital. `rows` are the map's (MapRegistry.provinces), `set_id` the game's set, `seed_value` the game's seed (only
## "shuffled" reads it). A map whose rows name a "hold" or a "prize" is its own plan. CLASSIC on any other map plans nothing ({}).
##
## The rule ("varied"), by a province and its twins together (MapRegistry.twin_of), so every seat's side is alike:
##   the Noonmark   the provinces most evenly far from the two nearest capitals; among those the furthest from any capital, then
##                  the ones with the most roads (a crossroads), then map order. Held by a Noonwatch.
##   Hearth Towns   every other fort.
##   a Toll Company the poorest province next to a capital, when a capital has another neutral neighbour left for a first step.
##   a Wildkin Den  the richest forest two moves or more from every capital.
##   Free Holds     everything else.
## On a land made from a seed (12-23) the Noonmark stands in each seat's own part instead: see _own_part.
## "shuffled" deals the Noonmark among the provinces that tie for most contested, the Toll Company among a capital's neighbours
## and the Den among the forests, by the seed.
static func plan(map_id: String, rows: Array, set_id: String, seed_value: int = 0) -> Dictionary:
	var out := {}
	var own := false
	for p in rows:
		if p.has("hold") or p.has("prize"):
			own = true
	if own:
		for p in rows:
			if not p.is_capital:
				out[String(p.id)] = {"hold": String(p.get("hold", HOLD)), "prize": String(p.get("prize", ""))}
		return out
	if set_id == CLASSIC or not is_set(set_id):
		return out
	var by_id := {}
	var capitals := []
	for p in rows:
		by_id[String(p.id)] = p
		if p.is_capital:
			capitals.append(String(p.id))
	var far := {}  # capital id -> {province id: moves}
	for c in capitals:
		far[c] = _steps(by_id, c)
	# the classes: a province and its twins, under the first of them in map order
	var classes := {}
	var order := []
	for p in rows:
		if p.is_capital:
			continue
		var canon := String(MapRegistry.twin_of(map_id, String(p.id)).canon)
		if not by_id.has(canon) or by_id[canon].is_capital:
			canon = String(p.id)
		if not classes.has(canon):
			classes[canon] = []
			order.append(canon)
		classes[canon].append(String(p.id))
	var info := {}
	for c in order:
		var ds := []
		for cap in capitals:
			ds.append(int(far[cap].get(c, 99)))
		ds.sort()
		var row: Dictionary = by_id[c]
		info[c] = {"d1": ds[0], "even": (ds[1] - ds[0]) if ds.size() > 1 else 0, "roads": row.neighbors.size(), "fort": bool(row.has_fort),
			"terrain": String(row.terrain), "income": int(row.income)}
	var rng: RandomNumberGenerator = null
	if set_id == SHUFFLED:
		rng = RandomNumberGenerator.new()
		rng.seed = hash("neutrals:%s:%d" % [MapRegistry.resolve(map_id), seed_value])
	var kind_of := {}
	# the Noonmark
	var best := order.filter(func(c): return info[c].d1 >= 2)
	var inner: Array = _own_part(order, info, classes, by_id) if MapGen.is_id(map_id) else []
	if not inner.is_empty():  # 12-23, a land made from a seed: each seat's Noonmark in its own part, not side by side at the seam
		kind_of[inner[rng.randi_range(0, inner.size() - 1)] if rng != null else inner[0]] = NOONWATCH
	elif not best.is_empty():
		var even: int = best.map(func(c): return int(info[c].even)).min()
		best = best.filter(func(c): return int(info[c].even) == even)
		var pick: String
		if rng != null:
			pick = best[rng.randi_range(0, best.size() - 1)]
		else:
			best.sort_custom(func(a, b):
				if info[a].d1 != info[b].d1:
					return info[a].d1 > info[b].d1
				if info[a].roads != info[b].roads:
					return info[a].roads > info[b].roads
				return order.find(a) < order.find(b))
			pick = best[0]
		kind_of[pick] = NOONWATCH
	for c in order:
		if not kind_of.has(c) and info[c].fort:
			kind_of[c] = TOWN
	var near := order.filter(func(c): return not kind_of.has(c) and info[c].d1 == 1)
	if near.size() >= 2:
		near.sort_custom(func(a, b):
			if info[a].income != info[b].income:
				return info[a].income < info[b].income
			return order.find(a) < order.find(b))
		kind_of[near[rng.randi_range(0, near.size() - 1)] if rng != null else near[0]] = TOLL
	var woods := order.filter(func(c): return not kind_of.has(c) and info[c].terrain == "forest" and info[c].d1 >= 2)
	if not woods.is_empty():
		woods.sort_custom(func(a, b):
			if info[a].income != info[b].income:
				return info[a].income > info[b].income
			return order.find(a) < order.find(b))
		kind_of[woods[rng.randi_range(0, woods.size() - 1)] if rng != null else woods[0]] = DEN
	for c in order:
		var k := String(kind_of.get(c, HOLD))
		for pid in classes[c]:
			out[pid] = {"hold": k, "prize": NOONMARK if k == NOONWATCH else ""}
			if k == NOONWATCH:
				out[pid]["guard"] = int(PRIZES[NOONMARK].guard) + GUARD_NEAR * maxi(0, GUARD_FAR - int(info[c].d1))
	return out


## 12-23: on a land made from a seed, the classes a Noonmark may stand on, best first: nearer its own capital than any other,
## no twin of it next to it or sharing a neighbour with it (so two seats' Noonmarks are never side by side), three moves from its
## capital as Noonfork's are (else four, else two), no fort; among those the one deepest in its own part, then the most roads.
## [] when the land has no such province (the rule of every map then picks).
static func _own_part(order: Array, info: Dictionary, classes: Dictionary, by_id: Dictionary) -> Array:
	var apart := func(c: String) -> bool:
		for a in classes[c]:
			for b in classes[c]:
				if a != b and (by_id[a].neighbors.has(b) or by_id[a].neighbors.any(func(n): return by_id[b].neighbors.has(n))):
					return false
		return true
	var mine := order.filter(func(c): return int(info[c].even) >= 1 and not bool(info[c].fort) and apart.call(c))
	for d in [3, 4, 2]:
		var at := mine.filter(func(c): return int(info[c].d1) == d)
		if not at.is_empty():
			at.sort_custom(func(a, b):
				if info[a].even != info[b].even:
					return info[a].even > info[b].even
				if info[a].roads != info[b].roads:
					return info[a].roads > info[b].roads
				return order.find(a) < order.find(b))
			return at
	return []


## Moves from `from` to every province it reaches, over the rows' roads.
static func _steps(by_id: Dictionary, from: String) -> Dictionary:
	var out := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for n in by_id[at].neighbors:
			if not out.has(String(n)):
				out[String(n)] = int(out[at]) + 1
				queue.append(String(n))
	return out
