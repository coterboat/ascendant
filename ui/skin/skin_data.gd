class_name SkinData
## 12-22 faction looks (docs/cloud-run-1222-factionui.md): what each faction's interface is made of. One row per faction; FactionSkin
## reads nothing else. A look never changes a size or a margin. It repaints the interface's two neutral faces, lays a texture over
## them, frames and crests the panels, swaps the gilt of hover and focus borders for its own accent, and (round two) brings its own
## text palette: a face may be light, and then every text colour standing on it is re-inked dark (ink()).
##
## The two faces: "tile" (what was the dark panel, UiPalette.PANEL_BG and its shades) and "raised" (what was the raised panel:
## buttons, cards, chips, tags). Per face a look gives:
##   ground   the face's flat colour (hover, pressed and disabled shades scale from it as they did from the indigo)
##   light    true: a light face, read with dark ink; false: a dark face, read with today's light text
##   worst    the texture's bound: no pixel of the face is darker than this on a light face, or lighter than this on a dark one.
##            Every ink is measured against it (tests/test_faction_skin.gd: 4.5:1 for all text, 3:1 for disabled text).
##   texture  the 1024 px seamless texture drawn at half size over the face
##   accent   replaces UiPalette.GILT on this face's borders (hover, pressed, focus, selected)
## And per look:
##   border   the plain panel border's colour
##   ink      on light faces: [primary, secondary, disabled] inks for the game's three greys; coloured text is darkened by rule,
##            but for the game's gold (headings, income), which takes gold_ink: a burnt gold that still reads as gold
##   frame    a nine-patch (FRAME_MARGIN px corners at 2x) over panels at least FRAME_MIN; trim: the same at half the corner for
##            panels at least TRIM_MIN (the top bar's plaques, the end-turn seal)
##   edge     a small nine-patch drawn inside the border of raised faces at least EDGE_MIN (never on a text tag)
##   veil     optional: a black-and-clear nine-patch stretched over a framed panel under its frame (it can only darken)
##   glow     optional: a warm nine-patch (GLOW_MARGIN px corners) stretched over a panel at least GLOW_MIN: a candle's light from
##            its top edge. It lightens, so the face's texture must stop at the face's "under_glow" colour and the face's worst
##            pixel is what the glow's brightest point makes of that (the test measures both).
##   melt     optional, true: the look's boxes are melting wax (the Candlewake, Alex 12-23: "the menu is melting like it's wax"). No
##            frame, trim or edge is drawn; instead each box is rimmed in lumps of `wax` (keylined in `wax_line`) that swell and sag
##            past its edges, heavier at the foot, with runs of different lengths hanging under it and one corner slumped. All of it
##            is drawn outside the box's rect or within 2 px of its edge: no control moves and no word is covered. In motion (off
##            under the reduced-motion setting): a new panel's runs grow as it opens, a pressed button sags further, and now and
##            then a drop forms under a panel and falls. The wax is painted pieces where the look has them (wax_lip along the
##            top, wax_spill over a panel's top corners, wax_foot as the sagging foot, wax_drip for each run, wax_pool at the slumped
##            corner), placed and stretched per box by the box's own seed; without a piece, that part is drawn as a plain shape.
##   tag      optional: a third face for text tags (a Label with a box of its own), with its inks in tag_ink (the Candlewake's
##            tags are tallow-pale with dark ink: small lights in a dark interface)
##   quiet    (a face may say) true on a light raised face: a button standing on a card of the same face draws no plaque of its
##            own, only an inked outline, so a card of buttons is one plaque and not a plaque full of plaques
##   crest    an ornament hung on the middle of the top edge of panels at least CREST_MIN
##   knot     the ornament in the middle of every divider
##   seal     the emblem that stands on the corner of the end-turn seal (the node named "Seal")
##   font     the display face for titles and headings (controls whose font size is at least TITLE_SIZE)
##   click    the audio.json event a button press plays ("" for the game's own ui_click)

const DIR := "res://assets/ui/skin/"
const FRAME_MARGIN := 60  # texture pixels (drawn at half size: 30 logical px corners)
const TRIM_MARGIN := 40
const EDGE_MARGIN := 16
const VEIL_MARGIN := 96
const GLOW_MARGIN := 200
const GLOW_MIN := Vector2(220, 220)
const EDGE_MIN := Vector2(40, 26)
const TRIM_MIN := Vector2(110, 44)
const FRAME_MIN := Vector2(150, 96)
const CREST_MIN := Vector2(380, 220)
const CREST_OVERHANG := 0.4  # how much of the crest stands above the panel's top edge
const ART_SCALE := 0.5  # every skin texture is authored at twice its drawn size
const TITLE_SIZE := 24
const TEXT_CONTRAST := 4.5
const DISABLED_CONTRAST := 3.0

const LOOKS := {
	"kingdom": {
		"name": "Aurel Crown", "mood": "vellum, gold leaf and royal blue enamel",
		"tile": {"ground": Color("#E9DCBB"), "light": true, "worst": Color("#CDBD96"), "texture": "kingdom/panel.webp", "accent": Color("#9E1F1F")},
		"raised": {"ground": Color("#12234F"), "light": false, "worst": Color("#152A63"), "texture": "kingdom/raised.webp", "accent": Color("#F4CE5C")},
		"border": Color("#8F6B1E"),
		"ink": [Color("#23170C"), Color("#4B3A26"), Color("#6A5A42")], "gold_ink": Color("#6F3D00"),
		"frame": "kingdom/frame.png", "trim": "kingdom/trim.png", "edge": "kingdom/edge.png", "crest": "kingdom/crest.png",
		"knot": "kingdom/knot.png", "seal": "kingdom/seal.png", "font": "kingdom/display.ttf", "click": "ui_click_kingdom", "cursor": "kingdom/cursor.png", "motion": "glint", "motion_colour": Color("#FFFBEA"),
	},
	"beasts": {
		"name": "Thornmane Clans", "mood": "hide, carved bone and war paint",
		"tile": {"ground": Color("#2C1E12"), "light": false, "worst": Color("#3B2A1A"), "texture": "beasts/panel.webp", "accent": Color("#EADBB8")},
		"raised": {"ground": Color("#DCCDA9"), "light": true, "worst": Color("#BFAE87"), "texture": "beasts/raised.webp", "accent": Color("#A02A1C"), "quiet": true},
		"border": Color("#8A6A45"),
		"ink": [Color("#24160C"), Color("#4A3826"), Color("#5F5038")], "gold_ink": Color("#5F3300"), "dim": Color("#A39270"),
		"frame": "beasts/frame.png", "trim": "beasts/trim.png", "edge": "beasts/edge.png", "crest": "beasts/crest.png",
		"knot": "beasts/knot.png", "seal": "beasts/seal.png", "font": "beasts/display.ttf", "click": "ui_click_beasts", "cursor": "beasts/cursor.png", "motion": "ember", "motion_colour": Color("#FF7A2A"),
	},
	"candlewake": {
		"name": "Candlewake", "mood": "black iron, running tallow and candlelight",
		"tile": {"ground": Color("#121116"), "light": false, "worst": Color("#302927"), "texture": "candlewake/panel.webp", "accent": Color("#FFB648"),
			"under_glow": Color("#201E24")},
		"raised": {"ground": Color("#1F1D26"), "light": false, "worst": Color("#2F2C36"), "texture": "candlewake/raised.webp", "accent": Color("#FFB648"),
			"under_glow": Color("#262329"), "lit": Color(1.0, 0.72, 0.32, 0.05)},
		"border": Color("#6A6058"),
		"ink": [Color("#F1ECE0"), Color("#BDB6CF"), Color("#7E7896")],
		"frame": "candlewake/frame.png", "trim": "candlewake/trim.png", "edge": "candlewake/edge.png", "veil": "candlewake/veil.png",
		"glow": "candlewake/glow.png", "melt": true, "wax_lip": "candlewake/wax_lip.png", "wax_spill": "candlewake/wax_spill.png", "wax_foot": "candlewake/wax_foot.png", "wax_sag": "candlewake/wax_sag.png",
		"wax_drip": "candlewake/wax_drip.png", "wax_pool": "candlewake/wax_pool.png", "wax": Color("#E8D3A2"), "wax_shade": Color("#B98F58"), "wax_line": Color("#1A120A"),
		"tag": {"ground": Color("#DAD0B8"), "light": true, "worst": Color("#C4B99F"), "texture": "", "accent": Color("#8A4A12")},
		"tag_ink": [Color("#1F1A14"), Color("#473D30"), Color("#62574A")], "gold_ink": Color("#6A3A00"),
		"crest": "candlewake/crest.png", "knot": "candlewake/knot.png", "seal": "candlewake/seal.png", "font": "candlewake/display.ttf",
		"click": "ui_click_candlewake", "cursor": "candlewake/cursor.png",
	},
}

## Rows a tool may show in place of a faction's look, for a picture of an alternative (FactionSkin.set_trial). None now: the Crown
## the other way round (a blue field, vellum plaques) was pictured in round two and dropped when Alex chose the vellum panels.
const TRIALS := {}

const FACES := ["tile", "raised"]
## Every texture a look must have (the face textures are named inside the faces). "veil" is optional.
const TEXTURE_KEYS := ["frame", "trim", "edge", "crest", "knot", "seal"]
## Text colours a control may carry of its own.
const TEXT_NAMES: Array[StringName] = [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color",
	&"font_disabled_color", &"default_color", &"font_uneditable_color", &"font_placeholder_color"]
const ICON_NAMES: Array[StringName] = [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color", &"icon_focus_color", &"icon_hover_pressed_color",
	&"icon_disabled_color"]

static var trial := {}  # faction id -> the row of TRIALS shown in its place (tools only)
static var _textures := {}
static var _fonts := {}


## The pointer's hot spot in every look's cursor picture: the arrow's point, where the system's own arrow has it.
const CURSOR_HOT := Vector2(2, 2)
## What a look that does not melt may do for motion (SkinBox._motion draws them).
const MOTIONS := ["glint", "ember"]


static func has_look(faction_id: String) -> bool:
	return LOOKS.has(faction_id)


static func look(faction_id: String) -> Dictionary:
	if trial.has(faction_id) and LOOKS.has(faction_id) and TRIALS.has(trial[faction_id]):
		return TRIALS[trial[faction_id]]
	return LOOKS.get(faction_id, {})


## A look's face ("tile" or "raised"): {"ground", "light", "worst", "texture", "accent"}, or {} without a look.
static func face(faction_id: String, kind: String) -> Dictionary:
	return look(faction_id).get(kind, {})


## Whether the look's face of `kind` is a light one (read with dark ink).
static func is_light(faction_id: String, kind: String) -> bool:
	return bool(face(faction_id, kind).get("light", false))


## The texture of a look: a face's ("tile", "raised") or an ornament's ("frame", "crest", ...). Null when the look has none.
static func texture(faction_id: String, key: String) -> Texture2D:
	var l := look(faction_id)
	if key == "tag":
		return null  # a tag's face is flat
	var rel := String((l.get(key, {}) as Dictionary).get("texture", "")) if FACES.has(key) else String(l.get(key, ""))
	if rel.is_empty():
		return null
	var path := DIR + rel
	if not _textures.has(path):
		_textures[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[path]


## The look's display face for a title of `size`, or null (no look, no font, or the file is missing: titles then stay in the
## game's own font). It is spaced above and below so that a line of it is exactly as tall as a line of the game's font at that
## size (no row changes height), and it falls back to the game's font for any character it lacks (arrows, dots, symbols).
static func font(faction_id: String, size: int = 28) -> Font:
	var rel := String(look(faction_id).get("font", ""))
	if rel.is_empty():
		return null
	var path := DIR + rel
	var key := "%s@%d" % [path, size]
	if not _fonts.has(key):
		var file := load(path) as Font if ResourceLoader.exists(path) else null
		if file == null:
			_fonts[key] = null
		else:
			var base := UiFonts.title()
			var v := FontVariation.new()
			v.base_font = file
			v.fallbacks = [base]
			var want := base.get_height(size)
			for attempt in 4:  # heights are rounded by the text server: measure, correct, measure again
				var off := roundi(want - v.get_height(size))
				if off == 0:
					break
				var top := v.get_spacing(TextServer.SPACING_TOP)
				var bottom := v.get_spacing(TextServer.SPACING_BOTTOM)
				v.set_spacing(TextServer.SPACING_TOP, top + floori(off / 2.0))
				v.set_spacing(TextServer.SPACING_BOTTOM, bottom + ceili(off / 2.0))
			_fonts[key] = v
	return _fonts[key]


## Whether `c` is one of the interface's indigo neutrals (panel, raised panel, border and their hover, pressed and disabled
## shades): the only face colours a look repaints. Seat colours, state colours, gilt and greys are left alone.
static func is_neutral(c: Color) -> bool:
	return c.a > 0.0 and c.h > 0.645 and c.h < 0.705 and c.s > 0.22 and c.s < 0.55 and c.v < 0.6


static func is_gilt(c: Color) -> bool:
	var g := UiPalette.GILT
	return absf(c.r - g.r) < 0.02 and absf(c.g - g.g) < 0.02 and absf(c.b - g.b) < 0.02


## Which face a neutral colour is: "tile" for the panel's shades, "raised" for the raised panel's.
static func kind_of(c: Color) -> String:
	return "tile" if c.v < 0.2 else "raised"


## How a neutral's brightness stands to its own kind's colour: 1 for the face itself, above 1 for a hover, below for a disabled
## button. On a light face the same step goes the other way (a hover is a touch darker).
static func shade(faction_id: String, c: Color) -> float:
	var kind := kind_of(c)
	var s := c.v / (UiPalette.PANEL_BG.v if kind == "tile" else UiPalette.PANEL_RAISED.v)
	return 1.0 / s if is_light(faction_id, kind) else s


## A neutral face colour as the look paints it: the face's ground, shaded as `c` was against its own kind's colour. Anything that
## isn't a neutral comes back unchanged.
static func paint(faction_id: String, c: Color) -> Color:
	if not has_look(faction_id) or not is_neutral(c):
		return c
	var g: Color = face(faction_id, kind_of(c)).ground
	var s := shade(faction_id, c)
	return Color(clampf(g.r * s, 0.0, 1.0), clampf(g.g * s, 0.0, 1.0), clampf(g.b * s, 0.0, 1.0), c.a)


## A border colour as the look paints it on a face of `kind`: a neutral takes the look's border colour, gilt takes the face's
## accent, anything else (seat and state colours) comes back unchanged.
static func paint_edge(faction_id: String, c: Color, kind: String = "tile") -> Color:
	var l := look(faction_id)
	if l.is_empty():
		return c
	var to := c
	if is_gilt(c):
		to = face(faction_id, kind if FACES.has(kind) else "tile").accent
	elif is_neutral(c):
		to = l.border
	return Color(to.r, to.g, to.b, c.a)


## A text colour as it must be drawn on the look's face of `kind` so that it reads. On a dark face: unchanged (the game's own
## palette was made for dark panels). On a light face: the game's three greys become the look's three inks, and any other colour
## (gold, the state colours, a seat's colour) keeps its hue and is darkened until it stands TEXT_CONTRAST against the face's worst
## pixel. Alpha is kept.
static func ink(faction_id: String, kind: String, c: Color) -> Color:
	var f := face(faction_id, kind)
	if f.is_empty() or not bool(f.light):
		# Players, round 3 (Clans, t1): "disabled buttons dark on dark, unreadable": the game's violet grey sinks into brown hide
		if look(faction_id).has("dim") and c.is_equal_approx(UiPalette.TEXT_DISABLED):
			return look(faction_id).dim
		return c
	var inks: Array = look(faction_id).get("tag_ink" if kind == "tag" else "ink", look(faction_id).ink)
	var out: Color
	if is_gilt(c) and look(faction_id).has("gold_ink"):
		out = look(faction_id).gold_ink
	elif c.s < 0.3 or c.v < 0.25:
		var l := luminance(c)
		out = inks[0] if l > 0.6 or c.v < 0.25 else (inks[1] if l > 0.26 else inks[2])
	else:
		out = darkened_to(c, f.worst, TEXT_CONTRAST)
	return Color(out.r, out.g, out.b, c.a)


## `c` with its hue kept, made richer and darker step by step until it stands `ratio` against `ground`.
static func darkened_to(c: Color, ground: Color, ratio: float) -> Color:
	var s := maxf(c.s, 0.7)
	var v := c.v
	var out := Color.from_hsv(c.h, s, v)
	for i in 80:
		if contrast(out, ground) >= ratio:
			break
		v *= 0.95
		out = Color.from_hsv(c.h, s, v)
	return out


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
