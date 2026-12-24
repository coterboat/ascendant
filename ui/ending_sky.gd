class_name EndingSky
extends Control
## 12-23 (the Ascension, docs/cloud-run-1223-ending.md): the sky an Ascension leaves, across the top of the results screen. The painted picture
## of that people's ending when one is installed (ART), else this one drawn in code: noon nailed overhead for the Crown, the moon over
## the woods for the Clans, a guttering sun on the horizon for the Candlewake. `caption` is what became of the day (RiteData "ends").

const ART := "res://assets/ui/rites/%s.webp"  # pictures arrive through the Review Table; the drawn sky stands until then
const SKY := {
	"kingdom": [Color("#3E86C6"), Color("#FBE7A8"), Color("#4C5B3A")],
	"beasts": [Color("#0B1030"), Color("#38406E"), Color("#0A0F16")],
	"candlewake": [Color("#241A33"), Color("#B4634A"), Color("#1A1320")],
}

var faction := ""
var caption := ""
var picture: Texture2D = null


func _init(p_faction: String = "", p_caption: String = "") -> void:
	faction = p_faction
	caption = p_caption
	name = "EndingSky"
	custom_minimum_size = Vector2(0, 170)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(ART % faction):
		picture = load(ART % faction)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	if picture != null:  # fills the band, cut top and bottom alike
		var k := maxf(size.x / picture.get_width(), size.y / picture.get_height())
		var src := size / k
		draw_texture_rect_region(picture, box, Rect2((picture.get_size() - src) * Vector2(0.5, 0.4), src))
	else:
		_draw_sky()
	var font := get_theme_font("font", "Label")
	var fs := 22
	var wide := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var strip := Rect2(0, size.y - 38, size.x, 38)
	draw_rect(strip, Color(0.05, 0.05, 0.09, 0.72))
	draw_string(font, Vector2(maxf(12.0, (size.x - wide) * 0.5), size.y - 12), caption, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, fs, UiPalette.TEXT_PRIMARY)
	draw_rect(box, UiPalette.GILT, false, 2.0)


func _draw_sky() -> void:
	var c: Array = SKY.get(faction, SKY.kingdom)
	var h := size.y
	var ground := h * 0.72
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, ground), Vector2(0, ground)]), PackedColorArray([c[0], c[0], c[1], c[1]]))
	draw_rect(Rect2(0, ground - 1, size.x, h - ground + 1), c[1])  # behind the low places of the ridge
	var mid := size.x * 0.5
	match faction:
		"beasts":
			var moon := Vector2(mid, h * 0.3)
			for i in 5:
				draw_circle(moon, 62.0 - i * 9.0, Color(0.75, 0.82, 1.0, 0.05))
			draw_circle(moon, 22.0, Color("#E9EEFF"))
			for i in 40:  # stars, always the same ones
				draw_circle(Vector2(fposmod(i * 197.3, size.x), fposmod(i * 61.7, ground * 0.85)), 1.0 + (i % 3) * 0.4, Color(1, 1, 1, 0.75))
		"candlewake":
			var low := Vector2(mid, ground - 6)
			for i in 6:
				draw_circle(low, 95.0 - i * 13.0, Color(1.0, 0.62, 0.3, 0.09))
			draw_circle(low, 19.0, Color("#FFE0A0"))
			draw_line(low, low + Vector2(0, -34), Color("#2A2430"), 3.0, true)
		_:
			var noon := Vector2(mid, h * 0.22)
			for i in 16:
				var d := Vector2.RIGHT.rotated(TAU * i / 16.0)
				draw_line(noon + d * 34.0, noon + d * (64.0 if i % 2 == 0 else 50.0), Color(1.0, 0.95, 0.7, 0.8), 3.0, true)
			for i in 5:
				draw_circle(noon, 66.0 - i * 9.0, Color(1.0, 0.95, 0.65, 0.08))
			draw_circle(noon, 26.0, Color("#FFF6CF"))
	# the land: hills for the Crown and the Candlewake, a tree line for the Clans; the pale ribbon of a Noonmark in the middle
	draw_rect(Rect2(mid - 5, 0, 10, ground), Color(1, 1, 1, 0.16))
	var ridge := PackedVector2Array([Vector2(0, h)])
	var steps := 48
	for i in steps + 1:
		var x := size.x * i / float(steps)
		var y := ground + 8.0 * sin(i * 0.55) + 5.0 * sin(i * 1.7)
		if faction == "beasts":
			y = ground + (4.0 if i % 2 == 0 else -14.0 - 6.0 * sin(i * 2.3))
		ridge.append(Vector2(x, y))
	ridge.append(Vector2(size.x, h))
	draw_colored_polygon(ridge, c[2])
