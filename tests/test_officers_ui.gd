extends "res://tests/test_case.gd"
## 12-22 (docs/cloud-run-1222-commanders.md): hired commanders on the screens and in the computer's plan. The recruit list has a row
## of the three kinds above the units (and none in a game without them); a press queues the hire and greys the row (one a turn); the
## army card says who leads; the Muster board has a labelled Give commander; the new game screen's box asks for them by default; and
## the computer at Normal hires one for a garrison nobody leads.

const Kit := preload("res://tests/muster_test_kit.gd")
const MAP_SCENE := "res://ui/map_screen.tscn"
const NEW_GAME := "res://ui/new_game_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"

static var _gathers := AIPlayer.sweep_bands  # what the game ships with, read once


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		AIPlayer.sweep_bands = _gathers


func _game(on: bool, sieges: bool = false) -> GameState:
	var s := GameState.create(7, [CROWN, CLANS], {"rulers": true, "sieges": sieges, "officers": on})
	for f in s.factions:
		f.gold = 200
	return s


func _map(s: GameState, viewer: String = CROWN) -> MapScreen:
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, viewer)
	return map


func _open_recruit(map: MapScreen, pid: String) -> Control:
	map.select_province(pid)
	var open := map.details.find_children("RecruitButton", "Button", true, false)
	if not open.is_empty():
		(open[0] as Button).button_pressed = true
	var found := map.details.find_children("RecruitSection", "", true, false)
	return found[0] if not found.is_empty() else null


func _find(root: Node, node_name: String) -> Node:
	var found := root.find_children(node_name, "", true, false)
	return found[0] if not found.is_empty() else null


func test_the_recruit_list_offers_the_three_kinds_above_the_units() -> void:
	for sieges in [false, true]:
		var s := _game(true, sieges)
		var map := _map(s)
		var section := _open_recruit(map, "crownkeep")
		assert_true(section != null)
		var row := _find(section, "HireRow")
		assert_true(row != null, "the hire row is there (sieges %s)" % sieges)
		var names: Array = row.get_children().map(func(b): return String(b.name))
		assert_eq(names, ["Hire_banneret", "Hire_knight_captain", "Hire_lord_marshal"], "the cheap one first")
		assert_eq((_find(row, "Hire_banneret") as Button).text, "Banneret\n20 gold · leads 4")
		assert_eq((_find(row, "Hire_lord_marshal") as Button).text, "Lord Marshal\n50 gold · leads 8")
		var tip := (_find(row, "Hire_lord_marshal") as Button).tooltip_text
		assert_true(tip.contains("Baggage Train"), "the hover names the trait")
		assert_true(tip.contains("makes the next one 10 gold dearer"), "and the price rule")
		assert_true(row.get_index() < _find(section, "RecruitRow_spearmen").get_index(), "above the units, from turn 1")
		assert_true(String((_find(section, "HireHeading") as Label).text).contains("one a turn"))
		map.free()
	# the game as it was has no such row
	var plain := _map(_game(false))
	var old := _open_recruit(plain, "crownkeep")
	assert_true(_find(old, "HireRow") == null, "no hire row without the switch")
	assert_true(_find(old, "HireHeading") == null)
	plain.free()


func test_a_press_queues_the_hire_and_the_row_greys_for_the_turn() -> void:
	var s := _game(true, true)
	var map := _map(s)
	var section := _open_recruit(map, "crownkeep")
	(_find(section, "Hire_banneret") as Button).pressed.emit()
	var queued: Array = map.orders.orders().filter(func(o): return o is RecruitOrder)
	assert_eq(queued.size(), 1)
	assert_eq(queued[0].unit_type_id, "banneret")
	assert_eq(int(map.orders.gold_after_recruits().gold_after), 200 - 20)
	section = _find(map.details, "RecruitSection")
	for id in ["banneret", "knight_captain", "lord_marshal"]:
		var b := _find(section, "Hire_%s" % id) as Button
		assert_true(b.disabled, "%s waits for next turn" % id)
		assert_true(b.tooltip_text.contains("Only 1 commander answers your call each turn"), b.tooltip_text.left(120))
	assert_false((_find(section, "Recruit_spearmen") as Button).disabled, "units are still for sale")
	map.free()


func test_the_price_on_the_row_rises_with_the_commanders_in_your_pay() -> void:
	var s := _game(true)
	Kit.army(s, CROWN, "crownkeep", ["spearmen"], "knight_captain")
	var map := _map(s)
	var section := _open_recruit(map, "crownkeep")
	assert_eq((_find(section, "Hire_banneret") as Button).text, "Banneret\n30 gold · leads 4", "two already: the third is 10 dearer")
	assert_true((_find(section, "Hire_banneret") as Button).tooltip_text.contains("2 commanders in your pay"))
	map.free()


func test_the_army_card_says_who_leads() -> void:
	var s := _game(true)
	var a := Kit.crown(s)
	var unled := Kit.army(s, CROWN, "crownkeep", ["spearmen", "spearmen"])
	var map := _map(s)
	map.select_army(a.id)
	var line := _find(map.details, "ArmyLeader") as Label
	assert_true(line != null)
	assert_eq(line.text, "Led by %s, Knight Captain · Leads 3/6 units" % a.commander.given_name)
	assert_true(line.tooltip_text.replace("\n", " ").contains("Every 2 units beyond"))
	assert_true(line.tooltip_text.replace("\n", " ").contains("+2 morale while it stands"))
	var ruler := RulerRules.ruler_army(s, CROWN)
	var home := ruler.location
	ruler.location = s.find_province(home).neighbors[0]
	map.set_state(s, CROWN)
	map.select_army(unled.id)
	var none := _find(map.details, "ArmyLeader") as Label
	assert_eq(none.text, "No commander · Unled, commands 2/4 units")
	assert_true(none.tooltip_text.replace("\n", " ").contains("moves and fights as any army does"))
	ruler.location = home
	map.set_state(s, CROWN)
	map.select_army(ruler.id)
	var king := _find(map.details, "ArmyLeader") as Label
	assert_eq(king.text, "Leads the Crown's 3rd", "the ruler stands with an army nobody leads, so it leads it")
	assert_true(king.tooltip_text.contains("they part"), king.tooltip_text)
	map.select_army(unled.id)
	assert_eq((_find(map.details, "ArmyLeader") as Label).text, "Led by %s · Leads 2/10 units" % RulerRules.current_name(s, CROWN))
	map.free()
	# and nothing in the game as it was
	var plain := _game(false)
	var old := _map(plain)
	old.select_army(Kit.crown(plain).id)
	assert_true(_find(old.details, "ArmyLeader") == null)
	old.free()


func test_give_commander_moves_the_leader_to_an_army_without_one() -> void:
	var s := _game(true)
	var a := Kit.crown(s)
	var b := Kit.army(s, CROWN, "crownkeep", ["spearmen", "spearmen"])
	RulerRules.ruler_army(s, CROWN).location = s.find_province("crownkeep").neighbors[0]  # away: at home the ruler would lead the unled army
	var map := _map(s)
	map.select_army(a.id)
	var board := _find(map.details, "ArmiesHere") as MusterBoard
	board.set_partner(b.id)
	var give := _find(board, "GiveCommanderButton") as Button
	assert_true(give != null)
	assert_eq(give.text, "Give commander to the Crown's 3rd")
	assert_false(give.disabled, give.tooltip_text)
	assert_true(give.tooltip_text.contains("%s leaves this army" % a.commander.given_name), give.tooltip_text)
	give.pressed.emit()
	var musters: Array = map.orders.orders().filter(func(o): return o is MusterOrder)
	assert_eq(musters.size(), 1)
	var r := TurnResolver.resolve(s, {CROWN: map.orders.orders()}, TurnResolver.seed_for_turn(s))
	assert_eq(r.new_state.find_army(b.id).commander.given_name, a.commander.given_name, "the same person leads the other army now")
	assert_true(r.new_state.find_army(a.id).commander == null, "and the first goes on without a leader")
	map.free()


func test_one_leads_each_army() -> void:
	var s := _game(true)
	var a := Kit.crown(s)
	var b := Kit.army(s, CROWN, "crownkeep", ["spearmen"], "knight_captain")
	b.commander.given_name = "Ser Second"
	# a second leader is refused, and the refusal names the action that works
	var refusal := MusterForecast.refusal(s, CROWN, MusterOrder.transfer(a.id, b.id, [], true, 0))
	assert_eq(String(refusal.code), "two_commanders")
	assert_true(String(refusal.reason).contains("Swap the commanders instead"))
	# a ruler's army takes nobody
	var ruler := RulerRules.ruler_army(s, CROWN)
	ruler.location = "crownkeep"
	assert_eq(String(MusterForecast.refusal(s, CROWN, MusterOrder.transfer(a.id, ruler.id, [], true, 0)).code), "ruler_army")
	# a merge of two led armies: the joined army's leader leads on, the other stays behind, and the board says so by name
	var map := _map(s)
	map.select_army(b.id)
	var board := _find(map.details, "ArmiesHere") as MusterBoard
	board.set_partner(a.id)
	board.preview(MusterOrder.merge(b.id, a.id))
	var said := _find(board, "ForecastCommander") as Label
	assert_true(said != null)
	assert_eq(said.text, "One leads each army: %s leads on, and Ser Second stays behind here as an army of its own." % a.commander.given_name)
	var r := TurnResolver.resolve(s, {CROWN: [MusterOrder.merge(b.id, a.id)]}, TurnResolver.seed_for_turn(s))
	assert_eq(r.new_state.find_army(a.id).commander.given_name, a.commander.given_name)
	assert_eq(r.new_state.find_army(b.id).commander.given_name, "Ser Second")
	assert_true(r.new_state.find_army(b.id).units.is_empty(), "alone, as an army of its own")
	map.free()


func test_the_new_game_screen_asks_for_them_by_default() -> void:
	var screen: NewGameScreen = load(NEW_GAME).instantiate()
	screen._ready() if not screen.is_node_ready() else null
	assert_true(NewGameScreen.OFFICERS_DEFAULT, "on by default on this branch")
	assert_true(screen.officers_on())
	assert_eq(screen.config().get("officers", false), true)
	screen.set_officers(false)
	assert_false(screen.config().has("officers"), "unticked, the config is the main line's")
	screen.free()
	var s := GameScreen.starting_state({"players": [CROWN, CLANS], "seed": 3, "officers": true})
	assert_true(s.officers)
	assert_false(GameScreen.starting_state({"players": [CROWN, CLANS], "seed": 3}).officers)


func test_the_computer_hires_a_commander_for_a_garrison_nobody_leads() -> void:
	var s := GameState.create(11, [CROWN, CLANS], {"rulers": true, "officers": true})
	var mine := Kit.crown(s)
	mine.commander = null
	RulerRules.ruler_army(s, CROWN).location = s.find_province(mine.location).neighbors[0]  # away: at home the ruler would lead it
	for i in 4:
		mine.units.append(Unit.new(s.find_faction(CROWN).unit_types[0], CROWN))
	s.find_faction(CROWN).gold = 60
	var orders := AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(5))
	var hires: Array = orders.filter(func(o): return o is RecruitOrder and OfficerRules.kind(s.find_faction(CROWN), o.unit_type_id) != null)
	assert_eq(hires.size(), 1, "one hire, for the army nobody leads")
	s.find_faction(CROWN).gold = 200
	var rich := AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(5))
	assert_eq(rich.filter(func(o): return o is RecruitOrder and OfficerRules.kind(s.find_faction(CROWN), o.unit_type_id) != null).size(), 1,
		"never two in a turn, however rich")
	# with its own switch off it hires only as the old rule does: the faction's first kind, for a threatened capital
	AIPlayer.hire_commanders = false
	var off := AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(5))
	AIPlayer.hire_commanders = true
	assert_true(off.filter(func(o): return o is RecruitOrder and ["banneret", "lord_marshal"].has(o.unit_type_id)).is_empty())


func test_a_ruler_leads_the_unled_army_it_stands_with_and_rides_with_it() -> void:
	var s := _game(true)
	var led := Kit.army(s, CROWN, "crownkeep", ["spearmen", "spearmen"])
	var ruler := RulerRules.ruler_army(s, CROWN)
	assert_eq(OfficerRules.ruler_led(s, CROWN).id, led.id, "the Crown's 1st has a Captain; the unled 3rd is the ruler's")
	assert_eq(OfficerRules.leading_ruler(s, led).id, ruler.id)
	assert_true(OfficerRules.leading_ruler(s, Kit.crown(s)) == null, "a commander's army is the commander's")
	assert_true(OfficerRules.ruler_led(_game(false), CROWN) == null, "no such rule without the switch")
	# one leads each army: it takes no commander, by transfer or by hire
	var refusal := MusterForecast.refusal(s, CROWN, MusterOrder.transfer(Kit.crown(s).id, led.id, [], true, 0))
	assert_eq(String(refusal.code), "ruler_leads")
	assert_true(String(refusal.reason).contains("one leads each army"), String(refusal.reason))
	var hired: GameState = TurnResolver.resolve(s, {CROWN: [RecruitOrder.new("banneret")]}, TurnResolver.seed_for_turn(s)).new_state
	assert_true(hired.find_army(led.id).commander == null, "the hire does not push the ruler aside: he forms his own army")
	# march the army and the ruler rides with it, as its own order
	var map := _map(s)
	var to: String = s.find_province("crownkeep").neighbors[0]
	assert_eq(map.orders.queue_move(led.id, to), "")
	assert_eq(map.orders.ruler_rode, ruler.id)
	var moves: Array = map.orders.orders().filter(func(o): return o is MoveOrder)
	assert_eq(moves.map(func(o): return o.army_id), [led.id, ruler.id])
	var after: GameState = TurnResolver.resolve(s, {CROWN: map.orders.orders()}, TurnResolver.seed_for_turn(s)).new_state
	if after.find_army(led.id) != null and RulerRules.ruler_army(after, CROWN) != null:
		assert_eq(RulerRules.ruler_army(after, CROWN).location, after.find_army(led.id).location, "they arrive together")
	map.free()
	# march the ruler alone and nobody follows
	var alone := _map(s)
	assert_eq(alone.orders.queue_move(ruler.id, to), "")
	assert_eq(alone.orders.orders().filter(func(o): return o is MoveOrder).size(), 1, "the ruler rides alone when it is the one ordered")
	alone.free()


func test_the_hire_row_says_where_a_hire_goes_and_the_codex_quotes_this_games_prices() -> void:
	var s := _game(true)
	var map := _map(s)
	var section := _open_recruit(map, "crownkeep")
	assert_eq((_find(section, "HireGoes") as Label).text, "Every army staying here has a leader: a hire waits here as an army of his own.")
	map.free()
	Kit.army(s, CROWN, "crownkeep", ["spearmen"])
	Kit.army(s, CROWN, "crownkeep", ["spearmen"])
	var two := _map(s)
	# the ruler leads the 3rd, so the hire goes to the next unled army, the 4th
	assert_eq((_find(_open_recruit(two, "crownkeep"), "HireGoes") as Label).text, "A hire will lead the Crown's 4th.")
	# players, round 2 (Crown, t9): the 4th was marching out, and recruits join after the march
	var fourth: Army = s.armies.filter(func(x): return x.owner == CROWN and x.location == "crownkeep")[-1]
	assert_eq(two.orders.queue_move(fourth.id, s.find_province("crownkeep").neighbors[0]), "")
	two.select_province("")
	assert_eq((_find(_open_recruit(two, "crownkeep"), "HireGoes") as Label).text, "Every army staying here has a leader: a hire waits here as an army of his own.")
	two.free()
	RulesCodex.shown_officers = true
	assert_true(RulesCodex.text("mandate_muster_grounds").contains("Knight Captain 36"), RulesCodex.text("mandate_muster_grounds"))
	assert_true(RulesCodex.text("mandate_muster_grounds").contains("Warchief 28"), "the Warchief costs what it always did")
	RulesCodex.shown_officers = false
	assert_true(RulesCodex.text("mandate_muster_grounds").contains("Knight Captain 28"))


## Alex: "Merging armies should be instantaneous. You shouldn't have to waste a turn." A merge, once ordered, is one army on the board
## the screens plan on and in the Armies panel's rows, with the summed count and its command line; the army joined marches the same
## turn with everyone; cancelling the merge splits them back. What still waits a turn is said at the end.
func test_an_ordered_merge_is_one_army_at_once_and_marches_this_turn() -> void:
	var s := _game(true)
	RulerRules.ruler_army(s, CROWN).location = s.find_province("crownkeep").neighbors[1]  # away, so the Captain's army is the only led one
	var a := Kit.crown(s)
	var b := Kit.army(s, CROWN, "crownkeep", ["spearmen", "spearmen", "spearmen", "spearmen", "spearmen"])
	var map := _map(s)
	assert_eq(ArmyRoster.rows(map.board_state(), CROWN, map.orders).filter(func(r): return r.province_id == "crownkeep").size(), 2)
	assert_eq(map.orders.queue_muster(MusterOrder.merge(b.id, a.id)), "")
	var board: GameState = map.board_state()
	assert_true(board.find_army(b.id) == null, "the army merged in is gone from the planning board at once")
	assert_eq(board.find_army(a.id).units.size(), 8, "and its fighters are in the army joined")
	var rows: Array = ArmyRoster.rows(board, CROWN, map.orders).filter(func(r): return r.province_id == "crownkeep")
	assert_eq(rows.size(), 1, "one row in the Armies panel")
	assert_eq(int(rows[0].fighters), 9, "eight units and the Captain")
	assert_true(String(rows[0].leader).contains("Leads 8/6 units: 2 over, -1 morale in battle"), String(rows[0].leader))
	# it marches this turn, with everyone, in one order
	var to: String = s.find_province("crownkeep").neighbors[0]
	assert_eq(map.orders.queue_move(a.id, to), "")
	var after: GameState = TurnResolver.resolve(s, {CROWN: map.orders.orders()}, TurnResolver.seed_for_turn(s)).new_state
	if after.find_army(a.id) != null:
		assert_eq(after.find_army(a.id).location, to, "the merged army arrived the same turn")
		assert_true(after.find_army(a.id).units.size() >= 5, "with the fighters that merged in")
	# the army merged in has no march of its own, and says so
	assert_false(map.orders.merge_refusal(b.id).is_empty())
	# undo: cancel the merge and they are two again
	var merge_at := -1
	for i in map.orders.orders().size():
		if map.orders.orders()[i] is MusterOrder:
			merge_at = i
	map.orders.cancel(merge_at)
	assert_true(map.board_state().find_army(b.id) != null, "cancelled, the two armies stand apart again")
	assert_eq(map.board_state().find_army(a.id).units.size(), 3)
	map.free()
	# What still waits: armies muster only where they both START the turn. An army that marches in this turn can't be merged with
	# until next turn (musters come before marches).
	var away := Kit.army(s, CROWN, to, ["spearmen"])
	assert_eq(String(MusterForecast.refusal(s, CROWN, MusterOrder.merge(away.id, a.id)).code), "different_province")


## 12-23: the computer and the command rule. A stack over its leader's command, with a commander waiting unled beside it, is
## split to that commander's command, and the two march together.
func test_the_computer_splits_a_stack_to_a_waiting_commander() -> void:
	var s := GameState.create(11, [CROWN, CLANS], {"rulers": true, "officers": true})
	var big := Kit.crown(s)
	for i in 9:
		big.units.append(Unit.new(s.find_faction(CROWN).unit_types[0], CROWN))
	assert_eq(OfficerRules.leads_text(s, big), "Leads 12/6 units: 6 over, -3 morale in battle")
	var spare := Kit.army(s, CROWN, big.location, [], "knight_captain")
	s.find_faction(CROWN).gold = 0
	var orders := AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(5))
	var splits: Array = orders.filter(func(o): return o is MusterOrder)
	assert_eq(splits.size(), 1, "one split")
	assert_eq(splits[0].from_army, big.id)
	assert_eq(splits[0].to_army, spare.id)
	assert_eq(splits[0].units.size(), 6, "as many as the waiting Captain commands")
	var moves := {}
	for o in orders:
		if o is MoveOrder:
			moves[o.army_id] = o.to
	if moves.has(big.id):
		assert_eq(moves.get(spare.id, ""), moves[big.id], "and it marches where the stack marches")
	var r := TurnResolver.resolve(s, {CROWN: orders}, TurnResolver.seed_for_turn(s))
	assert_true(r.events.filter(func(e): return e.type == "order_rejected").is_empty(), "every order stands")
	# without a waiting commander, or with the switch off, it leaves the stack alone
	AIPlayer.split_stacks = false
	assert_true(AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(5)).filter(func(o): return o is MusterOrder).is_empty())
	AIPlayer.split_stacks = true


## 12-30: the gathering of bands ships off (it won the Candlewake nothing); the tests below turn it on for themselves.
func test_the_gathering_of_bands_ships_off() -> void:
	assert_false(_gathers)


## 12-23: the Candlewake's computer gathers its leaderless bands (AIPlayer._sweep_bands): a small army with no leader, idle in
## its own land with no enemy near, marches toward (or merges into) a led host; and with the switch off it is left as it was.
func test_the_candlewake_computer_gathers_a_leaderless_band_to_a_led_host() -> void:
	var s := GameState.create(11, ["candlewake", CROWN], {"rulers": true, "officers": true})
	var host: Army = null
	for a in s.armies:
		if a.owner == "candlewake" and a.ruler == null:
			host = a
	var home := s.find_province(host.location)
	var near: Province = null
	for n in home.neighbors:
		var p := s.find_province(String(n))
		if p.owner == "" or p.owner == "candlewake":
			near = p
	near.owner = "candlewake"
	var band := Kit.army(s, "candlewake", near.id, ["wickwardens", "wickwardens"])
	WickRules.light(s, band)
	s.find_faction("candlewake").gold = 0
	AIPlayer.sweep_bands = false
	var before := AIPlayer.new().plan_orders(s, "candlewake", SeededRNG.new(5))
	AIPlayer.sweep_bands = true
	var after := AIPlayer.new().plan_orders(s, "candlewake", SeededRNG.new(5))
	var was: Array = before.filter(func(o): return o is MoveOrder and o.army_id == band.id)
	var now: Array = after.filter(func(o): return (o is MoveOrder and o.army_id == band.id) or (o is MusterOrder and o.from_army == band.id))
	if was.is_empty():
		assert_eq(now.size(), 1, "an idle band is given a way to its host")
		if now[0] is MoveOrder:
			assert_eq(now[0].to, host.location, "one step, to where the led host stands")
	else:
		assert_eq(now.size(), 1, "a band the plan already marches keeps one order")
	var r := TurnResolver.resolve(s, {"candlewake": after}, TurnResolver.seed_for_turn(s))
	assert_true(r.events.filter(func(e): return e.type == "order_rejected").is_empty(), "every order stands")


## 12-24: a band with no leader does not march on a rival alone, except on a turn that may end the game (AILand.breaking,
## AIRite.breaking), and an Ascension's guard is never swept off its place.
func test_the_gathering_stops_no_last_chance_march_and_moves_no_ascension_guard() -> void:
	AIPlayer.sweep_bands = true
	var s := GameState.create(11, ["candlewake", CROWN], {"rulers": true, "officers": true})
	var host: Army = s.armies.filter(func(a): return a.owner == "candlewake" and a.ruler == null)[0]
	host.commander = Unit.new(s.find_faction("candlewake").commander_type, "candlewake")
	var near: Province = s.find_province(String(s.find_province(host.location).neighbors[0]))
	near.owner = "candlewake"
	var band := Kit.army(s, "candlewake", near.id, ["wickwardens", "wickwardens"])
	WickRules.light(s, band)
	var ai := AIPlayer.new()
	ai._begin(s, "candlewake", SeededRNG.new(5), "normal")
	var swept := []
	ai._sweep_bands(swept)
	assert_eq(swept.size(), 1, "an idle band is gathered")
	ai._rite.standing[band.id] = true
	swept = []
	ai._sweep_bands(swept)
	assert_eq(swept.size(), 0, "but not a guard")
	ai._rite.standing.clear()
	var target: Province = null
	for n in near.neighbors:
		if String(n) != host.location:
			target = s.find_province(String(n))
	Kit.army(s, CROWN, target.id, ["knights"])
	ai._begin(s, "candlewake", SeededRNG.new(5), "normal")
	var march := MoveOrder.new(band.id, target.id)
	var planned := [march]
	ai._sweep_bands(planned)
	assert_false(planned.has(march), "alone on a rival: it stays")
	for part in [ai._race, ai._rite]:
		part.breaking = true
		planned = [march]
		ai._sweep_bands(planned)
		assert_true(planned.has(march), "the last chance: it goes")
		part.breaking = false
