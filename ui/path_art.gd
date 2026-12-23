class_name PathArt
extends RefCounted
## 12-22 (the owner, looking at the research screen: "It'd be cool to have art for the Ascension paths too. Maybe we could use what we
## have for concept art."): the picture of each node of a path, and of the path itself. Only art that exists and that the owner made
## or accepted; nothing is generated here. One lookup, so the research screen's cards and the announcement panels show the same
## picture for the same thing.
##
## Where a node's picture comes from, first hit wins (source() names it, for the log's table and the tests):
##   "cut"       assets/ui/paths/<node id>.webp: cut from the canon concept art (assets/ui/paths/README.md lists each source)
##   "unit"      a transformation: the portrait of the unit it brings, else of the troop it changes (its transformed look)
##               an Oath: the transformed look of the troop its transformation changes
##               a node that improves a unit: that unit's portrait
##   "plate"     a node that makes a terrain pay: the terrain's codex plate
##   ""          a gap: no fitting approved art. The card shows the faction's crest (Art.banner) until there is some.
## The path's own picture: assets/ui/paths/path_<faction id>.webp, else the codex plate "path_<faction id>", else none.

const DIR := "res://assets/ui/paths/"
## Nodes whose effect names no unit or terrain the lookup can read, and the approved picture that fits: ["unit", unit type id] or
## ["plate", codex key]. Adding a picture for a node is a line here, or a file in DIR.
const NAMED := {
	"beasts_forest_stride": ["plate", "terrain_forest"],  # the forest road
	"wake_sitting_up_early": ["plate", "the_wake"],  # the Wake-Line
	"wake_brighter_flare": ["unit", "hundred_wick"],  # the Hundred-Wick's Flare
}


static func cut_path(id: String) -> String:
	var p := "%s%s.webp" % [DIR, id]
	return p if ResourceLoader.exists(p) else ""


## {"kind": "cut" | "unit" | "plate" | "", "texture": Texture2D or null, "what": words for the log}.
static func pick(node_id: String, faction_id: String) -> Dictionary:
	var cut := cut_path(node_id)
	if not cut.is_empty():
		return {"kind": "cut", "texture": Art.texture(cut), "what": "concept art (%s)" % cut.get_file()}
	var fx := AscensionRules.node_effects(node_id)
	var kind := AscensionRules.node_kind(node_id)
	var trans := node_id
	if AscensionRules.is_oath(node_id):
		trans = String(AscensionRules.branch_data(String(AscensionRules.node_data(node_id).get("branch", ""))).get("transformation", ""))
	if kind == PathData.TRANSFORMATION or AscensionRules.is_oath(node_id):
		var tfx := AscensionRules.node_effects(trans)
		var tries := []
		if kind == PathData.TRANSFORMATION and not String(tfx.get("new_unit", "")).is_empty():
			tries.append([Art.portrait(String(tfx.new_unit), faction_id), "portrait of %s" % String(AscensionRules.new_unit_data(String(tfx.new_unit)).get("name", ""))])
		for type_id in tfx.get("rename", {}):
			tries.append([Art.variant_portrait(String(type_id), faction_id, trans), "portrait of %s" % String(tfx.rename[type_id])])
		for t in tries:
			if t[0] != null:
				return {"kind": "unit", "texture": t[0], "what": String(t[1])}
		return {"kind": "", "texture": null, "what": "gap"}
	if NAMED.has(node_id):
		var named: Array = NAMED[node_id]
		var ntex: Texture2D = Art.portrait(String(named[1]), faction_id) if String(named[0]) == "unit" else Art.codex_plate(String(named[1]))
		if ntex != null:
			return {"kind": String(named[0]), "texture": ntex, "what": "%s (%s)" % ["portrait" if String(named[0]) == "unit" else "codex plate", String(named[1])]}
	for type_id in fx.get("unit", {}):
		var tex := Art.portrait(String(type_id), faction_id)
		if tex != null:
			return {"kind": "unit", "texture": tex, "what": "portrait of %s" % AscensionRules.base_unit_name(faction_id, String(type_id))}
	for terrain in fx.get("income_terrain", {}):
		var plate := Art.codex_plate("terrain_%s" % String(terrain))
		if plate != null:
			return {"kind": "plate", "texture": plate, "what": "codex plate (%s)" % String(terrain)}
	return {"kind": "", "texture": null, "what": "gap"}


static func texture(node_id: String, faction_id: String) -> Texture2D:
	return pick(node_id, faction_id).texture


static func source(node_id: String, faction_id: String) -> String:
	return String(pick(node_id, faction_id).kind)


## The path's own picture (a wide strip), or null.
static func header(faction_id: String) -> Texture2D:
	var cut := cut_path("path_%s" % faction_id)
	if not cut.is_empty():
		return Art.texture(cut)
	return Art.codex_plate("path_%s" % faction_id)


## A picture filling a box of `size`, cropped to cover it (never squashed), with a thin frame. `focus_top` keeps the top of a tall
## portrait (the face) when the box is wider than the art.
static func rect(tex: Texture2D, size: Vector2, focus_top: bool = false) -> Control:
	var frame := PanelContainer.new()
	frame.name = "Picture"
	frame.custom_minimum_size = size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	var box := StyleBoxFlat.new()
	box.bg_color = UiPalette.PANEL_BG
	box.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", box)
	frame.set_meta(&"skin_off", true)  # a picture's mount, not a panel: the faction looks leave it alone
	var shown := tex
	if focus_top and tex != null and tex.get_height() > 0 and size.y > 0 and float(tex.get_width()) / tex.get_height() < size.x / size.y:
		var at := AtlasTexture.new()  # the top slice of a tall portrait, as wide as the box wants
		at.atlas = tex
		var h := tex.get_width() * size.y / size.x
		at.region = Rect2(0, tex.get_height() * 0.06, tex.get_width(), h)
		shown = at
	var pic := TextureRect.new()
	pic.name = "Art"
	pic.texture = shown
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	return frame
