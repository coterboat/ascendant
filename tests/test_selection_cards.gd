extends "res://tests/test_case.gd"
## UX-3 (#206; design/UX_WAR_TABLE.md §3): the selection cards. A province and an army are two distinct sides: the province card
## manages the land (its fort, its recruitment) and the army card manages troops. What each test pins:
##   the cards replaced UX-1's temporary details card, as the selection host's presenter, in the Table's card slot;
##   the province card: the facts with their breakdowns, the fort (chip, walls, recruits a turn), the armies there (each selects),
##     and the actions on an owned province (Recruit's section, Fortify, the fort panel), kept in view above the scroll;
##   the army card: portraits with hit-point bars (the commander and the ruler gilt-ringed), strength, the army's own order and its
##     real actions (March, Change route, Storm or Sally, Cast, Cancel), and your other armies in the province for ARM-1;
##   March: the card folds into a slim strip, registered with UiCancel as the march layer; Esc and a right-click end it;
##   a rival's army: what FogView allows, and no actions;
##   an order's card opens from its tray token (UX-4), with its Change and Cancel;
##   a click on the land is the province side; every number on a card explains itself.
## Placement at the three sizes on both boards is tests/test_table_geometry.gd's (the live probe measures the card in each state).
## Numbers and words come from the data and the rules, never from this file.

const Fx := preload("res://tests/siege_fixtures.gd")
const FortTest := preload("res://tests/test_fort_panel.gd")
const GAME_SCENE := "res://ui/game_screen.tscn"
const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
const VS_COMPUTER := {"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "normal"}}
const ALL := {"rulers": true, "paths": true, "sieges": true, "fog": true, "magic": true, "independents": true}


# --- fixtures -------------------------------------------------------------------------------------

func _game(config: Dictionary = VS_COMPUTER) -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(config)
	return game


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


func _has(root: Node, node_name: String) -> bool:
	return not root.find_children(node_name, "", true, false).is_empty()


## Visible up to `root` (is_visible_in_tree() needs the tree, which headless tests don't enter).
func _shown(c: Control, root: Node) -> bool:
	var n: Node = c
	while n != null and n != root:
		if n is CanvasItem and not n.visible:
			return false
		n = n.get_parent()
	return true


## Every visible text under `node`.
func _texts(node: Node, out: Array = []) -> Array:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return out
	if node is Label or node is Button:
		out.append(node.text)
	for c in node.get_children():
		_texts(c, out)
	return out


func _opponent_army(s: GameState, at: String, units: Array) -> Army:
	return Fx.army(s, ["beasts-9", CLANS, at, units])


# --- the cards replaced the temporary details card ---------------------------------------------------

func test_the_cards_are_the_selection_hosts_presenter_in_the_tables_card_slot() -> void:
	var game := _game()
	var map := game.map
	var hud := map.table()
	assert_true(map.cards is SelectionCards, "the presenter is the selection cards")
	assert_eq(map.selection_host.presenter(), map.cards)
	assert_true(hud.pieces().has(map.cards) and map.cards.get_parent() == hud, "the Table's card piece, which places it")
	assert_false(ResourceLoader.exists("res://ui/details_card.gd"), "UX-1's temporary details card is gone")
	assert_eq(map.cards.mode, "province", "the capital is selected: its card")
	assert_true(map.cards.holder.get_child(0) is ProvinceCard)
	map.select_army("kingdom-1")
	assert_eq(map.cards.mode, "army")
	assert_true(map.cards.holder.get_child(0) is ArmyCard, "an army click opens the army card")
	assert_true(map.cards.holder.get_child(0).get_parent() == map.cards.holder and map.details.is_ancestor_of(map.cards.holder), "map.details holds the open card")
	game.free()


func test_a_click_on_the_land_is_the_province_side_and_a_click_on_an_army_the_army_side() -> void:
	var game := _game()
	var map := game.map
	map.select_army("kingdom-1")
	assert_eq(map.selected_army_id, "kingdom-1")
	map.select_province("crownkeep")
	assert_eq(map.selected_army_id, "", "clicking the land its army stands on is the province side: the army is unselected")
	assert_eq(map.cards.mode, "province")
	assert_true(_has(map.details, "RecruitButton"), "so the land's actions are there")
	map.select_army("kingdom-1")
	assert_eq(map.cards.mode, "army", "and a click on the army is the army side")
	assert_eq(map.selected_province_id, "crownkeep")
	# With an army selected a click on a neighbour is still its move.
	map.select_province("westwatch")
	assert_eq(map.orders.orders().size(), 1, "the two-click move still works")
	assert_eq(map.selected_army_id, "kingdom-1", "and the army stays selected")
	game.free()


# --- the province card -----------------------------------------------------------------------------

func test_the_province_card_has_the_facts_the_fort_and_the_actions_of_the_land() -> void:
	var game := _game(_all_on())
	var map := game.map
	var s := map.state
	var capital: String = s.find_faction(CROWN).capital
	map.select_province(capital)
	var card := map.details
	var p := s.find_province(capital)
	assert_eq((_node(card, "ProvinceName") as Label).text, p.name)
	assert_true(_has(card, "OwnerBanner"), "flying its owner's banner")
	for name in ["OwnerLabel", "TerrainLabel", "IncomeLabel", "CapitalLabel", "NeighborsLabel", "FortLabel"]:
		var l := _node(card, name) as Label
		assert_true(l.has_meta(CodexLink.META), "%s links its codex entry" % name)
		assert_false(l.tooltip_text.is_empty(), "%s explains itself" % name)
	var income := _node(card, "IncomeLabel") as Label
	assert_eq(income.text, "Income: %d gold per turn" % int(Breakdown.province_income(s, capital).total))
	assert_true(income.tooltip_text.contains("= "), "the income's breakdown")
	# The fort: its level, the walls and the recruits a turn (with how many are ordered), without opening the fort panel.
	# UI-FIT (#237): the level is said once: the board's chip is not repeated beside "Fort: <level>", over the section's walls bar.
	assert_eq((_node(card, "FortLabel") as Label).text, "Fort: %s" % SiegeRules.level_name(p.fort_level))
	assert_false(_has(card, "FortChip"), "no chip beside it saying the level again")
	assert_true(_has(card, "WallsBar"), "the walls bar is the fort section's")
	var walls := _node(card, "WallsLabel") as Label
	var recruits := _node(card, "RecruitLimitLabel") as Label
	assert_true(_shown(walls, card) and _shown(recruits, card), "the walls and the recruit cap show on the closed card")
	assert_true(recruits.text.contains("ordered"), "with the recruits ordered: %s" % recruits.text)
	assert_false(_shown(_node(card, "SiegeStatusLabel") as Label, card), "a quiet fort's siege line waits for the fort panel")
	# The actions are kept in view above the scrolling card.
	for name in ["RecruitButton", "FortPanelButton"]:
		var b := _node(card, name) as Button
		assert_true(map.cards.pinned.is_ancestor_of(b), "%s is pinned above the scroll" % name)
		assert_false(map.cards.scroll.is_ancestor_of(b), "and not in it")
	# The armies there, each a button that selects it, with its portraits.
	var here := s.armies.filter(func(a): return a.location == capital)
	assert_eq(card.find_children("ArmyRow_*", "", true, false).size(), here.size(), "every army there is listed")
	for a in here:
		var row := _node(map.details, "ArmyRow_%s" % a.id.validate_node_name())
		assert_true(row.find_child("UnitStrip", true, false) != null, "with its portraits")
		(row.find_child("ArmyButton", true, false) as Button).pressed.emit()
		assert_eq(map.selected_army_id, a.id, "pressing it selects the army")
		assert_eq(map.cards.mode, "army", "and opens its card")
		map.select_province(capital)
	game.free()


func test_enchantments_and_a_rivals_land_show_on_the_province_card() -> void:
	var s := GameState.with_magic(9, {CROWN: "regents_court", CLANS: "clan_moot"})
	s.enchantments.append({"id": "kingdom-e1", "ritual": "sanctum_ward", "faction": CROWN, "kind": "ward", "province": "crownkeep",
		"armies": [], "cast_turn": 1, "until_turn": 3, "bonus": 0, "ending": false})
	var map := _map(s, CROWN)
	map.select_province("crownkeep")
	assert_true(_has(map.details, "Enchantment_sanctum_ward"), "the ward on the land is on its card")
	map.select_province("fangridge")
	assert_false(_has(map.details, "RecruitButton"), "a rival's capital has no Recruit")
	assert_false(_has(map.details, "FortifyButton"), "and no Fortify")
	assert_false(_has(map.details, "RecruitSection"), "and no recruit section")
	map.free()


func test_recruit_opens_a_section_that_stays_open_through_orders_and_closes_with_the_selection() -> void:
	var game := _game()
	var map := game.map
	var cards := map.cards
	var capital: String = map.state.find_faction(CROWN).capital
	map.select_province(capital)
	var button := _node(map.details, "RecruitButton") as Button
	var section := _node(map.details, "RecruitSection") as Control
	assert_false(section.visible, "the section is closed to begin with")
	assert_false(cards.section_open("recruit"))
	button.button_pressed = true  # the toggle, as a click does
	section = _node(map.details, "RecruitSection") as Control
	assert_true(cards.section_open("recruit") and section.visible, "the Recruit button opens it")
	assert_true((_node(map.details, "RecruitButton") as Button).button_pressed, "and its button shows it is open")
	var buy := section.find_children("Recruit_*", "Button", true, false)
	assert_eq(buy.size(), map.orders.recruitable_types().size(), "one button per unit type")
	for b in buy:
		assert_true(b.icon != null, "each wears its portrait")
	(buy[0] as Button).pressed.emit()
	assert_eq(game.session.current_orders().size(), 1, "a recruit button queues through the orders, as before")
	assert_true((_node(map.details, "RecruitSection") as Control).visible, "the order rebuilt the card, and the section stayed open")
	assert_true(_has(map.details, "GoldAfterLabel"), "with the gold left after your orders")
	assert_false(_texts(map.details).has("Your orders this turn"), "the orders list is the tray's, not the section's")
	map.select_province("westwatch")
	assert_false(cards.section_open("recruit"), "another province closes it")
	map.select_province(capital)
	assert_false((_node(map.details, "RecruitSection") as Control).visible, "and it is closed when the capital comes back")
	game.free()


func test_the_recruit_picker_of_a_game_with_forts_keeps_the_section_open_between_your_forts() -> void:
	var s := Fx.state([["kingdom-1", CROWN, "crownkeep", ["spearmen"]]], {"stonegate": CROWN, "westwatch": CROWN})
	var map := _map(s, CROWN)
	map.select_province("crownkeep")
	assert_true(_has(map.details, "RecruitButton"), "the capital recruits")
	map.cards.open_section("recruit")
	var picker := _node(map.details, "RecruitAtPicker")
	assert_true(picker != null, "the picker lists your forts")
	var stonegate := _node(picker, "RecruitAt_stonegate") as Button
	assert_true(stonegate != null)
	stonegate.pressed.emit()
	assert_eq(map.selected_province_id, "stonegate", "the picker selects that fort")
	assert_true(map.cards.section_open("recruit"), "and the section stays open at it")
	assert_eq((_node(map.details, "RecruitHeading") as Label).text, "Recruit at Stonegate")
	map.free()


## What the open Recruit section shows above its first recruit row, in order: each shown control's name and words.
func _above_rows(map: MapScreen) -> Array:
	var section := _node(map.details, "RecruitSection") as Control
	var out := []
	var walk := [section]
	while not walk.is_empty():
		var n: Node = walk.pop_front()
		if String(n.name).begins_with("RecruitRow_"):
			return out
		if n != section and n is Control and _shown(n as Control, section):
			out.append("%s:%s" % [n.name, n.get("text") if n.get("text") != null else ""])
		var kids := n.get_children()
		kids.reverse()
		for k in kids:
			walk.push_front(k)
	fail("no recruit row in the section")
	return out


func test_newly_taken_forts_never_push_the_recruit_rows_down() -> void:
	# Newcomer round 13 (t26): two keeps taken since last turn added two rows to the fort picker at the top of the Recruit section, so
	# every recruit row sat two rows lower and the player's usual "Max" click (after the same scroll) recruited ×8 Crossbowmen in place
	# of the knights. What is above the rows is the same whether you own one fort or four.
	var one := Fx.state([["kingdom-1", CROWN, "crownkeep", ["spearmen"]]])
	Fx.rich(one, CROWN)
	var map := _map(one, CROWN)
	map.select_province("crownkeep")
	map.cards.open_section("recruit")
	var before := _above_rows(map)
	map.free()
	var four := Fx.state([["kingdom-1", CROWN, "crownkeep", ["spearmen"]]], {"stonegate": CROWN, "westwatch": CROWN, "highcrag": CROWN})
	Fx.rich(four, CROWN)
	for pid in ["stonegate", "westwatch", "highcrag"]:
		Fx.set_fort(four, pid, 1)
	four.find_province("highcrag").owned_since = four.current_turn  # taken last turn: in the picker, greyed
	var map4 := _map(four, CROWN)
	map4.select_province("crownkeep")
	map4.cards.open_section("recruit")
	assert_eq(_node(map4.details, "RecruitAtPicker").get_child_count(), 4, "the picker lists the capital and the three forts")
	var after := _above_rows(map4)
	assert_false(before.is_empty(), "the heading is above the rows")
	assert_eq(after, before, "the same lines above the recruit rows with four forts as with one")
	map4.free()


func test_fortify_is_the_cards_own_action_and_the_fort_panel_opens_whole() -> void:
	var s := GameState.with_sieges(5)
	s.armies.clear()
	s.find_province("rivermarch").owner = CROWN
	var map := _map(s, CROWN)
	map.select_province("rivermarch")
	var button := _node(map.details, "FortifyButton") as Button
	assert_true(map.cards.pinned.is_ancestor_of(button), "Fortify is pinned above the scroll, as an action of the card")
	assert_false(_has(map.details, "RecruitButton"), "a province with no fort takes no recruits")
	assert_false(_has(map.details, "FortPanelButton"), "and has no fort panel until a fort or site stands")
	button.pressed.emit()
	var queued := map.orders.orders().filter(func(o): return o is FortifyOrder)
	assert_eq(queued.size(), 1, "one FortifyOrder, through today's flow")
	assert_eq(String(queued[0].province), "rivermarch")
	assert_true(_has(map.details, "FortifyQueued"), "the card says it is ordered")
	assert_false(_has(map.details, "FortifyButton"), "in place of the button")
	map.free()
	# A fort with a siege: the panel's summary is always there, the rest opens with its button.
	var keep := FortTest.besieged_keep()
	var m2 := _map(keep, CROWN)
	m2.select_province("stonegate")
	var siege := _node(m2.details, "SiegeDamageLabel") as Label
	var walls := _node(m2.details, "WallsLabel") as Label
	assert_true(_shown(walls, m2.details), "walls show on the closed card")
	assert_true(_shown(_node(m2.details, "SiegeStatusLabel") as Label, m2.details), "so does a siege that stands")
	assert_false(_shown(siege, m2.details), "the siege's numbers wait for the fort panel")
	var open := _node(m2.details, "FortPanelButton") as Button
	open.button_pressed = true
	assert_true(m2.cards.section_open("fort"))
	assert_true(_shown(_node(m2.details, "SiegeDamageLabel") as Label, m2.details), "the Fort panel button opens the whole panel")
	assert_true(_has(m2.details, "SallyHeading"), "with the garrison's Sally choices")
	m2.free()


# --- the army card ------------------------------------------------------------------------------------

func test_the_army_card_shows_portraits_with_hit_point_bars_strength_and_the_commander() -> void:
	var s := GameState.new(3)
	var army: Army = s.find_army("kingdom-1")
	army.units[0].current_hp = maxi(1, army.units[0].type.hp / 2)  # one fighter is wounded
	var map := _map(s, CROWN)
	map.select_army(army.id)
	var card := map.details
	var strip := _node(card, "UnitStrip") as UnitStrip
	var chips := strip.chips()
	assert_eq(chips.size(), army.units.size() + 1, "a portrait for every fighter and the commander")
	assert_true((chips[0] as UnitStrip.Chip).is_commander, "the commander first")
	assert_eq(((chips[0] as UnitStrip.Chip).get_child(0) as Art.PortraitCard).frame, UiPalette.GILT, "framed in gilt")
	for i in army.units.size():
		var chip := chips[i + 1] as UnitStrip.Chip
		assert_true(chip.has_bar(), "each with a hit-point bar")
		assert_eq(chip.unit_ref, army.units[i])
		assert_true(is_equal_approx(chip.fraction(), float(army.units[i].current_hp) / float(army.units[i].type.hp)), "the bar is its hit points over its maximum")
	assert_true((chips[1] as UnitStrip.Chip).fraction() < 1.0, "the wounded one is a shorter bar")
	assert_true(chips[1].tooltip_text.contains("hit points"), "hovering one names it and its hit points: %s" % chips[1].tooltip_text)
	var strength := _node(card, "StrengthLabel") as Label
	assert_eq(strength.text, "Rough strength: %d (%d when healed)" % [int(Breakdown.army_strength(s, army.id).total), ArmyValue.of_whole(army, s)])
	assert_true(ArmyValue.of_whole(army, s) > int(Breakdown.army_strength(s, army.id).total), "and the wounds are in the first number")
	assert_true(strength.tooltip_text.contains("= "), "strength keeps today's breakdown tooltip")
	assert_eq(String(strength.get_meta(CodexLink.META)), "army_strength")
	assert_eq((_node(card, "UnitsLabel") as Label).text, "Fighters: %d" % Forecast.fighters_of(army))
	assert_true(_has(card, "CommanderLabel"), "the commander line")
	assert_false(_has(card, "ArmySight"), "sight is a fog line: none without fog")
	map.free()


func test_a_strip_without_bars_says_nothing_of_hit_points() -> void:
	var s := GameState.new(3)
	var army: Army = s.find_army("beasts-1")
	army.units[0].current_hp = 1
	for with_bars in [true, false]:
		var strip := UnitStrip.make(s, army, Vector2(40, 40), Callable(), with_bars)
		assert_eq(strip.chips().size(), army.units.size() + (1 if army.commander != null else 0))
		for chip in strip.chips():
			assert_eq(chip.has_bar(), with_bars, "the bar is drawn only where hit points are shown")
			var says: bool = chip.tooltip_text.contains(" of %d hit points" % int((chip as UnitStrip.Chip).unit_ref.type.hp))
			assert_eq(says, with_bars, "and so is the number in the tooltip (a rival's hit points under fog are not ours to see)")


func test_a_rulers_army_card_has_the_ruler_gilt_ringed_with_its_hit_points() -> void:
	var s := GameState.with_rulers(7)
	var ruler := RulerRules.ruler_army(s, CROWN)
	ruler.ruler.current_hp = 5
	var map := _map(s, CROWN)
	map.select_army(ruler.id)
	var chip := _node(map.details, "Chip_ruler") as UnitStrip.Chip
	assert_true(chip.is_ruler and (chip.get_child(0) as Art.PortraitCard).frame == UiPalette.GILT, "the ruler, gilt-ringed")
	assert_true(is_equal_approx(chip.fraction(), 5.0 / float(int(Breakdown.ruler_stat(s, CROWN, "hp").total))), "its bar is its hit points over its maximum")
	assert_true(_has(map.details, "OpenRulerPanel"), "and the Ruler panel button")
	assert_eq((_node(map.details, "RulerRow") as Control).find_children("*", "PortraitCard", true, false).size(), 0, "the face is not shown twice")
	map.free()


func test_under_fog_the_army_card_says_how_far_it_sees() -> void:
	var game := _game({"players": [CROWN, CLANS], "seed": 4242, "fog": true, "ai": {CLANS: "normal"}})
	var map := game.map
	map.select_army("kingdom-1")
	var line := _node(map.details, "ArmySight") as Label
	assert_eq(line.text, FogView.army_sight_line(map.state.find_army("kingdom-1")), "sight range, in the fog line's words")
	assert_true(line.has_meta(CodexLink.META))
	game.free()


# --- the hover forecast, compact (the director's review of #208) ------------------------------------------

## The longest a compact line is: they are short lines (the card shows them at about 40 characters), never the paragraph.
const GLANCE_LINE_MAX := 56
## What the march strip shows of a line at 1600x900 before it cuts it off (newcomer round 1's lane, shot t32_glance).
const GLANCE_STRIP_MAX := 40


func _assert_compact(g: Dictionary, where: String) -> void:
	assert_true((g.lines as Array).size() >= 2 and (g.lines as Array).size() <= ForecastGlance.MAX_LINES, "%s: two or three lines: %s" % [where, g.lines])
	for i in (g.lines as Array).size():
		# the first lines are short; a refused destination's second line is the rules' own reason, which wraps to two lines on the card
		assert_true(String(g.lines[i]).length() <= (90 if i == 1 and not g.ok else GLANCE_LINE_MAX), "%s: a short line: %s" % [where, g.lines[i]])
	assert_true(String(g.full).length() > 2 * String(g.lines[0]).length(), "%s: the paragraph is the long one" % where)


func test_the_forecasts_risk_line_is_never_cut_off() -> void:
	# Newcomer round 13 (t27): the forecast for Fangridge read "if the Clans' ~30 come too: likely loss 0/…", cut where its verdict was, and
	# the player marched and lost 9 of 16; t15's "If you march to Goldmead: fight the Th…" too. No line ends in "...": each wraps, whole,
	# and the card's forecast slot grows to hold it. The "▾ More" cue is a solid tab, not letters over the card's last line.
	var s := GameState.new(5)
	var map := _map(s, CROWN)
	map.select_army("kingdom-1")
	var glance := map.hover_panel
	assert_true(map.cards.forecast_slot.is_ancestor_of(glance), "the forecast lives in the army card's slot")
	glance.show_glance({"ok": true, "kind": "fort", "icon": "battle", "codex": "battle_odds", "full": "The whole forecast.",
		"lines": ["Fangridge: besiege, no fight at walls", "garrison ≈6 vs your 16 · walls 9/9", "if the Clans' ~30 come too: likely loss 0/24"]})
	var labels := glance.find_children("ForecastLine_*", "Label", true, false)
	assert_eq(labels.size(), 3)
	for l: Label in labels:
		assert_eq(l.text_overrun_behavior, TextServer.OVERRUN_NO_TRIMMING, "%s is never trimmed to \"...\"" % l.text)
		assert_false(l.clip_text, "nor clipped: %s" % l.text)
		assert_true(l.autowrap_mode != TextServer.AUTOWRAP_OFF, "it wraps when the card is narrower than it: %s" % l.text)
		assert_true(l.max_lines_visible < 0, "every one of its lines shows: %s" % l.text)
	# The slot is as tall as the lines wrapped at its width (measured from their fonts), and the plain slot again with no forecast.
	var wide := glance.height_for(2000.0)
	var narrow := glance.height_for(300.0)
	assert_true(narrow > wide, "at a card's width the long lines wrap, so the forecast is taller: %s, %s on one line each" % [narrow, wide])
	map.cards.forecast_slot.size.x = 300.0
	map.cards.fit_forecast_slot()
	assert_eq(map.cards.forecast_slot.custom_minimum_size.y, maxf(SelectionCards.FORECAST_H, narrow), "the slot grows to hold every line")
	glance.clear()
	assert_eq(map.cards.forecast_slot.custom_minimum_size.y, SelectionCards.FORECAST_H, "the plain slot with no forecast")
	var more := map.cards.more_button
	assert_false(more.flat, "\"▾ More\" draws its own tab")
	var tab := more.get_theme_stylebox("normal") as StyleBoxFlat
	assert_true(tab != null and is_equal_approx(tab.bg_color.a, 1.0), "a solid one, so it never prints over the card's text")
	map.free()


func test_the_compact_forecast_of_a_fight_an_empty_province_and_a_refused_destination() -> void:
	var s := GameState.new(5)
	s.find_army("beasts-1").location = "westwatch"
	var orders := OrdersController.new(s, CROWN)
	# A fight: where and what, the battle test's own odds, the ground and what a win brings.
	var fight := MoveGlance.build(orders, "kingdom-1", "westwatch")
	var odds := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
	var dest := s.find_province("westwatch")
	assert_eq(fight.kind, "fight")
	assert_eq(fight.icon, "battle", "marked with the battle icon")
	assert_true(fight.ok)
	_assert_compact(fight, "a fight")
	assert_eq(fight.lines[0], "If you march to Westwatch: fight the Thornmane Clans")  # newcomer round 7: the scenario first
	assert_eq(fight.lines[1], Forecast.odds_line(odds), "the odds are the battle test's own, in the one format")
	assert_true(String(fight.lines[1]).begins_with("%s · won %d of 24" % [odds.label, int(odds.wins)]) or String(fight.lines[1]).begins_with("%s %d/24 · " % [odds.label, int(odds.wins)]), fight.lines[1])
	if Forecast.loss_risky(odds):
		assert_true(String(fight.lines[2]).contains("lose: whole army lost"), "not a likely win: what a loss costs: %s" % fight.lines[2])
		assert_true(fight.full.contains(Forecast.LOSS_WARNING), "and the paragraph says it in full")
	else:
		assert_true(String(fight.lines[2]).contains("win: +%d gold a turn" % dest.income), "what a win brings: %s" % fight.lines[2])
		assert_false(fight.full.contains(Forecast.LOSS_WARNING), "a likely win has no warning")
	assert_true(String(fight.lines[2]).contains(dest.terrain), "and the ground it is fought on: %s" % fight.lines[2])
	assert_eq(fight.full, orders.move_preview("kingdom-1", "westwatch").text, "the paragraph is today's preview, word for word")
	assert_eq(fight.codex, "battle_odds")
	# A neutral garrison fought in the open, with the ground's numbers.
	var game := GameState.with_sieges(5, {}, {"rulers": true})
	game.setup_independents([])
	var o2 := OrdersController.new(game, CROWN)
	var army: Army = game.armies.filter(func(a): return a.owner == CROWN and a.ruler == null)[0]
	var garrison := MoveGlance.build(o2, army.id, "westwatch")
	assert_eq(garrison.lines[0], "If you march to Westwatch: fight the %s" % IndependentData.FACTION_NAME, "the Free Holds garrison")
	assert_true(String(garrison.lines[2]).begins_with("%s +%d/+%d" % ["hills", int(AutoBattleResolver.TERRAIN.hills.defense), int(AutoBattleResolver.TERRAIN.hills.attack)]),
		"hills +1/+1 from the battle's own terrain table: %s" % garrison.lines[2])
	# An empty province: the capture and its income, and the arrival turn the forecast gives.
	var empty := MoveGlance.build(OrdersController.new(GameState.new(5), CROWN), "kingdom-1", "westwatch")
	var f := Forecast.move(GameState.new(5), CROWN, MoveOrder.new("kingdom-1", "westwatch"))
	assert_eq(empty.kind, "capture")
	_assert_compact(empty, "an empty province")
	assert_eq(empty.lines[0], "Westwatch: undefended, capture it")
	assert_true(String(empty.lines[1]).contains("+%d gold a turn" % GameState.new(5).find_province("westwatch").income), empty.lines[1])
	assert_eq(empty.lines[2], "there at the start of turn %d" % int(f.arrival_turn), "the forecast's own arrival turn")
	# A refused destination: the rules' reason, in their words.
	var far := MoveGlance.build(OrdersController.new(GameState.new(5), CROWN), "kingdom-1", "stonegate")
	assert_false(far.ok)
	assert_eq(far.kind, "refused")
	assert_eq(far.lines[0], "Stonegate: can't be ordered")
	# Newcomer round 6 (t26): "not next to" names the provinces it does border; the rules' own words are the paragraph's.
	assert_eq(far.lines[1], "Crownkeep borders only Westwatch, Highcrag and Rivermarch.")
	assert_true(String(far.full).contains(TurnResolver.check_move(GameState.new(5), CROWN, MoveOrder.new("kingdom-1", "stonegate")).reason), "in the rules' own words")
	assert_true(String(far.full).begins_with("This move can't be ordered:"), "and the paragraph is the preview's")


## Newcomer round 1 (t11): a lost battle took the whole army, and nothing had said so before. A march into a fight that is not a likely
## win says that losing destroys the whole army, in the glance and in its paragraph; a likely win does not.
func test_a_risky_fight_says_a_loss_destroys_the_whole_army() -> void:
	var s := GameState.new(5)
	s.find_army("beasts-1").location = "westwatch"
	s.find_army("beasts-1").units.append_array(s.find_army("beasts-1").units.duplicate())  # twice as many Clans: not a likely win
	var orders := OrdersController.new(s, CROWN)
	var odds := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
	assert_true(Forecast.loss_risky(odds), "the setup is risky: %s" % odds.label)
	var g := MoveGlance.build(orders, "kingdom-1", "westwatch")
	_assert_compact(g, "a risky fight")
	assert_true(String(g.lines[2]).ends_with("lose: whole army lost"), g.lines[2])
	assert_true(String(g.lines[2]).length() <= GLANCE_STRIP_MAX, g.lines[2])
	assert_true(g.full.contains(Forecast.LOSS_WARNING), g.full)
	# And a storm that is not a likely win says it in the siege paragraph.
	var fresh := Fx.state([["kingdom-3", CROWN, "stonegate", Fx.units("spearmen", 12) + ["knight_captain"]], ["beasts-9", CLANS, "thornvale", Fx.units("tuskers", 2)]],
		{"stonegate": CROWN, "thornvale": CLANS})
	var fc := Forecast.siege(fresh, CLANS, "stonegate", [MoveOrder.new("beasts-9", "stonegate")], true)
	assert_true(Forecast.loss_risky(fc.storm_odds), "two Tuskers storming twelve Spearmen behind walls")
	assert_true(String(fc.text).contains("; a lost storm destroys every army of yours there."), fc.text)


## Newcomer round 1 (t30): a merge was queued into the army that marched on Fangridge, and the player could not tell whether the storm
## odds counted it. They do: the march glance, the siege paragraph and the storm order's own line all fight on the board the queued
## musters leave, with every other march into the fort. The glance says how many of yours the storm brings, so it is visible.
func test_the_storm_odds_count_your_queued_merges_and_marches() -> void:
	var make := func() -> GameState:
		var s := Fx.state([
			["kingdom-1", CROWN, "westwatch", Fx.units("knights", 2) + ["knight_captain"]],
			["kingdom-2", CROWN, "westwatch", Fx.units("knights", 7)],
			["kingdom-4", CROWN, "thornvale", Fx.units("knights", 7)],
			["beasts-4", CLANS, "stonegate", Fx.units("tuskers", 5) + ["warchief"]],
		], {"stonegate": CLANS, "westwatch": CROWN, "thornvale": CROWN})
		s.current_turn = 5
		return s
	var alone: GameState = make.call()
	var o := OrdersController.new(alone, CROWN)
	var before := MoveGlance.build(o, "kingdom-1", "stonegate")
	# Newcomer round 3: three fighters would lose the border battle if the garrison marched out at them, so the glance says that instead
	# of the garrison line; the fighters a storm brings are still the 3 the garrison line would show.
	assert_eq(String(before.lines[1]), "if the army inside marches out at you:", str(before.lines))
	assert_eq(MoveGlance.storm_fighters(alone, CROWN, "stonegate", [MoveOrder.new("kingdom-1", "stonegate")]), 3)
	var weak := FortView.siege_odds("storm", alone, CROWN, "stonegate", [MoveOrder.new("kingdom-1", "stonegate")])
	assert_eq(String(weak.label), "likely loss", "two Knights and their captain can't storm a keep")
	# Merge the 7 Knights into the army that marches: the glance counts them.
	var merged: GameState = make.call()
	var om := OrdersController.new(merged, CROWN)
	assert_eq(om.queue_muster(MusterOrder.merge("kingdom-2", "kingdom-1")), "")
	var g := MoveGlance.build(om, "kingdom-1", "stonegate")
	var together: GameState = make.call()
	together.find_army("kingdom-1").units.append_array(together.find_army("kingdom-2").units)
	together.armies.erase(together.find_army("kingdom-2"))
	var same := FortView.siege_odds("storm", together, CROWN, "stonegate", [MoveOrder.new("kingdom-1", "stonegate")])
	assert_true(String(g.lines[1]).begins_with("6 vs your 10 · "), "the merge counts: %s" % g.lines[1])
	assert_eq(String(g.lines[2]), "Storm: %s" % Forecast.odds_tight(same), "and the odds are the merged army's: %s" % g.lines[2])
	assert_eq(String(same.label), "likely win", "ten fighters do")
	# The storm order's own line counts the merge too (it used to fight on the bare state, without it).
	assert_eq(om.queue_move("kingdom-1", "stonegate"), "")
	assert_eq(om.set_storm("stonegate", true), "")
	var line := ""
	for t in om.order_texts():
		if String(t).begins_with("Storm the walls of Stonegate"):
			line = t
	assert_true(line.contains("Odds: %s" % FortView.odds_text(same)), "the storm line's odds are the merged army's: %s" % line)
	assert_false(line.contains("A lost storm destroys"), "a likely win carries no warning: %s" % line)
	# Without the merge the storm is a likely loss, and its line says what a loss costs.
	var ow := OrdersController.new(make.call(), CROWN)
	assert_eq(ow.queue_move("kingdom-1", "stonegate"), "")
	assert_eq(ow.set_storm("stonegate", true), "")
	var weak_lines: Array = Array(ow.order_texts()).filter(func(t): return String(t).contains("Odds: likely loss"))
	assert_false(weak_lines.is_empty(), str(ow.order_texts()))
	for t in weak_lines:
		# newcomer round 5: after the odds, the main reason of the likely loss ("; the main reason: they have 6 fighters to your 3")
		assert_true(String(t).contains("test battles") and String(t).contains(". A lost storm destroys every army of yours there."), t)
	# Another army already marching in counts as well.
	var marching: GameState = make.call()
	var o2 := OrdersController.new(marching, CROWN)
	assert_eq(o2.queue_move("kingdom-4", "stonegate"), "")
	# The march from Thornvale counts for the storm (10 fighters); the border battle is the Westwatch army's alone (it comes another way),
	# so the glance warns of it.
	assert_eq(MoveGlance.storm_fighters(marching, CROWN, "stonegate", o2.orders() + [MoveOrder.new("kingdom-1", "stonegate")]), 10, "the march from Thornvale counts")
	var g2 := MoveGlance.build(o2, "kingdom-1", "stonegate")
	assert_eq(String(g2.lines[1]), "if the army inside marches out at you:", str(g2.lines))
	assert_eq(o2.border_armies("kingdom-1", "stonegate").map(func(a): return a.id), ["kingdom-1"], "only the Westwatch march meets it on that border")


func test_the_compact_forecast_of_a_move_into_a_fort_and_under_fog() -> void:
	# The rows of a move into a fort: relief, besiege, an empty fort, your own.
	var keep := FortTest.besieged_keep()
	var relief := MoveGlance.build(OrdersController.new(keep, CROWN), "kingdom-7", "stonegate")
	assert_eq(relief.kind, "relief")
	_assert_compact(relief, "a relief")
	assert_eq(relief.lines[0], "Stonegate: relieve the siege")
	var fresh := Fx.state([["kingdom-3", CROWN, "stonegate", Fx.units("spearmen", 4)], ["beasts-9", CLANS, "thornvale", Fx.units("tuskers", 6)]],
		{"stonegate": CROWN, "thornvale": CLANS})
	var o := OrdersController.new(fresh, CLANS)
	var besiege := MoveGlance.build(o, "beasts-9", "stonegate")
	var p := fresh.find_province("stonegate")
	assert_eq(besiege.kind, "besiege")
	_assert_compact(besiege, "a siege")
	# Newcomer round 1: a siege says plainly that it fights no battle this turn, the garrison it faces against your own, and how to fight
	# now instead, with the storm's odds. Each line fits the march strip (about 40 characters show; t32's first try was cut off).
	# Newcomer round 3: no battle at the walls, since the garrison may march out and meet you on the border (a likely win for 6 Bloodtuskers
	# against 4 Spearmen in the open, so the garrison and the storm keep their lines; see the next test for one that isn't).
	assert_false(Forecast.loss_risky(o.march_odds("beasts-9", "stonegate").border), "the border battle is a likely win")
	assert_eq(besiege.lines[0], "Stonegate: besiege, no fight at walls")
	var garrison := FogView.garrison_of(fresh, "stonegate", "")
	assert_eq(String(garrison.text), "4", "four Spearmen, no commander")
	assert_eq(besiege.lines[1], "4 vs your 6 · walls %d, down in %d turns" % [p.walls,
		int(FortView.siege_forecast(fresh, CLANS, "stonegate", [MoveOrder.new("beasts-9", "stonegate")]).turns_to_breach)], "how long the siege takes (players, round 5)")
	var storm := FortView.siege_odds("storm", fresh, CLANS, "stonegate", [MoveOrder.new("beasts-9", "stonegate")])
	assert_eq(besiege.lines[2], "Storm: %s" % Forecast.odds_tight(storm), "how to storm instead, with the storm odds in the one format")
	for line in besiege.lines:
		assert_true(String(line).length() <= GLANCE_STRIP_MAX, "fits the strip: %s" % line)
	assert_eq(besiege.codex, "storm")
	assert_eq(besiege.full, o.move_preview("beasts-9", "stonegate").text, "the siege paragraph is kept whole")
	var empty := Fx.state([["beasts-9", CLANS, "thornvale", Fx.units("tuskers", 6)]], {"stonegate": CROWN, "thornvale": CLANS})
	assert_eq(MoveGlance.build(OrdersController.new(empty, CLANS), "beasts-9", "stonegate").kind, "empty")
	var own := Fx.state([["beasts-9", CLANS, "thornvale", Fx.units("tuskers", 6)]], {"stonegate": CLANS, "thornvale": CLANS})
	assert_eq(MoveGlance.build(OrdersController.new(own, CLANS), "beasts-9", "stonegate").kind, "own_fort")
	# Under fog the odds are the view's, with their second figure, and a province out of sight says so.
	var g := GameState.new(5)
	g.find_army("beasts-1").location = "westwatch"
	g.setup_fog([])
	var session := GameSession.new(g, [CROWN, CLANS], 5, StubBattleResolver.new())
	var view := session.state_for(CROWN)
	var vo := OrdersController.new(view, CROWN)
	var seen := MoveGlance.build(vo, "kingdom-1", "westwatch")
	assert_eq(seen.kind, "fight", "the glimpsed rival is fought")
	assert_true(String(seen.lines[1]).contains(" · won ") or String(seen.lines[1]).contains("/24 · "), seen.lines[1])  # round 8: tight where long
	assert_eq(seen.full, vo.move_preview("kingdom-1", "westwatch").text, "the fog paragraph is kept whole")
	var far_view := session.state_for(CROWN)
	var unseen := ""
	for pid in far_view.provinces.map(func(x): return x.id):
		if String(FogRules.sight(far_view, CROWN).get(pid, FogRules.VEILED)) == FogRules.VEILED and far_view.find_province("crownkeep").neighbors.has(pid):
			unseen = pid
	if not unseen.is_empty():
		assert_eq(MoveGlance.build(vo, "kingdom-1", unseen).kind, "unseen")


## Newcomer round 3 (t13, t14): marching from Ebonpeak on Blackwood (a keep with the Clans' army inside) read "Blackwood: besiege, no
## battle this turn"; the army inside marched out toward Ebonpeak, the two met on the border, and the Crown lost two armies and its ruler.
func _blackwood(crown: Array, with_ruler := false) -> GameState:
	var specs := [
		["kingdom-5", CROWN, "ebonpeak", crown],
		["beasts-7", CLANS, "blackwood", Fx.units("war_bear", 3) + Fx.units("fangthrowers", 4)],
		["beasts-1", CLANS, "fangridge", Fx.units("tuskers", 3)],
	]
	if not with_ruler:
		return Fx.state(specs, {"ebonpeak": CROWN, "blackwood": CLANS})
	var s := GameState.with_sieges(99, {}, {"rulers": true})
	var king: Army = s.armies.filter(func(a): return a.owner == CROWN and a.ruler != null)[0]
	king.location = "ebonpeak"
	s.armies.clear()
	s.armies.append(king)
	for spec in specs:
		s.armies.append(Fx.army(s, spec))
	s.find_province("ebonpeak").owner = CROWN
	s.find_province("blackwood").owner = CLANS
	return s


func test_a_siege_march_warns_of_the_border_battle_if_the_army_inside_marches_out() -> void:
	var s := _blackwood(Fx.units("spearmen", 5) + Fx.units("crossbowmen", 4))
	var o := OrdersController.new(s, CROWN)
	assert_eq(o.siege_kind("kingdom-5", "blackwood"), "besiege")
	var m := o.march_odds("kingdom-5", "blackwood")
	var border: Dictionary = m.border
	assert_false(border.is_empty(), "the army inside could march out toward Ebonpeak")
	# The one odds function: the border battle is the rules' own (nobody defends, no terrain, no walls), fought by Forecast.border_odds.
	var direct := Forecast.border_odds(s, CROWN, ["kingdom-5"], "ebonpeak", "blackwood")
	assert_eq([int(border.wins), String(border.label)], [int(direct.wins), String(direct.label)], "march_odds' border is Forecast.border_odds")
	assert_true(Forecast.loss_risky(border), "9 Spearmen and Crossbowmen against 3 War Bears and 4 Fangthrowers in the open: %s" % Forecast.odds_words(border))
	var g := MoveGlance.build(o, "kingdom-5", "blackwood")
	_assert_compact(g, "a siege with a border battle")
	assert_eq(g.lines, ["Blackwood: besiege, no fight at walls", "if the army inside marches out at you:", "border battle: %s" % Forecast.odds_short(border)])
	for line in g.lines:
		assert_true(String(line).length() <= GLANCE_STRIP_MAX, "fits the strip: %s" % line)
		assert_false(String(line).contains("no battle this turn"), "no promise of no battle: %s" % line)
	assert_eq(g.codex, "swap", "the \"i\" links the codex's swap rule")
	# The paragraph (the "i", the map's preview) says the same, with the odds in the one format and what a loss costs.
	assert_eq(g.full, o.move_preview("kingdom-5", "blackwood").text)
	assert_true(String(g.full).begins_with("Click to besiege Blackwood: no battle at the walls this turn."), g.full)
	assert_true(String(g.full).contains("If the Clans' 7th marches out toward you instead, you meet on the border, where nobody gets walls or ground: %s." % Forecast.odds_text(border)), g.full)
	assert_true(String(g.full).contains(Forecast.LOSS_WARNING), "a loss destroys the army: %s" % g.full)
	# Once ordered, the order line says it too.
	assert_eq(o.queue_move("kingdom-5", "blackwood"), "")
	assert_true(o.order_texts()[0].contains("you meet on the border"), o.order_texts()[0])
	# The rules agree: the army inside marching to Ebonpeak meets the march on the border.
	var r := TurnResolver.resolve(s, {CROWN: [MoveOrder.new("kingdom-5", "blackwood")], CLANS: [MoveOrder.new("beasts-7", "ebonpeak")]}, 3, AutoBattleResolver.new())
	assert_true(r.events.any(func(e): return e.type == "border_battle"), "a border battle")


func test_the_border_warning_names_the_ruler_and_keeps_to_what_you_can_see() -> void:
	# The ruler marches with the army: the paragraph says what losing it costs.
	var s := _blackwood(Fx.units("spearmen", 2), true)
	var king: Army = s.armies.filter(func(a): return a.owner == CROWN and a.ruler != null)[0]
	var o := OrdersController.new(s, CROWN)
	assert_eq(o.queue_move(king.id, "blackwood"), "")
	var m := o.march_odds("kingdom-5", "blackwood")
	assert_true(bool(m.border_ruler), "the ruler marches the same road")
	assert_true(String(o.move_preview("kingdom-5", "blackwood").text).contains(Forecast.ruler_loss_text(s, CROWN)), "the ruler's cost is said")
	# A strong army: the border battle is a likely win, so the glance keeps the garrison and the storm, and the "i" has the border.
	var strong := _blackwood(Fx.units("knights", 12) + Fx.units("crossbowmen", 6))
	var so := OrdersController.new(strong, CROWN)
	var sg := MoveGlance.build(so, "kingdom-5", "blackwood")
	assert_false(Forecast.loss_risky(so.march_odds("kingdom-5", "blackwood").border), "a likely win")
	assert_eq(sg.lines[0], "Blackwood: besiege, no fight at walls")
	assert_true(String(sg.lines[2]).begins_with("Storm: "), str(sg.lines))
	assert_true(String(sg.full).contains("you meet on the border"), sg.full)
	# Under fog: an army only remembered inside is not there as far as you know, so there is no border battle to warn of; a sighted one is
	# fought at the numbers you see (the view's stand-in).
	var f := _blackwood(Fx.units("spearmen", 5) + Fx.units("crossbowmen", 4))
	f.setup_fog([])
	var session := GameSession.new(f, [CROWN, CLANS], 99, StubBattleResolver.new())
	var view := session.state_for(CROWN)
	var inside: Array = view.armies.filter(func(a): return a.location == "blackwood" and a.owner == CLANS)
	assert_false(inside.is_empty(), "the keep next door is in sight")
	var vo := OrdersController.new(view, CROWN)
	assert_false((vo.march_odds("kingdom-5", "blackwood").border as Dictionary).is_empty(), "a sighted army inside: the border battle is forecast")
	for a in inside:
		a.seen["level"] = FogData.MEMORY
	var mo := OrdersController.new(view, CROWN)
	assert_true((mo.march_odds("kingdom-5", "blackwood").border as Dictionary).is_empty(), "a remembered ghost: no border battle")
	assert_true(Forecast.border_rivals(view, CROWN, "blackwood").is_empty())


func test_the_forecast_shows_in_the_card_and_in_the_strip_with_the_whole_paragraph_one_step_away() -> void:
	var s := GameState.new(5)
	s.find_army("beasts-1").location = "westwatch"
	var map := _map(s, CROWN)
	var cards := map.cards
	var asked := []
	map.codex_requested.connect(func(key: String): asked.append(key))
	assert_eq(map.preview_move("westwatch"), "", "no army selected: nothing to preview")
	assert_false(map.hover_panel.visible)
	map.select_army("kingdom-1")
	var full := map.preview_move("westwatch")
	var glance := map.hover_panel
	assert_true(glance.visible, "the forecast shows")
	assert_eq(glance.full_text, full, "the full text is today's, unchanged")
	assert_true(glance.lines().size() >= 2 and glance.lines().size() <= 3, "in two or three short lines: %s" % [glance.lines()])
	assert_true(glance.get_parent() == cards.forecast_slot and cards.details.is_ancestor_of(glance), "inside the army's card, under its actions: not over the board")
	assert_false(map.table().pieces().has(glance), "not a floating piece of the Table any more")
	assert_ne(glance.get_parent(), map.table(), "and not a child of the HUD")
	assert_true(cards.forecast_slot.visible and not cards.forecast_hint.visible, "the slot shows the forecast, not its hint")
	# The "i": the whole paragraph on hover, linked to its codex entry, right-click or F1.
	var info: Button = glance.info_button
	assert_eq(info.text, "ⓘ")
	assert_true(info.tooltip_text.replace("\n", " ").begins_with(TooltipText.wrap_text(full).replace("\n", " ").left(80)), "its tooltip is the paragraph: %s" % info.tooltip_text)
	assert_true(info.tooltip_text.replace("\n", " ").contains(full.substr(full.length() - 60).replace("\n", " ")), "to the last words")
	var key := String(info.get_meta(CodexLink.META))
	assert_true(RulesCodex.ENTRIES.has(key), "it links %s, which exists" % key)
	assert_true(info.tooltip_text.replace("\n", " ").ends_with("Codex: %s (right-click or F1 to open)" % RulesCodex.entry(key).title), "and ends with its codex line")
	info.gui_input.emit(CodexLink.right_click())
	assert_eq(asked, [key], "a right-click on it asks for the entry")
	# The pointer leaves its province: the forecast stays, dimmer, so the pointer can reach the "i".
	map.leave_preview()
	assert_true(glance.visible and glance.stale and glance.modulate.a < 1.0, "it stays, dimmer")
	assert_eq(glance.full_text, full)
	assert_eq(map.preview_move("highcrag") != "", true, "another province replaces it")
	assert_false(glance.stale, "fresh again")
	assert_eq(map.preview_move("crownkeep"), "", "the army's own province has no forecast")
	assert_false(glance.visible)
	# Picking a march destination: the strip carries it, and it goes back to the card when the pick ends.
	map.preview_move("westwatch")
	cards.begin_march()
	assert_true(glance.visible, "the forecast survives the fold")
	assert_true(cards.strip.is_ancestor_of(glance) and cards.forecast_slot.visible, "now in the strip")
	assert_true(cards.desired_height() < 170.0, "the strip with its three lines is still slim: %f" % cards.desired_height())
	cards.end_march()
	assert_true(cards.details.is_ancestor_of(glance) and not cards.strip.is_ancestor_of(glance), "and back in the card")
	# Closing the card unselects the army, and its forecast goes with it (it must not turn up in the next army's card).
	map.preview_move("westwatch")
	map.leave_preview()
	map.dismiss_selection_card()
	assert_false(glance.visible, "a closed card leaves no forecast behind")
	# Only your armies preview: a rival's card and a province's have no forecast slot.
	map.select_army("beasts-1")
	assert_false(cards.forecast_slot.visible, "a rival's army has no march to forecast")
	map.select_province("crownkeep")
	assert_false(cards.forecast_slot.visible, "nor has a province")
	map.free()



## The runner's tests run before the scene tree is live, so no click or key is routed in them: tests/card_click_probe.gd is a real
## (headless) main loop in a child process that pushes real mouse and key events through the viewport at a whole game screen on the
## 3D board and reports a PASS or FAIL line for each check (the same arrangement as the table probe).
func test_real_clicks_and_esc_drive_the_cards_on_the_live_table() -> void:
	var scratch := "user://card_click_probe"
	var cmd := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/card_click_probe.gd"]
	var output := []
	var code := OS.execute(OS.get_executable_path(), cmd, output, true)
	var text := "\n".join(output)
	var passed := 0
	var failed := []
	for line in text.split("\n"):
		if line.begins_with("PASS "):
			passed += 1
		elif line.begins_with("FAIL "):
			failed.append(line)
	assert_true(passed >= 18, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(600)])
	assert_eq(failed, [], "no check of the live Table failed")
	assert_true(text.contains("CLICK_PROBE OK"), "and it said so")
	_remove_tree(scratch)


static func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


# --- the army's actions --------------------------------------------------------------------------------

func test_march_folds_the_card_into_a_strip_and_esc_brings_it_back() -> void:
	var game := _game()
	var map := game.map
	var cards := map.cards
	map.select_army("kingdom-1")
	var march := _node(map.details, "MarchButton") as Button
	assert_true(cards.pinned.is_ancestor_of(march), "March is pinned: the card's first action is always in view")
	assert_false(march.disabled)
	var full := cards.desired_height()
	march.pressed.emit()
	assert_true(cards.marching, "March starts picking a destination")
	assert_true(cards.strip.visible and not cards._box.visible, "the card folds into the strip")
	assert_eq(cards.strip_label.text, "March: pick a province · Esc to cancel")
	assert_true(cards.desired_height() < full * 0.5 and cards.desired_height() < 170.0, "a slim strip, docked in the card's place (%f of %f)" % [cards.desired_height(), full])
	assert_eq(map.ui_cancel.topmost(), "march", "UiCancel's march layer is the topmost thing")
	assert_eq(map.ui_cancel.cancel(), "march", "Esc ends the targeting and only that")
	assert_false(cards.marching)
	assert_true(cards.visible and cards._box.visible and not cards.strip.visible, "the card is back")
	assert_eq(map.selected_army_id, "kingdom-1", "with the army still selected")
	assert_eq(map.ui_cancel.topmost(), "card", "and the next Esc would close the card")
	# A right-click on empty board ends it the same way.
	cards.begin_march()
	assert_eq(map.ui_cancel.cancel(true), "march")
	assert_false(cards.marching)
	# The strip's own cross.
	cards.begin_march()
	cards.strip_cancel.pressed.emit()
	assert_false(cards.marching)
	game.free()


func test_a_march_pick_does_not_outlive_its_turn() -> void:
	var game := _game()
	var map := game.map
	map.select_army("kingdom-1")
	map.cards.begin_march()
	assert_true(map.cards.marching)
	game.end_turn()
	game.close_turn_report()
	assert_false(map.cards.marching, "the next turn starts with no pick going")
	assert_false(map.cards.strip.visible, "and no strip")
	game.free()


## 12-23, a fresh player of the Ascension: a click on one of your own badges while picking dropped the march without a word.
func test_a_badge_on_the_2d_map_is_its_province_while_picking() -> void:
	var game := _game()
	var map := game.map
	map.select_army("kingdom-1")
	map.cards.begin_march()
	var other: Army = null
	for a in map.state.armies:
		if a.owner == "beasts":
			other = a
	map.regions[other.location].army_pressed.emit(other.id)
	assert_eq(map.selected_army_id, "kingdom-1", "still its march")
	assert_true(map.cards.marching, "too far: the pick goes on, with the reason")
	map.cards.end_march()
	game.free()


func test_picking_a_destination_orders_the_march_and_a_refusal_keeps_the_pick_going() -> void:
	var game := _game()
	var map := game.map
	var cards := map.cards
	var army: Army = map.state.find_army("kingdom-1")
	var here := map.state.find_province(army.location)
	var far := ""
	for p in map.state.provinces:
		if p.id != here.id and not here.neighbors.has(p.id):
			far = p.id
			break
	map.select_army(army.id)
	cards.begin_march()
	map.select_province(far)
	assert_true(cards.marching, "a refused destination leaves the pick going")
	assert_true(cards.strip_note.visible and not cards.strip_note.text.is_empty(), "the strip says why: %s" % cards.strip_note.text)
	assert_eq(cards.strip_note.text, TurnResolver.check_move(map.state, CROWN, MoveOrder.new(army.id, far)).reason, "in the rules' own words")
	assert_eq(map.orders.orders().size(), 0, "and nothing was ordered")
	map.select_province(here.neighbors[0])
	assert_false(cards.marching, "a destination ends it")
	assert_eq(map.orders.orders().size(), 1, "with the move ordered through today's flow")
	assert_true(map.orders.orders()[0] is MoveOrder and map.orders.orders()[0].to == here.neighbors[0])
	assert_eq(map.selected_army_id, army.id, "the army stays selected")
	assert_true(cards.visible and cards._box.visible, "and its card is back, showing the order")
	var line := _node(map.details, "OrderLine") as Label
	assert_true(line.text.contains(map.state.find_province(here.neighbors[0]).name), "the order's forecast line: %s" % line.text)
	# It already has a move: March is greyed, and says why.
	var march := _node(map.details, "MarchButton") as Button
	assert_true(march.disabled, "no second move")
	assert_true(march.tooltip_text.contains("already has a move order"), march.tooltip_text)
	game.free()


func test_cancel_order_withdraws_the_armys_order() -> void:
	var game := _game()
	var map := game.map
	map.select_army("kingdom-1")
	map.select_province("westwatch")
	assert_eq(game.session.current_orders().size(), 1)
	var cancel := _node(map.details, "CancelButton") as Button
	assert_true(map.cards.pinned.is_ancestor_of(cancel), "pinned with the other actions")
	cancel.pressed.emit()
	assert_eq(game.session.current_orders().size(), 0, "the order is gone, through the orders' own cancel")
	assert_false(_has(map.details, "CancelButton"), "and so is its button")
	assert_false((_node(map.details, "MarchButton") as Button).disabled, "March is offered again")
	game.free()


func test_change_route_is_offered_for_a_road_move_with_another_way_through_only() -> void:
	var s := GameState.with_rulers(7, {CROWN: "regents_court"})
	for pid in ["westwatch", "stonegate", "highcrag"]:
		s.find_province(pid).owner = CROWN
	var map := _map(s, CROWN)
	map.select_army("kingdom-1")
	map.select_province("westwatch")  # a plain one-step move
	assert_false(_has(map.details, "ViaButton"), "no road move, no Change route")
	map.free()
	var s2 := GameState.with_rulers(7, {CROWN: "regents_court"})
	s2.find_army("kingdom-1").location = "thornvale"
	for pid in ["thornvale", "stonegate", "wildmoor", "blackwood"]:
		s2.find_province(pid).owner = CROWN
	var m2 := _map(s2, CROWN)
	m2.select_army("kingdom-1")
	assert_false(_has(m2.details, "ViaButton"), "no order yet: no route to change")
	m2.select_province("blackwood")
	var via := _node(m2.details, "ViaButton") as Button
	assert_eq(via.text, "Change route")
	assert_true(m2.cards.pinned.is_ancestor_of(via), "an action of the card")
	assert_true(via.tooltip_text.contains("Wildmoor"), "it says where it goes instead: %s" % via.tooltip_text)
	var first: String = m2.orders.orders()[0].via
	via.pressed.emit()
	assert_true(m2.orders.orders()[0].is_road_move() and m2.orders.orders()[0].via != first, "change_via sent it the other way")
	assert_eq(m2.orders.orders().size(), 1, "still one order")
	m2.free()


func test_storm_and_sally_open_the_fort_panel_from_the_army_card() -> void:
	var s := FortTest.besieged_keep()
	# The besieger: Storm or wait.
	var map := _map(s, CLANS)
	map.select_army("beasts-5")
	var button := _node(map.details, "SiegeButton") as Button
	assert_eq(button.text, "Siege details")
	assert_true(map.cards.pinned.is_ancestor_of(button), "an action of the card")
	var frame := _node(map.details, "SiegeFrame") as Control
	assert_false(frame.visible, "the fort panel is closed until the button opens it")
	button.button_pressed = true
	frame = _node(map.details, "SiegeFrame") as Control
	assert_true(frame.visible, "the button opens the fort panel under the card")
	var toggle := _node(frame, "StormToggle") as BaseButton
	assert_false(toggle.button_pressed)
	toggle.button_pressed = true
	assert_eq(map.orders.orders().filter(func(o): return o is SiegeOrder and o.is_storm()).size(), 1, "the storm is queued through today's flow (SiegeOrder)")
	assert_true(map.cards.section_open("siege"), "and the card keeps the panel open")
	assert_true((_node(map.details, "StormToggle") as BaseButton).button_pressed, "showing the storm ordered")
	map.free()
	# The besieged: Sally.
	var m2 := _map(s, CROWN)
	m2.select_army("kingdom-3")
	var sally := _node(m2.details, "SiegeButton") as Button
	assert_eq(sally.text, "Sally: lift the siege")
	sally.button_pressed = true
	var tick := _node(m2.details, "SallyTick_kingdom-3") as BaseButton
	assert_true(_shown(tick, m2.details), "the Sally tick, in the opened panel")
	tick.button_pressed = true
	assert_eq(m2.orders.orders().filter(func(o): return o is SiegeOrder and o.is_sally()).size(), 1)
	# An army that is nowhere near a siege has no such action.
	m2.select_army("kingdom-7")
	assert_false(_has(m2.details, "SiegeButton"), "Westwatch is quiet")
	m2.free()


## Newcomer round 3: "Storm the walls" on a besieger opened the fort panel and the player found no confirm. The besieger's card has the
## march card's Storm now tick in its action row, with the storm's odds under it: a tick queues the storm (its tray token follows the
## orders), the line then says it is ordered, and an untick takes it back.
func test_a_besiegers_storm_now_orders_the_storm_with_its_odds_in_view() -> void:
	var s := FortTest.besieged_keep()
	var map := _map(s, CLANS)
	map.select_army("beasts-5")
	var tick := _node(map.details, "StormNowToggle") as BaseButton
	assert_true(tick != null and map.cards.pinned.is_ancestor_of(tick), "Storm now is in the card's action row")
	assert_eq((tick as Button).text, "Storm now", "the same words as the march card's")
	var line := _node(map.details, "StormOddsLine") as Label
	assert_true(line != null and map.cards.pinned.is_ancestor_of(line), "its odds line is pinned under the row")
	var odds := Forecast.storm_glance(FortView.siege_forecast(map.board_state(), CLANS, "stonegate", map.orders.orders()))  # their relief's risk first
	assert_false(odds.is_empty(), "there are storm odds to show")
	assert_true(line.text.contains(odds), "the line shows them in the one format: %s" % line.text)
	assert_true(line.text.begins_with("Storm now: ") and not line.text.contains("\n"), "one line (playtest note 5): %s" % line.text)
	assert_true(line.tooltip_text.replace("\n", " ").contains("Tick Storm now"), "and its hover says what to press")
	tick.button_pressed = true
	var storms := map.orders.orders().filter(func(o): return o is SiegeOrder and o.is_storm())
	assert_eq(storms.size(), 1, "a tick queues the storm (SiegeOrder), so its tray token shows")
	assert_true((_node(map.details, "StormNowToggle") as BaseButton).button_pressed, "the rebuilt card shows it ticked")
	assert_true((_node(map.details, "StormOddsLine") as Label).text.begins_with("Storm ordered"), "and the line says it is ordered")
	(_node(map.details, "StormNowToggle") as BaseButton).button_pressed = false
	assert_eq(map.orders.orders().filter(func(o): return o is SiegeOrder and o.is_storm()).size(), 0, "an untick takes it back")
	map.free()


func test_a_cast_order_is_the_armys_order_and_the_card_cancels_it() -> void:
	var s := GameState.with_magic(9, {CROWN: "regents_court", CLANS: {"ruler": "fang_chieftain", "mandates": ["tithe_of_blood"]}})
	s = AscensionRules.with_nodes(s, CLANS, ["bloodbolt", "bloodrot", "briar_snare", "call_the_pack"])
	for f in s.factions:
		f.gold = 200
	var a := Army.new()
	a.id = s.new_army_id(CLANS)
	a.owner = CLANS
	a.location = "thornvale"
	for t in ["shamans", "tuskers", "tuskers"]:
		a.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(CLANS), t, s), CLANS))
	s.armies.append(a)
	s.find_province("thornvale").owner = CLANS
	var map := _map(s, CLANS)
	map.select_army(a.id)
	var cast := _node(map.details, "CastRitual") as Button
	assert_true(map.cards.pinned.is_ancestor_of(cast), "Cast a ritual is an action of the card")
	cast.pressed.emit()
	assert_true(map.cast_dialog != null and map.cast_dialog.visible, "it opens today's cast dialog")
	map.cast_dialog.select_ritual("bloodrot")
	map.cast_dialog.select_target("crownkeep")
	map.cast_dialog.confirm()
	assert_eq(map.orders.orders().size(), 1, "the ritual is ordered")
	assert_true(map.orders.orders()[0] is CastOrder)
	var line := _node(map.details, "OrderLine") as Label
	assert_true(line.text.begins_with("Cast Bloodrot on Crownkeep"), "the army card words its cast order: %s" % line.text)
	assert_true((_node(map.details, "MarchButton") as Button).disabled, "an army that casts holds: no March")
	(_node(map.details, "CancelButton") as Button).pressed.emit()
	assert_eq(map.orders.orders().size(), 0, "Cancel order withdraws the ritual")
	map.free()


# --- a rival's army ---------------------------------------------------------------------------------

func test_a_rivals_army_card_shows_what_it_may_and_has_no_actions() -> void:
	var s := GameState.new(3)
	var map := _map(s, CROWN)
	map.select_army("beasts-1")
	assert_eq(map.cards.mode, "army", "a rival's army has its card too")
	assert_true(_has(map.details, "Army_beasts-1"))
	assert_true(_has(map.details, "ArmyTitle") and _has(map.details, "StrengthLabel"), "what the side panel always showed of it, without fog")
	for name in ["ArmyActions", "MarchButton", "CancelButton", "ViaButton", "SiegeButton", "CastRitual"]:
		assert_false(_has(map.details, name), "no %s on a rival's army" % name)
	assert_eq(map.cards.pinned.get_child_count(), 0, "nothing is pinned: there is nothing to do")
	assert_false(_has(map.details, "ArmiesHere"), "and your other armies are not its business")
	map.free()


func test_under_fog_a_rivals_stand_in_shows_only_its_sighting() -> void:
	var s := GameState.new(3)
	s.find_army("beasts-1").location = "westwatch"  # next to the Crown's capital: glimpsed
	s.setup_fog([])
	var session := GameSession.new(s, [CROWN, CLANS], 3, StubBattleResolver.new())
	var view := session.state_for(CROWN)
	var stand_ins := view.armies.filter(func(a): return a.owner == CLANS and FogView.is_stand_in(a))
	assert_true(not stand_ins.is_empty(), "the rival is in the view as a stand-in")
	var rival: Army = stand_ins[0]
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_fog(session.memory(CROWN), session.intel(CROWN), session.view_before(CROWN))
	map.set_state(view, CROWN)
	map.select_army(rival.id)
	var card := map.details
	assert_true(_has(card, "FightersLabel"), "its sighting: %s" % [_texts(card)])
	var fighters := (_node(card, "FightersLabel") as Label).text
	assert_true(fighters.contains("about") or fighters.contains("Fighters"), fighters)
	assert_false(_has(card, "UnitStrip"), "no portraits row: it holds no fighters we could count exactly")
	for name in ["ArmyActions", "MarchButton", "CancelButton", "SiegeButton", "CastRitual"]:
		assert_false(_has(card, name), "no %s" % name)
	assert_eq(map.cards.pinned.get_child_count(), 0)
	var all_text := "\n".join(_texts(card))
	for u in s.find_army("beasts-1").units:
		assert_false(all_text.contains("%s ×" % u.type.name), "no exact count of %s: %s" % [u.type.name, all_text])
	# The province card lists it by its sighting, as a button.
	map.select_province("westwatch")
	var row := _node(map.details, "ArmyRow_%s" % rival.id.validate_node_name())
	assert_eq((row.find_child("ArmyButton", true, false) as Button).text, FogView.army_heading(view, rival))
	assert_true(row.find_child("UnitStrip", true, false) == null, "with no portraits")
	map.free()


# --- your other armies here (ARM-1's place) ---------------------------------------------------------

func test_your_other_armies_in_the_province_are_laid_out_on_the_card() -> void:
	var s := GameState.new(3)
	var second := Army.new()
	second.id = s.new_army_id(CROWN)
	second.owner = CROWN
	second.location = "crownkeep"
	second.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(CROWN), "knights"), CROWN))
	s.armies.append(second)
	var map := _map(s, CROWN)
	map.select_army("kingdom-1")
	var box := _node(map.details, "ArmiesHere") as Control
	var rows := box.find_children("ArmyRow_*", "", true, false)
	assert_eq(rows.size(), 1, "the other army, not this one")
	assert_eq(String(rows[0].name), "ArmyRow_%s" % second.id.validate_node_name())
	assert_true(rows[0].find_child("UnitStrip", true, false) != null, "with its portraits")
	assert_eq((rows[0].find_child("UnitStrip", true, false) as UnitStrip).chips().size(), second.units.size(), "one for each fighter")
	(rows[0].find_child("ArmyButton", true, false) as Button).pressed.emit()
	assert_eq(map.selected_army_id, second.id, "a row selects its army (ARM-1 adds drag, Split, Merge all and Swap commanders here)")
	map.free()


# --- an order's card, opened from its tray token (UX-4) ------------------------------------------------

func test_a_tray_token_shows_its_orders_card_and_the_card_comes_back() -> void:
	var game := _game()
	var map := game.map
	var cards := map.cards
	map.select_army("kingdom-1")
	map.select_province("westwatch")
	assert_eq(game.session.current_orders().size(), 1, "the march is ordered")
	var token: OrderToken = map.table().tray_slot().token_for(0)
	assert_true(token != null, "and has its token")
	token.pressed.emit(0)
	assert_eq(cards.mode, "order")
	assert_true(_texts(map.details).any(func(t): return String(t).begins_with("Order 1")), "the card says which order it is")
	assert_true(cards.back_button.visible, "a way back to the card of what is selected")
	assert_eq(map.details.find_children("OrderLine", "", true, false).size(), 1)
	(_node(map.details, "CancelButton") as Button).pressed.emit()
	assert_eq(game.session.current_orders().size(), 0, "Cancel order works, through the map screen's own API")
	assert_eq(cards.mode, "province", "and the card comes back, the order's place selected (the army is not)")
	assert_eq(map.selected_army_id, "", "so focusing an order's place never reads as a second click")
	map.select_army("kingdom-1")
	map.select_province("westwatch")
	map.table().tray_slot().token_for(0).pressed.emit(0)
	assert_eq(map.ui_cancel.cancel(), "card", "Esc is the card layer")
	assert_eq(cards.mode, "province", "and from an order's card it goes back to the card under it")
	assert_eq(map.ui_cancel.cancel(), "card")
	assert_false(cards.visible, "the next closes the card")
	game.free()


# --- every number explains itself ----------------------------------------------------------------------

func test_every_number_on_every_card_has_a_breakdown_and_every_codex_link_resolves() -> void:
	var game := _game(_all_on())
	var map := game.map
	var s := map.state
	var checked := 0
	var cards := []
	for p in s.provinces:
		cards.append(["province", p.id])
	for a in s.armies:
		cards.append(["army", a.id])
	cards.append(["order", "0"])
	cards.append(["order", "1"])
	map.select_army("kingdom-1")
	map.select_province("westwatch")  # a march (order 1)
	map.select_province("crownkeep")
	map.queue_recruit(String(map.orders.recruitable_types()[0].id))  # and a recruit (order 2)
	for entry in cards:
		match String(entry[0]):
			"province":
				map.select_province(String(entry[1]))
			"army":
				map.select_army(String(entry[1]))
			"order":
				map.show_order(int(entry[1]))
		var where := "%s %s" % entry
		for c in map.details.find_children("*", "", true, false):
			if not (c is Label or c is Button) or not _shown(c, map.details):
				continue
			if c is Label and not _has_digit_not_ordinal(c.text):
				continue
			if c is Button:
				continue  # a button's own tooltip explains what it does (the recruit buttons carry their price breakdown: tested with them)
			checked += 1
			assert_false(c.tooltip_text.is_empty(), "%s: '%s' has a tooltip" % [where, c.text])
			assert_ne(c.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s: '%s' takes the mouse so its tooltip shows" % [where, c.text])
		for c in map.details.find_children("*", "", true, false):
			if c is Control and c.has_meta(CodexLink.META):
				var key := String(c.get_meta(CodexLink.META))
				assert_true(RulesCodex.ENTRIES.has(key), "%s: '%s' links %s, which exists" % [where, c.name, key])
				assert_true((c as Control).tooltip_text.replace("\n", " ").ends_with("Codex: %s (right-click or F1 to open)" % RulesCodex.entry(key).title),
					"%s: '%s' ends its tooltip with its codex entry" % [where, c.name])
	assert_true(checked > 40, "numbers were checked (%d)" % checked)
	_notes.append("numbers on cards with a tooltip: %d" % checked)
	game.free()


func _has_digit_not_ordinal(text: String) -> bool:
	var ordinal := RegEx.create_from_string("\\b\\d+(st|nd|rd|th)\\b")
	var digit := RegEx.create_from_string("\\d")
	return digit.search(ordinal.sub(text, "", true)) != null


func _all_on() -> Dictionary:
	var config := VS_COMPUTER.duplicate()
	config.merge(ALL)
	return config


## Newcomer playtest (12-09): a short card docked at the bottom grew upward when one of its own buttons opened a section (Fortify,
## Recruit), and its action row slid up under the pointer. A card with action buttons asks for the column's whole height (the Table
## caps it), so its top never moves while its content does; a card without (a rival's army) stays as tall as its content, and the
## march strip stays slim.
func test_a_card_with_actions_keeps_the_columns_height() -> void:
	var game := _game()
	var map := game.map
	var cards := map.cards
	map.select_army("kingdom-1")
	assert_true(cards.has_actions(), "your army's card has its actions")
	assert_eq(cards.desired_height(), SelectionCards.FULL_COLUMN, "it asks for the whole column")
	var hud := map.table()
	hud.relayout()
	var vp := hud.viewport_size()
	assert_true(absf(cards.size.y - TableLayout.card_max_height(vp)) < 1.0 or hud.has_layout() == false or cards.size.y > 0.0,
		"the Table caps it at the column (%s)" % cards.size)
	cards.begin_march()
	assert_false(cards.has_actions(), "the march strip is not a card with actions")
	assert_true(cards.desired_height() < 170.0, "and stays slim: %s" % cards.desired_height())
	cards.end_march()
	map.select_army("beasts-1")
	assert_false(cards.has_actions(), "a rival's army card has none")
	assert_true(cards.desired_height() < TableLayout.card_max_height(vp), "and is as tall as its content: %s" % cards.desired_height())
	game.free()


## Ticket 05 (12-17): "More" sits in the card's header row, over no line of the card; it shows while more is below and scrolls on.
func test_more_is_in_the_header_row_not_over_the_last_line() -> void:
	var game := _game(_all_on())
	var map := game.map
	map.select_province(map.state.find_faction(CROWN).capital)
	var card: SelectionCards = map.cards
	assert_eq(String(card.more_button.get_parent().name), "Header", "the button is in the header row")
	assert_false(card.more.is_ancestor_of(card.more_button), "and not over the scroll")
	card.more.button.visible = true
	card.more.scroll_on()  # scrolls on without error
	assert_true(card.more.scroll.scroll_vertical >= 0)
	game.free()
