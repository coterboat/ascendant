class_name HeraldPanel
extends Control
## 12-22 announcement panels (the owner: "a little modal pop up in the middle of the screen", old Total War style): the one reusable
## component. It shows a list of Herald panels one at a time over a light dim: a painted medallion or a portrait, a title, one or two
## short lines, "n of m" when there are several, and at most four buttons: Skip the rest, Read more (the Chronicle card with the
## detail), the panel's own action (Show me, Choose next) and Continue. Enter, Space and Esc are Continue.
##
## It knows nothing of the game: present(items) shows them, and the signals say what the player asked for. HeraldHud hosts it on the
## game screen. It is built from the interface's own boxes (UiPalette.panel_style, plain Buttons and Labels), so it wears whatever
## look the interface wears.
##
##   present(items)         show these panels, the first now ([] closes)
##   current() -> Dictionary, index, count()
##   advance()              Continue: the next panel, or close after the last
##   skip_rest()            close now; `skipped` says how many were not shown
##   shown(item)            a panel came up (its sound, its "told" mark)
##   action_requested(item) / read_more_requested(item)   the panel closes itself first
##   finished()             the last panel was closed, or the rest skipped

signal shown(item: Dictionary)
signal action_requested(item: Dictionary)
signal read_more_requested(item: Dictionary)
signal finished

const WIDTH := 680.0
const ART_PX := 132.0
const PORTRAIT_SIZE := Vector2(120, 160)
const NODE_ART_SIZE := Vector2(208, 132)
const DIM := 0.45
## A key pressed just before a panel came up (Space skipping the playback) is not its Continue.
const KEY_GUARD_MS := 250

var items: Array = []
var index := 0
var skipped := 0
var key_guard_ms := KEY_GUARD_MS
var frame: PanelContainer
var art_slot: CenterContainer
var count_label: Label
var title_label: Label
var lines_box: VBoxContainer
var skip_button: Button
var more_button: Button
var action_button: Button
var ok_button: Button
var _shown_at := 0
var folded := 0


func _init() -> void:
	name = "Herald"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func count() -> int:
	return items.size()


func current() -> Dictionary:
	return items[index] if index >= 0 and index < items.size() else {}


## `p_folded`: how many more there were, left to the Chronicle (HeraldHud.announce).
func present(p_items: Array, p_folded: int = 0) -> void:
	items = p_items.duplicate()
	folded = p_folded
	index = 0
	skipped = 0
	if items.is_empty():
		visible = false
		return
	visible = true
	_show_current()


func advance() -> void:
	if not visible:
		return
	index += 1
	if index >= items.size():
		_close()
		return
	_show_current()


func skip_rest() -> void:
	if not visible:
		return
	skipped = maxi(0, items.size() - index - 1)
	_close()


func _close() -> void:
	visible = false
	items = []
	index = 0
	finished.emit()


func _on_action() -> void:
	var it := current()
	_close()
	action_requested.emit(it)


func _on_more() -> void:
	var it := current()
	_close()
	read_more_requested.emit(it)


func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and handle_key(k.keycode):
		get_viewport().set_input_as_handled()  # the map under the panel never sees the key


## Enter, Space and Esc are Continue. True when the key was the panel's (even inside the guard, when it does nothing).
func handle_key(keycode: int) -> bool:
	if not visible or not [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE].has(keycode):
		return false
	if Time.get_ticks_msec() - _shown_at >= key_guard_ms:
		advance()
	return true


func _show_current() -> void:
	var it := current()
	_shown_at = Time.get_ticks_msec()
	for c in art_slot.get_children():
		art_slot.remove_child(c)
		c.queue_free()
	art_slot.add_child(_art(it))
	title_label.text = String(it.get("title", ""))
	for c in lines_box.get_children():
		lines_box.remove_child(c)
		c.queue_free()
	var shown_lines: Array = (it.get("lines", []) as Array).slice(0, Herald.MAX_LINES)
	for i in shown_lines.size():
		var l := Label.new()
		l.name = "Line%d" % (i + 1)
		l.text = String(shown_lines[i])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY if i == 0 else UiPalette.TEXT_SECONDARY)
		lines_box.add_child(l)
	var several := items.size() > 1
	var last := index == items.size() - 1
	count_label.visible = several or folded > 0
	count_label.text = ("%d of %d" % [index + 1, items.size()] if several else "") + (("" if not several else " · ") + "%d more in the Chronicle" % folded if last and folded > 0 else "")
	skip_button.visible = several and not last
	skip_button.text = "Skip the rest (%d)" % (items.size() - index - 1)
	more_button.visible = not String(it.get("chronicle", "")).is_empty()
	var action := String(it.get("action", ""))
	action_button.visible = not action.is_empty()
	action_button.text = String(it.get("action_text", ""))
	action_button.tooltip_text = TooltipText.plain(action_button.text, String(Herald.ACTION_HELP.get(action, "")) \
		+ (" The announcements after this one stay in the Chronicle." if not last else ""))
	ok_button.text = "Continue · Enter" if not last else "OK · Enter"
	shown.emit(it)


## The picture: the portrait the panel names (a new unit, a ruler), otherwise the event's painted medallion.
func _art(it: Dictionary) -> Control:
	var node := String(it.get("node", ""))
	if not node.is_empty():  # an Oath or a transformation: the picture its card wears on the research screen
		var art := PathArt.pick(node, String(it.get("faction", "")))
		if art.texture != null:
			return PathArt.rect(art.texture, NODE_ART_SIZE, String(art.kind) == "unit")
	var own_picture := Art.texture(String(it.get("picture", ""))) if not String(it.get("picture", "")).is_empty() else null
	if own_picture != null:  # the event's own painting (a landmark)
		return PathArt.rect(own_picture, NODE_ART_SIZE)
	var portrait: Dictionary = it.get("portrait", {})
	if portrait.has("unit"):
		return Art.portrait_card(String(portrait.unit), PORTRAIT_SIZE, String(portrait.get("faction", "")))
	if portrait.has("ruler"):
		return Art.ruler_card(String(portrait.ruler), String(portrait.get("name", "")), PORTRAIT_SIZE)
	return NoticeMedallion.new({"id": String(it.get("id", "")), "image": String(it.get("image", "")), "kind": String(it.get("kind", ""))},
		ART_PX, false)


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, DIM)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	frame = PanelContainer.new()
	frame.name = "Panel"
	frame.custom_minimum_size = Vector2(WIDTH, 0)
	var box := UiPalette.panel_style(22)
	box.border_color = UiPalette.GILT  # as the turn-start notice: news, not a dialog
	frame.add_theme_stylebox_override("panel", box)
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	frame.add_child(column)
	var body := HBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 20)
	column.add_child(body)
	art_slot = CenterContainer.new()
	art_slot.name = "Art"
	art_slot.custom_minimum_size = Vector2(ART_PX, ART_PX)
	body.add_child(art_slot)
	var text := VBoxContainer.new()
	text.name = "Text"
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 8)
	body.add_child(text)
	count_label = Label.new()
	count_label.name = "Count"
	count_label.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	count_label.add_theme_color_override("font_color", UiPalette.TEXT_SECONDARY)
	text.add_child(count_label)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_size_override("font_size", 26)
	title_label.add_theme_color_override("font_color", UiPalette.GILT)
	text.add_child(title_label)
	lines_box = VBoxContainer.new()
	lines_box.name = "Lines"
	lines_box.add_theme_constant_override("separation", 4)
	text.add_child(lines_box)
	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	skip_button = _button(row, "Skip", "Skip the rest", skip_rest, "Close this and the announcements after it. They all stay in the Chronicle.")
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	more_button = _button(row, "More", "Read more", _on_more, "Close this and open its card in the Chronicle, with every number.")
	action_button = _button(row, "Action", "Show me", _on_action, "")
	ok_button = _button(row, "Ok", "OK · Enter", advance, "Close this announcement. Enter, Space and Esc do the same.")
	ok_button.add_theme_color_override("font_color", UiPalette.GILT)


func _button(row: HBoxContainer, node_name: String, text: String, action: Callable, help: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 17)
	b.tooltip_text = TooltipText.plain(text, help) if not help.is_empty() else ""
	b.pressed.connect(func(): action.call())
	row.add_child(b)
	return b
