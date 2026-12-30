class_name ResearchPanel
extends Control
## The research panel (M4-4, #69; design/M4_ASCENSION.md §9.1): your faction's path as a tree in four
## columns (tier I, tier II, the Oaths, the transformations; the two sides of the fork stacked on the right,
## with lines for prerequisites). Each node card shows its state (researched, researching, available, needs,
## closed) with the plain reason, its cost and ETA "if researched next", and its effect, with a breakdown
## behind every number and a codex link on every line. "Research this" asks the host to queue a ResearchOrder
## (research_requested; GameScreen's ResearchHud queues it through GameSession.queue_research); an Oath's
## button opens the lock-in preview first (preview_requested), and nothing is queued until you swear.
## The sidebar: research per turn with its breakdown, research saved, the target with its progress and
## forecast, and each open side's road to its transformation.
## The enemy's path is a second tab, read-only and public only (§3.3): their researched nodes with turns,
## the side they swore and what it closed, and their research per turn. Never their target, so neither
## "researching" nor "available" nor an ETA is shown for them (tests check the screen is the same whatever
## their target is). Reads the state and the orders; never changes them. All words come from PathView.
## M5-2 fog of war (#113, design/M5_MAGIC_FOG.md §2.2, §2.6): in a fog game `state` is the viewer's view, so the enemy
## tab shows only what the viewer has learned of their path (the Oath and transformation, heralded to everyone, and the
## nodes seen at work in battle) and says they may have more; their research per turn counts only those nodes.
## M5-5 (#116; design/M5_MAGIC_FOG.md §4, §5.1, §11.2), in a game with magic only: a Magic tab shows your arcana as two
## school columns of four cards (the same cards, ETAs and "Research this" as the path, from the same pool), each
## school's mastery for your casters, and the battle spellbook: tick a spell on or off and move it up or down, which
## asks the host to queue a SpellbookOrder (spellbook_requested). All words come from MagicView.
## #287: a tree taller than the panel's body (the Magic tab's cards, with a status line under them) scrolls there, under the fade and
## "More" (ScrollMore) while more of it is below; each tab opens at its top.

signal research_requested(node_id: String)
signal preview_requested(node_id: String)
signal closed
signal codex_requested(key: String)
signal spellbook_requested(order: Array, off: Array)  # M5-5: the battle spellbook after a change
## 12-22 research queue: the whole plan after a click ([target, then the queue]): a card's "Queue", or a queue row's Sooner, Later or Remove.
signal plan_requested(plan: Array)
## 12-22: Queue on an Oath's card: the lock-in preview opens first, and its "Queue the Oath" is what queues it.
signal queue_preview_requested(node_id: String)

const PANEL_SIZE := Vector2(1560, 850)
const SIDEBAR_WIDTH := 390.0
## The order line under the tree keeps this many lines whether or not it has anything to say (a longer one ends in "...", all of it
## on hover), so a pick never changes the panel's height.
const STATUS_LINES := 1  # 12-22 (too much text): one line, the whole of it on hover
const STATE_COLOURS := {
	"researched": UiPalette.POSITIVE,
	"researching": UiPalette.GILT,
	"available": UiPalette.LINK,
	"needs": UiPalette.TEXT_SECONDARY,
	"closed": UiPalette.TEXT_DISABLED,
	"unresearched": UiPalette.TEXT_SECONDARY,
}

## M5-8: the most caster armies the Magic tab's spellbook preview lists (the rest are counted).
const PREVIEW_ROWS := 3

var state: GameState = null
var viewer_fid := ""  # the faction at the controls
var showing_fid := ""  # whose path is shown: the viewer's, or the enemy's (read-only)
var orders: Array = []  # the viewer's queued orders this turn
var can_order := false  # the viewer is giving orders now
var status_text := ""
var title_label: Label
var people_label: Label
var own_tab: Button
var magic_tab: Button  # M5-5: the arcana and the battle spellbook, in a game with magic
var showing_magic := false  # M5-5: the Magic tab is open
var spellbook_checks := {}  # M5-5: spell id -> its on/off CheckBox (for tests)
var enemy_tabs: HBoxContainer
var close_button: Button
var tree_box: HBoxContainer
var tree_scroll: ScrollContainer  # #287: the tree scrolls in the body when it is taller
var tree_more: ScrollMore  # #287: the fade and "More" over the tree's bottom edge while more of it is below
var links: Control
var sidebar: VBoxContainer
var status_label: Label
var sidebar_scroll: ScrollContainer
var footer_label: Label
var cards := {}  # node id -> the card's PanelContainer (for tests and the links layer)
var buttons := {}  # node id -> its action button
var queue_buttons := {}  # 12-22: node id -> its Queue button
var pictures := {}  # 12-22: node id -> its picture on the card (null for none)
var banner_slot: CenterContainer  # 12-22: the path's own picture, beside the title
var help_button: Button  # 12-22: "?": what the foot of the panel used to say, on hover; a click opens the codex's research page
var queue_rows := {}  # 12-22: node id -> its row under "Then" in the sidebar


func _init() -> void:
	name = "ResearchPanel"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


## Shows the viewer's own path. `p_orders` are its queued orders; `p_can_order` is whether it can give
## orders now (its own turn).
## What End turn will research by itself (the chip's "auto"): nothing is queued and the viewer is giving orders, as
## GameSession.carried_research. "" otherwise.
func carried_research() -> String:
	if state == null or not can_order or AscensionRules.queued_research(orders, state, viewer_fid) != null:
		return ""
	return AscensionRules.carry_on(state, viewer_fid)


func show_for(p_state: GameState, p_viewer: String, p_orders: Array = [], p_can_order: bool = true) -> void:
	state = p_state
	viewer_fid = p_viewer
	orders = p_orders.duplicate()
	can_order = p_can_order
	showing_fid = p_viewer
	showing_magic = false
	status_text = ""
	refresh()
	tree_scroll.scroll_vertical = 0
	visible = true


## The enemy's path, read-only (public facts only).
func show_enemy(fid: String) -> void:
	showing_fid = fid
	showing_magic = false
	refresh()
	tree_scroll.scroll_vertical = 0  # #287: a new tab opens at its top (an order on the same tab keeps the place)


func show_own() -> void:
	showing_fid = viewer_fid
	showing_magic = false
	refresh()
	tree_scroll.scroll_vertical = 0


## M5-5: your arcana and battle spellbook (a game with magic only).
func show_magic() -> void:
	if state == null or not MagicRules.has_magic(state):
		return
	showing_fid = viewer_fid
	showing_magic = true
	refresh()
	tree_scroll.scroll_vertical = 0


## New orders (after one was queued or cancelled) without leaving the tab.
func set_orders(p_orders: Array, p_status: String = "") -> void:
	orders = p_orders.duplicate()
	status_text = p_status
	refresh()


func is_own() -> bool:
	return showing_fid == viewer_fid


func close() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		if is_inside_tree():
			get_viewport().set_input_as_handled()


const BANNER_SIZE := Vector2(300, 75)


## 12-22: the foot of the panel (who sees what, how to read a number) is the "?" button's hover now, not a paragraph on screen.
func _sync_help() -> void:
	footer_label.visible = false
	help_button.tooltip_text = TooltipText.plain("About this screen", "%s\n\nClick for the codex's page on research." % footer_label.text)


## Rebuilds the tree, the sidebar and the tabs.
func refresh() -> void:
	cards.clear()
	buttons.clear()
	pictures.clear()
	queue_buttons.clear()
	for c in banner_slot.get_children():
		banner_slot.remove_child(c)
		c.queue_free()
	spellbook_checks.clear()
	for box in [tree_box, sidebar, enemy_tabs]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	if state == null or state.find_faction(showing_fid) == null:
		return
	magic_tab.visible = MagicRules.has_magic(state)
	if showing_magic and is_own() and MagicRules.has_magic(state):
		_refresh_magic()
		return
	showing_magic = false
	magic_tab.button_pressed = false
	var own := is_own()
	var f := state.find_faction(showing_fid)
	var path := AscensionRules.path_name(showing_fid)
	title_label.text = "Research: %s" % path.capitalize() if own else "Enemy path: %s, %s (read-only)" % [f.faction_name, path.capitalize()]
	if not own and FogView.active(state):
		title_label.text = "Enemy path: %s, %s (what you know)" % [f.faction_name, path.capitalize()]
	title_label.tooltip_text = TooltipText.plain(title_label.text, RulesCodex.text(String(AscensionRules.path_data(showing_fid).get("codex", "path"))))
	CodexLink.attach(title_label, String(AscensionRules.path_data(showing_fid).get("codex", "path")), codex_requested.emit)
	var people := AscensionRules.people_name(state, showing_fid)
	people_label.text = "%s · %s" % [f.faction_name, people] if not people.is_empty() else f.faction_name
	people_label.tooltip_text = TooltipText.plain(people_label.text, AscensionRules.province_rule_sentence(state, showing_fid, own) if not people.is_empty()
		else "Not transformed yet. %s" % RulesCodex.text("transformation"))
	CodexLink.attach(people_label, "transformation", codex_requested.emit)
	var banner := PathArt.header(showing_fid)
	banner_slot.visible = banner != null
	if banner != null:
		banner_slot.add_child(PathArt.rect(banner, BANNER_SIZE))
	own_tab.button_pressed = own
	own_tab.text = "Your path"
	for other in state.factions:
		if other.id == viewer_fid:
			continue
		var tab := Button.new()
		tab.name = "EnemyTab_%s" % other.id.validate_node_name()
		tab.text = "Enemy path: %s" % other.faction_name
		tab.toggle_mode = true
		tab.button_pressed = showing_fid == other.id
		tab.focus_mode = Control.FOCUS_NONE
		tab.add_theme_font_size_override("font_size", 16)
		tab.tooltip_text = TooltipText.plain("The %s's path" % other.faction_name, "What they have researched, the Oath they swore and their research per turn are public. What they are researching is not.")
		if FogView.active(state):
			tab.tooltip_text = TooltipText.plain("The %s's path" % other.faction_name, "Under fog of war you see only what you have learned of it: the Oath they swore and their transformation, which everyone hears of, and the nodes you saw at work in a battle you fought. What they are researching is never shown.")
		CodexLink.attach(tab, "path", codex_requested.emit)
		tab.pressed.connect(show_enemy.bind(other.id))
		enemy_tabs.add_child(tab)
	if DeepResearch.is_deep(state, showing_fid):  # 12-22 (Research: Deep): the Common Lore and four roads, as rows
		tree_box.add_child(_deep_tree(own))
	else:
		for col in PathView.columns(state, showing_fid, orders if own else [], own):
			tree_box.add_child(_column(col, own))
	_set_status(status_text if own else "")
	_fill_sidebar(own)
	footer_label.text = "Your research target is yours alone: the enemy sees what you have researched and the Oath you swore, never what you are researching. Hover a number for where it comes from; right-click it, or press F1, for its codex entry." if own \
		else "Read-only. Everything here is public: what they researched and when, the Oath they swore and their research per turn. What they are researching now is their secret, as yours is to them."
	if FogView.active(state):  # M5-2
		footer_label.text = "Under fog of war the enemy learns of your path only what they see: your Oath and transformation, and the nodes at work in battles they fight. Hover a number for where it comes from; right-click it, or press F1, for its codex entry." if own \
			else "Read-only, and only what you know: the Oath they swore and their transformation, which everyone hears of, and the nodes you saw at work in battles you fought. They may have more. Their research per turn counts only those, from the land they hold."
	_sync_help()
	links.queue_redraw()


## The order line: its slot stays whether or not it has text (see STATUS_LINES), and the whole line shows on hover.
func _set_status(text: String) -> void:
	status_label.text = text
	status_label.visible = true
	status_label.tooltip_text = TooltipText.plain("Your research order", text) if not text.is_empty() else ""


## M5-5: the Magic tab: the two school columns, and the sidebar's research lines and battle spellbook.
func _refresh_magic() -> void:
	var f := state.find_faction(viewer_fid)
	var book := DeepResearch.is_deep(state, viewer_fid)  # 12-30: on a deep tree the spells come with the roads: this is the book of them
	title_label.text = "Magic: your spells" if book else "Research: Magic (the arcana)"
	banner_slot.visible = false
	title_label.tooltip_text = TooltipText.plain(title_label.text, RulesCodex.text("arcana"))
	CodexLink.attach(title_label, "arcana", codex_requested.emit)
	var names := []
	for sc in MagicRules.schools(viewer_fid):
		names.append(MagicRules.school_name(String(sc)))
	people_label.text = "%s · %s" % [f.faction_name, " and ".join(names)]
	people_label.tooltip_text = TooltipText.plain(people_label.text, RulesCodex.text("magic"))
	CodexLink.attach(people_label, "magic", codex_requested.emit)
	own_tab.button_pressed = false
	magic_tab.button_pressed = true
	for other in state.factions:
		if other.id == viewer_fid:
			continue
		var tab := Button.new()
		tab.name = "EnemyTab_%s" % other.id.validate_node_name()
		tab.text = "Enemy path: %s" % other.faction_name
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.add_theme_font_size_override("font_size", 16)
		tab.tooltip_text = TooltipText.plain("The %s's path" % other.faction_name, "What they have researched, the Oath they swore and their research per turn are public. What they are researching is not.")
		CodexLink.attach(tab, "path", codex_requested.emit)
		tab.pressed.connect(show_enemy.bind(other.id))
		enemy_tabs.add_child(tab)
	for col in MagicView.columns(state, viewer_fid, orders):
		tree_box.add_child(_magic_column(col))
	_set_status(status_text)
	_fill_magic_sidebar()
	footer_label.text = "Spells come with the roads: choose those under Your path. Hover a spell for its numbers; F1 for its codex entry." if book else "Spells use the same research pool as your path, one target at a time; only your Oath opens a greater working. Hover a card for its numbers; F1 for its codex entry."
	_sync_help()
	links.queue_redraw()


func _magic_column(col: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "School_%s" % String(col.school)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	var h := _label(box, "School of %s" % String(col.title), 18, UiPalette.GILT)
	h.name = "SchoolTitle"
	_tip(h, "School of %s" % String(col.title), RulesCodex.text(String(col.codex)), String(col.codex))
	var row := HBoxContainer.new()
	row.name = "Mastery"
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var head := _label(row, "Mastery:", 15, UiPalette.TEXT_SECONDARY)
	_tip(head, "Mastery", RulesCodex.text("mastery"), "mastery")
	head.set_meta("rule_text", true)
	for line in col.mastery:
		var l := _label(row, String(line.text), 14, UiPalette.TEXT_PRIMARY)
		_bd(l, line.breakdown)
	for c in col.cards:
		box.add_child(_card(c, true))
	return box


func _fill_magic_sidebar() -> void:
	var s := PathView.sidebar(state, viewer_fid, orders, true, carried_research())
	_heading(sidebar, "Research", "research_points")  # 12-22 (too much text): one line each, the rest on hover, as on the path's tab
	var rate := _label(sidebar, String(s.rate_glance), 17, UiPalette.TEXT_PRIMARY)
	rate.name = "RateLabel"
	_bd(rate, s.rate)
	var target := _label(sidebar, String(s.target_glance) if not String(s.target_glance).is_empty() else "Nothing chosen", 15, UiPalette.TEXT_SECONDARY)
	target.name = "TargetText"
	_bd(target, _with_words(s.progress, String(s.target_text)))
	if bool(s.complete):
		var sold := _label(sidebar, "Nothing is left to research: each turn your research is sold for gold.", 15, UiPalette.GILT)
		sold.name = "SoldLabel"
		sold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bd(sold, Breakdown.research_sold(state, viewer_fid))
	sidebar.add_child(HSeparator.new())
	_heading(sidebar, "Battle spellbook", "spellbook")
	var how := _label(sidebar, "Each round casters cast the first useful spell nobody on their side has cast yet. Tick a spell on or off; the arrows reorder.", 15, UiPalette.TEXT_SECONDARY)
	how.name = "SpellbookHow"
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip(how, "Battle spellbook", RulesCodex.text("spellbook"), "spellbook")
	how.set_meta("rule_text", true)
	var book := MagicView.spellbook(state, viewer_fid, orders)
	for r in MagicView.spellbook_rows(state, viewer_fid, orders):
		sidebar.add_child(_spellbook_row(r, book))
	_fill_spellbook_preview()
	sidebar.add_child(HSeparator.new())
	var casters := _label(sidebar, MagicView.casters_text(state, viewer_fid), 13, UiPalette.TEXT_SECONDARY)
	casters.name = "CastersText"
	casters.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip(casters, "Casters", "%s\n\n%s" % [RulesCodex.text("caster"), RulesCodex.text("mage")], "caster")
	casters.set_meta("rule_text", true)


## M5-8 (§5.1, §11.2): what each of your caster armies will cast, from the real cast step with the spellbook as it stands
## (queued changes included): one block a province, at most PREVIEW_ROWS of them, the rest named. The tooltip says why each
## cast is what it is.
func _fill_spellbook_preview() -> void:
	var previews := MagicView.spellbook_preview(state, viewer_fid, orders)
	var box := VBoxContainer.new()
	box.name = "SpellbookPreview"
	box.add_theme_constant_override("separation", 1)
	sidebar.add_child(box)
	if previews.is_empty():
		var none := _label(box, MagicView.no_caster_hint(state, viewer_fid), 15, UiPalette.TEXT_DISABLED)
		none.name = "PreviewNone"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.set_meta("rule_text", true)
		return
	var head := _label(box, "What your casters will cast, round 1", 15, UiPalette.GILT)
	head.name = "PreviewHead"
	_tip(head, "What your casters will cast", RulesCodex.text("spellbook_preview"), "spellbook_preview")
	head.set_meta("rule_text", true)
	for i in mini(previews.size(), PREVIEW_ROWS):
		var pv: Dictionary = previews[i]
		var title := _label(box, String(pv.title), 13, UiPalette.TEXT_PRIMARY)
		title.name = "PreviewTitle_%s" % String(pv.province)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip(title, String(pv.title), String(pv.tooltip), "spellbook_preview")
		title.set_meta("rule_text", true)
		_preview_icons(box, pv)
		var k := 0
		for line in pv.lines:
			var l := _label(box, String(line), 12, UiPalette.TEXT_SECONDARY)
			l.name = "PreviewLine_%s_%d" % [String(pv.province), k]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_tip(l, String(pv.title), String(pv.tooltip), "spellbook_preview")
			l.set_meta("rule_text", true)
			k += 1
	if previews.size() > PREVIEW_ROWS:
		var more := _label(box, "and %d more armies with casters" % (previews.size() - PREVIEW_ROWS), 12, UiPalette.TEXT_DISABLED)
		more.name = "PreviewMore"


## UI-ICONS (#233): under a preview's title, the icons of the spells its casters will cast in the open, in the order they cast them
## (the preview's own casts, Forecast.spellbook_preview); nothing when none of them has its icon yet.
func _preview_icons(box: VBoxContainer, pv: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.name = "PreviewSpells_%s" % String(pv.province)
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seen := {}
	for c in Dictionary(pv.get("preview", {})).get("open", {}).get("casts", []):
		var sid := String(c.get("spell", ""))
		if String(c.get("faction", "")) != viewer_fid or seen.has(sid):
			continue
		seen[sid] = true
		var icon := SpellIcons.rect(sid, 20)
		if icon != null:
			icon.tooltip_text = String(c.get("name", ""))
			row.add_child(icon)
	if row.get_child_count() > 0:
		box.add_child(row)
	else:
		row.free()


## One spellbook row: on or off, the spell, whether your casters can cast it now, and the arrows.
func _spellbook_row(r: Dictionary, book: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = "Spell_%s" % String(r.spell)
	row.add_theme_constant_override("separation", 6)
	var sid := String(r.spell)
	var icon := SpellIcons.rect(sid, 22)  # UI-ICONS (#233)
	if icon != null:
		row.add_child(icon)
	var check := CheckBox.new()
	check.name = "On"
	check.text = String(r.name)
	check.button_pressed = bool(r.on)
	check.focus_mode = Control.FOCUS_NONE
	check.add_theme_font_size_override("font_size", 15)
	check.disabled = not can_order
	check.tooltip_text = TooltipText.plain(String(r.name), String(r.tooltip))
	CodexLink.attach(check, String(r.codex), codex_requested.emit)
	check.toggled.connect(func(on: bool): _request_spellbook(MagicView.toggled(book, sid, on)))
	row.add_child(check)
	spellbook_checks[sid] = check
	var status := _label(row, String(r.status), 12, UiPalette.POSITIVE if bool(r.known) else UiPalette.TEXT_DISABLED)
	status.name = "Status"
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tip(status, String(r.name), String(r.tooltip), String(r.codex))
	status.set_meta("rule_text", true)
	for step in [-1, 1]:
		var b := Button.new()
		b.name = "Up" if step < 0 else "Down"
		b.text = "▲" if step < 0 else "▼"
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not can_order or (step < 0 and bool(r.first)) or (step > 0 and bool(r.last))
		b.tooltip_text = "Move %s %s the spellbook: casters try the spells in order." % [String(r.name), "up" if step < 0 else "down"]
		var by := int(step)
		b.pressed.connect(func(): _request_spellbook(MagicView.moved(book, sid, by)))
		row.add_child(b)
	return row


func _request_spellbook(book: Dictionary) -> void:
	spellbook_requested.emit(book.order, book.off)


func _column(col: Dictionary, own: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "Column_%s" % String(col.kind)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	var h := Label.new()
	h.text = String(col.title)
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", UiPalette.GILT)
	h.tooltip_text = TooltipText.plain(String(col.title), RulesCodex.text(String(col.codex)))
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	CodexLink.attach(h, String(col.codex), codex_requested.emit)
	box.add_child(h)
	var fork: bool = String(col.kind) == PathData.OATH or String(col.kind) == PathData.TRANSFORMATION
	for i in col.cards.size():
		if fork and i > 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 22)
			box.add_child(gap)
		box.add_child(_card(col.cards[i], own))
	return box


## 12-22 (Research: Deep, docs/design-notes/tech-trees-1222.md "The screen"): the deep tree. One line that says who you are, the
## Common Lore as a strip, then a band a road with its six steps left to right. A card is a name, one short line and a price;
## the full effect, the reason and the price's breakdown are on hover.
func _deep_tree(own: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "DeepTree"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	var view := PathView.view_state(state, showing_fid, orders) if own else state
	var here := DeepResearch.identity_line(view, showing_fid) if own else _their_identity()
	var who := _label(box, here, 17, UiPalette.GILT)
	who.name = "Identity"
	_tip(who, "Your road", RulesCodex.text("deep_research"), "deep_research")
	for row in PathView.deep_rows(state, showing_fid, orders if own else [], own):
		var band := PanelContainer.new()
		band.name = "Road_%s" % (String(row.road) if not String(row.road).is_empty() else "common")
		var style := StyleBoxFlat.new()
		var tint: Color = Color.html(String(row.colour)) if not String(row.colour).is_empty() else Color("#8f9ca6")  # as light as the roads' own: on the dark border's tint the Crown's look wrote white on cream (players, round 4)
		style.bg_color = Color(tint, 0.22 if bool(row.sworn) else 0.10)
		style.border_color = tint if bool(row.sworn) else Color(tint, 0.35)
		style.set_border_width_all(2 if bool(row.sworn) else 1)
		style.set_corner_radius_all(6)
		style.set_content_margin_all(3)
		band.add_theme_stylebox_override("panel", style)
		box.add_child(band)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		band.add_child(line)
		var head := VBoxContainer.new()
		head.custom_minimum_size = Vector2(112, 0)
		head.add_theme_constant_override("separation", 0)
		line.add_child(head)
		var title := _label(head, RulerRules._cap(String(row.title)), 15, UiPalette.TEXT_PRIMARY)
		title.name = "RoadTitle"
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip(title, RulerRules._cap(String(row.title)), RulesCodex.text(String(row.codex)), String(row.codex))
		var sub := _label(head, ("You are %s" % String(row.identity)) if bool(row.sworn) else String(row.identity), 12,
			UiPalette.GILT if bool(row.sworn) else UiPalette.TEXT_SECONDARY)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var opens := 0
		for c in row.cards:
			opens = maxi(opens, int(c.get("opens_breadth", 0)))
		if opens > 0:  # Breadth is said where it is paid: on the road that would be opened
			var mark := _label(head, "Opening it: +%d to all" % opens, 11, UiPalette.GILT)
			mark.name = "Breadth"
			_tip(mark, "Breadth", "Every road you open beyond your first adds %d to the price of everything you research after it." % opens, "deep_research")
		for c in row.cards:
			line.add_child(_deep_card(c, own))
	return box


## Research: Two tracks. The Oath track in the panel's second column, under what is being researched: what you hold, the three
## steps and their prices, and the deed that would pay next. One line a step; the rest on hover and in the Codex.
func _oath_column(parent: Control, view: GameState) -> void:
	var col := DeepResearch.oath_column(view, showing_fid)
	var codex := "deeds_%s" % showing_fid
	parent.add_child(HSeparator.new())
	var band := VBoxContainer.new()
	band.name = "OathTrack"
	band.add_theme_constant_override("separation", 2)
	parent.add_child(band)
	var held := _label(band, ("%s stands at %d" if String(col.mode) == "tide" else "%s: %d held") % [String(col.name), int(col.held)], 17, UiPalette.GILT)
	held.name = "Held"
	_tip(held, "%s: the Oath track" % String(col.name), String(col.text), codex)
	for st in col.steps:
		var colour: Color = UiPalette.TEXT_SECONDARY
		if String(st.state) == "done":
			colour = STATE_COLOURS.get(AscensionRules.RESEARCHED, UiPalette.TEXT_PRIMARY)
		elif String(st.state) != "open":
			colour = UiPalette.TEXT_PRIMARY
		var l := _label(band, String(st.line), 15, colour)
		l.name = "Step_%s" % String(st.step)
		l.clip_text = true
		l.set_meta("state", String(st.state))
		var how := "Taken the turn your %s stands at %d. %s is never spent." % [String(col.name), int(st.price), String(col.name)] \
			if String(col.mode) == "tide" else "Paid in %s, not research: %d. Taken the turn you hold enough." % [String(col.name), int(st.price)]
		_tip(l, String(st.name), how if String(st.state) != "done" else "Done.", "oath_track")
		if String(st.state) == "chosen" or String(st.state) == "ready":
			var bar := ProgressBar.new()
			bar.name = "OathProgress"
			bar.max_value = maxf(1.0, float(st.price))
			bar.value = minf(float(col.held), float(st.price))
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0, 10)
			band.add_child(bar)
	if not String(col.deed_line).is_empty():
		var deed := _label(band, String(col.deed_line), 15, UiPalette.GILT)
		deed.name = "NextDeed"
		deed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip(deed, "The next deed that would pay", String(col.text), codex)


## An enemy's deep tree, in public words: the road it swore, or that it has sworn none.
func _their_identity() -> String:
	var who := DeepResearch.identity(state, showing_fid)
	var f := state.find_faction(showing_fid)
	return "They are %s." % who if not who.is_empty() else "The %s have sworn no road yet." % (f.faction_name if f != null else "enemy")


## One small card of the deep tree (PathView.card with its deep fields).
func _deep_card(c: Dictionary, own: bool) -> PanelContainer:
	var nid := String(c.node)
	var st := String(c.state)
	var panel := PanelContainer.new()
	panel.name = "Card_%s" % nid.validate_node_name()
	panel.set_meta("node", nid)
	panel.set_meta("state", st)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL_RAISED if st != AscensionRules.CLOSED else UiPalette.PANEL_BG
	var accent: Color = STATE_COLOURS.get(st, UiPalette.PANEL_BORDER)
	style.border_color = accent
	style.set_border_width_all(3 if st == AscensionRules.RESEARCHING or bool(c.get("is_deep_oath", false)) else 1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(140, 76)
	if st == AscensionRules.CLOSED:
		panel.modulate = Color(1, 1, 1, 0.5)
	var hover := "%s\n\n%s%s" % [String(c.detail), String(c.state_line), ("\n" + String(c.reason)) if not String(c.reason).is_empty() else ""]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var name_label := _label(box, String(c.name), 13, UiPalette.TEXT_PRIMARY if st != AscensionRules.CLOSED else UiPalette.TEXT_DISABLED)
	name_label.name = "Name"
	name_label.clip_text = true
	name_label.tooltip_text = TooltipText.plain("%s (%s)" % [String(c.name), String(c.kind_name)], hover)
	CodexLink.attach(name_label, String(c.codex), codex_requested.emit)
	var effect := _label(box, String(c.get("short", c.effect)), 11, UiPalette.TEXT_SECONDARY)
	effect.name = "Effect"
	if get_viewport_rect().size.y >= 860.0 if is_inside_tree() else false:
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # "Teaches Dawn Bles", with half the page empty (players, round 4)
		effect.max_lines_visible = 2
		effect.custom_minimum_size.y = 34
	else:
		effect.clip_text = true
		effect.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	effect.tooltip_text = TooltipText.plain(String(c.name), hover)
	effect.set_meta("rule_text", true)
	CodexLink.attach(effect, String(c.codex), codex_requested.emit)
	var words := "Done" if st == AscensionRules.RESEARCHED else ("Closed" if st == AscensionRules.CLOSED else "%d" % int(c.cost))
	var coin := String(c.get("currency", ""))
	if not coin.is_empty() and st != AscensionRules.RESEARCHED and st != AscensionRules.CLOSED:
		words = "%d %s%s" % [int(c.cost), coin, " · chosen" if st == AscensionRules.RESEARCHING else ""]
	elif st == AscensionRules.RESEARCHING:
		words = "%d · researching" % int(c.cost)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 3)
	box.add_child(foot)
	var number := _label(foot, words, 12, STATE_COLOURS.get(st, UiPalette.TEXT_PRIMARY))
	number.name = "Numbers"
	number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	number.set_meta("breakdown", c.breakdown)
	number.tooltip_text = TooltipText.from_breakdown(c.breakdown)
	CodexLink.attach(number, "deep_research", codex_requested.emit)
	if own:
		var b := _deep_button(c)
		if b != null:
			foot.add_child(b)
			buttons[nid] = b
		var q := _queue_button(c)
		if q != null:
			q.add_theme_font_size_override("font_size", 11)
			q.custom_minimum_size = Vector2(0, 20)
			q.text = "Queue" if String(q.text).begins_with("Queue") else String(q.text)
			foot.add_child(q)
			queue_buttons[nid] = q
	cards[nid] = panel
	return panel


## The small card's button: Research on a node open to research; Swear on an open Oath, whose hover says what it closes (the
## order's own line says it again, and nothing is closed until the Oath is done).
func _deep_button(c: Dictionary) -> Button:
	if String(c.state) != AscensionRules.AVAILABLE:
		return null
	var nid := String(c.node)
	var b := Button.new()
	b.name = "Action"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	b.custom_minimum_size = Vector2(0, 20)
	b.text = "Swear" if bool(c.get("is_deep_oath", false)) else "Research"
	b.tooltip_text = TooltipText.plain("%s %s" % [b.text, String(c.name)], "Makes it your research target: %s %s" % [
		String(Forecast.research(state, viewer_fid, orders, nid).get("text", "")), RulesCodex.text("research_order")])
	b.disabled = not can_order
	b.pressed.connect(func(): research_requested.emit(nid))
	CodexLink.attach(b, "lock_in" if bool(c.get("is_deep_oath", false)) else "research_order", codex_requested.emit)
	return b


## One node card: name, kind, effect, state with reason, cost and ETA, and its button.
func _card(c: Dictionary, own: bool) -> PanelContainer:
	var nid := String(c.node)
	var panel := PanelContainer.new()
	panel.name = "Card_%s" % nid.validate_node_name()
	panel.set_meta("node", nid)
	panel.set_meta("state", String(c.state))
	var st := String(c.state)
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL_RAISED if st != AscensionRules.CLOSED else UiPalette.PANEL_BG
	var accent: Color = STATE_COLOURS.get(st, UiPalette.PANEL_BORDER)
	if not String(c.colour).is_empty() and st != AscensionRules.CLOSED:
		accent = PathView.FORK_COLOURS.get(String(c.colour), accent) if st != AscensionRules.RESEARCHING else UiPalette.GILT
	style.border_color = accent
	style.set_border_width_all(3 if st == AscensionRules.RESEARCHING else 2)
	style.set_corner_radius_all(6)
	var compact := bool(c.get("compact", false))  # M5-5: an arcana card puts its kind on the name's line
	style.set_content_margin_all(8 if compact else 10)  # M5-8: the Magic tab's cards are a line taller (the delay), so they are tighter
	panel.add_theme_stylebox_override("panel", style)
	var page := bool(c.get("page", false))  # 12-30: a spell on a deep tree: read here, taught by a road
	if st == AscensionRules.CLOSED and not page:
		panel.modulate = Color(1, 1, 1, 0.6)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1 if compact else 3)
	panel.add_child(box)
	var top: Container = box
	if compact:
		top = HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		box.add_child(top)
	var spell_icon := SpellIcons.rect(nid, 34) if compact else null  # UI-ICONS (#233): an arcana card's spell wears its icon
	if spell_icon != null:
		top.add_child(spell_icon)
	# 12-22 (the owner: art for the paths; and "too much text on screen"): a path card is its picture, its name, one effect line and
	# its cost. The kind, the full effect with today's numbers and the reason a node is closed are on hover (and "What it brings").
	var glance := not compact
	if glance:
		var wide := String(c.kind) == PathData.TRANSFORMATION or bool(c.is_oath)
		var pic := _card_picture(nid, Vector2(0, TRANSFORMATION_ART_H if String(c.kind) == PathData.TRANSFORMATION else OATH_ART_H) if wide else NODE_ART)
		if pic != null and wide:
			pic.size_flags_horizontal = Control.SIZE_FILL
			box.add_child(pic)
		top = HBoxContainer.new()  # the picture (a small node's), the name, the cost
		top.add_theme_constant_override("separation", 10)
		box.add_child(top)
		if pic != null and not wide:
			top.add_child(pic)
		pictures[nid] = pic
	var name_label := _label(top, String(c.name), 18, UiPalette.TEXT_PRIMARY if st != AscensionRules.CLOSED or page else UiPalette.TEXT_DISABLED)
	name_label.name = "Name"
	name_label.tooltip_text = TooltipText.plain(String(c.name), "%s%s" % [String(c.detail), ("\n\n" + String(c.reason)) if not String(c.reason).is_empty() else ""])
	CodexLink.attach(name_label, String(c.codex), codex_requested.emit)
	var kind := RulerRules._cap(String(c.kind_name))  # "Tier II", "Oath", "Transformation"
	if not String(c.branch).is_empty():
		kind = "%s · %s" % [kind, AscensionRules.branch_name(String(c.branch))]
	if glance:
		name_label.tooltip_text = TooltipText.plain("%s (%s)" % [String(c.name), kind], "%s%s" % [String(c.detail), ("\n\n" + String(c.reason)) if not String(c.reason).is_empty() else ""])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		top.add_child(_cost_chip(nid, int(c.cost)))
	else:
		var kind_label := _label(top, kind, 15, UiPalette.TEXT_SECONDARY)
		kind_label.name = "Kind"
		kind_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		kind_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not page:
			top.add_child(_cost_chip(nid, int(c.cost)))  # 12-22: an arcana card says its cost once too, here, and has no line for it
	var effect := _label(box, String(c.get("short", c.effect)) if glance else String(c.effect), 14, UiPalette.TEXT_SECONDARY)
	effect.name = "Effect"
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not glance:
		effect.max_lines_visible = 2  # 12-22: two rows on an arcana card too; the whole of it is the hover
	if glance:
		# two rows at most, the rest behind "…" and on hover. A trimmed label asks for no height of its own, so it is given the rows it
		# needs at the card's text width.
		effect.max_lines_visible = 2
		effect.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var font := effect.get_theme_font("font")
		var px := effect.get_theme_font_size("font_size")
		var row_h := font.get_height(px) + float(effect.get_theme_constant("line_spacing"))
		var rows := int(round(font.get_multiline_string_size(effect.text, HORIZONTAL_ALIGNMENT_LEFT, CARD_TEXT_W, px).y / font.get_height(px)))
		effect.custom_minimum_size.y = ceilf(row_h * clampi(rows, 1, 2))
		effect.clip_text = true
	effect.tooltip_text = TooltipText.plain(String(c.name), String(c.detail))
	effect.set_meta("rule_text", true)  # the node's rule, as in the codex; its numbers now are in the tooltip
	CodexLink.attach(effect, String(c.codex), codex_requested.emit)
	var state_label := _label(box, String(c.get("glance", c.state_line)) if glance else String(c.state_line), 15, STATE_COLOURS.get(st, UiPalette.TEXT_PRIMARY) if not page or String(c.state_line) == "Known" else UiPalette.GILT)
	state_label.name = "State"
	state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var reason := String(c.reason)
	# The state line's numbers (ETA, the turn it was done) are the card's breakdown; for a node that needs
	# something or is closed, its description is the plain reason.
	state_label.set_meta("breakdown", c.breakdown)
	state_label.tooltip_text = TooltipText.from_breakdown(c.breakdown)
	CodexLink.attach(state_label, "fork" if st == AscensionRules.CLOSED else "research_order", codex_requested.emit)
	if st == AscensionRules.CLOSED and own and not glance and not page:
		var why := _label(box, reason, 15, UiPalette.TEXT_DISABLED)
		why.name = "Reason"
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.set_meta("breakdown", c.breakdown)
		why.tooltip_text = TooltipText.from_breakdown(c.breakdown)
		CodexLink.attach(why, "fork", codex_requested.emit)
	if not String(c.get("delay_line", "")).is_empty():  # M5-8 (§4, §11.2): what researching this first does to your transformation
		var delay: Dictionary = c.delay
		var d := _label(box, String(c.delay_line), 13, UiPalette.GILT if int(delay.delay) > 0 else UiPalette.TEXT_SECONDARY)
		d.name = "Delay"
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.set_meta("breakdown", delay.breakdown)
		d.tooltip_text = TooltipText.from_breakdown(delay.breakdown)
		CodexLink.attach(d, "arcana", codex_requested.emit)
	if own and not page:
		var b := _card_button(c)
		if b != null:
			if compact:  # M5-8: the button sits on the name's line, so the card is a line shorter
				b.add_theme_font_size_override("font_size", 15)
				b.custom_minimum_size = Vector2(0, 26)
				top.add_child(b)
			else:
				box.add_child(b)
			buttons[nid] = b
		var q := _queue_button(c)  # 12-22: line it up behind what is being researched
		if q != null:
			if compact:
				q.custom_minimum_size = Vector2(0, 26)
				top.add_child(q)
			else:
				box.add_child(q)
			queue_buttons[nid] = q
	cards[nid] = panel
	return panel


## "10" beside the research flask: a card's cost, said once, with the breakdown of where the number comes from.
func _cost_chip(nid: String, cost: int) -> HBoxContainer:
	var cost_row := HBoxContainer.new()
	cost_row.name = "CostRow"
	cost_row.add_theme_constant_override("separation", 3)
	cost_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var flask := TextureRect.new()
	flask.texture = UiIcons.icon("research", 16)
	flask.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	flask.modulate = UiPalette.TEXT_SECONDARY
	flask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.add_child(flask)
	var cost_label := _label(cost_row, str(cost), 15, UiPalette.TEXT_PRIMARY)
	cost_label.name = "Cost"
	cost_label.set_meta("breakdown", PathView.cost_breakdown(nid))
	cost_label.tooltip_text = TooltipText.from_breakdown(PathView.cost_breakdown(nid))
	CodexLink.attach(cost_label, "research", codex_requested.emit)
	return cost_row


const TRANSFORMATION_ART_H := 104.0
const OATH_ART_H := 92.0
const NODE_ART := Vector2(52, 52)
const CARD_TEXT_W := 228.0  # a card's text width in the four-column tree


## 12-22: the node's picture (PathArt: concept art, a unit's portrait, a terrain's plate), or the faction's crest where no approved
## art fits yet; null when there is not even that. A tier I or II node wears a small square (a portrait's face); an Oath and a
## transformation a strip across the card.
func _card_picture(nid: String, size: Vector2) -> Control:
	var art := PathArt.pick(nid, showing_fid)
	var tex: Texture2D = art.texture
	var gap := tex == null
	if gap:
		tex = Art.banner(showing_fid)
	if tex == null:
		return null
	if size.x > 0.0 and String(art.kind) == "unit":
		tex = Art.face(tex)
	var pic := PathArt.rect(tex, size, String(art.kind) == "unit" or gap)
	pic.set_meta("art", String(art.kind))
	return pic


## 12-22 research queue: the card's "Queue" (PathView.queue_offer): shown once something is being researched, on a node that could
## wait behind it; "In queue: 2nd" on one that already does. None on the target, on researched and closed nodes.
func _queue_button(c: Dictionary) -> Button:
	var offer := PathView.queue_offer(state, viewer_fid, String(c.node), orders)
	if not bool(offer.show):
		return null
	var b := Button.new()
	b.name = "Queue"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.text = String(offer.text)
	b.disabled = not bool(offer.ok) or not can_order
	b.tooltip_text = TooltipText.plain(String(offer.title), String(offer.tooltip))
	var nid := String(c.node)
	if AscensionRules.is_oath(nid):
		b.text = "Queue… (preview first)"
		b.pressed.connect(func(): queue_preview_requested.emit(nid))
	else:
		b.pressed.connect(func(): plan_requested.emit(AscensionRules.plan(state, viewer_fid, orders) + [nid]))
	CodexLink.attach(b, "research_order", codex_requested.emit)
	return b


## 12-22 research queue: "Then", under Researching: each queued node with about when it is done, and Sooner, Later, Remove.
func _fill_queue() -> void:
	queue_rows = {}
	var rows := PathView.queue_rows(state, viewer_fid, orders)
	if rows.is_empty():
		return
	var head := _heading(sidebar, "Then", "research_order")
	head.name = "QueueHeading"
	for r in rows:
		var row := HBoxContainer.new()
		row.name = "QueueRow_%s" % String(r.node)
		row.add_theme_constant_override("separation", 4)
		var l := Label.new()
		l.name = "Text"
		l.text = String(r.text)
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.tooltip_text = TooltipText.plain(String(r.name), String(r.tooltip))
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(l)
		for act in r.actions:
			var b := Button.new()
			b.name = String(act.key).capitalize()
			b.text = String(act.text)
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", UiPalette.TYPE_FLOOR)
			b.custom_minimum_size = Vector2(30, 26)
			b.disabled = not can_order or (act.plan as Array).is_empty()
			b.tooltip_text = TooltipText.plain(String(act.title), String(act.tooltip))
			var next: Array = act.plan
			b.pressed.connect(func(): plan_requested.emit(next))
			row.add_child(b)
		sidebar.add_child(row)
		queue_rows[String(r.node)] = row


## The card's button: Research this; Swear… (opens the lock-in preview) on an open Oath; What it brings on a
## fork node that can't be ordered yet or is your current road. None on researched or closed nodes.
func _card_button(c: Dictionary) -> Button:
	var nid := String(c.node)
	var st := String(c.state)
	if st == AscensionRules.RESEARCHED and String(c.branch).is_empty():
		return null
	if st == AscensionRules.CLOSED:
		return null
	var fork := not String(c.branch).is_empty()
	if st != AscensionRules.AVAILABLE and not fork:
		return null  # an ordinary node being researched, or one that needs another first
	var b := Button.new()
	b.name = "Action"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	if c.is_oath and st == AscensionRules.AVAILABLE:
		b.text = "Swear… (preview first)"
		b.tooltip_text = TooltipText.plain("Swear %s" % AscensionRules.node_ref(nid), "Opens the lock-in preview: everything this side gives and everything it closes, before anything is queued. %s" % RulesCodex.text("lock_in"))
		b.disabled = not can_order
		b.pressed.connect(func(): preview_requested.emit(nid))
		CodexLink.attach(b, "lock_in", codex_requested.emit)
	elif st == AscensionRules.AVAILABLE:
		b.text = "Research this"
		b.tooltip_text = TooltipText.plain("Research %s" % String(c.name), "Makes it your research target: %s %s" % [
			String(Forecast.research(state, viewer_fid, orders, nid).get("text", "")), RulesCodex.text("research_order")])
		b.disabled = not can_order
		b.pressed.connect(func(): research_requested.emit(nid))
		CodexLink.attach(b, "research_order", codex_requested.emit)
	elif fork:
		b.text = "What it brings"
		b.tooltip_text = TooltipText.plain("What %s brings" % AscensionRules.branch_ref(String(c.branch)), "Opens the lock-in preview of this side of the fork: what you gain, what you lose access to, and your units before and after.")
		b.pressed.connect(func(): preview_requested.emit(nid))
		CodexLink.attach(b, "lock_in", codex_requested.emit)
	if b.disabled:
		b.tooltip_text = TooltipText.plain(b.text, "You can choose research only while you give orders for your own turn.")
	return b


func _fill_sidebar(own: bool) -> void:
	var s := PathView.sidebar(state, showing_fid, orders if own else [], own, carried_research() if own else "")
	# 12-22 (too much text): the sidebar is a glance too. One line for the pace and the pool, one for when the project is done, one
	# for each road; where each number comes from and the full forecast are on hover, as on the cards.
	_heading(sidebar, "Research", "research_points")
	var rate := _label(sidebar, String(s.rate_glance), 18, UiPalette.TEXT_PRIMARY)
	rate.name = "RateLabel"
	_bd(rate, s.rate)
	if not own:
		sidebar.add_child(HSeparator.new())
		_heading(sidebar, "Their Oath", "oath")
		var sw := _label(sidebar, String(s.sworn_text), 15, UiPalette.TEXT_PRIMARY)
		sw.name = "SwornLabel"
		sw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip(sw, String(s.sworn_text), RulesCodex.text("fork"), "fork")
		sw.set_meta("rule_text", true)
		if not String(s.people).is_empty():
			var p := _label(sidebar, AscensionRules.province_rule_sentence(state, showing_fid, false), 14, UiPalette.TEXT_SECONDARY)
			p.name = "TheirRule"
			p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_tip(p, String(s.people), RulesCodex.text("transformation"), "transformation")
			p.set_meta("rule_text", true)
		var secret := _label(sidebar, "What they are researching now is secret.", 15, UiPalette.TEXT_DISABLED)
		secret.name = "SecretLabel"
		secret.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip(secret, "Research targets are private", RulesCodex.text("research_order"), "research_order")
		return
	sidebar.add_child(HSeparator.new())
	_heading(sidebar, "Researching", "research")
	if String(s.target).is_empty():
		var none := _label(sidebar, String(s.target_text), 15, UiPalette.GILT if not s.complete else UiPalette.TEXT_SECONDARY)
		none.name = "TargetText"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bd(none, s.progress)
	else:
		var t := _label(sidebar, "%s: %d of %d%s" % [String(s.target_name), mini(int(s.pool), int(s.cost)), int(s.cost),
			" · auto" if not String(s.carried).is_empty() else ""], 17, UiPalette.GILT)
		t.name = "TargetLabel"
		_bd(t, s.progress)
		var bar := ProgressBar.new()
		bar.name = "TargetProgress"
		bar.max_value = maxf(1.0, float(s.cost))
		bar.value = minf(float(s.pool), float(s.cost))
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		bar.tooltip_text = TooltipText.from_breakdown(s.progress)
		sidebar.add_child(bar)
		var fc := _label(sidebar, String(s.target_glance), 15, UiPalette.TEXT_SECONDARY)
		fc.name = "TargetText"
		_bd(fc, _with_words(s.progress, String(s.target_text)))
	_fill_queue()
	var view := PathView.view_state(state, showing_fid, orders)
	if DeepResearch.is_tracks(view, showing_fid):
		_oath_column(sidebar, view)
	if not s.routes.is_empty():
		sidebar.add_child(HSeparator.new())
		_heading(sidebar, "Roads", "transformation")
		for r in s.routes:
			var l := _label(sidebar, String(r.glance), 15, PathView.FORK_COLOURS.get(String(AscensionRules.branch_data(String(r.branch)).get("colour", "")), UiPalette.TEXT_PRIMARY))
			l.name = "Route_%s" % String(r.branch)
			_bd(l, r.breakdown)
	sidebar.add_child(HSeparator.new())
	var sw := _label(sidebar, String(s.sworn_text), 14, UiPalette.TEXT_SECONDARY)
	sw.name = "SwornLabel"
	sw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip(sw, "Your Oath", RulesCodex.text("fork"), "fork")
	sw.set_meta("rule_text", true)
	if not status_label.text.is_empty():
		var whole := status_label.tooltip_text  # the whole order line (it may end in "..."), then where its numbers come from
		_bd(status_label, s.progress)
		status_label.tooltip_text = "%s\n\n%s" % [whole, status_label.tooltip_text]


## The breakdown `b` with `words` (the forecast's whole sentence) leading its description: what a glance line's hover says.
func _with_words(b: Dictionary, words: String) -> Dictionary:
	var out := b.duplicate(true)
	if not words.is_empty():
		out["description"] = ("%s %s" % [words, String(b.get("description", ""))]).strip_edges()
	return out


func _bd(l: Label, b: Dictionary) -> void:
	l.set_meta("breakdown", b)
	l.tooltip_text = TooltipText.from_breakdown(b)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	CodexLink.attach(l, String(b.get("codex", "research")), codex_requested.emit)


func _tip(l: Label, title: String, text: String, codex: String) -> void:
	l.tooltip_text = TooltipText.plain(title, text)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	CodexLink.attach(l, codex, codex_requested.emit)


func _heading(parent: Control, text: String, codex: String) -> Label:
	var l := _label(parent, text, 17, UiPalette.GILT)
	_tip(l, text, RulesCodex.text(codex), codex)
	return l


func _label(parent: Control, text: String, font_size: int, colour: Color) -> Label:
	font_size = maxi(font_size, UiPalette.TYPE_FLOOR)  # UI-FIT (#237): nothing the player reads below the floor
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(l)
	return l


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = PANEL_SIZE
	panel.add_theme_stylebox_override("panel", UiPalette.panel_style(18))
	center.add_child(panel)
	PanelFit.attach(panel, center)  # MVP-3 (#177): a panel bigger than a 1280x720 viewport (125%) shrinks to fit it
	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 12)
	head.custom_minimum_size.y = BANNER_SIZE.y  # the same height on every tab, banner or none: Close never moves under the pointer
	box.add_child(head)
	banner_slot = CenterContainer.new()
	banner_slot.name = "PathBanner"
	banner_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_slot.visible = false
	head.add_child(banner_slot)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	head.add_child(titles)
	title_label = _label(titles, "Research", 26, UiPalette.GILT)
	title_label.name = "Title"
	people_label = _label(titles, "", 15, UiPalette.TEXT_SECONDARY)
	people_label.name = "People"
	own_tab = Button.new()
	own_tab.name = "OwnTab"
	own_tab.text = "Your path"
	own_tab.toggle_mode = true
	own_tab.focus_mode = Control.FOCUS_NONE
	own_tab.add_theme_font_size_override("font_size", 16)
	own_tab.tooltip_text = TooltipText.plain("Your path", RulesCodex.text("path"))
	own_tab.pressed.connect(show_own)
	head.add_child(own_tab)
	magic_tab = Button.new()  # M5-5
	magic_tab.name = "MagicTab"
	magic_tab.text = "Magic"
	magic_tab.toggle_mode = true
	magic_tab.focus_mode = Control.FOCUS_NONE
	magic_tab.visible = false
	magic_tab.add_theme_font_size_override("font_size", 16)
	magic_tab.tooltip_text = TooltipText.plain("Magic: your arcana", RulesCodex.text("arcana"))
	magic_tab.pressed.connect(show_magic)
	head.add_child(magic_tab)
	enemy_tabs = HBoxContainer.new()
	enemy_tabs.name = "EnemyTabs"
	head.add_child(enemy_tabs)
	help_button = Button.new()
	help_button.name = "HelpButton"
	help_button.text = "?"
	help_button.custom_minimum_size = Vector2(38, 38)
	help_button.focus_mode = Control.FOCUS_NONE
	help_button.add_theme_font_size_override("font_size", 17)
	help_button.pressed.connect(func(): codex_requested.emit("research"))
	head.add_child(help_button)
	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(110, 38)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 17)
	close_button.tooltip_text = "Close the research panel and go back to the map (Esc)."
	close_button.pressed.connect(close)
	head.add_child(close_button)
	var body := HBoxContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	box.add_child(body)
	# #287: the tree scrolls inside the body, under UI-FIT's fade and "More" while more of it is below (ScrollMore), so its cards end at the
	# body's edge, above the status and footer lines, at every window size. Its holder was a plain Control that took none of the tree's
	# height and clipped nothing: the Clans' Magic tab ran its last row of spell cards over both lines. The panel keeps its size on every tab.
	tree_scroll = ScrollContainer.new()
	tree_scroll.name = "TreeScroll"
	tree_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var frame := ScrollMore.frame(tree_scroll, UiPalette.PANEL_BG)
	tree_more = frame.get_node("MoreCue") as ScrollMore
	body.add_child(frame)
	var tree_holder := MarginContainer.new()  # the tree and its links, as tall as the tree: what the scroll scrolls
	tree_holder.name = "TreeHolder"
	tree_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		tree_holder.add_theme_constant_override(side, 0)
	tree_scroll.add_child(tree_holder)
	tree_box = HBoxContainer.new()
	tree_box.name = "Tree"
	tree_box.add_theme_constant_override("separation", 30)
	tree_holder.add_child(tree_box)
	links = Links.new()
	links.name = "Links"
	links.panel = self
	tree_holder.add_child(links)
	tree_holder.move_child(links, 0)  # under the cards
	tree_box.resized.connect(links.queue_redraw)
	tree_box.sort_children.connect(func(): links.queue_redraw.call_deferred())  # a tab's new cards take their places a frame later (players, round 1: broken lines)
	var side_panel := PanelContainer.new()
	side_panel.name = "Sidebar"
	side_panel.custom_minimum_size = Vector2(SIDEBAR_WIDTH, 0)
	var side_style := UiPalette.panel_style(14)
	side_style.bg_color = UiPalette.PANEL_RAISED.darkened(0.2)
	side_panel.add_theme_stylebox_override("panel", side_style)
	body.add_child(side_panel)
	# Newcomer playtest (12-09, turns 13 and 16): a pick made the sidebar and the order line taller, the panel grew past the window
	# and PanelFit shrank it, so Close moved from under the pointer and the click missed. The sidebar scrolls (under the same fade
	# and "More" as the tree) and the order line keeps a fixed slot, so no pick or tab changes the panel's size.
	sidebar_scroll = ScrollContainer.new()
	sidebar_scroll.name = "SidebarScroll"
	sidebar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var side_frame := ScrollMore.frame(sidebar_scroll, side_style.bg_color)
	side_panel.add_child(side_frame)
	sidebar = VBoxContainer.new()
	sidebar.name = "SidebarLines"
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar.add_theme_constant_override("separation", 6)
	sidebar_scroll.add_child(sidebar)
	status_label = _label(box, "", 15, UiPalette.GILT)
	status_label.name = "StatusLabel"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.max_lines_visible = STATUS_LINES
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.clip_text = true
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var font := status_label.get_theme_font("font")
	var font_px := status_label.get_theme_font_size("font_size")
	status_label.custom_minimum_size.y = ceilf(((font.get_height(font_px) if font != null else 22.0) + float(status_label.get_theme_constant("line_spacing"))) * STATUS_LINES)
	status_label.mouse_filter = Control.MOUSE_FILTER_PASS
	footer_label = _label(box, "", 15, UiPalette.TEXT_SECONDARY)
	footer_label.name = "Footer"
	footer_label.set_meta("rule_text", true)  # help text ("F1"), not a number
	footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## The prerequisite lines between the cards: tier I → tier II, any two ordinary nodes → each Oath (faint),
## and each Oath → its transformation. Drawn under the cards from their laid-out rects.
class Links extends Control:
	var panel: ResearchPanel

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if panel == null or panel.state == null:
			return
		var fid := panel.showing_fid
		if panel.showing_magic and DeepResearch.is_deep(panel.state, panel.viewer_fid):
			return  # 12-30: today's tree is not the one being researched, so no lines between its spells
		for nid in panel.cards:  # M5-5: the arcana's cards too, on the Magic tab
			var n := AscensionRules.node_data(nid)
			for r in n.get("requires", []):
				_link(String(r), nid, UiPalette.PANEL_BORDER.lightened(0.3), 3.0)
			if int(n.get("requires_any", 0)) > 0:
				for o in AscensionRules.node_ids(fid):
					if AscensionRules.node_kind(o) == PathData.TIER2:
						_link(o, nid, Color(UiPalette.PANEL_BORDER, 0.7), 1.5)

	func _link(from_id: String, to_id: String, colour: Color, width: float) -> void:
		var a: Control = panel.cards.get(from_id)
		var b: Control = panel.cards.get(to_id)
		if a == null or b == null or not a.is_inside_tree() or not b.is_inside_tree():
			return
		var ra := a.get_global_rect()
		var rb := b.get_global_rect()
		var origin := get_global_rect().position
		var p0 := Vector2(ra.end.x, ra.get_center().y) - origin
		var p1 := Vector2(rb.position.x, rb.get_center().y) - origin
		var mid := (p0.x + p1.x) / 2.0
		draw_polyline(PackedVector2Array([p0, Vector2(mid, p0.y), Vector2(mid, p1.y), p1]), colour, width, true)
