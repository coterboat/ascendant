class_name OrderToken
extends PanelContainer
## UX-4 (design/UX_WAR_TABLE.md §3.4, issue #213): one queued order as a small token, in the tray along the bottom or on the board where the
## order happens. A placed order wears its number in a gilt chip, then its icon (UiIcons) and, when there is room, its short words; a
## realm order (research, spellbook, mandate) has no number, just the icon and its words. The tooltip is the order's own sentence and
## breakdown (OrderMarks.tip) and ends with how the numbers work (they stay for the turn: ticket 01).
##
## A left click asks to focus the order's place and open its card (`pressed`); a right-click, or the tray token's cross, asks to cancel
## it (`cancel_requested`). The token only asks: the map screen does it, through its own order API, so the rules' checks are the
## same as for any other order. A right-click is the cancel here, so a token is not a codex link; the card a click opens has the
## order's line with its codex link.

signal pressed(index: int)
signal cancel_requested(index: int)

enum Look { TRAY, BOARD }

## The chip's and the icon's sizes, the tray token's height, and the room the words get when the Table is wide.
const CHIP_H := 22.0
const ICON_PX := 18
const TRAY_H := 34.0
const LABEL_W := 84.0  # UI-FIT (#237): the words at the floor's 15 px, "Westwatch" whole (72 held it at 13 px)
## UI-CLUTTER (#238): the words take what they need from LABEL_W up to this ("Knight Captain" whole); longer ones trim, their whole text in
## the tooltip. A fixed LABEL_W trimmed them with the tray half empty.
const LABEL_MAX := 150.0
const CROSS_PX := 18.0

var index := -1
## The mark's indices when it stands for several orders (a board recruit token): a click asks about the first.
var indices: Array = []
var mark: Dictionary = {}
var look := Look.TRAY
var chip: Label = null
var icon: TextureRect = null
var label: Label = null
var cross: Button = null

## Ticket 10: the tray's list of orders in words is showing: this token's own hover stays quiet (the list is the hover).
var quiet := false
var _controller: OrdersController = null
var _compact := false
var _words := "" ## the tray token's whole words (the label shows these, or short_words of them)
var _tight := false
var _row: HBoxContainer


## A token for `mark` (OrderMarks.marks, or a board mark from OrderMarks.board_marks) of `c`'s orders.
static func make(m: Dictionary, c: OrdersController, p_look: Look, compact: bool = false) -> OrderToken:
	var t := OrderToken.new()
	t.mark = m
	t.look = p_look
	t.index = int(m.get("index", -1))
	t.indices = (m.get("indices", [t.index]) as Array).duplicate()
	if bool(m.get("gap", false)):
		t._build_gap()
		return t
	t._build(c)
	t.set_compact(compact)
	return t


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	gui_input.connect(_on_gui_input)  # (the signal, so a test can drive a token without a window)


## Ticket 01: the empty slot of a cancelled order's number in the tray: the number, dimmed, in a dashed-looking hollow chip. It does
## nothing on a click; its hover says why it is there (OrderMarks.GAP_NOTE).
func _build_gap() -> void:
	var number := int(mark.get("number", 0))
	name = "OrderGap_%d" % number
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(8)
	s.bg_color = Color(UiPalette.PANEL_RAISED, 0.35)
	s.border_color = Color(UiPalette.PANEL_BORDER, 0.8)
	s.set_border_width_all(1)
	s.content_margin_left = 5
	s.content_margin_right = 5
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	add_theme_stylebox_override("panel", s)
	_row = HBoxContainer.new()
	_row.name = "Row"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_row)
	chip = Label.new()
	chip.name = "Number"
	chip.text = str(number)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.custom_minimum_size = Vector2(CHIP_H, CHIP_H)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_font_override("font", UiFonts.number())
	chip.add_theme_font_size_override("font_size", 15)
	chip.add_theme_color_override("font_color", Color(UiPalette.TEXT_SECONDARY, 0.75))
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(0, 0, 0, 0)
	ring.border_color = Color(UiPalette.TEXT_SECONDARY, 0.6)
	ring.set_border_width_all(1)
	ring.set_corner_radius_all(int(CHIP_H / 2.0))
	ring.content_margin_left = 5
	ring.content_margin_right = 5
	chip.add_theme_stylebox_override("normal", ring)
	_row.add_child(chip)
	custom_minimum_size.y = TRAY_H if look == Look.TRAY else 0.0
	tooltip_text = TooltipText.plain("%d · cancelled" % number, OrderMarks.GAP_NOTE)


## Whether this is the empty slot of a cancelled number (ticket 01), not an order.
func is_gap() -> bool:
	return bool(mark.get("gap", false))


func _build(c: OrdersController) -> void:
	var numbers: Array = mark.get("numbers", [int(mark.get("number", 0))])
	var realm := bool(mark.get("realm", false))
	name = "OrderToken_%d" % int(numbers[0]) if not realm else "RealmToken_%s" % String(mark["class"])
	add_theme_stylebox_override("panel", _style(false))
	_row = HBoxContainer.new()
	_row.name = "Row"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 4)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_row)
	if not realm:
		chip = Label.new()
		chip.name = "Number"
		chip.text = OrderMarks.numbers_text(numbers)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.custom_minimum_size = Vector2(CHIP_H, CHIP_H)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.add_theme_font_override("font", UiFonts.number())
		chip.add_theme_font_size_override("font_size", 15)
		chip.add_theme_color_override("font_color", UiPalette.KEYLINE_INK)
		var disc := StyleBoxFlat.new()
		disc.bg_color = UiPalette.GILT
		disc.set_corner_radius_all(int(CHIP_H / 2.0))
		disc.content_margin_left = 5
		disc.content_margin_right = 5
		disc.content_margin_top = 0
		disc.content_margin_bottom = 0
		chip.add_theme_stylebox_override("normal", disc)
		_row.add_child(chip)
	icon = TextureRect.new()
	icon.name = "Icon"
	icon.texture = UiIcons.icon(String(mark.get("icon", "orders")), ICON_PX)
	icon.self_modulate = UiPalette.GILT if realm else UiPalette.TEXT_PRIMARY
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.visible = not (look == Look.BOARD and String(mark["class"]) == "march")  # a march's mark on the board is its number alone
	_row.add_child(icon)
	label = Label.new()
	label.name = "Words"
	label.text = String(mark.get("label", "")) if look == Look.TRAY else String(mark.get("board", ""))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_size_override("font_size", UiPalette.TYPE_FLOOR)  # UI-FIT (#237): the floor
	label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	if look == Look.TRAY:
		_words = label.text
		label.custom_minimum_size.x = clampf(_natural(_words), LABEL_W, LABEL_MAX)
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	else:
		label.add_theme_color_override("font_outline_color", UiPalette.KEYLINE_INK)
		label.add_theme_constant_override("outline_size", 3)
	label.visible = not label.text.is_empty()
	_row.add_child(label)
	if look == Look.TRAY:
		cross = Button.new()
		cross.name = "CancelButton"
		cross.text = "×"
		cross.flat = true
		cross.focus_mode = Control.FOCUS_NONE
		cross.custom_minimum_size = Vector2(CROSS_PX, CROSS_PX)
		cross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cross.add_theme_font_size_override("font_size", 16)
		cross.add_theme_color_override("font_color", UiPalette.TEXT_SECONDARY)
		cross.add_theme_color_override("font_hover_color", UiPalette.NEGATIVE)
		cross.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		cross.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		cross.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		cross.tooltip_text = TooltipText.plain("Cancel this order",
			"Takes the order back. Nothing happens until the turn ends, so you can change your mind. Your other orders keep their numbers.") \
			if indices.size() <= 1 else TooltipText.plain("Cancel one", "Takes back the last of these %d recruits; press again for the next." % indices.size())
		cross.pressed.connect(func(): cancel_requested.emit(cancel_index()))
		_row.add_child(cross)
	_controller = c
	tooltip_text = " "  # the real text is built when it is asked for (_get_tooltip): nine tokens are rebuilt with every order, and a forecast costs
	mouse_entered.connect(func(): add_theme_stylebox_override("panel", _style(true)))
	mouse_exited.connect(func(): add_theme_stylebox_override("panel", _style(false)))


## The tooltip: one order's, or every recruit a board token folds together. It has no codex line: a right-click here is the cancel,
## and the order's card (a click) links its codex entry. Built when the hover asks, from the orders as they are then.
func _get_tooltip(_at_position: Vector2) -> String:
	if quiet:
		return " "  # not "": an empty tooltip would hand the hover to the tray's frame behind
	if is_gap():
		return tooltip_text
	if _controller == null:
		return ""
	return OrderMarks.tip(_controller, index) if indices.size() <= 1 else OrderMarks.group_tip(_controller, mark)


## The words go when the Table is compact (below 1600 logical width): the number or the icon alone, the text in the tooltip.
func set_compact(on: bool) -> void:
	_compact = on
	if label != null:
		label.visible = not _tight and not label.text.is_empty() and (look == Look.BOARD or not on)
	update_minimum_size()


## Newcomer round 4: at 9+ orders the tray dropped every token's words ("1 → × 2 → × 3-5 ⚇ ×"). Between the words and the number and
## icon alone the tray now tries short words: the place or unit cut to a few letters and a stop ("→ Stoneg.", "×3 Fangth."), as many
## letters as the room gives (SHORT_CHARS down to SHORT_MIN), the whole words in the tooltip as ever.
const SHORT_CHARS := 6
const SHORT_MIN := 3
var _short_chars := 0


## `text` shortened for the tray's short-words fit: a leading count ("×3") stays, a name of several words keeps its last (its noun), cut
## to `chars` letters and a stop. Words already that short (or one letter over) are left whole.
static func short_words(text: String, chars: int = SHORT_CHARS) -> String:
	var words := Array(text.split(" ", false))
	var head := []
	while words.size() > 1 and (String(words[0]).begins_with("×") or String(words[0]).is_valid_int()):
		head.append(words.pop_front())
	var rest := " ".join(words)
	if rest.length() > chars + 1 and words.size() > 1:
		rest = String(words.back())  # a unit's or a place's last word is its noun: "War Bear" → "Bear", "Thornmane Shamans" → "Sham."
	if rest.length() > chars + 1:
		rest = rest.left(chars).strip_edges().trim_suffix(".") + "."
	return " ".join(head + [rest]).strip_edges()


## A tray token shows its words cut to `chars` letters (short_words), or its whole words for 0; the tray chooses (OrderTray._fit).
func set_short(chars: int) -> void:
	if look != Look.TRAY or label == null or chars == _short_chars:
		return
	_short_chars = chars
	label.text = short_words(_words, chars) if chars > 0 else _words
	label.custom_minimum_size.x = _natural(label.text) if chars > 0 else clampf(_natural(_words), LABEL_W, LABEL_MAX)
	update_minimum_size()


func is_short() -> bool:
	return _short_chars > 0


## The token's width with its words cut to `chars` letters (without changing it).
func width_short(chars: int = SHORT_CHARS) -> float:
	if label == null or _words.is_empty():
		return width_for(false)
	return width_for(false) + _row.get_theme_constant("separation") + _natural(short_words(_words, chars))


func _natural(text: String) -> float:
	return ceilf(label.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiPalette.TYPE_FLOOR).x + 2.0)


## The order a cancel takes back: the order itself, or the last of a folded run of recruits (one fewer a press, the numbers before it
## stay where they are).
func cancel_index() -> int:
	return int(indices.back()) if look == Look.TRAY and indices.size() > 1 else index


## The token's width with its words, or as its number and icon (without changing it): the tray fits by these before it moves a token.
func width_for(words: bool) -> float:
	var w := 0.0
	var parts := 0
	for child in _row.get_children():
		var c := child as Control
		var shows := c.visible if c != label else (words and not label.text.is_empty() and not _tight)
		if not shows:
			continue
		w += c.get_combined_minimum_size().x
		parts += 1
	w += maxf(parts - 1, 0) * _row.get_theme_constant("separation")
	var style := get_theme_stylebox("panel")
	return ceilf(w + style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT))


func is_compact() -> bool:
	return _compact


## A board token with no room for its icon and words: just its number, so the number is still readable (the tooltip has the rest).
func set_tight(on: bool) -> void:
	_tight = on
	if icon != null:
		icon.visible = not on and not (look == Look.BOARD and String(mark["class"]) == "march")
	if label != null:
		label.visible = not on and not label.text.is_empty() and (look == Look.BOARD or not _compact)
	update_minimum_size()


func is_tight() -> bool:
	return _tight


func _on_gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or is_gap():
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()  # first: the order's change rebuilds the tokens, and this one goes with them
		pressed.emit(index)
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		cancel_requested.emit(cancel_index())


func _style(hover: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(8 if look == Look.TRAY else 7)
	if look == Look.TRAY:
		s.bg_color = Color(UiPalette.PANEL_RAISED, 0.96)
		s.border_color = UiPalette.GILT if hover else UiPalette.PANEL_BORDER
		s.set_border_width_all(1)
		s.content_margin_left = 5
		s.content_margin_right = 3
		s.content_margin_top = 4
		s.content_margin_bottom = 4
	else:
		s.bg_color = Color(UiPalette.KEYLINE_INK, 0.9)
		s.border_color = Color("#FFF3C4") if hover else UiPalette.GILT
		s.set_border_width_all(2)
		s.content_margin_left = 3
		s.content_margin_right = 6
		s.content_margin_top = 2
		s.content_margin_bottom = 2
	return s
