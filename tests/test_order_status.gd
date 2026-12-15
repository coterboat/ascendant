extends "res://tests/test_case.gd"
## #289 (QA): every card showed the last order's result (MapScreen.status_text, through CardBase.add_status) whatever the card was
## about, so an order's card could say "Order cancelled." about another order: the research order's card, after the spellbook
## order was cancelled with the cross on its tray token. And an army's card read another army's "Move ordered." as its own.
## A card now shows the last result only when it is about that card's army, province or order, and the cards it is about
## still show it.

const CROWN := "kingdom"
const CLANS := "beasts"
const GAME_SCENE := "res://ui/game_screen.tscn"


func _game(config: Dictionary = {}) -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	var c := {"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "normal"}}
	c.merge(config, true)
	game.start_game(c)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	return game


## The open card's status line ("" when it has none).
func _status(map: MapScreen) -> String:
	var l := map.cards.find_child("StatusLabel", true, false) as Label
	return l.text if l != null else ""


func _has_label(root: Node, text: String) -> bool:
	return root.find_children("*", "Label", true, false).any(func(l): return (l as Label).text == text)


func test_an_orders_card_never_reads_another_orders_cancel() -> void:
	var game := _game({"magic": true})
	var map := game.map
	var hud := game.research_hud
	hud.open_panel()
	hud.panel.show_magic()
	(hud.panel.buttons["sunlance"] as Button).pressed.emit()  # a research order
	(hud.panel.spellbook_checks["sunburst"] as CheckBox).toggled.emit(false)  # and a spellbook order
	hud.close_all()
	var list := map.orders.orders()
	var research = list.filter(func(o): return o is ResearchOrder)[0]
	var book = list.filter(func(o): return o is SpellbookOrder)[0]
	var tray := map.table().tray_slot()
	tray.token_for(list.find(book)).cross.pressed.emit()  # the spellbook order's cross
	assert_false(map.orders.orders().has(book), "the spellbook order is cancelled")
	assert_true(map.status_text.begins_with("Order cancelled"), map.status_text)
	var i := map.orders.orders().find(research)
	assert_true(i >= 0, "the research order stands")
	tray.token_for(i).pressed.emit(i)
	assert_eq(map.cards.mode, "order")
	assert_true(_has_label(map.details, "Research · a realm order"), "the research order's card")
	assert_eq(_status(map), "", "it doesn't read the spellbook order's cancel as its own")
	game.free()


## Selecting an army or a province clears the last result, so a stale one came from a card that stays open while another order
## changes: here an army's card, while a tray token's cross cancels an order it isn't about.
func test_an_open_armys_card_shows_its_own_result_and_not_another_orders() -> void:
	var game := _game({"rulers": true, "paths": true})
	var map := game.map
	var mine := map.state.armies.filter(func(a): return a.owner == CROWN)
	assert_true(mine.size() >= 2, "the Crown has two armies (its ruler's is the second)")
	var first: Army = mine[0]
	var other: Army = mine[1]
	var to := String(map.state.find_province(first.location).neighbors[0])  # a one-step march (no forts in this game)
	map.select_army(first.id)
	map.select_province(to)
	var march = map.orders.orders().back()
	assert_true(march is MoveOrder and map.status_text.begins_with("Move ordered"), "%s marches to %s: %s" % [first.id, to, map.status_text])
	assert_eq(_status(map), map.status_text, "the marching army's card says it was ordered")
	assert_eq(game.session.queue_order(ResearchOrder.new(_first_crown_research(game.session.state()))), "")  # a realm order
	map._orders_changed()
	var tray := map.table().tray_slot()
	var research = map.orders.orders().filter(func(o): return o is ResearchOrder)[0]
	tray.token_for(map.orders.orders().find(research)).cross.pressed.emit()
	assert_true(map.status_text.begins_with("Order cancelled"), map.status_text)
	assert_eq(map.cards.mode, "army")
	assert_eq(_status(map), "", "the army's card, still open, doesn't read the research order's cancel as its own")
	map.select_army(other.id)
	tray.token_for(map.orders.orders().find(march)).cross.pressed.emit()
	assert_false(map.orders.orders().has(march), "the march is cancelled")
	assert_eq(_status(map), "", "another army's card doesn't read the first army's cancel as its own")
	# The army whose order it was: its card says so.
	map.select_army(first.id)
	map.select_province(to)
	(map.cards.find_child("CancelButton", true, false) as Button).pressed.emit()  # Cancel order, on the army's card
	assert_true(_status(map).begins_with("Order cancelled"), "the army's card says its march was cancelled: \"%s\"" % _status(map))
	game.free()


func _first_crown_research(s: GameState) -> String:
	for n in PathData.PATHS[CROWN].nodes:
		if AscensionRules.check_research(s, CROWN, String(n.id)).is_empty():
			return String(n.id)
	return ""


func test_a_result_still_shows_on_the_card_it_is_about() -> void:
	var game := _game()
	var map := game.map
	var capital := map.state.find_faction(CROWN).capital
	map.select_province(capital)
	(map.details.find_children("Recruit_*", "Button", true, false)[0] as Button).pressed.emit()
	assert_true(map.status_text.begins_with("Recruit ordered"), map.status_text)
	assert_eq(_status(map), map.status_text, "the capital's card says the recruit was ordered")
	# A march the rules refuse: the province clicked is selected, and its card says why.
	var army: Army = map.state.armies.filter(func(a): return a.owner == CROWN)[0]
	var far := ""
	var d := MagicRules.distances(map.state, army.location)
	for pid in d:
		if int(d[pid]) >= 3 and far.is_empty():
			far = String(pid)
	assert_false(far.is_empty(), "a province three steps away")
	map.select_army(army.id)
	map.select_province(far)
	assert_false(map.status_text.is_empty(), "the march to %s is refused" % far)
	assert_eq(map.cards.mode, "province")
	assert_eq(map.selected_province_id, far)
	assert_eq(_status(map), map.status_text, "the province clicked says why")
	game.free()


## The status node a card shows (a line with text, or the empty slot that keeps its place), or null.
func _status_node(map: MapScreen) -> Label:
	var l := map.cards.find_child("StatusLabel", true, false) as Label
	return l if l != null else map.cards.find_child("StatusSlot", true, false) as Label


func test_a_recruit_never_moves_the_recruit_buttons_under_the_pointer() -> void:
	# Newcomer playtest (12-09): the "Recruit ordered." line appeared above the recruit list and pushed it ~2 lines down, so a
	# second click on the same spot recruited the unit above. Your province's card keeps a fixed slot for the line.
	var game := _game()
	var map := game.map
	var capital := map.state.find_faction(CROWN).capital
	map.cards.show_province(capital)
	map.cards.open_section("recruit")
	var slot := _status_node(map)
	assert_true(slot != null, "your province's card keeps a slot for the order line before any order")
	assert_eq(String(slot.name), "StatusSlot", "an empty slot while nothing was ordered")
	var height := slot.custom_minimum_size.y
	assert_true(height > 30.0, "two lines high: %s" % height)
	var index := slot.get_index()
	var button := map.cards.find_child("Recruit_spearmen", true, false) as Button
	if button == null:
		button = map.cards.find_children("Recruit_*", "Button", true, false)[0] as Button
	var button_name := button.name
	button.pressed.emit()
	var line := _status_node(map)
	assert_eq(String(line.name), "StatusLabel", "the order's line shows")
	assert_true(line.text.begins_with("Recruit ordered"), line.text)
	assert_eq(line.custom_minimum_size.y, height, "in the same slot height")
	assert_eq(line.get_index(), index, "at the same place in the card")
	assert_eq(line.max_lines_visible, 2, "a longer line ends in ... instead of growing")
	assert_true(line.tooltip_text.replace("\n", " ").contains(map.status_text.left(30)), "the whole line on hover")
	assert_true(map.cards.find_child(button_name, true, false) != null, "the button is still there")
	# With the section closed, the facts keep the room: no empty slot at rest.
	map.cards.open_section("recruit", false)
	game.map.status_text = ""
	map.cards.refresh_selection()
	assert_true(map.cards.find_child("StatusSlot", true, false) == null, "no empty slot on a card at rest")
	game.free()


func test_a_click_after_an_armys_march_selects_the_province_without_a_stale_refusal() -> void:
	# Newcomer playtest (12-09, turn 2): with the army that had just been ordered to march still selected, a click on another
	# province to look at it tried a second march, and that province's card said "... already has a move order this turn",
	# which read as the last march's message left on screen. The army has its move: the click just selects the province.
	var game := _game()
	var map := game.map
	var army: Army = map.state.armies.filter(func(a): return a.owner == CROWN)[0]
	var here := map.state.find_province(army.location)
	var to := String(here.neighbors[0])
	map.select_army(army.id)
	map.select_province(to)
	assert_true(map.status_text.begins_with("Move ordered"), map.status_text)
	var count := map.orders.orders().size()
	var other := ""
	for pid in here.neighbors:
		if String(pid) != to:
			other = String(pid)
	assert_false(other.is_empty(), "another neighbour to click")
	map.select_province(other)
	assert_eq(map.orders.orders().size(), count, "no second order")
	assert_eq(map.selected_province_id, other, "the province is selected")
	assert_eq(map.status_text, "", "and no refusal of a second march shows: \"%s\"" % map.status_text)
	assert_eq(_status(map), "", "on its card either")
	game.free()


## Newcomer round 4: "Move ordered… Cancel order on the army's card, or…": a cut line ended in a bare "…". The order lines are short now
## (two lines of the card), and a line that is still too long ends at a word with "… more on hover", all of it in the tooltip.
func test_an_order_line_fits_two_lines_or_says_there_is_more() -> void:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", CardBase.STATUS_FONT)
	l.size = Vector2(360, 60)  # the card's line (372 px at 1600x900), a little narrower
	for line in ["Move ordered: it marches when the turn ends. Its tray token's cross takes it back.",
			"Recruit ordered: it joins your armies at Crownkeep when the turn ends.",
			"Recruits ordered: 5 Thornthrowers join you at Fangridge when the turn ends.",
			"Storm ordered: your armies attack Stonegate's garrison when the turn ends.",
			"Ritual ordered: Far Sight, cast before anyone moves; the army holds this turn.",
			"Sacrifice ordered: Royal Armories. It comes first; your other orders count on it.",
			"Merge ordered. The Clans' 6th can't march on its own this turn; march the Clans' 5th.",
			"Fortify ordered: a palisade at Stonegate, up at the end of turn 12 if no enemy is there.",
			"Sally ordered: the Crown's 3rd comes out to fight the siege lines when the turn ends."]:
		CardBase.fit_status(l, line)
		assert_eq(l.text, line, "it fits whole: %s" % line)
		assert_true(CardBase.status_lines(l, l.text) <= CardBase.STATUS_LINES, "in two lines: %s" % line)
	var long := "Relief ordered into Stonegate; the garrison comes out to join it: the Crown's 3rd, the Crown's 4th and the Crown's 7th. Untick them in the fort panel to keep them in."
	CardBase.fit_status(l, long)
	assert_true(l.text.ends_with(CardBase.STATUS_MORE), "a long one says there is more: %s" % l.text)
	assert_true(CardBase.status_lines(l, l.text) <= CardBase.STATUS_LINES, "in two lines")
	assert_true(CardBase.status_lines(l, long) > CardBase.STATUS_LINES, "(it was longer)")
	assert_true(long.begins_with(l.text.trim_suffix(CardBase.STATUS_MORE)), "cut at a word: %s" % l.text)
	l.free()
