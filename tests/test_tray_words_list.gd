extends "res://tests/test_case.gd"
## Ticket 10 (docs/tickets-1210/10-tray-at-125.md): at 125% with nine or more orders a tray token is its number and icon, and you can't tell
## which army's march is which without clicking each. Pointing at the tray now opens every order in words, one a line, each a click away
## from its place on the map. What these pin (the tray alone, no window):
##   - the list is offered exactly when a token has lost its whole words (short words, number and icon, "+N more"), never when all show;
##   - a line for every order: its number, then the order's own sentence (the Plan's head line: whose march, where to); the realm orders
##     last; a cancelled number's gap as a quiet line (ticket 01);
##   - a click on a line asks the host for that order (order_pressed with its index: the map screen frames its place and opens its card);
##   - it opens after the pointer rests on the tray and closes after it leaves the tray and the list; the tokens' own hovers are quiet
##     while it shows; it follows the orders when one is cancelled while it is open.
## The live half (the real window at the three sizes, real hover and click) is in tests/tray_probe.gd, run by tests/test_order_tray.gd.

const Kit := preload("res://tests/muster_test_kit.gd")
const CLANS := "beasts"
const CROWN := "kingdom"


## Ten orders of the Clans: two marches from two armies, a fortify, six recruits of two units in turn (so none fold), a research pick.
func _ten() -> OrdersController:
	var s := GameState.with_magic(9, {CROWN: "regents_court", CLANS: {"ruler": "fang_chieftain", "mandates": ["tithe_of_blood"]}})
	s.setup_sieges()
	for f in s.factions:
		f.gold = 900
	s.find_province("thornvale").owner = CLANS
	var a: Army = Kit.army(s, CLANS, "thornvale", ["tuskers", "tuskers", "tuskers"])
	var b: Army = Kit.army(s, CLANS, "fangridge", ["tuskers", "tuskers"])
	var c := OrdersController.new(s, CLANS)
	assert_eq(c.queue_move(a.id, String(s.find_province("thornvale").neighbors[0])), "")
	assert_eq(c.queue_move(b.id, String(s.find_province("fangridge").neighbors[0])), "")
	assert_eq(c.queue_fortify("thornvale"), "")
	for i in 6:
		assert_eq(c.queue_recruit(["tuskers", "fangthrowers"][i % 2]), "")
	for n in PathData.PATHS[CLANS].nodes:
		if AscensionRules.check_research(s, CLANS, String(n.id)).is_empty():
			assert_eq(c.book.submit(s, CLANS, ResearchOrder.new(String(n.id))), "")
			break
	return c


func _tray(c: OrdersController, width: float) -> OrderTray:
	var tray := OrderTray.new()
	tray.refresh(c)
	tray.set_max_width(width)
	return tray


func test_the_list_is_offered_only_when_a_token_has_lost_its_words() -> void:
	var c := _ten()
	var tray := _tray(c, 10000.0)
	assert_eq(tray.fit_mode(), OrderTray.Fit.WORDS)
	assert_false(tray.wants_words_list(), "every token shows its words: the tokens' own hovers do")
	tray.open_words_list()
	assert_false(tray.words_list_open(), "and asking for it opens nothing")
	tray.set_max_width(420.0)
	assert_true(tray.fit_mode() != OrderTray.Fit.WORDS, "a narrow tray cuts the words (fit %d)" % tray.fit_mode())
	assert_true(tray.wants_words_list())
	var empty := OrderTray.new()
	empty.refresh(OrdersController.new(c.state, CROWN))
	empty.set_max_width(100.0)
	assert_false(empty.wants_words_list(), "an empty tray has nothing to list")
	tray.free()
	empty.free()


func test_every_order_has_a_line_in_words_and_a_click_asks_for_that_order() -> void:
	var c := _ten()
	var tray := _tray(c, 420.0)
	tray.open_words_list()
	assert_true(tray.words_list_open())
	var lines := tray.words_lines()
	assert_eq(lines.size(), 10, "ten orders, ten lines")
	assert_eq(lines.map(func(l): return String(l.numbers)), ["1", "2", "3", "4", "5", "6", "7", "8", "9", ""], "by number, the realm order last")
	var st: GameState = c.state
	assert_true(String(lines[0].text).contains(st.find_province(c.orders()[0].to).name), "the first march's line names where it goes: %s" % lines[0].text)
	assert_true(String(lines[1].text).contains(st.find_province(c.orders()[1].to).name), "and the second's: %s" % lines[1].text)
	assert_ne(String(lines[0].text), String(lines[1].text), "two marches read as two different orders")
	assert_eq(String(lines[0].text), String(PlanModel.sentence(c, 0).head), "the words are the Plan's own line for the order")
	var buttons := tray.words_buttons()
	assert_eq(buttons.size(), 10)
	for b: Button in buttons:
		assert_true(b.text.length() >= 12, "a line is words: %s" % b.text)
	var asked := []
	tray.order_pressed.connect(func(i: int): asked.append(i))
	(buttons[1] as Button).pressed.emit()
	assert_eq(asked, [1], "a click on the second line asks the host for order 2 (its place on the map, its card)")
	assert_false(tray.words_list_open(), "and the list closes: the card is the next thing to read")
	tray.free()


func test_a_run_of_the_same_recruit_is_one_line_as_it_is_one_token() -> void:
	var s := GameState.with_rulers(7, {CROWN: "regents_court"})
	s.find_faction(CROWN).gold = 900
	var c := OrdersController.new(s, CROWN)
	var t := String(c.recruitable_types()[0].id)
	for i in 5:
		assert_eq(c.queue_recruit(t), "")
	var tray := _tray(c, 60.0)
	var lines := tray.words_lines()
	assert_eq(lines.size(), 1)
	assert_eq(String(lines[0].numbers), "1-5")
	assert_true(String(lines[0].text).ends_with("×5") and String(lines[0].text).begins_with("Recruit "), "one line for the run: %s" % lines[0].text)
	tray.free()


func test_the_tokens_hovers_are_quiet_while_the_list_is_on_offer_and_each_line_carries_its_tokens() -> void:
	var c := _ten()
	var tray := _tray(c, 10000.0)
	var first: OrderToken = tray.tokens()[0]
	var tip := String(first.get_tooltip(Vector2.ZERO))
	assert_true(tip.contains("1 · March"), "with room for the words a token's own hover speaks")
	tray.set_max_width(420.0)
	assert_eq(String(first.get_tooltip(Vector2.ZERO)).strip_edges(), "", "one hover at a time: the list is the tray's hover now")
	tray.open_words_list()
	assert_eq(String((tray.words_buttons()[0] as Button).tooltip_text), tip, "and the first line's hover is that token's tooltip, forecast and all")
	tray.set_max_width(10000.0)
	assert_true(String(first.get_tooltip(Vector2.ZERO)).contains("1 · March"), "room again: the token speaks again")
	tray.free()


func test_the_list_follows_a_cancel_and_shows_the_gap() -> void:
	var c := _ten()
	var tray := _tray(c, 420.0)
	tray.open_words_list()
	assert_eq(c.cancel(1), "")
	tray.refresh(c)
	tray.set_max_width(420.0)
	assert_true(tray.words_list_open(), "it stays open across the cancel")
	assert_eq(tray.words_buttons().size(), 9, "nine orders now")
	var lines := tray.words_lines()
	assert_eq(lines.map(func(l): return [String(l.numbers), bool(l.gap)]).slice(0, 3), [["1", false], ["2", true], ["3", false]], "ticket 01's gap is a line too")
	assert_true(tray.words_rows.find_child("Gap_2", false, false) != null, "shown as a quiet line, not a button")
	tray.free()


func test_it_opens_after_the_pointer_rests_on_the_tray_and_closes_after_it_leaves() -> void:
	var c := _ten()
	var tray := _tray(c, 420.0)
	tray.strip.visible = true
	tray.strip.position = Vector2(10, 800)
	tray.strip.size = Vector2(400, 34)
	tray.pointer = Vector2(50, 810)
	tray._process(OrderTray.LIST_OPEN_S * 0.5)
	assert_false(tray.words_list_open(), "a pointer passing over opens nothing")
	tray._process(OrderTray.LIST_OPEN_S * 0.6)
	assert_true(tray.words_list_open(), "resting on the tray opens it")
	tray.pointer = Vector2(900, 300)
	tray._process(OrderTray.LIST_CLOSE_S * 0.5)
	assert_true(tray.words_list_open(), "a slip off the edge doesn't close it at once")
	tray.pointer = Vector2(50, 810)
	tray._process(0.05)
	tray.pointer = Vector2(900, 300)
	tray._process(OrderTray.LIST_CLOSE_S * 0.6)
	assert_true(tray.words_list_open(), "coming back starts the wait again")
	tray._process(OrderTray.LIST_CLOSE_S * 0.6)
	assert_false(tray.words_list_open(), "leaving for good closes it")
	tray.free()
