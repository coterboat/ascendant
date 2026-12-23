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
	var crest := SkinData.texture(faction, "crest")
	if kind == "tile" and crest != null:
		out = out.grow_side(SIDE_TOP, crest.get_size().y * SkinData.ART_SCALE * SkinData.CREST_OVERHANG)
	return out
