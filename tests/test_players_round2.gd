extends "res://tests/test_case.gd"
## Fresh players, round 2 (docs/cloud-run-1223-players.md): a game of three on a medium generated land with varied neutrals.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


## The build screen said 14 gold a turn and the game paid 12: a Toll Company stood next door.
func test_the_build_screens_income_is_the_games() -> void:
	var tolled := 0
	for seed_no in range(1, 9):
		var config := {"players": [CROWN, CLANS, WAKE], "seed": seed_no, "map": MapGen.id_for(3, seed_no, "m"), "independents": true,
			"neutrals": NeutralData.VARIED, "rulers": true, "sieges": true}
		var game := GameScreen.starting_state(config)
		if game == null:
			continue
		var screen := load("res://ui/build_screen.tscn").instantiate() as BuildScreen
		screen.game_config = config
		var model := screen._seated_model()
		for fid in [CROWN, CLANS, WAKE]:
			var cap := game.find_faction(fid).capital
			var toll := func(st: GameState) -> Array: return Breakdown.province_income(st, cap).lines.filter(func(l): return String(l.label) == "Toll").map(func(l): return int(l.value))
			assert_eq(toll.call(model), toll.call(game), "seed %d, %s: the toll the game takes is on the build screen" % [seed_no, fid])
			tolled += 1 if NeutralRules.tolls_on(game, game.find_province(cap)).size() > 0 else 0
		screen.free()
	assert_true(tolled > 0, "fixture: some capital pays a toll")


## "Repeat last turn: 1 fang_sworn and 2 Tuskers".
func test_every_hired_commander_has_a_name_in_the_repeat_button() -> void:
	var s := GameState.create(5, [CLANS, CROWN], {"rulers": true, "sieges": true, "officers": true})
	for kind in OfficerRules.kinds(s.find_faction(CLANS)):
		assert_false(String(kind.name).contains("_"), "%s" % kind.name)
		assert_true(String(kind.name) != String(kind.id), "a name, not an id")


## A node whose preview is its own sentence says it once.
func test_a_research_hover_says_a_thing_once() -> void:
	assert_eq(PathView.with_preview("You take gold once.", "you take gold once"), "You take gold once.")
	assert_eq(PathView.with_preview("Tuskers +3 hit points.", "Tuskers 14 to 17"), "Tuskers +3 hit points. If researched: Tuskers 14 to 17.")


## The news's gold numbers left the board only when the column was drawn afresh: pressing the Plan's tab left both sets there.
func test_the_news_numbers_hide_with_the_news() -> void:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	_root().add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "normal"}})
	var hud := game.chronicle_hud
	hud.open()
	assert_true(hud.markers.visible, "on Read they show")
	hud.column.plan_tab.pressed.emit()
	assert_eq(hud.column.current_tab(), "plan")
	assert_false(hud.markers.visible, "on the Plan only the orders' numbers")
	hud.column.read_tab.pressed.emit()
	assert_true(hud.markers.visible, "and they come back")
	game.free()


## "March to" in the Armies panel, for an army that already has a march: the new one takes its place.
func test_the_armies_panels_march_replaces_the_old_one() -> void:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	_root().add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "normal"}})
	game.map.select_army("kingdom-1")
	var view := ArmyView.new(game.map)
	view._march("kingdom-1", "westwatch")
	assert_eq(game.map.orders.march_target("kingdom-1"), "westwatch")
	game.map.select_army("kingdom-1")
	view._march("kingdom-1", "highcrag")
	assert_eq(game.map.orders.march_target("kingdom-1"), "highcrag", "replaced")
	assert_eq(game.map.orders.orders().filter(func(o): return o is MoveOrder).size(), 1, "one march")
	game.map.select_army("kingdom-1")
	view._march("kingdom-1", "fangridge")
	assert_eq(game.map.orders.march_target("kingdom-1"), "highcrag", "a refused one leaves the march as it was")
	game.free()


## Why a commander costs more now, beside the prices.
func test_the_hire_heading_says_why_the_price_rose() -> void:
	var s := GameState.create(5, [CROWN, CLANS], {"rulers": true, "sieges": true, "officers": true})
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CROWN)
	map.select_province("crownkeep")
	map.cards.open_section("recruit", true)
	var said := String((map.cards.find_child("HireHeading", true, false) as Label).text)
	assert_eq(said.contains("gold more"), OfficerRules.surcharge(s, CROWN) > 0, said)
	map.free()


## A right-click marches, as in every strategy game, when an army is picked; and the hover over the land is then two short lines.
func test_a_right_click_orders_the_picked_armys_march() -> void:
	var s := GameState.new(5)
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CROWN)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	assert_eq(b.march_tip("westwatch"), "", "nothing picked: the usual hover")
	map.select_army("kingdom-1")
	var tip := b.march_tip("westwatch")
	assert_true(tip.contains("Click to march here") and tip.split("\n").size() <= 3, tip)
	assert_true(b.march_tip("fangridge").contains("can't reach"), b.march_tip("fangridge"))
	assert_eq(b.march_tip("crownkeep"), "", "its own province: the usual hover")
	var at := Vector2(-1, -1)
	for y in range(20, 830, 12):
		for x in range(20, 1190, 12):
			if at.x < 0 and b._province_under(Vector2(x, y)) == "westwatch":
				at = Vector2(x, y)
	assert_true(at.x > 0, "fixture: Westwatch is on the board")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = true
	e.position = at
	b._gui_input(e)
	assert_eq(map.orders.march_target("kingdom-1"), "westwatch")
	map.free()


## "Storming: likely win 24/24" on the board, their army next door relieved the fort, and all 16 fighters were lost.
func test_a_storm_says_what_their_relief_would_make_of_it() -> void:
	const F := preload("res://tests/siege_fixtures.gd")
	var s: GameState = F.state([
		["kingdom-1", CROWN, "stonegate", F.units("spearmen", 1)],
		["kingdom-3", CROWN, "westwatch", F.units("knights", 14)],
		["beasts-4", CLANS, "stonegate", F.units("war_bear", 5)],
	], {"stonegate": CROWN, "westwatch": CROWN, "blackwood": CLANS})
	s.current_turn = 5
	s.find_province("stonegate").siege_since = 4
	var fc := Forecast.siege(s, CLANS, "stonegate", [], true)
	assert_eq(String(fc.storm_odds.label), "likely win", "fixture: the storm alone is won")
	assert_eq(String(fc.relief_storm_odds.label), "likely loss", "fixture: with the knights it is lost")
	assert_eq(String(fc.relief_short), "likely loss if the Crown's army (~14) comes")
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CLANS)
	assert_eq(map.orders.set_storm("stonegate", true), "")
	assert_true(OrderGlance.line(map.orders, 0).ends_with("risky: 24/24 alone, likely loss if the Crown's army (~14) comes"), "the comforting half never leads: %s" % OrderGlance.line(map.orders, 0))
	map.select_army("beasts-4")
	var line := map.details.find_child("StormOddsLine", true, false) as Label
	assert_true(line != null and line.text.begins_with("Storm ordered · risky: 24/24 alone, likely loss if"), line.text if line != null else "no line")
	var danger := map.details.find_children("*", "Label", true, false).filter(func(l): return String(l.text).begins_with("Danger"))
	assert_true(danger.is_empty() or String(danger[0].text).contains("as you storm it. Your odds then: likely loss"), "one verdict for one battle: %s" % (danger[0].text if not danger.is_empty() else ""))
	assert_false(danger.is_empty(), "fixture: the card warns of them")
	map.free()
	# with nobody next door, or a relief that changes nothing, the line is the storm's alone
	s.armies = s.armies.filter(func(a): return a.id != "kingdom-3")
	assert_eq(String(Forecast.siege(s, CLANS, "stonegate", [], true).get("relief_short", "")), "")


## The first-contact card ran off the bottom of the screen: a short line a word, its numbers on the word's hover.
func test_the_first_contact_card_is_short_and_keeps_its_numbers() -> void:
	var s := GameState.create(5, [CROWN, WAKE], {"rulers": true})
	var card := RichTextLabel.new()
	card.bbcode_enabled = true
	card.text = FoePrimer.bbcode(s, CROWN, WAKE)
	for l in card.get_parsed_text().split("\n"):
		assert_true(l.length() <= 110, "a glance line: %s" % l)
	assert_true(card.get_parsed_text().split("\n").size() <= 7, card.get_parsed_text())
	card.free()
	assert_true(FoePrimer.detail(s, CROWN, WAKE, "wick").contains("gutters"), FoePrimer.detail(s, CROWN, WAKE, "wick"))


func test_names_in_the_armies_panel_and_the_win_in_the_guide() -> void:
	assert_eq(ArmyPanel.short_name("the Candlewake's 4th"), "the 4th")
	assert_eq(ArmyPanel.short_name("the Clans' 2nd"), "the 2nd")
	assert_eq(ArmyPanel.short_name("Half-Death"), "Half-Death")
	var three := GameState.create(3, [CROWN, CLANS, WAKE], {"land_win": true}, {}, [], "noonfork")
	var said := FirstGameGuide.goal_text(three, CROWN)
	assert_true(said.contains("last one standing") and said.contains("%d of the %d provinces" % [LandWin.need(three), three.provinces.size()]), said)


## A red "Danger ... likely win · won 6 of 6": it was a danger only at the top of what was glimpsed, and the short line left that out.
func test_a_dangers_glance_gives_the_verdict_that_makes_it_one() -> void:
	var win := {"ok": true, "label": "likely win", "wins": 6, "samples": 6}
	var worse := win.duplicate()
	worse["top"] = {"ok": true, "label": "likely loss", "wins": 0, "samples": 6}
	worse["top_count"] = 20
	assert_eq(Forecast.danger_short(worse), "likely loss if they have as many as 20")
	assert_eq(Forecast.danger_short(win), Forecast.odds_short(win))


## The storm's banner covered the names and armies round its fort, though there was room beside them.
func test_a_crowded_banner_takes_the_spot_that_covers_least() -> void:
	const Overlay := preload("res://world3d/board_overlay.gd")
	var want := Rect2(500, 500, 300, 50)
	assert_eq(Overlay.least_covered(want, []), want)
	var crowd := [Rect2(480, 490, 340, 70), Rect2(480, 440, 340, 40)]
	var spot: Rect2 = Overlay.least_covered(want, crowd)
	assert_true(crowd.all(func(o): return not o.intersects(spot)), "it moved clear: %s" % spot)
	assert_true(spot.get_center().distance_to(want.get_center()) < 200.0, "and stayed by its fort: %s" % spot)


## Closing the Chronicle slid End turn into the corner, under a click meant for the Chronicle's own list: a whole turn was lost.
func test_end_turn_never_moves_with_the_chronicle() -> void:
	for viewport: Vector2 in [Vector2(1600, 900), Vector2(1280, 720)]:
		var hud := TableHud.new()
		_root().add_child(hud)
		hud.viewport_override = viewport
		hud.chronicle_open = false
		hud.relayout()
		var shut := [hud.bottom_row.offset_left, hud.bottom_row.offset_right]
		hud.chronicle_open = true
		hud.relayout()
		assert_eq([hud.bottom_row.offset_left, hud.bottom_row.offset_right], shut, "the seal's row is the same at %s" % viewport)
		var bands := TableLayout.bands(viewport, true)
		assert_false(TableLayout.overlaps(bands.chronicle, bands.bottom), "and the open Chronicle ends above it")
		hud.free()


## "Fallowweald touches Saltscar on the map along a long border", and the march was refused.
func test_provinces_that_touch_without_a_road_have_a_ridge_and_the_refusal_names_it() -> void:
	var id := MapGen.id_for(3, 7, "m")
	var land = preload("res://world3d/terrain3d.gd").build(5.0, MapRegistry.land_noise(id), id)
	assert_true(land.ridges.size() > 0, "fixture: some provinces touch and don't border")
	var s := GameState.create(7, [CROWN, CLANS, WAKE], {}, {}, [], id)
	for key in land.ridges:
		var ends := String(key).split("|")
		assert_false(s.find_province(ends[0]).neighbors.has(ends[1]), "a ridge is never on a road: %s" % key)
	var ridged: Array = land.ridges.keys().filter(func(k): return land.ridges[k].size() >= 2)
	var pair := String(ridged[0]).split("|")
	assert_true(land.ridge_between(pair[0], pair[1]) and land.ridge_between(pair[1], pair[0]))
	var was = Board3D._terrain
	Board3D._terrain = land
	var army := s.find_army("kingdom-1")
	army.location = pair[0]
	var c := OrdersController.new(s, CROWN)
	var g := MoveGlance.build(c, "kingdom-1", pair[1])
	Board3D._terrain = was
	assert_true(String(g.lines[0]).contains("a ridge lies between"), str(g.lines))


## "If you sally out: likely loss, won 2 of 24" left the ruler out without a word; with him it was 23 of 24.
func test_a_siege_notice_gives_the_sally_with_and_without_the_ruler() -> void:
	var s := GameState.create(7, [CROWN, CLANS], {"rulers": true, "sieges": true})
	var ruler := RulerRules.ruler_army(s, CROWN)
	assert_eq(ruler.location, "crownkeep", "fixture: the ruler is at home")
	var foe := s.find_army("beasts-1")
	foe.location = "crownkeep"
	s.find_province("crownkeep").siege_since = 1
	s.current_turn = 2
	if SiegeRules.garrison(s, "crownkeep").all(func(a): return a.ruler != null):
		s.find_army("kingdom-1").location = "crownkeep"
	var fc := Forecast.siege(s, CROWN, "crownkeep", [], true)
	assert_true(bool(fc.sally_odds.get("ok", false)) and bool(fc.sally_ruler_odds.get("ok", false)), "both are worked out")
	ruler.location = "westwatch"
	assert_false(Forecast.siege(s, CROWN, "crownkeep", [], true).has("sally_ruler_odds"), "a ruler elsewhere: one line")


## "My ruler shown at Umberweald": the plate stood beside its army, over the next province, with nothing to tie it.
func test_a_plate_beside_its_army_is_tied_to_it() -> void:
	const Overlay := preload("res://world3d/board_overlay.gd")
	assert_true(Overlay.tether_needed(Rect2(970, 445, 138, 26), Vector2(940, 490)))
	assert_false(Overlay.tether_needed(Rect2(970, 445, 138, 26), Vector2(1030, 490)), "over it: no line")


## "Thornmane Clans wins by land", and nowhere near it that the player's own capital had fallen the turn before.
func test_the_end_screen_says_when_you_fell() -> void:
	var s := GameState.create(3, [WAKE, CLANS, CROWN], {}, {}, [], "noonfork")
	var seats := [WAKE, CLANS, CROWN]
	var computers := {CLANS: "normal", CROWN: "normal"}
	assert_eq(VictoryScreen.your_fall(seats, computers, s), "")
	s.find_faction(WAKE).out_turn = 18
	assert_eq(VictoryScreen.your_fall(seats, computers, s), " You were out on turn 18.")
	assert_eq(VictoryScreen.your_fall(seats, {CROWN: "normal"}, s), "", "two people at the table: neither is \"you\"")


## "Close 15/24" on hover, "likely win" once clicked: the ruler rides with the army it leads, and the hover fought without it.
func test_the_forecast_before_the_click_is_the_one_after_it() -> void:
	const Kit := preload("res://tests/siege_fixtures.gd")
	var s := GameState.create(7, [CROWN, CLANS], {"rulers": true, "officers": true})
	var ruler := RulerRules.ruler_army(s, CROWN)
	for a in s.armies.filter(func(x): return x.owner == CROWN and x.id != ruler.id):
		a.commander = null  # so the ruler leads the first of them
	var led: Army = null
	for a in s.armies:
		if a.owner == CROWN and OfficerRules.leading_ruler(s, a) != null and a.id != ruler.id:
			led = a
	assert_true(led != null, "fixture: the ruler leads an army")
	s.armies.append(Kit.army(s, ["beasts-40", CLANS, "westwatch", Kit.units("tuskers", 5)]))
	var c := OrdersController.new(s, CROWN)
	assert_eq(c.rider(led.id, "westwatch"), ruler.id)
	var before: Dictionary = c.march_odds(led.id, "westwatch")
	assert_eq(c.queue_move(led.id, "westwatch"), "")
	assert_eq(c.ruler_rode, ruler.id, "fixture: he rides")
	assert_eq(c.rider(led.id, "westwatch"), "", "ordered: his march is his own order now")
	var after: Dictionary = c.march_odds(led.id, "westwatch")
	assert_eq([before.odds.wins, before.odds.label, before.ruler], [after.odds.wins, after.odds.label, after.ruler], "hover and click agree")
	assert_true(bool(before.ruler), "and the hover says a ruler fights")


func test_a_bad_turns_headline_stays_short() -> void:
	assert_eq(GameScreen.joined_title("Province lost", "Research goes on"), "Province lost · Research goes on")
	var long := GameScreen.joined_title("Province lost", "War horn: the Crown's armies ≈11 can reach your ruler at Blackwood; yours there 8")
	assert_eq(long, "Province lost · and more below")
	assert_eq(GameScreen.joined_title(long, "The Crown can reach Fangridge in 3 turns"), long, "said once")


## "Vassals has given me nothing since T6": the Plan says who joins, or why nobody does.
func test_the_plan_says_what_sworn_vassals_brings_or_why_nothing() -> void:
	var s := GameState.create(5, [CROWN, CLANS], {"rulers": true})
	var c := OrdersController.new(s, CROWN)
	assert_eq(PlanModel.vassal_line(c), "", "no such mandate")
	s.find_faction(CROWN).mandates.append(RulerRules.SWORN_VASSALS)
	assert_true(PlanModel.vassal_line(c).contains("joins you this turn"), PlanModel.vassal_line(c))
	for p in s.provinces:
		if p.owner.is_empty():
			p.owner = CROWN
	c = OrdersController.new(s, CROWN)
	assert_true(PlanModel.vassal_line(c).contains("none is left"), PlanModel.vassal_line(c))


## "Gold 159 → 311" in the Chronicle beside "Gold 322" in the bar: eleven more came from research with nothing left to learn.
func test_the_chronicles_gold_ends_where_the_bar_does() -> void:
	var s := GameState.new(5)
	var income := {"type": "income", "factions": [CROWN], "numbers": {"gold_before": 159, "gold_after": 311, "income": 152}}
	var sold := {"type": "research_sold", "factions": [CROWN], "numbers": {"research": 22, "gold": 11, "carried": 0, "pool": 22}}
	assert_eq(ChronicleModel.summary([], {"events": [income]}, s, CROWN).gold.text, "Gold 159 → 311, +152 income")
	assert_eq(ChronicleModel.summary([], {"events": [income, sold]}, s, CROWN).gold.text, "Gold 159 → 322, +152 income, +11 for research")


## "It earns them 8 gold a turn", of a side that fell in the same turn.
func test_a_side_that_is_out_earns_nothing() -> void:
	var s := GameState.new(5)
	var e := {"type": "captured", "factions": [CLANS, CROWN], "provinces": ["westwatch"], "numbers": {"income": 8}}
	var ctx := {"state": s, "viewer": CROWN}
	assert_eq(ChronicleModel.fields_of(e, "", ctx).earns, " It earns them 8 gold a turn.")
	s.find_faction(CLANS).out_turn = 24
	assert_eq(ChronicleModel.fields_of(e, "", ctx).earns, "")


## "→ Umberweald" printed red in the Plan with no word why: a march into your own land that a rival next door could turn into a battle.
func test_a_red_order_says_why() -> void:
	const F := preload("res://tests/siege_fixtures.gd")
	var s: GameState = F.state([
		["kingdom-1", CROWN, "crownkeep", F.units("spearmen", 1)],
		["beasts-4", CLANS, "stonegate", F.units("war_bear", 12)],
	], {"westwatch": CROWN, "stonegate": CLANS})
	var c := OrdersController.new(s, CROWN)
	assert_eq(c.queue_move("kingdom-1", "westwatch"), "")
	assert_true(OrderGlance.risky(c, 0), "fixture: it is drawn red")
	assert_true(OrderGlance.verdict(c, 0).contains("if rivals come"), OrderGlance.line(c, 0))


## "LOST A WHOLE TURN": End turn went through with no order given and no question asked.
func test_a_turn_with_no_orders_asks_once() -> void:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	_root().add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 5, "ai": {CLANS: "normal"}})
	GameSettings.reset_hint(GameScreen.EMPTY_TURN_HINT)
	GameScreen.asks_empty_turn = true
	game.plan_hud.set_review("never")
	var turn := game.session.turn_number()
	game.end_turn_button.pressed.emit()
	assert_true(game.empty_turn_overlay.visible and game.session.turn_number() == turn, "it asks, and nothing has happened")
	game._answer_empty_turn(false)
	assert_false(game.empty_turn_overlay.visible)
	assert_eq(game.session.turn_number(), turn, "back to the turn")
	assert_eq(game.map.queue_move("kingdom-1", "westwatch"), "")
	assert_false(game.ask_empty_turn(), "with an order there is nothing to ask")
	game.map.orders.cancel(0)
	assert_true(game.ask_empty_turn())
	game.empty_turn_never.button_pressed = true
	game._answer_empty_turn(false)
	assert_false(game.ask_empty_turn(), "don't ask again")
	GameSettings.reset_hint(GameScreen.EMPTY_TURN_HINT)
	GameScreen.asks_empty_turn = false
	game.free()


## "Up to six popups at the start of a turn": two, the most important, and the last says how many the Chronicle has.
func test_a_turns_announcements_are_few_and_the_rest_are_in_the_chronicle() -> void:
	var panel := HeraldPanel.new()
	_root().add_child(panel)
	panel.present([{"title": "A", "id": "a"}, {"title": "B", "id": "b"}], 3)
	assert_eq(panel.count_label.text, "1 of 2")
	panel.advance()
	panel._show_current()
	assert_eq(panel.count_label.text, "2 of 2 · 3 more in the Chronicle")
	panel.free()
	assert_true(HeraldHud.MOST <= 3)


## Players, round 3 (Candlewake): the map stayed as small as it was beside the open Chronicle, all turn. It waits for a quiet moment, then fits.
func test_the_map_fits_the_room_again_once_the_pointer_is_quiet() -> void:
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(GameState.new(5), CROWN)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.set_fit_rect(Rect2(400, 100, 400, 600))
	var narrow: Dictionary = b.goal.duplicate()
	b.set_fit_rect(Rect2(400, 100, 780, 600))
	assert_eq(b.goal, narrow, "not at once: a click may be on its way")
	b._watch_refit(Board3D.REFIT_AFTER * 0.5)
	assert_eq(b.goal, narrow)
	b._watch_refit(Board3D.REFIT_AFTER)
	assert_true(b.goal != narrow, "then it uses the room")
	map.free()


## Players, round 3 (Clans): "disabled buttons dark on dark, unreadable".
func test_the_clans_greyed_words_are_readable_on_hide() -> void:
	var ink := SkinData.ink(CLANS, "tile", UiPalette.TEXT_DISABLED)
	assert_true(SkinData.contrast(ink, SkinData.face(CLANS, "tile").worst) >= 4.5, "%.1f" % SkinData.contrast(ink, SkinData.face(CLANS, "tile").worst))


## Two at one computer, fog on: the Clans saw the Crown's coming vassal, and on the wrong province.
func test_a_rivals_vassal_is_not_forecast_in_fog() -> void:
	var s := GameState.create(5, [CROWN, CLANS], {"rulers": true, "fog": true}, {CROWN: {"ruler": "aurel_king", "mandates": [RulerRules.SWORN_VASSALS]}})
	assert_eq(OrdersController.new(FogRules.view_state(s, CLANS), CLANS).vassal_forecasts().size(), 0, "a rival's plans are the rival's")
	assert_eq(OrdersController.new(FogRules.view_state(s, CROWN), CROWN).vassal_forecasts().size(), 1, "your own is yours")
