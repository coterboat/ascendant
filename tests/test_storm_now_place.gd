extends "res://tests/test_case.gd"
## Ticket 17 item 1 (newcomer round 14, turns 22 and 26): "Storm now" sat in a different place on different army cards, and a
## click meant for March set a Storm order.
##   On an army card with a Recruit button (an army in a fort you recruit in) the row was Recruit, March, Storm now: Storm now at
##   about x 313 in the round's window. On any other army card with a move into an enemy fort the row was March, Storm now,
##   Cancel order: Storm now from about x 200 to 300, which is where March sits on a card with Recruit (the player clicked 250,179
##   for March 92 times). On turn 26 the player gave the Crown's 13th (at Grimtor, no fort) its march to Ravenhold, a walled keep,
##   then made that usual click for March: it landed on the 13th's Storm now, and the tray read "3 Storm Ravenhold".
## What this pins: Storm now sits in one place on every army card (a move into an enemy fort, with or without Recruit, and a
## besieger's own), and that place is clear of the first two buttons of every card, where the routine clicks land (the army
## card's Recruit and March, the province card's Recruit and Fort panel, an order card's Keep order).
## The runner's tests run before the scene tree is live, so no Container is ever sorted here: the first line of each action row is
## laid out by hand from the real controls' minimum sizes and the rows' own separations, as Godot's Box and Flow containers place
## them (left to right, a flow wrapping when the next button would pass the width, a box giving its expanding child what is left,
## a control that shrinks to the end against its slot's right edge).

const Fx := preload("res://tests/siege_fixtures.gd")
const FortTest := preload("res://tests/test_fort_panel.gd")
const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
## The width the pinned rows get in the card column (TableLayout.CARD_W less the card's side margins; 378 in the round's window).
const ROW_W := TableLayout.CARD_W - 22.0


## The Crown holds Blackwood (a keep: it recruits there) and Westwatch (no fort); the Clans hold Stonegate, a walled keep next to
## both, with 6 Tuskers inside. The Crown's 2nd stands at Blackwood, its 3rd at Westwatch.
func _state() -> GameState:
	var s := Fx.state([
		["kingdom-2", CROWN, "blackwood", Fx.units("knights", 9)],
		["kingdom-3", CROWN, "westwatch", Fx.units("knights", 7)],
		["beasts-4", CLANS, "stonegate", Fx.units("tuskers", 6)],
	], {"blackwood": CROWN, "westwatch": CROWN, "stonegate": CLANS})
	s.next_army_ids = {"kingdom": 20, "beasts": 20}
	return s


func _map(s: GameState, viewer: String) -> MapScreen:
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, viewer)
	return map


func _find(root: Node, node_name: String) -> Control:
	var found := root.find_children(node_name, "", true, false)
	return found[0] as Control if not found.is_empty() else null


## The rects (in the row's space, the row ROW_W wide) of every button on the first line of the open card's action row `row_name`,
## by name.
func _row(map: MapScreen, row_name: String) -> Dictionary:
	var out := {}
	var row := _find(map.cards.pinned, row_name)
	if row != null:
		_place(row, Vector2.ZERO, ROW_W, out)
	return out


func _shown(c: Node) -> Array:
	return c.get_children().filter(func(n): return n is Control and n.visible and not n.top_level)


## Places `c` at `at`, `width` wide, and records its buttons (first line only).
func _place(c: Control, at: Vector2, width: float, out: Dictionary) -> void:
	if c is BaseButton:
		var size := c.get_combined_minimum_size()
		var x := at.x + (width - size.x if c.size_flags_horizontal & Control.SIZE_SHRINK_END and width > size.x else 0.0)
		out[String(c.name)] = Rect2(Vector2(x, at.y), size)
		return
	var kids := _shown(c)
	if c is HFlowContainer:
		var sep := c.get_theme_constant("h_separation")
		var x := 0.0
		for k in kids:
			var w: float = k.get_combined_minimum_size().x
			if x > 0.0 and x + w > width:
				return  # the next line
			_place(k, at + Vector2(x, 0), w, out)
			x += w + sep
	elif c is HBoxContainer:
		var sep := c.get_theme_constant("separation")
		var fixed := 0.0
		var expanding := 0
		for k in kids:
			if k.size_flags_horizontal & Control.SIZE_EXPAND:
				expanding += 1
			else:
				fixed += k.get_combined_minimum_size().x
		var spare := maxf(width - fixed - sep * maxf(kids.size() - 1, 0), 0.0)
		var x := 0.0
		for k in kids:
			var w: float = spare / expanding if k.size_flags_horizontal & Control.SIZE_EXPAND else k.get_combined_minimum_size().x
			_place(k, at + Vector2(x, 0), w, out)
			x += w + sep
	elif c is VBoxContainer and not kids.is_empty():
		_place(kids[0], at, width, out)


## The first two buttons of a row (where the routine clicks land).
func _first_two(rects: Dictionary) -> Dictionary:
	var names := rects.keys()
	names.sort_custom(func(a, b): return (rects[a] as Rect2).position.x < (rects[b] as Rect2).position.x)
	var out := {}
	for n in names.slice(0, 2):
		out[n] = rects[n]
	return out


func test_storm_now_has_one_place_on_every_army_card_clear_of_the_routine_buttons() -> void:
	var s := _state()
	var map := _map(s, CROWN)
	assert_eq(map.queue_move("kingdom-2", "stonegate"), "", "the 2nd (in its keep at Blackwood) marches on Stonegate")
	assert_eq(map.queue_move("kingdom-3", "stonegate"), "", "the 3rd (at Westwatch, no fort) marches on Stonegate")
	var storm := {}  # the card -> Storm now's rect
	var routine := {}  # "card: button" -> rect, every card's first two buttons
	# The army in its own keep: Recruit and March first.
	map.select_army("kingdom-2")
	assert_true(_find(map.details, "RecruitButton") != null, "the 2nd stands where you recruit: its card has Recruit")
	var rects := _row(map, "ArmyActions")
	storm["with Recruit"] = rects.get("StormNowToggle")
	for k in _first_two(rects):
		routine["army card with Recruit: " + k] = rects[k]
	# The army with no fort under it: March first.
	map.select_army("kingdom-3")
	assert_true(_find(map.details, "RecruitButton") == null, "the 3rd has no Recruit")
	rects = _row(map, "ArmyActions")
	storm["without Recruit"] = rects.get("StormNowToggle")
	for k in _first_two(rects):
		routine["army card: " + k] = rects[k]
	# The province card of a fort you recruit in, and an order's card (from its tray token).
	map.select_province("blackwood")
	rects = _row(map, "ProvinceActions")
	for k in _first_two(rects):
		routine["province card: " + k] = rects[k]
	map.cards.open_order(map.orders.orders()[0])
	rects = _row(map, "OrderActions")
	for k in _first_two(rects):
		routine["order card: " + k] = rects[k]
	map.free()
	# A besieger's card: its own Storm now (the Clans' 5th at the Crown's Stonegate).
	var m2 := _map(FortTest.besieged_keep(), CLANS)
	m2.select_army("beasts-5")
	storm["besieger"] = _row(m2, "ArmyActions").get("StormNowToggle")
	m2.free()
	for k in storm:
		assert_true(storm[k] is Rect2, "Storm now is on the first line of the action row of the army card %s" % k)
	for b in ["army card with Recruit: RecruitButton", "army card with Recruit: MarchButton", "army card: MarchButton",
			"province card: RecruitButton", "order card: KeepButton"]:
		assert_true(routine.has(b), "found the %s: %s" % [b, routine.keys()])
	if not storm.values().all(func(r): return r is Rect2):
		return
	# One place on every army card.
	var first: Rect2 = storm["with Recruit"]
	for k in storm:
		var r: Rect2 = storm[k]
		assert_true(r.position.distance_to(first.position) < 1.0 and absf(r.size.x - first.size.x) < 1.0,
			"Storm now on the army card %s sits where it does on the card with Recruit: %s vs %s" % [k, r, first])
	# And never where another card's routine button sits.
	for k in storm:
		var r: Rect2 = storm[k]
		for x in [48.0, 148.0]:  # the routine clicks, 150,179 and 250,179 in the window (see ROUTINE_X below)
			assert_false(x >= r.position.x and x < r.end.x, "Storm now (army card %s, %s) is under a routine click at x %d of the row" % [k, r, x])
		for b in routine:
			if String(b).ends_with("StormNowToggle"):
				continue  # an army card whose row holds only March: Storm now is its second button, but at the row's right end
			var br: Rect2 = routine[b]
			var overlap_x := minf(r.end.x, br.end.x) - maxf(r.position.x, br.position.x)
			assert_false(overlap_x > 0.0, "Storm now (army card %s, x %d to %d) is clear of the %s (x %d to %d)" % [
				k, r.position.x, r.end.x, b, br.position.x, br.end.x])


## The director's ruling on ticket 17 (12-12): a take-back may not sit where a routine click lands. The player's routine clicks on a
## card's action row were 150,179 (the first spot: March, or Recruit) and 250,179 (the second: March on a card with Recruit); with the
## row starting at x 102 in the window, those are x 48 and x 148 of the row. On every army card, in every state, what is under those
## two points is March, Recruit or a button that only opens something (never Cancel order, Cancel muster, Change route or Storm now),
## or nothing.
const ROUTINE_X := [48.0, 148.0]
const TAKE_BACKS := ["CancelButton", "ViaButton", "StormNowToggle"]


func _under_routine_clicks(map: MapScreen) -> Array:
	var rects := _row(map, "ArmyActions")
	var out := []
	for x in ROUTINE_X:
		for n in rects:
			var r: Rect2 = rects[n]
			if x >= r.position.x and x < r.end.x:
				out.append(n)
	return out


func test_the_march_spot_is_never_a_take_back_on_any_army_card() -> void:
	var states := {}  # what the card shows -> the buttons under the routine clicks
	var s := _state()
	var map := _map(s, CROWN)
	map.select_army("kingdom-2")
	states["with Recruit, no order"] = _under_routine_clicks(map)
	map.select_army("kingdom-3")
	states["no Recruit, no order"] = _under_routine_clicks(map)
	assert_eq(map.queue_move("kingdom-2", "wildmoor"), "", "the 2nd marches on Wildmoor (no fort)")
	assert_eq(map.queue_move("kingdom-3", "crownkeep"), "", "the 3rd marches home to Crownkeep")
	map.select_army("kingdom-2")
	states["with Recruit, a march"] = _under_routine_clicks(map)
	map.select_army("kingdom-3")
	states["no Recruit, a march"] = _under_routine_clicks(map)
	map.free()
	s = _state()
	map = _map(s, CROWN)
	assert_eq(map.queue_move("kingdom-2", "stonegate"), "")
	assert_eq(map.queue_move("kingdom-3", "stonegate"), "")
	map.select_army("kingdom-2")
	states["with Recruit, a march into an enemy fort"] = _under_routine_clicks(map)
	map.select_army("kingdom-3")
	states["no Recruit, a march into an enemy fort"] = _under_routine_clicks(map)
	(_find(map.details, "StormNowToggle") as BaseButton).button_pressed = true
	map.select_army("kingdom-3")
	states["no Recruit, the storm ticked"] = _under_routine_clicks(map)
	map.free()
	s = _state()
	map = _map(s, CROWN)
	assert_eq(map.queue_muster(MusterOrder.transfer("kingdom-3", "", [0])), "", "a split of the 3rd")
	map.select_army("kingdom-3")
	states["no Recruit, a split"] = _under_routine_clicks(map)
	map.free()
	var m2 := _map(FortTest.besieged_keep(), CLANS)
	m2.select_army("beasts-5")
	states["a besieger"] = _under_routine_clicks(m2)
	m2.free()
	for k in states:
		for n in states[k]:
			assert_false(TAKE_BACKS.has(n), "the army card %s: a routine click (x 48 or 148 of the row) lands on %s" % [k, n])
