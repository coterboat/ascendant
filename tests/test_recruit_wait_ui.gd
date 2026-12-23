extends "res://tests/test_case.gd"
## Playtest note 9 (12-22, the owner): "It's also not immediately obvious that you can't start recruiting upon capturing a fort." A fort
## just taken says when it takes recruits: on its plate on the map and in the Recruit button's place on its card. The turn is read from
## the rules (SiegeRules.recruit_wait, the harvest lane's), never written here.

const MAP_SCENE := "res://ui/map_screen.tscn"


## The Crown holding Stonegate's keep since this turn (taken when the turn before resolved), on turn 5.
func _taken() -> GameState:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	s.current_turn = 4
	var fort := s.find_province("stonegate")
	fort.owner = "kingdom"
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = SiegeRules.walls_max(2)
	fort.owned_since = s.current_turn
	var errors := []
	assert_true(s.deep_copy(errors) != null, "the staged capture is a valid state: %s" % [errors])
	return s


func _open(s: GameState, viewer: String = "kingdom") -> MapScreen:
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, viewer)
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	return map


func _close(map: MapScreen) -> void:
	map.get_parent().remove_child(map)
	map.free()


func test_the_card_says_when_the_fort_takes_recruits_in_the_recruit_buttons_place() -> void:
	var s := _taken()
	var wait := SiegeRules.recruit_wait(s, "kingdom", "stonegate")
	assert_true(int(wait.turns) > 0, "the rules make a fort just taken wait (%s)" % [wait])
	var map := _open(s)
	map.select_province("stonegate")
	var button := map.details.find_child("RecruitButton", true, false) as Button
	if button == null:
		button = map.cards.find_child("RecruitButton", true, false) as Button
	assert_true(button != null, "the Recruit button is still there, so its absence is not the message")
	if button != null:
		assert_true(button.disabled, "greyed: no click that could only be refused")
		assert_eq(button.text, "Recruits from turn %d" % int(wait.from), "it says the turn, the rules' own")
		assert_true(button.tooltip_text.replace("\n", " ").contains(String(wait.text).left(40)), "with the rules' sentence on hover: %s" % button.tooltip_text.left(100))
	# the capital, held from the start, is not waiting
	map.select_province(s.find_faction("kingdom").capital)
	var home := map.cards.find_child("RecruitButton", true, false) as Button
	assert_true(home != null and not home.disabled and home.text == "Recruit", "a fort that takes recruits keeps its Recruit button")
	_close(map)


func test_the_wait_is_over_when_the_rules_say_so() -> void:
	var s := _taken()
	var from := int(SiegeRules.recruit_wait(s, "kingdom", "stonegate").from)
	s.current_turn = from - 1  # the turn players call `from`
	assert_eq(int(SiegeRules.recruit_wait(s, "kingdom", "stonegate").turns), 0, "on the turn the rules name, the wait is over")
	var map := _open(s)
	map.select_province("stonegate")
	var button := map.cards.find_child("RecruitButton", true, false) as Button
	assert_true(button == null or not button.text.begins_with("Recruits from"), "and the card no longer says to wait")
	_close(map)


func test_the_plate_on_the_map_wears_the_same_words_and_only_for_its_owner() -> void:
	var s := _taken()
	var wait := SiegeRules.recruit_wait(s, "kingdom", "stonegate")
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.overlay.refresh()
	assert_eq(b.overlay.wait_badge_text("stonegate"), ProvinceCard.recruit_wait_words(wait), "the fort's plate says it, always on")
	assert_eq(b.overlay.wait_badge_text(s.find_faction("kingdom").capital), "", "no mark on a fort that takes recruits")
	map.free()
	var rival := load(MAP_SCENE).instantiate() as MapScreen
	rival.set_state(s, "beasts")
	var rb := Board3D.new()
	rival.set_board(rb)
	rb.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	rb.size = Vector2(1200, 836)
	rb.build_now()
	rb.overlay.refresh()
	assert_eq(rb.overlay.wait_badge_text("stonegate"), "", "the other seat is not told when a rival's fort will recruit")
	rival.free()


## The other end of the wait: on the first turn the fort takes recruits, the Chronicle's "needs you" says so, once. The rules write no
## event for it, so it is read from the state (ChronicleModel.fort_ready_needs).
func test_the_turn_a_captured_fort_is_ready_says_so_once() -> void:
	var s := _taken()
	var fort := s.find_province("stonegate")
	assert_true(int(SiegeRules.recruit_wait(s, "kingdom", "stonegate").turns) > 0, "it waits on the turn it is taken")
	assert_eq(ChronicleModel.fort_ready_needs(s, "kingdom"), [], "so nothing is said yet")
	var turns := 0
	while int(SiegeRules.recruit_wait(s, "kingdom", "stonegate").turns) > 0 and turns < 10:
		s.current_turn += 1
		turns += 1
	var ready := ChronicleModel.fort_ready_needs(s, "kingdom")
	assert_eq(ready.size(), 1, "the first turn it takes recruits (turn %d)" % s.current_turn)
	assert_eq(String(ready[0].province), "stonegate")
	assert_true(String(ready[0].text).begins_with("Stonegate takes recruits from this turn: you took it on turn %d." % fort.owned_since), ready[0].text)
	assert_eq(ChronicleModel.fort_ready_needs(s, "beasts"), [], "only its owner is told")
	var needs := ChronicleModel.needs(s, "kingdom", s.current_turn - 1)
	assert_eq(needs.filter(func(n): return String(n.kind) == "fort_ready").size(), 1, "it is one of the turn's needs")
	var items := ChronicleModel.need_items(needs.filter(func(n): return String(n.kind) == "fort_ready"), s, s.current_turn - 1)
	assert_eq(String(items[0].headline), "Stonegate can recruit now")
	assert_eq(String(items[0].codex), "empty_fort", "with the rule one click away")
	var unit := String(s.find_faction("kingdom").unit_types[0].id)
	assert_eq(ChronicleModel.fort_ready_needs(s, "kingdom", [RecruitOrder.new(unit, "stonegate")]), [], "a recruit ordered there answers it")
	s.current_turn += 1
	assert_eq(ChronicleModel.fort_ready_needs(s, "kingdom"), [], "and the turn after it is not said again")
	# a game without sieges, or a fort held from the start, says nothing
	var plain := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	plain.current_turn = 2
	assert_eq(ChronicleModel.fort_ready_needs(plain, "kingdom"), [], "the capital, held from the start, is never 'ready'")
