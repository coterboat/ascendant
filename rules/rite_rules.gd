class_name RiteRules
extends RefCounted
## The Ascension: the ending a new game can be made with in place of the land win (12-23, docs/cloud-run-1223-ending.md; numbers and
## names: RiteData). Pure rules code; nothing here runs in a game without it (GameState.ending "").
##
## The rule. A ruler who has EARNED it (their faction holds half the provinces, or has finished its path) and stands at a NOONMARK
## their faction owns may begin the rite (RiteOrder). It begins when that turn ends and takes turns_needed() turns. While it runs:
##   - the ruler stays at the place: if they leave, die, or the place changes hands, the rite is BROKEN;
##   - the ascending faction's land pays RiteData.GOLD_PERCENT less gold (income_cost, read by TurnResolver.income_of);
##   - every MARCH_EVERY turns a host of the Free Holds marches on the place, a stated share of the ascender's own fighters, and
##     fights whoever of theirs stands there BEFORE any rival's battle of the turn (march_battles): the guard first, and the ruler only if
##     the guard falls. A beaten host is gone; one that wins
##     goes home and leaves the place nobody's. How many come is counted one turn ahead, so what is announced is what comes;
##   - everyone sees the place clearly, fog or not (the view's clear set).
## The Noonmarks SLEEP until a turn fixed when the game is made (wakes_on, RiteData.WAKE_SMALL and WAKE_LARGE): nobody begins before it.
## Two rites at once pull the day two ways: each counts at half speed. The first to finish wins (VictoryCheck "rite").
## Every rite broken, whoever held it, makes the next one begun a turn shorter (turns_needed).
## A broken rite: that faction may not begin again for RiteData.REST turns. Its ruler and army are lost if they died there, as always.
##
## Each faction's own strength (RiteData.RITES): the Crown's sworn come to the place each turn; a turn the Clans beat a rival's host
## of real size counts twice; the Candlewake's flames at the place stay full (flame_floor, read by the Wick step).
##
## GameState.rites, saved only in a game with it: {"sites": [province ids], "running": {faction id: {"province", "began" (the turn it began
## at the end of), "need" (turns in all), "done" (half-turns counted), "march_turn", "march" (the next host, and how many)}}, "rest": {faction id: the first
## turn it may begin again}, "told": {faction id: "land" or "path"} (who has earned it, and how, told once), "log":
## [{"faction", "province", "began", "ended", "by", "why"}] (every rite that is over, in order), "won": faction id or "",
## "wake": the first turn anyone may begin (0: from the start)}. A log row may carry "note", why the count ended early. All of it is public (a player's view carries it whole).
##
## Where in the turn: the order is checked with the others; the marches come after border battles and before the province battles;
## the "rite" phase is the last of the turn, after "elimination": broken ones first, then the count, then new ones begin.
##
## Events (public but for the last), codex "ascension_rite", numbers in brackets:
##   rite_earned    {"by" ("land" or "path"), "land", "need", "places"}, once a faction, the turn end it first has it
##   rite_woke      {"places"}, everyone's: from the turn that now starts a rite may begin
##   rite_began     {"name", "place", "turns", "ends_turn", "march_turn", "march"}
##   rite_count     {"name", "place", "left", "ends_turn", "march_turn", "march", "slowed", "hastened", "hunt" (beaten_host, when hastened)}, each turn end it still stands
##   rite_march     {"name", "place", "fighters", "held"}, phase "battles"
##   rite_sworn     {"count", "unit"}, the Crown's
##   rite_broken    {"name", "place", "why" ("ruler_died", "ruler_left", "place_lost", "out"), "by" (faction id, "independents" or ""), "left", "rest_until"}
##   rite_done      {"name", "place", "ends", "note" (why it was done a turn early, or "")}
##   rite_called_off  its own faction's: the order came to nothing {"why"}

const PHASE := "rite"
const CODEX := "ascension_rite"
const INCOME_KEY := "rite"
const EARNED := "rite_earned"
const WOKE := "rite_woke"
const BEGAN := "rite_began"
const COUNT := "rite_count"
const MARCH := "rite_march"
const SWORN := "rite_sworn"
const BROKEN := "rite_broken"
const DONE := "rite_done"
const CALLED_OFF := "rite_called_off"
const EVENT_TYPES := [EARNED, WOKE, BEGAN, COUNT, MARCH, SWORN, BROKEN, DONE, CALLED_OFF]


# --- the setup --------------------------------------------------------------------------------------------------------

static func in_play(state: GameState) -> bool:
	return state != null and state.ending == RiteData.ASCENSION


static func new_rites() -> Dictionary:
	return {"sites": [], "running": {}, "rest": {}, "told": {}, "log": [], "won": "", "wake": 0}


## Turns the Ascension on for a new game and marks its Noonmarks. Needs rulers.
static func setup(state: GameState) -> void:
	state.ending = RiteData.ASCENSION
	state.rites = new_rites()
	state.rites.sites = find_sites(state)
	state.rites.wake = RiteData.WAKE_SMALL if state.provinces.size() <= RiteData.SMALL_MAP else RiteData.WAKE_LARGE


## The Noonmarks: the prize provinces the game's neutral set placed; in a game without any, where the Varied set would place them (the
## most contested open land, the same on every side). Never a fort and never a capital, so nobody ascends behind walls.
static func find_sites(state: GameState) -> Array:
	var out := []
	for p in state.provinces:
		if (not p.prize.is_empty() or p.landmark in ["noonmark", "halfway"]) and _open(p):
			out.append(p.id)
	if out.is_empty():
		var plan := NeutralData.plan(state.map_id, MapRegistry.provinces(state.map_id), NeutralData.VARIED, state.seed_value)
		for p in state.provinces:
			if not String(plan.get(p.id, {}).get("prize", "")).is_empty() and _open(p):
				out.append(p.id)
	if out.is_empty():  # a map whose most contested land is all forts: every open province furthest from the capitals
		var best := -1
		for p in state.provinces:
			if not _open(p):
				continue
			var near := 99
			for f in state.factions:
				near = mini(near, int(_moves_from(state, f.capital).get(p.id, 99)))
			if near > best:
				best = near
				out = []
			if near == best:
				out.append(p.id)
	out.sort()
	return out


## Moves from `from` to every province it reaches.
static func _moves_from(state: GameState, from: String) -> Dictionary:
	var out := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for n in state.find_province(at).neighbors:
			if not out.has(String(n)):
				out[String(n)] = int(out[at]) + 1
				queue.append(String(n))
	return out


static func _open(p: Province) -> bool:
	return not p.is_capital and not p.has_fort and p.fort_level <= 0


# --- reading it ---------------------------------------------------------------------------------------------------------

static func sites(state: GameState) -> Array:
	return state.rites.get("sites", []) if in_play(state) else []


static func is_site(state: GameState, province_id: String) -> bool:
	return sites(state).has(province_id)


## Turns the first rite of a game on this map takes.
static func turns_base(state: GameState) -> int:
	return RiteData.TURNS_SMALL if state.provinces.size() <= RiteData.SMALL_MAP else RiteData.TURNS_LARGE


## The first turn anyone may begin a rite, while that is still ahead; 0 once the Noonmarks are awake.
static func wakes_on(state: GameState) -> int:
	var turn := int(state.rites.get("wake", 0)) if in_play(state) else 0
	return turn if turn > state.current_turn + 1 else 0


static func times_broken(state: GameState) -> int:
	return state.rites.get("log", []).filter(func(r): return String(r.why) != "done").size()


## Turns a rite begun now takes: one less for every rite broken so far.
static func turns_needed(state: GameState) -> int:
	return maxi(RiteData.TURNS_LEAST, turns_base(state) - times_broken(state))


## Turns `faction_id`'s running rite takes in all: fixed when it began.
static func turns_of(state: GameState, faction_id: String) -> int:
	return int(rite_of(state, faction_id).get("need", turns_needed(state)))


## The running rites, {faction id: its row}. Never changed by a reader.
static func running(state: GameState) -> Dictionary:
	return state.rites.get("running", {}) if in_play(state) else {}


static func rite_of(state: GameState, faction_id: String) -> Dictionary:
	return running(state).get(faction_id, {})


## The running rites' faction ids, the nearest to its end first (then by id).
static func order(state: GameState) -> Array:
	var out: Array = running(state).keys()
	out.sort_custom(func(a, b):
		var la := turns_left(state, a)
		var lb := turns_left(state, b)
		return la < lb or (la == lb and String(a) < String(b)))
	return out


static func slowed(state: GameState) -> bool:
	return running(state).size() > 1


## Turn ends until `faction_id`'s rite is done as things stand, counting this one; 0 when it holds none.
static func turns_left(state: GameState, faction_id: String) -> int:
	var row := rite_of(state, faction_id)
	if row.is_empty():
		return 0
	return maxi(1, ceili((2 * turns_of(state, faction_id) - int(row.done)) / float(1 if slowed(state) else 2)))


## The turn (as players count them) at whose end it is done, as things stand.
static func ends_turn(state: GameState, faction_id: String) -> int:
	return state.current_turn + turns_left(state, faction_id)


static func winner(state: GameState) -> String:
	return String(state.rites.get("won", "")) if in_play(state) else ""


static func rite_name(faction_id: String) -> String:
	return String(RiteData.rite(faction_id).name)


static func land_needed(state: GameState) -> int:
	return ceili(state.provinces.size() * float(RiteData.LAND_NUM) / RiteData.LAND_DEN)


## How `faction_id` stands to earning it: {"earned", "by" ("land", "path" or ""), "land", "need", "path" (its path is finished)}.
static func earned(state: GameState, faction_id: String) -> Dictionary:
	var land := LandWin.land(state, faction_id)
	var need := land_needed(state)
	var path := AscensionRules.path_complete(state, faction_id)
	var candle := WaxRules.earns_rite(state, faction_id)  # 12-31: the Great Candle, in a game with the wax economy
	return {"earned": land >= need or path or candle, "by": "land" if land >= need else ("path" if path else ("candle" if candle else "")), "land": land, "need": need, "path": path}


## ", or finish your path: still to research are Remount Stables and The Long Dusk": what is missing, by name when it is few steps.
static func path_left_text(state: GameState, faction_id: String) -> String:
	var left := AscensionRules.steps_left(state, faction_id)
	if not AscensionRules.has_paths(state) or left.is_empty():
		return ""
	return ", or finish your path: %s" % ("still to research: %s" % ", ".join(left) if left.size() <= 4 else "every step of it, %d still to research" % left.size())


## "You hold 9 of the 14 provinces it takes; your path: still to research Remount Stables." How far `fid` itself is, for the Standings; "" while
## its rite runs or the game is over.
static func progress_text(view: GameState, fid: String) -> String:
	if not in_play(view) or not winner(view).is_empty() or view.find_faction(fid) == null or not rite_of(view, fid).is_empty():
		return ""
	var e := earned(view, fid)
	if bool(e.earned):
		return "You have earned it: you hold %d provinces." % int(e.land) if String(e.by) == "land" else ("You have earned it: the Great Candle burns like a sun." if String(e.by) == "candle" else "You have earned it: your path is finished.")
	var left := AscensionRules.steps_left(view, fid)
	return "You hold %d of the %d provinces it takes%s." % [int(e.land), int(e.need), "" if left.is_empty() else
		("; or %s, the last of your path" % ", ".join(left) if left.size() <= 4 else "; or the %d steps left of your path" % left.size())]


## The first turn `faction_id` may begin again after a broken rite; 0 when it is free to.
static func rests_until(state: GameState, faction_id: String) -> int:
	var turn := int(state.rites.get("rest", {}).get(faction_id, 0))
	return turn if turn > state.current_turn + 1 else 0


## Why `faction_id` can't begin the rite this turn: {} when it can, else {"code", "reason"}.
static func check_begin(state: GameState, faction_id: String) -> Dictionary:
	if not in_play(state):
		return TurnResolver._reject("no_ascension", "This game has no Ascension: it was not made with that ending.")
	if not rite_of(state, faction_id).is_empty():
		return TurnResolver._reject("rite_running", "Your ruler is already ascending at %s." % _place(state, String(rite_of(state, faction_id).province)))
	var wake := wakes_on(state)
	if wake > 0:
		return TurnResolver._reject("noonmarks_asleep", "The Noonmarks sleep until turn %d: nobody can begin before then." % wake)
	var e := earned(state, faction_id)
	if not bool(e.earned):
		return TurnResolver._reject("not_earned", "Your ruler has not earned it yet: hold %d of the %d provinces (you hold %d)%s." % [int(e.need),
			state.provinces.size(), int(e.land), path_left_text(state, faction_id)])
	var rest := rests_until(state, faction_id)
	if rest > 0:
		return TurnResolver._reject("rite_rest", "Your last rite was broken. You may begin another from turn %d." % rest)
	var army := RulerRules.ruler_army(state, faction_id)
	if army == null:
		return TurnResolver._reject("no_ruler", "You have no ruler on the map to begin it.")
	if not is_site(state, army.location):
		return TurnResolver._reject("not_at_site", "Your ruler has to stand at a Noonmark of yours: %s." % places_text(state))
	if state.find_province(army.location).owner != faction_id:
		return TurnResolver._reject("site_not_yours", "%s is not yours yet: take it first, then begin next turn." % _place(state, army.location))
	return {}


## The line a panel adds when a rival takes a Noonmark: how close they are to ascending there, from what everyone can see (land; never a
## path). "" when it is none, or they are out of reach of it.
static func threat_text(view: GameState, fid: String, pid: String) -> String:
	if not is_site(view, pid) or view.find_faction(fid) == null:
		return ""
	var have := LandWin.land(view, fid)
	var need := land_needed(view)
	var from := " from turn %d" % wakes_on(view) if wakes_on(view) > 0 else ""
	if String(view.rites.told.get(fid, "")) == "path":
		return "They could ascend here%s: they have finished their path." % from
	return "They could ascend here%s: they hold half the land." % from if have >= need else "They could ascend here%s: they hold %d of the %d provinces it takes." % [from, have, need]


static func places_text(state: GameState) -> String:
	return RulerRules._or_list(sites(state).map(func(pid): return _place(state, String(pid))))


static func _place(state: GameState, pid: String) -> String:
	return TurnResolver._province_name(state, pid)


# --- what it costs ----------------------------------------------------------------------------------------------------------

## The gold of `total` that goes into the ground this turn while `faction_id` ascends; 0 otherwise.
static func income_cost(state: GameState, faction_id: String, total: int) -> int:
	return 0 if rite_of(state, faction_id).is_empty() else income_share(total)


static func income_share(total: int) -> int:
	return floori(maxi(0, total) * RiteData.GOLD_PERCENT / 100.0)


## The Candlewake's flames at the place stay full: the least flame `army` keeps at the Wick step (0: no floor).
static func flame_floor(state: GameState, army: Army) -> int:
	var row := rite_of(state, army.owner)
	if row.is_empty() or String(row.province) != army.location or not bool(RiteData.rite(army.owner).get("flame", false)):
		return 0
	return WickRules.base_cap(army.owner)


# --- the marches --------------------------------------------------------------------------------------------------------------

## Whether the Free Holds march in this game (it has them).
static func marches(state: GameState) -> bool:
	return state.independents


static func fighters_of(state: GameState, faction_id: String) -> int:
	var n := 0
	for a in state.armies:
		if a.owner == faction_id:
			n += a.units.size() + (1 if a.commander != null else 0)
	return n


## How many march in the `index`th host (0-based) on a faction with `fighters` fighters.
static func march_size(fighters: int, index: int) -> int:
	var percent: int = RiteData.MARCH_PERCENT[mini(index, RiteData.MARCH_PERCENT.size() - 1)]
	return maxi(RiteData.MARCH_LEAST, ceili(fighters * percent / 100.0))


## Counts the host that marches next turn, when one does (turn: the turn just ending), so it is known a turn ahead.
static func _count_march(s: GameState, fid: String, row: Dictionary, turn: int) -> void:
	if not marches(s):
		row.march_turn = 0
		row.march = 0
		return
	var age := turn + 1 - int(row.began)
	var ahead := posmod(-age, RiteData.MARCH_EVERY)  # turns from the next one to the march
	row.march_turn = turn + 1 + ahead
	row.march = march_size(fighters_of(s, fid), (age + ahead) / RiteData.MARCH_EVERY - 1)


static func march_army(s: GameState, province_id: String, fighters: int) -> Army:
	var holds := s.find_faction(IndependentData.FACTION_ID)
	var types := {}
	for ut in holds.unit_types:
		types[ut.id] = ut
	var army := Army.new()
	army.id = IndependentData.army_id(province_id)
	army.owner = IndependentData.FACTION_ID
	army.location = province_id
	for i in maxi(1, fighters - 1):
		army.units.append(Unit.new(types[RiteData.MARCH_UNITS[i % RiteData.MARCH_UNITS.size()]], IndependentData.FACTION_ID))
	army.commander = Unit.new(holds.commander_type, IndependentData.FACTION_ID)
	return army


## The hosts that arrive this turn fight the ascender's armies at the place, before any rival does.
static func march_battles(s: GameState, resolver: BattleResolver, rng: SeededRNG, battle_sites: Dictionary, events: Array) -> void:
	if not in_play(s):
		return
	var fids: Array = running(s).keys()
	fids.sort()
	for fid in fids:
		var row: Dictionary = s.rites.running[fid]
		var p := s.find_province(String(row.province))
		if not marches(s) or int(row.march_turn) != s.current_turn + 1 or p == null or p.owner != fid or s.garrison_at(p.id) != null:
			continue
		var guard := TurnResolver._sorted_armies(s).filter(func(a): return a.owner == fid and a.location == p.id)
		var fighters := int(row.march)
		var held := false
		if not guard.is_empty():
			var host := march_army(s, p.id, fighters)
			s.armies.append(host)
			# The ruler is at the rite, not in the line: the guard fights alone, and only a host that beats it reaches the ruler.
			var line := guard.filter(func(a): return a.ruler == null)
			for side in ([line, guard.filter(func(a): return a.ruler != null)] if not line.is_empty() else [guard]):
				if held or side.is_empty():
					continue
				held = TurnResolver._fight(s, resolver, rng, "province", [p.id], {fid: side, IndependentData.FACTION_ID: [host]}, fid, events) == fid
			s.armies.erase(host)  # beaten, or gone home
		battle_sites[p.id] = true
		events.append(_event(MARCH, "battles", [p.id], [fid], {"name": rite_name(fid), "place": p.name, "fighters": fighters, "held": held},
			"%d fighters of the Free Holds marched on %s to stop %s: %s." % [fighters, p.name, rite_name(fid),
				"%s held" % EliminationRules.the_name(s, fid) if held else "nobody held it against them"]))
		if not held:
			p.owner = ""
			p.owned_since = 0
			DefenseRules.on_owner_change(s, p)


# --- the phase -----------------------------------------------------------------------------------------------------------------

## `callers`: the factions whose order to begin passed its check this turn.
static func step(s: GameState, callers: Array, events: Array) -> void:
	if not in_play(s) or not winner(s).is_empty():
		return
	var turn := s.current_turn + 1
	var fids: Array = running(s).keys()
	fids.sort()
	for fid in fids:
		_break_if(s, fid, turn, events)
	fids = running(s).keys()
	fids.sort()
	var slow := fids.size() > 1
	var hastened := {}
	for fid in fids:
		var row: Dictionary = s.rites.running[fid]
		var by := 1 if slow else 2
		var beaten := beaten_host(events, fid) if int(RiteData.rite(fid).get("won", 0)) > 0 else {}
		if not beaten.is_empty():
			by *= 2
			hastened[fid] = beaten
		row.done = int(row.done) + by
	var done := fids.filter(func(fid): return int(s.rites.running[fid].done) >= 2 * turns_of(s, fid))
	if not done.is_empty():
		done.sort_custom(func(a, b):  # both in one turn: the one that began first, then the one with more land
			var ra: Dictionary = s.rites.running[a]
			var rb: Dictionary = s.rites.running[b]
			if int(ra.began) != int(rb.began):
				return int(ra.began) < int(rb.began)
			var la := LandWin.land(s, a)
			var lb := LandWin.land(s, b)
			return la > lb or (la == lb and String(a) < String(b)))
		var fid := String(done[0])
		var pid := String(s.rites.running[fid].province)
		var note := ""
		if hastened.has(fid) and int(s.rites.running[fid].done) - (1 if slow else 2) < 2 * turns_of(s, fid):  # the double count finished it
			note = "%s, so the turn counted twice" % hunt_text(s, fid, hastened[fid])
		s.rites.won = fid
		s.rites.log.append({"faction": fid, "province": pid, "began": int(s.rites.running[fid].began), "ended": turn, "by": "", "why": "done", "note": note})
		events.append(_event(DONE, PHASE, [pid], [fid], {"name": rite_name(fid), "place": _place(s, pid), "ends": RiteData.rite(fid).ends, "note": note},
			"%s finished %s at %s. %s%s" % [Serial.cap(EliminationRules.the_name(s, fid)), rite_name(fid), _place(s, pid), "" if note.is_empty() else note + ". ",
				RiteData.rite(fid).ends]))
		return
	for fid in fids:
		_swear(s, fid, events)
	callers = callers.duplicate()
	callers.sort()
	for fid in callers:
		var why := check_begin(s, fid)
		if EliminationRules.is_out(s, fid):
			continue
		if not why.is_empty():
			events.append(_event(CALLED_OFF, PHASE, [], [fid], {"why": why.code}, "The rite did not begin. %s" % why.reason))
			continue
		var pid := RulerRules.ruler_army(s, fid).location
		s.rites.running[fid] = {"province": pid, "began": turn, "need": turns_needed(s), "done": 0, "march_turn": 0, "march": 0}
	var wake := int(s.rites.get("wake", 0))
	var from := wake if turn + 1 < wake else 0
	for f in TurnResolver._sorted_factions(s):
		var e := earned(s, f.id)
		if f.out_turn > 0 or s.rites.told.has(f.id) or not bool(e.earned):
			continue
		s.rites.told[f.id] = String(e.by)
		var how := "hold %d of the %d provinces" % [int(e.land), s.provinces.size()] if int(e.land) >= int(e.need) else ("have saved wax enough for the Great Candle to burn like a sun" if String(e.by) == "candle" else "have finished their path")
		events.append(_event(EARNED, PHASE, [], [f.id], {"by": e.by, "land": int(e.land), "need": int(e.need), "places": places_text(s), "wake": from},
			"%s have earned the Ascension: they %s. Their ruler may begin it at %s, if they hold it%s." % [Serial.cap(EliminationRules.the_name(s, f.id)),
				how, places_text(s), ", from turn %d on" % from if from > 0 else ""]))
	if turn + 1 == wake:
		events.append(_event(WOKE, PHASE, sites(s).duplicate(), [], {"places": places_text(s)},
			"The Noonmarks woke: %s. From now on a ruler who has earned it may begin the Ascension there." % places_text(s)))
	# Everything is known now: who runs, how fast, and who marches next.
	for fid in _sorted_running(s):
		var row: Dictionary = s.rites.running[fid]
		if int(row.march_turn) <= turn or int(row.march_turn) == turn + 1:
			_count_march(s, fid, row, turn)
		var left := turns_left(s, fid)
		var n := {"name": rite_name(fid), "place": _place(s, String(row.province)), "ends_turn": turn + left, "march_turn": int(row.march_turn), "march": int(row.march)}
		if int(row.began) == turn:
			n["turns"] = left
			events.append(_event(BEGAN, PHASE, [row.province], [fid], n, began_text(s, fid, turn + left)))
		else:
			n.merge({"left": left, "slowed": slowed(s), "hastened": hastened.has(fid)})
			var twice := ""
			if hastened.has(fid):
				n["hunt"] = hastened[fid]
				twice = " %s, so this turn counted twice." % hunt_text(s, fid, hastened[fid])
			events.append(_event(COUNT, PHASE, [row.province], [fid], n, count_text(s, fid, left, turn + left) + twice))


static func _sorted_running(s: GameState) -> Array:
	var out: Array = running(s).keys()
	out.sort()
	return out


## The largest host of RiteData.HUNT_LEAST fighters or more of another player's that `faction_id` beat this turn: {"fighters", "faction",
## "place" (a province id)}, or {}.
static func beaten_host(events: Array, faction_id: String) -> Dictionary:
	var out := {}
	for e in events:
		if not (String(e.get("type", "")) in ["battle", "border_battle"]) or String(e.get("numbers", {}).get("winner", "")) != faction_id:
			continue
		for side in e.numbers.get("report", {}).get("sides", []):
			var fid := String(side.get("faction", ""))
			var n := int(side.get("fighters_start", 0))
			if fid != faction_id and not IndependentData.is_independent(fid) and n >= maxi(RiteData.HUNT_LEAST, int(out.get("fighters", 0)) + 1):
				out = {"fighters": n, "faction": fid, "place": String(Array(e.get("provinces", [""]))[0])}
	return out


## "The Thornmane Clans beat 31 fighters of the Aurel Crown at Sunfield".
static func hunt_text(state: GameState, fid: String, beaten: Dictionary) -> String:
	return "%s beat %d fighters of %s at %s" % [Serial.cap(EliminationRules.the_name(state, fid)), int(beaten.fighters),
		EliminationRules.the_name(state, String(beaten.faction)), _place(state, String(beaten.place))]


## Whether `fid`'s rite would be done when this turn ends if they beat a rival's host in it, though the count says later (the Clans).
static func could_end_now(state: GameState, fid: String) -> bool:
	var row := rite_of(state, fid)
	if row.is_empty() or int(RiteData.rite(fid).get("won", 0)) <= 0 or turns_left(state, fid) <= 1:
		return false
	return int(row.done) + (2 if slowed(state) else 4) >= 2 * turns_of(state, fid)


static func _break_if(s: GameState, fid: String, turn: int, events: Array) -> void:
	var row: Dictionary = s.rites.running[fid]
	var pid := String(row.province)
	var p := s.find_province(pid)
	var army := RulerRules.ruler_army(s, fid)
	var why := ""
	if EliminationRules.is_out(s, fid):
		why = "out"
	elif army == null:
		why = "ruler_died"
	elif p.owner != fid:
		why = "place_lost"
	elif army.location != pid:
		why = "ruler_left"
	if why.is_empty():
		return
	var left := turns_left(s, fid)
	s.rites.running.erase(fid)
	s.rites.rest[fid] = turn + RiteData.REST + 1
	var by := _breaker(events, fid, pid) if why != "ruler_left" else ""
	var own_win := why == "ruler_died" and _last_winner(events, fid, pid) == fid  # the ruler fell though their side held the field: nobody "broke" it
	if by.is_empty() and why in ["place_lost", "ruler_died"] and not p.owner.is_empty() and p.owner != fid:
		by = p.owner
	s.rites.log.append({"faction": fid, "province": pid, "began": int(row.began), "ended": turn, "by": by, "why": why})
	events.append(_event(BROKEN, PHASE, [pid], [fid] if by.is_empty() or IndependentData.is_independent(by) else [fid, by],
		{"name": rite_name(fid), "place": p.name, "why": why, "by": by, "own_win": own_win, "left": left, "rest_until": turn + RiteData.REST + 1},
		broken_text(s, fid, by, why, p.name, left, turn + RiteData.REST + 1, own_win)))


## Who broke it: the last battle this turn that killed the ruler or took the place, by its winner; if the ruler fell though their side won,
## a rival who fought there (else the Free Holds).
static func _breaker(events: Array, fid: String, pid: String) -> String:
	var out := ""
	for e in events:
		if not (String(e.get("type", "")) in ["battle", "border_battle"]) or not Array(e.get("provinces", [])).has(pid) or not Array(e.get("factions", [])).has(fid):
			continue
		var winner := String(e.get("numbers", {}).get("winner", ""))
		if winner != fid:
			return winner
		for other in e.factions:
			if String(other) != fid:
				out = String(other)
	return out


## Who won the last battle `fid` fought at `pid` this turn, or "".
static func _last_winner(events: Array, fid: String, pid: String) -> String:
	for i in range(events.size() - 1, -1, -1):
		var e: Dictionary = events[i]
		if String(e.get("type", "")) in ["battle", "border_battle"] and Array(e.get("provinces", [])).has(pid) and Array(e.get("factions", [])).has(fid):
			return String(e.get("numbers", {}).get("winner", ""))
	return ""


## The Crown's sworn: fresh fighters join the lowest-numbered army of theirs at the place that is not the ruler's own, or form one.
static func _swear(s: GameState, fid: String, events: Array) -> void:
	var rite := RiteData.rite(fid)
	var n := int(rite.get("sworn", 0))
	if n <= 0:
		return
	var pid := String(s.rites.running[fid].province)
	var ut := TurnResolver.recruitable_type(s.find_faction(fid), String(rite.sworn_unit), s)
	if ut == null:
		return
	var joins := s.armies.filter(func(a): return a.owner == fid and a.location == pid and a.ruler == null)
	var raised := WickRules.raise(s, fid, ut, n, pid, joins)
	events.append(_event(SWORN, PHASE, [pid], [fid], {"count": n, "unit": ut.id, "army": raised.army.id},
		"%d %s came to %s to swear the oath, and stay." % [n, ut.name, _place(s, pid)], [raised.army.id]))


static func _event(type: String, phase: String, provinces: Array, factions: Array, numbers: Dictionary, text: String, armies: Array = []) -> Dictionary:
	return TurnResolver._event(type, phase, provinces, factions, armies, type, numbers, text, CODEX)


# --- the words -------------------------------------------------------------------------------------------------------------------

static func began_text(s: GameState, fid: String, ends: int) -> String:
	return "%s began %s at %s. If nobody stops it, they win the game when turn %d ends. Take %s or kill the ruler who stands there to break it." % [
		Serial.cap(EliminationRules.the_name(s, fid)), rite_name(fid), _place(s, String(rite_of(s, fid).province)), ends, _place(s, String(rite_of(s, fid).province))]


static func count_text(s: GameState, fid: String, left: int, ends: int) -> String:
	return "%s goes on at %s: %d more %s, done when turn %d ends%s." % [Serial.cap(rite_name(fid)), _place(s, String(rite_of(s, fid).province)), left,
		"turn" if left == 1 else "turns", ends, " (half speed: two rites pull the day two ways)" if slowed(s) else ""]


static func broken_text(s: GameState, fid: String, by: String, why: String, place: String, left: int, from: int, own_win: bool = false) -> String:
	var how: String
	match why:
		"ruler_died":
			how = "the ruler fell at %s" % place
		"ruler_left":
			how = "the ruler left %s" % place
		"out":
			how = "they are out of the game"
		_:
			how = "%s was lost" % place
	if own_win:
		how += ", in a battle they won"
	elif not by.is_empty():
		how += " to %s" % ("the Free Holds" if IndependentData.is_independent(by) else EliminationRules.the_name(s, by))
	return "%s of %s is broken, %d %s short: %s. They may not begin another before turn %d." % [Serial.cap(rite_name(fid)),
		EliminationRules.the_name(s, fid), left, "turn" if left == 1 else "turns", how, from]


## What beginning it here and now would mean, before it is ordered (the card's button, the Plan).
static func preview_text(s: GameState, fid: String) -> String:
	var turns := turns_needed(s)
	var from := s.current_turn + 1
	var gold := int(TurnResolver.income_of(s, fid).get("gross", 0))
	var parts := ["It begins when this turn ends. If your ruler still stands there when turn %d ends, you win." % (from + turns),
		"Until then your ruler can't leave, and your land pays about %d gold a turn less." % income_share(gold)]
	if marches(s):
		var first := march_size(fighters_of(s, fid), 0)
		parts.append("The Free Holds march on it every %d turns, first about %d fighters on turn %d, more each time." % [RiteData.MARCH_EVERY, first, from + RiteData.MARCH_EVERY])
	parts.append("Your rivals are told at once, and see the place.")
	var own := String(RiteData.rite(fid).line)
	if not own.is_empty():
		parts.append(own)
	return " ".join(parts)


## The rule in short, for the Standings.
static func rule_text(state: GameState) -> String:
	return "Or by the Ascension: a ruler whose faction holds %d of the %d provinces%s may begin it at a Noonmark (%s)%s, and wins if it stands %d turns.%s" % [
		land_needed(state), state.provinces.size(), " or has finished its path" if AscensionRules.has_paths(state) else "", places_text(state),
		" from turn %d on" % wakes_on(state) if wakes_on(state) > 0 else "", turns_needed(state),
		" Every rite that is broken makes the next a turn shorter, down to %d." % RiteData.TURNS_LEAST if turns_base(state) > RiteData.TURNS_LEAST else ""]


## "8 fighters of the Free Holds march on Halfway when turn 24 ends." is wrong by a word: they fight DURING that turn.
static func march_text(state: GameState, fid: String) -> String:
	var row := rite_of(state, fid)
	if row.is_empty() or int(row.march_turn) <= 0:
		return ""
	var now := int(row.march_turn) == state.current_turn + 1
	return "%s%d fighters of the Free Holds march on it %s." % ["" if now else "About ", int(row.march), "this turn" if now else "on turn %d" % int(row.march_turn)]


## How many moves `viewer`'s nearest army is from `province_id`; -1 when it has none on the map.
static func nearest_army(view: GameState, viewer: String, province_id: String) -> int:
	var far := _moves_from(view, province_id)
	var best := -1
	for a in view.armies:
		if a.owner == viewer and not a.units.is_empty() and far.has(a.location) and (best < 0 or int(far[a.location]) < best):
			best = int(far[a.location])
	return best


## "Your nearest army: 3 moves.", "" when `viewer` has none.
static func reach_text(view: GameState, viewer: String, province_id: String) -> String:
	var n := nearest_army(view, viewer, province_id)
	return "" if n < 0 else ("Your nearest army is there." if n == 0 else "Your nearest army: %d %s." % [n, "move" if n == 1 else "moves"])


## The countdown as `viewer` reads it before giving orders, for the rite nearest its end, or {}: {"faction", "mine", "left", "turn", "province",
## "place", "name", "title", "text", "alarm"}.
static func countdown(view: GameState, viewer: String, faction_id: String = "") -> Dictionary:
	var fids := order(view)
	if fids.is_empty() or not winner(view).is_empty():
		return {}
	var fid := faction_id if running(view).has(faction_id) else String(fids[0])
	var row := rite_of(view, fid)
	var left := turns_left(view, fid)
	var mine := fid == viewer
	var place := _place(view, String(row.province))
	var when := "when this turn ends" if left == 1 else "when turn %d ends" % ends_turn(view, fid)
	var out := {"faction": fid, "mine": mine, "left": left, "turn": ends_turn(view, fid), "province": String(row.province), "place": place, "name": rite_name(fid),
		"alarm": not mine, "when": when, "march": march_text(view, fid), "slowed": slowed(view)}
	if mine:
		out["title"] = "You win %s if %s stands" % [when, rite_name(fid)]
		out["text"] = "Your ruler must stay at %s and hold it. %s" % [place, out.march]
		if could_end_now(view, fid):
			out["text"] += " Beat a rival's host of %d or more anywhere this turn and it is done now." % RiteData.HUNT_LEAST
	else:
		out["title"] = "%s ascend %s unless they are stopped" % [Serial.cap(EliminationRules.the_name(view, fid)), when]
		out["text"] = "Take %s or kill their ruler, who can't leave it. %s %s" % [place, reach_text(view, viewer, String(row.province)), out.march]
		if could_end_now(view, fid):
			out["text"] += " If they beat a rival's host of %d or more anywhere this turn, it is done now." % RiteData.HUNT_LEAST
	return out


## One short line for the plaque under the rivals, or {}: {"text", "alarm", "mine", "province"}. While no rite runs: who has earned it, from
## what a viewer knows (land is public, and a rival's path once its news was told).
static func status_line(view: GameState, viewer: String) -> Dictionary:
	if not in_play(view) or not winner(view).is_empty():
		return {}
	var c := countdown(view, viewer)
	if not c.is_empty():
		var who := "You ascend" if c.mine else "%s ascend" % TurnResolver._faction_name(view, String(c.faction))
		return {"text": "%s at %s: %d %s left" % [who, c.place, int(c.left), "turn" if int(c.left) == 1 else "turns"], "alarm": bool(c.alarm), "mine": bool(c.mine),
			"province": c.province}
	var e := earned(view, viewer)
	var wake := wakes_on(view)
	if wake > 0:
		if bool(e.earned):
			return {"text": "You may ascend from turn %d" % wake, "alarm": false, "mine": true, "province": ""}
		if wake - (view.current_turn + 1) > RiteData.WAKE_NOTICE:
			return {}
		return {"text": "The Noonmarks wake on turn %d" % wake, "alarm": false, "mine": false, "province": ""}
	if bool(e.earned) and rests_until(view, viewer) == 0:
		return {"text": "You have earned the Ascension", "alarm": false, "mine": true, "province": ""}
	for f in view.factions:
		if f.id != viewer and f.out_turn == 0 and rests_until(view, f.id) == 0 \
				and (LandWin.land(view, f.id) >= land_needed(view) or String(view.rites.told.get(f.id, "")) == "path" or WaxRules.earns_rite(view, f.id)):  # a path, once told, stays finished
			return {"text": "%s have earned the Ascension" % TurnResolver._faction_name(view, f.id), "alarm": true, "mine": false, "province": ""}
	return {}


## The game's Ascensions, a line each, for the results: "Turns 19 to 21: the Thornmane Clans at Highnoon, broken by the Free Holds."
static func log_lines(state: GameState) -> Array:
	var out := []
	for row in state.rites.get("log", []):
		var how := "finished" if String(row.get("note", "")).is_empty() else "finished. %s" % row.note
		if row.why != "done":
			how = "broken by %s" % ("the Free Holds" if IndependentData.is_independent(row.by) else EliminationRules.the_name(state, row.by)) if not String(row.by).is_empty() \
				else {"ruler_left": "broken off when the ruler left", "out": "ended when they went out"}.get(row.why, "broken")
		out.append("Turns %d to %d: %s at %s, %s." % [int(row.began), int(row.ended), EliminationRules.the_name(state, row.faction), _place(state, row.province), how])
	return out


# --- saves -----------------------------------------------------------------------------------------------------------------------

static func copy(rites: Dictionary) -> Dictionary:
	return rites.duplicate(true)


## `data` read back from a save; null, with the reason in `errors`, when it is not one.
static func from_data(data, state: GameState, errors) -> Variant:
	var out := new_rites()
	if not (data is Dictionary):
		GameState._report(errors, "The saved game's Ascension should be a group of named values.")
		return null
	for pid in Serial.to_string_array(data.get("sites", [])):
		if state.find_province(pid) == null:
			GameState._report(errors, "The saved game has a Noonmark at '%s', which is not a province on this map." % pid)
			return null
		out.sites.append(pid)
	var rows = data.get("running", {})
	for fid in (rows if rows is Dictionary else {}):
		var row = rows[fid]
		if not (row is Dictionary) or state.find_faction(str(fid)) == null or state.find_province(str(row.get("province", ""))) == null:
			GameState._report(errors, "The saved game has a rite that names no faction or province of this game.")
			return null
		out.running[str(fid)] = {"province": str(row.province)}
		for key in ["began", "need", "done", "march_turn", "march"]:
			out.running[str(fid)][key] = Serial.to_int(row.get(key, 0))
	var rest = data.get("rest", {})
	for fid in (rest if rest is Dictionary else {}):
		out.rest[str(fid)] = Serial.to_int(rest[fid])
	var told = data.get("told", {})
	for fid in (told if told is Dictionary else {}):
		out.told[str(fid)] = str(told[fid]) if told[fid] is String else "land"
	var log = data.get("log", [])
	for row in (log if log is Array else []):
		if row is Dictionary:
			out.log.append({"faction": str(row.get("faction", "")), "province": str(row.get("province", "")), "began": Serial.to_int(row.get("began", 0)),
				"ended": Serial.to_int(row.get("ended", 0)), "by": str(row.get("by", "")), "why": str(row.get("why", ""))})
			if not str(row.get("note", "")).is_empty():
				out.log[-1]["note"] = str(row.note)
	out.won = str(data.get("won", ""))
	out.wake = Serial.to_int(data.get("wake", 0))
	return out
