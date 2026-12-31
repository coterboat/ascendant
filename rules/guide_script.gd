class_name GuideScript
extends RefCounted
## 12-23 (docs/cloud-run-1223-firstgame.md): the guide of a guided first game, without its nodes: which step is due, which are done,
## what each points at and its words filled in. Pure code: it reads facts and changes nothing in the game, so it can be tested turn by
## turn (tests/test_first_game_script.gd). The words are all in FirstGameData.
##
## A step is DONE when the player has done the thing, whenever they did it: note() ticks every step the facts satisfy, not only the
## one on the card, so playing ahead, skipping and doing things in another order are all safe. A step is DUE when it is the first one
## neither done nor skipped whose turn has come ("from"), whose "after" steps are settled and that makes sense on the board now
## (_relevant). With none due, idle() names the nearest goal.
##
## FACTS (GuideHud builds them each time the screen changes; every key is optional but "state" and "fid"):
##   state      the player's view of the game at the start of the turn     board    the same with this turn's splits and merges
##   fid, turn, orders (this turn's), events (the last turn's report, the player's own)
##   army, province   what is selected     marching   a march is being picked     over    the game is over
##   did        {"watched", "chronicle", "research"}: things done on the screen this turn

var scenario := ""
var done := {}  # step id -> true
var skipped := {}
var stopped := false
const STORM_FROM := 0.75
const SPEND_ORDERS := 3  # recruits ordered this turn before the card stops asking for more
var _odds_key := ""
var _storm_wins := 0.0
var _camp_key := ""
var _camp_wins := 1.0
var _guard_seen := false  # the capital was going to stand empty: "guard" is done once somebody stays


func _init(p_scenario: String = "") -> void:
	scenario = p_scenario


func steps() -> Array:
	return FirstGameData.STEPS.get(scenario, [])


func step(id: String) -> Dictionary:
	for s in steps():
		if String(s.id) == id:
			return s
	return {}


func settled(id: String) -> bool:
	return done.has(id) or skipped.has(id)


func finished() -> bool:
	return steps().all(func(s): return settled(String(s.id)))


## {"done": steps settled, "all": every step}.
func count() -> Dictionary:
	return {"done": steps().filter(func(s): return settled(String(s.id))).size(), "all": steps().size()}


## Ticks every step the facts satisfy. Returns the ids newly done.
func note(facts: Dictionary) -> Array:
	var out := []
	if facts.get("state") == null:
		return out
	if not guarded(facts):
		_guard_seen = true
	for s in steps():
		var id := String(s.id)
		if not done.has(id) and _is_done(id, facts):
			done[id] = true
			out.append(id)
	return out


## The step to show now, or {} (idle).
func current(facts: Dictionary) -> Dictionary:
	if stopped or facts.get("state") == null or bool(facts.get("over", false)):
		return {}
	for s in steps():
		var id := String(s.id)
		if settled(id) or int(facts.get("turn", 1)) < int(s.get("from", 1)):
			continue
		if not Array(s.get("after", [])).all(func(a): return settled(String(a))):
			continue
		if _relevant(id, facts):
			return s
	return {}


func skip(id: String) -> void:
	if not step(id).is_empty():
		skipped[id] = true


## What goes in the settings file, and back (a loaded save goes on where the guide was).
func to_dict() -> Dictionary:
	return {"scenario": scenario, "done": done.keys(), "skipped": skipped.keys(), "stopped": stopped}


func restore(d: Dictionary) -> void:
	if String(d.get("scenario", "")) != scenario:
		return
	for key in ["done", "skipped"]:
		var into: Dictionary = get(key)
		into.clear()
		for id in Array(d.get(key, [])):
			if not step(String(id)).is_empty():
				into[String(id)] = true
	stopped = d.get("stopped", false) == true


# --- words ----------------------------------------------------------------------------------------------

## A step's sentence ("say") or its hover ("more"), its {names} filled in from the board.
func words(s: Dictionary, facts: Dictionary, key: String = "say") -> String:
	return Serial.cap(String(s.get(key, "")).format(names(facts)))


## The idle line's key in FirstGameData.IDLE: money lying idle first, then a leader for a crowd, then the march, then the seal.
func idle(facts: Dictionary) -> String:
	if _storm_ordered(facts):
		return "ordered"
	if settled("guard") and _owns(facts, capital(facts)) and not guarded(facts) and _gold(facts) >= 8:
		return "empty"
	if _nearest(facts) == 0 and _board(facts).find_province(enemy_capital(facts)).walls <= 0:
		return "breach"
	if camp_in_danger(facts):
		return "danger"
	var bought := _orders(facts).filter(func(o): return o is RecruitOrder).size()
	if bought < SPEND_ORDERS and int(facts.get("turn", 1)) > 1 and not muster_place(facts).is_empty():
		var crowd := unled_army(facts)
		if crowd != null and not _orders(facts).any(func(o): return o is RecruitOrder and _is_commander(facts, o.unit_type_id)) and _gold(facts) >= 45 and [muster_place(facts), capital(facts)].has(crowd.location) and _owns(facts, crowd.location):
			return "lead"
		if crowd == null and _front_wants_leader(facts):
			return "lead_front"
		if _gold(facts) >= 30:
			return "spend" if _nearest(facts) > 0 else "spend_siege"
	if _nearest(facts) == 0 and _spare_army(facts) == null and _ruler_could_come(facts):
		return "ruler_too"
	if _spare_army(facts) != null and (_owns(facts, fort_id(facts)) or _nearest(facts) == 0):
		return "camp" if _nearest(facts) == 0 else "push"
	if _nearest(facts) == 0 and _board(facts).find_province(enemy_capital(facts)).walls > 0:
		return "wait"
	return "ordered" if not _orders(facts).is_empty() else "land"


## 12-30, the led march: whether soldiers bought at the captured fort would find nobody there to lead them out, with the gold for a leader.
static func _front_wants_leader(facts: Dictionary) -> bool:
	var at := muster_place(facts)
	return OfficerRules.led_march_on(_board(facts)) and at != capital(facts) and _gold(facts) >= 45 \
		and not _orders(facts).any(func(o): return o is RecruitOrder and _is_commander(facts, o.unit_type_id)) \
		and not Array(_board(facts).armies).any(func(a): return a.owner == String(facts.fid) and a.location == at and (a.commander != null or a.ruler != null) and not _marching_out(facts, a.id))


## An army that could march on the enemy now: fit, not there yet, no march given, and not the last one in the capital.
static func _ruler_could_come(facts: Dictionary) -> bool:
	var lord := _ruler(facts)
	return lord != null and lord.location != enemy_capital(facts) and not _marching_out(facts, lord.id)


static func _spare_army(facts: Dictionary) -> Army:
	var hurt := hurt_army(facts)
	for a in _able(facts, _armies(facts)):
		if a.location != enemy_capital(facts) and a.location != capital(facts) and not _marching_out(facts, a.id) and a != hurt and not a.units.is_empty():
			return a
	return null


func idle_words(facts: Dictionary) -> String:
	return Serial.cap(String(FirstGameData.IDLE[idle(facts)]).format(names(facts)))


## Every {name} the lines may use, from the player's own view of the board.
func names(facts: Dictionary) -> Dictionary:
	var state: GameState = _board(facts)
	var fid := String(facts.get("fid", ""))
	var f := state.find_faction(fid) if state != null else null
	var out := {"fought": "Your army has fought.", "flame": 1, "waiting": "", "walls": "full strength", "far_place": "home", "unled_place": "home", "ruler": "Your ruler", "unled_host": "One host", "fed": "", "far": "your second army", "near": "the front", "muster": "your fort", "main": "your army", "target": "the next province", "next": "the next province", "gold": "some", "capital": "your capital", "unled": "One of your armies",
		"units": "many", "command": "fewer", "hurt": "Your army", "over": "Your army", "together": "one place", "fort": "the fort",
		"enemy": "the enemy capital", "command_rule": OfficerRules.command_rule(), "alone": OfficerData.COMMAND_NONE}
	if f == null:
		return out
	out.gold = f.gold
	for pair in [["capital", f.capital], ["fort", fort_id(facts)], ["enemy", enemy_capital(facts)], ["target", first_target(facts)], ["next", next_place(facts)]]:
		var p := state.find_province(String(pair[1]))
		if p != null:
			out[pair[0]] = p.name
	for pair in [["main", main_army(facts)], ["unled", unled_army(facts)], ["hurt", hurt_army(facts)], ["over", over_army(facts)]]:
		if pair[1] != null:
			out[pair[0]] = TurnReportText.army_name(state, pair[1].id)
	for key in ["unled", "over", "hurt"]:
		out[key] = Serial.cap(String(out[key]))
	var crowded := unled_army(facts)  # the hire step is about it; the split step waits until it is led
	if crowded == null or (OfficerRules.led_march_on(state) and settled("hire") and over_army(facts) != null):
		crowded = over_army(facts)
	if crowded != null:
		var c := OfficerRules.armies_command(state, [crowded])
		out.units = int(c.get("units", crowded.units.size()))
		out.command = int(c.get("command", 0))
	var fight := own_battle(facts)
	if not fight.is_empty():
		var where := state.find_province(String(Array(fight.get("provinces", [""]))[0]))
		out.fought = String(FirstGameData.FOUGHT["won" if String(fight.get("numbers", {}).get("winner", "")) == fid else "lost"]).format(
			{"place": where.name if where != null else "the border"})
	var main := main_army(facts)
	out["walls"] = state.find_province(enemy_capital(facts)).walls
	out["flame"] = main.flame if main != null and main.flame >= 0 else 0
	out["waiting"] = String(FirstGameData.WAITING["harbour" if main != null and WickRules.harbour(state, fid, main.location) else "open"])
	var second := far_army(facts, first_target(facts)) if not first_target(facts).is_empty() else null
	out["far_place"] = state.find_province(second.location).name if second != null else "home"
	out["ruler"] = Serial.cap(RulerRules.current_name(state, fid)) if f.has_ruler() else "Your ruler"
	out["unled_host"] = "The smaller host"
	for a in _armies(facts):
		if a.commander == null:
			out["unled_host"] = Serial.cap(TurnReportText.army_name(state, a.id))
			break
	var ate: Dictionary = fight.get("numbers", {}).get("fed", {})
	out["fed"] = String(FirstGameData.FED["fed" if not ate.is_empty() else ("won" if String(fight.get("numbers", {}).get("winner", "")) == fid else "none")]).format(ate)
	var behind := far_army(facts)
	if behind != null:
		out.far = TurnReportText.army_name(state, behind.id)
		out.near = state.find_province(near_place(facts)).name
	var muster := state.find_province(muster_place(facts))
	if muster != null:
		out.muster = muster.name
	out.gold = _gold(facts)
	var crowd := unled_army(facts)
	out["unled_place"] = state.find_province(crowd.location).name if crowd != null else "home"
	var both := pair_place(facts)
	if not both.is_empty():
		out.together = state.find_province(both).name
	var join := joiner(facts)
	out["join_why"] = "Two of your armies stand at %s." % out.together
	if join != null and not _can_go(facts, join):
		out["join_why"] = "%s has no leader, so it can't march." % Serial.cap(TurnReportText.army_name(state, join.id))
	out["join"] = "one"
	if join != null:
		out["join"] = TurnReportText.army_name(state, join.id)
	return out


# --- where the pointer goes -------------------------------------------------------------------------------

## What to point at for step `id`, best first: [[kind, argument, POINTS key]]. The screen shows the first one it can find. Kinds:
## "army" (an army id), "province" (an id: a place to march to), "plate" (an id: its name plate, for its card), "card" (a control's name in the open card), "seal", "research", "pick", "queue", "watch",
## "storm".
func points(id: String, facts: Dictionary) -> Array:
	if id.is_empty():
		return idle_points(facts)
	var picked := _board(facts).find_army(String(facts.get("army", "")))
	var mine: bool = picked != null and picked.owner == String(facts.get("fid", ""))
	var cap := capital(facts)
	match id:
		"read":
			return _army_point(main_army(facts))
		"hunt", "feed", "burn":
			if id == "burn" and _host_left(facts):
				return points("vigil", facts)  # the ruler goes too
			return _march_points(facts, first_target(facts) if id == "hunt" else enemy_capital(facts), "target")
		"pair":
			var second := far_army(facts, first_target(facts))
			if second == null:
				return []
			return _march_points(facts, first_target(facts), "target") if picked != null and picked.id == second.id else _army_point(second)
		"ruler":
			var king := _ruler(facts)
			if king == null:
				return []
			if picked == null or picked.id != king.id:
				return [["army", king.id, "ruler"]]
			var way := ["province", next_hop(facts, king.location, enemy_capital(facts)), "target"]
			return [way] if bool(facts.get("marching", false)) else [["card", "MarchButton", "march"], way]
		"vigil":
			var lord := _ruler(facts)
			if lord == null:
				return []
			if picked == null or picked.id != lord.id:
				return [["army", lord.id, "ruler"]]
			var after := _host_goes(facts)
			return [["province", after, "target"]] if bool(facts.get("marching", false)) else [["card", "MarchButton", "march"], ["province", after, "target"]]
		"march":
			return _march_points(facts, first_target(facts), "target")
		"gather":
			var behind := far_army(facts)
			if behind == null:
				return []
			if picked != null and picked.id == behind.id:
				return _march_points(facts, near_place(facts), "target")
			return _army_point(behind)
		"rest":
			return [["seal", "", "seal"]] if not _orders(facts).is_empty() else []
		"fort":
			var ready := _able(facts, at_front(facts)).filter(func(a): return not _marching_out(facts, a.id) and a.location != fort_id(facts))
			if ready.is_empty():  # everyone who can reach it this turn is on the way
				return [["seal", "", "seal"]] if not _orders(facts).is_empty() else _march_points(facts, fort_id(facts), "fort")
			if mine and at_front(facts).has(picked):
				return [["card", "BringButton", "bring"]] + _march_points(facts, fort_id(facts), "fort")
			return _army_point(ready[0])
		"advance", "siege":
			if id == "siege" and _vigil_left_behind(facts):
				return points("vigil", facts)
			return _march_points(facts, enemy_capital(facts), "enemy")
		"win":
			var there := _army_at(facts, enemy_capital(facts))
			for o in _orders(facts):
				if there == null and o is MoveOrder and o.to == enemy_capital(facts):
					there = _board(facts).find_army(o.army_id)
				if o is SiegeOrder:
					return [["seal", "", "seal"]]  # the storm is ordered
			if there != null and mine and (picked.id == there.id or picked.location == enemy_capital(facts)):
				return [["storm", enemy_capital(facts), "storm"]]
			return [["storm", enemy_capital(facts), "storm"]] + _army_point(there)
		"seal":
			return [["seal", "", "seal"]]
		"result":
			return [["watch", "", "watch"]]
		"recruit", "guard":
			return [["card", "Recruit_%s" % soldier(facts), "unit"], ["card", "RecruitButton", "recruit"]] if String(facts.get("province", "")) == cap \
				else [["plate", cap, "capital"]]
		"hire":
			return [["card", "Hire_%s" % leader(facts), "hire"], ["card", "RecruitButton", "recruit"]] if String(facts.get("province", "")) == cap \
				else [["plate", cap, "capital"]]
		"research":
			return [["pick", "", "pick"], ["research", "", "research"]]
		"queue":
			return [["queue", "", "queue"], ["research", "", "research"]]
		"split":
			var over := over_army(facts)
			if mine and over != null and picked.id == over.id:
				return [["card", "SplitButton", "split"]]
			return _army_point(over)
		"merge":
			var join := joiner(facts)
			if mine and join != null and picked.id == join.id:
				return [["card", "MergeAllButton", "merge"]]
			return _army_point(join)
	return []


## With no step due: where to spend, or the seal once the orders are in.
func idle_points(facts: Dictionary) -> Array:
	match idle(facts):
		"empty":
			return points("guard", facts)
		"spend", "spend_siege", "lead", "lead_front":
			var lead := idle(facts).begins_with("lead")
			var at := unled_army(facts).location if idle(facts) == "lead" else muster_place(facts)
			if String(facts.get("province", "")) == at:
				return [["card", "Hire_%s" % leader(facts), "hire"] if lead else ["card", "Recruit_%s" % soldier(facts), "unit"], ["card", "RecruitButton", "recruit"]]
			return [["plate", at, "muster"]]
		"ordered", "wait", "breach":
			return [["seal", "", "seal"]]
		"ruler_too":
			return points("ruler", facts)
		"push", "camp", "danger":
			return _march_points(facts, enemy_capital(facts), "enemy")
	return []


func _army_point(a: Army) -> Array:
	return [["army", a.id, "army"]] if a != null else []


## A march toward `to`: pick an army, press March, click the place, or the next place on the way there.
func _march_points(facts: Dictionary, to: String, what: String) -> Array:
	if to.is_empty():
		return []
	var picked := _board(facts).find_army(String(facts.get("army", "")))
	if picked != null and _armies(facts).has(picked) and picked.location != to and _can_go(facts, picked):
		var hop := next_hop(facts, picked.location, to)
		var spot := ["province", hop, what if hop == to else ("target" if hop == next_place(facts) else "way")]
		if bool(facts.get("marching", false)):
			return [spot]
		if not _marching_out(facts, picked.id):
			return [["card", "MarchButton", "march"], spot]
	var best: Army = null  # the strongest first: a handful sent ahead alone is lost
	for a in _able(facts, _armies(facts)):
		if not _marching_out(facts, a.id) and a.location != to and not _last_guard(facts, a) and (best == null or _weight([a]) > _weight([best])):
			best = a
	return _army_point(best)


# --- what is true on the board -----------------------------------------------------------------------------

static func _board(facts: Dictionary) -> GameState:
	var b = facts.get("board")
	return b if b != null else facts.get("state")


static func _orders(facts: Dictionary) -> Array:
	return Array(facts.get("orders", []))


static func _events(facts: Dictionary) -> Array:
	return Array(facts.get("events", []))


## The player's armies that have soldiers (not the ruler's, nor a commander left on his own), in id order.
static func _armies(facts: Dictionary) -> Array:
	var fid := String(facts.get("fid", ""))
	var out: Array = Array(_board(facts).armies).filter(func(a): return a.owner == fid and a.ruler == null and not a.units.is_empty())
	out.sort_custom(func(a, b): return a.id < b.id)
	return out


static func capital(facts: Dictionary) -> String:
	var f := _board(facts).find_faction(String(facts.get("fid", "")))
	return f.capital if f != null else ""


static func enemy_capital(facts: Dictionary) -> String:
	for f in _board(facts).factions:
		if f.id != String(facts.get("fid", "")):
			return f.capital
	return ""


## The map's one fort outside the capitals.
static func fort_id(facts: Dictionary) -> String:
	for p in _board(facts).provinces:
		if p.fort_level > 0 and not p.is_capital:
			return p.id
	return ""


static func _owns(facts: Dictionary, pid: String) -> bool:
	var p := _board(facts).find_province(pid)
	return p != null and p.owner == String(facts.get("fid", ""))


## Whether `a` can march this turn: always, but under the led march (12-30) not an army nobody leads. The guide never asks for its march.
static func _can_go(facts: Dictionary, a: Army) -> bool:
	if not OfficerRules.needs_leader(_board(facts), a) or _marching_out(facts, a.id):
		return true
	var lord := _ruler(facts)
	return lord != null and lord.location == a.location and not _marching_out(facts, lord.id)


static func _able(facts: Dictionary, armies: Array) -> Array:
	return armies.filter(func(a): return _can_go(facts, a))


## A rough count of how big armies are, to send the biggest first: a unit 1, a leader 2.
static func _weight(armies: Array) -> int:
	var n := 0
	for a in armies:
		n += a.units.size() + (2 if a.commander != null else 0)
	return n


## Whether the player's camp at the enemy's capital, with those marching in this turn, should storm now: the game's own forecast says it wins at least STORM_FROM of its
## tries. Worked out once for each turn's camp, since a forecast is 24 fights.
func ready_to_storm(facts: Dictionary) -> bool:
	var goal := enemy_capital(facts)
	var camp := _armies(facts).filter(func(a): return a.location == goal and not _marching_out(facts, a.id))
	var coming := _orders(facts).filter(func(o): return (o is MoveOrder and o.to == goal) or o is MusterOrder)
	if (camp.is_empty() and coming.is_empty()) or _board(facts).find_province(goal).walls <= 0:
		return false
	var key := "%d|%s|%d|%d" % [int(facts.get("turn", 0)), ",".join(PackedStringArray(camp.map(func(a): return a.id))), _board(facts).find_province(goal).walls, coming.size()]
	if key != _odds_key:
		_odds_key = key
		_storm_wins = float(Forecast.storm_odds(facts.state, String(facts.fid), goal, _orders(facts)).get("win_rate", 0.0))
	return _storm_wins >= STORM_FROM


## Whether the camp at the enemy's capital, with those marching in this turn, would more likely lose than win if the garrison sallied out: the
## odds its own card gives (Forecast.breach_odds). Worked out once for each turn's camp, as ready_to_storm.
func camp_in_danger(facts: Dictionary) -> bool:
	var goal := enemy_capital(facts)
	var camp := _armies(facts).filter(func(a): return a.location == goal and not _marching_out(facts, a.id))
	if camp.is_empty() or _board(facts).find_province(goal).walls <= 0:
		return false
	var coming := _orders(facts).filter(func(o): return o is MoveOrder and o.to == goal)
	var key := "%d|%s|%s" % [int(facts.get("turn", 0)), ",".join(PackedStringArray(camp.map(func(a): return a.id))), ",".join(PackedStringArray(coming.map(func(o): return o.army_id)))]
	if key != _camp_key:
		_camp_key = key
		_camp_wins = float(Forecast.breach_odds(facts.state, String(facts.fid), goal, _orders(facts)).get("win_rate", 1.0))
	return _camp_wins < 0.5


## How many marches `from` is from `to`.
static func steps_to(facts: Dictionary, from: String, to: String) -> int:
	return int(_distances(facts, to).get(from, 99))


static func _distances(facts: Dictionary, to: String) -> Dictionary:
	var board := _board(facts)
	var out := {to: 0}
	var edge := [to]
	while not edge.is_empty():
		var at: String = edge.pop_front()
		for n in board.find_province(at).neighbors:
			if not out.has(String(n)):
				out[String(n)] = int(out[at]) + 1
				edge.append(String(n))
	return out


## The next place on the shortest way from `from` to `to`: the player's own land first, then the smallest garrison.
static func next_hop(facts: Dictionary, from: String, to: String) -> String:
	var far := _distances(facts, to)
	var board := _board(facts)
	var best := ""
	var least := 1 << 30
	for n in board.find_province(from).neighbors:
		if int(far.get(String(n), 99)) >= int(far.get(from, 99)):
			continue
		var size := 0
		for a in board.armies:
			if a.location == String(n) and a.owner != String(facts.get("fid", "")):
				size += a.units.size()
		if size < least:
			least = size
			best = String(n)
	return best


## The next place on the way to the enemy's capital from the army nearest to it.
static func next_place(facts: Dictionary) -> String:
	var goal := enemy_capital(facts)
	var near: Army = null
	for a in _armies(facts):
		if near == null or steps_to(facts, a.location, goal) < steps_to(facts, near.location, goal):
			near = a
	return next_hop(facts, near.location, goal) if near != null and near.location != goal else goal


static func _nearest(facts: Dictionary) -> int:
	var least := 99
	for a in _armies(facts):
		least = mini(least, steps_to(facts, a.location, enemy_capital(facts)))
	return least


## The first army with a leader, else the first army.
static func main_army(facts: Dictionary) -> Army:
	var list := _armies(facts)
	for a in list:
		if a.commander != null:
			return a
	return list[0] if not list.is_empty() else null


## The province next to the main army whose garrison is smallest: the first fight.
static func first_target(facts: Dictionary) -> String:
	var a := main_army(facts)
	if a == null:
		return ""
	var board := _board(facts)
	var best := ""
	var least := 1 << 30
	for n in board.find_province(a.location).neighbors:
		var p := board.find_province(String(n))
		if p.owner == a.owner:
			continue
		var g := board.garrison_at(p.id)
		var size := g.units.size() if g != null else 0
		if size < least:
			least = size
			best = p.id
	return best


## An army with more units than a side without a leader can hold, and nobody leading it.
## Under the led march (12-30) any army of two or more nobody leads, since it can't march: first those where a leader can be hired.
static func unled_army(facts: Dictionary) -> Army:
	if OfficerRules.led_march_on(_board(facts)):
		var stuck := _armies(facts).filter(func(a): return a.units.size() > 1 and not _can_go(facts, a) \
			and not (a.units.size() <= OfficerData.COMMAND_NONE and _last_guard(facts, a)))  # a small garrison at home needs no leader
		var here := stuck.filter(func(a): return OfficerRules.hires_at(_board(facts), a.owner, a.location))
		return (here + stuck)[0] if not stuck.is_empty() else null
	for a in _armies(facts):
		if a.commander == null and a.units.size() > OfficerData.COMMAND_NONE and OfficerRules.leading_ruler(_board(facts), a) == null:
			return a
	return null


## An army led, but by someone who holds fewer units than it has.
static func over_army(facts: Dictionary) -> Army:
	for a in _armies(facts):
		if a.commander != null and a.units.size() > LeaderRules.commands(_board(facts), a):
			return a
	return null


## The worst hurt army without a march this turn, once it has lost a tenth of its health.
static func hurt_army(facts: Dictionary) -> Army:
	var best: Army = null
	var most := 0.1
	for a in _armies(facts):
		var hp := 0
		var full := 0
		for u in a.units + ([a.commander] if a.commander != null else []):
			hp += u.current_hp
			full += u.type.hp
		var lost := 1.0 - float(hp) / maxf(1.0, float(full))
		if lost >= most and not _marching_out(facts, a.id):
			most = lost
			best = a
	return best


## Where two of the player's armies stand together ("" nowhere).
static func pair_place(facts: Dictionary) -> String:
	for a in _armies(facts):  # 12-30: first where an army nobody leads could join a led one
		if not _can_go(facts, a) and _armies(facts).any(func(b): return b.id != a.id and b.location == a.location and b.commander != null and not _marching_out(facts, b.id)):
			return a.location
	var seen := {}
	for a in _armies(facts):
		if seen.has(a.location):
			return a.location
		seen[a.location] = true
	return ""


## The player's armies that stand next to the fort, or on it.
static func at_front(facts: Dictionary) -> Array:
	var fort := _board(facts).find_province(fort_id(facts))
	return _armies(facts).filter(func(a): return fort != null and (a.location == fort.id or fort.neighbors.has(a.location)))


## How many of the player's armies are at the front, or on their way there this turn.
static func _coming_up(facts: Dictionary) -> int:
	var fort := _board(facts).find_province(fort_id(facts))
	var n := at_front(facts).size()
	for o in _orders(facts):
		var a := _board(facts).find_army(o.army_id) if o is MoveOrder else null
		if a != null and a.ruler == null and fort != null and (o.to == fort.id or fort.neighbors.has(o.to)) and not at_front(facts).has(a):
			n += 1
	return n


## The biggest army that is not at the front yet and has no march (null for none); with `beside`, the biggest that could join a march on
## that province and has none.
static func far_army(facts: Dictionary, beside: String = "") -> Army:
	var front := at_front(facts) if beside.is_empty() else _armies(facts).filter(func(a): return not _board(facts).find_province(beside).neighbors.has(a.location))
	var best: Army = null
	for a in _able(facts, _armies(facts)):
		if not front.has(a) and not _marching_out(facts, a.id) and (best == null or a.units.size() > best.units.size()):
			best = a
	return best


static func _ruler(facts: Dictionary) -> Army:
	return RulerRules.ruler_army(_board(facts), String(facts.get("fid", "")))


## Whether a host marches on the enemy's capital while a ruler who could keep its flame alight, one march off, has no order yet.
static func _vigil_left_behind(facts: Dictionary) -> bool:
	var lady := _ruler(facts)
	var goal := enemy_capital(facts)
	return lady != null and _host_goes(facts) == goal and not _marching_out(facts, lady.id) and steps_to(facts, lady.location, goal) == 1 \
			and not WickRules.vigil_floors(_board(facts)).is_empty()


## Whether the main army and all that stood with it have their march.
static func _host_left(facts: Dictionary) -> bool:
	var main := main_army(facts)
	return main != null and _able(facts, _armies(facts)).all(func(a): return a.location != main.location or _marching_out(facts, a.id))


## Where the player's marching army goes this turn: the ruler goes with it ("" when none marches).
static func _host_goes(facts: Dictionary) -> String:
	var lord := _ruler(facts)
	for o in _orders(facts):
		if o is MoveOrder and (lord == null or o.army_id != lord.id):
			return o.to
	return ""


## Where the far army should go: where the army at the front stands if it is one march away, else the first land of the player's on the way.
static func near_place(facts: Dictionary) -> String:
	var far := far_army(facts)
	if far == null:
		return ""
	var by := _board(facts).find_province(far.location).neighbors
	for a in at_front(facts):
		if by.has(a.location):
			return a.location
	var fort := _board(facts).find_province(fort_id(facts))
	for n in by:
		if fort != null and fort.neighbors.has(n) and _owns(facts, String(n)):
			return String(n)
	return String(by[0])


## The player's own battle of last turn, or {}.
static func own_battle(facts: Dictionary) -> Dictionary:
	for e in _events(facts):
		if ["battle", "border_battle"].has(String(e.get("type", ""))) and Array(e.get("factions", [])).has(facts.fid):
			return e
	return {}


## Whether every one of `armies` already has its march to `to`: there is nothing left to say about it but End turn.
static func _all_sent(facts: Dictionary, armies: Array, to: String) -> bool:
	return not armies.is_empty() and armies.all(func(a): return _orders(facts).any(func(o): return o is MoveOrder and o.army_id == a.id and o.to == to))


## Whether `a` is all that would hold the capital: the guide never sends it off by itself.
static func _last_guard(facts: Dictionary, a: Army) -> bool:
	if a.location != capital(facts):
		return false
	return not Array(_board(facts).armies).any(func(b): return b.owner == a.owner and b.id != a.id and b.location == a.location and not _marching_out(facts, b.id))


## Of the player's armies that stand together, the one to merge into the other: one without a leader first, then the smallest.
static func joiner(facts: Dictionary) -> Army:
	var best: Army = null
	for a in _armies(facts):
		if a.location != pair_place(facts):
			continue
		if best == null or (a.commander == null) != (best.commander == null):
			best = a if best == null or a.commander == null else best
		elif a.units.size() < best.units.size():
			best = a
	return best


## Whether anyone stays in the capital when the turn ends: an army without a march, or a recruit ordered there.
static func guarded(facts: Dictionary) -> bool:
	var cap := capital(facts)
	var fid := String(facts.get("fid", ""))
	return Array(_board(facts).armies).any(func(a): return a.owner == fid and a.location == cap and not _marching_out(facts, a.id)) \
		or _orders(facts).any(func(o): return (o is RecruitOrder and (o.at.is_empty() or o.at == cap)) or (o is MoveOrder and o.to == cap))


static func _army_at(facts: Dictionary, pid: String) -> Army:
	for a in _armies(facts):
		if a.location == pid:
			return a
	return null


static func _storm_ordered(facts: Dictionary) -> bool:
	return _orders(facts).any(func(o): return o is SiegeOrder and o.is_storm())


static func _marching_out(facts: Dictionary, army_id: String) -> bool:
	return _orders(facts).any(func(o): return o is MoveOrder and o.army_id == army_id)


static func _own_event(facts: Dictionary, type: String) -> bool:
	return _events(facts).any(func(e): return String(e.get("type", "")) == type and Array(e.get("factions", [])).has(facts.fid))


# --- due and done -----------------------------------------------------------------------------------------

## Whether the step makes sense on the board now. A step that doesn't is passed over and comes back when it does.
func _relevant(id: String, facts: Dictionary) -> bool:
	match id:
		"read", "march", "hunt":
			return main_army(facts) != null and not first_target(facts).is_empty()
		"seal":
			return not _orders(facts).is_empty()
		"pair":
			return int(facts.get("turn", 1)) == 1 and far_army(facts, first_target(facts)) != null
		"vigil":
			var lord := _ruler(facts)
			return lord != null and not _host_goes(facts).is_empty() and not _marching_out(facts, lord.id) \
				and _board(facts).find_province(lord.location).neighbors.has(_host_goes(facts))
		"ruler":
			var king := _ruler(facts)
			return king != null and not _marching_out(facts, king.id) and steps_to(facts, king.location, enemy_capital(facts)) > maxi(1, _nearest(facts))
		"advance":
			return _able(facts, _armies(facts)).any(func(a): return not _marching_out(facts, a.id) and not _last_guard(facts, a) and steps_to(facts, a.location, enemy_capital(facts)) == _nearest(facts))
		"feed":
			return _nearest(facts) >= 1 and String(own_battle(facts).get("numbers", {}).get("winner", "")) == String(facts.fid)
		"burn":
			return _nearest(facts) >= 1 and main_army(facts) != null and main_army(facts).flame > 1
		"result":
			return not own_battle(facts).is_empty()
		"recruit":
			return _owns(facts, capital(facts)) and _gold(facts) >= 8
		"hire":
			return unled_army(facts) != null and _owns(facts, capital(facts)) and _gold(facts) >= 45
		"research", "queue":
			return _board(facts).paths
		"rest":
			return hurt_army(facts) != null
		"guard":
			return _owns(facts, capital(facts)) and not guarded(facts)
		"siege":
			return _nearest(facts) == 1 and _vigil_left_behind(facts) or _nearest(facts) == 1 and not _all_sent(facts, _able(facts, _armies(facts)).filter(func(a): return steps_to(facts, a.location, enemy_capital(facts)) == 1), enemy_capital(facts))
		"win":
			return not _storm_ordered(facts) and ready_to_storm(facts)
		"split":
			return over_army(facts) != null
		"merge":
			return not pair_place(facts).is_empty()
		"gather":
			return far_army(facts) != null and _coming_up(facts) < 2
		"fort":
			return not fort_id(facts).is_empty() and not _all_sent(facts, _able(facts, at_front(facts)), fort_id(facts)) and (at_front(facts).size() > 1 or _coming_up(facts) + (1 if far_army(facts) != null else 0) < 2)
	return true


func _is_done(id: String, facts: Dictionary) -> bool:
	var turn := int(facts.get("turn", 1))
	var did: Dictionary = facts.get("did", {})
	var orders := _orders(facts)
	match id:
		"read":
			var a := _board(facts).find_army(String(facts.get("army", "")))
			return (a != null and a.owner == facts.fid) or orders.any(func(o): return o is MoveOrder) or turn > 1
		"march", "hunt":
			return orders.any(func(o): return o is MoveOrder)
		"pair":
			return orders.filter(func(o): return o is MoveOrder).size() > 1
		"vigil", "ruler":
			var lord := _ruler(facts)
			return lord != null and orders.any(func(o): return o is MoveOrder and o.army_id == lord.id)
		"feed":
			return turn > 1 and _host_left(facts)
		"burn":
			var lady := _ruler(facts)
			return turn > 1 and _host_left(facts) and (lady == null or _marching_out(facts, lady.id) or lady.location == _host_goes(facts))
		"seal":
			return turn > 1
		"result":
			return did.has("watched") or did.has("chronicle") or (turn > 1 and not orders.is_empty())
		"recruit":
			return orders.any(func(o): return o is RecruitOrder and not _is_commander(facts, o.unit_type_id))
		"hire":
			return orders.any(func(o): return o is RecruitOrder and _is_commander(facts, o.unit_type_id))
		"research":
			return orders.any(func(o): return o is ResearchOrder and not o.auto)
		"queue":
			return orders.any(func(o): return o is ResearchOrder and o.sets_queue and not o.queue.is_empty())
		"rest":
			return _own_event(facts, "mended")
		"split":
			return orders.any(func(o): return o is MusterOrder and o.kind == MusterOrder.TRANSFER)
		"merge":
			return orders.any(func(o): return o is MusterOrder and o.kind == MusterOrder.MERGE)
		"guard":
			return _guard_seen and guarded(facts)
		"gather":
			return _coming_up(facts) > 1 or _owns(facts, fort_id(facts))
		"fort":
			return _owns(facts, fort_id(facts))
		"advance":
			return _nearest(facts) <= 1 or bool(facts.get("over", false))
		"siege":
			return _own_event(facts, "siege_started") or ready_to_storm(facts) or orders.any(func(o): return o is SiegeOrder) or bool(facts.get("over", false))
		"win":
			return bool(facts.get("over", false)) and _owns(facts, enemy_capital(facts))
	return false


## The kinds the pointer picks when it shows how to buy: the faction's first soldier, and its usual commander.
static func soldier(facts: Dictionary) -> String:
	return _board(facts).find_faction(String(facts.fid)).unit_types[0].id


static func leader(facts: Dictionary) -> String:
	return _board(facts).find_faction(String(facts.fid)).commander_type.id


## Where to recruit: the captured fort once it takes recruits, else the capital ("" for nowhere).
static func muster_place(facts: Dictionary) -> String:
	var board := _board(facts)
	var fort := fort_id(facts)
	if _owns(facts, fort) and int(SiegeRules.recruit_wait(board, String(facts.fid), fort).get("turns", 0)) == 0:
		return fort
	return capital(facts) if _owns(facts, capital(facts)) else ""


static func _gold(facts: Dictionary) -> int:
	if facts.has("gold"):
		return int(facts.gold)
	var f := _board(facts).find_faction(String(facts.get("fid", "")))
	return f.gold if f != null else 0


static func _is_commander(facts: Dictionary, type_id: String) -> bool:
	var f := _board(facts).find_faction(String(facts.fid))
	return f != null and OfficerRules.kinds(f).any(func(ut): return ut.id == type_id)
