class_name BattleOfTheTurn
extends RefCounted
## The battle of the turn (owner-approved polish, 2026-12-10; newcomer round 2: "Battles were text only for me; I saw no fight"): the
## one battle of a turn's report that the report opens on, with a big Watch, and the place every fight of the turn gets a Watch marker
## on the map. Pure: it reads a report's events and the reader's own view of the game, never the truth, never draws a random number.
##
##   var pick := BattleOfTheTurn.pick(report.events, viewer, view_state)   {} when the turn had no battle the reader saw
##   var h := BattleOfTheTurn.highlight(pick, viewer, view_state, hold)    the highlight's words
##
## WHICH BATTLE. Every battle of the reader's own report counts: under fog of war that report lists only the battles the reader saw
## (GameSession.turn_report_for), so a battle the reader didn't take part in counts only when they saw it. Then, first match wins:
##   1. "capital"  a battle at the reader's capital;
##   2. "ruler"    a battle the reader's ruler fought in;
##   3. "yours"    the reader's biggest battle, by fighters (both sides together, as the battle began);
##   4. "seen"     a battle the reader saw but didn't fight: the biggest.
## Nobody in particular reading (watch mode, a finished game: `viewer` "" or not a faction of the state): a battle at any capital, then
## any ruler's, then the biggest. Ties within a step go to more fighters, then to the battle listed first in the report (the resolver's
## own fixed order), so the same report always picks the same battle.
##
## THE ENDING. On the game's last turn the highlight must not give the ending away before the playback reaches it (newcomer round 2: the
## replay said "Game over" before the capture played). `hold` (the game screen's ending_held(): the last turn still plays out on the
## board) keeps the winner, the losses and the capture out of the highlight's words; it names only who fought where.

const REASONS := ["capital", "ruler", "yours", "seen"]
const BATTLE_TYPES := ["battle", "border_battle"]
const CODEX := "battle_of_the_turn"


## The battle events of `events`, in report order.
static func battles(events: Array) -> Array:
	return events.filter(func(e): return e is Dictionary and BATTLE_TYPES.has(String(e.get("type", ""))))


## The battle of the turn among `events` (the reader's own report) for `viewer`: {"event", "reason", "index" (its place among the
## report's battles), "fighters"}, or {} when there is none. `state`: the reader's view after the turn (for its capital), or null.
static func pick(events: Array, viewer: String, state: GameState = null) -> Dictionary:
	var list := battles(events)
	var best := {}
	var best_key := []
	for i in list.size():
		var e: Dictionary = list[i]
		var reason := reason_for(e, viewer, state)
		if reason.is_empty():
			continue
		var key := [REASONS.find(reason), -fighters(e), i]
		if best.is_empty() or _less(key, best_key):
			best = {"event": e, "reason": reason, "index": i, "fighters": fighters(e)}
			best_key = key
	return best


## Why `e` could be the battle of the turn for `viewer` ("capital", "ruler", "yours", "seen"), the highest step it reaches.
static func reason_for(e: Dictionary, viewer: String, state: GameState = null) -> String:
	var anyone := not _is_faction(viewer, state)
	var mine := not anyone and Array(e.get("factions", [])).has(viewer)
	var provinces: Array = e.get("provinces", [])
	if state != null and String(e.get("type", "")) == "battle" and not provinces.is_empty():
		var at := String(provinces[0])
		for f in state.factions:
			if f.capital == at and (anyone or f.id == viewer):
				return "capital"
	for s in sides(e):
		if bool(s.ruler) and (anyone or String(s.faction) == viewer):
			return "ruler"
	if anyone or mine:
		return "yours"
	return "seen"


## A battle's fighters as it began, both sides together (its report's sides; 0 without a report).
static func fighters(e: Dictionary) -> int:
	var n := 0
	for s in sides(e):
		n += int(s.start)
	return n


## A battle's sides as its report has them: [{"faction", "name", "start", "lost", "ruler" (a ruler fought on it), "ruler_fell"}].
static func sides(e: Dictionary) -> Array:
	var numbers = e.get("numbers", {})
	if not (numbers is Dictionary):
		return []
	var report = numbers.get("report", {})
	if not (report is Dictionary):
		return []
	var out := []
	for sr in report.get("sides", []):
		if not (sr is Dictionary):
			continue
		var ruler: Dictionary = sr.get("ruler", {}) if sr.get("ruler") is Dictionary else {}
		var armies = sr.get("armies", [])
		out.append({"faction": String(sr.get("faction", "")), "name": String(sr.get("name", "")), "start": int(sr.get("fighters_start", 0)),
			"lost": int(sr.get("fighters_lost", 0)), "ruler": not ruler.is_empty(), "ruler_fell": bool(ruler.get("fell", false)),
			"routed": bool(sr.get("routed", false)), "armies": (armies as Array).size() if armies is Array else 0})
	return out


## One side's losses for the highlight: "Candlewake lost 18 of 76 fighters". Ticket 17 (newcomer round 14, turn 28): "Aurel Crown
## lost 18 of 39 fighters", yet all 39 were gone from the map: the side that loses a battle loses every army it had there (there
## are no retreats), so the line of a losing side with fighters still standing says how many fell in the fight and how many were
## lost when it broke, or with its army when it lost without breaking: "Aurel Crown lost all 39 fighters: 18 fell in the fight,
## 21 when the army broke". The numbers are the battle report's own (fighters_start, fighters_lost, routed).
static func loss_line(s: Dictionary, winner: String) -> String:
	var start := int(s.start)
	var fell := int(s.lost)
	var rest := start - fell
	if winner.is_empty() or String(s.faction) == winner or rest <= 0:
		return "%s lost %d of %d %s" % [s.name, fell, start, "fighter" if start == 1 else "fighters"]
	var many := int(s.get("armies", 1)) > 1
	var how := ("when its armies broke" if many else "when the army broke") if bool(s.get("routed", false)) \
		else ("with its armies when it lost the battle" if many else "with the army when it lost the battle")
	if start == 1:
		return "%s lost its only fighter %s" % [s.name, how]
	return "%s lost all %d fighters: %d fell in the fight, %d %s" % [s.name, start, fell, rest, how]


## The winner's faction id of a battle event ("" when it names none).
static func winner_of(e: Dictionary) -> String:
	var numbers = e.get("numbers", {})
	return String(numbers.get("winner", "")) if numbers is Dictionary else ""


## Where a battle was fought, in words: "at Fangridge", "on the border between Westwatch and Stonegate" (the provinces' names in `state`).
static func place(e: Dictionary, state: GameState = null) -> String:
	var names := []
	for pid in e.get("provinces", []):
		var pr: Province = state.find_province(String(pid)) if state != null else null
		names.append(pr.name if pr != null else "")
	if names.has(""):
		## no state to name them by: the report's own place ("of Fangridge (hills, fort)", "on the border between ...")
		var numbers = e.get("numbers", {})
		var p := String((numbers.get("report", {}) as Dictionary).get("place", "")) if numbers is Dictionary and numbers.get("report") is Dictionary else ""
		if p.begins_with("of "):
			return "at %s" % p.trim_prefix("of ").get_slice(" (", 0)
		return p if not p.is_empty() else "on the field"
	if names.size() >= 2 and String(e.get("type", "")) == "border_battle":
		return "on the border between %s and %s" % [names[0], names[1]]
	return "at %s" % " and ".join(PackedStringArray(names)) if not names.is_empty() else "on the field"


## The highlight's words for `chosen` (a pick()): {"title", "why", "fought", "result", "losses" ([one line per side]), "tooltip",
## "tone" ("win", "loss" or ""), "held" (the ending is held back: no result, no losses), "province" (the first province, to show on the map)}. {} for an empty pick.
static func highlight(chosen: Dictionary, viewer: String, state: GameState = null, hold: bool = false) -> Dictionary:
	if chosen.is_empty():
		return {}
	var e: Dictionary = chosen.event
	var where := place(e, state)
	var ss := sides(e)
	var who := []
	for s in ss:
		who.append("%s%s (%d %s)" % [s.name, " (you)" if String(s.faction) == viewer else "", int(s.start), "fighter" if int(s.start) == 1 else "fighters"])
	var fought := "%s fought %s." % [Serial.cap(" against ".join(PackedStringArray(who))) if not who.is_empty() else "Two armies", where]
	var result := ""
	var tone := ""
	var losses := []
	if hold:
		result = "Watch it to see how it ended."
	else:
		var w := winner_of(e)
		## the winner by name: its side in the report, else its faction in the reader's view (never its id)
		var wf: Faction = state.find_faction(w) if state != null and not w.is_empty() else null
		var wname := wf.faction_name if wf != null else "The winner"
		for s in ss:
			if String(s.faction) == w:
				wname = String(s.name)
		result = ("You won." if w == viewer else "%s won." % wname) if not w.is_empty() else ""
		tone = "win" if not w.is_empty() and w == viewer else ""
		if _is_faction(viewer, state) and not w.is_empty() and w != viewer and Array(e.get("factions", [])).has(viewer):
			result = "%s won: you lost." % wname
			tone = "loss"
		# The delay design: the levy was beaten but the land has not changed hands yet.
		var first: Array = e.get("provinces", [])
		var fought_at: Province = state.find_province(String(first[0])) if state != null and not first.is_empty() else null
		var claimant := DefenseRules.contester(state, fought_at) if fought_at != null else ""
		if not claimant.is_empty() and claimant == w:
			if w == viewer:
				result = "You won, but %s is contested: yours at the end of turn %d if you hold it alone." % [fought_at.name, state.current_turn + 1]
			elif fought_at.owner == viewer:
				result = "%s won: %s is contested. Drive them out this turn or lose it." % [wname, fought_at.name]
		for s in ss:
			var line := loss_line(s, w)
			if bool(s.ruler_fell):
				line += ", and its ruler fell"
			losses.append(line + ".")
	var why := String(WHY.get(String(chosen.reason), ""))
	if not _is_faction(viewer, state):
		why = String(WHY_ANYONE.get(String(chosen.reason), why))
	var tip := "%s %s" % [fought, result] if not result.is_empty() else fought
	if not losses.is_empty():
		tip += "\n" + "\n".join(PackedStringArray(losses))
	tip += "\n\n%s %s" % [why, HOW]
	var provinces: Array = e.get("provinces", [])
	return {"title": "Battle of the turn: %s" % where.trim_prefix("at ").trim_prefix("on "), "why": why, "fought": fought, "result": result,
		"losses": losses, "tooltip": tip, "held": hold, "tone": tone, "province": String(provinces[0]) if not provinces.is_empty() else ""}


## A Watch marker's words for one battle of the report: {"title", "tooltip"}. `chosen`: this battle is the battle of the turn.
static func marker_text(e: Dictionary, viewer: String, state: GameState = null, chosen: bool = false, hold: bool = false) -> Dictionary:
	var h := highlight({"event": e, "reason": reason_for(e, viewer, state), "index": 0, "fighters": fighters(e)}, viewer, state, hold)
	var title := "Watch the battle %s" % place(e, state)
	var tip := "%s %s" % [h.fought, h.result] if not String(h.result).is_empty() else String(h.fought)
	if not (h.losses as Array).is_empty():
		tip += "\n" + "\n".join(PackedStringArray(h.losses))
	tip += "\n\n" + ("This is the battle of the turn: the report opens on it. " if chosen else "") + MARKER_HOW
	return {"title": title, "tooltip": tip}


const WHY := {
	"capital": "It was fought at your capital.",
	"ruler": "Your ruler fought in it.",
	"yours": "It was your biggest battle this turn.",
	"seen": "You didn't fight in it, but you saw it: the biggest battle you saw.",
}
const WHY_ANYONE := {
	"capital": "It was fought at a capital.",
	"ruler": "A ruler fought in it.",
	"yours": "It was the biggest battle this turn.",
}
const HOW := "The report opens on one battle each turn: one at your capital first, then one your ruler fought, then your biggest by fighters. Watch plays it back as it was fought; watching never changes anything. Every other result is listed below it."
const MARKER_HOW := "Click to watch it play back, as it was fought; watching never changes anything. The marker stays on the map until the next turn starts."


static func _is_faction(viewer: String, state: GameState) -> bool:
	return not viewer.is_empty() and state != null and state.find_faction(viewer) != null


static func _less(a: Array, b: Array) -> bool:
	for k in a.size():
		if a[k] != b[k]:
			return a[k] < b[k]
	return false
