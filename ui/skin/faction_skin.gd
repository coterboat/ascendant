class_name FactionSkin
extends Node
## 12-22 faction looks (docs/cloud-run-1222-factionui.md): the one place that makes the interface a faction's. It runs as the `Skin`
## autoload; while none runs (tests, tools) the static calls do nothing and the interface is today's.
##
## Whose look: `source` (the game screen, while it is in the tree) answers skin_faction() every frame: the faction of the person at
## the controls, "" behind the handoff cover, on the title and setup screens and in watch mode. So a hot-seat game changes look with
## the seat, the cover between two players is neutral, and a look says nothing but whose turn it is (which the cover has just said).
##
## How: a look (SkinData) is applied in two ways, and both are undone when the look goes.
##   - The project theme's flat boxes (buttons, tooltips, dividers, the scroll bar) are swapped for SkinBox / SkinLine wrappers in the
##     project theme itself (_wear_theme), so every plain button on every layer follows.
##   - Every Control in the tree that carries its own flat box (the panels, cards, chips and tags the screens build by hand from
##     UiPalette) has that box wrapped where it stands, as it enters the tree and whenever its theme changes. The original is kept on
##     the control (meta "skin_<name>") and put back when the look goes. A control, or any parent of it, with the meta "skin_off"
##     is left alone (the new game screen's faction pickers, which each preview their faction's look: wear_preview).
## No size, margin or text colour changes (SkinBox). The switch is GameSettings.faction_looks (Settings: "Faction looks"), on by
## default; off, nothing here runs.

const BOX_NAMES: Array[StringName] = [&"panel", &"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus", &"read_only",
	&"tab_selected", &"tab_unselected", &"tab_hovered", &"grabber", &"grabber_highlight", &"grabber_pressed", &"scroll", &"separator"]
const OFF_META := &"skin_off"
## 12-23 (the play branch), three more marks a screen may leave for the look, all set before the control enters the tree:
##   "skin_no_foot" beside "skin_no_crest" on a panel: no wax hangs from its foot (a row of buttons stands right under it)
##   "skin_no_crest" on a panel or button: no crest (or lit flame) on its top edge (words stand where it would hang)
##   "skin_picture" on a button: its icon is a picture (a portrait), not a glyph, and is never re-inked
##   "skin_over" on a control, a BaseButton: the control's words lie over that button without being its children (a row whose
##               button fills it); they are inked for the button's face (its pressed one when it is pressed), not the panel's
const NO_CREST_META := &"skin_no_crest"
const NO_FOOT_META := &"skin_no_foot"
const PICTURE_META := &"skin_picture"
const OVER_META := &"skin_over"

static var current: FactionSkin = null
## Off: no look is ever applied (the settings panel sets it from GameSettings.faction_looks; tests may too).
static var enabled := true

var source: Node = null  # answers skin_faction() -> String
var faction := ""  # the look applied now ("" for today's interface)
var themes := {}  # faction id -> Theme (the project theme with that faction's boxes)
var _plain: Theme = null  # the project theme's own boxes, kept while a look wears it
var _busy := false  # dress() is at work: the theme changes it makes are its own
var _walking := false  # the whole tree is being dressed, parents before children
var still := false  # the reduced-motion setting: nothing of a look moves
const FLICKER_MS := 90  # how often an open panel's candlelight is drawn afresh
var _candlelit: Array = []  # the panels that carry lit candles (a melting look's crest)
var _next_flicker_ms := 0
var _moving: Array = []  # [control, until ms]: redrawn every frame until then (a panel melting into place, a falling drop)
var _next_drop_ms := 0
var _drop_on := 0  # the flat a drop is falling from


func _init() -> void:
	name = "Skin"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	_wear_theme("")  # the project theme outlives this node: leave it as it shipped
	if current == self:
		current = null


func _ready() -> void:
	enabled = GameSettings.load_from().faction_looks
	get_tree().node_added.connect(_on_node_added)


func _process(_delta: float) -> void:
	_move()
	var want := ""
	if enabled and source != null and is_instance_valid(source) and source.is_inside_tree():
		want = String(source.call(&"skin_faction"))
	if want != faction:
		apply(want)


## What moves in a melting look, and only then: the clock, the few controls being redrawn, and now and then a drop that forms under
## one panel on screen and falls. Nothing moves under the reduced-motion setting (Settings, Battles).
func _move() -> void:
	var now := Time.get_ticks_msec() if SkinBox.clock_override < 0 else SkinBox.clock_override
	SkinBox.clock_ms = now
	for i in range(_moving.size() - 1, -1, -1):
		var c = _moving[i][0]
		if is_instance_valid(c):
			(c as Control).queue_redraw()  # and once more as it ends, so it is left drawn in its finished state
		if not is_instance_valid(c) or now > int(_moving[i][1]):
			_moving.remove_at(i)
	if _drop_on != 0 and _moving.is_empty():
		SkinBox.live.erase(_drop_on)
		_drop_on = 0
	if not still and not faction.is_empty() and bool(SkinData.look(faction).get("melt", false)) and now >= _next_flicker_ms:
		_next_flicker_ms = now + FLICKER_MS  # 12-30: the candles over the open panels waver, and their light on the wax with them
		for i in range(_candlelit.size() - 1, -1, -1):
			if not is_instance_valid(_candlelit[i]):
				_candlelit.remove_at(i)
			elif (_candlelit[i] as Control).is_visible_in_tree():
				(_candlelit[i] as Control).queue_redraw()
	if still or faction.is_empty() or not bool(SkinData.look(faction).get("melt", false)) or now < _next_drop_ms:
		return
	_next_drop_ms = now + 2600 + randi() % 2600  # the look's own idle motion: not a game event, not a game's dice
	var panels: Array = []
	for p in get_tree().root.find_children("*", "PanelContainer", true, false):
		var c := p as Control
		if c.is_visible_in_tree() and c.size.x >= SkinData.TRIM_MIN.x and c.has_theme_stylebox_override(&"panel"):
			var box := c.get_theme_stylebox(&"panel")
			if box is SkinBox and (box as SkinBox).kind == "tile":
				panels.append(c)
	if panels.is_empty():
		return
	var on: Control = panels[randi() % panels.size()]
	_drop_on = (on.get_theme_stylebox(&"panel") as SkinBox).flat.get_instance_id()
	SkinBox.live[_drop_on] = {"x": randf(), "start": now}
	_moving.append([on, now + 1500])


# --- static shortcuts (what screens call) ---------------------------------------------------------

## The screen that says whose look to wear: anything with skin_faction() -> String. The game screen registers as it enters the tree.
static func set_source(node: Node) -> void:
	if current != null:
		current.source = node


static func clear_source(node: Node) -> void:
	if current != null and current.source == node:
		current.source = null
		current.apply("")


## The look on screen now ("" for today's interface, and always while no Skin node runs).
static func shown() -> String:
	return current.faction if current != null else ""


## The audio event a button press plays under the look on screen ("" for the game's own click).
static func click_event() -> String:
	return String(SkinData.look(shown()).get("click", ""))


## For pictures of an alternative only: shows `row` of SkinData.TRIALS in place of `faction_id`'s look ("" for its own again).
static func set_trial(faction_id: String, row: String) -> void:
	if row.is_empty():
		SkinData.trial.erase(faction_id)
	else:
		SkinData.trial[faction_id] = row
	if current != null:
		current.themes.erase(faction_id)
		current._wear_theme("")
		current.faction = ""  # the next frame puts the look on afresh


## For a screen that draws its own text, lines or marks in `_draw`: `colour` as it must be drawn where `item` stands under the look
## on screen (re-inked dark on a light face, unchanged anywhere else and with no look). Labels and buttons need none of this.
static func ink_here(item: CanvasItem, colour: Color) -> Color:
	if current == null or current.faction.is_empty() or not item is Control:
		return colour
	return SkinData.ink(current.faction, current.face_under(item), colour)


## Switches every look on or off at once (Settings). Off puts today's interface back on the next frame.
static func set_enabled(on: bool) -> void:
	enabled = on


const PREVIEW_BOXES := {&"font_color": &"normal", &"font_hover_color": &"hover", &"font_pressed_color": &"pressed", &"font_focus_color": &"normal",
	&"font_hover_pressed_color": &"hover_pressed"}


## Shows a faction's look on one button, whatever look is on screen (the new game screen's faction pickers, before any game): its
## normal, hover and pressed boxes become the theme's buttons as `faction_id` draws them. "" or a faction without a look, or looks
## switched off, gives the button back its own boxes. The button is marked "skin_off", so the layer itself leaves it alone.
static func wear_preview(button: Control, faction_id: String) -> void:
	button.set_meta(OFF_META, true)
	var base := ThemeDB.get_project_theme()
	for box_name in [&"hover", &"pressed", &"hover_pressed", &"normal"]:  # normal last: the inks below then read every state's own box
		var flat := SkinBox.flat_of(base.get_stylebox(box_name, &"Button")) if base != null else null
		if enabled and flat != null and SkinData.has_look(faction_id):
			button.add_theme_stylebox_override(box_name, SkinBox.wrap(flat, faction_id))
			for colour_name in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:  # the seat's colour, inked for the face
				var kept: Dictionary = button.get_meta(&"skin_preview_ink", {})
				if not kept.has(colour_name) and button.has_theme_color_override(colour_name):
					kept[colour_name] = button.get_theme_color(colour_name)
					button.set_meta(&"skin_preview_ink", kept)
				if kept.has(colour_name):
					# each state's text on its own box: the Crown's held-down box is vellum while its button is blue (players, round 1:
					# "white on parchment, barely readable" in the open picker)
					var on := button.get_theme_stylebox(PREVIEW_BOXES[colour_name])
					button.add_theme_color_override(colour_name, SkinData.ink(faction_id, (on as SkinBox).kind if on is SkinBox else "raised", kept[colour_name]))
		elif button.has_theme_stylebox_override(box_name):
			button.remove_theme_stylebox_override(box_name)
			var kept: Dictionary = button.get_meta(&"skin_preview_ink", {})
			for colour_name in kept:
				button.add_theme_color_override(colour_name, kept[colour_name])


# --- applying a look ------------------------------------------------------------------------------

## Makes the whole interface `faction_id`'s ("" or a faction without a look: today's interface).
func apply(faction_id: String) -> void:
	faction = faction_id if SkinData.has_look(faction_id) else ""
	still = bool(BattleFx.settings().get("reduced_motion", false))
	SkinBox.still = still
	# the pointer wears the look too: the same arrow and hot spot, in the look's material (the system's own on neutral screens)
	Input.set_custom_mouse_cursor(SkinData.texture(faction, "cursor") if not faction.is_empty() else null, Input.CURSOR_ARROW, SkinData.CURSOR_HOT)
	_wear_theme(faction)
	if is_inside_tree():
		_walk(get_tree().root)


## The project theme as a faction draws it (null for today's: the project theme as it ships).
func theme_for(faction_id: String) -> Theme:
	if not SkinData.has_look(faction_id):
		return null
	if not themes.has(faction_id):
		themes[faction_id] = build_theme(_plain_theme(), faction_id)
	return themes[faction_id]


## The project theme's boxes are swapped where they stand, in the project theme itself: it is the one theme every control falls
## back to, whatever layer or window it is on (a theme set on the root window does not reach through a CanvasLayer, where the game
## keeps its menus and reports). The boxes it shipped with are kept in `_plain` and put back when the look goes.
func _wear_theme(faction_id: String) -> void:
	var live := ThemeDB.get_project_theme()
	if live == null:
		return
	var plain := _plain_theme()
	var worn := theme_for(faction_id)
	var from := worn if worn != null else plain
	# Boxes and colours the look has and the shipped theme has not (sliders, drop-down lists) are taken out again when it goes.
	for other in themes.values() + [plain]:
		for type in (other as Theme).get_stylebox_type_list():
			for box_name in (other as Theme).get_stylebox_list(type):
				if not from.has_stylebox(box_name, type):
					if live.has_stylebox(box_name, type):
						live.clear_stylebox(box_name, type)
				elif not live.has_stylebox(box_name, type) or live.get_stylebox(box_name, type) != from.get_stylebox(box_name, type):
					live.set_stylebox(box_name, type, from.get_stylebox(box_name, type))
		for type in (other as Theme).get_color_type_list():
			for colour_name in (other as Theme).get_color_list(type):
				if not from.has_color(colour_name, type):
					if live.has_color(colour_name, type):
						live.clear_color(colour_name, type)
				elif not live.has_color(colour_name, type) or live.get_color(colour_name, type) != from.get_color(colour_name, type):
					live.set_color(colour_name, type, from.get_color(colour_name, type))


## The project theme's boxes as they shipped (a copy taken before any look touched it).
func _plain_theme() -> Theme:
	if _plain == null:
		_plain = Theme.new()
		var live := ThemeDB.get_project_theme()
		if live != null:
			_plain.merge_with(live)
	return _plain


## A copy of `base` with every flat box and line a look touches wrapped for `faction_id`.
static func build_theme(base: Theme, faction_id: String) -> Theme:
	var out := Theme.new()
	if base == null:
		return out
	out.merge_with(base)
	for type in base.get_stylebox_type_list():
		for box_name in base.get_stylebox_list(type):
			var box := base.get_stylebox(box_name, type)
			if box is StyleBoxFlat and SkinBox.wants(box):
				# a hover box's words start at its very top, where a crest hung over them ("[seal]elects the next idle army": players, round 2)
				out.set_stylebox(box_name, type, SkinBox.wrap(box, faction_id, true, "tile", "plain" if String(type).begins_with("Tooltip") else ""))
			elif box is StyleBoxLine and SkinData.is_neutral((box as StyleBoxLine).color):
				out.set_stylebox(box_name, type, SkinLine.wrap(box, faction_id))
	# What the shipped theme leaves to the engine's grey: a slider's track and fill, and the list a drop-down opens. They take the
	# engine's own boxes (so their sizes are the engine's) in the look's colours.
	var engine := ThemeDB.get_default_theme()
	var l := SkinData.look(faction_id)
	var tile: Dictionary = l.tile
	var raised: Dictionary = l.raised
	var dark := "raised" if bool(tile.light) and not bool(raised.light) else "tile"  # the list keeps the engine's light ticks: a dark face
	var list: Dictionary = l[dark]
	for item in [["slider", "HSlider", raised.ground], ["grabber_area", "HSlider", tile.accent], ["grabber_area_highlight", "HSlider", tile.accent],
			["panel", "PopupMenu", list.ground], ["hover", "PopupMenu", (list.ground as Color).lightened(0.16)]]:
		var flat := engine.get_stylebox(item[0], item[1]).duplicate() as StyleBoxFlat if engine != null and engine.has_stylebox(item[0], item[1]) else null
		if flat != null:
			flat.bg_color = item[2]
			flat.border_color = l.border
			if item[1] == "PopupMenu" and item[0] == "panel":
				flat.set_border_width_all(2)
			out.set_stylebox(item[0], item[1], flat)
	# The Codex's list of entries had no box of its own: brown ink on the engine's grey (players, round 1: "barely readable").
	for item in [["panel", list.ground], ["selected", (list.ground as Color).lightened(0.2)], ["selected_focus", (list.ground as Color).lightened(0.2)],
			["hovered", (list.ground as Color).lightened(0.1)]]:
		var row := engine.get_stylebox(item[0], "ItemList").duplicate() as StyleBoxFlat if engine != null and engine.has_stylebox(item[0], "ItemList") else null
		if row != null:
			row.bg_color = item[1]
			out.set_stylebox(item[0], "ItemList", row)
	for colour in [["font_color", UiPalette.TEXT_PRIMARY], ["font_hover_color", UiPalette.TEXT_PRIMARY], ["font_disabled_color", UiPalette.TEXT_DISABLED],
			["font_separator_color", UiPalette.TEXT_SECONDARY], ["font_accelerator_color", UiPalette.TEXT_SECONDARY]]:
		out.set_color(colour[0], "PopupMenu", SkinData.ink(faction_id, dark, colour[1]))
	for state in ["normal", "read_only"]:
		var field := engine.get_stylebox(state, "LineEdit").duplicate() as StyleBoxFlat if engine != null and engine.has_stylebox(state, "LineEdit") else null
		if field != null and not base.has_stylebox(state, "LineEdit"):
			field.bg_color = list.ground
			out.set_stylebox(state, "LineEdit", field)
	for colour in [["font_color", UiPalette.TEXT_PRIMARY], ["font_hovered_color", UiPalette.TEXT_PRIMARY], ["font_selected_color", UiPalette.GILT]]:
		out.set_color(colour[0], "ItemList", SkinData.ink(faction_id, dark, colour[1]))
	return out


## A melting look's buttons answer the hand: a flame wavers on the one under the pointer, and one just let go stays squashed a
## moment and recovers. Hooked on every button; they do nothing in any other look or under the reduced-motion setting.
func _hook_button(b: BaseButton) -> void:
	if b.has_meta(&"skin_hooked"):
		return
	b.set_meta(&"skin_hooked", true)
	b.mouse_entered.connect(_on_button_warm.bind(b, true))
	b.mouse_exited.connect(_on_button_warm.bind(b, false))
	b.button_up.connect(_on_button_let_go.bind(b))
	b.toggled.connect(func(_on: bool): _redress_words(b))


## For a screen that holds a toggle down without its signal (set_pressed_no_signal): the words on it are read afresh.
static func reread(b: BaseButton) -> void:
	if current != null:
		current._redress_words(b)


## The words standing on a toggle are read against the box of its new state.
func _redress_words(b: BaseButton) -> void:
	if not is_instance_valid(b) or b.get_child_count() == 0 or _is_off(b):
		return
	_busy = true
	for child in b.find_children("*", "Control", true, false):
		if not _is_off(child):
			_dress_text(child)
	_busy = false


## The look on now has something that moves (a melting look, or one with a "motion") and the player has not asked for stillness.
func _melting() -> bool:
	return not still and not faction.is_empty() and (bool(SkinData.look(faction).get("melt", false)) or SkinData.look(faction).has("motion"))


func _on_button_warm(b: BaseButton, on: bool) -> void:
	if not is_instance_valid(b):
		return
	for i in range(_moving.size() - 1, -1, -1):
		if _moving[i][0] == b:
			_moving.remove_at(i)
	if on and _melting():
		_moving.append([b, SkinBox.clock_ms + 600000])
	b.queue_redraw()


func _on_button_let_go(b: BaseButton) -> void:
	if not _melting() or not is_instance_valid(b):
		return
	# whichever of its boxes is drawn next (the pointer is usually still on it)
	for state in [&"normal", &"hover", &"pressed"]:
		var box := b.get_theme_stylebox(state)
		if box is SkinBox:
			SkinBox.released[(box as SkinBox).flat.get_instance_id()] = SkinBox.clock_ms
	_moving.append([b, SkinBox.clock_ms + 750])


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_hook_button(node)
	if node is Control:
		if not node.theme_changed.is_connected(_on_theme_changed):
			node.theme_changed.connect(_on_theme_changed.bind(node))
		if not faction.is_empty():
			dress(node)


func _on_theme_changed(c: Control) -> void:
	if not faction.is_empty() and not _busy and is_instance_valid(c) and c.is_inside_tree():
		dress(c)


func _walk(node: Node) -> void:
	_walking = true
	_walk_in(node)
	_walking = false


func _walk_in(node: Node) -> void:
	if node is BaseButton:
		_hook_button(node)
	if node is Control:
		if not node.theme_changed.is_connected(_on_theme_changed):
			node.theme_changed.connect(_on_theme_changed.bind(node))
		dress(node)
		(node as Control).queue_redraw()  # a screen that draws for itself draws again for the new look (ink_here)
	for child in node.get_children(true):
		_walk_in(child)


## Puts `c` into the look on screen, or back as its screen made it when there is none: its own flat boxes, then the colours of
## its text for the face it stands on, then its title font.
func dress(c: Control) -> void:
	if _is_off(c):
		return
	_busy = true
	var was := String(c.get_meta(&"skin_kind", ""))
	_dress_boxes(c)
	_dress_text(c)
	_dress_font(c)
	var now := own_face(c)
	if now != was:
		if now.is_empty():
			c.remove_meta(&"skin_kind")
		else:
			c.set_meta(&"skin_kind", now)
		if not _walking:  # its face changed under its children: their text is read against it
			for child in c.find_children("*", "Control", true, false):
				if not _is_off(child):
					_dress_text(child)
	_busy = false


func _dress_boxes(c: Control) -> void:
	var off := faction.is_empty()
	# A button standing on a card of its own face, where the look asks for quiet (SkinData "quiet"): no plaque inside a plaque.
	var hush := false
	if not off and c is BaseButton and not (c is Button and (c as Button).flat):
		var under := face_under(c.get_parent())
		hush = SkinData.FACES.has(under) and bool(SkinData.face(faction, under).get("quiet", false))
	var lent: Array = c.get_meta(&"skin_lent", [])  # boxes this layer put on a plain button to quiet it: taken off again
	for box_name in BOX_NAMES:
		var key := StringName("skin_" + box_name)
		if lent.has(box_name) and (off or not hush) and c.has_theme_stylebox_override(box_name) and c.get_theme_stylebox(box_name) is SkinBox:
			c.remove_theme_stylebox_override(box_name)
			lent.erase(box_name)
			if c.has_meta(key):
				c.remove_meta(key)
		if not c.has_theme_stylebox_override(box_name):
			if c.has_meta(key):
				c.remove_meta(key)
			if hush and [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"].has(box_name):
				var plain := c.get_theme_stylebox(box_name)
				if plain is SkinBox and (plain as SkinBox).kind == "raised":
					var own := SkinBox.wrap((plain as SkinBox).flat, faction, false, "raised")
					own.quiet = true
					c.add_theme_stylebox_override(box_name, own)
					lent.append(box_name)
			continue
		var box := c.get_theme_stylebox(box_name)
		if box is SkinBox:
			var worn := box as SkinBox
			if off and not lent.has(box_name):
				c.remove_meta(key)
				c.add_theme_stylebox_override(box_name, worn.flat)
			elif worn.faction != faction and not off:
				var again := SkinBox.wrap(worn.flat, faction, worn.edged, worn.ground, worn.role)
				again.quiet = hush and again.kind == "raised"
				c.add_theme_stylebox_override(box_name, again)
			elif worn.quiet != (hush and worn.kind == "raised"):
				worn.quiet = hush and worn.kind == "raised"
				worn.emit_changed()
		elif box is StyleBoxFlat and not off and SkinBox.wants(box):
			c.set_meta(key, box)
			# A text tag (a Label with a box) gets the face but no edge ornament: its letters fill the box. A box with no face of its
			# own (an outline) takes the accent of the face it stands on. The end-turn seal is the look's showpiece.
			var role := "seal" if box_name == &"panel" and c.name == &"Seal" else ""
			if role.is_empty() and c is BaseButton and not c.has_meta(NO_CREST_META):
				role = "button"  # no wax hangs from its foot: the next line of words stands right under it (players, rounds 1 and 2)
			if role.is_empty() and c.has_meta(NO_CREST_META):
				role = "bare" if c.has_meta(NO_FOOT_META) else "plain"  # 12-23: a panel whose own title runs across the middle of its top edge hangs no crest there
			var fresh := SkinBox.wrap(box, faction, not (c is Label or c is RichTextLabel), face_under(c.get_parent()), role)
			fresh.quiet = hush and fresh.kind == "raised"
			c.add_theme_stylebox_override(box_name, fresh)
			if box_name == &"panel" and fresh.kind == "tile":
				if not c.visibility_changed.is_connected(_on_panel_shown):
					c.visibility_changed.connect(_on_panel_shown.bind(c))
				if not _walking:
					_on_panel_shown(c)
	if lent.is_empty():
		if c.has_meta(&"skin_lent"):
			c.remove_meta(&"skin_lent")
	else:
		c.set_meta(&"skin_lent", lent)


## A panel that has just come on screen, in a melting look: its wax runs down into place (SkinBox.born_ms), over two thirds of a
## second. Nothing under the reduced-motion setting, and nothing in any other look.
func _on_panel_shown(c: Control) -> void:
	if not _melting() or not is_instance_valid(c) or not c.is_visible_in_tree():
		return
	var box := c.get_theme_stylebox(&"panel") if c.has_theme_stylebox_override(&"panel") else null
	if box is SkinBox and (box as SkinBox).kind == "tile":
		(box as SkinBox).born_ms = Time.get_ticks_msec() if SkinBox.clock_override < 0 else SkinBox.clock_override
		_moving.append([c, (box as SkinBox).born_ms + SkinBox.melt_ms + 100])
		if not _candlelit.has(c) and (box as SkinBox).has_crest(Rect2(Vector2.ZERO, c.size)):
			_candlelit.append(c)


## The face `n` itself draws: "tile" or "raised" for a look's face, "other" for an opaque box that is nobody's (a seat-coloured
## chip: text on it is left alone), "" when it draws none.
func own_face(n: Node) -> String:
	if not faction.is_empty() and (n is ItemList or (n is LineEdit and not n.has_theme_stylebox_override(&"normal"))):
		return "other"  # build_theme gives a list and a text field their own dark box and light text
	if n is Control:
		var c := n as Control
		# a toggle that is held down stands on its pressed box, and so does the word on it (players, round 1: the battle's "Why" tab)
		for box_name in [&"panel", &"pressed" if c is BaseButton and (c as BaseButton).toggle_mode and (c as BaseButton).button_pressed else &"normal"]:
			if c.has_theme_stylebox_override(box_name):
				var box := c.get_theme_stylebox(box_name)
				if box is SkinBox:
					if not (box as SkinBox).kind.is_empty():
						return (box as SkinBox).kind
				elif box is StyleBoxFlat and (box as StyleBoxFlat).draw_center and (box as StyleBoxFlat).bg_color.a > 0.5:
					return "other"
		if (c is BaseButton and not (c is Button and (c as Button).flat)) or c is LineEdit:
			var plain := c.get_theme_stylebox(&"normal")
			if plain is SkinBox and not (plain as SkinBox).kind.is_empty():
				return (plain as SkinBox).kind
	elif n is PopupPanel:  # a tooltip
		var panel := (n as PopupPanel).get_theme_stylebox(&"panel")
		if panel is SkinBox:
			return (panel as SkinBox).kind
	return ""


## The face text in `n` stands on: its own, else its nearest parent's. "" over the map or anything else that is no face.
func face_under(n: Node) -> String:
	var at := n
	while at != null:
		if at.has_meta(OVER_META):
			var over = at.get_meta(OVER_META)
			if over is BaseButton and is_instance_valid(over):
				var box := (over as BaseButton).get_theme_stylebox(&"pressed" if (over as BaseButton).button_pressed else &"normal")
				if box is SkinBox and not (box as SkinBox).kind.is_empty():
					return (box as SkinBox).kind
		var kind := own_face(at)
		if not kind.is_empty():
			return kind
		if at is CanvasLayer or (at is Window and not at is PopupPanel):
			return ""
		at = at.get_parent()
	return ""


## The colours of `c`'s text and icons for the face it stands on (SkinData.ink): on a light face they are re-inked dark, anywhere
## else they are the screen's own. What the screen set is kept in the meta "skin_ink" and put back when the look or the face goes.
func _dress_text(c: Control) -> void:
	var kept: Dictionary = c.get_meta(&"skin_ink", {})
	var under := "" if faction.is_empty() else face_under(c)
	var states := c is BaseButton and not faction.is_empty()  # a button's text stands on a different box in each state
	if not states and not SkinData.is_light(faction, under) and kept.is_empty():
		return
	var outlined := c.get_theme_constant(&"outline_size") > 0  # outlined text is made to sit on a picture: it keeps its colours
	for colour_name in SkinData.TEXT_NAMES + SkinData.ICON_NAMES:
		if SkinData.ICON_NAMES.has(colour_name) and c.has_meta(PICTURE_META):
			continue
		var kind := _state_face(c, colour_name, under) if states else under
		var light := SkinData.is_light(faction, kind) and not outlined
		var has := c.has_theme_color_override(colour_name)
		var entry: Dictionary = kept.get(colour_name, {})
		var own = null  # the colour the screen itself set, or null for none
		if has and not (not entry.is_empty() and c.get_theme_color(colour_name).is_equal_approx(entry.set)):
			own = c.get_theme_color(colour_name)
		elif not entry.is_empty():
			own = entry.own
		if not light:
			if not entry.is_empty():
				if own == null:
					c.remove_theme_color_override(colour_name)
				else:
					c.add_theme_color_override(colour_name, own)
				kept.erase(colour_name)
			continue
		var base: Color
		if own != null:
			base = own
		elif not entry.is_empty():
			base = entry.base
		elif c.has_theme_color(colour_name):
			base = c.get_theme_color(colour_name)
		else:
			continue
		var inked := SkinData.ink(faction, kind, base)
		if inked.is_equal_approx(base) and own == null and entry.is_empty():
			continue
		c.add_theme_color_override(colour_name, inked)
		kept[colour_name] = {"own": own, "base": base, "set": inked}
	if kept.is_empty():
		if c.has_meta(&"skin_ink"):
			c.remove_meta(&"skin_ink")
	else:
		c.set_meta(&"skin_ink", kept)


## The face a button's text of `colour_name` stands on: the box of that colour's state (a pressed tab may be a panel's colour
## while the same tab unpressed is a raised one), or the face under the button when that state draws none.
func _state_face(c: Control, colour_name: StringName, under: String) -> String:
	var text := String(colour_name)
	var state := &"normal"
	if text.contains("hover_pressed"):
		state = &"hover_pressed"
	elif text.contains("hover"):
		state = &"hover"
	elif text.contains("pressed"):
		state = &"pressed"
	elif text.contains("disabled"):
		state = &"disabled"
	if c is Button and (c as Button).flat and (state == &"normal" or state == &"disabled"):
		return face_under(c.get_parent())  # a flat button draws no box until the pointer is on it
	var box := c.get_theme_stylebox(state)
	if box is SkinBox:
		return (box as SkinBox).kind if not (box as SkinBox).kind.is_empty() else face_under(c.get_parent())
	if box is StyleBoxFlat and (box as StyleBoxFlat).draw_center and (box as StyleBoxFlat).bg_color.a > 0.5:
		return "other"
	return face_under(c.get_parent())


## A title (text of TITLE_SIZE or more, in the game's own font) is set in the look's display face; its size is the screen's.
func _dress_font(c: Control) -> void:
	if not (c is Label or c is Button):
		return
	var ours := c.has_meta(&"skin_font")
	if ours and c.get_theme_font(&"font") != c.get_meta(&"skin_font"):
		c.remove_meta(&"skin_font")  # the screen gave it a font of its own since: that stands
		ours = false
	if c.has_theme_font_override(&"font") and not ours:
		return
	var size := c.get_theme_font_size(&"font_size")
	var want: Font = SkinData.font(faction, size) if size >= SkinData.TITLE_SIZE else null
	if want == null:
		if ours:
			c.remove_theme_font_override(&"font")
			c.remove_meta(&"skin_font")
	elif not ours or c.get_meta(&"skin_font") != want:
		c.add_theme_font_override(&"font", want)
		c.set_meta(&"skin_font", want)


static func _is_off(c: Node) -> bool:
	var n := c
	while n != null:
		if bool(n.get_meta(OFF_META, false)):
			return true
		n = n.get_parent()
	return false
