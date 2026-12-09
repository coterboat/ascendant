class_name EliminationRules
extends RefCounted
## Out of the game (three-seat games; the owner's 12-09 ask, card ASC-3WAY-1209 in docs/cloud-run-1209.md). Pure rules code.
##
## The rule: in a game of MIN_SEATS or more factions, a faction whose capital another faction owns at the end of a turn is
## OUT. Its armies (its ruler's with them) leave the board, its provinces become unowned and ungarrisoned (anyone may take
## them by marching in), its forts' building sites and its enchantments end, and it gives no more orders: TurnResolver drops
## any orders given for it and skips it in every phase (TurnResolver._faction_ids), and GameSession skips its seat. The last
## faction standing wins; if the last two fall in the same turn it is a draw (VictoryCheck). There is no diplomacy.
##
## Where it happens: the "elimination" phase, the last of the turn (after "enchantments", or after "rulers" in a game without
## magic; TurnResolver.phases adds it only where this applies), so every capture, siege, recruit, income and spell of the turn
## has happened first and "at the end of a turn" means exactly that. Factions are checked on the board as the phase begins,
## then put out in faction id order, so two factions that took each other's capital in one turn both go out.
##
## The seams (each one place, so a different ruling is a small change):
##   MIN_SEATS          how many factions a game needs for anyone to go out (3: a two-seat game ends on the capture instead,
##                      VictoryCheck, and so resolves byte for byte as it always did).
##   falls(state, f)    what puts a faction out: another faction owns its capital.
##   remove(s, fid, ..) what going out does to the board.
##
## Events: "faction_out" (phase "elimination", codex "faction_out"): numbers {"capital", "by", "armies", "provinces"};
## public under fog (FogData.AUDIENCE lists it as everyone's). Its text: "The Thornmane Clans are out: the Candlewake took
## Fangridge. Their 2 armies leave the board and their 5 provinces stand empty for anyone to take."

const MIN_SEATS := 3
const PHASE := "elimination"
const EVENT := "faction_out"
const CODEX := "faction_out"


## Whether anyone can go out in `state`'s game: it seats MIN_SEATS or more factions.
static func in_play(state: GameState) -> bool:
	return state != null and state.factions.size() >= MIN_SEATS


## Whether `faction_id` is out of the game (false for a faction that is not in it).
static func is_out(state: GameState, faction_id: String) -> bool:
	if state == null:
		return false
	var f := state.find_faction(faction_id)
	return f != null and f.out_turn > 0


## The factions still playing, in `order` (default: the state's factions in id order).
static func standing(state: GameState, order: Array = []) -> Array:
	var ids := order.duplicate()
	if ids.is_empty():
		for f in state.factions:
			ids.append(f.id)
		ids.sort()
	return ids.filter(func(fid): return not is_out(state, str(fid)))


## Whether faction `f` falls now: another faction owns its capital. "" when it doesn't, else the faction that owns it.
static func falls(state: GameState, f: Faction) -> String:
	if f.out_turn > 0:
		return ""
	var capital := state.find_province(f.capital)
	if capital == null or capital.owner.is_empty() or capital.owner == f.id:
		return ""
	return capital.owner


## The elimination phase: every faction that falls now goes out. `s` is the turn's working state; `events` gets one
## faction_out event per faction, in id order.
static func step(s: GameState, events: Array) -> void:
	if not in_play(s):
		return
	var turn := s.current_turn + 1  # the turn being resolved, as players count it
	var ids := []
	for f in s.factions:
		ids.append(f.id)
	ids.sort()
	var falling := {}  # decided on the board as the phase begins, so the order of removal changes nothing
	for fid in ids:
		var by := falls(s, s.find_faction(fid))
		if not by.is_empty():
			falling[fid] = by
	for fid in ids:
		if falling.has(fid):
			events.append(remove(s, fid, String(falling[fid]), turn))


## Puts `faction_id` out on `turn`: its armies leave, its provinces stand unowned and empty, its building sites and
## enchantments end. Returns its faction_out event.
static func remove(s: GameState, faction_id: String, by: String, turn: int) -> Dictionary:
	var f := s.find_faction(faction_id)
	f.out_turn = turn
	f.out_by = by
	f.gold = 0
	if f.has_ruler():
		f.ruler_status = RulerRules.DEAD  # its ruler leaves the board with its armies, and no successor comes
		f.successor_turn = 0
	if s.paths:
		f.research_target = ""
	var gone := []
	var kept: Array[Army] = []
	for a in s.armies:
		if a.owner == faction_id:
			gone.append(a.id)
		else:
			kept.append(a)
	s.armies = kept
	var freed := []
	for p in s.provinces:
		if p.owner == faction_id:
			p.owner = ""
			p.owned_since = 0
			freed.append(p.id)
		if not p.works.is_empty() and String(p.works.get("faction", "")) == faction_id:
			p.works = {}
	if s.sieges:
		for p in s.provinces:  # a siege ends where one side has just left the board
			if p.siege_since != 0 and not SiegeRules.siege_stands(s, p.id):
				p.siege_since = 0
	if s.magic:
		s.enchantments = s.enchantments.filter(func(e): return String(e.get("faction", "")) != faction_id)
	_lift_marks(s, faction_id)
	var capital := f.capital
	return {
		"type": EVENT, "phase": PHASE, "provinces": [capital] + freed.filter(func(pid): return pid != capital),
		"factions": [faction_id, by], "armies": [], "cause": "capital_held",  # public: the count, never the true ids
		"numbers": {"capital": capital, "by": by, "armies": gone.size(), "provinces": freed.size(), "turn": turn},
		"text": out_text(s, faction_id, by, gone.size(), freed.size()), "codex": CODEX,
	}


## A faction that is out marks no land: its marks lift (a scar, which only fades, stays as the land remembers it).
static func _lift_marks(s: GameState, faction_id: String) -> void:
	for pid in s.marks.keys():
		var entry = s.marks[pid]
		if not (entry is Dictionary) or not (entry.get("mark") is Dictionary):
			continue
		if String(entry.mark.get("faction", "")) == faction_id:
			entry.erase("mark")
			if entry.is_empty():
				s.marks.erase(pid)


## "The Thornmane Clans are out: the Aurel Crown took Fangridge. Their 2 armies leave the board and their 5 provinces stand
## empty for anyone to take."
static func out_text(s: GameState, faction_id: String, by: String, armies: int, provinces: int) -> String:
	var text := "%s are out: %s took %s." % [Serial.cap(the_name(s, faction_id)), the_name(s, by),
		TurnResolver._province_name(s, s.find_faction(faction_id).capital)]
	var parts := []
	if armies > 0:
		parts.append("their %d %s leave the board" % [armies, "army" if armies == 1 else "armies"])
	if provinces > 0:
		parts.append("their %d %s stand empty for anyone to take" % [provinces, "province" if provinces == 1 else "provinces"])
	if not parts.is_empty():
		text += " %s." % Serial.cap(" and ".join(parts))
	return text


## "the Thornmane Clans": a faction's name as a sentence names it.
static func the_name(s: GameState, faction_id: String) -> String:
	return "the %s" % TurnResolver._faction_name(s, faction_id)


## The factions that are out, in the order they went out (turn, then id): [{"faction", "turn", "by", "capital"}].
static func fallen_order(state: GameState) -> Array:
	var out := []
	for f in state.factions:
		if f.out_turn > 0:
			out.append({"faction": f.id, "turn": f.out_turn, "by": f.out_by, "capital": f.capital})
	out.sort_custom(func(a, b): return a.turn < b.turn or (a.turn == b.turn and String(a.faction) < String(b.faction)))
	return out


## What a capital's fall means to its owner in this game, for the warnings (Forecast.capital_stake_text): "you are out of the
## game" where factions go out, otherwise "you lose the game".
static func stake_words(state: GameState) -> String:
	return "you are out of the game" if in_play(state) else "you lose the game"
