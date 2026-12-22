class_name LandWin
extends RefCounted
## The land win (three-seat games; ticket 11, docs/cloud-run-1217-ai.md, docs/cloud-run-1221.md). Pure rules code, behind a switch.
##
## The rule: in a game that has it (GameState.land_win, chosen when the game is made), a faction that holds two thirds of the map's
## provinces (need(): 12 of Noonfork's 18) at the end of HOLD turns in a row wins, there and then. Falling under the share for one
## turn end starts its count again. The last faction standing still wins as always, and comes first when both happen in one turn.
## Two thirds means only one faction can ever be counting.
##
## Where it happens: the "land" phase, after "elimination", the very last of the turn, so the provinces a faction leaves behind when it
## goes out are nobody's when the land is counted. GameState.land_held keeps the count ({faction id: turn ends in a row}, only the
## faction that is counting); who owns a province is public, so a player's view carries the count whole (FogRules).
##
## Events (public): "land_lead" (codex "land_win"), each turn end a faction holds the share and has not won yet: numbers {"land", "need",
## "of", "held", "left", "by_turn"}; "land_broken" when a count ends short: numbers {"land", "need", "of"}. The win itself is
## VictoryCheck's game_over with cause "land".

const SHARE_NUM := 2
const SHARE_DEN := 3
const HOLD := 2
const PHASE := "land"
const LEAD := "land_lead"
const BROKEN := "land_broken"
const EVENT_TYPES := [LEAD, BROKEN]
const CODEX := "land_win"


static func in_play(state: GameState) -> bool:
	return state != null and state.land_win and EliminationRules.in_play(state)


## The provinces it takes: two thirds of the map's, rounded up.
static func need(state: GameState) -> int:
	return ceili(state.provinces.size() * float(SHARE_NUM) / SHARE_DEN)


## How many provinces `faction_id` holds.
static func land(state: GameState, faction_id: String) -> int:
	var n := 0
	for p in state.provinces:
		if p.owner == faction_id:
			n += 1
	return n


## How many turn ends in a row `faction_id` has held the share.
static func held(state: GameState, faction_id: String) -> int:
	return int(state.land_held.get(faction_id, 0))


## The faction that is counting down, or "".
static func leader(state: GameState) -> String:
	if not in_play(state):
		return ""
	for fid in state.land_held:
		return String(fid)
	return ""


## The faction that has won by land, or "".
static func winner(state: GameState) -> String:
	var fid := leader(state)
	return fid if not fid.is_empty() and held(state, fid) >= HOLD else ""


## The land phase: counts the board as the turn leaves it. `s` is the turn's working state.
static func step(s: GameState, events: Array) -> void:
	if not in_play(s):
		return
	var turn := s.current_turn + 1  # the turn being resolved, as players count it
	var before := s.land_held
	var now := {}
	for f in s.factions:
		if f.out_turn == 0 and land(s, f.id) >= need(s):
			now[f.id] = int(before.get(f.id, 0)) + 1
	s.land_held = now
	for fid in before:
		if not now.has(fid) and not EliminationRules.is_out(s, String(fid)):  # going out has its own words
			events.append(_event(s, BROKEN, String(fid), {}, broken_text(s, String(fid))))
	for fid in now:
		var left := HOLD - int(now[fid])
		if left > 0:
			events.append(_event(s, LEAD, String(fid), {"held": int(now[fid]), "left": left, "by_turn": turn + left},
				lead_text(s, String(fid), turn + left)))


static func _event(s: GameState, type: String, fid: String, numbers: Dictionary, text: String) -> Dictionary:
	var n := {"land": land(s, fid), "need": need(s), "of": s.provinces.size()}
	n.merge(numbers)
	return {"type": type, "phase": PHASE, "provinces": [], "factions": [fid], "armies": [], "cause": type, "numbers": n,
		"text": text, "codex": CODEX}


## "The Aurel Crown hold 13 of the 18 provinces. If they still hold 12 or more when turn 15 ends, they win the game."
static func lead_text(s: GameState, fid: String, by_turn: int) -> String:
	return "%s hold %d of the %d provinces. If they still hold %d or more when turn %d ends, they win the game." % [
		Serial.cap(EliminationRules.the_name(s, fid)), land(s, fid), s.provinces.size(), need(s), by_turn]


static func broken_text(s: GameState, fid: String) -> String:
	var n := land(s, fid)
	return "%s are down to %s, under the %d they need to win by land: their count starts again." % [
		Serial.cap(EliminationRules.the_name(s, fid)), "1 province" if n == 1 else "%d provinces" % n, need(s)]


## The rule in one sentence, for the Standings and the new game screen.
static func rule_text(provinces: int = 0) -> String:
	if provinces <= 0:
		return "Or by land: hold two thirds of the provinces at the end of %d turns in a row." % HOLD
	return "Or by land: hold %d of the %d provinces at the end of %d turns in a row." % [
		ceili(provinces * float(SHARE_NUM) / SHARE_DEN), provinces, HOLD]


## One short line for the plaque, or {} when nobody is near the share: {"text", "alarm" (a rival wins unless stopped), "mine"}.
## "Aurel Crown: 13 of 18 provinces, wins when this turn ends", or, from NEAR provinces short, "Aurel Crown: 10 of the 12 provinces that win".
const NEAR := 2

static func status_line(view: GameState, viewer: String) -> Dictionary:
	if not in_play(view) or not winner(view).is_empty():
		return {}
	var c := countdown(view, viewer)
	if not c.is_empty():
		var when := "when this turn ends" if int(c.turn) == view.current_turn + 1 else "when turn %d ends" % int(c.turn)
		return {"text": "%s: %d of %d provinces, %s %s" % ["You" if c.mine else TurnResolver._faction_name(view, String(c.faction)), int(c.land),
			int(c.of), "win" if c.mine else "wins", when], "alarm": not bool(c.mine), "mine": bool(c.mine)}
	var best := ""
	for f in view.factions:
		if f.out_turn == 0 and land(view, f.id) >= need(view) - NEAR and (best.is_empty() or land(view, f.id) > land(view, best)):
			best = f.id
	if best.is_empty():
		return {}
	return {"text": "%s: %d of the %d provinces that win by land" % ["You" if best == viewer else TurnResolver._faction_name(view, best),
		mini(land(view, best), need(view)), need(view)], "alarm": false, "mine": best == viewer}


## The countdown as `viewer` should read it before giving orders, or {} when nobody is counting: {"faction", "mine", "turn", "land",
## "need", "of", "spare" (provinces they can lose and still win), "title", "text"}.
static func countdown(view: GameState, viewer: String) -> Dictionary:
	var fid := leader(view)
	if fid.is_empty() or held(view, fid) >= HOLD:
		return {}
	var n := land(view, fid)
	var turn := view.current_turn + HOLD - held(view, fid)
	var spare := n - need(view)
	var mine := fid == viewer
	var out := {"faction": fid, "mine": mine, "turn": turn, "land": n, "need": need(view), "of": view.provinces.size(), "spare": spare}
	var now := turn == view.current_turn + 1
	var when := "when this turn ends" if now else "when turn %d ends" % turn
	if mine:
		out["title"] = "You win %s if you keep your land" % when
		out["text"] = "You hold %d of the %d provinces. Hold %d or more %s and you win the game. %s" % [n, view.provinces.size(),
			need(view), when, "Lose one more than you take and the count starts again." if spare == 0
			else "You can lose %d and still win." % spare]
	else:
		var who := EliminationRules.the_name(view, fid)
		var take := spare + 1
		out["title"] = "%s win %s unless they lose land" % [Serial.cap(who), when]
		out["text"] = "%s hold %d of the %d provinces, and win if they still hold %d %s. Take %s from them, and more if they take others, to stop it." % [
			Serial.cap(who), n, view.provinces.size(), need(view), when, "a province" if take == 1 else "%d provinces" % take]
	return out
