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
static var released := {}  # a flat's instance id -> ms when its button was let go: it is squashed and recovers
static var clock_override := -1  # a picture tool may hold the clock (ms); -1: the real one
static var still := false  # the reduced-motion setting: no look draws anything that moves
## 12-30 (Alex, playing the Candlewake: the wax looked "static and out of place against the backdrop"): the wax is lit. Every piece
## is brightest and warmest beside the candle that lights its box, falls to a dim tallow away from it, is dark where it tucks under
## the panel, and casts a shadow on what is behind it. The candle's light wavers slowly.
const WAX_LIT := Color(1.0, 0.97, 0.80)  # beside the flame
const WAX_DIM := Color(0.73, 0.72, 0.75)  # out of its reach: the same tallow in the room's dusk, a little cool
const WAX_TUCK := 0.76  # how much of its light the wax keeps where it leaves the panel's edge
const WAX_SHADOW := [[Vector2(2, 4), 0.30], [Vector2(4, 10), 0.16]]  # [offset, darkness], drawn under the wax
static var _halo: GradientTexture2D = null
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
		_motion(to_canvas_item, rect)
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
		_motion(to_canvas_item, rect)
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
	if crest != null and not ["plain", "bare"].has(role) and rect.size.x >= SkinData.CREST_MIN.x and rect.size.y >= SkinData.CREST_MIN.y:
		var size := crest.get_size() * s
		# It hangs on the middle of the top edge, under whatever the panel holds: a little above the panel, the rest inside its margin.
		var at := Vector2(rect.position.x + (rect.size.x - size.x) * 0.5, rect.position.y - size.y * SkinData.CREST_OVERHANG)
		RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(at, size), crest.get_rid())
	_motion(to_canvas_item, rect)


## What moves in a look that does not melt (the look's "motion"), all of it on a box's edge and none of it over its words:
## "glint" (the Crown): a pale gleam runs once along the top edge of a panel as it appears and of a button as it is let go, and
## again every 1.8 s along the button under the pointer. "ember" (the Clans): the bottom edge glows like a coal, flaring as a
## panel appears or a button is let go and breathing slowly under the pointer. Nothing under the reduced-motion setting.
func _motion(item: RID, rect: Rect2) -> void:
	var how := String(SkinData.look(faction).get("motion", ""))
	if how.is_empty() or still or rect.size.x < 24.0:
		return
	var hot := kind == "raised" and absf(_shade - 1.0) > 0.05 and _shade > 0.0
	var born := clampf(float(clock_ms - born_ms) / 600.0, 0.0, 1.0) if born_ms >= 0 else 1.0
	var let_go: int = released.get(flat.get_instance_id(), -1)
	var freed := clampf(float(clock_ms - let_go) / 450.0, 0.0, 1.0) if let_go >= 0 else 1.0
	var colour: Color = SkinData.look(faction).get("motion_colour", Color(1.0, 0.9, 0.6))
	var inset := float(maxi(flat.corner_radius_top_left, flat.corner_radius_bottom_left)) * 0.5 + 1.0
	var x0 := rect.position.x + inset
	var x1 := rect.end.x - inset
	if how == "glint":
		var at := -1.0
		if born < 1.0:
			at = born
		elif freed < 1.0:
			at = freed
		elif hot:
			at = float(clock_ms % 1800) / 600.0
		if at < 0.0 or at >= 1.0:
			return
		var half := clampf(rect.size.x * 0.22, 18.0, 110.0)
		var mid := lerpf(x0 - half, x1 + half, at * at * (3.0 - 2.0 * at))
		var a := clampf(mid - half, x0, x1)
		var m := clampf(mid, x0, x1)
		var b := clampf(mid + half, x0, x1)
		var y := rect.position.y
		var thick := 4.0 if kind == "tile" else 3.0
		var clear := Color(colour, 0.0)
		var peak := Color(colour, 1.0)
		if m > a:
			RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(a, y), Vector2(m, y), Vector2(m, y + thick), Vector2(a, y + thick)]), PackedColorArray([clear, peak, peak, clear]))
		if b > m:
			RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(m, y), Vector2(b, y), Vector2(b, y + thick), Vector2(m, y + thick)]), PackedColorArray([peak, clear, clear, peak]))
	elif how == "ember":
		var heat := 0.0
		if born < 1.0:
			heat = (1.0 - born) * (1.0 - born) * 0.9
		elif freed < 1.0:
			heat = (1.0 - freed) * 0.9
		if hot:
			heat = maxf(heat, 0.45 + 0.25 * sin(float(clock_ms) * 0.0045))
		if heat < 0.02:
			return
		var y := rect.end.y
		var on := Color(colour, heat)
		var off := Color(colour, 0.0)
		# the coal itself on the bottom border, and its light a little way below the box
		RenderingServer.canvas_item_add_rect(item, Rect2(x0, y - 2.0, x1 - x0, 2.0), on)
		var reach := 6.0 if kind == "tile" else 4.0
		RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1 - reach, y + reach), Vector2(x0 + reach, y + reach)]), PackedColorArray([Color(colour, heat * 0.5), Color(colour, heat * 0.5), off, off]))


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
	if big and has_crest(rect):  # the crest's candles light the air (and the map) round them
		_glow_at(item, Vector2(rect.get_center().x, rect.position.y - 14.0), 74.0, Color(1.0, 0.72, 0.36, 0.42 * _waver(float(flat.get_instance_id() % 97))))
	_wax(item, rect, big)
	if role == "seal":
		var emblem := SkinData.texture(faction, "seal")
		if emblem != null:
			var size := emblem.get_size() * s
			RenderingServer.canvas_item_add_texture_rect(item, Rect2(rect.position - size * Vector2(0.62, 0.5), size), emblem.get_rid())
	elif big:
		var crest := SkinData.texture(faction, "crest")
		if crest != null and not ["plain", "bare"].has(role) and rect.size.x >= SkinData.CREST_MIN.x and rect.size.y >= SkinData.CREST_MIN.y:
			var size := crest.get_size() * s
			RenderingServer.canvas_item_add_texture_rect(item, Rect2(Vector2(rect.position.x + (rect.size.x - size.x) * 0.5, rect.position.y - size.y * 0.55), size), crest.get_rid())
	# A wick is lit on whatever is chosen (the game's gilt border) and on the button under the pointer or the finger: a flame on
	# its top edge that wavers, and its warm light falling a little way down the face (5 in 100 at most: the face's bound allows it).
	var lit := SkinData.is_gilt(flat.border_color) or (small and absf(_shade - 1.0) > 0.05)
	if lit:
		var light: Color = SkinData.face(faction, kind).get("lit", Color(1.0, 0.72, 0.32, 0.0)) if SkinData.FACES.has(kind) else Color(1.0, 0.72, 0.32, 0.0)
		var warm := Color(light.r, light.g, light.b)
		var reach := rect.size.y * 0.7
		RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([rect.position + Vector2(3, 2), Vector2(rect.end.x - 3, rect.position.y + 2),
			Vector2(rect.end.x - 3, rect.position.y + reach), Vector2(rect.position.x + 3, rect.position.y + reach)]),
			PackedColorArray([Color(warm, light.a), Color(warm, light.a), Color(warm, 0.0), Color(warm, 0.0)]))
		var flame := SkinData.texture(faction, "knot")
		if flame != null and not ["plain", "bare"].has(role):
			var size := flame.get_size() * s * (1.9 if big else 1.55)  # about 26 px tall on a button: seen at play size
			var seed_no := float(flat.get_instance_id() % 97)
			size.y *= 1.0 + 0.16 * sin(float(clock_ms) * 0.021 + seed_no) + 0.07 * sin(float(clock_ms) * 0.047 + seed_no * 2.0)
			var lean := 1.6 * sin(float(clock_ms) * 0.013 + seed_no)
			_glow_at(item, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y - size.y * 0.35), size.x * 1.9, Color(warm, 0.36))
			RenderingServer.canvas_item_add_texture_rect(item, Rect2(Vector2(rect.position.x + rect.size.x * 0.5 - size.x * 0.5 + lean, rect.position.y - size.y + 3.0), size), flame.get_rid(), false, Color(1.0, 0.8, 0.45))


## The wax itself, drawn as a shape and not as a border: the foot sags in a curve, lower on one side; the sides bulge more the
## lower they go; the top is a thin uneven skin; two or three runs of very different length and thickness hang from a panel's foot
## (a button has none, one or two) and a panel's low corner has slumped into a pool. A run is 40 px at most (20 under a short
## plaque): what hangs under one box can lie over the next one down, so it is kept shorter than the gaps the screens leave. Each box melts its own way (seeded by its
## flat) and the same way every time it is drawn. Everything is outside the rect or within 2 px of its edge. Drawn twice: a dark
## keyline, then the wax.
func _wax(item: RID, rect: Rect2, big: bool) -> void:
	if SkinData.texture(faction, "wax_foot") != null and SkinData.texture(faction, "wax_drip") != null:
		_wax_painted(item, rect, big)
	else:
		_wax_drawn(item, rect, big)


## The wax in painted pieces: gravity decides where each goes. A thin lip along the top (on a button it sags a little over the
## face's upper edge). On a panel the lip spills over each top corner and runs down the side, tapering, to a bulb at a different
## height each side. A panel's foot is a sagging curtain (turned left or right by the seed) with one or two runs leaving it, their
## tops lost inside the curtain, and a small pool where the longest of them lands (nowhere else). A button or card mostly has no foot at all: about one in four has a
## short sag, a third of its width at most, at one end or the middle; any of them gives a sag for a moment when it is let go.
## Everything grows as a panel opens.
func _wax_painted(item: RID, rect: Rect2, big: bool) -> void:
	var rng := RandomNumberGenerator.new()
	# seeded by the control it is drawn on (plain buttons share one box from the theme, and must still each melt their own way)
	rng.seed = hash(item.get_id()) ^ (int(rect.size.x) * 7919 + int(rect.size.y) * 104729)
	var soft := 1.3 if _shade < 0.95 or _shade > 1.05 else 1.0
	var grown := 1.0 if born_ms < 0 else clampf(float(clock_ms - born_ms) / float(melt_ms), 0.0, 1.0)
	grown = grown * grown * (3.0 - 2.0 * grown)
	var let_go: int = released.get(flat.get_instance_id(), -1)
	var fresh := (1.0 - clampf(float(clock_ms - let_go) / 700.0, 0.0, 1.0)) if let_go >= 0 else 0.0  # 1 as a button is let go, 0 soon after
	var tint := Color(1, 1, 1, flat.bg_color.a)
	var lean_right := rng.randf() < 0.5
	var x0 := rect.position.x
	var x1 := rect.end.x
	var candle := _candle(rect, big)
	var lip := SkinData.texture(faction, "wax_lip")
	var lh := 6.0 if big else rng.randf_range(3.0, 4.2)
	if lip != null:
		_piece(item, Rect2(x0 - 3.0, rect.position.y - lh * (0.6 if big else 0.45), rect.size.x + 6.0, lh), lip, tint.a, candle, false, false, big)
	var spill := SkinData.texture(faction, "wax_spill")
	if spill != null and big and rect.size.y >= 120.0:
		# one side's spill is short and the other's long (which is which goes with the lean); neither reaches the foot
		var room := minf(rect.size.y, 420.0)
		for left in [true, false]:
			var long_side: bool = left != lean_right
			var w := rng.randf_range(15.0, 19.0) if long_side else rng.randf_range(11.0, 14.0)
			var length := room * (rng.randf_range(0.42, 0.62) if long_side else rng.randf_range(0.14, 0.26)) * (0.4 + 0.6 * grown)
			# its fat head sits on the lip, over the corner; the taper hugs the panel's edge
			_piece(item, Rect2((x0 - w * 0.6) if left else (x1 - w * 0.4), rect.position.y - lh * 0.8, w, length), spill, tint.a, candle)
	var foot := SkinData.texture(faction, "wax_foot")
	var drip := SkinData.texture(faction, "wax_drip")
	var fh := 0.0
	if big and not ["bare", "button"].has(role):
		fh = rng.randf_range(30.0, 44.0) * (1.0 if rect.size.y >= SkinData.FRAME_MIN.y else 0.55) * (0.3 + 0.7 * grown)
		var across := Rect2(x0 - 5.0, rect.end.y - 3.0, rect.size.x + 10.0, fh)
		_piece(item, across, foot, tint.a, candle, lean_right, true)  # the curtain hangs lower on its left as painted: mirrored for a box that leans right
		# the curtain has its own runs: a tall panel adds one or two long ones. Each starts well up inside the curtain, where the
		# piece's top has faded to nothing, so no join shows; it ends 60 px under the panel at most.
		var count: int = rng.randi_range(1, 2) if rect.size.y >= SkinData.FRAME_MIN.y else 0
		var lands := Vector2.ZERO  # where the longest run ends
		for i in count:
			var share: float = [1.0, 0.45, 0.22][(i + rng.randi_range(0, 2)) % 3]
			var u := clampf((float(i) + rng.randf_range(0.15, 0.85)) / float(count), 0.07, 0.93)
			var w := rng.randf_range(13.0, 19.0) * (0.75 + 0.25 * share)
			var below := (0.3 + 0.7 * share) * rng.randf_range(10.0, 18.0) * grown
			if below > 2.0:
				_piece(item, Rect2(lerpf(x0, x1, u) - w * 0.5, rect.end.y + fh * 0.1, w, fh * 0.9 + below), drip, tint.a, candle)
				if rect.end.y + fh + below > lands.y:
					lands = Vector2(lerpf(x0, x1, u), rect.end.y + fh + below)
		# a pool only where a run lands: under the longest one, once the wax has run down
		var pool := SkinData.texture(faction, "wax_pool")
		if pool != null and lands.y > 0.0 and grown > 0.6:
			var pw := rng.randf_range(40.0, 58.0) * (grown - 0.6) / 0.4
			_piece(item, Rect2(lands.x - pw * 0.5, lands.y - 3.0, pw, pw * 0.3), pool, tint.a, candle)
	elif not big:
		var sags := rng.randf() < 0.26 and fresh > 0.0  # only as it is let go: a standing sag lay over the words below (players, rounds 1 and 2)
		var where: float = [0.0, 0.5, 1.0][rng.randi_range(0, 2)]
		var sw := minf(rect.size.x / 3.0, rng.randf_range(54.0, 90.0))
		var sh := rng.randf_range(12.0, 17.0) * minf(sw / 54.0, 1.0) * soft * (1.0 + 1.2 * fresh if sags else fresh)
		var piece := SkinData.texture(faction, "wax_sag")
		if sh > 1.5 and piece != null:
			fh = sh
			var sag := Rect2(lerpf(x0 - 2.0, x1 + 2.0 - sw, where), rect.end.y - 2.0, sw, sh)
			# the piece's fat end is on its left and it thins to the right: at the button's right end it is turned round
			_piece(item, sag, piece, tint.a, candle, where > 0.75 or (where > 0.25 and lean_right), true)
	var drop: Dictionary = live.get(flat.get_instance_id(), {})
	if not drop.is_empty():  # a drop swells on the foot, hangs, lets go and falls
		var t := clampf(float(clock_ms - int(drop.start)) / 1500.0, 0.0, 1.0)
		var dx := lerpf(x0 + 10.0, x1 - 10.0, float(drop.x))
		var hang := minf(t / 0.55, 1.0)
		var fall := maxf(t - 0.55, 0.0) / 0.45
		if hang * (1.0 - fall) > 0.3:  # shorter than this the piece is squashed flat and reads as a speck
			_piece(item, Rect2(dx - 4.0, rect.end.y + fh * 0.3, 8.0, 4.0 + 14.0 * hang * (1.0 - fall)), drip, tint.a, candle, false, false, false)
		var l := SkinData.look(faction)
		var bead: Color = l.wax * _light(Vector2(dx, rect.end.y), candle)
		bead.a = flat.bg_color.a * (1.0 - fall * fall)
		if fall > 0.0:
			RenderingServer.canvas_item_add_circle(item, Vector2(dx, rect.end.y + fh * 0.3 + 16.0 + 80.0 * fall * fall), 3.6, Color(l.wax_shade * _light(Vector2(dx, rect.end.y), candle), bead.a))
			RenderingServer.canvas_item_add_circle(item, Vector2(dx - 0.6, rect.end.y + fh * 0.3 + 15.4 + 80.0 * fall * fall), 2.6, bead)


## Whether a box is lit by a flame of its own: the game's gilt border (what is chosen), or the button under the pointer.
func _has_flame() -> bool:
	return SkinData.is_gilt(flat.border_color) or (kind == "raised" and edged and absf(_shade - 1.0) > 0.05)


## Whether a big panel carries the crest, which in a melting look is a cluster of lit candles.
func has_crest(rect: Rect2) -> bool:
	return role != "seal" and not ["plain", "bare"].has(role) and rect.size.x >= SkinData.CREST_MIN.x and rect.size.y >= SkinData.CREST_MIN.y


## The candle that lights a box's wax: {"at", "reach", "power"}. A panel with the crest is lit by its candles; one with a flame of
## its own by that; any other has only what light there is in the room.
func _candle(rect: Rect2, big: bool) -> Dictionary:
	var top := Vector2(rect.get_center().x, rect.position.y - 8.0)
	var power := 0.34
	if (big and has_crest(rect)) or role == "seal":
		power = 1.0
	elif _has_flame():
		power = 1.0
	return {"at": top, "reach": maxf(rect.size.length() * 0.45, 60.0) if big else maxf(rect.size.x * 0.34, 40.0), "power": power * _waver(float(flat.get_instance_id() % 97))}


## A candle's slow unsteadiness, about 1: two waves that never line up. Still under the reduced-motion setting.
static func _waver(seed_no: float) -> float:
	if still:
		return 1.0
	return 0.93 + 0.05 * sin(float(clock_ms) * 0.0061 + seed_no) + 0.04 * sin(float(clock_ms) * 0.0147 + seed_no * 2.3)


## The colour the wax's own picture is multiplied by at a point.
static func _light(at: Vector2, candle: Dictionary) -> Color:
	var d := at.distance_to(candle.at) / float(candle.reach)
	return WAX_DIM.lerp(WAX_LIT, clampf(float(candle.power) / (1.0 + d * d), 0.0, 1.0))


## One painted piece of wax, lit point by point (a grid of the piece, each corner with its own light), over its shadow. `mirrored`
## turns it left to right; `tucked` darkens its top, where it comes out from under the panel's edge.
static func _piece(item: RID, at: Rect2, tex: Texture2D, alpha: float, candle: Dictionary, mirrored: bool = false, tucked: bool = false, shadow: bool = true) -> void:
	var across := clampi(int(at.size.x / 36.0), 1, 16)
	var down := clampi(int(at.size.y / 36.0), 2, 10)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var corners := PackedInt32Array()
	for y in down + 1:
		for x in across + 1:
			var f := Vector2(float(x) / across, float(y) / down)
			var p := at.position + at.size * f
			var c := _light(p, candle)
			if tucked:
				var keep := lerpf(WAX_TUCK, 1.0, minf(f.y * 1.8, 1.0))
				c = Color(c.r * keep, c.g * keep, c.b * keep)
			c.a = alpha
			points.append(p)
			uvs.append(Vector2(1.0 - f.x, f.y) if mirrored else f)
			colours.append(c)
			if x < across and y < down:
				var i := y * (across + 1) + x
				corners.append_array([i, i + 1, i + across + 1, i + 1, i + across + 2, i + across + 1])
	if shadow:
		for row in WAX_SHADOW:
			var under := PackedVector2Array()
			for p in points:
				under.append(p + row[0])
			var dark := PackedColorArray()
			dark.resize(points.size())
			dark.fill(Color(0.03, 0.02, 0.05, float(row[1]) * alpha))
			RenderingServer.canvas_item_add_triangle_array(item, corners, under, dark, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	RenderingServer.canvas_item_add_triangle_array(item, corners, points, colours, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## A soft round light, for a flame's glow on what is around it.
static func _glow_at(item: RID, at: Vector2, radius: float, colour: Color) -> void:
	if _halo == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
		_halo = GradientTexture2D.new()
		_halo.gradient = g
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.width = 128
		_halo.height = 128
	RenderingServer.canvas_item_add_texture_rect(item, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), _halo.get_rid(), false, colour)


## The wax drawn as plain shapes, for a look whose painted pieces are missing.
func _wax_drawn(item: RID, rect: Rect2, big: bool) -> void:
	var l := SkinData.look(faction)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(flat.get_instance_id()) ^ (int(rect.size.x) * 7919 + int(rect.size.y) * 104729)
	var soft := 1.3 if _shade < 0.95 or _shade > 1.05 else 1.0  # a pressed or hovered box gives a little more
	var grown := 1.0 if born_ms < 0 else clampf(float(clock_ms - born_ms) / float(melt_ms), 0.0, 1.0)
	grown = grown * grown * (3.0 - 2.0 * grown)
	var let_go: int = released.get(flat.get_instance_id(), -1)  # a button just let go is still squashed, and recovers slowly
	var squash := 1.0 + (2.2 * (1.0 - clampf(float(clock_ms - let_go) / 700.0, 0.0, 1.0)) if let_go >= 0 else 0.0)
	var lean_right := rng.randf() < 0.5
	var foot := (rng.randf_range(15.0, 27.0) if big else rng.randf_range(3.5, 7.0)) * soft * (0.25 + 0.75 * grown) * squash
	var side := rng.randf_range(5.0, 10.0) if big else rng.randf_range(1.6, 3.4)
	var top := rng.randf_range(1.6, 3.0) if big else rng.randf_range(0.8, 1.6)
	var f1 := rng.randf_range(0.8, 2.2)
	var p1 := rng.randf_range(0.0, TAU)
	var f2 := rng.randf_range(1.5, 3.5)
	var p2 := rng.randf_range(0.0, TAU)
	var sag := func(u: float) -> float:  # how far the foot hangs at `u` along it (0 left, 1 right)
		var tilt := u if lean_right else 1.0 - u
		return foot * (0.3 + 0.7 * tilt * tilt) * (0.78 + 0.22 * sin(u * TAU * f1 + p1))
	var bulge := func(v: float, left: bool) -> float:  # how far a side stands out at `v` down it (0 top, 1 foot)
		return side * (0.2 + 0.8 * v) * (0.7 + 0.3 * sin(v * TAU * f2 + p2 + (0.0 if left else 2.0)))
	var skin := func(u: float) -> float:
		return top * (0.55 + 0.45 * sin(u * TAU * f2 + p1))
	var over := 1.6 if big else rng.randf_range(2.2, 3.4)  # how far the skin sags over the top edge of the face (a button's: up to 3 px)
	var lip := func(u: float) -> float:
		return 1.2 + (over - 1.2) * (0.5 + 0.5 * sin(u * TAU * f1 * 1.7 + p2))
	var runs: Array = []  # [u along the foot, half width, length]
	var count: int = rng.randi_range(2, 3) if big else [0, 1, 1, 2][rng.randi_range(0, 3)]
	for i in count:
		var share: float = [1.0, 0.42, 0.18][(i + rng.randi_range(0, 2)) % 3]
		var u := clampf((float(i) + rng.randf_range(0.15, 0.85)) / float(count), 0.06, 0.94)
		var half := (rng.randf_range(2.4, 5.2) if big else rng.randf_range(1.2, 2.3)) * (0.6 + 0.4 * share)
		runs.append([u, half, share * (rng.randf_range(26.0, 40.0) * (1.0 if rect.size.y >= SkinData.FRAME_MIN.y else 0.5) if big else rng.randf_range(10.0, 18.0)) * grown * soft * squash])
	var x0 := rect.position.x
	var x1 := rect.end.x
	var drop: Dictionary = live.get(flat.get_instance_id(), {})
	var under: Color = l.get("wax_shade", (l.wax as Color).darkened(0.25))
	for pass_no in 3:  # a soft shadow on what is under the wax, a dark keyline, the wax itself
		var col: Color = Color(0, 0, 0, 0.22) if pass_no == 0 else (l.wax_line if pass_no == 1 else l.wax)
		col.a *= flat.bg_color.a
		var fat := 2.6 if pass_no == 0 else (1.7 if pass_no == 1 else 0.0)
		if pass_no == 0:
			RenderingServer.canvas_item_add_set_transform(item, Transform2D(0.0, Vector2(0.0, 3.5)))
		elif pass_no == 1:
			RenderingServer.canvas_item_add_set_transform(item, Transform2D.IDENTITY)
		var cols := PackedColorArray([col, col, col, col])
		if pass_no == 2:  # the wax has volume: its foot is warmer and darker underneath than where it leaves the box
			cols = PackedColorArray([col, col, under, under])
		var steps := maxi(4, int(rect.size.x / 7.0))
		for i in steps:  # the foot and the top, piece by piece
			var ua := float(i) / steps
			var ub := float(i + 1) / steps
			var xa := lerpf(x0 - bulge.call(1.0, true) - fat, x1 + bulge.call(1.0, false) + fat, ua)
			var xb := lerpf(x0 - bulge.call(1.0, true) - fat, x1 + bulge.call(1.0, false) + fat, ub)
			RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(xa, rect.end.y - 2.0), Vector2(xb, rect.end.y - 2.0),
				Vector2(xb, rect.end.y + sag.call(ub) + fat), Vector2(xa, rect.end.y + sag.call(ua) + fat)]), cols)
			var ta := lerpf(x0 - bulge.call(0.0, true) - fat, x1 + bulge.call(0.0, false) + fat, ua)
			var tb := lerpf(x0 - bulge.call(0.0, true) - fat, x1 + bulge.call(0.0, false) + fat, ub)
			RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(ta, rect.position.y - skin.call(ua) - fat), Vector2(tb, rect.position.y - skin.call(ub) - fat),
				Vector2(tb, rect.position.y + lip.call(ub)), Vector2(ta, rect.position.y + lip.call(ua))]), PackedColorArray([col, col, col, col]))
		var rows := maxi(3, int(rect.size.y / 7.0))
		for i in rows:  # the two sides
			var va := float(i) / rows
			var vb := float(i + 1) / rows
			var ya := lerpf(rect.position.y, rect.end.y, va)
			var yb := lerpf(rect.position.y, rect.end.y, vb)
			RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(x0 - bulge.call(va, true) - fat, ya), Vector2(x0 + 1.8, ya),
				Vector2(x0 + 1.8, yb), Vector2(x0 - bulge.call(vb, true) - fat, yb)]), PackedColorArray([col, col, col, col]))
			RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(x1 - 1.8, ya), Vector2(x1 + bulge.call(va, false) + fat, ya),
				Vector2(x1 + bulge.call(vb, false) + fat, yb), Vector2(x1 - 1.8, yb)]), PackedColorArray([col, col, col, col]))
		for r in runs:  # a run: wide where it leaves the foot, narrowing, a bead at its end
			var at: float = lerpf(x0, x1, r[0])
			var from: float = rect.end.y + sag.call(r[0]) - 1.5
			var half: float = r[1] + fat
			RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(at - half * 1.7, from), Vector2(at + half * 1.7, from),
				Vector2(at + half * 0.75, from + float(r[2])), Vector2(at - half * 0.75, from + float(r[2]))]), cols)
			RenderingServer.canvas_item_add_circle(item, Vector2(at, from + float(r[2])), r[1] * 1.25 + fat, col if pass_no < 2 else under)
			if pass_no == 2 and float(r[2]) > 6.0:  # a paler streak where the light catches the run, and a glint on its bead
				var shine := Color(1.0, 0.98, 0.9, 0.75 * flat.bg_color.a)
				RenderingServer.canvas_item_add_line(item, Vector2(at - float(r[1]) * 0.45, from + 1.0), Vector2(at - float(r[1]) * 0.3, from + float(r[2]) * 0.6), shine, maxf(1.0, float(r[1]) * 0.35))
				RenderingServer.canvas_item_add_circle(item, Vector2(at - float(r[1]) * 0.35, from + float(r[2]) - float(r[1]) * 0.3), maxf(0.8, float(r[1]) * 0.3), shine)
		if big:  # the top corner on the high side has let go too: a fold of wax hanging down that side
			var hx := (x0 - 1.0) if lean_right else (x1 + 1.0)
			for i in 4:
				RenderingServer.canvas_item_add_circle(item, Vector2(hx + (float(i) * 0.6) * (-1.0 if lean_right else 1.0), rect.position.y + 3.0 + float(i) * 7.0 * (0.4 + 0.6 * grown)), 6.5 - float(i) * 0.9 + fat, col)
		if big:  # the low corner has slumped: wax pooled there
			var cx := (x1 - 14.0) if lean_right else (x0 + 14.0)
			var cy: float = rect.end.y + sag.call(1.0 if lean_right else 0.0)
			var pool := RandomNumberGenerator.new()
			pool.seed = rng.seed + 7
			for i in 5:
				var pr := pool.randf_range(5.0, 10.0) * (0.5 + 0.5 * grown)
				RenderingServer.canvas_item_add_circle(item, Vector2(cx + pool.randf_range(-22.0, 16.0) * (1.0 if lean_right else -1.0), cy + pool.randf_range(-1.0, 5.0)), pr + fat, col)
		if not drop.is_empty():  # a drop swells on the foot, hangs, lets go and falls
			var t := clampf(float(clock_ms - int(drop.start)) / 1500.0, 0.0, 1.0)
			var du := float(drop.x)
			var dx := lerpf(x0 + 10.0, x1 - 10.0, du)
			var dy: float = rect.end.y + sag.call(du) - 1.0
			var hang := minf(t / 0.55, 1.0)
			RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(dx - 3.5 - fat, dy), Vector2(dx + 3.5 + fat, dy),
				Vector2(dx + 1.6 + fat, dy + 12.0 * hang), Vector2(dx - 1.6 - fat, dy + 12.0 * hang)]), cols)
			var fall := maxf(t - 0.55, 0.0) / 0.45
			var c := Color(col.r, col.g, col.b, col.a * (1.0 - fall * fall))
			RenderingServer.canvas_item_add_circle(item, Vector2(dx, dy + 12.0 * hang + 80.0 * fall * fall), 2.2 + 2.6 * hang + fat, c)
	RenderingServer.canvas_item_add_set_transform(item, Transform2D.IDENTITY)
	# a paler line along the foot where the wax leaves the box: the light on its shoulder
	RenderingServer.canvas_item_add_rect(item, Rect2(x0 + 4.0, rect.end.y - 0.5, rect.size.x - 8.0, 1.0 if not big else 1.5), Color(1.0, 0.98, 0.9, 0.55 * flat.bg_color.a))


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
		out = out.grow(26.0).grow_side(SIDE_BOTTOM, 150.0)  # wax past every edge, long runs, and a drop's fall
	var crest := SkinData.texture(faction, "crest")
	if kind == "tile" and crest != null:
		out = out.grow_side(SIDE_TOP, crest.get_size().y * SkinData.ART_SCALE * SkinData.CREST_OVERHANG)
	return out
