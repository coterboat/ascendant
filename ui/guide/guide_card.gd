class_name GuideCard
extends PanelContainer
## 12-23 (docs/cloud-run-1223-firstgame.md): the guide's card in a guided first game: who speaks, one or two short sentences, how far
## along, and Why?, Skip and Stop the guide. It hangs where the first-game guide does (TableHud "guide", the top of the left column),
## never a modal. It knows nothing of the game: GuideHud fills it. Every word is FirstGameData's.

signal skip_pressed
signal stop_pressed
signal resume_pressed
signal why_pressed

const WIDTH := 400.0
const FACE := 52.0

var name_label: Label
var count_label: Label
var say_label: Label
var why_button: Button
var skip_button: Button
var stop_button: Button
var resume_button: Button
var _face: Control


func _init() -> void:
	name = "GuideCard"
	visible = false
	custom_minimum_size = Vector2(WIDTH, 0)
	var box := UiPalette.panel_style(12)
	box.border_color = UiPalette.GILT
	add_theme_stylebox_override("panel", box)
	_build()


## The step on the card: its sentence, the hover behind it, whether it can be skipped (an idle line can't) and whether Why? has a page.
func show_step(say: String, more: String, count: Dictionary, can_skip: bool, has_page: bool) -> void:
	_face.visible = true
	say_label.text = say
	say_label.visible = true
	count_label.text = String(FirstGameData.CARD.count).format(count)
	count_label.visible = true
	why_button.visible = has_page or not more.is_empty()
	why_button.tooltip_text = TooltipText.plain(FirstGameData.GUIDE_NAME, more + (" " + String(FirstGameData.CARD.why_tip) if has_page else ""))
	say_label.tooltip_text = why_button.tooltip_text if why_button.visible else ""
	skip_button.visible = can_skip
	stop_button.visible = true
	resume_button.visible = false
	visible = true


## The guide was stopped: one line, with the way back.
func show_stopped() -> void:
	_face.visible = false
	say_label.visible = false
	count_label.visible = false
	for b in [why_button, skip_button, stop_button]:
		b.visible = false
	resume_button.visible = true
	visible = true


func _build() -> void:
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	_face = NoticeMedallion.new({"id": "guide", "image": FirstGameData.GUIDE_IMAGE, "kind": "news"}, FACE, false)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_face)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	var head := HBoxContainer.new()
	head.name = "Head"
	column.add_child(head)
	name_label = _label("GuideName", UiPalette.TYPE_BODY, UiPalette.GILT)
	name_label.text = FirstGameData.GUIDE_NAME
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	count_label = _label("Count", UiPalette.TYPE_SMALL, UiPalette.TEXT_SECONDARY)
	head.add_child(count_label)
	say_label = _label("Say", 18, UiPalette.TEXT_PRIMARY)
	say_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say_label.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(say_label)
	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 14)
	column.add_child(buttons)
	why_button = _button(buttons, "WhyButton", "why", "", why_pressed)
	skip_button = _button(buttons, "SkipButton", "skip", "skip_tip", skip_pressed)
	resume_button = _button(buttons, "ResumeButton", "resume", "resume_tip", resume_pressed)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.add_child(gap)
	stop_button = _button(buttons, "StopButton", "stop", "stop_tip", stop_pressed)


func _button(parent: Control, node_name: String, word: String, tip: String, pressed_signal: Signal) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = String(FirstGameData.CARD[word])
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	b.add_theme_color_override("font_color", UiPalette.LINK)
	b.add_theme_color_override("font_hover_color", UiPalette.GILT)
	if not tip.is_empty():
		b.tooltip_text = TooltipText.plain(b.text, String(FirstGameData.CARD[tip]))
	b.pressed.connect(func(): pressed_signal.emit())
	parent.add_child(b)
	return b


func _label(node_name: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	return l
