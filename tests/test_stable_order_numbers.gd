extends "res://tests/test_case.gd"
## Ticket 01 (docs/tickets-1210/01-stable-order-numbers.md): an order's number stays for the turn. A round-2 newcomer cancelled order 2,
## every later number shifted down, and the next click went to the wrong army (the number read a moment before meant another order).
## What these pin, in the pure book (OrderBook), the session and the controller:
##   - queue four marches, cancel the second: the other three keep their numbers, 2 is a gap, and the tray's marks show the gap;
##   - a new order after a cancel takes the next number above the highest held (a cancelled LAST order's number is taken again);
##   - a realm order (research, mandate) never has a number and never makes a gap;
##   - an order a re-check removes leaves a gap like a cancelled one;
##   - the numbers start again at 1 next turn, and a hotseat seat never reads another seat's numbers.
## The tray's tokens, the 2D map's and the 3D board's are in tests/test_order_tray.gd.

const Kit := preload("res://tests/muster_test_kit.gd")
const CROWN := "kingdom"
const CLANS := "beasts"


## The Crown with four small armies in four of its provinces, each with a free neighbour to march to.
func _four_marches() -> Dictionary:
	var s := GameState.with_rulers(11, {CROWN: "regents_court"})
	var froms := ["westwatch", "highcrag", "stonegate", "wildmoor"]
	for pid in froms:
		s.find_province(pid).owner = CROWN
	var marches := []
	for pid in froms:
		var a: Army = Kit.army(s, CROWN, pid, ["spearmen", "spearmen"])
		marches.append([a.id, String(s.find_province(pid).neighbors[0])])
	return {"state": s, "marches": marches}


func test_cancelling_the_second_of_four_marches_leaves_every_other_number_alone() -> void:
	var w := _four_marches()
	var c := OrdersController.new(w.state, CROWN)
	for m in w.marches:
		assert_eq(c.queue_move(m[0], m[1]), "", "march %s" % [m])
	assert_eq(range(4).map(func(i): return c.number_of(i)), [1, 2, 3, 4])
	var third: MoveOrder = c.orders()[2]
	assert_eq(c.cancel(1), "")
	assert_eq(range(3).map(func(i): return c.number_of(i)), [1, 3, 4], "orders 1, 3 and 4 keep their numbers")
	assert_eq(c.number_of(c.orders().find(third)), 3, "the same order, the same number")
	assert_eq(c.number_gaps(), [2], "2 is a gap")
	assert_eq(c.index_of_number(2), -1, "no order is number 2")
	assert_eq(c.placed_count(), 3)
	var marks := OrderMarks.marks(c)
	assert_eq(marks.map(func(m): return int(m.number)), [1, 3, 4], "the board's marks carry the kept numbers")
	var tray := OrderMarks.with_gaps(OrderMarks.tray_marks(marks), c.number_gaps())
	assert_eq(tray.map(func(m): return [int(m.numbers[0]), bool(m.get("gap", false))]), [[1, false], [2, true], [3, false], [4, false]],
		"the tray shows the gap where 2 was")
	assert_true(OrderMarks.tip(c, 1).contains("3 · March"), "order 3's hover still says 3")
	assert_true(OrderMarks.GAP_NOTE.contains("keep theirs"), "and the gap's hover says why it is there")


func test_a_new_order_takes_the_next_number_above_the_highest_held() -> void:
	var w := _four_marches()
	var c := OrdersController.new(w.state, CROWN)
	for m in w.marches:
		c.queue_move(m[0], m[1])
	c.cancel(1)
	assert_eq(c.queue_move(w.marches[1][0], w.marches[1][1]), "", "given again")
	assert_eq(c.number_of(3), 5, "a number in the middle is never handed out again this turn: the march given again is 5")
	assert_eq(c.number_gaps(), [2])
	c.cancel(3)
	assert_eq(c.number_gaps(), [2], "cancelling the LAST order leaves no gap after it")
	assert_eq(c.queue_move(w.marches[1][0], w.marches[1][1]), "")
	assert_eq(c.number_of(3), 5, "and the next order takes that number (a slip put right reads as the same order)")
	for i in [3, 2, 1, 0]:
		c.cancel(i)
	assert_eq(c.number_gaps(), [], "everything cancelled: nothing left to keep apart, so no gaps")
	assert_eq(c.queue_move(w.marches[0][0], w.marches[0][1]), "")
	assert_eq(c.number_of(0), 1, "and the numbers start at 1 again")


func test_a_realm_order_has_no_number_and_makes_no_gap() -> void:
	var s := GameState.with_rulers(7, {CROWN: "regents_court"})
	var c := OrdersController.new(s, CROWN)
	assert_eq(c.queue_recruit(String(c.recruitable_types()[0].id)), "")
	var mandate := ""
	for o in Forecast.sacrifice_options(s, CROWN, []):
		if bool(o.ok) and mandate.is_empty():
			mandate = String(o.mandate)
	assert_eq(c.queue_sacrifice(mandate), "", "a mandate")
	assert_eq(c.queue_recruit(String(c.recruitable_types()[0].id)), "")
	assert_eq([c.number_of(0), c.number_of(1), c.number_of(2)], [1, 0, 2])
	assert_eq(c.cancel(1), "")
	assert_eq([c.number_of(0), c.number_of(1)], [1, 2])
	assert_eq(c.number_gaps(), [])


func test_an_order_removed_by_a_recheck_leaves_a_gap_too() -> void:
	var s := Kit.game("rulers")
	var c := OrdersController.new(s, CROWN)
	assert_eq(c.queue_muster(MusterOrder.transfer("kingdom-1", "", [0, 1])), "", "a split (1)")
	assert_eq(c.queue_move("kingdom-3", "westwatch"), "", "the new army's march (2)")
	assert_eq(c.queue_move("kingdom-1", "highcrag"), "", "the old army's march (3)")
	assert_eq(c.cancel(0), "", "cancel the split: the new army's march goes with it")
	assert_eq(c.orders().size(), 1)
	assert_eq(c.number_of(0), 3, "the old army's march is still 3")
	assert_eq(c.number_gaps(), [1, 2])


func test_the_session_keeps_numbers_per_seat_and_starts_again_next_turn() -> void:
	var session := GameSession.new(GameState.with_rulers(99, {CROWN: "regents_court"}), [CROWN, CLANS], 99, StubBattleResolver.new(), {})
	var c := OrdersController.new(session.state(), CROWN, session)
	var types := c.recruitable_types()
	assert_eq(c.queue_recruit(String(types[0].id)), "")
	assert_eq(c.queue_recruit(String(types[1].id)), "")
	assert_eq(c.queue_recruit(String(types[0].id)), "")
	assert_eq(c.cancel(0), "")
	assert_eq([c.number_of(0), c.number_of(1)], [2, 3], "through the session's book too")
	assert_eq(session.order_number_gaps(), [1])
	assert_eq(session.end_turn(), "")
	assert_eq(session.begin_turn(), "")
	assert_eq(c.number_of(0), 0, "the next seat is at the controls: the Crown's numbers are not theirs to read")
	assert_eq(c.number_gaps(), [])
	var d := OrdersController.new(session.state(), CLANS, session)
	assert_eq(d.queue_recruit(String(d.recruitable_types()[0].id)), "")
	assert_eq(d.number_of(0), 1, "the second seat's numbers start at 1")
	assert_eq(session.end_turn(), "")
	if session.current_player() == CROWN and not session.begin_turn().is_empty():
		pass  # already at the controls
	var e := OrdersController.new(session.state(), CROWN, session)
	assert_eq(e.queue_recruit(String(e.recruitable_types()[0].id)), "")
	assert_eq(e.number_of(0), 1, "a new turn: the numbers start at 1 again")
	assert_eq(e.number_gaps(), [])


func test_numbers_never_reach_the_record_or_the_resolver() -> void:
	var a := OrderBook.new()
	var b := OrderBook.new()
	var s := GameState.with_rulers(7, {CROWN: "regents_court"})
	var t := String(OrdersController.new(s, CROWN).recruitable_types()[0].id)
	for book: OrderBook in [a, b]:
		assert_eq(book.submit(s, CROWN, RecruitOrder.new(t)), "")
	assert_eq(a.submit(s, CROWN, RecruitOrder.new(t)), "")
	assert_eq(a.submit(s, CROWN, RecruitOrder.new(t)), "")
	a.cancel(s, CROWN, 1)
	a.cancel(s, CROWN, 0)  # a holds one recruit numbered 3; b holds one numbered 1
	assert_eq(a.number_of(CROWN, a.orders_for(CROWN)[0]), 3)
	assert_eq(a.to_dict(), b.to_dict(), "the saved form of the orders is the same: a number is only what the player reads")
