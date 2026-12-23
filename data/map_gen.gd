class_name MapGen
## New lands (design/MILESTONES.md M6 "generated maps"): a map made from a seed, for two or three players. Pure data, no scene: the
## same id always gives the same land, so a game saves only the id (MapRegistry answers every question about a generated map from
## make(id)) and its provinces, as on any map.
##
## Fair by construction, the way the hand-made maps are: one part of the land is made (a half for two players, a third for three)
## and repeated, mirrored across the middle as on the Twin Isle or turned a third and two thirds as on Noonfork. Every seat gets
## the same terrain, income, forts and roads; what changes from seed to seed is their shape.
##
## How a part is made: its capital is placed, then its other provinces, each the best spaced of a few random spots. Two provinces
## can be joined by a road only when nothing stands near the line between them, so the drawn land always touches where the rules
## say it does. Roads are then taken away at random until the land has about as many as the hand-made maps, never leaving a
## province with fewer than two roads. A land is kept only if it is one piece, rival capitals are 5 or 6 moves apart, a capital has
## 2 or 3 roads, and there are at least two ways across; otherwise the dice are thrown again.
##
##   is_id(id)            "wilds2-482913" or "wilds3-482913": seats, then the seed; "wilds2m-", "wilds3l-": a medium or large land
##   id_for(seats, seed, size)  the id (size "" small, as always; "m" medium, 24 provinces; "l" large, 32, or 30 for three: the province textures are 32 wide, Vision.WIDTH)
##   seats_of(id), size_of(id), seed_of(id)
##   make(id)             {"name", "description", "provinces" (MapData.PROVINCES' shape), "positions", "board", "symmetry", "twins"}
##
## CAREFUL: a save holds only the id, so a change to what make() gives for an id moves the provinces of saved games. Give a changed
## generator a new prefix and keep this one (tests/test_map_gen.gd pins one land of each kind).

const PREFIX := "wilds"
const KINDS := [2, 3] ## the seats a land can be made for
const CAPITALS := ["crownkeep", "fangridge", "vigilmere"] ## fixed ids and names: the factions' own seats (FactionData)
const CAPITAL_NAMES := ["Crownkeep", "Fangridge", "Vigilmere"]
const HOMES := ["", "", "candlewake"]

const NEAR := {2: 122.0, 3: 113.0} ## no two provinces stand closer (the plates and banners need the room; Noonfork's closest are 115)
const ROAD_MAX := 200.0 ## the longest road: the land between two provinces further apart may be sea
const CLEAR := 16.0 ## how much further than the road's ends every other province is from the road's middle
const MIN_APART := 5 ## moves between rival capitals (5 on both hand-made maps)
const MAX_APART := 6
const TRIES := 4000

## 12-23: bigger lands. A size is a letter in the id after the seats ("" the small land of always, whose every id still makes the
## land it made). `per`: provinces a part, from-to; `apart`: moves between rival capitals, from-to; `forts`: a part's forts besides
## its capital; `throws`, `pushes`, `reach`: how hard the spots are looked for (a big land is tighter); `spread`: no fort beside another, its twins too; `hollow`: the share of a wheel's radius left empty at its middle; `board` and, for two seats, `axis` (the mirror's x), or for three `scale` (the wheel's radii) and `centre`.
const SIZES := ["", "m", "l"]
const SIZE_NAMES := {"": "small", "m": "medium", "l": "large"}
const SHAPES := {
	"2": {"per": [7, 8], "apart": [5, 6], "forts": 1, "board": Vector2(1000, 600)},
	"2m": {"per": [12, 12], "apart": [6, 8], "forts": 2, "board": Vector2(1200, 720), "throws": 40, "spread": true},
	"2l": {"per": [16, 16], "apart": [7, 10], "forts": 3, "board": Vector2(1340, 820), "throws": 40, "spread": true},
	"3": {"per": [6, 7], "apart": [5, 6], "forts": 1, "board": Vector2(790, 625), "centre": Vector2(395, 380), "scale": Vector2(375, 345)},
	"3m": {"per": [8, 8], "apart": [5, 7], "forts": 1, "board": Vector2(860, 675), "centre": Vector2(430, 412), "scale": Vector2(410, 377), "pushes": 200, "reach": 0.9, "spread": true},
	"3l": {"per": [10, 10], "apart": [6, 8], "forts": 2, "board": Vector2(1070, 858), "centre": Vector2(535, 509), "scale": Vector2(515, 474), "pushes": 200, "reach": 0.9, "spread": true, "hollow": 0.3},
}
const BOARD2 := Vector2(1000, 600)
const AXIS_X := 500.0
## Three seats: the wheel of Noonfork's board.
const BOARD3 := Vector2(790, 625)
const CENTRE := Vector2(395, 380)
const SCALE := Vector2(375, 345)
const AXIS_DEG := -90.0

const INCOME := {"plains": [9, 9], "forest": [6, 7], "hills": [5, 6]}
const FORT_INCOME := 8
const CAPITAL_INCOME := 12

## Every province's name starts with its own word, so no two on a map look alike.
const FIRST := ["Alder", "Amber", "Birch", "Bracken", "Cinder", "Crow", "Dove", "Drum", "Elder", "Ember", "Fallow", "Fern", "Gorse",
	"Harrow", "Heron", "Hazel", "Juniper", "Kestrel", "Linden", "Marl", "Moss", "Nettle", "Otter", "Quill", "Rook", "Rush", "Salt",
	"Sorrel", "Tansy", "Thistle", "Umber", "Wether", "Willow", "Wren", "Yarrow"]
const LAST := {
	"plains": ["mead", "field", "acre", "lea", "croft"],
	"forest": ["wood", "shaw", "holt", "weald", "grove"],
	"hills": ["tor", "fell", "scar", "rigg", "down"],
	"fort": ["gate", "watch", "ward", "hold"],
}
const LAND_FIRST := ["Sundered", "Quiet", "Windward", "Salt", "Broken", "Long", "Hollow", "Far", "Green", "Grey", "Lost", "High"]
const LAND_LAST := ["Reach", "Marches", "Shore", "Vale", "Holm", "Strand", "Fells", "Downs"]

static var _made := {} ## id -> make()'s answer
static var _lock := Mutex.new() ## the 3D land is baked on another thread, which asks too
static var _shape: Dictionary = SHAPES["2"] ## the land being made (under the lock)


static func id_for(seats: int, seed_value: int, size: String = "") -> String:
	return "%s%d%s-%d" % [PREFIX, seats, size, maxi(seed_value, 0)]


static func is_id(id: String) -> bool:
	if not id.begins_with(PREFIX):
		return false
	var parts := id.trim_prefix(PREFIX).split("-")
	if parts.size() != 2 or parts[1].length() > 18:
		return false
	for kind in KINDS:
		for size in SIZES:
			if id == id_for(kind, parts[1].to_int(), size):
				return true
	return false


static func seats_of(id: String) -> int:
	return id.trim_prefix(PREFIX).left(1).to_int()


## "" for a small land, "m" or "l".
static func size_of(id: String) -> String:
	return id.trim_prefix(PREFIX).get_slice("-", 0).substr(1)


## The lands the new game screen offers, in its order: ["2", "2m", "2l", "3", "3m", "3l"] (SHAPES' keys).
static func offered() -> Array:
	var out := []
	for kind in KINDS:
		for size in SIZES:
			out.append("%d%s" % [kind, size])
	return out


## "New land for two" (the small one, as always), "Medium land, two", "Large land, three": short, the picker is as wide as
## its longest entry and the new game screen has no room to spare at 1280 x 720.
static func kind_name(kind: String) -> String:
	var seats := "two" if kind.left(1) == "2" else "three"
	return "New land for %s" % seats if kind.length() == 1 else "%s land, %s" % ["Medium" if kind.substr(1) == "m" else "Large", seats]


## How many provinces a land of `kind` has: "14-16", "24".
static func kind_provinces(kind: String) -> String:
	var seats := kind.left(1).to_int()
	var per: Array = SHAPES[kind].per
	return "%d" % (seats * int(per[0])) if per[0] == per[1] else "%d-%d" % [seats * int(per[0]), seats * int(per[1])]


## "2", "3m": the SHAPES key of a land, and what the new game screen's picker holds for it.
static func kind_of(id: String) -> String:
	return id.trim_prefix(PREFIX).get_slice("-", 0)


static func seed_of(id: String) -> int:
	return id.get_slice("-", 1).to_int()


## The land of `id` ({} when it is no generated map's id). Kept once made: treat it as read-only.
static func make(id: String) -> Dictionary:
	_lock.lock()
	var out: Dictionary = _made.get(id, {})
	if out.is_empty() and is_id(id):
		_shape = SHAPES[kind_of(id)]
		out = _make(seats_of(id), seed_of(id), size_of(id))
		_made[id] = out
	_lock.unlock()
	return out


# --- making a land -----------------------------------------------------------------------------------

static func _make(seats: int, seed_value: int, size: String = "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d%s:%d" % [PREFIX, seats, size, seed_value])
	for attempt in TRIES:
		var per := rng.randi_range(int(_shape.per[0]), int(_shape.per[1]))
		var part := _spots(rng, seats, per)
		if part.is_empty():
			continue
		var at := _repeat(part, seats)
		var links := _roads(rng, at, seats, per)
		if links.is_empty():
			continue
		var kinds := _terrains(rng, links, per)
		if kinds.is_empty():
			continue
		return _write(rng, seats, per, at, links, kinds, attempt + 1)
	push_error("MapGen: no land from seed %d for %d players" % [seed_value, seats])
	return {}


## One part's spots in its own frame, the capital first: board points of the west half (two seats), or round-frame points in units
## off the wheel's centre with the part's axis to the right (three). [] when they don't fit.
static func _spots(rng: RandomNumberGenerator, seats: int, per: int) -> Array:
	if seats == 3:
		return _wheel_spots(rng, per)
	var near: float = NEAR[seats]
	var board: Vector2 = _shape.board
	var axis := board.x * 0.5
	var out := [Vector2(95, rng.randi_range(int(board.y / 3.0), int(board.y * 2.0 / 3.0)))]
	while out.size() < per:
		var best := Vector2.ZERO
		var best_room := near
		for i in int(_shape.get("throws", 10)):
			var p := Vector2(rng.randi_range(80, int(axis - near * 0.5)), rng.randi_range(65, int(board.y) - 65))
			var room := _room(p, out, -1, seats)
			if room > best_room:
				best_room = room
				best = p
		if best == Vector2.ZERO:
			return []
		out.append(best)
	return out


## The wheel is tight: spots thrown at random hardly ever fit, so they are thrown and then pushed apart, a little at a time.
static func _wheel_spots(rng: RandomNumberGenerator, per: int) -> Array:
	var near: float = NEAR[3]
	var out := [Vector2(_unit(), 0)]
	while out.size() < per:
		var p: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(rng.randf_range(-60.0, 60.0))) * _unit() * sqrt(rng.randf_range(maxf(0.04, pow(float(_shape.get("hollow", 0.0)), 2.0)), float(_shape.get("reach", 0.7))))
		if _on_board(p):
			out.append(p)
	for step in int(_shape.get("pushes", 40)):
		var moved := false
		for i in range(1, per):
			var push := Vector2.ZERO
			for j in per:
				for twin in _twins(out[j], 3).slice(1 if j == i else 0):
					var away: Vector2 = out[i] - twin
					var d := away.length()
					if d < near + 6.0:
						push += (away / d if d > 0.01 else Vector2.RIGHT) * (near + 8.0 - d) * 0.5
			if push != Vector2.ZERO:
				moved = true
				if _on_board(out[i] + push):
					out[i] += push
				elif _on_board(out[i] + Vector2(push.y, -push.x) * 0.5): # at the edge: slide along it
					out[i] += Vector2(push.y, -push.x) * 0.5
		if not moved:
			break
	for i in range(1, per):
		if _room(out[i], out, i, 3) < near:
			return []
	return out


## How far `p` is from the nearest of `spots` (but number `skip`), their twins and its own.
static func _room(p: Vector2, spots: Array, skip: int, seats: int) -> float:
	var room := 1.0e9
	for j in spots.size():
		if j != skip:
			for twin in _twins(spots[j], seats):
				room = minf(room, p.distance_to(twin))
	for twin in _twins(p, seats).slice(1):
		room = minf(room, p.distance_to(twin))
	return room


## The wheel's radius in its round frame (Terrain3D measures the territories in the same frame).
static func _unit() -> float:
	var scale: Vector2 = _shape.get("scale", SCALE)
	return sqrt(scale.x * scale.y)


static func _twins(p: Vector2, seats: int) -> Array:
	if seats == 2:
		return [p, Vector2(float(_shape.board.x) - p.x, p.y)]
	return [p, p.rotated(TAU / 3.0), p.rotated(2.0 * TAU / 3.0)]


## Whether a wheel spot and its twins all stand well inside the board.
static func _on_board(p: Vector2) -> bool:
	if p.length() < float(_shape.get("hollow", 0.0)) * _unit():  # 12-23: a large wheel keeps its middle empty (an inland sea), or it is too crowded to read
		return false
	for twin in _twins(p, 3):
		var b := _to_board(twin)
		if b.x < 70.0 or b.x > float(_shape.board.x) - 70.0 or b.y < 35.0 or b.y > float(_shape.board.y) - 65.0:
			return false
	return true


static func _to_board(p: Vector2) -> Vector2:
	return Vector2(_shape.centre) + p.rotated(deg_to_rad(AXIS_DEG)) / _unit() * Vector2(_shape.scale)


## Every province's spot: part 0's, then its twins', so province i of part k is k * per + i.
static func _repeat(part: Array, seats: int) -> Array:
	var out := []
	for k in seats:
		for p in part:
			out.append(_twins(p, seats)[k])
	return out


## The roads, {province: [provinces]} by number, or {} when this lie of the land gives no good map.
static func _roads(rng: RandomNumberGenerator, at: Array, seats: int, per: int) -> Dictionary:
	var n := at.size()
	var groups := {} ## a road and its twins, by the smallest of them
	for i in n:
		for j in range(i + 1, n):
			var d: float = at[i].distance_to(at[j])
			if d > ROAD_MAX:
				continue
			var mid: Vector2 = (at[i] + at[j]) * 0.5
			var clear := true
			for m in n:
				if m != i and m != j and mid.distance_to(at[m]) < d * 0.5 + CLEAR:
					clear = false
					break
			if clear:
				var group := []
				for k in seats:
					var a := (i + k * per) % n
					var b := (j + k * per) % n
					var road := Vector2i(mini(a, b), maxi(a, b))
					if not group.has(road):
						group.append(road)
				group.sort()
				groups[group[0]] = group
	# a road whose twin just misses being clear (a rounding of the last digit) is no road
	var links := {}
	for i in n:
		links[i] = []
	for key in groups:
		for road in groups[key]:
			links[road.x].append(road.y)
			links[road.y].append(road.x)
	if not _good(links, seats, per, 99):
		_why("no roads")
		return {}
	var order := groups.keys()
	for i in range(order.size() - 1, 0, -1): # shuffled by this land's own dice
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	var want := int(round(n * 1.34)) # the Twin Isle has 19 roads for 14 provinces, Noonfork 24 for 18
	for key in order:
		var count := 0
		for i in n:
			count += links[i].size()
		if count / 2 <= want:
			break
		for road in groups[key]:
			links[road.x].erase(road.y)
			links[road.y].erase(road.x)
		if not _good(links, seats, per, int(_shape.apart[1])):
			for road in groups[key]:
				links[road.x].append(road.y)
				links[road.y].append(road.x)
	if links[0].size() > 3 or not _good(links, seats, per, int(_shape.apart[1])) or _apart(links, per) < int(_shape.apart[0]):
		_why("capital roads" if links[0].size() > 3 else ("capitals %d apart" % _apart(links, per)))
		return {}
	for i in n:
		links[i].sort()
	return links


## For tools/balance/land_fairness.gd: why a throw of the dice gave no land, counted (`why_not`; nothing reads it in a game).
static var why_not := {}
static func _why(reason: String) -> void:
	why_not[reason] = int(why_not.get(reason, 0)) + 1


## Moves from province `from` to each one it can reach.
static func _steps(links: Dictionary, from: int) -> Dictionary:
	var out := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var i: int = queue.pop_front()
		for j in links[i]:
			if not out.has(j):
				out[j] = out[i] + 1
				queue.append(j)
	return out


static func _apart(links: Dictionary, per: int) -> int:
	return int(_steps(links, 0).get(per, 99))


## One piece, two roads or more to every province, rival capitals at most `most` moves apart, and at least two roads from this part
## to the next, from different provinces.
static func _good(links: Dictionary, seats: int, per: int, most: int) -> bool:
	for i in per:
		if links[i].size() < 2:
			return false
	if _steps(links, 0).size() < links.size() or _apart(links, per) > most:
		return false
	var gates := 0
	for i in per:
		if links[i].any(func(j): return j >= per):
			gates += 1
	return gates >= 2


## Part 0's terrain by province number ("fort" for its one fort, in the hills), or [] when no province suits the fort. The capital
## is on plains with plains next to it (its first gold), as on both hand-made maps; its fort stands two or three moves out, on the
## way to a rival.
static func _terrains(rng: RandomNumberGenerator, links: Dictionary, per: int) -> Array:
	var mine := _steps(links, 0)
	var theirs := _steps(links, per)
	var out := []
	out.resize(per)
	out[0] = "plains"
	var near: Array = links[0].filter(func(j): return j < per)
	if near.is_empty():
		return []
	out[near[rng.randi_range(0, near.size() - 1)]] = "plains"
	var spots := range(1, per).filter(func(i): return out[i] == null and mine[i] in [2, 3] and mine[i] + theirs[i] <= mine[per] + 1)
	var n := links.size()
	if bool(_shape.get("spread", false)):  # 12-23, the bigger lands: no fort beside its own twin
		spots = spots.filter(func(i): return not range(1, n / per).any(func(k): return links[i].has((i + k * per) % n)))
	if spots.is_empty():
		return []
	out[spots[rng.randi_range(0, spots.size() - 1)]] = "fort"
	for more in int(_shape.forts) - 1:  # 12-23, the bigger lands: each further fort two moves or more from every capital and fort, its own twins too
		var forts := range(n).filter(func(j): return j % per == 0 or out[j % per] == "fort")  # every part's
		var free := range(1, per).filter(func(i): return out[i] == null and forts.all(func(f): return not links[f].has(i)) \
			and not range(1, n / per).any(func(k): return links[i].has((i + k * per) % n)))
		if free.is_empty():
			return []
		out[free[rng.randi_range(0, free.size() - 1)]] = "fort"
	var bag := ["forest", "forest", "hills"]
	for extra in per - 6:
		bag.append(["hills", "forest", "plains"][rng.randi_range(0, 2)])
	for i in per:
		if out[i] == null:
			out[i] = bag.pop_at(rng.randi_range(0, bag.size() - 1))
	return out


static func _write(rng: RandomNumberGenerator, seats: int, per: int, at: Array, links: Dictionary, kinds: Array, tries: int) -> Dictionary:
	var first := FIRST.duplicate()
	var ids := []
	var names := []
	var income := []
	for i in per:
		income.append(CAPITAL_INCOME if i == 0 else (FORT_INCOME if kinds[i] == "fort" else rng.randi_range(INCOME[kinds[i]][0], INCOME[kinds[i]][1])))
	for k in seats:
		for i in per:
			var name: String = CAPITAL_NAMES[k]
			while i > 0 and (name == CAPITAL_NAMES[k] or names.has(name)):  # a big land can draw a name twice: the dice go again
				if first.is_empty():
					first = FIRST.duplicate()
				var last: Array = LAST[kinds[i]]
				name = String(first.pop_at(rng.randi_range(0, first.size() - 1))) + String(last[rng.randi_range(0, last.size() - 1)])
			names.append(name)
			ids.append(name.to_lower())
	var provinces: Array[Dictionary] = []
	var positions := {}
	var twins := {}
	for n in ids.size():
		var i: int = n % per
		var k: int = n / per
		var row := {"id": ids[n], "name": names[n], "terrain": "hills" if kinds[i] == "fort" else kinds[i], "income": income[i],
			"neighbors": links[n].map(func(j): return ids[j]), "is_capital": i == 0, "has_fort": i == 0 or kinds[i] == "fort"}
		if i == 0 and not String(HOMES[k]).is_empty():
			row["home"] = HOMES[k]
		provinces.append(row)
		positions[ids[n]] = at[n] if seats == 2 else _to_board(at[n])
		twins[ids[n]] = {"canon": ids[i], "turn": k if seats == 3 else 0, "flip": seats == 2 and k == 1}
	var land := "The %s %s" % [LAND_FIRST[rng.randi_range(0, LAND_FIRST.size() - 1)], LAND_LAST[rng.randi_range(0, LAND_LAST.size() - 1)]]
	var apart := _apart(links, per)
	var alike := "its west and east halves mirror each other" if seats == 2 else "every third of it alike"
	return {
		"name": land,
		"description": "A new land made from the seed for %s players: %d provinces, %s, rival capitals %d moves apart. The same seed always makes the same land." % [
			"two" if seats == 2 else "three", ids.size(), alike, apart],
		"provinces": provinces, "positions": positions, "twins": twins,
		"board": Vector2(_shape.board),
		"symmetry": {"mode": "mirror", "axis_x": float(_shape.board.x) * 0.5} if seats == 2 else {"mode": "rotate3", "centre": Vector2(_shape.centre),
			"scale": Vector2(_shape.scale), "axis_deg": AXIS_DEG},
		"tries": tries,
	}
