class_name SkinBox
extends StyleBox
## 12-22 faction looks: one of the interface's flat boxes as a faction draws it. It stands in for a StyleBoxFlat (`flat`, kept and
## followed: a screen that restyles the flat restyles this) and draws, in order: the flat in the look's colours, the look's texture
## over the face, and on big panels the look's frame and crest. Its margins and smallest size are the flat's, so no layout moves.
## FactionSkin makes these; screens never do. A screen that needs the flat back asks SkinBox.flat_of(box).

var flat: StyleBoxFlat
var faction := ""
var _paint: StyleBoxFlat
var _face := ""  # "tile", "raised" or "" (no texture: the flat isn't a neutral face)
var _frame := false
var edged := true  # false: no edge ornament on a raised face (a text tag: its letters fill the box, so nothing may run into them)
var _shade := 1.0  # the face's brightness against its kind's own (a hover is lighter, a disabled button darker): the texture follows


static func wrap(original: StyleBoxFlat, faction_id: String, with_edge: bool = true) -> SkinBox:
	var box := SkinBox.new()
	box.flat = original
	box.faction = faction_id
	box.edged = with_edge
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
	var edged := original.border_width_left + original.border_width_top + original.border_width_right + original.border_width_bottom > 0
	return edged and (SkinData.is_neutral(original.border_color) or SkinData.is_gilt(original.border_color))


func _on_flat_changed() -> void:
	_sync()
	emit_changed()


func _sync() -> void:
	_paint = flat.duplicate() as StyleBoxFlat
	_paint.bg_color = SkinData.paint(faction, flat.bg_color)
	_paint.border_color = SkinData.paint(faction, flat.border_color, true)
	_face = ""
	_frame = false
	if flat.draw_center and SkinData.is_neutral(flat.bg_color):
		_face = "tile" if flat.bg_color.v < 0.2 else "raised"
		_frame = _face == "tile" and flat.bg_color.a > 0.9
		_shade = flat.bg_color.v / (UiPalette.PANEL_BG.v if _face == "tile" else UiPalette.PANEL_RAISED.v)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_content_margin(side, flat.get_margin(side))


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	_paint.draw(to_canvas_item, rect)
	if _face.is_empty():
		return
	var tex := SkinData.texture(faction, _face)
	if tex != null:
		# Inside the border and clear of the rounded corners (0.3 of the radius keeps a square inside the arc).
		var radius := maxi(maxi(flat.corner_radius_top_left, flat.corner_radius_top_right), maxi(flat.corner_radius_bottom_left, flat.corner_radius_bottom_right))
		var inset := maxf(float(maxi(flat.border_width_left, flat.border_width_top)), ceilf(radius * 0.3))
		var inner := rect.grow(-inset)
		if inner.size.x > 1.0 and inner.size.y > 1.0:
			var s := SkinData.ART_SCALE
			RenderingServer.canvas_item_add_set_transform(to_canvas_item, Transform2D(0.0, Vector2(s, s), 0.0, inner.position))
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(Vector2.ZERO, inner.size / s), tex.get_rid(), true, Color(_shade, _shade, _shade, flat.bg_color.a))
			RenderingServer.canvas_item_add_set_transform(to_canvas_item, Transform2D.IDENTITY)
	var s2 := SkinData.ART_SCALE
	if _face == "raised":
		var edge := SkinData.texture(faction, "edge") if edged else null
		if edge != null and rect.size.x >= SkinData.EDGE_MIN.x and rect.size.y >= SkinData.EDGE_MIN.y:
			_nine(to_canvas_item, rect, edge, SkinData.EDGE_MARGIN, flat.bg_color.a)
		return
	if not _frame or rect.size.x < SkinData.FRAME_MIN.x or rect.size.y < SkinData.FRAME_MIN.y:
		return
	var veil := SkinData.texture(faction, "veil")
	if veil != null:  # a darkening only: the middle of the panel is lit, its edges fall away
		_nine(to_canvas_item, rect, veil, SkinData.VEIL_MARGIN, 1.0, true, RenderingServer.NINE_PATCH_STRETCH)
	var frame := SkinData.texture(faction, "frame")
	if frame != null:
		_nine(to_canvas_item, rect, frame, SkinData.FRAME_MARGIN, 1.0)
	var crest := SkinData.texture(faction, "crest")
	if crest != null and rect.size.x >= SkinData.CREST_MIN.x and rect.size.y >= SkinData.CREST_MIN.y:
		var size := crest.get_size() * s2
		# It hangs on the middle of the top edge, under whatever the panel holds: a little above the panel, the rest inside its margin.
		var at := Vector2(rect.position.x + (rect.size.x - size.x) * 0.5, rect.position.y - size.y * SkinData.CREST_OVERHANG)
		RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(at, size), crest.get_rid())


func _nine(item: RID, rect: Rect2, tex: Texture2D, margin: int, alpha: float, center: bool = false, mode: int = RenderingServer.NINE_PATCH_TILE_FIT) -> void:
	var s := SkinData.ART_SCALE
	var m := Vector2(margin, margin)
	RenderingServer.canvas_item_add_set_transform(item, Transform2D(0.0, Vector2(s, s), 0.0, rect.position))
	RenderingServer.canvas_item_add_nine_patch(item, Rect2(Vector2.ZERO, rect.size / s), Rect2(Vector2.ZERO, tex.get_size()),
		tex.get_rid(), m, m, mode, mode, center, Color(1, 1, 1, alpha))
	RenderingServer.canvas_item_add_set_transform(item, Transform2D.IDENTITY)


func _get_draw_rect(rect: Rect2) -> Rect2:
	var out: Rect2 = flat.get_draw_rect(rect) if flat != null else rect
	var crest := SkinData.texture(faction, "crest")
	if _frame and crest != null:
		out = out.grow_side(SIDE_TOP, crest.get_size().y * SkinData.ART_SCALE * SkinData.CREST_OVERHANG)
	return out
