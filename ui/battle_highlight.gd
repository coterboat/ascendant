class_name BattleHighlight
extends PanelContainer
## The battle of the turn at the top of the turn report and of the Chronicle (owner-approved polish, 2026-12-10; newcomer round 2:
## "Battles were text only for me; I saw no fight"): who fought where, who won, the losses on each side, and a big Watch that opens
## the battle playback. The words are BattleOfTheTurn.highlight's; this only draws them. It never hides the other results: the
## report lists every line below it. On the game's last turn, while the ending is held back, the words name only who fought where.
##
##   show_highlight(h, event, watch_why)   h: BattleOfTheTurn.highlight(...); watch_why: "" or why it can't be played back
##   clear()                               hides it (a turn with no battle the reader saw)

signal watch_requested(event: Dictionary)
signal focus_requested(province_id: String)
signal codex_requested(key: String)

var title_label: Label
var fought_label: Label
var result_label: Label
var losses_label: Label
var why_label: Label
var watch_button: Button
var map_button: Button
var codex_button: Button
var event: Dictionary = {}
var highlight: Dictionary = {}
var _narrow := false


## `narrow`: the Chronicle's column (the Watch button under the words instead of beside them).
func _init(narrow: bool = false) -> void:
	_narrow = narrow
	name = "BattleOfTheTurn"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL_RAISED
	style.border_color = UiPalette.GILT
	style.set_border_width_all(2)
	style.border_width_left = 6
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	style.content_margin_left = 16
	add_theme_stylebox_override("panel", style)
	_build()


func _build() -> void:
	var row: HBoxContainer = HBoxContainer.new() if not _narrow else null
	var box := VBoxContainer.new()
	box.name = "Words"
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if row != null:
		row.name = "Row"
		row.add_theme_constant_override("separation", 16)
		add_child(row)
		row.add_child(box)
	else:
		add_child(box)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	title_label = _label("Title", 22 if not _narrow else 19, UiPalette.GILT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	codex_button = Button.new()
	codex_button.name = "CodexButton"
	codex_button.text = "?"
	codex_button.focus_mode = Control.FOCUS_NONE
	codex_button.custom_minimum_size = Vector2(32, 32)
	codex_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	codex_button.tooltip_text = "Explain this: opens the codex entry \"%s\"." % String(RulesCodex.entry(BattleOfTheTurn.CODEX).get("title", ""))
	codex_button.pressed.connect(func(): codex_requested.emit(BattleOfTheTurn.CODEX))
	head.add_child(codex_button)
	fought_label = _label("Fought", 17 if not _narrow else 16, UiPalette.TEXT_PRIMARY)
	box.add_child(fought_label)
	result_label = _label("Result", 19 if not _narrow else 17, UiPalette.TEXT_PRIMARY)
	box.add_child(result_label)
	losses_label = _label("Losses", 16 if not _narrow else 15, UiPalette.TEXT_SECONDARY)
	box.add_child(losses_label)
	why_label = _label("Why", 15, UiPalette.TEXT_SECONDARY)
	box.add_child(why_label)

	var actions: BoxContainer = VBoxContainer.new() if row != null else HBoxContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override("separation", 8)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	if row != null:
		row.add_child(actions)
	else:
		box.add_child(actions)
	watch_button = Button.new()
	watch_button.name = "WatchButton"
	watch_button.text = "Watch"
	watch_button.custom_minimum_size = Vector2(170 if not _narrow else 150, 48 if not _narrow else 42)
	watch_button.add_theme_font_size_override("font_size", 24 if not _narrow else 21)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		watch_button.add_theme_color_override(c, UiPalette.KEYLINE_INK)
	watch_button.add_theme_color_override("font_disabled_color", UiPalette.TEXT_DISABLED)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": UiPalette.GILT, "hover": UiPalette.GILT.lightened(0.15), "pressed": UiPalette.GILT.darkened(0.15),
			"focus": UiPalette.GILT, "disabled": UiPalette.PANEL_BG}[st]
		sb.border_color = UiPalette.KEYLINE_INK if st != "focus" else UiPalette.SELECTION
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(8)
		watch_button.add_theme_stylebox_override(st, sb)
	watch_button.pressed.connect(func():
		if not event.is_empty():
			watch_requested.emit(event.duplicate(true)))
	actions.add_child(watch_button)
	map_button = Button.new()
	map_button.name = "MapButton"
	map_button.text = "Show on the map"
	map_button.flat = true
	map_button.focus_mode = Control.FOCUS_NONE
	map_button.add_theme_font_size_override("font_size", 15)
	map_button.add_theme_color_override("font_color", UiPalette.LINK)
	map_button.tooltip_text = TooltipText.plain("Show on the map", "Close this and show where the battle was fought. Its Watch marker is there too.")
	map_button.pressed.connect(func():
		var pid := String(highlight.get("province", ""))
		if not pid.is_empty():
			focus_requested.emit(pid))
	actions.add_child(map_button)


func _label(n: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.name = n
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 160  # never measured at no width: one word a line would make its column taller than the window
	l.custom_minimum_size.x = 200
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


## Shows `h` (BattleOfTheTurn.highlight) for `battle` (its event). `watch_why`: "" when it can be played back, else why not.
func show_highlight(h: Dictionary, battle: Dictionary, watch_why: String = "") -> void:
	if h.is_empty() or battle.is_empty():
		clear()
		return
	highlight = h.duplicate(true)
	event = battle.duplicate(true)
	title_label.text = String(h.title)
	fought_label.text = String(h.fought)
	result_label.text = String(h.result)
	result_label.visible = not String(h.result).is_empty()
	var tone := String(h.get("tone", ""))
	result_label.add_theme_color_override("font_color", UiPalette.POSITIVE if tone == "win" else (UiPalette.NEGATIVE if tone == "loss" else UiPalette.TEXT_PRIMARY))
	losses_label.text = "\n".join(PackedStringArray(h.losses))
	losses_label.visible = not (h.losses as Array).is_empty()
	why_label.text = String(h.why)
	var tip := TooltipText.plain("Battle of the turn", String(h.tooltip))
	tooltip_text = tip
	for l in [title_label, fought_label, result_label, losses_label]:
		(l as Control).tooltip_text = tip
	why_label.tooltip_text = TooltipText.plain("Why this battle", "%s %s" % [String(h.why), BattleOfTheTurn.HOW])
	CodexLink.attach(why_label, BattleOfTheTurn.CODEX, codex_requested.emit)
	CodexLink.attach(title_label, BattleOfTheTurn.CODEX, codex_requested.emit)
	watch_button.disabled = not watch_why.is_empty()
	watch_button.tooltip_text = TooltipText.plain("Watch the battle of the turn",
		"Play this battle back as it was fought, round by round, then the report comes back. Watching never changes anything." + \
		(" How it ended shows when the playback reaches it." if bool(h.get("held", false)) else "")) \
		if watch_why.is_empty() else TooltipText.plain("Can't watch this battle", watch_why)
	map_button.visible = not String(h.get("province", "")).is_empty()
	visible = true


func clear() -> void:
	event = {}
	highlight = {}
	visible = false
