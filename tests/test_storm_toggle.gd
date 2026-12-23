extends "res://tests/test_case.gd"
## Playtest note 13 (12-22, the owner): "When a fort is ready to siege, there should be a big button hanging over the fort that's
## basically a toggle saying storm at the end of this [turn]. And that would take all armies that don't have move orders out of the
## province to automatically go inside and attack the fort." The toggle over a fort on the 3D board (BoardOverlay): one for the fort,
## set through the one storm order the army card and the fort panel set; who storms, the odds and the walls on its second line.

const MAP_SCENE := "res://ui/map_screen.tscn"
const Overlay := preload("res://world3d/board_overlay.gd")


## The Crown with two armies at the walls of the Clans' keep at Stonegate, a garrison inside, on turn 4.
func _siege() -> GameState:
	var st := GameState.with_sieges(4, {}, {"rulers": true})
	st.current_turn = 3
	var fort := st.find_province("stonegate")
	fort.owner = "beasts"
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = SiegeRules.walls_max(2) - 3
	fort.siege_since = 2
	st.find_province("westwatch").owner = "kingdom"
	var first: Army = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	first.location = "stonegate"
	var second := Army.new()
	second.id = "kingdom-41"
	second.owner = "kingdom"
	second.location = "stonegate"
	for u in first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	st.armies.append(second)
	var foe: Army = st.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	foe.location = "stonegate"
	var errors := []
	assert_true(st.deep_copy(errors) != null, "the staged siege is a valid state: %s" % [errors])
	return st


func _board(st: GameState) -> Board3D:
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(st, "kingdom")
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.overlay.refresh()
	return b


func test_one_toggle_hangs_over_the_fort_and_sets_the_forts_one_storm_order() -> void:
	var st := _siege()
	var before := AutoBattleResolver.fights
	var b := _board(st)
	var ov: Control = b.overlay
	var map: MapScreen = b.map
	assert_eq(ov.storm_places(), ["stonegate"], "the one fort the Crown's armies stand at")
	var t: Button = ov.storm_toggle("stonegate")
	assert_true(t != null and not t.button_pressed and not t.disabled, "its toggle is there, off, and can be pressed")
	assert_true(t.text.begins_with(Overlay.STORM_OFF + "\n"), "it says what a press does: %s" % t.text)
	assert_true(t.text.contains("2 armies") and t.text.contains("walls %d" % st.find_province("stonegate").walls), "who storms and the walls: %s" % t.text)
	assert_eq(AutoBattleResolver.fights, before, "building it fights no test battle: the odds wait for the player to rest")
	assert_true(ov.work_one_storm(), "the odds are worked out in their turn")
	t = ov.storm_toggle("stonegate")
	var odds: Dictionary = FortView.siege_forecast(map.board_state(), "kingdom", "stonegate", map.orders.orders()).get("storm_odds", {})
	assert_true(bool(odds.get("ok", false)), "the fort's own siege forecast has storm odds")
	assert_true(t.text.contains(Forecast.odds_tight(odds)), "and they are on the toggle, the forecast's own: %s" % t.text)
	# one press: the storm order, the same one the army card's tick sets
	t.button_pressed = true
	assert_true(map.orders.storm_index("stonegate") >= 0, "a press orders the storm of the fort")
	assert_eq(map.orders.orders().filter(func(o): return o is SiegeOrder).size(), 1, "one order for the fort, not one an army")
	ov.refresh()
	t = ov.storm_toggle("stonegate")
	assert_true(t.button_pressed and t.text.begins_with(Overlay.STORM_ON + "\n"), "the toggle is lit and says so: %s" % t.text)
	assert_eq(map.table().tray_slot().tokens().size(), 1, "the tray has its token")
	# an army ordered away keeps its march and is left out
	assert_eq(map.queue_move("kingdom-41", "westwatch"), "", "the second army is ordered away")
	ov.refresh()
	t = ov.storm_toggle("stonegate")
	assert_true(t.button_pressed, "the storm stands")
	assert_true(t.text.contains("1 army"), "and the toggle counts who is left to storm: %s" % t.text)
	# pressing again clears it
	t.button_pressed = false
	assert_eq(map.orders.storm_index("stonegate"), -1, "a second press cancels the storm")
	ov.refresh()
	assert_false(ov.storm_toggle("stonegate").button_pressed, "and the toggle is off again")
	map.free()


func test_no_toggle_where_there_is_nothing_to_storm() -> void:
	var st := GameState.with_sieges(4, {}, {"rulers": true})
	var b := _board(st)
	assert_eq(b.overlay.storm_places(), [], "nobody at anyone's walls: no toggle")
	assert_true(b.overlay.storm_toggle(st.find_faction("kingdom").capital) == null, "never over your own fort")
	b.map.free()
	var seen := _siege()
	var rival := load(MAP_SCENE).instantiate() as MapScreen
	rival.set_state(seen, "beasts")
	var rb := Board3D.new()
	rival.set_board(rb)
	rb.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	rb.size = Vector2(1200, 836)
	rb.build_now()
	rb.overlay.refresh()
	assert_eq(rb.overlay.storm_places(), [], "the garrison's own seat has no storm toggle over its fort")
	rival.free()


func test_a_refusal_shows_in_the_toggles_place() -> void:
	var st := _siege()
	var b := _board(st)
	var ov: Control = b.overlay
	var map: MapScreen = b.map
	var t: Button = ov.storm_toggle("stonegate")
	var check: Dictionary = map.orders.storm_check("stonegate")
	assert_eq(t.disabled, not check.is_empty(), "the toggle is live exactly when the rules allow a storm")
	# with every army ordered away nobody is left to storm: the rules refuse, and the spot says so
	for a in st.armies.filter(func(x): return x.owner == "kingdom" and x.location == "stonegate"):
		map.queue_move(a.id, "westwatch")
	ov.refresh()
	t = ov.storm_toggle("stonegate")
	check = map.orders.storm_check("stonegate")
	if t != null and not check.is_empty():
		assert_true(t.disabled and t.text.begins_with(Overlay.STORM_NO), "refused: it says no storm this turn: %s" % t.text)
		assert_true(t.tooltip_text.replace("\n", " ").contains(String(check.reason).left(30)), "with the rules' reason on hover")
	map.free()


func test_the_toggle_grows_with_the_zoom() -> void:
	assert_eq(Overlay.storm_font_px(0.0), UiPalette.TYPE_FLOOR, "at the whole map it is as small as text may be")
	assert_true(Overlay.storm_font_px(1.0) > Overlay.storm_font_px(0.4) and Overlay.storm_font_px(0.4) > Overlay.storm_font_px(0.0), "and bigger the closer the camera")
	assert_eq(Overlay.storm_font_px(5.0), Overlay.storm_font_px(1.0), "never beyond its largest")
