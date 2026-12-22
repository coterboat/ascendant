class_name MapPreview
extends Control
## A small drawing of a map for the new game screen: its land by terrain, its roads, its forts and who sits at which capital, so a new
## land (MapGen) can be looked over, and another seed tried, before the game starts. Reads MapRegistry only.
##
##   show_map(map_id, players)   players: faction ids in seat order (the capitals wear their seats' colours; a free one is grey)

const GRID := 5.0 ## design units a pixel of the land's picture stands for
const LAND_R := 100.0 ## how far the land goes round a province's centre (Terrain3D.LAND_R, less its wandering coast)

const SEA := 70.0 ## sea drawn round the board, so no coast is cut off

static var _pictures := {} ## map id -> Texture2D, the last few

var map_id := ""
var _seat_of := {} ## capital's province id -> seat index


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func show_map(id: String, players: Array) -> void:
	map_id = MapRegistry.resolve(id)
	_seat_of = {}
	var caps := FactionData.capitals_for(players.filter(func(f): return not String(f).is_empty()), map_id)
	for fid in caps:
		_seat_of[caps[fid]] = players.find(fid)
	queue_redraw()


## The land as a picture: each spot in the nearest province's terrain colour, ink along the borders no road crosses.
static func picture(id: String) -> Texture2D:
	if _pictures.has(id):
		return _pictures[id]
	var board := MapRegistry.board_size(id)
	var rows := MapRegistry.provinces(id)
	var at := MapRegistry.positions(id)
	var spots := PackedVector2Array()
	var colors := []
	var near := []
	for p in rows:
		spots.append(at[p.id])
		colors.append(UiPalette.TERRAIN[p.terrain])
		near.append(Array(p.neighbors))
	var w := int((board.x + 2.0 * SEA) / GRID)
	var h := int((board.y + 2.0 * SEA) / GRID)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var q := Vector2(x + 0.5, y + 0.5) * GRID - Vector2(SEA, SEA)
			var d1 := 1.0e9
			var d2 := 1.0e9
			var a := 0
			var b := 0
			for i in spots.size():
				var d := q.distance_squared_to(spots[i])
				if d < d1:
					d2 = d1
					b = a
					d1 = d
					a = i
				elif d < d2:
					d2 = d
					b = i
			if d1 > LAND_R * LAND_R:
				continue
			var c: Color = colors[a]
			var edge := (sqrt(d2) - sqrt(d1)) * 0.5
			if edge < GRID:
				c = c.lerp(UiPalette.MAP_INK, 0.25 if near[a].has(rows[b].id) else 0.8)
			img.set_pixel(x, y, c)
	if _pictures.size() > 8:
		_pictures.clear()
	var out := ImageTexture.create_from_image(img)
	_pictures[id] = out
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiPalette.SEA)
	if not map_id.is_empty() and MapRegistry.has(map_id):
		var board := MapRegistry.board_size(map_id) + Vector2(SEA, SEA) * 2.0
		var k := minf(size.x / board.x, size.y / board.y)
		var off := (size - board * k) * 0.5
		draw_texture_rect(picture(map_id), Rect2(off, board * k), false)
		off += Vector2(SEA, SEA) * k
		var at := MapRegistry.positions(map_id)
		var rows := MapRegistry.provinces(map_id)
		for p in rows:
			for n in p.neighbors:
				if String(p.id) < String(n):
					draw_line(off + at[p.id] * k, off + at[n] * k, UiPalette.TEXT_PRIMARY, 1.5, true)
		for p in rows:
			var c: Vector2 = off + at[p.id] * k
			if p.is_capital:
				var seat := int(_seat_of.get(p.id, -1))
				draw_circle(c, 8.0, UiPalette.KEYLINE_INK, true, -1.0, true)
				draw_circle(c, 6.5, UiPalette.seat_color(seat) if seat >= 0 else UiPalette.NEUTRAL, true, -1.0, true)
			elif p.has_fort:
				draw_rect(Rect2(c - Vector2(4.5, 4.5), Vector2(9, 9)), UiPalette.KEYLINE_INK)
				draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), UiPalette.TEXT_PRIMARY)
			else:
				draw_circle(c, 2.5, UiPalette.TEXT_PRIMARY, true, -1.0, true)
	draw_rect(Rect2(Vector2.ZERO, size), UiPalette.PANEL_BORDER, false, 1.0)
