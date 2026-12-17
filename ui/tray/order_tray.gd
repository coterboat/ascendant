class_name OrderTray
extends HBoxContainer
## UX-4 (design/UX_WAR_TABLE.md §3.4, issue #213): the orders in the tray along the bottom of the Table. One token for each queued order,
## the placed orders first in their numbered order (march, recruit, fortify, storm or siege, ritual, muster) and then the realm orders
## (research, spellbook, mandate) as icon tokens with no number; the gold the orders leave ends the tray. It fills TableHud's tray slot
## (tray_slot()).
##
## A token's hover is its order's sentence and breakdown; a click asks the map screen to focus its place and open its card (Change and
## Cancel); its cross, or a right-click, cancels it. A run of the same recruit is one token ("×5 Tuskers", OrderMarks.tray_marks), its
## cross taking back one at a time. Below 1600 logical width (the compact Table) a token shows its short words ("→ Stoneg.") or, without
## room for them, its number or icon only; the whole words are in the tooltip. While the tray is empty the tray's one line of "what to do now" shows in its place (TableHud.hint_label) and the gold
## line is hidden.
##
## Every order stays in reach without a hidden scroll (newcomer round 2, t06_tray_clipped.png: with the Chronicle open the strip scrolled
## and its first orders went out of sight). When the tokens don't fit the room the Table gives (max_width) the tray steps down:
##   1. every token with its words;
##   2. every token with short words ("→ Stoneg.", OrderToken.short_words: newcomer round 4 lost every word at 9+ orders), as many
##      letters as fit, from six down to three;
##   3. every token as its number and icon (the board's own badge; the words are in the tooltip);
##   4. the first tokens as number and icon and a last "+N more" token that opens the rest as a list, each with its words, click and cross.
## The compact Table (below 1600 logical width) starts at step 2.
## No second row: the bottom band is one token tall, and a second row would cover the board or push the seal. The first tokens never
## leave: only the newest go behind "+N more".
##
## It holds no rules: it reads the viewing faction's OrdersController (OrderMarks) and tells its host what was clicked (order_pressed,
## order_cancelled), which goes back through the map screen's order API. It is rebuilt by refresh() whenever the orders change. Ticket
## 01: an order's number stays for the turn, so a cancelled order leaves an empty slot with its number (OrderToken.is_gap), and no
## other token changes its number.

## A token was clicked (its index in orders()): the host focuses its place and opens its card.
signal order_pressed(index: int)
## A token's cross was pressed or it was right-clicked (its index in orders()).
signal order_cancelled(index: int)
## The tray holds this many tokens now (the host shows the hint line while it is none).
signal changed(count: int)

const GAP := 6
const GOLD_PX := 16

## How the tray fits its tokens (see the header).
enum Fit { WORDS, ICONS, MORE, SHORT }

var strip: HBoxContainer
## The "+N more" token (Fit.MORE), and the list it opens with the tokens that didn't fit.
var more_button: Button
var more_popup: PopupPanel
var more_list: VBoxContainer
var gold_box: HBoxContainer
var gold_icon: TextureRect
var gold_label: Label
var compact := false
## The host's codex opener (MapScreen.request_codex): the gold line's right-click.
var codex_opener := Callable()

var _controller: OrdersController = null
var _tokens: Array = []
var _last_count := 0
var _divider: Control = null
var _fit_queued := false
## UI-CLUTTER (#238): the widest the token strip may be, from the Table (the bottom band beside the seal, less the tray's own padding).
## INF until the Table says.
var max_width := INF
var _shown := 0
var _fit_mode := Fit.WORDS
var _short_chars := 0
var _placed_key: Array = []

## Ticket 10 (docs/tickets-1210/10-tray-at-125.md): the orders in words. Where the tray has no room for every token's whole words (short
## words, number and icon, or "+N more": at 125% with nine orders a token is its number and icon), pointing at the tray opens this list
## just above it: every order, one a line, its number and its sentence (the Plan's head line: whose march, where to). A click on a line
## does what a click on its token does (the host focuses the order's place on the map and opens its card). It closes when the pointer
## leaves the tray and the list. While it is on offer the tokens' own hovers stay quiet (the list is the hover; each line's hover is its token's).
var words_list: PanelContainer
var words_rows: VBoxContainer
const LIST_OPEN_S := 0.2
const LIST_CLOSE_S := 0.3
const LIST_W := 620.0
var _list_over := 0.0
var _list_away := 0.0
## Where the pointer last was (the window's own coordinates), from the mouse events themselves (_input): a test's pushed events count
## as the real mouse does. A test without a window sets it.
var pointer := Vector2.INF
## The piece the list stands above (the Table's tray panel, which frames this row); this row itself when the host names none.
var list_anchor: Control = null


func _init() -> void:
	name = "OrderTray"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	strip = HBoxContainer.new()
	strip.name = "Tokens"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	strip.add_theme_constant_override("separation", GAP)
	strip.visible = false
	add_child(strip)
	more_button = Button.new()
	more_button.name = "MoreOrders"
	more_button.focus_mode = Control.FOCUS_NONE
	more_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	more_button.custom_minimum_size = Vector2(0, OrderToken.TRAY_H)
	more_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more_button.add_theme_font_size_override("font_size", UiPalette.TYPE_FLOOR)
	more_button.visible = false
	more_button.pressed.connect(open_more)
	add_child(more_button)
	more_popup = PopupPanel.new()
	more_popup.name = "MoreOrdersList"
	add_child(more_popup)
	more_list = VBoxContainer.new()
	more_list.name = "List"
	more_list.add_theme_constant_override("separation", 4)
	more_popup.add_child(more_list)
	gold_box = HBoxContainer.new()
	gold_box.name = "GoldAfter"
	gold_box.mouse_filter = Control.MOUSE_FILTER_PASS
	gold_box.add_theme_constant_override("separation", 4)
	gold_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_box.visible = false
	add_child(gold_box)
	gold_icon = TextureRect.new()
	gold_icon.name = "GoldIcon"
	gold_icon.texture = UiIcons.icon("gold", GOLD_PX)
	gold_icon.self_modulate = UiPalette.GILT
	gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	gold_icon.custom_minimum_size = Vector2(GOLD_PX, GOLD_PX)
	gold_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gold_box.add_child(gold_icon)
	gold_label = Label.new()
	gold_label.name = "GoldAfterLabel"
	gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gold_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_label.add_theme_font_override("font", UiFonts.number())
	gold_label.add_theme_font_size_override("font_size", UiPalette.TYPE_BODY)
	gold_label.add_theme_color_override("font_color", UiPalette.GILT)
	gold_box.add_child(gold_label)
	words_list = PanelContainer.new()
	words_list.name = "OrdersInWords"
	words_list.top_level = true
	words_list.z_index = 20
	words_list.visible = false
	words_list.mouse_filter = Control.MOUSE_FILTER_STOP
	var list_style := StyleBoxFlat.new()
	list_style.bg_color = Color(UiPalette.PANEL_RAISED, 0.98)
	list_style.border_color = UiPalette.GILT
	list_style.set_border_width_all(1)
	list_style.set_corner_radius_all(8)
	list_style.set_content_margin_all(8)
	words_list.add_theme_stylebox_override("panel", list_style)
	add_child(words_list)
	move_child(words_list, 0)  # top_level, so the row never lays it out; first, so the gold line still ends the tray
	words_rows = VBoxContainer.new()
	words_rows.name = "Rows"
	words_rows.add_theme_constant_override("separation", 2)
	words_list.add_child(words_rows)
	set_process(true)


# --- API ------------------------------------------------------------------------------------------

## Rebuilds the tokens from `c`'s orders (the viewing faction's own; null or none gives an empty tray).
func refresh(c: OrdersController) -> void:
	_controller = c
	for t in _tokens:
		(t as Node).get_parent().remove_child(t)
		t.queue_free()
	_tokens.clear()
	if _divider != null:
		if _divider.get_parent() != null:
			_divider.get_parent().remove_child(_divider)
		_divider.queue_free()
		_divider = null
	var all := OrderMarks.tray_marks(OrderMarks.marks(c))
	if c != null and c.state != null:
		all = OrderMarks.with_gaps(all, c.number_gaps())  # ticket 01: a cancelled number's empty slot
	var placed := all.filter(func(m): return not bool(m.realm))
	var realm := all.filter(func(m): return bool(m.realm))
	for m in placed:
		_add_token(m, c)
	if not placed.is_empty() and not realm.is_empty():
		_divider = VSeparator.new()
		_divider.name = "RealmDivider"
		_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for m in realm:
		_add_token(m, c)
	_refresh_gold(c)
	strip.visible = not _tokens.is_empty()
	_placed_key = []
	_fit()
	if words_list.visible:
		if wants_words_list():
			_fill_words_list()
		else:
			close_words_list()
	var count := _tokens.filter(func(t): return not (t as OrderToken).is_gap()).size()
	_last_count = count
	changed.emit(count)


## The tokens now, placed ones by number and then the realm ones (those behind "+N more" too).
func tokens() -> Array:
	return _tokens.duplicate()


## The token of the order at `index` in orders(), or null.
func token_for(index: int) -> OrderToken:
	for t in _tokens:
		if (t as OrderToken).indices.has(index):
			return t
	return null


## How many tokens show in the strip itself (the rest are behind "+N more").
func visible_tokens() -> int:
	return _shown


## The tokens behind "+N more" (in its list), in order.
func more_tokens() -> Array:
	return _tokens.slice(_shown)


## How many letters the short words keep now (Fit.SHORT), else 0.
func short_chars() -> int:
	return _short_chars


## How the tray fits its tokens now (Fit.WORDS, Fit.SHORT, Fit.ICONS or Fit.MORE).
func fit_mode() -> Fit:
	return _fit_mode


## Opens the list of the tokens behind "+N more", just above its token.
func open_more() -> void:
	if more_tokens().is_empty() or not more_button.is_inside_tree():
		return
	more_popup.reset_size()
	var h := more_list.get_combined_minimum_size().y + 16.0
	var at := more_button.get_global_transform_with_canvas().origin - Vector2(0, h + 4.0)  # an embedded popup stands in the viewport's own coordinates
	more_popup.popup(Rect2i(Vector2i(at), Vector2i.ZERO))


## The tray's width besides its strip: the gold it leaves and the gap before it, counted whether it shows or not, so the room the Table
## gives the strip never depends on which orders are queued (UI-CLUTTER).
func overhead() -> float:
	var gold := maxf(gold_box.get_combined_minimum_size().x, gold_label.get_theme_font("font").get_string_size("888 left",
		HORIZONTAL_ALIGNMENT_LEFT, -1, gold_label.get_theme_font_size("font_size")).x + GOLD_PX + 4.0)
	return float(get_theme_constant("separation")) + gold


## The Table's room for the strip (UI-CLUTTER): it refits when that changes.
func set_max_width(w: float) -> void:
	if is_equal_approx(w, max_width):
		return
	max_width = w
	_fit()


## The Table crossed 1600 logical width (TableHud.compact_changed).
func set_compact(on: bool) -> void:
	if on == compact:
		return
	compact = on
	for t in _tokens:
		(t as OrderToken).set_compact(on)
	_refresh_gold(_controller)
	_placed_key = []
	_fit()


# --- the orders in words (ticket 10) --------------------------------------------------------------

## Whether pointing at the tray opens the list: the tray holds orders and at least one token has lost its whole words.
func wants_words_list() -> bool:
	return not _tokens.is_empty() and _fit_mode != Fit.WORDS


## What the list says: one line a token, in the tray's order: placed ones by number (a cancelled number's gap too), then the realm
## orders. [{"index" (-1 for a gap), "numbers" ("3", "4-8", "" for a realm order), "icon", "text", "tip", "gap"}]. The text is the Plan's
## head line for the order (PlanModel.sentence: the order's own sentence, cut to its first when long), so it names the army and the
## place; a run of the same recruit (one token, "×5 Tuskers") is one line, "Recruit Tuskers at Fangridge ×5".
func words_lines() -> Array:
	var out := []
	if _controller == null or _controller.state == null:
		return out
	var list := _controller.orders()
	for t: OrderToken in _tokens:
		var numbers := OrderMarks.numbers_text(t.mark.get("numbers", [])) if not bool(t.mark.get("realm", false)) else ""
		if t.is_gap():
			out.append({"index": -1, "numbers": numbers, "icon": "", "text": "cancelled", "tip": "", "gap": true})
		elif t.indices.size() > 1:
			out.append({"index": t.index, "numbers": numbers, "icon": String(t.mark.get("icon", "")), "gap": false,
				"text": "%s ×%d" % [OrderBook.short_text(_controller.state, _controller.faction_id, list[t.index]), t.indices.size()],
				"tip": OrderMarks.group_tip(_controller, t.mark)})
		elif t.index >= 0 and t.index < list.size():
			var s := PlanModel.sentence(_controller, t.index)
			out.append({"index": t.index, "numbers": numbers, "icon": String(s.icon), "text": String(s.head), "tip": String(s.tip), "gap": false})
	return out


## Opens the list above the tray (nothing when the tray's tokens all show their words, or there are none).
func open_words_list() -> void:
	if not wants_words_list():
		return
	_fill_words_list()
	words_list.visible = true
	if is_inside_tree():
		_place_words_list()


func close_words_list() -> void:
	words_list.visible = false
	_list_over = 0.0
	_list_away = 0.0


## While the list is on offer (a token has lost its words) it is the tray's one hover: the tokens' own tooltips stay quiet, or one would
## open over the list half a second later. Each line's hover carries its token's tooltip instead.
func _quiet_hovers() -> void:
	var on := wants_words_list()
	for t in _tokens:
		(t as OrderToken).quiet = on


func words_list_open() -> bool:
	return words_list.visible


## The list's rows that are orders (Buttons), in the order shown: a click on one emits order_pressed with its order's index.
func words_buttons() -> Array:
	return words_rows.get_children().filter(func(n): return n is Button)


func _fill_words_list() -> void:
	for child in words_rows.get_children():
		words_rows.remove_child(child)
		child.queue_free()
	var head := Label.new()
	head.name = "Head"
	head.text = "Your orders, in words. Click one to show it on the map."
	head.add_theme_font_size_override("font_size", UiPalette.TYPE_FLOOR)
	head.add_theme_color_override("font_color", UiPalette.TEXT_SECONDARY)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words_rows.add_child(head)
	var width := LIST_W
	if is_inside_tree():
		width = minf(LIST_W, get_viewport_rect().size.x - 40.0)
	for line: Dictionary in words_lines():
		var lead := String(line.numbers) if not String(line.numbers).is_empty() else "·"
		if bool(line.gap):
			var gone := Label.new()
			gone.name = "Gap_%s" % lead
			gone.text = "%s   cancelled" % lead
			gone.add_theme_font_size_override("font_size", UiPalette.TYPE_FLOOR)
			gone.add_theme_color_override("font_color", Color(UiPalette.TEXT_SECONDARY, 0.7))
			gone.tooltip_text = TooltipText.plain("%s · cancelled" % lead, OrderMarks.GAP_NOTE)
			gone.mouse_filter = Control.MOUSE_FILTER_PASS
			words_rows.add_child(gone)
			continue
		var b := Button.new()
		b.name = "Line_%d" % int(line.index)
		b.text = "%s   %s" % [lead, String(line.text)]
		b.icon = UiIcons.icon(String(line.icon), OrderToken.ICON_PX)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true  # one line an order: a long sentence ends in an ellipsis, and the line's hover has the whole of it
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size = Vector2(width, 0)
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size", UiPalette.TYPE_FLOOR)
		b.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
		b.add_theme_color_override("font_hover_color", UiPalette.GILT)
		b.add_theme_constant_override("h_separation", 6)
		var slim := StyleBoxEmpty.new()
		slim.content_margin_top = 1
		slim.content_margin_bottom = 1
		slim.content_margin_left = 2
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, slim)
		b.tooltip_text = String(line.tip)
		b.set_meta("index", int(line.index))
		var idx := int(line.index)
		b.pressed.connect(func():
			close_words_list()
			order_pressed.emit(idx))
		words_rows.add_child(b)


## Just above the tray, its left edge on the strip's, kept inside the window.
func _place_words_list() -> void:
	words_list.reset_size()
	var sz := words_list.get_combined_minimum_size()
	words_list.size = sz
	var view := get_viewport_rect().size
	var origin := strip.get_global_rect().position if strip.visible else get_global_rect().position
	var x := clampf(origin.x, 4.0, maxf(4.0, view.x - sz.x - 4.0))
	var above: Control = list_anchor if list_anchor != null and is_instance_valid(list_anchor) else self
	var y := maxf(4.0, above.get_global_rect().position.y - sz.y - 2.0)
	words_list.global_position = Vector2(x, y)


## Where the pointer keeps the list open: the tray's tokens, the list, and the strip of board between them.
func _words_zone() -> Rect2:
	var zone := strip.get_global_rect() if strip.visible else Rect2()
	if more_button.visible:
		zone = zone.merge(more_button.get_global_rect()) if zone.has_area() else more_button.get_global_rect()
	if words_list.visible:
		zone = zone.merge(words_list.get_global_rect())
	return zone.grow(8.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = (event as InputEventMouse).global_position


func _process(delta: float) -> void:
	if (is_inside_tree() and not is_visible_in_tree()) or _tokens.is_empty():
		if words_list.visible:
			close_words_list()
		return
	if not words_list.visible and not wants_words_list():
		_list_over = 0.0
		return
	var inside := pointer != Vector2.INF and _words_zone().has_point(pointer) and not more_popup.visible
	if words_list.visible:
		_list_away = 0.0 if inside else _list_away + delta
		if _list_away >= LIST_CLOSE_S:
			close_words_list()
	else:
		_list_over = _list_over + delta if inside else 0.0
		if _list_over >= LIST_OPEN_S:
			open_words_list()


# --- internals ------------------------------------------------------------------------------------

func _add_token(m: Dictionary, c: OrdersController) -> void:
	var t := OrderToken.make(m, c, OrderToken.Look.TRAY, compact)
	t.pressed.connect(func(i: int):
		if more_popup.visible:
			more_popup.hide()  # the card it opens is the next thing to read
		order_pressed.emit(i))
	t.cancel_requested.connect(func(i: int): order_cancelled.emit(i))  # the list stays open to cancel another
	strip.add_child(t)
	_tokens.append(t)


## The gold the orders leave: shown while an order is paid from gold (a recruit, a fortify, a ritual), with its breakdown.
func _refresh_gold(c: OrdersController) -> void:
	var paid := c != null and c.state != null and (not c.paid_orders().is_empty() or c.orders().any(func(o): return o is CastOrder))
	gold_box.visible = paid
	if not paid:
		return
	var g := c.gold_after_recruits()
	gold_label.text = str(int(g.gold_after)) if compact else "%d left" % int(g.gold_after)
	var title := "Gold after recruits and rituals" if int(g.get("rituals", 0)) > 0 else "Gold after recruits"
	gold_box.tooltip_text = "%s\n\n%s" % [TooltipText.from_breakdown(c.gold_breakdown()),
		TooltipText.wrap_text("%s: %d now, %d after your orders. The tray's orders are paid in the order given." % [title, int(g.gold_now), int(g.gold_after)])]
	CodexLink.attach(gold_box, TooltipText.codex_for("gold_after_recruits"), func(key): _open_codex(key))


## Fits the tokens to max_width (see the header): with their words, else as number and icon, else the first ones and "+N more". Moves
## nodes only when the fit changed, so a fit never sets off another.
func _fit() -> void:
	if _tokens.is_empty():
		_shown = 0
		_fit_mode = Fit.WORDS
		_quiet_hovers()
		more_button.visible = false
		if more_popup.visible:
			more_popup.hide()
		return
	var n := _tokens.size()
	var divider_w := GAP + _divider.get_combined_minimum_size().x if _divider != null else 0.0
	var first_realm := n
	for i in n:
		if bool((_tokens[i] as OrderToken).mark.get("realm", false)):
			first_realm = i
			break
	var mode := Fit.WORDS
	var shown := n
	if compact or _strip_width(n, true, divider_w, first_realm) > max_width:
		mode = Fit.SHORT
	var chars := 0
	if mode == Fit.SHORT:
		for k in range(OrderToken.SHORT_CHARS, OrderToken.SHORT_MIN - 1, -1):
			if _short_width(n, divider_w, first_realm, k) <= max_width:
				chars = k
				break
		if chars == 0:
			mode = Fit.ICONS
	if mode == Fit.ICONS:
		if _strip_width(n, false, divider_w, first_realm) > max_width:
			mode = Fit.MORE
			shown = 0
			for k in range(n - 1, -1, -1):
				if _strip_width(k, false, divider_w, first_realm) + (GAP if k > 0 else 0) + _more_width(n - k) <= max_width:
					shown = k
					break
	_shown = shown
	_fit_mode = mode
	_short_chars = chars
	_quiet_hovers()
	var key := [mode, shown, n, compact, chars]
	if key == _placed_key:
		return
	_placed_key = key
	# place each token: the first `shown` in the strip (the divider before the first realm one), the rest in the "+N more" list
	for child in strip.get_children():
		strip.remove_child(child)
	for child in more_list.get_children():
		more_list.remove_child(child)
	for i in n:
		var t: OrderToken = _tokens[i]
		if i < shown:
			if i == first_realm and i > 0 and _divider != null:
				strip.add_child(_divider)
			strip.add_child(t)
			if t.is_compact() != (mode == Fit.ICONS or mode == Fit.MORE):
				t.set_compact(mode == Fit.ICONS or mode == Fit.MORE)
			t.set_short(chars if mode == Fit.SHORT else 0)
		else:
			more_list.add_child(t)
			if t.is_compact():
				t.set_compact(false)  # the list has room for the words
			t.set_short(0)
	strip.visible = shown > 0
	more_button.visible = shown < n
	more_button.text = "+%d more" % (n - shown)
	more_button.tooltip_text = TooltipText.plain("%d more orders" % (n - shown),
		"The tray has no room for these with the Chronicle open. Click to see them as a list: click one to open its card, its cross cancels it.\n\n" +
		"\n".join(more_tokens().map(func(t): return "%s %s" % [t.chip.text if t.chip != null else "·", String(t.mark.get("label", ""))])))
	if more_popup.visible:
		if shown >= n:
			more_popup.hide()
		else:
			more_popup.reset_size()


## The strip's width with its first `k` tokens, with their words or as number and icon.
func _strip_width(k: int, words: bool, divider_w: float, first_realm: int) -> float:
	var w := 0.0
	for i in k:
		w += (_tokens[i] as OrderToken).width_for(words and not compact) + (GAP if i > 0 else 0.0)
	if k > first_realm and first_realm > 0:
		w += divider_w
	return w


## The strip's width with every token's words cut to `chars` letters.
func _short_width(k: int, divider_w: float, first_realm: int, chars: int = OrderToken.SHORT_CHARS) -> float:
	var w := 0.0
	for i in k:
		w += (_tokens[i] as OrderToken).width_short(chars) + (GAP if i > 0 else 0.0)
	if k > first_realm and first_realm > 0:
		w += divider_w
	return w


## The "+N more" token's width.
func _more_width(hidden: int) -> float:
	var font := more_button.get_theme_font("font")
	var style := more_button.get_theme_stylebox("normal")
	return ceilf(font.get_string_size("+%d more" % hidden, HORIZONTAL_ALIGNMENT_LEFT, -1, UiPalette.TYPE_FLOOR).x
		+ style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT)) + 2.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_THEME_CHANGED:
		_queue_fit()  # the tokens' real sizes are known once the tray is in the tree, with the Table's theme: fit again then


func _queue_fit() -> void:
	if _fit_queued:
		return
	_fit_queued = true
	_run_fit.call_deferred()


func _run_fit() -> void:
	_fit_queued = false
	if is_instance_valid(strip):
		_placed_key = []
		_fit()


func _open_codex(key: String) -> void:
	if codex_opener.is_valid():
		codex_opener.call(key)
