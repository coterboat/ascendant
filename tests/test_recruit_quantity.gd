extends "res://tests/test_case.gd"
## Newcomer rounds 1 and 2: recruiting was one click per unit (6-8 clicks every turn), and the recruit list's rows moved (a new unit after
## the Oath took a row in the middle; a warning line appeared between rows), so the same spot bought another unit. What this pins:
##   Forecast.recruit_room: how many more of a unit the rules accept in a row, the gold left after each and the fort's count, the same
##     as queueing them one by one (at the capital, at a fort with its limit, short of gold, with the ruler);
##   the rows' stable order: the starting roster, then the engine, then the units a transformation added;
##   the card: each row has "+5" and "Max N" whose labels and hovers say what they queue before anything is, a press queues that many
##     RecruitOrders (one per unit, the rules' format unchanged) and the tray shows them as one token; the rows keep their order and
##     place through it, and a row's warning sits under all the rows.

const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"


func _world(gold: int = 500) -> GameState:
	var s := GameState.with_magic(9, {CROWN: "regents_court", CLANS: {"ruler": "fang_chieftain", "mandates": ["tithe_of_blood"]}})
	s.setup_sieges()
	for f in s.factions:
		f.gold = gold
	return s


func _map(s: GameState, viewer: String = CLANS) -> MapScreen:
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, viewer)
	return map


func _open_recruit(map: MapScreen, pid: String) -> Control:
	map.select_province(pid)
	var open := map.details.find_children("RecruitButton", "Button", true, false)
	assert_false(open.is_empty(), "%s has its Recruit button" % pid)
	if not open.is_empty():
		(open[0] as Button).button_pressed = true
	var found := map.details.find_children("RecruitSection", "", true, false)
	return found[0] if not found.is_empty() else null


## Queues `type_id` at `at` one by one until the rules refuse: how many were accepted and the gold left after each.
func _one_by_one(s: GameState, faction: String, type_id: String, at: String) -> Array:
	var c := OrdersController.new(s, faction)
	var golds := []
	for i in 40:
		var why := c.queue_recruit_with_ruler(type_id) if at == RecruitOrder.AT_RULER else c.queue_recruit(type_id, at)
		if not why.is_empty():
			break
		golds.append(int(c.gold_after_recruits().gold_after))
	return golds


# --- the rules' count -----------------------------------------------------------------------------

func test_recruit_room_is_what_queueing_them_one_by_one_accepts() -> void:
	# the capital's citadel: its limit stops it
	var s := _world(500)
	var capital: String = s.find_faction(CLANS).capital
	var room := Forecast.recruit_room(s, CLANS, "tuskers", "", [])
	var golds := _one_by_one(s, CLANS, "tuskers", "")
	assert_eq(int(room.max), golds.size(), "at the capital: %d" % golds.size())
	assert_eq(room.gold_after, golds, "the gold left after each")
	assert_eq(int(room.limit), SiegeRules.recruit_limit(s.find_province(capital).fort_level), "the fort's limit")
	assert_eq(int(room.count), 0)
	assert_eq(int(room.max), int(room.limit), "plenty of gold: the limit is what stops it")
	assert_false(String(room.stop_reason).is_empty(), "and it says why the next would be refused")
	# short of gold: the gold stops it
	var poor := _world(30)
	var poor_room := Forecast.recruit_room(poor, CLANS, "tuskers", "", [])
	assert_eq(int(poor_room.max), _one_by_one(poor, CLANS, "tuskers", "").size(), "short of gold")
	assert_eq(int(poor_room.max), 30 / int(poor_room.price), "as many as the gold buys")
	assert_eq(String(poor_room.stop_code), "not_enough_gold")
	# after orders already queued: they count
	var c := OrdersController.new(s, CLANS)
	for i in 3:
		assert_eq(c.queue_recruit("fangthrowers"), "")
	var after := Forecast.recruit_room(s, CLANS, "tuskers", "", c.orders())
	assert_eq(int(after.count), 3, "three already ordered at the capital")
	assert_eq(int(after.max), int(after.limit) - 3, "the rest of the limit")
	assert_eq(int(after.gold_before), int(c.gold_after_recruits().gold_after), "from the gold the queued orders leave")


func test_recruit_room_with_the_ruler_is_warband_musters_limit() -> void:
	var s := _world(500)
	var info := OrdersController.new(s, CLANS).ruler_recruit_info()
	if not bool(info.get("ok", false)):
		fail("this build's ruler can't recruit in the field")
		return
	var room := Forecast.recruit_room(s, CLANS, "tuskers", RecruitOrder.AT_RULER, [])
	assert_eq(int(room.max), _one_by_one(s, CLANS, "tuskers", RecruitOrder.AT_RULER).size(), "with the ruler")
	assert_eq(int(room.max), int(info.limit), "Warband Muster's limit")


# --- the rows' order --------------------------------------------------------------------------------

func test_the_rows_keep_the_roster_order_and_a_unit_that_joins_goes_last() -> void:
	var s := _world()
	var before: Array = OrdersController.new(s, CLANS).recruitable_types_at(s.find_faction(CLANS).capital).map(func(u): return String(u.id))
	assert_true(SiegeRules.is_engine(OrdersController.new(s, CLANS).recruitable_types_at(s.find_faction(CLANS).capital).back()),
		"the engine ends the list at a citadel: %s" % [before])
	# the Blood Pact adds Bloodsworn (and renames Tuskers)
	var pact := AscensionRules.with_nodes(s, CLANS, ["beasts_boar_hide", "beasts_raiding", "beasts_oath_blood", "beasts_blood_pact"])
	var ids: Array = OrdersController.new(pact, CLANS).recruitable_types_at(pact.find_faction(CLANS).capital).map(func(u): return String(u.id))
	var joined := ids.filter(func(id): return not AscensionRules.new_unit_data(id).is_empty())
	if joined.is_empty():
		fail("the Blood Pact added a unit (ids %s)" % [ids])
		return
	assert_eq(ids.slice(0, before.size()), before, "every old row keeps its place, the engine too")
	assert_eq(ids.slice(before.size()), joined, "the new unit comes after them")
	# the pure order
	var engine := SiegeRules.engine_type(CLANS)
	var bloodsworn := AscensionRules.new_unit_type(String(joined[0]))
	var tuskers: UnitType = pact.find_faction(CLANS).unit_types[0]
	assert_eq(OrdersController.recruit_row_order([bloodsworn, tuskers, engine]), [tuskers, engine, bloodsworn])


# --- the card ----------------------------------------------------------------------------------------

func test_each_row_has_plus_five_and_max_with_their_counts_shown_before_anything_is_queued() -> void:
	var s := _world(500)
	var map := _map(s)
	var capital: String = s.find_faction(CLANS).capital
	var section := _open_recruit(map, capital)
	if section == null:
		map.free()
		return
	var room := Forecast.recruit_room(s, CLANS, "tuskers", "", [])
	var five := section.find_child("RecruitFive_tuskers", true, false) as Button
	var most := section.find_child("RecruitMax_tuskers", true, false) as Button
	assert_true(five != null and most != null, "the Tuskers row has +5 and Max")
	if five == null or most == null:
		map.free()
		return
	assert_eq(five.text, "+5")
	assert_eq(most.text, "Max %d" % int(room.max), "Max says how many")
	assert_eq(five.get_parent().get_parent(), section.find_child("RecruitRow_tuskers", true, false), "beside the unit's button, in its row")
	assert_true(five.tooltip_text.contains("5 Tuskers: %d gold, leaving %d." % [5 * int(room.price), int(room.gold_after[4])]), "its hover says the cost and the gold left: %s" % five.tooltip_text)
	assert_true(five.tooltip_text.contains("5 of %d this turn" % int(room.limit)), "and the fort's count after them")
	assert_true(most.tooltip_text.contains("No room for more"), "Max says what stops it")
	assert_eq(map.orders.orders().size(), 0, "nothing is queued by showing them")
	assert_true(section.find_child("RecruitFive_*", true, false) != null and section.find_children("Recruit_*", "Button", true, false).size() == map.orders.recruitable_types_at(capital).size(),
		"one unit button per row, as before (the quantity buttons aren't Recruit_*)")
	map.free()


func test_the_engines_row_has_plus_five_and_max_too_greyed_with_why() -> void:
	# Newcomer round 4 (t08): the Wallbreakers row had no +5/Max while every other row did. It has them now, live when the rules take
	# two or more, greyed with what stops them otherwise (an engine needs an army there to carry it).
	var s := _world(500)
	var capital: String = s.find_faction(CLANS).capital
	var engine := SiegeRules.engine_type(CLANS)
	var eid := String(engine.id).validate_node_name()
	var map := _map(s)
	var section := _open_recruit(map, capital)
	if section == null:
		map.free()
		return
	var five := section.find_child("RecruitFive_%s" % eid, true, false) as Button
	var most := section.find_child("RecruitMax_%s" % eid, true, false) as Button
	assert_true(five != null and most != null, "the %s row has +5 and Max" % engine.name)
	if five == null or most == null:
		map.free()
		return
	assert_eq(five.get_parent().get_parent(), section.find_child("RecruitRow_%s" % eid, true, false), "in its row")
	var room := Forecast.recruit_room(s, CLANS, String(engine.id), "", [])
	assert_eq(most.disabled, int(room.max) < 2, "Max is live exactly when two or more fit (%d)" % int(room.max))
	assert_eq(five.disabled, int(room.max) < 5, "+5 when five do")
	if int(room.max) < 2:
		assert_true(most.tooltip_text.contains(String(room.stop_reason).left(30)), "greyed, its hover says why: %s" % most.tooltip_text)
	map.free()
	# With nobody at the capital to carry one, both are greyed and say why.
	var bare := _world(500)
	bare.armies = bare.armies.filter(func(a): return a.location != capital or a.owner != CLANS)
	var map2 := _map(bare)
	var section2 := _open_recruit(map2, capital)
	if section2 == null:
		map2.free()
		return
	var room2 := Forecast.recruit_room(bare, CLANS, String(engine.id), "", [])
	assert_eq(int(room2.max), 0, "no army to carry an engine: %s" % room2.stop_reason)
	for n in ["RecruitFive_%s" % eid, "RecruitMax_%s" % eid]:
		var q := section2.find_child(n, true, false) as Button
		assert_true(q != null and q.disabled, "%s is there, greyed" % n)
		assert_true(q != null and q.tooltip_text.contains(String(room2.stop_reason).left(30)), "and its hover says why: %s" % (q.tooltip_text if q != null else ""))
	map2.free()


func test_plus_five_queues_five_recruit_orders_one_token_and_the_rows_stay_put() -> void:
	var s := _world(500)
	var map := _map(s)
	var capital: String = s.find_faction(CLANS).capital
	var section := _open_recruit(map, capital)
	if section == null:
		map.free()
		return
	var rows_before := section.get_children().filter(func(n): return String(n.name).begins_with("RecruitRow_")).map(func(n): return [String(n.name), n.get_index()])
	var gold_preview := int(Forecast.recruit_room(s, CLANS, "tuskers", "", []).gold_after[4])
	(section.find_child("RecruitFive_tuskers", true, false) as Button).pressed.emit()
	var list := map.orders.orders()
	assert_eq(list.size(), 5, "five orders")
	assert_true(list.all(func(o): return o is RecruitOrder and o.unit_type_id == "tuskers"), "each a RecruitOrder for one unit: the rules' format is unchanged")
	assert_eq(int(map.orders.gold_after_recruits().gold_after), gold_preview, "the gold left is what the hover said")
	assert_true(map.status_text.begins_with("Recruits ordered: 5 Tuskers"), map.status_text)
	var tray := OrderTray.new()
	tray.refresh(map.orders)
	assert_eq(tray.tokens().size(), 1, "the tray shows them as one token")
	tray.free()
	section = map.details.find_children("RecruitSection", "", true, false)[0]
	var rows_after := section.get_children().filter(func(n): return String(n.name).begins_with("RecruitRow_")).map(func(n): return [String(n.name), n.get_index()])
	assert_eq(rows_after, rows_before, "every row is where it was")
	# Max fills the rest of the limit, and stops there
	var most := section.find_child("RecruitMax_tuskers", true, false) as Button
	var room := Forecast.recruit_room(s, CLANS, "tuskers", "", map.orders.orders())
	assert_eq(most.text, "Max %d" % int(room.max) if int(room.max) >= 2 else "Max")
	if int(room.max) >= 2:
		most.pressed.emit()
		assert_eq(map.orders.orders().size(), 5 + int(room.max), "Max queued the %d it said" % int(room.max))
	map.free()


func test_a_rows_warning_sits_under_all_the_rows() -> void:
	# the Crown with Sunlance and no sieges (test_magic_ui's world): enough mages leave the capital army's second rank exposed
	var s := AscensionRules.with_nodes(GameState.with_magic(9, {CROWN: "regents_court"}), CROWN, ["sunlance"])
	s.find_faction(CROWN).gold = 500
	var map := _map(s, CROWN)
	var capital: String = s.find_faction(CROWN).capital
	var mage := MagicRules.mage_type(CROWN)
	var exposed := false
	for i in 20:
		map.queue_recruit(String(mage.id))
		if not MagicView.recruit_warning(map.orders.view_state(), CROWN, String(mage.id), "", map.orders.orders()).is_empty():
			exposed = true
			break
	var section := _open_recruit(map, capital)
	if section == null or not exposed:
		fail("no exposed rank to warn about in this world")
		map.free()
		return
	var warn := section.find_child("RecruitExposed_%s" % String(mage.id).validate_node_name(), true, false) as Control
	assert_true(warn != null, "the warning shows")
	var last_row := -1
	for n in section.get_children():
		if String(n.name).begins_with("RecruitRow_"):
			last_row = maxi(last_row, n.get_index())
	assert_true(warn != null and warn.get_index() > last_row, "under every row, so it never pushes one down")
	assert_true(warn != null and (warn as Label).text.begins_with(mage.name), "and names its unit: %s" % (warn as Label).text if warn != null else "")
	map.free()
