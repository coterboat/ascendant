extends SceneTree
## 12-23 (docs/cloud-run-1223-ai.md): what each computer's armies are DOING, turn by turn, and how its battles go. Plays pace_trace.gd's
## games (same seeds, seats and systems; the environment switches as there) and writes one JSON line a game:
##   "turns"    a row a turn, by faction: its land; gold before orders; the provinces it could take next door (a Free Hold's or an
##              empty one of a rival's); its worth in the field (recruit prices) by job ("job"), counting health missing ("hurt"), armies,
##              places, units led and unled; and what its notes gave as reasons ("why": a count by WHY's words)
##   "caps"     every province that changed hands: turn, by whom, from whom, its fort level, the turns since the loser took it
##   "battles"  every battle of two sides: turn, province's owner, winner, and per side units, worth, leader, health
## Jobs: "rival" marches at a rival's army; "hold" at a Free Holds garrison; "take" into land without defenders; "walk" through its own
## land; "siege" stands in a rival's province; "capital", "fort", "field" sits there in its own land.
##   godot --headless --path . -s tools/autoplay/job_trace.gd -- [--map ID | --duel A,B [--b POLICY]] --from K --to M --jsonl OUT
## --b grabber: in a duel, B is played by that policy (tools/autoplay/policies.gd) instead of the computer.
## ASCENDANT_MAP=new|new-m|new-l plays each game on its own generated land. Read back by tools/autoplay/job_report.py.
const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")
const WHY := {"massing": "Massing at", "rest": "Resting at", "torest": "Falling back to", "garrison": "Keeping the garrison", "cap_hold": "Holding ",
	"recall": "Recalling", "rush": "Rushing", "gather": "Gathering against", "cover": "Covering", "back": "Pulling back", "noattack": "Not attacking",
	"nohold": "Holding back from", "sweep": "Gathering the bands", "standoff": "Breaking the stand-off", "press": "Pressing on", "race": "Taking land for the win", "hunt": "Hunting for land",
	"holdclaim": "Holding on for the win", "stop": "Stopping the", "siege": "esieging", "short": "back toward"}

var _turns := []
var _caps := []
var _battles := []
var _since := {}  # province id -> the turn it last changed hands
var _plan := {}
var _jobs := {}  # army id -> [job, where it ends the turn, its worth], this turn


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var map_id := ThreeWay._arg(args, "--map", ThreeWay.MAP)
	var duel := ThreeWay._arg(args, "--duel", "")
	var b_plays := ThreeWay._arg(args, "--b", "ai")
	var out := FileAccess.open(ThreeWay._arg(args, "--jsonl", "user://jobs.jsonl"), FileAccess.WRITE)
	for g in range(int(ThreeWay._arg(args, "--from", "0")), int(ThreeWay._arg(args, "--to", "12"))):
		_turns = []
		_caps = []
		_battles = []
		_since = {}
		_plan = {}
		var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "map": map_id,
			"fog_probe": false, "land_win": true, "on_plan": _on_plan, "on_turn": _on_turn, "pace": OS.get_environment("ASCENDANT_PACE")}
		if not duel.is_empty():
			seats = Array(duel.split(","))
			if g % 2 == 1:
				seats.reverse()
			options.erase("map")
			options.land_win = false
		var t0 := Time.get_ticks_msec()
		var r := Simulator.play_game(1 + g, seats, seats.map(func(f): return b_plays if not duel.is_empty() and f == duel.get_slice(",", 1) else "ai"), Simulator.TURN_CAP, Callable(), options)
		out.store_line(JSON.stringify({"seed": 1 + g, "seats": seats, "winner": r.winner, "turns_n": r.turns, "finished": r.finished,
			"by_land": r.get("by_land", false), "falls": r.get("capital_falls", []), "builds": r.builds, "ms": Time.get_ticks_msec() - t0,
			"fallen": r.get("fallen_order", []).map(func(o): return {"faction": o.faction, "turn": o.turn, "by": o.by}),
			"problems": r.violations.size() + r.errors.size() + r.script_errors.size(), "turns": _turns, "caps": _caps, "battles": _battles}))
		out.flush()
	quit(0)


static func _worth(a: Army) -> int:
	var n := 0
	for u in a.units:
		if not u.type.summoned:
			n += u.type.cost
	return n


func _on_plan(_turn: int, fid: String, _view: GameState, truth: GameState, orders: Array, policy) -> void:
	var f := truth.find_faction(fid)
	var moves := {}
	for o in orders:
		if o is MoveOrder:
			moves[String(o.army_id)] = String(o.to)
	var rivals_at := {}
	var holds_at := {}
	for a in truth.armies:
		if a.owner == IndependentData.FACTION_ID:
			holds_at[a.location] = true
		elif a.owner != fid:
			rivals_at[a.location] = true
	var row := {"gold": f.gold if f != null else 0, "land": 0, "near_hold": 0, "near_empty": 0, "job": {}, "hurt": 0.0, "armies": 0, "places": 0,
		"led": 0, "unled": 0, "big": 0, "why": {}}
	var near := {}
	for p in truth.provinces:
		if p.owner == fid:
			row.land += 1
			for n in p.neighbors:
				near[String(n)] = true
	for pid in near:
		var p := truth.find_province(pid)
		if p.owner != fid and not rivals_at.has(pid):
			row["near_hold" if holds_at.has(pid) else "near_empty"] += 1
	var places := {}
	var hp := 0
	var full := 0
	for a in truth.armies:
		if a.owner != fid or a.units.is_empty():
			continue
		row.armies += 1
		places[a.location] = true
		var leader: bool = a.commander != null or OfficerRules.leading_ruler(truth, a) != null
		row["led" if leader else "unled"] += a.units.size()
		row.big = maxi(row.big, a.units.size())
		for u in a.units:
			hp += u.current_hp
			full += RulerRules.unit_max_hp(truth, u)
		var to := String(moves.get(a.id, ""))
		var job := ""
		if not to.is_empty():
			var q := truth.find_province(to)
			job = "rival" if rivals_at.has(to) else "hold" if holds_at.has(to) else "walk" if q.owner == fid else "take"
		else:
			var here := truth.find_province(a.location)
			job = "siege" if here.owner != fid else "capital" if here.id == f.capital else "fort" if here.has_fort or here.fort_level > 0 else "field"
		row.job[job] = int(row.job.get(job, 0)) + _worth(a)
		_jobs[a.id] = [job, a.location if to.is_empty() else to, _worth(a), fid]
	row.places = places.size()
	row.hurt = snappedf(1.0 - float(hp) / float(maxi(1, full)), 0.01)
	if policy != null and policy.get("ai") != null:
		for n in policy.ai.last_plan_notes():
			for k in WHY:
				if String(n).contains(WHY[k]):
					row.why[k] = int(row.why.get(k, 0)) + 1
	_plan[fid] = row


func _on_turn(turn: int, start: GameState, state: GameState, events: Array) -> void:
	for p in state.provinces:
		var was := start.find_province(p.id).owner
		if was != p.owner:
			_caps.append([turn, p.owner, was, p.fort_level, turn - int(_since.get(p.id, 0))])
			_since[p.id] = turn
	for e in events:
		if not String(e.type) in ["battle", "border_battle"]:
			continue
		var at := start.find_province(String(e.provinces[0]))
		var b := {"t": turn, "k": String(e.type), "w": String(e.numbers.get("winner", "")), "own": at.owner, "s": [],
			"cap": start.factions.any(func(x): return x.capital == at.id), "fort": at.fort_level}
		for sr in Dictionary(e.numbers.get("report", {})).get("sides", []):
			var ff := start.find_faction(String(sr.faction))
			var units := 0
			var worth := 0
			for u in Dictionary(sr.roster).get("units", []):
				units += int(u.count)
				if ff != null:
					for ut in ff.unit_types:
						if ut.id == String(u.id) and not ut.summoned:
							worth += ut.cost * int(u.count)
			var jobs := {}  # what the armies of this side that end the turn there were ordered to do, by worth
			for id in _jobs:
				if _jobs[id][3] == String(sr.faction) and _jobs[id][1] == at.id:
					jobs[_jobs[id][0]] = int(jobs.get(_jobs[id][0], 0)) + int(_jobs[id][2])
			b.s.append({"j": jobs, "f": sr.faction, "d": sr.defender, "u": units, "g": worth, "lost": sr.fighters_lost,
				"led": not Array(Dictionary(sr.roster).get("commanders", [])).is_empty() or sr.has("ruler")})
		_battles.append(b)
	_turns.append(_plan)
	_plan = {}
	_jobs = {}
