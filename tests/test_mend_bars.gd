extends "res://tests/test_case.gd"
## Playtest note 7 (12-22, the owner): "It's also not clear when or how much health a unit is going to get back from waiting its turn. So
## that needs to show up. Kind of how Total War does it ... it'll show green, showing where that bar would be the next turn."
## The unit bars on an army's card show next turn's healing from MendRules.forecast (the harvest lane's rule and its own forecast), with
## the orders as they stand. Every expected number is read from that forecast: no rate is written here.

const MAP_SCENE := "res://ui/map_screen.tscn"


## The Crown's first army, wounded, resting in its capital's fort.
func _open() -> MapScreen:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true, "healing": MendData.default_rules()})  # resting on, as a new game has it
	var army: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	army.location = s.find_faction("kingdom").capital
	for u in army.units:
		u.current_hp = maxi(1, u.type.hp / 2)
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.select_army(army.id)
	return map


func _close(map: MapScreen) -> void:
	map.get_parent().remove_child(map)
	map.free()


func _chips(map: MapScreen) -> Array:
	var strip := map.details.find_child("UnitStrip", true, false) as UnitStrip
	return strip.chips() if strip != null else []


func _army(map: MapScreen) -> Army:
	return map.state.find_army(map.selected_army_id)


func test_a_resting_armys_bars_show_where_they_will_be_next_turn() -> void:
	var map := _open()
	var army := _army(map)
	var entry: Dictionary = MendRules.forecast(map.state, "kingdom", map.orders.orders()).get(army.id, {})
	assert_false(entry.is_empty(), "the rules forecast this army's healing")
	assert_eq(var_to_str(map.orders.mend_entry(army.id)), var_to_str(entry), "the cards read the rules' own forecast, with the orders as they stand")
	var units: Array = entry.fighters.filter(func(f): return String(f.kind) == "unit")
	var chips: Array = _chips(map).filter(func(c): return not c.is_commander and not c.is_ruler)
	assert_eq(chips.size(), units.size(), "a bar for each unit")
	var healed := 0
	for i in chips.size():
		var chip: UnitStrip.Chip = chips[i]
		var f: Dictionary = units[i]
		assert_eq(chip.heal, int(f.heal), "unit %d: the green segment is the forecast's gain (%d)" % [i, int(f.heal)])
		assert_eq(chip.max_hp, maxi(int(f.max), chip.hp), "against the forecast's own maximum")
		if int(f.heal) > 0:
			healed += 1
			assert_true(chip.next_fraction() > chip.fraction(), "its bar will be longer next turn")
			assert_true(is_equal_approx(chip.next_fraction(), float(int(f.after)) / float(chip.max_hp)), "exactly up to where the forecast puts it")
			assert_true(chip.tooltip_text.begins_with("%d/%d hp · +%d next turn" % [int(f.before), chip.max_hp, int(f.heal)]), "and its hover says the numbers: %s" % chip.tooltip_text.left(60))
			for part in f.parts:
				assert_true(chip.tooltip_text.get_slice("\n", 0).contains(String(part.source)), "with where it comes from (%s)" % String(part.source))
	assert_true(MendRules.on(map.state), "the fixture has resting on")
	assert_true(int(entry.total) > 0 and healed > 0, "a wounded army resting in its own fort mends, and a bar shows it")
	assert_false(String(entry.why).is_empty(), "the forecast says why")
	assert_true(String(_chips(map)[_chips(map).size() - 1].tooltip_text).replace("\n", " ").contains(String(entry.why).left(30)), "and the hover carries that sentence: %s" % String(entry.why))
	_close(map)


func test_ordering_a_march_takes_the_green_away_and_cancelling_brings_it_back() -> void:
	var map := _open()
	var army := _army(map)
	var resting: Dictionary = map.orders.mend_entry(army.id)
	var to := String(map.state.find_province(army.location).neighbors[0])
	assert_eq(map.queue_move(army.id, to), "", "the army is ordered to march")
	var marching: Dictionary = MendRules.forecast(map.state, "kingdom", map.orders.orders()).get(army.id, {})
	var chips: Array = _chips(map).filter(func(c): return not c.is_commander and not c.is_ruler)
	var units: Array = marching.fighters.filter(func(f): return String(f.kind) == "unit")
	for i in chips.size():
		assert_eq((chips[i] as UnitStrip.Chip).heal, 0 if bool(marching.battle) else int(units[i].heal), "unit %d follows the forecast for the march" % i)
	assert_true(int(marching.total) < int(resting.total), "a march mends less than rest (%d against %d)" % [int(marching.total), int(resting.total)])
	var first: UnitStrip.Chip = chips[0]
	assert_false(String(marching.why).is_empty(), "the forecast says why the march doesn't rest")
	assert_true(first.tooltip_text.replace("\n", " ").contains(String(marching.why).left(30)), "and its hover says so: %s" % first.tooltip_text.left(120))
	map.cancel_order(0)
	map.select_army(army.id)
	chips = _chips(map).filter(func(c): return not c.is_commander and not c.is_ruler)
	var back: Array = resting.fighters.filter(func(f): return String(f.kind) == "unit")
	for i in chips.size():
		assert_eq((chips[i] as UnitStrip.Chip).heal, int(back[i].heal), "unit %d: the order cancelled, the rest is forecast again" % i)
	_close(map)


func test_the_line_says_each_case_in_words() -> void:
	assert_eq(UnitStrip.mending_line(26, 58, 14, false), "26/58 hp · +14 next turn")
	assert_eq(UnitStrip.mending_line(58, 58, 0, false), "58/58 hp · full")
	assert_eq(UnitStrip.mending_line(26, 58, 0, false), "26/58 hp · no healing next turn")
	assert_eq(UnitStrip.mending_line(26, 58, -3, false), "26/58 hp · -3 next turn")
	assert_eq(UnitStrip.mending_line(26, 58, 9, true), "26/58 hp · fights this turn", "no number for an army that fights: it may be hurt first")


func test_a_rivals_bars_carry_no_forecast() -> void:
	var map := _open()
	var rival: Army = map.state.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	assert_true(map.orders.mend_entry(rival.id).is_empty(), "the forecast is only for the viewer's own armies")
	map.select_army(rival.id)
	for c in _chips(map):
		assert_eq((c as UnitStrip.Chip).heal, 0, "no green on a rival's bar")
		assert_false(String(c.tooltip_text).contains("next turn"), "and nothing about next turn in its hover")
	_close(map)


## The director, 12-23: the bars must be big enough to carry it, and the army as a whole must say it too: a line in the Armies panel
## and a green up-tick on the army's plate on the map.
func test_the_army_says_it_as_a_whole_in_the_panel_and_on_its_plate() -> void:
	assert_true(UnitStrip.BAR_H >= 8.0, "a unit's bar is at least 8 px tall (%s)" % UnitStrip.BAR_H)
	var map := _open()
	var army := _army(map)
	var entry: Dictionary = map.orders.mend_entry(army.id)
	var glance: Dictionary = map.orders.mend_glance(army.id)
	assert_eq(int(glance.total), int(entry.total), "the glance is the forecast's total")
	assert_eq(String(glance.text), "+%d hp next turn" % int(entry.total), "in words")
	map.army_view.open()
	var row: Control = map.army_view.panel.list.get_node_or_null(NodePath("Row_%s" % army.id.validate_node_name()))
	var label := row.find_child("Mend", true, false) as Label
	assert_true(label != null and label.text == String(glance.text), "the army's row in the Armies panel says it: %s" % (label.text if label else "no label"))
	var to := String(map.state.find_province(army.location).neighbors[0])
	map.queue_move(army.id, to)
	var marching: Dictionary = map.orders.mend_glance(army.id)
	assert_true(int(marching.total) < int(glance.total), "ordered to march, it mends less")
	row = map.army_view.panel.list.get_node_or_null(NodePath("Row_%s" % army.id.validate_node_name()))
	label = row.find_child("Mend", true, false) as Label
	assert_eq(label.text if label != null else "", String(marching.text), "and the row follows at once: %s" % String(marching.text))
	_close(map)


func test_the_plate_on_the_map_wears_the_up_tick_only_while_the_army_will_mend() -> void:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true, "healing": MendData.default_rules()})
	var army: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	army.location = s.find_faction("kingdom").capital
	for u in army.units:
		u.current_hp = maxi(1, u.type.hp / 2)
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.overlay.refresh()
	var plate: Control = b.overlay._army_plates[army.id]
	assert_eq(int(plate.get_meta("mends", 0)), int(map.orders.mend_entry(army.id).total), "resting wounded: the plate carries the forecast's gain")
	assert_true(int(plate.get_meta("mends", 0)) > 0, "which is more than nothing, so the up-tick is drawn")
	assert_true(String(plate.tooltip_text).contains(String(map.orders.mend_glance(army.id).text)), "and its hover says how much")
	map.queue_move(army.id, String(s.find_province(army.location).neighbors[0]))
	b.overlay.refresh()
	plate = b.overlay._army_plates[army.id]
	assert_eq(int(plate.get_meta("mends", 0)), int(map.orders.mend_glance(army.id).total), "ordered to march: the plate follows the forecast")
	for a in s.armies:
		if a.owner != "kingdom":
			assert_false((b.overlay._army_plates[a.id] as Control).has_meta("mends"), "a rival's plate says nothing of its healing")
	map.free()
