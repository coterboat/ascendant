class_name GuideFarewell
extends Control
## 12-23: the card at the end of a guided first game: how it went, what each faction does differently, and a button to start a full game
## as any of them (or another faction's own first lesson, where there is one). It comes over the victory screen, which "See the results"
## shows. Every word is FirstGameData.FAREWELL's.

signal play_requested(faction_id: String)
signal lesson_requested(scenario: String)
signal title_requested

var head_label: Label
var ask_label: Label
var factions_row: HBoxContainer
var again_button: Button
var results_button: Button
var title_button: Button
var play_buttons := {}  # faction id -> its Play button
var lesson_buttons := {}  # faction id -> its first lesson, where there is one
var _scenario := ""


func _init() -> void:
	name = "GuideFarewell"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var frame := PanelContainer.new()
	frame.name = "Panel"
	var box := UiPalette.panel_style(26)
	box.border_color = UiPalette.GILT
	frame.add_theme_stylebox_override("panel", box)
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 16)
	frame.add_child(column)
	head_label = _label(column, "Head", 28, UiPalette.GILT)
	ask_label = _label(column, "Ask", 19, UiPalette.TEXT_PRIMARY)
	ask_label.text = String(FirstGameData.FAREWELL.head)
	factions_row = HBoxContainer.new()
	factions_row.name = "Factions"
	factions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	factions_row.add_theme_constant_override("separation", 18)
	column.add_child(factions_row)
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	column.add_child(foot)
	again_button = _button(foot, "AgainButton", String(FirstGameData.FAREWELL.again))
	again_button.pressed.connect(func(): lesson_requested.emit(_scenario))
	results_button = _button(foot, "ResultsButton", String(FirstGameData.FAREWELL.results))
	results_button.pressed.connect(func(): visible = false)
	title_button = _button(foot, "TitleButton", String(FirstGameData.FAREWELL.title))
	title_button.pressed.connect(func(): title_requested.emit())


func show_for(scenario: String, won: bool, names: Dictionary) -> void:
	_scenario = scenario
	head_label.text = String(FirstGameData.FAREWELL.won if won else FirstGameData.FAREWELL.lost).format(names)
	for c in factions_row.get_children():
		factions_row.remove_child(c)
		c.queue_free()
	play_buttons = {}
	lesson_buttons = {}
	for fid in FirstGameData.FAREWELL.factions:
		factions_row.add_child(_faction(String(fid)))
	visible = true


func _faction(fid: String) -> Control:
	var name_text := String(FactionData.row(fid).get("name", fid))
	var column := VBoxContainer.new()
	column.name = "Faction_%s" % fid
	column.custom_minimum_size = Vector2(270, 0)
	column.add_theme_constant_override("separation", 8)
	var banner := Art.banner_card(fid, 150.0)
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(banner)
	_label(column, "Name", 20, UiPalette.GILT).text = name_text
	var lines: Array = FirstGameData.FAREWELL.factions[fid]
	_label(column, "Line1", 17, UiPalette.TEXT_PRIMARY).text = String(lines[0])
	var rest := _label(column, "Line2", 16, UiPalette.TEXT_SECONDARY)
	rest.text = String(lines[1])
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rest.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var play := _button(column, "Play", String(FirstGameData.FAREWELL.play).format({"faction": name_text}))
	play.pressed.connect(func(): play_requested.emit(fid))
	play_buttons[fid] = play
	var lesson := FirstGameData.scenario_for(fid)
	if not lesson.is_empty() and lesson != _scenario:
		var b := _button(column, "Lesson", String(FirstGameData.FAREWELL.lesson))
		b.tooltip_text = TooltipText.plain(String(FirstGameData.SCENARIOS[lesson].title), String(FirstGameData.SCENARIOS[lesson].line))
		b.pressed.connect(func(): lesson_requested.emit(lesson))
		lesson_buttons[fid] = b
	elif FirstGameData.SCENARIOS.size() > 1:
		var gap := Control.new()  # so the three Play buttons stand in one row
		gap.custom_minimum_size = Vector2(0, 42)
		column.add_child(gap)
	return column


func _label(parent: Control, node_name: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	parent.add_child(l)
	return l


func _button(parent: Control, node_name: String, text: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 17)
	parent.add_child(b)
	return b
