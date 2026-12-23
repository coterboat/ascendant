class_name SkinData
## 12-22 faction looks (docs/cloud-run-1222-factionui.md): what each faction's interface is made of. One row per faction; FactionSkin
## reads nothing else. A look never changes a size, a margin or a text colour: it recolours the interface's indigo neutrals (panel,
## raised panel, border), lays a texture over panel and button faces, hangs a frame and a crest on the big panels and swaps the gilt
## of hover and focus borders for the faction's own accent. Text keeps UiPalette's colours on every look, so a look's faces may never
## be lighter than today's (`face_cap`: tests/test_faction_skin.gd measures every texture against it).
##
##   hue, sat      the neutrals' new hue (0-1) and how much of their saturation is kept
##   value         how much of a neutral's brightness is kept (never more than 1: a face is never lighter than today's)
##   border_lift   how much brighter the plain panel border is drawn (it carries no text)
##   accent        replaces UiPalette.GILT on borders only (hover, pressed, focus, the scroll grabber)
##   tile, raised  512 px seamless textures drawn at half size over panel faces and over raised faces (buttons, cards, chips)
##   frame         a nine-patch (FRAME_MARGIN px corners at 2x) drawn over the border of panels at least FRAME_MIN on a side
##   veil          optional: a black-and-clear nine-patch (VEIL_MARGIN px corners at 2x) stretched over a framed panel's face under its
##                 frame: it can only darken (the Candlewake's panels are lit in the middle and fall away to soot at the edges)
##   edge          a small nine-patch (EDGE_MARGIN px corners at 2x) drawn inside the border of raised faces at least EDGE_MIN
##   crest         a small ornament hung on the middle of the top edge of panels at least CREST_MIN
##   knot          the ornament in the middle of every divider
##   click         the audio.json event a button press plays ("" for the game's own ui_click)
##   name, mood    for the Settings note and the new game screen's preview

const DIR := "res://assets/ui/skin/"
const FRAME_MARGIN := 80  # texture pixels (the frames are drawn at half size: 40 logical px corners)
const EDGE_MARGIN := 16
const VEIL_MARGIN := 96
const EDGE_MIN := Vector2(40, 26)
const CREST_OVERHANG := 0.4  # how much of the crest stands above the panel's top edge
const FRAME_MIN := Vector2(150, 96)
const CREST_MIN := Vector2(380, 220)
const ART_SCALE := 0.5  # every skin texture is authored at twice its drawn size

const LOOKS := {
	"kingdom": {
		"name": "Aurel Crown", "mood": "royal blue leather, gilt and a wax seal",
		"hue": 0.625, "sat": 1.35, "value": 1.0, "border_lift": 1.25,
		"accent": Color("#F0C75E"),
		"tile": "kingdom/panel.webp", "raised": "kingdom/raised.webp", "frame": "kingdom/frame.png", "edge": "kingdom/edge.png", "crest": "kingdom/crest.png",
		"knot": "kingdom/knot.png", "click": "ui_click_kingdom",
	},
	"beasts": {
		"name": "Thornmane Clans", "mood": "hide, bone and war paint",
		"hue": 0.085, "sat": 0.95, "value": 1.0, "border_lift": 1.2,
		"accent": Color("#EADBB8"),
		"tile": "beasts/panel.webp", "raised": "beasts/raised.webp", "frame": "beasts/frame.png", "edge": "beasts/edge.png", "crest": "beasts/crest.png",
		"knot": "beasts/knot.png", "click": "ui_click_beasts",
	},
	"candlewake": {
		"name": "Candlewake", "mood": "soot, tallow and a lilac flame",
		"hue": 0.74, "sat": 0.35, "value": 0.72, "border_lift": 1.0,
		"accent": Color("#C9B2FF"),
		"tile": "candlewake/panel.webp", "raised": "candlewake/raised.webp", "frame": "candlewake/frame.png", "edge": "candlewake/edge.png", "veil": "candlewake/veil.png", "crest": "candlewake/crest.png",
		"knot": "candlewake/knot.png", "click": "ui_click_candlewake",
	},
}

const TEXTURE_KEYS := ["tile", "raised", "frame", "edge", "crest", "knot"]

static var _textures := {}


static func has_look(faction_id: String) -> bool:
	return LOOKS.has(faction_id)


static func look(faction_id: String) -> Dictionary:
	return LOOKS.get(faction_id, {})


## The texture of a look ("tile", "raised", "frame", "crest", "knot"), or null when the look has none or the file is missing.
static func texture(faction_id: String, key: String) -> Texture2D:
	var rel := String(look(faction_id).get(key, ""))
	if rel.is_empty():
		return null
	var path := DIR + rel
	if not _textures.has(path):
		_textures[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[path]


## Whether `c` is one of the interface's indigo neutrals (panel, raised panel, border and their hover, pressed and disabled
## shades): the only colours a look repaints. Seat colours, state colours, gilt and greys are left alone.
static func is_neutral(c: Color) -> bool:
	return c.a > 0.0 and c.h > 0.645 and c.h < 0.705 and c.s > 0.22 and c.s < 0.55 and c.v < 0.6


## `c` as the look paints it: a neutral takes the look's hue (and is never brighter than it was), gilt becomes the accent
## when `edge`, anything else comes back unchanged. `edge`: a border (it may be lifted, and it may take the accent).
static func paint(faction_id: String, c: Color, edge: bool = false) -> Color:
	var l := look(faction_id)
	if l.is_empty():
		return c
	if edge and is_gilt(c):
		var a: Color = l.accent
		return Color(a.r, a.g, a.b, c.a)
	if not is_neutral(c):
		return c
	var v := c.v * float(l.value) * (float(l.border_lift) if edge else 1.0)
	var out := Color.from_hsv(float(l.hue), clampf(c.s * float(l.sat), 0.0, 1.0), clampf(v, 0.0, 1.0), c.a)
	if not edge:
		var cap := luminance(c)
		for i in 24:  # a face is never lighter than today's: step the brightness down until it isn't
			if luminance(out) <= cap:
				break
			v *= 0.96
			out = Color.from_hsv(float(l.hue), out.s, v, c.a)
	return out


static func is_gilt(c: Color) -> bool:
	var g := UiPalette.GILT
	return absf(c.r - g.r) < 0.02 and absf(c.g - g.g) < 0.02 and absf(c.b - g.b) < 0.02


## WCAG relative luminance of a colour (alpha ignored).
static func luminance(c: Color) -> float:
	var out := 0.0
	var w := [0.2126, 0.7152, 0.0722]
	var ch := [c.r, c.g, c.b]
	for i in 3:
		var x: float = ch[i]
		out += w[i] * (x / 12.92 if x <= 0.03928 else pow((x + 0.055) / 1.055, 2.4))
	return out


## WCAG contrast ratio of two colours.
static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
