extends "res://tests/test_case.gd"
## Playtest note 5 (12-22, the owner, with a screenshot of a move forecast running off the bottom of the window, the same paragraph again
## in the army's card, and the Plan in sentences): "there's just a lot of shit on the screen ... It should be very simple at a glance. I
## should be able to know exactly what that force is doing." At a glance: one line an order (OrderGlance.line). On hover: a card of at
## most OrderGlance.TIP_LINES lines. No forecast hover is taller than TooltipText.MAX_LINES. Hovers are wrapped at TooltipText.WRAP
## characters whatever the window, so a count of lines holds at every size and at Large text.

const MAP_SCENE := "res://ui/map_screen.tscn"
const GLANCE_CHARS := 64


## The Crown under fog, with a march into a garrison, two recruits and (where the game has it) research queued.
func _open() -> MapScreen:
	var truth := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "independents": true, "rulers": true, "fog": true})
	var s := FogRules.view_state(truth, "kingdom")  # what the seat is shown, as the game screen hands it to the map
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var army: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	for pid in s.find_province(army.location).neighbors:
		if s.find_province(String(pid)).owner != "kingdom" and s.armies.any(func(a): return a.location == String(pid)):
			map.queue_move(army.id, String(pid))
			break
	map.queue_recruits("crossbowmen", "", 2)
	map.select_army(army.id)
	return map


func _close(map: MapScreen) -> void:
	map.get_parent().remove_child(map)
	map.free()


func test_every_order_is_one_line_and_its_hover_a_short_card() -> void:
	var map := _open()
	var c: OrdersController = map.orders
	assert_true(c.orders().size() >= 3, "the fixture queued a march and two recruits (%d)" % c.orders().size())
	for i in c.orders().size():
		var line := OrderGlance.line(c, i)
		assert_false(line.is_empty() or line.contains("\n"), "order %d is one line: %s" % [i, line])
		assert_true(line.length() <= GLANCE_CHARS, "short enough to read in a second (%d characters): %s" % [line.length(), line])
		assert_true(line.length() < c.order_text(i).length(), "and shorter than the sentence it stands for")
		var tip := OrderGlance.tip(c, i)
		assert_true(tip.split("\n").size() <= OrderGlance.TIP_LINES, "order %d's hover is at most %d lines (%d)" % [i, OrderGlance.TIP_LINES, tip.split("\n").size()])
		assert_true(tip.contains(line), "and says the line again under its title")
		assert_eq(OrderMarks.tip(c, i), tip, "the tray token's hover is the same card")
	var march := c.orders()[0] as MoveOrder
	assert_true(march != null, "order 1 is the march")
	var line0 := OrderGlance.line(c, 0)
	assert_true(line0.begins_with("→ %s · turn %d" % [map.state.find_province(march.to).name, map.state.current_turn + 2]), "where and when: %s" % line0)
	var label := String(c.march_odds(march.army_id, march.to).odds.get("label", ""))
	assert_true(not label.is_empty() and line0.contains(label), "and the battle's verdict, the forecast's own label (%s)" % label)
	# under fog the hover keeps what the seat has seen of the rival there, as one line: a number to plan on
	var view := c.view_state()
	assert_true(Forecast.is_fog_view(view), "the fixture is a seat's view under fog")
	for a in view.armies:
		if a.location == march.to and a.owner != "kingdom":
			var seen_line := PlanModel.first_sentence(Forecast.sighting_text(view, "kingdom", a.owner, march.to))
			assert_true(OrderGlance.tip(c, 0).replace("\n", " ").contains(seen_line.left(40)), "the sighting is on the hover card: %s" % seen_line)
	assert_eq(OrderGlance.risky(c, 0), Forecast.loss_risky(c.march_odds(march.army_id, march.to).odds) or Forecast.loss_risky(c.arrival_odds(march.army_id, march.to)),
		"a verdict to stop for is flagged from the same forecast")
	_close(map)


func test_the_armys_card_says_what_it_is_doing_in_one_line() -> void:
	var map := _open()
	var lines := map.details.find_children("OrderLine", "", true, false)
	assert_eq(lines.size(), 1, "the army's one order is on its card")
	var l := lines[0] as Label
	assert_eq(l.text, OrderGlance.line(map.orders, 0), "as the glance line, not the paragraph")
	assert_true(String(l.tooltip_text).begins_with(OrderGlance.tip(map.orders, 0)), "with the short card on hover")
	assert_true(String(l.tooltip_text).split("\n").size() <= TooltipText.MAX_LINES, "no taller than any hover may be, codex line included")
	var card_text := " ".join(map.details.find_children("*", "Label", true, false).map(func(x): return (x as Label).text))
	assert_false(card_text.contains(map.orders.order_text(0)), "the paragraph is not on the card")
	_close(map)


func test_hovering_where_the_army_already_marches_shows_that_order_not_a_refusal() -> void:
	var map := _open()
	var march := map.orders.orders()[0] as MoveOrder
	map.select_army(march.army_id)
	map.preview_move(march.to)
	var shown: Array = map.hover_panel.lines()
	assert_false(shown.is_empty(), "the forecast shows")
	assert_false(" ".join(shown).contains("can't be ordered"), "not \"can't be ordered: it already has a move order\": %s" % [shown])
	assert_eq(shown, MoveGlance.for_order(map.orders, 0).lines.slice(0, ForecastGlance.MAX_LINES), "but the order's own glance")
	assert_true(String(map.hover_panel.info_button.tooltip_text).split("\n").size() <= TooltipText.MAX_LINES + 2,
		"and its \"i\" is no taller than a hover may be (%d lines)" % String(map.hover_panel.info_button.tooltip_text).split("\n").size())
	_close(map)


func test_no_forecast_hover_is_taller_than_the_cap() -> void:
	var map := _open()
	var army: Army = map.state.armies.filter(func(a): return a.owner == "kingdom" and a.ruler != null)[0]
	map.select_army(army.id)
	for pid in map.state.find_province(army.location).neighbors:
		map.preview_move(String(pid))
		var tip := String(map.hover_panel.info_button.tooltip_text)
		assert_true(TooltipText.capped(TooltipText.wrap_text(map.hover_panel.full_text)).split("\n").size() <= TooltipText.MAX_LINES, "%s: the long forecast is cut to the cap" % pid)
		assert_true(tip.split("\n").size() <= TooltipText.MAX_LINES + 2, "%s: the \"i\" hover fits (%d lines, with its codex line)" % [pid, tip.split("\n").size()])
		assert_true(map.hover_panel.lines().size() <= ForecastGlance.MAX_LINES, "%s: the glance itself is at most %d lines" % [pid, ForecastGlance.MAX_LINES])
	_close(map)


func test_a_long_hover_is_cut_with_where_the_rest_is() -> void:
	var long := "\n".join(range(40).map(func(i): return "line %d" % i))
	var cut := TooltipText.capped(long)
	assert_eq(cut.split("\n").size(), TooltipText.MAX_LINES, "cut to the cap")
	assert_true(cut.ends_with(TooltipText.CUT_LINE), "its last line says where the rest is")
	assert_true(cut.begins_with("line 0\nline 1"), "the start is kept")
	assert_eq(TooltipText.capped("one\ntwo"), "one\ntwo", "a short one is left alone")
	assert_eq(TooltipText.capped(long, 5).split("\n").size(), 5, "any cap asked for")


func test_the_plan_is_a_line_an_order_and_its_gold_is_numbers() -> void:
	var map := _open()
	var c: OrdersController = map.orders
	var plan := PlanModel.build(c, map.state, "kingdom", 0)
	for s in plan.sentences:
		assert_true(String(s.head).ends_with(OrderGlance.line(c, int(s.index))), "the Plan's line is the glance line, after the army that marches: %s" % s.head)
		assert_true(String(s.forecast).is_empty(), "with no second line")
		assert_eq(String(s.text), c.order_text(int(s.index)), "the whole sentence is still the order's")
	var g := c.gold_after_recruits()
	assert_eq(String(plan.gold).get_slice("\n", 0), "Gold %d − %d = %d · next turn %d" % [int(g.gold_now), int(g.gold_now) - int(g.gold_after), int(g.gold_after), int(g.gold_next_turn)],
		"the foot is the sum")
	assert_true(String(plan.gold_tip).split("\n").size() <= TooltipText.MAX_LINES, "and its hover, the sentence and the breakdown, fits")
	_close(map)


# --- note 5 part 2: the recruit rows and what a recruit says --------------------------------------

func test_no_recruit_rows_hover_is_taller_than_a_hover_may_be_and_it_keeps_its_codex_link() -> void:
	var map := _open()
	map.select_province(map.state.find_faction("kingdom").capital)
	var rows := map.details.find_children("Recruit_*", "Button", true, false)
	assert_true(rows.size() >= 3, "the capital's recruit rows (%d)" % rows.size())
	for b in rows:
		var tip := String((b as Button).tooltip_text)
		assert_true(tip.split("\n").size() <= TooltipText.MAX_LINES + 2, "%s: %d lines" % [b.name, tip.split("\n").size()])
		assert_true(tip.contains("Codex: "), "%s: the rest is one right-click away" % b.name)
	_close(map)


func test_one_recruit_is_named_as_one() -> void:
	var map := _open()
	assert_eq(map.queue_recruits("spearmen", "", 1), 1)
	assert_true(map.status_text.begins_with("Recruits ordered: 1 Spearman forms a new army") or map.status_text.begins_with("Recruits ordered: 1 Spearman joins "), map.status_text)
	_close(map)
