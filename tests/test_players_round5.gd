extends "res://tests/test_case.gd"
## What round 5's fresh players met (docs/cloud-run-1223-players.md): a long game of three, a siege game, a default game.

const Fx := preload("res://tests/siege_fixtures.gd")
const CROWN := "kingdom"


## The Crown, turn 11: "The Ever-Regent is here, leading the Crown's 10th: the first army here without a commander", and the 3rd stood there too.
func test_a_ruler_leads_the_first_army_by_number_not_by_spelling() -> void:
	var s := GameState.create(5, [CROWN, "beasts"], {"rulers": true, "officers": true})
	var ruler := RulerRules.ruler_army(s, CROWN)
	assert_true(ruler != null and OfficerRules.in_play(s), "fixture: a ruler, in a game with hired commanders")
	for a in s.armies.duplicate():
		if a.owner == CROWN and a.ruler == null:
			s.armies.erase(a)
	for id in ["kingdom-10", "kingdom-3", "kingdom-9"]:
		s.armies.append(Fx.army(s, [id, CROWN, ruler.location, Fx.units("knights", 3)]))
	for a in s.armies:
		if a.owner == CROWN and a.ruler == null:
			a.commander = null
	assert_eq(OfficerRules.ruler_led(s, CROWN).id, "kingdom-3")


func test_the_plan_says_which_army_marches() -> void:
	var s := Fx.state([["kingdom-2", CROWN, "westwatch", Fx.units("knights", 9)], ["kingdom-3", CROWN, "westwatch", Fx.units("knights", 2)]],
		{"westwatch": CROWN, "stonegate": CROWN})
	var c := OrdersController.new(s, CROWN)
	assert_eq(c.queue_move("kingdom-2", "stonegate"), "")
	assert_eq(c.queue_move("kingdom-3", "stonegate"), "")
	var heads := [PlanModel.sentence(c, 0).head, PlanModel.sentence(c, 1).head]
	assert_true(String(heads[0]).begins_with("2nd → Stonegate"), str(heads))
	assert_true(String(heads[1]).begins_with("3rd → Stonegate"), str(heads))


## Clans, turn 14: one army's hover said 6 turns, all seven took one, and no screen gave the figure for the seven.
func test_the_plan_says_when_the_walls_fall_to_all_who_were_sent() -> void:
	var s := Fx.state([["beasts-1", "beasts", "westwatch", Fx.units("tuskers", 4)], ["beasts-2", "beasts", "westwatch", Fx.units("tuskers", 14)],
		["kingdom-1", CROWN, "stonegate", Fx.units("knights", 2)]], {"westwatch": "beasts", "stonegate": CROWN})
	s.current_turn = 4
	var c := OrdersController.new(s, "beasts")
	assert_eq(c.queue_move("beasts-1", "stonegate"), "")
	var alone := OrderGlance.verdict(c, 0)
	var one := int(FortView.siege_forecast(c.view_state(), "beasts", "stonegate", c.orders()).turns_to_breach)
	assert_true(one > 1, "fixture: a siege of some turns")
	assert_true(alone.contains("%d turns" % one), alone)
	assert_eq(c.queue_move("beasts-2", "stonegate"), "")
	var both := int(FortView.siege_forecast(c.view_state(), "beasts", "stonegate", c.orders()).turns_to_breach)
	assert_true(both < one, "fixture: more troops, a shorter siege (%d, %d)" % [both, one])
	assert_true(OrderGlance.verdict(c, 0).contains(TooltipText.count(both, "turn")), OrderGlance.verdict(c, 0))
	assert_eq(OrderGlance.verdict(c, 0), OrderGlance.verdict(c, 1), "the same siege, the same day, on every line")


func test_walls_words() -> void:
	assert_eq(SiegeRules.walls_words({"side": "besieger", "besieged": true, "turns_to_breach": 1}), "walls down this turn")
	assert_eq(SiegeRules.walls_words({"side": "besieger", "besieged": true, "turns_to_breach": 6}), "walls down in 6 turns")
	assert_eq(SiegeRules.walls_words({"side": "garrison", "besieged": true, "turns_to_breach": 6}), "")
	assert_eq(SiegeRules.walls_words({}), "")


func test_a_cut_hover_ends_on_a_whole_sentence() -> void:
	var cut := TooltipText.capped("One.\nTwo.\nThree ends. As in a sally or at\nthe breach, they\nfight on.", 4)
	assert_eq(cut, "One.\nTwo.\nThree ends.\n" + TooltipText.CUT_LINE)
	assert_false(TooltipText.CUT_LINE.contains("The rest"), "the Codex has the rule, not these numbers")


func test_a_neutral_keeps_walls_are_not_sold_as_a_defense() -> void:
	var s := Fx.state([["beasts-1", "beasts", "westwatch", Fx.units("tuskers", 4)]], {"westwatch": "beasts", "stonegate": ""})
	assert_true(String(Breakdown.walls_defense(s, "stonegate").description).begins_with("The Free Holds get nothing from walls"))
	s.find_province("stonegate").owner = CROWN
	assert_false(String(Breakdown.walls_defense(s, "stonegate").description).contains("Free Holds"))


## Candlewake, turn 6: "Danger at Wildmoor" stood in the Plan with every army ordered out of Wildmoor.
func test_a_danger_goes_once_everyone_there_is_ordered_away() -> void:
	var s := Fx.state([["kingdom-2", CROWN, "westwatch", Fx.units("knights", 9)], ["kingdom-3", CROWN, "westwatch", Fx.units("knights", 2)],
		["kingdom-4", CROWN, "crownkeep", Fx.units("knights", 2)]], {"westwatch": CROWN, "stonegate": CROWN})
	var one := [MoveOrder.new("kingdom-2", "stonegate")]
	assert_false(ChronicleModel.everyone_leaves(s, CROWN, "westwatch", one), "one stays")
	assert_true(ChronicleModel.everyone_leaves(s, CROWN, "westwatch", one + [MoveOrder.new("kingdom-3", "stonegate")]))
	assert_false(ChronicleModel.everyone_leaves(s, CROWN, "crownkeep", [MoveOrder.new("kingdom-4", "westwatch")]), "the capital's danger always stays")
	assert_false(ChronicleModel.everyone_leaves(s, CROWN, "blackwood", []), "nobody there, nothing answered")


## Candlewake, turn 11: the notice said "likely loss if they have as many as 13", the card beside it "likely win ... won 5 of 6".
func test_the_danger_card_leads_as_the_notice_does() -> void:
	var s := Fx.state([], {})
	var need := {"key": "danger.stonegate.beasts", "kind": "danger", "province": "stonegate", "codex": "battle_odds", "variant": "danger",
		"text": "Danger, if they attack you here: likely win · won 5 of 6 test battles; if they have as many as 13: likely loss.",
		"short": "Danger, if they attack you here: likely loss if they have as many as 13. The Clans could attack here."}
	var card: Dictionary = ChronicleModel.need_items([need], s, 10)[0]
	assert_true(String(card.detail).begins_with("Danger, if they attack you here: likely loss if they have as many as 13."), card.detail)
	assert_true(String(card.detail).contains("won 5 of 6"), "and the numbers after it")


## Candlewake, turn 24: sixteen orders, and what mattered under them.
func test_a_danger_stands_above_the_orders_in_the_plan() -> void:
	var page := PlanPage.new()
	var card := func(variant: String) -> Dictionary:
		return ChronicleModel.need_items([{"key": variant, "kind": variant, "province": "", "codex": "orders", "variant": variant, "text": "Words.", "headline": "Words"}], null, 3)[0]
	page.show_plan({"checks": [card.call("threat")]}, ChronicleSettings.REVIEWS[0], true, "")
	assert_true(page.checks_head.get_index() < page.orders_head.get_index(), "a threat comes first")
	page.show_plan({"checks": [card.call("research")]}, ChronicleSettings.REVIEWS[0], true, "")
	assert_true(page.checks_head.get_index() > page.orders_head.get_index(), "a choice still waits under them")
	page.free()
