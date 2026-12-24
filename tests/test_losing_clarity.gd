extends "res://tests/test_case.gd"
## Newcomer round 5's losing player: the numbers on a rival army add up, and the player can see what is at stake and
## why a fight is lost (docs/newcomer/round5.md).

const CROWN := "kingdom"
const CLANS := "beasts"
const Fx := preload("res://tests/siege_fixtures.gd")
const FortTest := preload("res://tests/test_fort_panel.gd")
const MAP_SCENE := "res://ui/map_screen.tscn"
const Overlay := preload("res://world3d/board_overlay.gd")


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


static func _flat(text: String) -> String:
	return " ".join(text.replace("\n", " ").split(" ", false))


## Three Clans armies, each with a Warchief, at `pid`: in sight they pool into one stand-in with the fighters and two
## that are only a Warchief (FogRules.pool_now).
func _three_warchiefs_at(pid: String) -> GameState:
	var s := GameState.with_sieges(21, {}, {"rulers": true})
	s.setup_fog([])
	var clans := s.find_faction(CLANS)
	for a in s.armies:
		if a.owner == CLANS and a.ruler == null:
			a.location = pid
	for i in 2:
		var extra := Army.new()
		extra.id = s.new_army_id(CLANS)
		extra.owner = CLANS
		extra.location = pid
		extra.units.append(Unit.new(clans.unit_types[0], CLANS))
		extra.commander = Unit.new(clans.commander_type, CLANS)
		s.armies.append(extra)
	if s.find_province(pid).owner == CROWN:
		s.current_turn = 3
		s.find_province(pid).siege_since = 3  # at a fort of the Crown's they besiege it
	return s


func _check_every_stand_in(view: GameState, pid: String, level: String) -> int:
	var checked := 0
	for a in view.armies:
		if a.owner != CLANS or a.location != pid or a.ruler != null:
			continue
		assert_eq(String(a.seen.level), level)
		var b := FogView.army_breakdown(view, CROWN, a, null)
		var sum := 0
		for l in b.lines:
			sum += int(l.value)
		assert_eq(sum, int(a.seen.total.shown), "%s: the lines add up to the heading's %d, even when it is only a Warchief (%d units of its own)" % [
			a.id, int(a.seen.total.shown), a.units.size()])
		assert_eq(int(b.total), sum, "%s: the sum line is the sum" % a.id)
		var tip := _flat(TooltipText.from_breakdown(b))
		assert_false(tip.contains("Fighters: 0") or tip.contains("About: 0"), "%s: no zero under a heading of %d: %s" % [a.id, int(a.seen.total.shown), tip])
		checked += 1
	return checked


func test_a_commander_only_stand_in_counts_the_pool_it_stands_for() -> void:
	var s := _three_warchiefs_at("crownkeep")
	var view := FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), FogRules.new_intel(s, CROWN))
	var bare := 0
	for a in view.armies:
		if a.owner == CLANS and a.location == "crownkeep" and a.units.is_empty() and a.ruler == null:
			bare += 1
	assert_true(bare >= 2, "two stand-ins are only a Warchief (%d)" % bare)
	assert_true(_check_every_stand_in(view, "crownkeep", FogRules.CLEAR) >= 3)


func test_a_glimpsed_commander_only_stand_in_is_not_about_zero() -> void:
	var probe := GameState.with_sieges(21, {}, {"rulers": true})
	probe.setup_fog([])
	var sight := FogRules.sight(probe, CROWN)
	var pid := ""
	for p in sight:
		if sight[p] == FogRules.GLIMPSE:
			pid = String(p)
			break
	assert_ne(pid, "", "a province the Crown glimpses")
	var s := _three_warchiefs_at(pid)
	var view := FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), FogRules.new_intel(s, CROWN))
	assert_true(_check_every_stand_in(view, pid, FogRules.GLIMPSE) >= 3)


func test_a_ruler_stand_in_has_no_zero_sum_line() -> void:
	var s := _three_warchiefs_at("crownkeep")
	for a in s.armies:
		if a.owner == CLANS and a.ruler != null:
			a.location = "crownkeep"
	var view := FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), FogRules.new_intel(s, CROWN))
	var found := false
	for a in view.armies:
		if a.owner == CLANS and a.ruler != null and a.location == "crownkeep":
			found = true
			var tip := TooltipText.from_breakdown(FogView.army_breakdown(view, CROWN, a, null))
			assert_false(tip.contains("= Fighters: 0"), "a ruler is not an empty army: %s" % tip)
	assert_true(found, "the Clans' ruler is seen at Crownkeep")


# --- the greyed Siege Ram says its reason once -------------------------------------------------------------

func test_a_refused_recruit_says_its_reason_once() -> void:
	var reason := "Siege Rams need an army at Crownkeep to carry them (the army there marches out this turn, and marches come before recruits): recruit troops there first, or march an army in. No gold is spent."
	var tip := TooltipText.plain("Recruit Siege Ram", reason)
	var out := RecruitSection.refused_tip("Can't recruit Siege Ram here", reason, tip)
	assert_eq(_flat(out).count("Siege Rams need an army"), 1, "once: %s" % out)
	assert_true(out.begins_with("Can't recruit Siege Ram here"), "the refusal heads the hover")
	var other := RecruitSection.refused_tip("Can't recruit at Stonegate", "Stonegate is besieged.", tip)
	assert_true(_flat(other).contains("Stonegate is besieged."), "a reason the hover lacks is still added: %s" % other)


func test_the_greyed_siege_ram_on_the_card_says_its_reason_once() -> void:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game({"players": [CROWN, CLANS], "seed": 777, "rulers": true, "sieges": true})
	var map := game.map
	var state: GameState = map.state
	var army := ""
	for a in state.armies:
		if a.owner == CROWN and a.location == "crownkeep" and a.ruler == null:
			army = a.id
	assert_ne(army, "", "the Crown's army at Crownkeep")
	var to := String(state.find_province("crownkeep").neighbors[0])
	map.queue_move(army, to)
	map.selected_army_id = ""
	map.select_province("crownkeep")
	var ram: Button = null
	for b in map.details.find_children("Recruit_*", "Button", true, false):
		if String(b.name).contains("siege_ram"):
			ram = b
	assert_true(ram != null, "the Siege Ram's row")
	if ram != null:
		assert_true(ram.disabled, "greyed: no army stays to carry it")
		var tip := _flat(ram.tooltip_text)
		assert_eq(tip.count("need an army at Crownkeep to carry them"), 1, "the reason once: %s" % tip)
	game.free()


# --- losing the capital loses the game, said plainly ----------------------------------------------------------

## Turn 2 of a siege of Crownkeep: the Crown's start army inside, 30 Tuskers outside, walls 4 of 9.
func _besieged_capital() -> GameState:
	var s := GameState.with_sieges(99, {}, {"rulers": false})
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "crownkeep", Fx.units("tuskers", 30), 1]))
	s.next_army_ids = {"kingdom": 20, "beasts": 20}
	var p := s.find_province("crownkeep")
	p.walls = 4
	p.siege_since = 1
	s.current_turn = 2
	return s


func test_the_stake_follows_the_victory_rule() -> void:
	var s := GameState.new(5)
	assert_eq(Forecast.capital_stake_text(s, CROWN), "If Crownkeep falls, you lose the game.")
	# The rule it says: a player whose capital another faction owns has lost (and with two seats the game is over).
	s.find_province("crownkeep").owner = CLANS
	var check := VictoryCheck.check(s, [CROWN, CLANS])
	assert_true(bool(check.over) and String(check.winner) == CLANS, "losing Crownkeep loses the game: %s" % [check])
	assert_eq(Forecast.capital_stake_text(s, CROWN), "", "nothing to say once it has fallen")
	assert_eq(FirstGameGuide.goal_text(GameState.new(5), CROWN), "To win, take Fangridge, the Clans' capital. If Crownkeep falls, you lose the game.", "the first turn's guide says it")


func test_a_danger_at_the_capital_says_what_is_at_stake_and_elsewhere_does_not() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 20)]))
	var d: Dictionary = Forecast.dangers(s, CROWN, "crownkeep")[0]
	assert_true(String(d.text).contains("If Crownkeep falls, you lose the game."), d.text)
	var needs := ChronicleModel.danger_needs(s, CROWN)
	assert_true(String(needs[0].text).contains("you lose the game"), "the Danger notice and the Chronicle read it: %s" % needs[0].text)
	# An army in danger away from the capital: no such line.
	var t := GameState.new(5)
	var a := t.find_army("kingdom-1")
	a.location = "highcrag"
	t.find_province("highcrag").owner = CROWN
	t.armies.append(Fx.army(t, ["beasts-9", CLANS, "thornvale", Fx.units("tuskers", 20)]))
	for x in Forecast.dangers(t, CROWN, "highcrag"):
		assert_false(String(x.text).contains("lose the game"), x.text)


func test_the_besieged_capital_says_what_is_at_stake() -> void:
	var s := _besieged_capital()
	var needs := FortView.needs_you(s, CROWN, 1)
	assert_eq(needs.size(), 1, str(needs))
	assert_true(String(needs[0].text).ends_with("If Crownkeep falls, you lose the game."), needs[0].text)
	var map := _map(s)
	map.select_province("crownkeep")
	var status := _node(map.details, "SiegeStatusLabel") as Label
	assert_true(status.text.ends_with("If Crownkeep falls, you lose the game."), status.text)
	map.free()
	# The besieger's needs say nothing of it.
	for n in FortView.needs_you(s, CLANS, 1):
		assert_false(String(n.text).contains("lose the game"), n.text)


func test_repeated_commanders_are_counted_once() -> void:
	assert_eq(Forecast._count_repeats(["Tuskers", "a Warchief", "Bears", "a Warchief", "a Warchief", "their ruler"]),
		["Tuskers", "3 Warchiefs", "Bears", "their ruler"])
	assert_eq(Forecast._count_repeats(["Tuskers", "a Warchief"]), ["Tuskers", "a Warchief"])


# --- one measure on both sides ------------------------------------------------------------------------------

func test_the_stack_chip_counts_armies_in_words() -> void:
	assert_eq(Overlay.stack_chip_text(4), "+3", "the chip's number, by its stack-of-plates mark")
	assert_eq(Overlay.stack_chip_words(4), "+3 armies", "its hover's words")
	assert_eq(Overlay.stack_chip_words(2), "+1 army")


func test_your_army_card_counts_fighters_as_a_rivals_does() -> void:
	var map := _map(GameState.new(5))
	map.select_army("kingdom-1")
	var label := _node(map.details, "UnitsLabel") as Label
	assert_true(label.text.begins_with("Fighters: "), label.text)
	map.free()


# --- a likely loss says why -------------------------------------------------------------------------------

func test_why_words_say_the_main_reason_of_a_likely_loss_only() -> void:
	var odds := {"label": "likely loss", "wins": 0, "samples": 24, "why": {"id": "numbers", "faction": CLANS, "brief": "x", "theirs": 56, "ours": 51}}
	assert_eq(Forecast.why_words(odds), "they have 56 fighters to your 51")
	assert_eq(Forecast.why_short(odds), "56 fighters to your 51")
	assert_true(Forecast.odds_text(odds).ends_with("; the main reason: they have 56 fighters to your 51"), Forecast.odds_text(odds))
	var walls := {"label": "likely loss", "wins": 1, "samples": 24, "why": {"id": "walls", "faction": CLANS, "brief": "the walls of Stonegate (9 of 9) give the defending Thornmane Clans +6 defense"}}
	assert_true(Forecast.why_words(walls).begins_with("the walls of Stonegate"), "another reason is its brief")
	var close := odds.duplicate(true)
	close.label = "close"
	assert_eq(Forecast.why_words(close), "", "only a likely loss")
	assert_false(Forecast.odds_text(close).contains("main reason"))
	# Turned round, the side that lost has the winner's best reason against it.
	var won := {"wins": 24, "samples": 24, "label": "likely win", "why_for": {"id": "numbers", "faction": CLANS, "brief": "x", "theirs": 56, "ours": 20}}
	assert_eq(Forecast.why_words(Forecast.flipped(won)), "they have 56 fighters to your 20")


func test_a_real_likely_loss_names_its_reason_from_the_test_battles() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 20)]))
	var d: Dictionary = Forecast.dangers(s, CROWN, "crownkeep")[0]
	assert_eq(String(d.odds.label), "likely loss", "fixture: 20 Tuskers against the start army")
	var why := Forecast.why_words(d.odds)
	assert_false(why.is_empty(), "a reason: %s" % [d.odds])
	assert_true(String(d.text).contains("the main reason: " + why), d.text)
	# The march the other way: the Crown attacking them is a likely loss too, and its glance says why when it fits.
	var o := OrdersController.new(s, CROWN)
	var march := o.march_odds("kingdom-1", "westwatch")
	if String(march.odds.label) == "likely loss":
		assert_false(Forecast.why_words(march.odds).is_empty(), "the march's odds have a reason")
		var g := MoveGlance.build(o, "kingdom-1", "westwatch")
		for l in g.lines:
			assert_true(String(l).length() <= 60, "a glance line stays short: %s" % l)
		assert_true(String(g.full).contains(Forecast.why_words(march.odds)), "the full forecast has it: %s" % g.full)


func test_a_provinces_danger_is_said_in_full_once() -> void:
	var s := GameState.new(5)
	s.armies.append(Fx.army(s, ["kingdom-8", CROWN, "crownkeep", Fx.units("spearmen", 2)]))
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, "westwatch", Fx.units("tuskers", 20)]))
	var map := _map(s)
	map.select_army("kingdom-1")
	var first := (_node(map.details, "DangerLine") as Label).text
	assert_true(first.begins_with("Danger, if they attack you here: ") and first.contains("you lose the game"), first)  # newcomer round 7: the scenario first
	map.selected_army_id = ""
	map.select_army("kingdom-8")
	var second := _node(map.details, "DangerLine") as Label
	assert_true(second.text.begins_with("Danger here, if they attack you here: likely loss"), second.text)
	assert_true(second.text.length() < first.length(), "one short line: %s" % second.text)
	var full := String(Forecast.dangers(s, CROWN, "crownkeep")[0].text)  # ticket 07: the lead's own line is short too; the whole warning is the hover's
	assert_true(_flat(second.tooltip_text).contains(_flat(full.trim_prefix("Danger, ").left(40))), "the whole warning on hover: %s" % second.tooltip_text)
	map.free()


# --- the sally choice first ----------------------------------------------------------------------------------

func test_the_sally_choice_comes_first_with_holding_ticked() -> void:
	var s := FortTest.besieged_keep(true)
	var map := _map(s)
	map.select_province("stonegate")
	var fort: Control = map.details.find_children("FortSection", "", true, false)[0]
	var heading := _node(fort, "SallyHeading") as Control
	var hold := _node(fort, "SallyHold") as BaseButton
	assert_true(hold.button_pressed, "holding is the default, and shows chosen")
	assert_eq(hold.get_index(), heading.get_index() + 1, "right under the heading")
	var tick := _node(fort, "SallyTick_kingdom-3") as BaseButton
	assert_true(tick.get_index() < (_node(fort, "OddsHeading") as Control).get_index(), "the choices before the odds")
	tick.button_pressed = true
	assert_eq(map.orders.orders().filter(func(o): return o is SiegeOrder).size(), 1, "a sally")
	fort = map.details.find_children("FortSection", "", true, false)[0]
	hold = _node(fort, "SallyHold") as BaseButton
	assert_false(hold.button_pressed, "a sally ticked: not holding")
	hold.button_pressed = true
	assert_eq(map.orders.orders().filter(func(o): return o is SiegeOrder).size(), 0, "ticking hold calls the sally back")
	map.free()


func test_your_capitals_card_says_the_stake_on_its_capital_line_and_a_rivals_does_not() -> void:
	var map := _map(GameState.new(5))
	map.select_province("crownkeep")
	var mine := _node(map.details, "CapitalLabel") as Label
	assert_eq(mine.text, "Capital: yours; losing it loses the game")
	assert_true(_flat(mine.tooltip_text).contains("If Crownkeep falls, you lose the game."), mine.tooltip_text)
	map.selected_army_id = ""
	map.select_province("fangridge")
	assert_eq((_node(map.details, "CapitalLabel") as Label).text, "Capital: Yes, the capital of Thornmane Clans")
	map.free()


func test_the_round_cap_is_the_main_reason_only_when_nothing_else_counted() -> void:
	var scores := {"round_cap|beasts": -1000000.0, "numbers|beasts": -40.0}  # against the Crown, its perspective
	var briefs := {"round_cap|beasts": "Thornmane Clans only has to hold for 8 rounds", "numbers|beasts": "Thornmane Clans has the bigger force (90 hp against 60)",
		"@fighters|beasts": 9, "@fighters|kingdom": 6}
	var odds := AutoBattleResolver.odds_summary(0, scores, briefs, CROWN, null)
	assert_eq(Forecast.why_words(odds), "they have 9 fighters to your 6", "the bigger force, not the round cap's marker weight")
	assert_true(Forecast.more_reasons(odds).contains("only has to hold"), "the round cap is still among the others: %s" % Forecast.more_reasons(odds))
	var alone := AutoBattleResolver.odds_summary(0, {"round_cap|beasts": -1000000.0}, {"round_cap|beasts": "Thornmane Clans only has to hold for 8 rounds"}, CROWN, null)
	assert_eq(Forecast.why_words(alone), "you can't break them within the 8 rounds a battle lasts", "said from your side")
