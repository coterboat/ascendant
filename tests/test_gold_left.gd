extends "res://tests/test_case.gd"
## Playtest note 8 (12-22, the owner): "The gold is not updating on the UI in real time. When I select recruit knights, it doesn't actually
## bring the gold down ... it looks like I still have 47 gold, but I'm still able to click knights, and then I'm getting an error message."
## Found: the recruit check was right (47 - 40 queued = 7, Knights cost 20); the realm plaque showed the treasury and never the gold left.
## One figure (OrdersController.spendable) now feeds the plaque, the recruit rows and a refusal's sum, and the Plan's foot and the card's
## "Gold after recruits" read the same forecast. Expected values come from the rules' own prices.

const MAP_SCENE := "res://ui/map_screen.tscn"


func _open(gold: int) -> MapScreen:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	s.find_faction("kingdom").gold = gold
	var screen: MapScreen = load(MAP_SCENE).instantiate()
	screen.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	screen.select_province(s.find_faction("kingdom").capital)
	screen.cards.open_section("recruit")
	return screen


func _close(screen: MapScreen) -> void:
	screen.get_parent().remove_child(screen)
	screen.free()


func _row(map: MapScreen, type_id: String) -> Button:
	return map.details.find_child("Recruit_%s" % type_id, true, false) as Button


func test_the_plaque_the_rows_and_the_plan_agree_as_recruits_are_queued() -> void:
	var map := _open(47)
	var f := map.state.find_faction("kingdom")
	var price: int = map.orders.recruit_cost("knights")
	assert_true(price > 0 and price * 2 <= 47 and price * 3 > 47, "the fixture buys exactly two Knights (price %d)" % price)
	assert_eq(map.gold_label.text.get_slice("   ", 0), "Gold 47", "nothing queued: the treasury")
	for n in [1, 2]:
		assert_false(_row(map, "knights").disabled, "Knights can be afforded before recruit %d" % n)
		_row(map, "knights").pressed.emit()
		var left: int = 47 - price * int(n)
		var spend: Dictionary = map.orders.spendable()
		assert_eq([int(spend.treasury), int(spend.queued), int(spend.left)], [47, price * int(n), left], "the one figure after %d" % int(n))
		assert_eq(map.gold_label.text.get_slice("   ", 0), "Gold %d left of 47" % left, "the plaque shows what is left, at once")
		assert_eq(f.gold, 47, "the treasury itself is untouched until the turn ends")
		var after := map.details.find_child("GoldAfterLabel", true, false) as Label
		assert_true(after != null and after.text.ends_with(": %d" % left), "the card's gold-after line says the same: %s" % (after.text if after else "none"))
		var plan := PlanModel.build(map.orders, map.state, "kingdom", 0)
		assert_true(String(plan.gold).contains("leaving %d." % left), "and so does the Plan's foot: %s" % String(plan.gold).left(60))
	var row := _row(map, "knights")
	assert_true(row.disabled, "a third can't be paid for: its row is greyed, so the click that would be refused can't be made")
	assert_true(row.tooltip_text.contains("Needs %d gold: 47 − %d queued = %d left." % [price, price * 2, 47 - price * 2]), "its hover says the sum: %s" % row.tooltip_text.left(90))
	var cheap: int = map.orders.recruit_cost("spearmen")
	assert_eq(_row(map, "spearmen").disabled, cheap > 47 - price * 2, "a unit the gold left still pays for stays live")
	_close(map)


func test_a_refusal_for_gold_says_its_sum_and_a_cancel_gives_the_gold_back() -> void:
	var map := _open(47)
	var price: int = map.orders.recruit_cost("knights")
	var capital := map.state.find_faction("kingdom").capital
	assert_eq(map.queue_recruits("knights", "", 3), 2, "three asked for, two paid for")
	assert_true(map.status_text.contains("(47 − %d queued = %d left.)" % [price * 2, 47 - price * 2]), "the refusal of the third shows its arithmetic: %s" % map.status_text)
	var reason: String = map.queue_recruit_at("knights", "")
	assert_false(reason.is_empty(), "the rules still refuse it")
	assert_true(map.status_text.begins_with(reason) and map.status_text.ends_with("(47 − %d queued = %d left.)" % [price * 2, 47 - price * 2]), "the rules' sentence, then the sum")
	map.cancel_order(0)
	assert_eq(map.gold_label.text.get_slice("   ", 0), "Gold %d left of 47" % (47 - price), "a cancelled recruit's gold is back on the plaque at once")
	map.cancel_order(0)
	assert_eq(map.gold_label.text.get_slice("   ", 0), "Gold 47", "with nothing queued the plaque is the treasury again")
	assert_eq(map.orders.spendable_sum(), "47 left", "and the sum has nothing to subtract")
	assert_true(capital != "", "")
	_close(map)


func test_another_seat_never_sees_this_seats_spending() -> void:
	var map := _open(47)
	_row(map, "knights").pressed.emit()
	map.set_state(map.state, "beasts")
	var theirs := map.state.find_faction("beasts")
	assert_eq(map.gold_label.text.get_slice("   ", 0), "Gold %d" % theirs.gold, "the next seat's plaque is its own treasury")
	_close(map)
