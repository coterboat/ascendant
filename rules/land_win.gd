class_name LandWin
extends RefCounted
## Winning by land, in games of three (the owner's yes of 12-22 to ticket 11; docs/cloud-run-1222-landwin.md). Pure rules code.
##
## The rule: a faction that holds `need` of the map's provinces at the end of `hold` turns running wins the game, however many
## factions still stand. On Noonfork that is 12 of 18, two turn ends running (LandWinData). Last faction standing still wins as before.
##
## What counts as held: owning the province when the turn ends, after captures, sieges and eliminations: the colour on the map, and
## the number in the Standings. A besieged fort still counts for its owner until it is taken. Free Holds and empty land count for
## nobody, and the share is always of the whole map. Who owns what is public under fog of war, so every seat reads the same count.
##
## Where it lives: GameState.land_win, {} in a game without the rule (every game of two, and every save from before it, which saves
## and replays byte for byte as it did). With it: {"need", "hold", "near" (the numbers this game is played with), "by" (the faction
## that holds the share now, "" for none), "since" (the turn, as players count, at whose end it first did, 0 for none)}.
##
## Where it happens: the "land" phase, the very last of the turn (after "elimination"): step() counts, and tells everyone with a
## "land_race" event (public, FogData.AUDIENCE) when a faction comes close, holds the share, or loses it again. VictoryCheck then
## asks winner(). The share is more than half the map, so two factions never hold it together and it can't be a draw. A capital that
## falls on the same turn goes first: if one faction is left standing it has won that way.

const PHASE := "land"
const EVENT := "land_race"
const CODEX := "land_win"
const KEYS := ["need", "hold", "near", "by", "since"]
## What a land_race event says (its "cause").
const NEAR := "near"
const HOLDING := "holding"
const BROKEN := "broken"


## Turns the rule on for a game that starts now (GameState.create). Nothing in a game of fewer than LandWinData.MIN_FACTIONS.
static func setup(state: GameState) -> void:
	if state.factions.size() < LandWinData.MIN_FACTIONS:
		return
	var n := state.provinces.size()
	var need := need_for(n)
	state.land_win = {"need": need, "hold": LandWinData.HOLD, "near": maxi(1, need - LandWinData.NEAR), "by": "", "since": 0}


## The provinces to hold on a map of `total`: LandWinData.SHARE of them, rounded up.
static func need_for(total: int) -> int:
	return ceili(total * int(LandWinData.SHARE[0]) / float(LandWinData.SHARE[1]) - 0.000001)


static func in_play(state: GameState) -> bool:
	return state != null and not state.land_win.is_empty()


static func need(state: GameState) -> int:
	return int(state.land_win.get("need", 0))


## How many provinces `faction_id` owns.
static func land_of(state: GameState, faction_id: String) -> int:
	var n := 0
	for p in state.provinces:
		if p.owner == faction_id:
			n += 1
	return n


## The faction that held the share when the last turn ended, or "".
static func holder(state: GameState) -> String:
	return String(state.land_win.get("by", "")) if in_play(state) else ""


## At the end of how many turns running the holder has held it (0 with no holder). `turns_done` is state.current_turn.
static func held(state: GameState) -> int:
	if holder(state).is_empty():
		return 0
	return state.current_turn - int(state.land_win.since) + 1


## The turn (as players count) at whose end the holder wins if it still holds the share; 0 with no holder.
static func win_turn(state: GameState) -> int:
	return 0 if holder(state).is_empty() else int(state.land_win.since) + int(state.land_win.hold) - 1


## The faction that has won by land, or "" (VictoryCheck).
static func winner(state: GameState) -> String:
	return holder(state) if in_play(state) and held(state) >= int(state.land_win.hold) else ""


## Where `faction_id` stands: HOLDING, NEAR or "".
static func stage(state: GameState, faction_id: String) -> String:
	if not in_play(state):
		return ""
	if holder(state) == faction_id:
		return HOLDING
	return NEAR if land_of(state, faction_id) >= int(state.land_win.near) else ""


## The faction everyone should look at: the holder, else the one with the most land among those that are close ("" for none; ties by id).
static func front_runner(state: GameState) -> String:
	if not in_play(state):
		return ""
	if not holder(state).is_empty():
		return holder(state)
	var best := ""
	var most := 0
	for fid in _ids(state):
		var n := land_of(state, fid)
		if n > most and stage(state, fid) == NEAR:
			best = fid
			most = n
	return best


## How many provinces must be taken from `faction_id` to bring it under the share (0 when it is under it).
static func to_break(state: GameState, faction_id: String) -> int:
	return maxi(0, land_of(state, faction_id) - need(state) + 1)


## The land phase. `s` is the turn's working state, `before` the state the turn began with.
static func step(s: GameState, events: Array, before: GameState) -> void:
	if not in_play(s):
		return
	var turn := s.current_turn + 1  # the turn being resolved, as players count it
	var was := holder(s)
	var now := ""
	for fid in _ids(s):
		if land_of(s, fid) >= need(s):
			now = fid
	if now != was:
		s.land_win.by = now
		s.land_win.since = turn if not now.is_empty() else 0
		if not was.is_empty() and s.find_faction(was).out_turn == 0:  # one that is out has its own news
			events.append(_event(s, was, BROKEN, turn))
	if not now.is_empty():
		if turn < int(s.land_win.since) + int(s.land_win.hold) - 1:  # the turn it wins, the game_over event says so
			events.append(_event(s, now, HOLDING, turn))
		return
	for fid in _ids(s):
		if fid != was and land_of(s, fid) >= int(s.land_win.near) and land_of(before, fid) < int(s.land_win.near):
			events.append(_event(s, fid, NEAR, turn))


static func _event(s: GameState, faction_id: String, cause: String, turn: int) -> Dictionary:
	var numbers := {"land": land_of(s, faction_id), "need": need(s), "total": s.provinces.size(), "hold": int(s.land_win.hold), "turn": turn}
	if cause == HOLDING:
		numbers["win_turn"] = int(s.land_win.since) + int(s.land_win.hold) - 1
		numbers["to_break"] = to_break(s, faction_id)
	return {"type": EVENT, "phase": PHASE, "provinces": [], "factions": [faction_id], "armies": [], "cause": cause,
		"numbers": numbers, "text": event_text(s, faction_id, cause, numbers), "codex": CODEX}


static func event_text(s: GameState, faction_id: String, cause: String, n: Dictionary) -> String:
	var who := Serial.cap(EliminationRules.the_name(s, faction_id))
	match cause:
		HOLDING:
			return "%s hold %d of the %d provinces, enough to win by land. If they still hold %d when turn %d ends, they win the game. Taking %s from them stops it." % [
				who, n.land, n.total, n.need, n.win_turn, _provinces(int(n.to_break))]
		BROKEN:
			return "%s no longer hold the %d provinces a win by land needs (%d now), so their count starts again." % [who, n.need, n.land]
	return "%s hold %d of the %d provinces and are close to a win by land: %d, held at the end of %s, wins the game." % [
		who, n.land, n.total, n.need, turns_words(int(n.hold))]


## "two turns running", "one turn".
static func turns_words(n: int) -> String:
	const WORDS := ["no turns", "one turn", "two turns running", "three turns running", "four turns running", "five turns running"]
	return WORDS[n] if n >= 0 and n < WORDS.size() else "%d turns running" % n


## The rule in one sentence, with this game's own numbers: for the Standings, the new game screen and the guide. "" without it.
static func rule_text(state: GameState) -> String:
	if not in_play(state):
		return ""
	return "Or win by land: hold %d of the map's %d provinces at the end of %s." % [need(state), state.provinces.size(),
		turns_words(int(state.land_win.hold))]


## `viewer`'s own words for the race now, for the notices and the top bar's hover: {"stage", "faction", "you", "title", "text", "short" (one line, for the Standings)}, or {}
## while nobody is close. Reads only who owns what, which is public. `state` may be a view. The screens read it through
## Forecast.land_alert, which adds what the viewer can see of the armies.
static func alert(state: GameState, viewer: String) -> Dictionary:
	var fid := front_runner(state)
	if fid.is_empty() or state.find_faction(fid) == null:
		return {}
	var at := stage(state, fid)
	var you := fid == viewer
	var land := land_of(state, fid)
	var total := state.provinces.size()
	var who := EliminationRules.the_name(state, fid)
	var short := TurnReportText.faction_short(state, fid)
	var title := ""
	var text := ""
	if at == HOLDING:
		var last := win_turn(state) == state.current_turn + 1
		var by_when := "at the end of this turn" if last else "at the end of turn %d" % win_turn(state)
		if you:
			title = "Hold on and you win"
			text = "You hold %d of the %d provinces. If you still hold %d %s, you win the game by land. %s" % [
				land, total, need(state), by_when, "Lose even one and your count starts again." if land == need(state) else "You can lose %s and still win." % _provinces(land - need(state))]
		else:
			title = "Stop %s now" % short if last else "%s are winning by land" % Serial.cap(short)
			text = "%s hold %d of the %d provinces. If they still hold %d %s, they win the game. Take %s from them %s to stop it, whoever does it. %s" % [
				Serial.cap(who), land, total, need(state), by_when, _provinces(to_break(state, fid)),
				"this turn" if last else "before then", reach_text(state, viewer, fid)]
	elif you:
		title = "You are close to a win by land"
		text = "You hold %d of the %d provinces. Hold %d at the end of %s and you win the game, whoever is still standing. A rival who gets there first wins the same way, and your rivals are told how close you are." % [
			land, total, need(state), turns_words(int(state.land_win.hold))]
	else:
		title = "%s are close to a win by land" % Serial.cap(short)
		text = "%s hold %d of the %d provinces. If they hold %d at the end of %s, they win the game. %s" % [Serial.cap(who), land, total,
			need(state), turns_words(int(state.land_win.hold)), reach_text(state, viewer, fid)]
	var short_line := "%s: %d of the %d provinces a win by land needs." % ["You" if you else Serial.cap(short), land, need(state)]
	if at == HOLDING:
		short_line = "%s at the end of %s, unless %s taken from %s." % ["You win" if you else "%s win" % Serial.cap(short),
			"this turn" if win_turn(state) == state.current_turn + 1 else "turn %d" % win_turn(state),
			"1 province is" if to_break(state, fid) == 1 else "%d provinces are" % to_break(state, fid), "you" if you else "them"]
	return {"stage": at, "faction": fid, "you": you, "title": title, "text": text, "short": short_line}


## `faction_id`'s provinces next to `viewer`'s armies, in words, so the warning says where to start.
static func reach_text(state: GameState, viewer: String, faction_id: String) -> String:
	var names := []
	for p in state.provinces:
		if p.owner != faction_id:
			continue
		if state.armies.any(func(a): return a.owner == viewer and (p.neighbors.has(a.location) or a.location == p.id)):
			names.append(p.name)
	names.sort()
	if names.is_empty():
		return "None of your armies stands next to their land."
	return "Your armies can reach %s of theirs: %s." % [_provinces(names.size()), RulerRules._and_list(names)]


static func _provinces(n: int) -> String:
	return "1 province" if n == 1 else "%d provinces" % n


static func _ids(state: GameState) -> Array:
	var ids := state.factions.map(func(f): return f.id)
	ids.sort()
	return ids


# --- saving ---------------------------------------------------------------------------------------

## `data` (a saved game's land_win) with its numbers as whole numbers, {} for {}.
static func from_dict(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	return {"need": Serial.to_int(data.get("need")), "hold": Serial.to_int(data.get("hold")), "near": Serial.to_int(data.get("near")),
		"by": str(data.get("by", "")), "since": Serial.to_int(data.get("since"))}


## GameState.validate's part.
static func validate(state: GameState, errors) -> bool:
	if not in_play(state):
		return true
	var w := state.land_win
	if int(w.need) * 2 <= state.provinces.size() or int(w.need) > state.provinces.size() or int(w.hold) < 1:
		Serial.report(errors, "The land win asks for %d of %d provinces for %d turns, which this game can't be played with." % [
			int(w.need), state.provinces.size(), int(w.hold)])
		return false
	if not String(w.by).is_empty() and (state.find_faction(String(w.by)) == null or int(w.since) < 1):
		Serial.report(errors, "The land win is held by '%s', which is not a faction in this game." % String(w.by))
		return false
	return true
