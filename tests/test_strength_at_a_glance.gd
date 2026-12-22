extends "res://tests/test_case.gd"
## Ticket 16 (12-17): comparing your army's strength with an enemy's at a glance.
##   (c) a plate counts what the card counts (fighters: units and commander);
##   (a) every army plate's hover opens with "Fighters: N · rough strength S", the card's two numbers;
##   (b) with one of your armies selected, each rival army in clear sight wears a mark of the quick odds (the march forecast's test
##       battles), "✓" likely win, "=" close, "✕" likely loss, worked off one a frame and kept for the turn.

const Fx := preload("res://tests/siege_fixtures.gd")
const BOARD_SIZE := Vector2(1200, 836)
const CROWN := "kingdom"
const CLANS := "beasts"


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _board(state: GameState, viewer: String) -> Board3D:
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(state, viewer)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = BOARD_SIZE
	b.build_now()
	return b


func _drop(b: Board3D) -> void:
	var map: Node = b.map
	if map != null:
		map.free()
	elif is_instance_valid(b):
		b.free()


func _texts(pc: Control) -> Array:
	return pc.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)


func test_a_plate_counts_the_fighters_the_card_counts() -> void:
	var s := GameState.new(5)
	var mine := s.find_army("kingdom-1")
	assert_true(mine.commander != null, "fixture: the starting army has a commander")
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 7)]))
	var b := _board(s, CROWN)
	for a in s.armies:
		if a.ruler != null:
			continue
		assert_eq(b.overlay.plate_text(s, a), str(Forecast.fighters_of(a)), "%s's plate says its fighters" % a.id)
		var pc: PanelContainer = b.overlay._army_plates[a.id]
		assert_true(_texts(pc).has(str(Forecast.fighters_of(a))), "and it is drawn: %s" % [_texts(pc)])
	assert_eq(b.overlay.plate_text(s, mine), str(mine.units.size() + 1), "units and the commander, as the card says")
	_drop(b)


func test_every_army_plate_says_fighters_and_rough_strength_on_hover() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 7)]))
	var b := _board(s, CROWN)
	for a in s.armies:
		if a.ruler != null:
			continue
		var pc: PanelContainer = b.overlay._army_plates[a.id]
		var want := "Fighters: %d · rough strength %d" % [Forecast.fighters_of(a), int(Breakdown.army_strength(s, a.id).total)]
		assert_true(pc.tooltip_text.begins_with(want), "%s: %s" % [a.id, pc.tooltip_text.left(80)])
	# the same two numbers as the rival's card shows
	var map: MapScreen = b.map
	map.select_army("beasts-9")
	var card := map.details
	assert_eq((card.find_children("UnitsLabel", "Label", true, false)[0] as Label).text, "Fighters: 7")
	assert_eq((card.find_children("StrengthLabel", "Label", true, false)[0] as Label).text, "Rough strength: %d" % int(Breakdown.army_strength(s, "beasts-9").total))
	_drop(b)


func test_a_selected_army_marks_each_rival_by_the_quick_odds_and_keeps_them() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 40)]))  # far too big for the starting army
	s.armies.append(Fx.army(s, ["beasts-8", CLANS, "rivermarch", Fx.units("tuskers", 1)]))  # a lone straggler
	var b := _board(s, CROWN)
	var map: MapScreen = b.map
	var ov = b.overlay
	for id in ["beasts-9", "beasts-8"]:
		assert_true((ov._army_plates[id] as Control).find_child("OddsMark", true, false) == null, "nothing is marked before you select an army")
	map.select_army("kingdom-1")
	b.build_now()
	assert_eq(ov._odds_queue.size(), 3, "all three rivals (the two added and the Clans' starting army) are queued, to be worked off a frame at a time")
	while ov._work_one_odds():
		pass
	var big: Control = ov._army_plates["beasts-9"]
	var small: Control = ov._army_plates["beasts-8"]
	var mark_big := big.find_child("OddsMark", true, false) as Label
	var mark_small := small.find_child("OddsMark", true, false) as Label
	assert_true(mark_big != null and mark_small != null, "each rival wears a mark")
	if mark_big != null and mark_small != null:
		assert_eq(mark_big.text, "✕", "40 Tuskers against the starting army: likely loss")
		assert_eq(mark_small.text, "✓", "a lone Tusker: likely win")
		var odds := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
		assert_eq(odds.label, "likely loss", "the mark is the march forecast's own verdict")
		assert_true(big.tooltip_text.contains("likely loss") and big.tooltip_text.contains("Fighters: 40"), big.tooltip_text.left(200))
	# kept for the turn: rebuilt plates take the marks at once, with nothing left to work out
	b.build_now()
	var again: Control = ov._army_plates["beasts-9"]
	assert_true(again.find_child("OddsMark", true, false) != null, "the plates of the next rebuild wear the kept marks")
	assert_true(ov._odds_queue.is_empty(), "nothing is queued again")
	_drop(b)


func test_your_own_armies_and_ghosts_are_never_marked() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["kingdom-8", CROWN, "crownkeep", Fx.units("spearmen", 2)]))
	var b := _board(s, CROWN)
	b.map.select_army("kingdom-1")
	b.build_now()
	assert_false(b.overlay._odds_queue.any(func(j): return j[1] == "kingdom-8"), "your own army is never queued")
	assert_true((b.overlay._army_plates["kingdom-8"] as Control).find_child("OddsMark", true, false) == null, "your own army has no mark")
	_drop(b)
