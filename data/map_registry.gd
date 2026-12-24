class_name MapRegistry
## The maps a game can be played on, and what each one is: its provinces (the rules' data), where they are drawn (the layout),
## its symmetry (how the 3D land and the 2D regions repeat its fairness), its name and a line about it for the new game screen.
## The Twin Isle (data/map.gd, MapData) is the default: a game on it saves no map key (GameState.to_dict), so every game, record
## and save from before the registry is byte for byte what it was. Any other map is saved by id ("map": "noonfork") and loaded
## by it, and the screens draw whichever map the shown game is on (MapLayout.use_map, Board3D.use_map).
##
##   ids()                       every map, in the picker's order (the default first)
##   has(id), resolve(id)        whether a map exists; "" means the default
##   display_name, description   for the new game screen
##   provinces(id)               the map's rows (MapData.PROVINCES' shape), in its order
##   capital_ids(id)             its capitals in map order: how many factions it seats (seats(id)); FactionData.capitals_for
##                               seats the factions on them (a row's own `capital`, then the capital whose "home" is that faction)
##   home_capital(id, faction)   the capital a map made for that faction gives it first ("" when none)
##   board_size(id)              the design space the map is drawn on: 1000 x 600 on the Twin Isle, Noonfork's own (BOARD) square-ish one
##   positions(id)               {province id: Vector2} in that design space (ui/map_layout.gd, world3d/terrain3d.gd)
##   symmetry(id)                {"mode": "mirror", "axis_x"} | {"mode": "rotate3", "centre", "scale", "axis_deg"} | {"mode": "none"}
##   twin_of(id, province)       {"canon": the province it repeats, "turn": thirds turned, "flip": mirrored}: drawn shapes repeat too
##   land_noise(id)               the seed of the drawn land's noise (its coast and heights)
##   forts(id)                   the names of the provinces with a fort or a capital, in map order (the Codex's forts list)
## New lands: MapGen makes maps from a seed. Their ids ("wilds2-482913") are not in ids(), and every call here answers for them too.
## Data only: no scene, no rules. Rules read a game's own provinces (GameState.provinces, saved whole), never this, except to seat
## a new game and to name a place a report mentions that a view no longer holds.

const DEFAULT := "isle"
const Noonfork := preload("res://data/maps/noonfork.gd")
const Highnoon := preload("res://data/maps/highnoon.gd")
const Longmarch := preload("res://data/maps/longmarch.gd")
const Broadmead := preload("res://data/maps/broadmead.gd")
## The maps, in the picker's order. Longmarch and Broadmead are fixed test maps of other shapes (12-23).
const ORDER := ["isle", "noonfork", "highnoon", "longmarch", "broadmead"]
## The wheels: maps of three alike thirds, each a script with NAME, DESCRIPTION, PROVINCES, THIRDS, SHAPE, BOARD, CENTRE, SCALE and
## AXIS_DEG (data/maps/noonfork.gd says what each is), and optionally HUB (a province in the middle) and EXTENT (land_extent).
## The guided first games' map (12-23, data/first_game.gd): a map like any other to every call here, but in no picker (not in ids()).
const FirstMarch := preload("res://data/maps/first_march.gd")
const WHEELS := {"noonfork": Noonfork, "highnoon": Highnoon, "longmarch": Longmarch, "broadmead": Broadmead}

static var _positions := {} ## map id -> {province id: Vector2}, filled on first use
static var _lock := Mutex.new() ## the 3D land is baked on another thread, which asks for positions too (12-23: a probe crashed here once)


static func ids() -> Array:
	return ORDER.duplicate()


## `map_id`, or the default for "".
static func resolve(map_id: String) -> String:
	return DEFAULT if map_id.is_empty() else map_id


static func has(map_id: String) -> bool:
	return ORDER.has(resolve(map_id)) or map_id == FirstMarch.ID or MapGen.is_id(map_id)


static func display_name(map_id: String) -> String:
	match resolve(map_id):
		"isle":
			return MapData.NAME
		FirstMarch.ID:
			return FirstMarch.NAME
	if WHEELS.has(resolve(map_id)):
		return WHEELS[resolve(map_id)].NAME
	return String(MapGen.make(map_id).get("name", map_id))


static func description(map_id: String) -> String:
	match resolve(map_id):
		"isle":
			return MapData.DESCRIPTION
		FirstMarch.ID:
			return FirstMarch.DESCRIPTION
	if WHEELS.has(resolve(map_id)):
		return WHEELS[resolve(map_id)].DESCRIPTION
	return String(MapGen.make(map_id).get("description", ""))


## The map's province rows, in its order ([] for a map that doesn't exist).
static func provinces(map_id: String) -> Array:
	match resolve(map_id):
		"isle":
			return MapData.PROVINCES
		FirstMarch.ID:
			return FirstMarch.PROVINCES
	if WHEELS.has(resolve(map_id)):
		return WHEELS[resolve(map_id)].PROVINCES
	return MapGen.make(map_id).get("provinces", [])


## The row of `province_id` on the map, or {}.
static func row(map_id: String, province_id: String) -> Dictionary:
	for p in provinces(map_id):
		if String(p.id) == province_id:
			return p
	return {}


## A province's name on the map ("" when the map has no such province).
static func province_name(map_id: String, province_id: String) -> String:
	return String(row(map_id, province_id).get("name", ""))


static func capital_ids(map_id: String) -> Array:
	var out := []
	for p in provinces(map_id):
		if p.is_capital:
			out.append(String(p.id))
	return out


## How many factions the map seats: one per capital.
static func seats(map_id: String) -> int:
	return capital_ids(map_id).size()


## The capital whose row names `faction_id` as its "home" ("" when none does).
static func home_capital(map_id: String, faction_id: String) -> String:
	for p in provinces(map_id):
		if p.is_capital and String(p.get("home", "")) == faction_id:
			return String(p.id)
	return ""


static func forts(map_id: String) -> Array:
	var out := []
	for p in provinces(map_id):
		if p.is_capital or p.has_fort:
			out.append(String(p.name))
	return out


static func symmetry(map_id: String) -> Dictionary:
	match resolve(map_id):
		"isle":
			return {"mode": "mirror", "axis_x": 500.0}
		FirstMarch.ID:
			return {"mode": "none"}
	if WHEELS.has(resolve(map_id)):
		var wheel = WHEELS[resolve(map_id)]
		return {"mode": "rotate3", "centre": wheel.CENTRE, "scale": wheel.SCALE, "axis_deg": wheel.AXIS_DEG}
	return MapGen.make(map_id).get("symmetry", {"mode": "none"})


## The design space the map is drawn on, in units (the screens fit it to their framing area; the land is baked on a rect that holds
## every map's board). The default map keeps 1000 x 600, so its drawing is what it was.
static func board_size(map_id: String) -> Vector2:
	if WHEELS.has(resolve(map_id)):
		return WHEELS[resolve(map_id)].BOARD
	if map_id == FirstMarch.ID:
		return FirstMarch.BOARD
	return MapGen.make(map_id).get("board", Vector2(1000, 600))


## The rectangle of land baked for the map, from Terrain3D.ORIGIN (world3d/terrain3d.gd): 1200 x 800 as always, unless a bigger map
## names its own (a wheel's EXTENT).
static func land_extent(map_id: String) -> Vector2:
	var wheel = WHEELS.get(resolve(map_id))
	if wheel != null and "EXTENT" in wheel:
		return wheel.EXTENT
	var board: Vector2 = MapGen.make(map_id).get("board", Vector2.ZERO)  # 12-23: a medium or large new land needs more room than the board of always
	return Vector2(maxf(1200.0, board.x + 220.0), maxf(800.0, board.y + 200.0))


## {province id: centre} in the design space.
static func positions(map_id: String) -> Dictionary:
	var id := resolve(map_id)
	if MapGen.is_id(id):
		return MapGen.make(id).get("positions", {})
	_lock.lock()
	if _positions.has(id):
		var known: Dictionary = _positions[id]
		_lock.unlock()
		return known
	var out := {}
	match id:
		"isle":
			for w in MapData.WEST:
				var at: Vector2 = MapData.WEST[w]
				out[w] = at
				out[MapData.MIRROR[w]] = Vector2(1000.0 - at.x, at.y)
		FirstMarch.ID:
			out = FirstMarch.POSITIONS.duplicate()
	if WHEELS.has(id):
		var wheel = WHEELS[id]
		for k in wheel.THIRDS.size():
			var third: Dictionary = wheel.THIRDS[k]
			for kind in third:
				out[String(third[kind])] = wheel_point(wheel.SHAPE[kind], k, id)
		if "HUB" in wheel:
			out[String(wheel.HUB)] = wheel.CENTRE
	_positions[id] = out
	_lock.unlock()
	return out


## A wheel's point at `polar` (Vector2(radius, degrees off the axis)) in third `k`, in design units (Noonfork's by default).
static func wheel_point(polar: Vector2, k: int, map_id: String = "noonfork") -> Vector2:
	var wheel = WHEELS[map_id]
	var a := deg_to_rad(wheel.AXIS_DEG + 120.0 * k + polar.y)
	return wheel.CENTRE + wheel.SCALE * polar.x * Vector2(cos(a), sin(a))


## The province `province_id` repeats under the map's symmetry, and how: {"canon", "turn" (0-2 thirds), "flip" (mirrored)}.
## A province no symmetry repeats is its own canon.
static func twin_of(map_id: String, province_id: String) -> Dictionary:
	match resolve(map_id):
		"isle":
			for w in MapData.MIRROR:
				if MapData.MIRROR[w] == province_id:
					return {"canon": String(w), "turn": 0, "flip": true}
	if WHEELS.has(resolve(map_id)):
		var wheel = WHEELS[resolve(map_id)]
		for k in wheel.THIRDS.size():
			var third: Dictionary = wheel.THIRDS[k]
			for kind in third:
				if String(third[kind]) == province_id:
					return {"canon": String(wheel.THIRDS[0][kind]), "turn": k, "flip": false}
	return MapGen.make(map_id).get("twins", {}).get(province_id, {"canon": province_id, "turn": 0, "flip": false})


## The seed of the drawn land's noise (its coast, borders and heights): 7 on the hand-made maps, as always; a new land's own.
static func land_noise(map_id: String) -> int:
	return 7 if not MapGen.is_id(map_id) else 1000 + MapGen.seed_of(map_id) % 100000
