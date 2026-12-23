class_name SkinBox
extends StyleBox
## 12-22 faction looks: one of the interface's flat boxes as a faction draws it. It stands in for a StyleBoxFlat (`flat`, kept and
## followed: a screen that restyles the flat restyles this) and draws, in order: the flat in the look's colours, the look's texture
## over the face, an edge on raised faces, and on panels the look's veil, frame (or the smaller trim) and crest. Its margins and
## smallest size are the flat's, so no layout moves. FactionSkin makes these; screens never do. A screen that needs the flat back
## asks SkinBox.flat_of(box).

var flat: StyleBoxFlat
var faction := ""
var edged := true  # false: no edge ornament on a raised face (a text tag: its letters fill the box, so nothing may run into them)
var ground := "tile"  # the face this box stands on, for a box with no face of its own (its gilt border takes that face's accent)
var role := ""  # "seal": the end-turn seal (always trimmed, with the look's emblem on its corner)
var quiet := false  # a button on a card of its own face: no plaque, only an inked outline (and a faint shade when hovered or pressed)
var kind := ""  # "tile", "raised" or "" (no texture: the flat isn't a neutral face)
var born_ms := -1  # when this box began to melt into place (FactionSkin sets it for a new panel); -1: it has
## What moves, for a melting look. FactionSkin keeps the clock and redraws the few controls concerned; nothing here ticks by itself.
static var clock_ms := 0
static var melt_ms := 650  # how long a new panel takes to melt into place (a picture tool may slow it)
static var live := {}  # a flat's instance id -> {"x": 0 to 1 along its foot, "start": ms}: a drop forming there and falling
var _paint: StyleBoxFlat
var _quiet: StyleBoxFlat
var _shade := 1.0  # the face's brightness against its kind's own (a hover is lighter, a disabled button darker): the texture follows


static func wrap(original: StyleBoxFlat, faction_id: String, with_edge: bool = true, on_ground: String = "tile", as_role: String = "") -> SkinBox:
	var box := SkinBox.new()
	box.flat = original
	box.faction = faction_id
	box.edged = with_edge
	box.ground = on_ground
	box.role = as_role
	box._sync()
	original.changed.connect(box._on_flat_changed)
	return box


## The flat behind any box: a SkinBox's original, a StyleBoxFlat itself, null for anything else.
static func flat_of(box: StyleBox) -> StyleBoxFlat:
	if box is SkinBox:
		return (box as SkinBox).flat
	return box as StyleBoxFlat


## Whether a look has anything to do to this flat: it has a neutral face or a neutral or gilt border.
static func wants(original: StyleBoxFlat) -> bool:
	if original.draw_center and SkinData.is_neutral(original.bg_color):
		return true
	var edge := original.border_width_left + original.border_width_top + original.border_width_right + original.border_width_bottom > 0
	return edge and (SkinData.is_neutral(original.border_color) or SkinData.is_gilt(original.border_color))


func _on_flat_changed() -> void:
	_sync()
	emit_changed()


func _sync() -> void:
	kind = SkinData.kind_of(flat.bg_color) if flat.draw_center and SkinData.is_neutral(flat.bg_color) else ""
	_shade = SkinData.shade(faction, flat.bg_color) if not kind.is_empty() else 1.0
	if not kind.is_empty() and not edged and SkinData.look(faction).has("tag"):
		kind = "tag"  # a text tag, in a look that gives tags a face of their own
	_paint = flat.duplicate() as StyleBoxFlat
	_paint.bg_color = SkinData.paint(faction, flat.bg_color)
	if kind == "tag":
		var g: Color = SkinData.face(faction, "tag").ground
		_paint.bg_color = Color(g.r, g.g, g.b, flat.bg_color.a)
	_paint.border_color = SkinData.paint_edge(faction, flat.border_color, kind if not kind.is_empty() else ground)
	_quiet = _paint.duplicate() as StyleBoxFlat
	_quiet.border_color = SkinData.ink(faction, kind, _paint.border_color) if not kind.is_empty() else _paint.border_color
	_quiet.shadow_size = 0
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_content_margin(side, flat.get_margin(side))


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if quiet and not kind.is_empty():
		_quiet.bg_color = Color(0, 0, 0, clampf(absf(_shade - 1.0) * 0.5, 0.0, 0.2))
		_quiet.draw(to_canvas_item, rect)
		return
	_paint.draw(to_canvas_item, rect)
	if kind.is_empty():
		return
	var s := SkinData.ART_SCALE
	var tex := SkinData.texture(faction, kind)
	if tex != null:
		# Inside the border and clear of the rounded corners (0.3 of the radius keeps a square inside the arc).
		var radius := maxi(maxi(flat.corner_radius_top_left, flat.corner_radius_top_right), maxi(flat.corner_radius_bottom_left, flat.corner_radius_bottom_right))
		var inset := maxf(float(maxi(flat.border_width_left, flat.border_width_top)), ceilf(radius * 0.3))
		var inner := rect.grow(-inset)
		if inner.size.x > 1.0 and inner.size.y > 1.0:
			RenderingServer.canvas_item_add_set_transform(to_canvas_item, Transform2D(0.0, Vector2(s, s), 0.0, inner.position))
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(Vector2.ZERO, inner.size / s), tex.get_rid(), true, Color(_shade, _shade, _shade, flat.bg_color.a))
			RenderingServer.canvas_item_add_set_transform(to_canvas_item, Transform2D.IDENTITY)
	var solid := flat.bg_color.a > 0.9
	if bool(SkinData.look(faction).get("melt", false)):
		_draw_melting(to_canvas_item, rect, solid)
		return
	if role == "seal":
		_trim(to_canvas_item, rect)
		var emblem := SkinData.texture(faction, "seal")
		if emblem != null:  # it stands on the seal's top left corner, outside the words
			var size := emblem.get_size() * s
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(rect.position - size * Vector2(0.62, 0.5), size), emblem.get_rid())
		return
	if kind == "tag":
		return
	if kind == "raised":
		var edge := SkinData.texture(faction, "edge") if edged else null
		if edge != null and rect.size.x >= SkinData.EDGE_MIN.x and rect.size.y >= SkinData.EDGE_MIN.y:
			_nine(to_canvas_item, rect, edge, SkinData.EDGE_MARGIN, flat.bg_color.a)
			_hang(to_canvas_item, rect, "drip", 8.0, flat.bg_color.a)
		return
	if not solid:
		return
	if rect.size.x < SkinData.FRAME_MIN.x or rect.size.y < SkinData.FRAME_MIN.y:
		if rect.size.x >= SkinData.TRIM_MIN.x and rect.size.y >= SkinData.TRIM_MIN.y:
			_trim(to_canvas_item, rect)
		return
	var veil := SkinData.texture(faction, "veil")
	if veil != null:  # a darkening only: the middle of the panel is lit, its edges fall away
		_nine(to_canvas_item, rect, veil, SkinData.VEIL_MARGIN, 1.0, true, RenderingServer.NINE_PATCH_STRETCH)
	var glow := SkinData.texture(faction, "glow")
	if glow != null and rect.size.x >= SkinData.GLOW_MIN.x and rect.size.y >= SkinData.GLOW_MIN.y:
		_nine(to_canvas_item, rect, glow, SkinData.GLOW_MARGIN, 1.0, true, RenderingServer.NINE_PATCH_STRETCH)
	var frame := SkinData.texture(faction, "frame")
	if frame != null:
		_nine(to_canvas_item, rect, frame, SkinData.FRAME_MARGIN, 1.0)
	_hang(to_canvas_item, rect, "cap", SkinData.FRAME_MARGIN * s * 0.6, 1.0)
	var crest := SkinData.texture(faction, "crest")
	if crest != null and rect.size.x >= SkinData.CREST_MIN.x and rect.size.y >= SkinData.CREST_MIN.y:
		var size := crest.get_size() * s
		# It hangs on the middle of the top edge, under whatever the panel holds: a little above the panel, the rest inside its margin.
		var at := Vector2(rect.position.x + (rect.size.x - size.x) * 0.5, rect.position.y - size.y * SkinData.CREST_OVERHANG)
		RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(at, size), crest.get_rid())


## A melting look's box: no straight frame. A big panel gets its veil, glow and crest as any look's, then (as every button and
## card does) a rim of wax. The end-turn seal stands in the biggest pool, with its emblem.
func _draw_melting(item: RID, rect: Rect2, solid: bool) -> void:
	var s := SkinData.ART_SCALE
	if kind == "tag" or quiet:
		return
	var big := role == "seal" or (kind == "tile" and solid and rect.size.x >= SkinData.TRIM_MIN.x and rect.size.y >= SkinData.TRIM_MIN.y)
	var small := kind == "raised" and edged and rect.size.x >= SkinData.EDGE_MIN.x and rect.size.y >= SkinData.EDGE_MIN.y
	if not big and not small:
		return
	if big and role != "seal" and rect.size.x >= SkinData.FRAME_MIN.x and rect.size.y >= SkinData.FRAME_MIN.y:
		var veil := SkinData.texture(faction, "veil")
		if veil != null:
			_nine(item, rect, veil, SkinData.VEIL_MARGIN, 1.0, true, RenderingServer.NINE_PATCH_STRETCH)
		var glow := SkinData.texture(faction, "glow")
		if glow != null and rect.size.x >= SkinData.GLOW_MIN.x and rect.size.y >= SkinData.GLOW_MIN.y:
			_nine(item, rect, glow, SkinData.GLOW_MARGIN, 1.0, true, RenderingServer.NINE_PATCH_STRETCH)
	_wax(item, rect, big)
	if role == "seal":
		var emblem := SkinData.texture(faction, "seal")
		if emblem != null:
			var size := emblem.get_size() * s
			RenderingServer.canvas_item_add_texture_rect(item, Rect2(rect.position - size * Vector2(0.62, 0.5), size), emblem.get_rid())
	elif big:
		var crest := SkinData.texture(faction, "crest")
		if crest != null and rect.size.x >= SkinData.CREST_MIN.x and rect.size.y >= SkinData.CREST_MIN.y:
			var size := crest.get_size() * s
			RenderingServer.canvas_item_add_texture_rect(item, Rect2(Vector2(rect.position.x + (rect.size.x - size.x) * 0.5, rect.position.y - size.y * 0.55), size), crest.get_rid())
	# Where something is chosen (the game's gilt border), a wick is lit on it: a small warm flame on its top edge.
	if SkinData.is_gilt(flat.border_color):
		var flame := SkinData.texture(faction, "knot")
		if flame != null:
			var size := flame.get_size() * s * (1.0 if big else 0.8)
			var flick := 1.0 + 0.08 * sin(float(clock_ms) * 0.012 + float(flat.get_instance_id() % 97))
			size.y *= flick
			RenderingServer.canvas_item_add_texture_rect(item, Rect2(Vector2(rect.position.x + rect.size.x * 0.5 - size.x * 0.5, rect.position.y - size.y + 3.0), size), flame.get_rid(), false, Color(1.0, 0.78, 0.42))


## The wax itself: lumps along every edge (small on top, fat at the foot), runs of different lengths under the foot, one corner
## slumped on a panel. Each box melts its own way (seeded by its flat), the same way every time it is drawn. Everything is outside
## the rect or within 2 px of its edge. Drawn twice: a dark keyline, then the wax.
func _wax(item: RID, rect: Rect2, big: bool) -> void:
	var l := SkinData.look(faction)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(flat.get_instance_id()) ^ (int(rect.size.x) * 7919 + int(rect.size.y) * 104729)
	var k := 1.5 if big else 1.0
	var soft := 1.3 if _shade < 0.95 or _shade > 1.05 else 1.0  # a pressed or hovered box gives a little more
	var grown := 1.0 if born_ms < 0 else clampf(float(clock_ms - born_ms) / float(melt_ms), 0.0, 1.0)
	var blobs: Array = []  # [centre, radius]
	var runs: Array = []  # [x, half width, length]
	var x := rect.position.x + 5.0
	while x < rect.end.x - 5.0:  # the top: thin, uneven
		var r := rng.randf_range(1.2, 2.6) * k
		blobs.append([Vector2(x, rect.position.y - r + 1.6), r])
		x += r * rng.randf_range(1.1, 2.4)
	var y := rect.position.y + 6.0
	while y < rect.end.y - 4.0:  # the sides: thicker toward the foot
		var down := (y - rect.position.y) / maxf(rect.size.y, 1.0)
		var rl := rng.randf_range(1.3, 2.4) * k * (0.8 + 0.7 * down)
		var rr := rng.randf_range(1.3, 2.4) * k * (0.8 + 0.7 * down)
		blobs.append([Vector2(rect.position.x - rl + 1.8, y), rl])
		blobs.append([Vector2(rect.end.x + rr - 1.8, y), rr])
		y += maxf(rl, rr) * rng.randf_range(1.2, 2.6)
	x = rect.position.x + 3.0
	while x < rect.end.x - 3.0:  # the foot: fat, sagging
		var r := rng.randf_range(2.2, 4.2) * k * soft * (0.45 + 0.55 * grown)
		blobs.append([Vector2(x, rect.end.y + r - 2.0), r])
		x += r * rng.randf_range(0.9, 1.5)
	# under the lumps, one unbroken coat along every edge (thin on top, thick at the foot): wax, not a string of beads
	var bands: Array = [Rect2(rect.position.x - 1.5 * k, rect.position.y - 1.6 * k, rect.size.x + 3.0 * k, 1.6 * k + 1.5),
		Rect2(rect.position.x - 1.6 * k, rect.position.y, 1.6 * k + 1.5, rect.size.y), Rect2(rect.end.x - 1.5, rect.position.y, 1.6 * k + 1.5, rect.size.y),
		Rect2(rect.position.x - 1.6 * k, rect.end.y - 2.0, rect.size.x + 3.2 * k, 2.0 + 2.4 * k * soft)]
	var gap := 44.0 if big else 30.0
	x = rect.position.x + rng.randf_range(8.0, gap)
	while x < rect.end.x - 8.0:  # the runs under the foot, no two alike
		var half := rng.randf_range(1.4, 2.4) * k
		runs.append([x, half, rng.randf_range(0.15, 1.0) * (30.0 if big else 8.0) * soft * grown])
		x += rng.randf_range(gap * 0.5, gap * 1.6)
	if big:  # one corner has slumped: a pool at the foot on the right
		for i in 4:
			var r := rng.randf_range(5.0, 9.5)
			blobs.append([Vector2(rect.end.x - rng.randf_range(-4.0, 26.0), rect.end.y + r - 1.0 + rng.randf_range(0.0, 5.0) * grown), r])
	var drop: Dictionary = live.get(flat.get_instance_id(), {})
	for pass_no in 2:
		var col: Color = l.wax_line if pass_no == 0 else l.wax
		col.a = flat.bg_color.a
		var fat := 1.6 if pass_no == 0 else 0.0
		for band in bands:
			RenderingServer.canvas_item_add_rect(item, (band as Rect2).grow(fat), col)
		for b in blobs:
			RenderingServer.canvas_item_add_circle(item, b[0], b[1] + fat, col)
		for r in runs:
			RenderingServer.canvas_item_add_rect(item, Rect2(r[0] - r[1] - fat, rect.end.y - 1.0, (r[1] + fat) * 2.0, r[2]), col)
			RenderingServer.canvas_item_add_circle(item, Vector2(r[0], rect.end.y - 1.0 + r[2]), r[1] * 1.3 + fat, col)
		if not drop.is_empty():  # a drop forms on the foot, hangs, lets go and falls
			var t := clampf(float(clock_ms - int(drop.start)) / 1500.0, 0.0, 1.0)
			var at := rect.position.x + 10.0 + (rect.size.x - 20.0) * float(drop.x)
			var hang := minf(t / 0.55, 1.0)
			RenderingServer.canvas_item_add_rect(item, Rect2(at - 2.0 - fat, rect.end.y - 1.0, 4.0 + fat * 2.0, 10.0 * hang), col)
			var fall := maxf(t - 0.55, 0.0) / 0.45
			var c := Color(col.r, col.g, col.b, col.a * (1.0 - fall * fall))
			RenderingServer.canvas_item_add_circle(item, Vector2(at, rect.end.y - 1.0 + 10.0 * hang + 70.0 * fall * fall), 2.0 + 2.2 * hang + fat, c)


## A strip of the look hung under the box's bottom edge, outside it, repeated between `inset` from each side (tallow).
func _hang(item: RID, rect: Rect2, key: String, inset: float, alpha: float) -> void:
	var strip := SkinData.texture(faction, key)
	if strip == null or rect.size.x < inset * 2.0 + 24.0:
		return
	var s := SkinData.ART_SCALE
	RenderingServer.canvas_item_add_set_transform(item, Transform2D(0.0, Vector2(s, s), 0.0, Vector2(rect.position.x + inset, rect.end.y - 2.0)))
	RenderingServer.canvas_item_add_texture_rect(item, Rect2(0, 0, (rect.size.x - inset * 2.0) / s, strip.get_height()), strip.get_rid(), true, Color(1, 1, 1, alpha))
	RenderingServer.canvas_item_add_set_transform(item, Transform2D.IDENTITY)


func _trim(item: RID, rect: Rect2) -> void:
	var trim := SkinData.texture(faction, "trim")
	if trim != null:
		_nine(item, rect, trim, SkinData.TRIM_MARGIN, 1.0)


func _nine(item: RID, rect: Rect2, tex: Texture2D, margin: int, alpha: float, center: bool = false, mode: int = RenderingServer.NINE_PATCH_TILE_FIT) -> void:
	var s := SkinData.ART_SCALE
	var m := Vector2(margin, margin)
	RenderingServer.canvas_item_add_set_transform(item, Transform2D(0.0, Vector2(s, s), 0.0, rect.position))
	RenderingServer.canvas_item_add_nine_patch(item, Rect2(Vector2.ZERO, rect.size / s), Rect2(Vector2.ZERO, tex.get_size()),
		tex.get_rid(), m, m, mode, mode, center, Color(1, 1, 1, alpha))
	RenderingServer.canvas_item_add_set_transform(item, Transform2D.IDENTITY)


func _get_draw_rect(rect: Rect2) -> Rect2:
	var out: Rect2 = flat.get_draw_rect(rect) if flat != null else rect
	if role == "seal":
		return out.grow(48.0)
	out = out.grow_side(SIDE_BOTTOM, 20.0)  # what a look may hang under the box
	if bool(SkinData.look(faction).get("melt", false)):
		out = out.grow(14.0).grow_side(SIDE_BOTTOM, 90.0)  # wax past every edge, and a drop's fall
	var crest := SkinData.texture(faction, "crest")
	if kind == "tile" and crest != null:
		out = out.grow_side(SIDE_TOP, crest.get_size().y * SkinData.ART_SCALE * SkinData.CREST_OVERHANG)
	return out
