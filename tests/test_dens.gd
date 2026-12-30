extends "res://tests/test_case.gd"
## 12-30, dens (rules/den_rules.gd): the Clans live in the land they have stripped, hold it, and raid out of it. Alex: "it could be a very interesting way
## to play the faction".

const CROWN := "kingdom"
const CLANS := "beasts"
const NUMBERS := ProsperityRules.NO_DENS + ":4:1:6:4:4:2"

var den: Province
var target: Province
var third: Province  # next to the den as well


## A board with a den of `n` on it, land of the Crown's next to it at prosperity `rich`, and nobody standing in either.
func _game(n: int = 3, rich: int = 4, flags: Dictionary = {}) -> GameState:
	var errors := []
	var s := GameState.create(23, [CROWN, CLANS], {"sieges": true, "rulers": true, "livelihoods": NUMBERS}.merged(flags, true), {}, errors)
	assert_eq(errors, [])
	den = null
	for p in s.provinces:
		var open: Array = Array(p.neighbors).map(func(id): return s.find_province(id)).filter(func(q): return q.owner.is_empty() and q.fort_level == 0 and not q.is_capital)
		if p.owner.is_empty() and p.fort_level == 0 and open.size() >= 2:
			den = p
			target = open[0]
			third = open[1]
			break
	den.owner = CLANS
	den.owned_since = 1
	den.prosperity = 1
	den.den = n
	for p in [target, third]:
		p.owner = CROWN
		p.owned_since = 1
		p.prosperity = rich
	s.current_turn = 6
	s.armies = s.armies.filter(func(a): return not [den.id, target.id, third.id].has(a.location))
	return s


## An army of `n` of `fid`'s first troop at `at`, led by a commander.
func _army(s: GameState, fid: String, at: String, n: int) -> Army:
	var a := Army.new()
	a.id = "%s-%d" % [fid, 90 + s.armies.size()]
	a.owner = fid
	a.location = at
	a.commander = Unit.new(s.find_faction(fid).commander_type, fid)
	for i in n:
		a.units.append(Unit.new(s.find_faction(fid).unit_types[0], fid))
	s.armies.append(a)
	return a


func _raids(out: Dictionary) -> Array:
	return out.events.filter(func(e): return e.type == "den_raid")


func _play(s: GameState, orders: Dictionary) -> GameState:
	_out = TurnResolver.resolve(s, orders, 9)
	assert_true(_out.new_state != null, str(_out.get("errors", [])))
	var errors := []
	assert_true(_out.new_state.validate(errors), str(errors))
	return _out.new_state

var _out := {}


func test_only_a_game_with_dens_has_them() -> void:
	var plain := GameState.create(23, [CROWN, CLANS], {"sieges": true, "rulers": true, "livelihoods": ProsperityRules.NO_DENS}, {}, [])
	assert_false(DenRules.on(plain), "a game begun before dens plays on without them")
	assert_true(DenRules.on(_game()))
	assert_true(LivelihoodRules.parse("on") == ProsperityRules.RULES and ProsperityRules.RULES.ends_with(DenRules.RULES), "new games have them")
	for bad in [":4", ":4:1:6:4:4:x", ":4:1:6:4:4:2:1:9", ":4:1:6:4:4"]:
		assert_eq(LivelihoodRules.parse(ProsperityRules.NO_DENS + bad), null, bad)


func test_stripped_land_fills_one_a_turn_to_four() -> void:
	var s := _game(0)
	for want in [1, 2, 3, 4, 4]:
		s = _play(s, {})
		assert_eq(s.find_province(den.id).den, want)
	for p in s.provinces:
		assert_true(p.den == 0 or DenRules.is_den(s, p), "nobody lives in %s" % p.id)
	assert_eq(s.find_province(target.id).den, 0, "the Crown's land has none")


func test_land_still_being_eaten_is_no_den() -> void:
	var s := _game(0)
	s.find_province(den.id).prosperity = 3
	s = _play(s, {})
	assert_eq([s.find_province(den.id).prosperity, s.find_province(den.id).den], [2, 0])
	s = _play(s, {})
	assert_eq([s.find_province(den.id).prosperity, s.find_province(den.id).den], [1, 1], "stripped: the first moves in")


func test_a_den_fights_for_its_land_and_loses_to_a_real_army() -> void:
	var s := _game(4)
	assert_eq(DefenseRules.levy_against(s, den.id, CROWN).units.size(), 4)
	var a := _army(s, CROWN, target.id, 10)
	var odds := Forecast.battle_odds(s, CROWN, [a.id], den.id)
	assert_true(bool(odds.ok) and float(odds.get("win", odds.get("chance", 1.0))) >= 0.9, str(odds))
	s = _play(s, {CROWN: [MoveOrder.new(a.id, den.id)]})
	assert_eq(s.find_province(den.id).owner, CROWN)
	assert_eq(s.find_province(den.id).den, 0)
	var fight: Array = _out.events.filter(func(e): return e.type == "battle")
	assert_eq(fight.size(), 1)
	if fight.size() == 1:
		assert_true(String(fight[0].text).contains("The den at %s fought too (4) and was wiped out." % den.name), fight[0].text)


func test_a_raid_eats_a_point_and_comes_home_and_takes_nothing() -> void:
	var s := _game(3, 4)
	var gold := s.find_faction(CLANS).gold
	s = _play(s, {CLANS: [RaidOrder.new(den.id, target.id)]})
	var hit := s.find_province(target.id)
	assert_eq([hit.owner, hit.prosperity], [CROWN, 3])
	assert_eq(s.find_province(den.id).den, 4, "all three home, and one more moved in")
	assert_eq(_raids(_out).size(), 1)
	var e: Dictionary = _raids(_out)[0]
	assert_eq([e.cause, e.numbers.gold, e.numbers.gold_before, e.numbers.back], ["ate", 20, gold, 3])
	assert_eq(e.factions, [CLANS, CROWN])
	assert_true(String(e.text).contains("ate 1 point of its prosperity (4 → 3) for 20 gold. 3 came home."), e.text)
	assert_false(s.armies.any(func(a): return DenRules.is_band(a.id)), "no band stays on the board")


func test_a_raid_beaten_by_an_army_brings_nobody_home() -> void:
	var s := _game(3, 4)
	_army(s, CROWN, target.id, 10)
	s = _play(s, {CLANS: [RaidOrder.new(den.id, target.id)]})
	assert_eq(s.find_province(target.id).prosperity, 4)
	assert_eq(s.find_province(den.id).den, 1, "the den fills again from nothing")
	assert_eq(_raids(_out)[0].cause, "beaten")
	assert_true(String(_raids(_out)[0].text).contains("None came home"), _raids(_out)[0].text)


func test_an_army_that_arrives_meanwhile_finds_it_empty_and_the_raiders_fight_for_it() -> void:
	var s := _game(4, 4)
	var a := _army(s, CROWN, third.id, 10)
	s = _play(s, {CLANS: [RaidOrder.new(den.id, target.id)], CROWN: [MoveOrder.new(a.id, den.id)]})
	var e: Dictionary = _raids(_out)[0]
	assert_eq([e.cause, e.numbers.squatter, e.numbers.back], ["ate", CROWN, 0])
	assert_eq(s.find_province(den.id).owner, CROWN, "they lost, so the den is the Crown's")
	assert_eq(_out.events.filter(func(x): return x.type == "battle").size(), 1, "one fight, on the way home")
	assert_true(String(e.text).contains("fell fighting for it"), e.text)
	# A lone commander can't hold it against four.
	s = _game(4, 4)
	a = _army(s, CROWN, third.id, 0)
	a.commander.current_hp = 1
	s = _play(s, {CLANS: [RaidOrder.new(den.id, target.id)], CROWN: [MoveOrder.new(a.id, den.id)]})
	assert_eq(s.find_province(den.id).owner, CLANS, "won back before anybody took it")
	assert_eq(s.find_army(a.id), null)
	assert_true(String(_raids(_out)[0].text).contains("won it back"), _raids(_out)[0].text)


func test_two_dens_eat_a_land_once_and_fight_together() -> void:
	var s := _game(4, 4)
	var second := third  # the board's corner has no other neighbour, so the two are made to touch the target
	if not second.neighbors.has(target.id):
		second.neighbors.append(target.id)
		target.neighbors.append(second.id)
	second.owner = CLANS
	second.prosperity = 1
	second.den = 4
	s.armies = s.armies.filter(func(a): return a.location != second.id)
	s = _play(s, {CLANS: [RaidOrder.new(den.id, target.id), RaidOrder.new(second.id, target.id)]})
	assert_eq(s.find_province(target.id).prosperity, 3)
	assert_eq(_raids(_out).map(func(e): return e.cause), ["ate", "nothing"])
	assert_eq([s.find_province(den.id).den, s.find_province(second.id).den], [4, 4])


func test_raiders_help_their_own_army_and_it_does_the_eating() -> void:
	var s := _game(4, 5)
	var a := _army(s, CLANS, den.id, 4)
	s = _play(s, {CLANS: [MoveOrder.new(a.id, target.id), RaidOrder.new(den.id, target.id)]})
	assert_eq(s.find_province(target.id).owner, CLANS)
	assert_eq(s.find_province(target.id).prosperity, 3, "the capture's two points, not the raid's as well")
	assert_eq(_raids(_out)[0].cause, "joined")


func test_a_raid_is_refused_with_a_reason() -> void:
	var s := _game(3, 4)
	var r := func(from: String, to: String): return String(DenRules.check_raid(s, CLANS, from, to).get("code", ""))
	assert_eq(r.call(den.id, target.id), "")
	target.fort_level = 1
	assert_eq(r.call(den.id, target.id), "walls")
	target.fort_level = 0
	target.prosperity = 1
	assert_eq(r.call(den.id, target.id), "nothing_to_eat")
	assert_eq(r.call(target.id, den.id), "not_yours")
	assert_eq(r.call(den.id, s.find_faction(CROWN).capital) in ["not_next_door", "walls"], true)
	assert_eq(String(OrderBook.check_order(s, CLANS, RaidOrder.new(den.id, third.id), [RaidOrder.new(den.id, third.id)]).code), "already_raiding")
	den.den = 0
	assert_eq(r.call(den.id, third.id), "empty_den")
	assert_eq(DenRules.targets(s, den), [])
	s.livelihoods = ProsperityRules.NO_DENS
	assert_eq(r.call(den.id, third.id), "no_dens")
	var out := TurnResolver.resolve(_game(0, 4), {CLANS: [RaidOrder.new(den.id, third.id)]}, 3)
	assert_eq(out.events.filter(func(e): return e.type == "order_rejected").size(), 1)


func test_the_green_path_holds_and_the_red_path_raids() -> void:
	var s := _game(4, 5, {"paths": true})
	assert_eq([DenRules.cap(s, CLANS), DenRules.meal(s, CLANS)], [4, 1])
	var base := DefenseRules.unit_type(CLANS)
	var f := s.find_faction(CLANS)
	f.researched = [{"node": "beasts_oath_grove", "turn": 1}, {"node": "beasts_thorn_wild", "turn": 2}]
	assert_true(DenRules.wild(s, CLANS))
	assert_eq([DenRules.cap(s, CLANS), DenRules.meal(s, CLANS)], [6, 1])
	assert_eq([DenRules.fighter(s, CLANS, false).defense, DenRules.fighter(s, CLANS, true).defense], [base.defense + 4, base.defense])
	assert_true(DenRules.card_tip(s, den).contains("Thorn Wild"))
	assert_true(AscensionRules.province_rule_sentence(s, CLANS).contains("Your dens hold 6 Hearthkin (not 4), with 4 more defense at home."))
	f.researched = [{"node": "beasts_oath_blood", "turn": 1}, {"node": "beasts_blood_pact", "turn": 2}]
	assert_eq([DenRules.cap(s, CLANS), DenRules.meal(s, CLANS)], [4, 2])
	assert_eq([DenRules.fighter(s, CLANS, false).attack, DenRules.fighter(s, CLANS, true).attack], [base.attack, base.attack + 4])
	assert_eq(int(DenRules.bite(s, CLANS, target).gold), 40)
	assert_true(AscensionRules.province_rule_sentence(s, CLANS).contains("raid with 4 more attack and eat 2 points a raid (not 1)."))
	assert_eq(TurnReportText.army_name(s, "raid-%s" % den.id), "the raiders from %s" % den.name)
	assert_eq(base.attack, DefenseData.STATS.attack, "the levy type itself is untouched")


func test_saves_orders_and_views_keep_it() -> void:
	var s := _game(3, 4)
	var errors := []
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), errors)
	assert_eq(errors, [])
	assert_eq(back.find_province(den.id).den, 3)
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(s.to_dict()))
	assert_false(target.to_dict(true).has("den"))
	var o = OrderBook.order_from_dict(RaidOrder.new(den.id, target.id).to_dict())
	assert_true(o is RaidOrder and o.from == den.id and o.to == target.id)
	var fog := _game(3, 4, {"fog": true})
	assert_eq(FogRules.view_state(fog, CLANS).find_province(den.id).den, 3, "their own")


func test_the_words_say_what_happens() -> void:
	var s := _game(3, 4)
	assert_eq(DenRules.card_text(s, den), "Den: 3 of 4 Hearthkin, 4 next turn")
	assert_true(DenRules.raid_text(s, den, target).contains("(4 → 3) for 20 gold"), DenRules.raid_text(s, den, target))
	assert_true(ProsperityRules.rule_text(ProsperityRules.RULES).contains("becomes a den"))
	assert_false(ProsperityRules.rule_text(ProsperityRules.NO_DENS).contains("den"))
	assert_true(DefenseRules.forecast_line(s, den, CROWN).contains("unless they are out raiding"))


func test_the_forecast_says_who_is_in_the_way_and_changes_nothing() -> void:
	var s := _game(4, 4)
	var before := JSON.stringify(s.to_dict())
	var free := Forecast.raid(s, CLANS, den.id, target.id)
	assert_true(bool(free.ok) and free.odds.is_empty() and String(free.text).contains("Nobody is there now"), str(free))
	assert_eq(JSON.stringify(s.to_dict()), before)
	_army(s, CROWN, target.id, 10)
	var met := Forecast.raid(s, CLANS, den.id, target.id)
	assert_eq(met.odds.label, "likely loss", str(met.odds))
	assert_true(String(met.text).contains("Somebody is there to stop them"), met.text)


func _plan(s: GameState) -> AIPlayer:
	var ai := AIPlayer.new()
	ai._begin(s, CLANS, SeededRNG.new(5), "normal")
	return ai


func test_the_computer_raids_what_it_can_beat_and_not_an_army() -> void:
	var s := _game(4, 4)
	third.prosperity = 5
	var given := _plan(s)._plan_raids()
	assert_eq(given.map(func(o): return o.to), [third.id], "the richest next door")
	_army(s, CROWN, third.id, 10)
	assert_eq(_plan(s)._plan_raids().map(func(o): return o.to), [target.id], "round the army")
	var orders := AIPlayer.new().plan_orders(s, CLANS, SeededRNG.new(5), "normal")
	assert_eq(orders.filter(func(o): return o is RaidOrder).size(), 1, "and it is in the turn it gives")


func test_a_rival_weighs_a_den_by_who_is_home() -> void:
	var s := _game(4, 4)
	var ai := AIPlayer.new()
	ai._begin(s, CROWN, SeededRNG.new(5), "normal")
	assert_true(ai._holds.has(den.id), "four at home are a price on it")
	den.den = 0
	ai = AIPlayer.new()
	ai._begin(s, CROWN, SeededRNG.new(5), "normal")
	assert_false(ai._holds.has(den.id), "an empty one is there for the taking")


func test_the_order_is_given_taken_back_and_numbered_like_any_other() -> void:
	var s := _game(3, 4)
	var c := OrdersController.new(s, CLANS)
	assert_eq(c.queue_raid(den.id, target.id), "")
	assert_true(c.queue_raid(den.id, third.id).contains("already raiding"))
	assert_eq(c.raid_index(den.id), 0)
	var m: Dictionary = OrderMarks.marks(c)[0]
	assert_eq([m["class"], m.number, m.place, m.board], ["raid", 1, target.id, "Raid"])
	assert_true(OrderGlance.line(c, 0).contains("likely unopposed"), OrderGlance.line(c, 0))
	assert_true(c.order_texts()[0].contains("(4 → 3) for 20 gold"), c.order_texts()[0])
	c.cancel(0)
	assert_eq(c.raid_index(den.id), -1)


func test_the_map_shows_who_is_home() -> void:
	var s := _game(3, 4)
	for viewer in [CLANS, CROWN]:
		var chip := DefenseChip.make(s, den.id, viewer)
		assert_true(chip != null and chip.label.text == "3", "for %s" % viewer)
		if chip != null:
			chip.set_raised(s, 1)
			assert_eq(chip.label.text, "3 out")
			chip.free()
	assert_eq(DefenseChip.make(s, target.id, CROWN), null)


# --- refills: nobody orders them ---

const SENDING := NUMBERS + ":1"


## A full den behind the border: `den`'s neighbour `third`, whose every neighbour is the Clans', and `den` itself on the border with `n` home.
func _behind(n: int, back: int = 4, numbers: String = SENDING) -> GameState:
	var s := _game(n, 4, {"livelihoods": numbers})
	third.owner = CLANS
	third.prosperity = 1
	third.den = back
	for id in third.neighbors:
		var q := s.find_province(id)
		if q.id != den.id and q.id != target.id:
			q.owner = CLANS
			q.owned_since = 1
			q.prosperity = 5  # still being eaten: no den for a few turns
	s.armies = s.armies.filter(func(a): return a.owner == s.find_province(a.location).owner)
	return s


func test_a_full_den_fills_the_border_by_itself() -> void:
	var s := _behind(0)
	assert_eq(DenRules.refills(s), {den.id: [third.id]})
	assert_eq(DenRules.next_count(s, den), 2, "its own next one, and the one that walks here")
	assert_true(DenRules.card_text(s, den).contains("0 of 4 Hearthkin, 2 next (1 sent)"), DenRules.card_text(s, den))
	assert_true(DenRules.card_text(s, third).contains("full (4), 1 more to %s" % den.name), DenRules.card_text(s, third))
	assert_true(DenRules.card_tip(s, den).contains("This turn they come from %s." % third.name), DenRules.card_tip(s, den))
	for want in [2, 4, 4]:
		s = _play(s, {})
		assert_eq([s.find_province(den.id).den, s.find_province(third.id).den], [want, 4], "and the sender stays full")


func test_no_refill_from_a_den_with_room_or_past_an_enemy_or_in_an_older_game() -> void:
	assert_eq(DenRules.refills(_behind(0, 3)), {}, "three at home: the next one stays")
	assert_eq(DenRules.refills(_behind(3)), {}, "its own next one fills it")
	assert_eq(DenRules.refills(_behind(0, 4, NUMBERS)), {}, "a game begun before refills")
	var s := _behind(0)
	_army(s, CROWN, den.id, 3)
	assert_eq(DenRules.refills(s), {}, "nobody walks into a den an enemy stands in")
	s = _behind(0)
	_army(s, CROWN, third.id, 3)
	assert_eq(DenRules.refills(s), {}, "or out of one")


func test_a_den_never_overflows() -> void:
	var s := _behind(2)
	var full := 0
	for p in s.provinces:
		if p.owner == CLANS and p.id != den.id and not ProsperityRules.is_home(s, p):
			p.prosperity = 1
			p.den = 4
			full += 1
	assert_true(full >= 1)
	assert_eq(DenRules.refills(s)[den.id].size(), 1, "room for one more after its own, however many are full")
	assert_eq(_play(s, {}).find_province(den.id).den, 4)


# --- sight: a den is seen as an army is ---

func test_a_rival_sees_a_den_as_it_sees_an_army() -> void:
	var s := _game(4, 4, {"fog": true})
	for row in [[FogRules.CLEAR, 4, "4", 4], [FogRules.GLIMPSE, 4, "3-4", 4], [FogRules.GLIMPSE, 1, "1-2", 2], [FogRules.VEILED, 1, "?", 4]]:
		den.den = row[1]
		var view := GameState.from_dict(s.to_dict())
		view.is_view = true
		view.view_of = CROWN
		var p := view.find_province(den.id)
		p.den = 0
		var seen := FogRules.den_as_seen(s, den, CROWN, row[0])
		p.den = int(seen.get("den", 0))
		p.den_seen = String(seen.get("den_seen", ""))
		assert_eq([DenRules.count_text(view, p), DenRules.count(view, p)], [row[2], row[3]], str(row))
		assert_false(DenRules.card_text(view, p).contains("next turn"), DenRules.card_text(view, p))
		var chip := DefenseChip.make(view, p.id, CROWN)
		assert_true(chip != null and chip.label.text == row[2], str(row))
		if chip != null:
			chip.free()
	assert_eq(FogRules.den_as_seen(s, den, CLANS, FogRules.VEILED), {"den": 1}, "your own is always yours to count")


func test_the_view_hides_what_is_out_of_sight() -> void:
	var s := _game(1, 4, {"fog": true})
	var sight := FogRules.sight(s, CROWN)
	var view := FogRules.view_state(s, CROWN)
	var errors := []
	assert_true(view.validate(errors), str(errors))
	assert_eq(view.find_province(den.id).den_seen, String(FogRules.den_as_seen(s, s.find_province(den.id), CROWN, sight[den.id]).get("den_seen", "")))
	var far: Province = null
	for p in s.provinces:
		if sight[p.id] == FogRules.VEILED and not p.is_capital and p.fort_level == 0:
			far = p
	assert_true(far != null, "somewhere is out of the Crown's sight")
	if far == null:
		return
	far.owner = CLANS
	far.owned_since = 1
	far.prosperity = 1
	far.den = 1
	var hidden := FogRules.view_state(s, CROWN).find_province(far.id)
	assert_eq([hidden.den, hidden.den_seen], [0, DenRules.HIDDEN], "the true number isn't in it")
	assert_false(JSON.stringify(FogRules.view_state(s, CLANS).to_dict()).contains("den_seen"))
