extends "res://tests/test_case.gd"
## Fresh players, round 1 (docs/cloud-run-1223-players.md): what three people-style games found on the play branch, each held here.

const Fx := preload("res://tests/siege_fixtures.gd")
const CROWN := "kingdom"
const CLANS := "beasts"


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _summary_texts(facts: Array) -> Array:
	var items := facts.map(func(f): return {"facts": f})
	return ChronicleModel.summary(items, {"events": []}, GameState.new(5), CROWN).chips.map(func(c): return String(c.text))


## "3 armies lost" by a player who had two: the ruler's army was counted by the battle and again by the ruler's death.
func test_a_ruler_who_falls_in_a_lost_battle_is_not_a_second_army() -> void:
	var chips := _summary_texts([{"battle": "lost", "army_lost": 2}, {"ruler_army": 1}])
	assert_true(chips.has("2 armies lost"), "%s" % [chips])
	assert_true(_summary_texts([{"ruler_army": 1}]).has("1 army lost"), "a ruler dead with no lost battle is still an army lost")


## "Clans +1 province" while the map showed two new ones: the one that swore fealty was not counted.
func test_a_rivals_sworn_province_counts() -> void:
	var ctx := {"state": GameState.new(5), "viewer": CROWN}
	var e := {"type": "vassal_joined", "factions": [CLANS], "provinces": ["ebonpeak"], "numbers": {}}
	assert_eq(ChronicleModel.facts_of(e, "rival", {}, ctx), {"seen_capture": CLANS})
	assert_eq(ChronicleModel.facts_of(e, "you", {}, ctx), {"province": 1})


## The card said "likely win" (both armies) and the garrison's mark said "✕" (the selected army alone).
func test_the_quick_odds_count_the_armies_already_ordered_there() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["kingdom-8", CROWN, "crownkeep", Fx.units("spearmen", 30)]))
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 10)]))
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CROWN)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	var ov = b.overlay
	map.select_army("kingdom-1")
	b.build_now()
	while ov._work_one_odds():
		pass
	var alone := (ov._army_plates["beasts-9"] as Control).find_child("OddsMark", true, false) as Label
	assert_true(alone != null and alone.text == "✕", "fixture: the small army alone loses")
	assert_eq(ov.odds_party("kingdom-1", "westwatch"), ["kingdom-1"])
	map.queue_move("kingdom-8", "westwatch")
	map.select_army("kingdom-1")
	b.build_now()
	assert_eq(ov.odds_party("kingdom-1", "westwatch"), ["kingdom-1", "kingdom-8"], "the big army is ordered there")
	while ov._work_one_odds():
		pass
	var plate: Control = ov._army_plates["beasts-9"]
	var both := plate.find_child("OddsMark", true, false) as Label
	var want := String(map.orders.move_odds("kingdom-1", "westwatch").odds.label)
	assert_eq(want, "likely win", "fixture: together they win")
	assert_true(both != null and both.text == "✓", "the mark says what the march's card says")
	assert_true(plate.tooltip_text.replace("\n", " ").contains("already ordered there"), plate.tooltip_text.left(160))
	map.free()


## Picking the faction the other seat has: they trade, and there is no error to clear by hand.
func test_picking_a_taken_faction_trades_with_the_other_seat() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	screen.set_seat_kind(2, "human")
	var clans := screen.faction_ids().find(CLANS)
	screen.seat_pickers[0].select(clans)
	screen.seat_pickers[0].item_selected.emit(clans)
	assert_eq(screen.error_text(), "")
	assert_eq(screen.faction_ids()[screen.seat_pickers[1].selected], CROWN, "Player 2 took what Player 1 had")
	screen.free()


## "Warchief cost 35 gold": one is "costs", several are "cost", and the turn report still reads the sentence.
func test_the_gold_refusal_speaks_of_one_or_several() -> void:
	var s := GameState.new(5)
	s.find_faction(CROWN).gold = 3
	assert_eq(String(TurnResolver.check_recruit(s, CROWN, RecruitOrder.new("knights"), 3).get("reason", "")), "Knights cost 20 gold, but you only have 3 gold left.")
	assert_eq(TurnReportText._plural_word("Knight Captain"), false)
	s = GameState.create(5, [CROWN, CLANS], {"rulers": true, "officers": true})
	var one := String(TurnResolver.check_recruit(s, CROWN, RecruitOrder.new("banneret"), 3).get("reason", ""))
	assert_eq(one, "Banneret costs 20 gold, but you only have 3 gold left.")


## The Codex's list had no box in a look: brown ink on grey.
func test_every_look_gives_the_codex_list_a_face_its_ink_reads_on() -> void:
	for fid in [CROWN, CLANS, "candlewake"]:
		var t := FactionSkin.build_theme(ThemeDB.get_project_theme(), fid)
		var face := (t.get_stylebox("panel", "ItemList") as StyleBoxFlat).bg_color
		var ink := t.get_color("font_color", "ItemList")
		var a := maxf(face.get_luminance(), ink.get_luminance()) + 0.05
		var b := minf(face.get_luminance(), ink.get_luminance()) + 0.05
		assert_true(a / b >= 4.5, "%s: %.1f to 1" % [fid, a / b])
	# and the look leaves its words alone: it re-inked them for the parchment behind the list, brown on grey
	var skin := FactionSkin.new()
	skin.faction = CROWN
	var list := ItemList.new()
	assert_eq(skin.own_face(list), "other", "the list is a face of its own, light text on dark")
	list.free()
	skin.free()


## "no fighter falls", 24 of 24, and one fell: the average rounded to none, the worst test battle did not.
func test_no_fighter_falls_only_when_none_did() -> void:
	var odds := {"label": "likely win", "wins": 24, "samples": 24}
	AutoBattleResolver.add_cost(odds, [{"hp0": 10, "hp1": 9, "fighters": 4, "fell": 0}, {"hp0": 10, "hp1": 9, "fighters": 4, "fell": 0},
		{"hp0": 10, "hp1": 6, "fighters": 4, "fell": 1}])
	assert_eq(int(odds.cost.fell), 0, "fixture: none on average")
	assert_eq(Forecast.cost_short(odds), "0 to 1 falls")
	assert_true(Forecast.cost_words(odds).contains("at worst 1"), Forecast.cost_words(odds))


## "1 Wickwardens rise from the dead there (1 when it beat only a Free Hold)".
func test_harvest_at_one_reads_as_one() -> void:
	var one := RulerRules.ability_text("half_death", 1)
	if one.is_empty():
		return
	assert_false(one.contains("1 Wickwardens") or one.contains("(1 when"), one)


## A merge never leaves the next click a march (newcomer round 10), so its line says to press March, and the empty forecast slot says so too.
func test_after_a_merge_the_card_says_how_to_march() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["kingdom-8", CROWN, "crownkeep", Fx.units("spearmen", 2)]))
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CROWN)
	map.select_army("kingdom-1")
	assert_eq(map.queue_muster(MusterOrder.merge("kingdom-8", "kingdom-1")), "")
	assert_false(map.move_armed(), "not armed")
	assert_true(map.status_text.contains("press March"), map.status_text)
	assert_true(map.cards.forecast_hint.text.begins_with("Press March"), map.cards.forecast_hint.text)
	map.free()


## Neutral garrisons are everyone's knowledge: they are never "what you didn't see".
func test_a_neutral_garrison_is_never_what_you_did_not_see() -> void:
	var e := {"type": "battle", "provinces": ["rivermarch"], "factions": [CROWN, IndependentData.FACTION_ID], "armies": [],
		"numbers": {"report": {"sides": [{"faction": IndependentData.FACTION_ID, "roster": {"units": [{"id": "spearmen", "count": 5, "name": "Spearmen"}]}}]}}}
	assert_eq(FogView.missed_text(e, CROWN, GameState.new(5)), "")


## "siege" in the Codex's search brings the Siege page first, not wherever the book has it.
func test_the_codex_search_puts_the_page_of_that_name_first() -> void:
	var codex := load("res://ui/codex_panel.tscn").instantiate() as CodexPanel
	_root().add_child(codex)
	assert_true(codex.filter("siege") > 5)
	var first := String(RulesCodex.entry(codex.listed_keys()[0]).get("title", ""))
	assert_eq(first, "Siege")
	assert_eq(codex.filter(""), codex.entry_keys().size(), "no search, the whole book in its order")
	codex.free()


## The top bar told the turn before the replay did: while `told` is set it keeps the numbers of the turn before.
func test_the_realm_plaque_keeps_the_old_numbers_while_the_turn_plays_out() -> void:
	var before := GameState.new(5)
	var after := GameState.new(5)
	after.find_faction(CROWN).gold = before.find_faction(CROWN).gold + 100
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(after, CROWN)
	assert_true(map.gold_label.text.begins_with("Gold %d " % after.find_faction(CROWN).gold))
	map.set_told(before)
	map._update_gold_label()
	assert_true(map.gold_label.text.begins_with("Gold %d " % before.find_faction(CROWN).gold), map.gold_label.text)
	map.set_told(null)
	assert_true(map.gold_label.text.begins_with("Gold %d " % after.find_faction(CROWN).gold), "and tells the new ones after")
	map.free()


## Pressing Recruit on an army at a keep just taken (it recruits only next turn) drew the province's card twice, one under the other.
func test_a_card_is_drawn_once_however_it_is_opened() -> void:
	var s := GameState.create(4, [CLANS, CROWN], {"sieges": true, "rulers": true})
	s.current_turn = 4
	var fort := s.find_province("stonegate")
	fort.owner = CROWN
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = SiegeRules.walls_max(2)
	fort.owned_since = s.current_turn
	s.find_army("kingdom-1").location = "stonegate"
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CROWN)
	map.select_army("kingdom-1")
	map.select_province("stonegate", false)
	map.cards.open_section("recruit", true)
	assert_eq(map.cards.holder.get_child_count(), 1, "one card")
	assert_eq(map.cards.pinned.find_children("RecruitButton*", "Button", true, false).size(), 1, "one row of buttons")
	map.free()


## The Clans' ruler recruits two where it stands; at a keep it had just taken the button was greyed.
func test_a_ruler_who_musters_in_the_field_does_so_at_a_keep_just_taken() -> void:
	var s := GameState.create(4, [CLANS, CROWN], {"sieges": true, "rulers": true})
	var info := {"ok": false}
	for f in s.factions:
		if RulerRules.field_recruit_limit(s, f.id) > 0:
			info = {"ok": true, "faction": f.id}
	if not info.ok:
		return  # this build's rulers have no Warband Muster
	var army := RulerRules.ruler_army(s, info.faction)
	s.current_turn = 4
	var fort := s.find_province("stonegate")
	fort.owner = info.faction
	fort.fort_level = 2
	fort.has_fort = true
	fort.walls = SiegeRules.walls_max(2)
	fort.owned_since = s.current_turn
	army.location = "stonegate"
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, info.faction)
	map.select_province("stonegate")
	var button := map.cards.find_child("RecruitButton", true, false) as Button
	assert_true(button != null and not button.disabled, "Recruit opens the ruler's own list")
	map.free()


## The Recruit button's hover was 28 lines, as tall as the window.
func test_no_plain_hover_is_taller_than_the_most_lines() -> void:
	var tip := TooltipText.plain("Recruit", "Buy units here. " + RulesCodex.text("recruit"))
	assert_true(tip.split("\n").size() <= TooltipText.MAX_LINES + 2, "%d lines" % tip.split("\n").size())
	assert_true(tip.contains(TooltipText.CUT_LINE), "and it says where the rest is")


## A plate pushed off its army's ground says whose it is by a line; one over its army needs none.
func test_a_plate_far_from_its_army_is_tied_to_it() -> void:
	var overlay := load("res://world3d/board_overlay.gd")
	assert_false(overlay.tether_needed(Rect2(100, 100, 60, 20), Vector2(130, 140)), "right above its army")
	assert_true(overlay.tether_needed(Rect2(100, 100, 60, 20), Vector2(130, 190)), "slid away")
	assert_false(overlay.tether_needed(Rect2(), Vector2(130, 190)), "nothing shown, nothing tied")


## Two ticked fighters dragged by one of them: both go. The press that starts the drag unticked the one under it.
func test_a_drag_from_a_ticked_fighter_keeps_every_tick() -> void:
	var chip := UnitStrip.Chip.new()
	var toggles := [0]
	chip.pick_toggle = func(c: UnitStrip.Chip):
		toggles[0] += 1
		c.picked = not c.picked
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	chip._gui_input(press)
	chip._gui_input(release)
	assert_true(chip.picked, "a click ticks it")
	chip._gui_input(press)
	assert_true(chip.picked, "held down, about to be dragged: still ticked")
	chip.notification(Node.NOTIFICATION_DRAG_BEGIN)
	chip._gui_input(release)
	assert_true(chip.picked, "dragged: ticked")
	chip._gui_input(press)
	chip._gui_input(release)
	assert_false(chip.picked, "a second click unticks it")
	chip.free()


## Eight Spearmen piled onto a commander of six, and nothing said so.
func test_recruits_that_overload_their_leader_are_said() -> void:
	var s := GameState.create(5, [CROWN, CLANS], {"rulers": true, "sieges": true, "officers": true})
	s.find_faction(CROWN).gold = 200
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CROWN)
	map.queue_recruits("spearmen", "crownkeep", 1)
	assert_false(map.status_text.contains("morale"), map.status_text)
	map.queue_recruits("spearmen", "crownkeep", 7)
	assert_true(map.status_text.contains("will lead") and map.status_text.contains("morale"), map.status_text)
	map.free()


## "≈25 fighters of the Aurel Crown" four times over, for one sight of 25.
func test_one_sight_of_a_rivals_armies_is_one_row() -> void:
	var s := GameState.create(5, [CROWN, CLANS], {"fog": true, "sieges": true})
	for i in 3:
		s.armies.append(Fx.army(s, ["beasts-%d" % (20 + i), CLANS, "westwatch", Fx.units("tuskers", 4)]))
	var view := FogRules.view_state(s, CROWN)
	var shown := view.armies.filter(func(a): return a.location == "westwatch" and a.owner == CLANS and FogView.is_stand_in(a))
	if shown.size() < 2:
		return  # they are in clear sight or folded already
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(view, CROWN)
	map.selected_army_id = ""
	map.select_province("westwatch", false)
	var box := map.cards.holder.find_child("ArmiesHere", true, false)
	assert_true(box != null)
	var said := box.find_children("*", "Button", true, false).filter(func(b): return String(b.text).contains("fighters of the")).size()
	assert_true(said < shown.size(), "%d rows for %d armies in one sight" % [said, shown.size()])
	map.free()


## "likely win 23/24" on turn 1, and everything was gone: a likely win that can be lost says how often and what is staked.
func test_a_likely_win_says_how_often_it_is_lost() -> void:
	assert_eq(Forecast.loss_chance({"label": "likely win", "wins": 23, "samples": 24}), "1 in 24")
	assert_eq(Forecast.loss_chance({"label": "likely win", "wins": 19, "samples": 24}), "1 in 5")
	assert_eq(Forecast.loss_chance({"label": "likely win", "wins": 24, "samples": 24}), "", "never lost: nothing to say")
	assert_eq(Forecast.loss_chance({}), "")
	var found := 0
	for n in range(1, 9):
		var s := GameState.new(5)
		s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", n)]))
		var c := OrdersController.new(s, CROWN)
		var odds: Dictionary = c.march_odds("kingdom-1", "westwatch").odds
		if String(odds.get("label", "")) != "likely win" or Forecast.loss_chance(odds).is_empty():
			continue
		found += 1
		var g := MoveGlance.build(c, "kingdom-1", "westwatch")
		assert_true(g.lines.any(func(l): return String(l).begins_with("lose (%s): " % Forecast.loss_chance(odds))), "%s" % [g.lines])
		assert_eq(c.queue_move("kingdom-1", "westwatch"), "")
		assert_true(OrderGlance.line(c, 0).contains("%s loses it all" % Forecast.loss_chance(odds)), OrderGlance.line(c, 0))
	assert_true(found > 0, "fixture: some garrison gives a likely win that can be lost")


## "Storm now" and "Bring the other army" never share a spot: the usual click for one ordered the other.
func test_bring_the_others_never_stands_where_storm_now_does() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["kingdom-8", CROWN, "crownkeep", Fx.units("spearmen", 3)]))
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CROWN)
	map.select_army("kingdom-1")
	assert_eq(map.queue_move("kingdom-1", "westwatch"), "")
	var bring := map.cards.find_child("BringButton", true, false) as Button
	assert_true(bring != null, "fixture: another army stands beside it")
	if bring != null:
		assert_true(bring.get_index() > 0, "the first spot of the slot is kept for Storm now")
		var cancel := map.cards.find_child("CancelButton", true, false) as Button
		assert_true(cancel != null and cancel.get_index() < bring.get_index(), "and Cancel order never comes to stand where it was (players, round 2)")
	map.free()


## A lit factor's words, unwrapped, pushed the battle's Why panel off the right edge of the screen.
func test_a_lit_factor_never_widens_the_why_panel() -> void:
	var panel := BattleWhyPanel.new()
	_root().add_child(panel)
	var before := panel.get_combined_minimum_size().x
	panel._fill_chips([{"text": "Iron Discipline: it decided a morale check this round", "lit": true, "title": "Iron Discipline", "tip": "", "codex": "morale"}])
	assert_eq(panel.get_combined_minimum_size().x, before)
	panel.free()
