class_name MapLayout
## UI-only screen layout of the map the shown game is on. The rules data has no coordinates, so where each province is drawn comes
## from the map registry (MapRegistry.positions), never from the rules. Coordinates are in a SIZE-sized design space that the map
## view scales to fit its rect. Every call reads the active map (use_map: MapScreen sets it to the game it shows; the default map,
## the Twin Isle, until then), so one game is drawn at a time.
## The Twin Isle is an exact mirror: only its west half is placed by hand, each east province at the mirror image (x -> SIZE.x - x)
## of its west twin. Noonfork turns one third of the map round its middle (MapRegistry.twin_of): the shapes repeat the same way.

## The default map's (the Twin Isle's) design space. Another map has its own: board_size().
const SIZE := Vector2(1000, 600)

## The Twin Isle's (the default map's) west half and mirror twins, kept here under their old names (MapData holds them).
const WEST := MapData.WEST
const MIRROR := MapData.MIRROR

const REGION_RADIUS := 62.0
const CAPITAL_RADIUS := 74.0

## The map the layout draws (MapRegistry id).
static var active := MapRegistry.DEFAULT


## The design space of the map drawn now (MapRegistry.board_size): what the map view scales to fit its rect.
static func board_size() -> Vector2:
	return MapRegistry.board_size(active)


## Draws map `map_id` from now on ("" the default).
static func use_map(map_id: String) -> void:
	active = MapRegistry.resolve(map_id)


## Centre of a province in design space, or Vector2(-1, -1) if the layout does not know it.
static func position_of(province_id: String) -> Vector2:
	return MapRegistry.positions(active).get(province_id, Vector2(-1, -1))


## True for provinces on the east half of a mirrored map (mirror twins), whose markers are drawn mirrored too.
static func is_east(province_id: String) -> bool:
	return bool(MapRegistry.twin_of(active, province_id).flip)


static func has_position(province_id: String) -> bool:
	return position_of(province_id) != Vector2(-1, -1)


## Radius of a province's placeholder region in design space (capitals are drawn larger).
static func radius_of(province: Province) -> float:
	return CAPITAL_RADIUS if province.is_capital else REGION_RADIUS


## Placeholder region outline: a rounded 12-sided shape around `center`, slightly irregular per
## province so it reads as land rather than a token. The wobble repeats with the map's symmetry, so twins match (mirrored on the
## Twin Isle, turned a third, four of the twelve sides, on Noonfork).
static func region_polygon(province_id: String, center: Vector2, radius: float) -> PackedVector2Array:
	var twin := MapRegistry.twin_of(active, province_id)
	var flip: bool = twin.flip
	var turn: int = int(twin.turn)
	var points := PackedVector2Array()
	var sides := 12
	var h := String(twin.canon).hash()
	for i in sides:
		var angle := TAU * float(i) / sides
		var wobble := 0.9 + 0.1 * float((h >> (i * 2)) & 3) / 3.0
		var offset := Vector2(cos(angle), sin(angle)) * radius * wobble
		if flip:
			offset.x = -offset.x
		if turn != 0:
			offset = offset.rotated(TAU * turn / 3.0)
		points.append(center + offset)
	if flip:
		points.reverse()
	return points
