class_name SkinLine
extends StyleBox
## 12-22 faction looks: a divider as a faction draws it. It stands in for the theme's StyleBoxLine (`line`): the same line in the
## look's border colour, fading out to both ends, with the look's knot in the middle of any divider long enough to carry one. The
## line's thickness is still the divider's height, so no layout moves; the knot overhangs a few pixels into the gap around it.

const KNOT_MIN_WIDTH := 120.0

var line: StyleBoxLine
var faction := ""


static func wrap(original: StyleBoxLine, faction_id: String) -> SkinLine:
	var out := SkinLine.new()
	out.line = original
	out.faction = faction_id
	return out


func _get_minimum_size() -> Vector2:
	return line.get_minimum_size()


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var col := SkinData.paint(faction, line.color, true)
	var t := float(line.thickness)
	var y := rect.position.y + (rect.size.y - t) * 0.5
	var knot := SkinData.texture(faction, "knot")
	var with_knot := knot != null and not line.vertical and rect.size.x >= KNOT_MIN_WIDTH
	var gap := knot.get_size().x * SkinData.ART_SCALE * 0.5 + 4.0 if with_knot else 0.0
	if line.vertical:
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position.x + (rect.size.x - t) * 0.5, rect.position.y, t, rect.size.y), col)
		return
	var mid := rect.position.x + rect.size.x * 0.5
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position.x, y, rect.size.x * 0.5 - gap, t), col)
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(mid + gap, y, rect.size.x * 0.5 - gap, t), col)
	if with_knot:
		var size := knot.get_size() * SkinData.ART_SCALE
		RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(Vector2(mid - size.x * 0.5, y + t * 0.5 - size.y * 0.5), size), knot.get_rid())
