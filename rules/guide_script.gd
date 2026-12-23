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
	return String(s.get(key, "")).format(names(facts))


## The idle line's key in FirstGameData.IDLE.
func idle(facts: Dictionary) -> String:
	if not _orders(facts).is_empty():
		return "ordered"
	return "push" if _owns(facts, fort_id(facts)) else "land"


func idle_words(facts: Dictionary) -> String:
	return String(FirstGameData.IDLE[idle(facts)]).format(names(facts))


## Every {name} the lines may use, from the player's own view of the board.
func names(facts: Dictionary) -> Dictionary:
	var state: GameState = _board(facts)
	var fid := String(facts.get("fid", ""))
	var f := state.find_faction(fid) if state != null else null
	var out := {"main": "your army", "target": "the next province", "gold": "some", "capital": "your capital", "unled": "One of your armies",
		"units": "many", "command": "fewer", "hurt": "Your army", "over": "Your army", "together": "one place", "fort": "the fort",
		"enemy": "the enemy capital", "command_rule": OfficerRules.command_rule()}
	if f == null:
		return out
	out.gold = f.gold
	for pair in [["capital", f.capital], ["fort", fort_id(facts)], ["enemy", enemy_capital(facts)], ["target", first_target(facts)]]:
		var p := state.find_province(String(pair[1]))
		if p != null:
			out[pair[0]] = p.name
	for pair in [["main", main_army(facts)], ["unled", unled_army(facts)], ["hurt", hurt_army(facts)], ["over", over_army(facts)]]:
		if pair[1] != null:
			out[pair[0]] = TurnReportText.army_name(state, pair[1].id)
	for key in ["unled", "over", "hurt"]:
		out[key] = Serial.cap(String(out[key]))
	var crowded := over_army(facts)
	if crowded == null:
		crowded = unled_army(facts)
	if crowded != null:
		var c := OfficerRules.armies_command(state, [crowded])
		out.units = int(c.get("units", crowded.units.size()))
		out.command = int(c.get("command", 0))
	var both := pair_place(facts)
	if not both.is_empty():
		out.together = state.find_province(both).name
	return out


# --- where the pointer goes -------------------------------------------------------------------------------

## What to point at for step `id`, best first: [[kind, argument, POINTS key]]. The screen shows the first one it can find. Kinds:
## "army" (an army id), "province" (an id), "card" (a control's name in the open card), "seal", "research", "pick", "queue", "watch",
## "storm".
func points(id: String, facts: Dictionary) -> Array:
	var picked := _board(facts).find_army(String(facts.get("army", "")))
	var mine: bool = picked != null and picked.owner == String(facts.get("fid", ""))
	var cap := capital(facts)
	match id:
		"read":
			return _army_point(main_army(facts))
		"march":
			return _march_points(facts, first_target(facts), "target")
		"fort":
			return [["card", "BringButton", "bring"]] + _march_points(facts, fort_id(facts), "fort")
		"siege":
			return _march_points(facts, enemy_capital(facts), "enemy")
		"win":
			return [["storm", "", "storm"], ["province", enemy_capital(facts), "enemy"]]
		"seal":
			return [["seal", "", "seal"]]
		"result":
			return [["watch", "", "watch"]]
		"recruit":
			return [["card", "Recruit_spearmen", "unit"], ["card", "RecruitButton", "recruit"]] if String(facts.get("province", "")) == cap \
				else [["province", cap, "capital"]]
		"hire":
			return [["card", "Hire_banneret", "hire"], ["card", "RecruitButton", "recruit"]] if String(facts.get("province", "")) == cap \
				else [["province", cap, "capital"]]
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
			if mine and picked.location == pair_place(facts):
				return [["card", "MergeAllButton", "merge"]]
			return _army_point(_army_at(facts, pair_place(facts)))
	return []


func _army_point(a: Army) -> Array:
	return [["army", a.id, "army"]] if a != null else []


## A march on `to`: pick an army, press March, click the place.
func _march_points(facts: Dictionary, to: String, what: String) -> Array:
	if to.is_empty():
		return []
	var picked := _board(facts).find_army(String(facts.get("army", "")))
	if picked != null and picked.owner == String(facts.get("fid", "")):
		if bool(facts.get("marching", false)):
			return [["province", to, what]]
		if not _marching_out(facts, picked.id):
			return [["card", "MarchButton", "march"], ["province", to, what]]
	for a in _armies(facts):
		if not _marching_out(facts, a.id) and _board(facts).find_province(a.location).neighbors.has(to):
			return _army_point(a)
	return [["province", to, what]]


# --- what is true on the board -----------------------------------------------------------------------------

static func _board(facts: Dictionary) -> GameState:
	var b = facts.get("board")
	return b if b != null else facts.get("state")


static func _orders(facts: Dictionary) -> Array:
	return Array(facts.get("orders", []))


static func _events(facts: Dictionary) -> Array:
	return Array(facts.get("events", []))


## The player's armies, the ruler's left out, in id order.
static func _armies(facts: Dictionary) -> Array:
	var fid := String(facts.get("fid", ""))
	var out: Array = Array(_board(facts).armies).filter(func(a): return a.owner == fid and a.ruler == null and not (a.units.is_empty() and a.commander == null))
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
static func unled_army(facts: Dictionary) -> Army:
	for a in _armies(facts):
		if a.commander == null and a.units.size() > OfficerData.COMMAND_NONE:
			return a
	return null


## An army led, but by someone who holds fewer units than it has.
static func over_army(facts: Dictionary) -> Army:
	for a in _armies(facts):
		if a.commander != null and a.units.size() > OfficerRules.command_of(a.commander):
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
	var seen := {}
	for a in _armies(facts):
		if seen.has(a.location):
			return a.location
		seen[a.location] = true
	return ""


static func _army_at(facts: Dictionary, pid: String) -> Army:
	for a in _armies(facts):
		if a.location == pid:
			return a
	return null


static func _marching_out(facts: Dictionary, army_id: String) -> bool:
	return _orders(facts).any(func(o): return o is MoveOrder and o.army_id == army_id)


static func _own_event(facts: Dictionary, type: String) -> bool:
	return _events(facts).any(func(e): return String(e.get("type", "")) == type and Array(e.get("factions", [])).has(facts.fid))


# --- due and done -----------------------------------------------------------------------------------------

## Whether the step makes sense on the board now. A step that doesn't is passed over and comes back when it does.
func _relevant(id: String, facts: Dictionary) -> bool:
	match id:
		"read", "march":
			return main_army(facts) != null and not first_target(facts).is_empty()
		"seal":
			return not _orders(facts).is_empty()
		"result":
			return _own_event(facts, "battle")
		"recruit":
			return _owns(facts, capital(facts)) and _gold(facts) >= 8
		"hire":
			return unled_army(facts) != null and _owns(facts, capital(facts)) and _gold(facts) >= 20
		"research", "queue":
			return _board(facts).paths
		"rest":
			return hurt_army(facts) != null
		"split":
			return over_army(facts) != null
		"merge":
			return not pair_place(facts).is_empty()
		"fort":
			return not fort_id(facts).is_empty()
	return true


func _is_done(id: String, facts: Dictionary) -> bool:
	var turn := int(facts.get("turn", 1))
	var did: Dictionary = facts.get("did", {})
	var orders := _orders(facts)
	match id:
		"read":
			var a := _board(facts).find_army(String(facts.get("army", "")))
			return (a != null and a.owner == facts.fid) or orders.any(func(o): return o is MoveOrder) or turn > 1
		"march":
			return orders.any(func(o): return o is MoveOrder)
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
		"fort":
			return _owns(facts, fort_id(facts))
		"siege":
			return _own_event(facts, "siege_started") or orders.any(func(o): return o is SiegeOrder) or bool(facts.get("over", false))
		"win":
			return bool(facts.get("over", false)) and _owns(facts, enemy_capital(facts))
	return false


static func _gold(facts: Dictionary) -> int:
	if facts.has("gold"):
		return int(facts.gold)
	var f := _board(facts).find_faction(String(facts.get("fid", "")))
	return f.gold if f != null else 0


static func _is_commander(facts: Dictionary, type_id: String) -> bool:
	var f := _board(facts).find_faction(String(facts.fid))
	return f != null and OfficerRules.kinds(f).any(func(ut): return ut.id == type_id)
