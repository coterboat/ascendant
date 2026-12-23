extends "res://tests/test_case.gd"
## Playtest note 2 (12-22, the owner): "I like that I can select armies by clicking on them, above a fort or wherever they are on an
## area. I just want that to be a little bit more obvious, like what those armies are and even who's in them." The tag over each army's
## plate on the 3D board (who leads it, its main unit types with their numbers), the plate lighting under the pointer, and its hover
## held to the length any hover may be. Expected words are worked out from the armies themselves.

const MAP_SCENE := "res://ui/map_screen.tscn"
const Overlay := preload("res://world3d/board_overlay.gd")


## A fort of the Clans at Stonegate with two of the Crown's armies and the garrison on it.
func _fort() -> GameState:
	var st := GameState.with_sieges(4, {}, {"rulers": true})
	st.current_turn = 3
	var fort := st.find_province("stonegate")
	fort.owner = "beasts"
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = SiegeRules.walls_max(2) - 3
	fort.siege_since = 2
	var first: Army = st.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	first.location = "stonegate"
	var second := Army.new()
	second.id = "kingdom-41"
	second.owner = "kingdom"
	second.location = "stonegate"
	for u in first.units + first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	st.armies.append(second)
	(st.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0] as Army).location = "stonegate"
	return st


func _board(st: GameState, viewer: String = "kingdom") -> Board3D:
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(st, viewer)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.overlay.refresh()
	return b


## What a tag should say of `a`, counted here: its commander, then its two most numerous unit types and how many more fighters.
func _expected(a: Army) -> String:
	var counts := {}
	for u in a.units:
		counts[String(u.type.name)] = int(counts.get(String(u.type.name), 0)) + 1
	var names: Array = counts.keys()
	names.sort_custom(func(x, y): return int(counts[x]) > int(counts[y]) or (int(counts[x]) == int(counts[y]) and String(x) < String(y)))
	var parts := []
	for n in names.slice(0, Overlay.TAG_TYPES):
		parts.append(TooltipText.unit_count(int(counts[n]), String(n)))
	var rest := 0
	for n in names.slice(Overlay.TAG_TYPES):
		rest += int(counts[n])
	var units := ", ".join(parts) + (" +%d" % rest if rest > 0 else "")
	return "%s · %s" % [a.commander.type.name, units] if a.commander != null else units


func test_a_tag_says_who_leads_an_army_and_who_is_in_it() -> void:
	var st := _fort()
	var b := _board(st)
	var ov: Control = b.overlay
	for a in st.armies.filter(func(x): return x.location == "stonegate"):
		var tag: Control = ov.army_tag(a.id)
		assert_true(tag != null, "%s has a tag" % a.id)
		assert_eq(ov.plate_detail(st, a), _expected(a), "%s: its leader and its main units, counted from the army" % a.id)
		var words := (tag.find_child("Words", true, false) as Label).text
		assert_eq(words, "%s · %s" % [ov.plate_text(st, a), _expected(a)], "the tag starts with its plate's own count, so the two are matched: %s" % words)
		assert_eq(tag.mouse_filter, Control.MOUSE_FILTER_IGNORE, "a tag never takes the click: the plate under it is the thing to click")
	var ruler: Army = st.armies.filter(func(x): return x.owner == "kingdom" and x.ruler != null)[0]
	assert_true(ov.plate_detail(st, ruler).contains("ruler of the %s" % st.find_faction("kingdom").faction_name), "a ruler's tag says whose ruler it is: %s" % ov.plate_detail(st, ruler))
	b.map.free()


func test_tags_show_with_the_figures_and_stack_without_covering_each_other() -> void:
	var st := _fort()
	var b := _board(st)
	var ov: Control = b.overlay
	var here: Array = st.armies.filter(func(x): return x.location == "stonegate").map(func(x): return x.id)
	var x := 400.0
	for id in here:
		var plate: Control = ov._army_plates[id]
		plate.reset_size()
		plate.position = Vector2(x, 300.0)
		plate.visible = true
		x += plate.size.x + 2.0
	b.stands.on = true
	ov._place_army_tags([], [])
	for id in here:
		assert_false(ov.army_tag(id).visible, "zoomed far out (the armies are stands): no tags, the plates alone")
	b.stands.on = false
	var placed := []
	ov._place_army_tags([], placed)
	var rects := []
	for id in here:
		var tag: Control = ov.army_tag(id)
		assert_true(tag.visible, "zoomed in (the figures show): %s's tag shows" % id)
		rects.append(Rect2(tag.position, tag.size))
	for i in rects.size():
		assert_true((rects[i] as Rect2).end.y <= 300.0 + 0.5, "tag %d is above the row of plates" % i)
		for k in range(i + 1, rects.size()):
			assert_false((rects[i] as Rect2).intersects(rects[k]), "tags %d and %d do not cover each other, whoever's armies they are" % [i, k])
			assert_true((rects[i] as Rect2).position.y < (rects[k] as Rect2).position.y, "top to bottom in the plates' left-to-right order")
	assert_true(placed.size() >= here.size(), "they are counted as placed text (the order tokens keep clear)")
	b.map.free()


func test_a_plate_lights_under_the_pointer_and_its_hover_is_short() -> void:
	var st := _fort()
	var b := _board(st)
	var ov: Control = b.overlay
	var plate: PanelContainer = ov._army_plates["kingdom-41"]
	var rest: Color = (plate.get_theme_stylebox("panel") as StyleBoxFlat).border_color
	plate.mouse_entered.emit()
	assert_eq((plate.get_theme_stylebox("panel") as StyleBoxFlat).border_color, UiPalette.SELECTION, "under the pointer its border is the selection's")
	plate.mouse_exited.emit()
	assert_eq((plate.get_theme_stylebox("panel") as StyleBoxFlat).border_color, rest, "and goes back when the pointer leaves")
	assert_eq(plate.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "the cursor is the hand")
	for id in ov._army_plates:
		var tip := String((ov._army_plates[id] as Control).tooltip_text)
		assert_true(tip.split("\n").size() <= TooltipText.MAX_LINES + 1, "%s: the hover is no taller than a hover may be (%d lines)" % [id, tip.split("\n").size()])
	var mine := String(plate.tooltip_text)
	assert_true(mine.begins_with("Fighters: "), "it leads with the fighters and rough strength")
	assert_true(mine.contains("Crossbowmen") and mine.contains("Knights"), "then the roster, every unit type: %s" % mine.left(200))
	b.map.free()


func test_a_glimpsed_rival_has_no_tag() -> void:
	var truth := GameState.with_sieges(9001, {}, {"rulers": true})
	truth.setup_fog([])
	var view := FogRules.view_state(truth, "kingdom")
	var b := _board(view)
	var ov: Control = b.overlay
	for a in view.armies:
		if FogView.is_stand_in(a) and String(a.seen.get("level", "")) != FogRules.CLEAR:
			assert_eq(ov.plate_detail(view, a), "", "%s is a glimpse or a memory: its plate says \"≈N\" and nothing lists its units" % a.id)
			assert_true(ov.army_tag(a.id) == null, "and it has no tag")
	b.map.free()


func test_one_of_a_unit_is_singular() -> void:
	assert_eq(TooltipText.unit_count(1, "Fangthrowers"), "1 Fangthrower")
	assert_eq(TooltipText.unit_count(1, "Crossbowmen"), "1 Crossbowman")
	assert_eq(TooltipText.unit_count(2, "Crossbowmen"), "2 Crossbowmen")
	assert_eq(TooltipText.unit_count(1, "War Bear"), "1 War Bear", "a name that is not a plural is left alone")
	assert_eq(TooltipText.unit_count(3, "Knights"), "3 Knights")
