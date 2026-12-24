class_name GuidePointer
extends Control
## 12-23: the guide's pointer: a gilt ring round the thing to press, and a small tag beside it that says what to do in a few words
## ("Press March"). It takes no mouse: every click goes through it to the thing itself. GuideHud says where (point_at, each frame) and
## when to go (clear). With reduced motion on (the battle screen's setting) the ring keeps still.

const PAD := 6.0
const TAG_GAP := 12.0

var tag: PanelContainer
var words: Label
var target := Rect2()
var round_ring := false
var panel_edge := 0.0  # the right edge of the panel the tag stands clear of: the line starts there, so it strikes through no button
var still := false
var _t := 0.0


func _init() -> void:
	name = "GuidePointer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	tag = PanelContainer.new()
	tag.name = "Tag"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = UiPalette.GILT
	box.set_corner_radius_all(6)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 4
	tag.add_theme_stylebox_override("panel", box)
	add_child(tag)
	words = Label.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_font_size_override("font_size", 17)
	words.add_theme_color_override("font_color", UiPalette.KEYLINE_INK)
	tag.add_child(words)


## Rings `rect` (this layer's pixels) with `text` by it; `is_round` for a place on the map; `clear_of`: a panel whose words the tag must
## not hide: it stands to the panel's right then, tied to the ring by a line. No `text`: the ring alone.
func point_at(rect: Rect2, text: String, is_round: bool = false, clear_of: Rect2 = Rect2(), avoid: Array = []) -> void:
	target = rect.grow(PAD)
	round_ring = is_round
	panel_edge = clear_of.end.x
	if words.text != text:
		words.text = text
	tag.size = tag.get_combined_minimum_size()
	tag.position = tag_spot(target, tag.size, size, clear_of, avoid).round()
	tag.visible = not text.is_empty()
	visible = true
	queue_redraw()


func clear() -> void:
	visible = false


## Where the tag stands: above the ring, else below it, else to its right or left, always whole on the screen, and off the things it
## should not hide (`avoid`: the other armies' plates) where one of the four is.
static func tag_spot(ring: Rect2, tag_size: Vector2, screen: Vector2, clear_of: Rect2 = Rect2(), avoid: Array = []) -> Vector2:
	var right := maxf(clear_of.end.x, ring.end.x) + TAG_GAP
	if clear_of.size.x > 0.0 and right + tag_size.x <= screen.x - 4.0:
		return Vector2(right, clampf(ring.get_center().y - tag_size.y * 0.5, 4.0, screen.y - tag_size.y - 4.0))
	var x := clampf(ring.get_center().x - tag_size.x * 0.5, 4.0, maxf(4.0, screen.x - tag_size.x - 4.0))
	var y := clampf(ring.get_center().y - tag_size.y * 0.5, 4.0, maxf(4.0, screen.y - tag_size.y - 4.0))
	var spots := [Vector2(x, ring.position.y - TAG_GAP - tag_size.y), Vector2(x, ring.end.y + TAG_GAP), Vector2(ring.end.x + TAG_GAP, y),
		Vector2(ring.position.x - TAG_GAP - tag_size.x, y)].filter(func(at): return Rect2(Vector2.ZERO, screen).encloses(Rect2(at, tag_size)))
	for at in spots:
		if not avoid.any(func(o): return (o as Rect2).intersects(Rect2(at, tag_size))):
			return at
	return spots[0] if not spots.is_empty() else Vector2(x, y)


func _process(delta: float) -> void:
	if visible and not still:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var beat := 0.0 if still else (sin(_t * 4.0) + 1.0) * 0.5
	var ring := target.grow(beat * 4.0)
	var gilt := UiPalette.GILT
	if round_ring:
		var r := maxf(ring.size.x, ring.size.y) * 0.5
		draw_arc(ring.get_center(), r + 2.0, 0.0, TAU, 48, Color(UiPalette.KEYLINE_INK, 0.6), 7.0, true)
		draw_arc(ring.get_center(), r, 0.0, TAU, 48, gilt, 4.0, true)
	else:
		var edge := StyleBoxFlat.new()  # a dark edge outside the gilt, so the ring reads on gold land too
		edge.draw_center = false
		edge.border_color = Color(UiPalette.KEYLINE_INK, 0.75)
		edge.set_border_width_all(2)
		edge.set_corner_radius_all(11)
		draw_style_box(edge, ring.grow(2.0))
		var box := StyleBoxFlat.new()
		box.draw_center = false
		box.border_color = gilt
		box.set_border_width_all(4)
		box.set_corner_radius_all(9)
		box.shadow_color = Color(0, 0, 0, 0.35)
		box.shadow_size = 3
		draw_style_box(box, ring)
	if not tag.visible:
		return
	# the tag's beak, toward the ring
	var t := Rect2(tag.position, tag.size)
	var c := ring.get_center()
	if t.position.x < target.position.x and t.end.x <= target.position.x and t.end.y > target.position.y:
		draw_line(Vector2(t.end.x, t.get_center().y), Vector2(ring.position.x, c.y), gilt, 4.0, true)
	elif t.end.y <= target.position.y:
		var x := clampf(c.x, t.position.x + 12.0, t.end.x - 12.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 9, t.end.y - 1), Vector2(x + 9, t.end.y - 1), Vector2(x, t.end.y + 9)]), gilt)
	elif t.position.x >= target.end.x:
		var from := Vector2(maxf(ring.end.x, panel_edge), t.get_center().y)
		var to := Vector2(t.position.x, t.get_center().y)
		draw_line(from, to, Color(UiPalette.KEYLINE_INK, 0.6), 7.0, true)
		draw_line(from, to, gilt, 4.0, true)
	elif t.position.y >= target.end.y:
		var x := clampf(c.x, t.position.x + 12.0, t.end.x - 12.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 9, t.position.y + 1), Vector2(x + 9, t.position.y + 1), Vector2(x, t.position.y - 9)]), gilt)
