extends "res://tests/test_case.gd"
## Newcomer round 2 (docs/newcomer/round2.md): one odds format everywhere, always agreeing, and danger the player can't miss.
##   1. the march glance and the paragraph on the same destination forecast the same battle (OrdersController.march_odds);
##   2. one format, "likely loss · won 3 of 24 test battles", the fog range in plain words only when it changes the verdict;
##   3. an enemy army you can see that could take your capital, or beat the army holding it or your ruler's, is a "needs you" line and a
##      turn-start notice, with the same odds; a ruler in a fight that isn't a likely win says what losing it costs;
##   4. the danger is the first line under an army's name on its card;
##   5. a merge is an order: the army it empties can't march this turn, and the march refusal and the merge's own words say so;
##   6. the first time research carries on by itself, the turn report and the turn's start say so once.

const Fx := preload("res://tests/siege_fixtures.gd")
const FortTest := preload("res://tests/test_fort_panel.gd")
const MAP_SCENE := "res://ui/map_screen.tscn"
const GAME_SCENE := "res://ui/game_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"


func _map(s: GameState, viewer: String = CROWN) -> MapScreen:
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, viewer)
	return map


func _node(root: Node, node_name: String) -> Node:
	var found := root.find_children(node_name, "", true, false)
	if found.is_empty():
		fail("found %s under %s" % [node_name, root.name])
		return null
	return found[0]


# --- 1. one battle, one forecast ---------------------------------------------------------------------------------------

func test_the_relief_glance_the_paragraph_and_the_order_line_give_the_same_odds() -> void:
	# t15: the glance fought the relief without the garrison a click sends out to join it, the paragraph with it.
	var s := FortTest.besieged_keep()
	var o := OrdersController.new(s, CROWN)
	assert_false(o.relief_garrison("kingdom-7", "stonegate").is_empty(), "fixture: a garrison that comes out with the relief")
	var march := o.march_odds("kingdom-7", "stonegate")
	assert_eq(march.kind, "relief")
	assert_false((march.odds as Dictionary).is_empty(), "a relief has odds")
	var with_sally := FortView.siege_odds("relief", s, CROWN, "stonegate", o.relief_click_orders("kingdom-7", "stonegate"))
	assert_eq(march.odds, with_sally, "the forecast counts the garrison the click sends out")
	var words := Forecast.odds_line(march.odds)  # newcomer round 4: with what winning costs
	var glance := MoveGlance.build(o, "kingdom-7", "stonegate")
	assert_true((glance.lines as Array).has(words), "the glance shows the forecast's odds: %s" % [glance.lines])
	assert_true(String(o.move_preview("kingdom-7", "stonegate").text).contains("Odds: %s." % Forecast.odds_text(march.odds)), "and the paragraph the same")
	assert_eq(o.queue_move("kingdom-7", "stonegate"), "")
	var line := ""
	for t in o.order_texts():
		if String(t).begins_with("Relief for Stonegate"):
			line = t
	assert_true(line.contains("Odds: %s." % Forecast.odds_text(march.odds)), "and the order line once ordered: %s" % line)


func test_a_fight_storm_and_breach_read_the_one_forecast_in_glance_and_paragraph() -> void:
	var s := GameState.new(5)
	s.find_army("beasts-1").location = "westwatch"
	var o := OrdersController.new(s, CROWN)
	var fight := o.march_odds("kingdom-1", "westwatch")
	assert_eq(fight.kind, "fight")
	assert_eq(fight.odds, o.move_odds("kingdom-1", "westwatch").odds)
	assert_eq(MoveGlance.build(o, "kingdom-1", "westwatch").lines[1], Forecast.odds_line(fight.odds))
	assert_true(String(o.move_preview("kingdom-1", "westwatch").text).contains("Odds: %s." % Forecast.odds_text(fight.odds)))
	var fresh := Fx.state([["kingdom-3", CROWN, "stonegate", Fx.units("spearmen", 4)], ["beasts-9", CLANS, "thornvale", Fx.units("tuskers", 6)]],
		{"stonegate": CROWN, "thornvale": CLANS})
	var oc := OrdersController.new(fresh, CLANS)
	var storm := oc.march_odds("beasts-9", "stonegate")
	assert_eq(storm.kind, "storm", "a march onto walls: Storm now's battle")
	assert_true((MoveGlance.build(oc, "beasts-9", "stonegate").lines as Array).has("Storm: %s" % Forecast.odds_tight(storm.odds)))
	assert_true(String(oc.move_preview("beasts-9", "stonegate").text).contains(Forecast.odds_text(storm.odds)))
	assert_eq(oc.march_odds("beasts-9", "thornvale").kind, "", "no battle, no odds")


# --- 2. one format -----------------------------------------------------------------------------------------------------

func test_one_odds_format_and_the_fog_range_only_when_it_matters() -> void:
	var odds := {"ok": true, "label": "likely loss", "wins": 3, "samples": 24, "win_rate": 0.125}
	assert_eq(Forecast.odds_words(odds), "likely loss · won 3 of 24 test battles")
	assert_eq(Forecast.odds_text(odds), "likely loss · won 3 of 24 test battles", "no fog: no second figure")
	assert_eq(Forecast.odds_words({}), "", "no odds, no words")
	var same := odds.duplicate()
	same["top"] = {"ok": true, "label": "likely loss", "wins": 0, "samples": 24}
	same["top_count"] = 20
	assert_eq(Forecast.odds_text(same), "likely loss · won 3 of 24 test battles", "the top of the range doesn't change the verdict: not said")
	var close := {"ok": true, "label": "close", "wins": 12, "samples": 24, "top": {"ok": true, "label": "likely loss", "wins": 2, "samples": 24},
		"top_count": 20}
	assert_eq(Forecast.odds_text(close), "close · won 12 of 24 test battles; if they have as many as 20: likely loss · won 2 of 24 test battles")
	assert_eq(MoveGlance.if_more_line(close), "if they have as many as 20: likely loss")
	assert_eq(MoveGlance.if_more_line(same), "")
	var flip := Forecast.flipped(odds)
	assert_eq([flip.label, flip.wins, flip.samples], ["likely win", 21, 24], "the other side of 3 of 24")
	# The fort panel's lines and the siege paragraph use it too.
	var keep := FortTest.besieged_keep()
	var storm := FortView.siege_odds("storm", keep, CLANS, "stonegate", [])
	assert_eq(FortView.odds_text(storm), Forecast.odds_text(storm))
	var fc := Forecast.siege(keep, CLANS, "stonegate", [], true)
	assert_true(String(fc.text).contains("Storming now: %s" % Forecast.odds_text(storm)), fc.text)
	for text in [String(fc.text), RulesCodex.text("battle_odds"), RulesCodex.text("view_odds")]:
		assert_false(text.contains("range top") or text.contains("% (") or text.contains("test battles won)"), "no old format: %s" % text)


func test_under_fog_the_glance_says_the_top_of_the_range_in_plain_words_when_it_changes_the_verdict() -> void:
	var s := GameState.new(93)
	s.setup_fog([])
	var army: Army = s.armies.filter(func(a): return a.owner == CROWN and a.ruler == null)[0]
	var target := ""
	var view := FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), FogRules.new_intel(s, CROWN))
	for nid in s.find_province(army.location).neighbors:
		if String(FogRules.sight(view, CROWN).get(String(nid), "")) == FogRules.GLIMPSE:
			target = String(nid)
	if target.is_empty():
		return  # no glimpsed neighbour on this map (the fog tests cover the sighting rules)
	var clans: Army = s.armies.filter(func(a): return a.owner == CLANS and a.ruler == null)[0]
	clans.location = target
	view = FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), FogRules.new_intel(s, CROWN))
	var o := OrdersController.new(view, CROWN)
	var march := o.march_odds(army.id, target)
	assert_eq(march.kind, "fight")
	var g := MoveGlance.build(o, army.id, target)
	assert_eq(g.lines[1], Forecast.odds_line(march.odds))
	var more := MoveGlance.if_more_line(march.odds)
	assert_eq((g.lines as Array).has(more), not more.is_empty(), "the top of the range is a line only when it changes the verdict: %s" % [g.lines])
	assert_true(String(o.move_preview(army.id, target).text).contains(Forecast.odds_text(march.odds)), "the paragraph has the same words")


# --- 3. danger next to your capital and your ruler ---------------------------------------------------------------------

func test_a_strong_enemy_next_to_your_capital_is_a_need_with_the_same_odds() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 20)]))
	var needs := ChronicleModel.danger_needs(s, CROWN)
	assert_eq(needs.size(), 1, "one rival next to Crownkeep: %s" % [needs])
	var d: Dictionary = Forecast.dangers(s, CROWN, "crownkeep")[0]
	assert_eq(d.kind, "battle")
	assert_true(bool(d.capital))
	var odds := Forecast.flipped(Forecast.battle_odds(s, CLANS, ["beasts-1", "beasts-9"].filter(func(id): return s.find_army(id).location == "westwatch"), "crownkeep",
		Forecast.DANGER_SAMPLES))
	assert_eq(int(d.odds.samples), Forecast.DANGER_SAMPLES, "a danger is judged on the forecast's first seeds, and says so")
	assert_true(String(d.text).contains("of %d test battles" % Forecast.DANGER_SAMPLES), d.text)
	assert_eq([d.odds.label, d.odds.wins], [odds.label, odds.wins], "the defender's side of the battle forecast")
	assert_true(String(needs[0].text).contains(Forecast.odds_text(d.odds)), needs[0].text)
	assert_true(String(needs[0].text).contains("Tuskers"), "it names what they are, not only how many: %s" % needs[0].text)
	assert_true(String(needs[0].text).contains("Crownkeep, your capital"), needs[0].text)
	var items := ChronicleModel.need_items(needs, s, 3)
	assert_eq(items[0].headline, "Danger at Crownkeep")
	assert_true(ChronicleModel.needs(s, CROWN, 3).any(func(n): return String(n.kind) == "danger"), "and among the turn's needs")
	# A weak one is no danger, and an army only remembered never is.
	var calm := GameState.new(5)
	calm.armies.append(Fx.army(calm, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 1)]))
	assert_eq(ChronicleModel.danger_needs(calm, CROWN), [], "a likely win is no danger")
	var ghost := GameState.new(5)
	var g := Fx.army(ghost, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 20)])
	g.seen = {"level": FogData.MEMORY, "turn": 1}
	ghost.armies.append(g)
	assert_eq(Forecast.dangers(ghost, CROWN, "crownkeep"), [], "a remembered army is not one you can see")


func test_a_storm_of_your_walled_capital_and_your_ruler_inside_say_what_it_costs() -> void:
	var s := GameState.with_sieges(99, {}, {"rulers": true})
	var ruler: Army = s.armies.filter(func(a): return a.owner == CROWN and a.ruler != null)[0]
	ruler.location = "crownkeep"
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 40)]))
	var ds := Forecast.dangers(s, CROWN, "crownkeep")
	assert_eq(ds.size(), 1, str(ds))
	var d: Dictionary = ds[0]
	assert_eq(d.kind, "storm", "behind walls they storm")
	var moves := (d.armies as Array).filter(func(id): return s.find_army(String(id)).location != "crownkeep").map(func(id): return MoveOrder.new(String(id), "crownkeep"))
	var holding := Forecast.storm_odds(s, CLANS, "crownkeep", moves, [], CROWN, Forecast.DANGER_SAMPLES)
	assert_eq([d.odds.label, d.odds.wins], [holding.label, holding.wins], "the garrison's odds of holding the storm")
	assert_true(bool(d.ruler), "the ruler is in it")
	var need: Dictionary = ChronicleModel.danger_needs(s, CROWN)[0]
	assert_true(String(need.text).contains(Forecast.ruler_loss_short(s, CROWN)), need.text)
	assert_true(Forecast.ruler_loss_text(s, CROWN).begins_with(Forecast.ruler_loss_short(s, CROWN).trim_suffix(".")), "the short line is the long one's start")
	assert_true(Forecast.ruler_loss_text(s, CROWN).contains("no ruler in battle"), Forecast.ruler_loss_text(s, CROWN))
	# The ruler's own card says it first, under its name.
	var map := _map(s)
	map.select_army(ruler.id)
	var card := map.cards.holder.get_child(0) as ArmyCard
	assert_true(card.danger_line != null, "a danger line on the ruler's card")
	var box := card.danger_line.get_parent()
	assert_eq(String(box.get_child(card.danger_line.get_index() - 1).name), "ArmyTitle", "right under the name")
	assert_true(card.danger_line.text.contains("Your ruler is here"), card.danger_line.text)
	map.free()


func test_a_ruler_marching_into_a_risky_fight_says_what_losing_it_costs() -> void:
	var s := GameState.with_sieges(99, {}, {"rulers": true})
	var ruler: Army = s.armies.filter(func(a): return a.owner == CROWN and a.ruler != null)[0]
	ruler.location = "crownkeep"
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 40)]))
	s.find_province("westwatch").owner = CLANS
	var o := OrdersController.new(s, CROWN)
	var march := o.march_odds(ruler.id, "westwatch")
	assert_true(bool(march.ruler), "the ruler marches")
	assert_true(Forecast.loss_risky(march.odds), "fixture: not a likely win")
	var rg := MoveGlance.build(o, ruler.id, "westwatch")
	assert_true(String(rg.lines.back()).ends_with("lose: army and ruler lost"), str(rg.lines))
	assert_true((rg.lines as Array).size() <= ForecastGlance.MAX_LINES)
	assert_true(String(o.move_preview(ruler.id, "westwatch").text).contains(Forecast.ruler_loss_text(s, CROWN)))


# --- 4. the danger first on the card -------------------------------------------------------------------------------------

func test_the_danger_is_the_first_line_under_an_armys_name() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 20)]))
	var map := _map(s)
	map.select_army("kingdom-1")
	var card := map.cards.holder.get_child(0) as ArmyCard
	assert_true(card.danger_line != null, "the army at Crownkeep is in danger")
	assert_eq(String(card.danger_line.get_parent().get_child(card.danger_line.get_index() - 1).name), "ArmyTitle", "first under the name")
	assert_true(card.danger_line.text.begins_with("Danger, if they attack you here: "), card.danger_line.text)  # newcomer round 7
	assert_true(card.danger_line.text.contains(" · won "), "with the odds in the one format: %s" % card.danger_line.text)
	map.free()
	var calm := _map(GameState.new(5))
	calm.select_army("kingdom-1")
	assert_true((calm.cards.holder.get_child(0) as ArmyCard).danger_line == null, "no danger, no line")
	calm.free()


func test_besiegers_that_a_relief_could_beat_are_warned_first() -> void:
	# t18: that the enemy at Greenglade could reach the besiegers of Deepwood was the sixth line behind "More".
	var s := Fx.state([["kingdom-3", CROWN, "stonegate", Fx.units("spearmen", 2)], ["beasts-5", CLANS, "stonegate", Fx.units("tuskers", 3)],
		["kingdom-7", CROWN, "westwatch", Fx.units("knights", 12)]], {"stonegate": CROWN, "westwatch": CROWN})
	s.find_province("stonegate").siege_since = 1
	s.next_army_ids = {"kingdom": 20, "beasts": 20}
	s.current_turn = 1
	var ds := Forecast.dangers(s, CLANS, "stonegate")
	assert_eq(ds.size(), 1, str(ds))
	assert_eq(ds[0].kind, "relief")
	var relief := Forecast.relief_odds(s, CROWN, MoveOrder.new("kingdom-7", "stonegate"), ["kingdom-3"], [MoveOrder.new("kingdom-7", "stonegate")],
		Forecast.DANGER_SAMPLES)
	assert_eq(int(ds[0].odds.wins), Forecast.DANGER_SAMPLES - int(relief.wins), "the besiegers' side of the relief forecast")
	var map := _map(s, CLANS)
	map.select_army("beasts-5")
	var card := map.cards.holder.get_child(0) as ArmyCard
	assert_true(card.danger_line != null and card.danger_line.text.contains("could relieve Stonegate"), card.danger_line.text if card.danger_line else "none")
	map.free()


# --- 5. a merge is an order ------------------------------------------------------------------------------------------------

func test_the_army_a_merge_empties_cant_march_and_says_why() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["kingdom-9", CROWN, "crownkeep", Fx.units("spearmen", 2)]))
	var o := OrdersController.new(s, CROWN)
	assert_eq(o.queue_muster(MusterOrder.merge("kingdom-9", "kingdom-1")), "")
	var why := o.queue_move("kingdom-9", "westwatch")
	assert_true(why.contains("has no march of its own") and why.contains("merged them"), why)  # playtest note 10: merged at once, in these words
	assert_false(why.contains("no such army"), why)
	assert_eq(String(o.move_forecast("kingdom-9", "westwatch").reason), why, "the forecast says the same")
	assert_eq(o.queue_move("kingdom-1", "westwatch"), "", "the army it merges into marches, with everyone")
	# Where the merge is ordered: the board's Merge all says it, and so does the status after it.
	var s2 := GameState.new(5)
	s2.armies.append(Fx.army(s2, ["kingdom-9", CROWN, "crownkeep", Fx.units("spearmen", 2)]))
	var map := _map(s2)
	map.select_army("kingdom-9")
	var board := (map.cards.holder.get_child(0) as ArmyCard).muster_board
	assert_true(board != null and board.merge_button.tooltip_text.replace("\n", " ").contains("this turn and everyone goes"), board.merge_button.tooltip_text if board else "")
	assert_eq(map.queue_muster(MusterOrder.merge("kingdom-9", "kingdom-1")), "")
	assert_true(map.status_text.begins_with("Merged into ") and map.status_text.contains("everyone goes"), map.status_text)
	map.free()


# --- 6. research on auto, said once --------------------------------------------------------------------------------------

func test_the_first_carried_on_research_is_said_once_in_plain_words() -> void:
	var s := AscensionRules.with_nodes(GameState.with_paths(13, {}, []), CROWN, ["crown_drillyard"])
	var session := GameSession.new(s, [CROWN, CLANS], 13)
	assert_eq(session.first_auto_research(CROWN), {})
	assert_eq(session.end_turn(), "")
	if session.phase() == GameSession.Phase.HANDOFF:
		session.acknowledge_handoff()
	session.queue_research("beasts_boar_hide")
	session.end_turn()
	assert_eq(session.first_auto_research(CROWN), {"turn": 1, "node": "crown_arbalests"}, "recorded as carried on by itself")
	assert_eq(session.first_auto_research(CLANS), {}, "a pick of one's own is not")
	var o: ResearchOrder = OrderBook.order_from_dict({"type": "research", "node": "crown_arbalests", "auto": true})
	assert_true(o.auto and o.to_dict().auto, "it survives a save")
	assert_false(ResearchOrder.new("x").to_dict().has("auto"), "an ordinary pick saves as before")
	var text := PathView.auto_research_text("crown_arbalests")
	assert_true(text.contains("by itself") and text.contains("click Research") and text.contains("Arbalests"), text)
	var replayed := GameSession.replay(JSON.parse_string(JSON.stringify(session.record())))
	assert_eq(JSON.stringify(replayed.state.to_dict()), JSON.stringify(session.state().to_dict()), "it replays the same")


func test_the_game_screen_says_it_at_the_turns_start_once() -> void:
	var s := AscensionRules.with_nodes(GameState.with_paths(13, {}, []), CROWN, ["crown_drillyard"])
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	var session := GameSession.new(s, [CROWN, CLANS], 13)
	assert_eq(game.load_game(SaveGame.make(session, {}, SaveGame.MANUAL, "Test", 0)), "")
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	assert_eq(game.end_turn(), "")
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	game.session.queue_research("beasts_boar_hide")
	assert_eq(game.end_turn(), "")
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	assert_eq(game.session.current_player(), CROWN)
	assert_true(game.notice_panel.visible and game.notice_label.text.contains(PathView.auto_research_text("crown_arbalests")), game.notice_label.text)
	assert_eq(game.announce_auto_research(), "", "once")
	game.free()


# --- the cost of a danger check (round 1's turn 32: 62 against 70) ----------------------------------------------------

## A late-game board: 55 of the Crown's and the ruler at Highcrag, 65 Clans at Thornvale next to it.
func _big_board() -> GameState:
	var s := GameState.with_sieges(99, {}, {"rulers": true})
	var ruler: Army = s.armies.filter(func(a): return a.owner == CROWN and a.ruler != null)[0]
	ruler.location = "highcrag"
	s.armies.append(Fx.army(s, ["kingdom-30", CROWN, "highcrag", Fx.units("knights", 25) + Fx.units("spearmen", 30) + ["knight_captain"]]))
	s.armies.append(Fx.army(s, ["beasts-30", CLANS, "thornvale", Fx.units("tuskers", 45) + Fx.units("fangthrowers", 20) + ["warchief"]]))
	s.find_province("highcrag").owner = CROWN
	s.find_province("thornvale").owner = CLANS
	s.next_army_ids = {"kingdom": 40, "beasts": 40}
	return s


func test_a_danger_check_of_big_armies_stays_within_its_budget() -> void:
	var s := _big_board()
	var found := []
	var check := func():
		Forecast._danger_cache.clear()
		found.clear()
		found.append_array(Forecast.dangers(s, CROWN, "highcrag"))
	var ms := best_ms(check, 3)
	# The result: a danger exactly when the screen's test battles (the forecast's first DANGER_SAMPLES seeds) aren't a likely win.
	var screen := Forecast.flipped(Forecast.battle_odds(s, CLANS, ["beasts-30"], "highcrag", Forecast.DANGER_SAMPLES))
	assert_eq(int(screen.samples), Forecast.DANGER_SAMPLES)
	assert_eq(found.size(), 1 if Forecast.loss_risky(screen) else 0, "danger as the screen says: %s" % screen.label)
	if not found.is_empty():
		assert_eq([found[0].odds.label, found[0].odds.wins], [screen.label, screen.wins])
	assert_perf(ms <= 250.0, "one big danger check: %.0f ms (budget 250)" % ms)
	# A card never waits for it: the answer is not known before it is fought, so the card defers it.
	Forecast._danger_cache.clear()
	assert_true(Forecast.danger_fighters(s, CROWN, "highcrag") > Forecast.DANGER_QUICK_FIGHTERS)
	assert_eq(Forecast.dangers_known(s, CROWN, "highcrag"), null, "big: worked out after the card is drawn")
	var map := _map(s)
	var build := func():
		Forecast._danger_cache.clear()
		map.select_army("kingdom-30")
	var card_ms := best_ms(build, 3)
	var card := map.cards.holder.get_child(0) as ArmyCard
	assert_true(card.danger_line != null and card.danger_line.text.begins_with("Checking"), "a line in place while it is worked out")
	card._fill_danger()
	# Newcomer round 5: the ruler's army there says it in full; this one, in one line ("Danger here: ...").
	assert_eq(card.danger_line.text.begins_with("Danger"), not found.is_empty(), card.danger_line.text)
	assert_perf(card_ms <= 100.0, "a big army's card: %.0f ms (budget 100)" % card_ms)
	map.free()
	# The turn start (the capital and the ruler's province) stays within its budget too.
	var needs := []
	var start := best_ms(func():
		Forecast._danger_cache.clear()
		needs.clear()
		needs.append_array(ChronicleModel.danger_needs(s, CROWN)), 3)
	assert_eq(needs.size(), found.size(), "the ruler's province is checked at the turn start")
	assert_perf(start <= 250.0, "the turn start's danger work: %.0f ms (budget 250)" % start)


## Ticket 07 (12-17): the ruler card's danger line was about 11 lines (every enemy unit kind, the capital's stake, the ruler's cost). It is
## one or two now, "Danger, if they attack you here: <odds>. The Thornmane Clans' ~N at Westwatch could attack your armies at Crownkeep.", and the
## kinds, with the long text, are on its hover.
func test_the_danger_line_is_short_and_the_kinds_are_on_its_hover() -> void:
	var s := GameState.with_sieges(99, {}, {"rulers": true})
	var ruler: Army = s.armies.filter(func(a): return a.owner == CROWN and a.ruler != null)[0]
	ruler.location = "crownkeep"
	var mixed := Fx.units("tuskers", 14)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", mixed]))
	var ds := Forecast.dangers(s, CROWN, "crownkeep")
	assert_eq(ds.size(), 1)
	assert_true(String(ds[0].text_short).length() < String(ds[0].text).length(), "the short text is shorter")
	assert_false(String(ds[0].text_short).contains("fighters of"), String(ds[0].text_short))
	assert_true(String(ds[0].text_short).contains("~14"), "the army's size: %s" % ds[0].text_short)
	var map := _map(s)
	map.select_army(ruler.id)
	var card := map.cards.holder.get_child(0) as ArmyCard
	var line := card.danger_line
	assert_true(line != null and line.text.begins_with("Danger"), "a danger line")
	assert_true(line.text.length() <= 200, "one or two lines on the card, not a wall (%d characters): %s" % [line.text.length(), line.text])
	assert_true(line.text.contains(Forecast.odds_short(ds[0].odds)), "with the verdict in the one format")
	assert_true(line.tooltip_text.contains("fighters of the"), "the whole warning is on the hover: %s" % line.tooltip_text)
	assert_true(line.tooltip_text.contains("Tuskers"), "the unit kinds are in the hover: %s" % line.tooltip_text)
	map.free()
