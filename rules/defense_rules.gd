class_name DefenseRules
## Province defense (12-22; numbers in DefenseData). The owner's ask: "a way to spend a little bit of gold to get static
## defense in a region. It should also slowly build up over time to a certain level."
##
## Every province a faction owns has a defense level, 0 to DefenseData.CAP: that many levy fighters who never leave it.
##   - It grows by itself: +1 for every DefenseData.GROW_TURNS turns in a row in which nothing happens there (no battle, no
##     army of another faction), up to DefenseData.NATURAL. Land owned when the game starts begins at DefenseData.START.
##   - A Defend order (DefendOrder) raises it by one for DefenseData.COST gold, once a turn per province, up to the cap. It is
##     paid with the recruits and stands from the next turn.
##   - In a battle in the province the levy fights on its owner's side, beside any army of the owner's there or alone
##     (levy(): a transient army, never in GameState.armies, so nothing that moves, counts, feeds or draws armies sees it).
##     It holds the ground. Every levy fighter that falls is a level lost; if the owner loses the battle the level is 0.
##   - A captured province starts from 0 and waits the full GROW_TURNS.
##   - At a fort in a game with sieges the levy fights only when no army of the owner's is there after the fort's own
##     battles, in the open, without the walls: walls or levy, never both.
##   - Fog: a view carries a rival province's level where the viewer sees the province, DefenseData.UNKNOWN elsewhere
##     (FogRules.build_view); guess() is what a forecast assumes then.
## A game carries the rule in GameState.defense, set when it is created, so a game without it resolves, saves and replays
## exactly as before. DEFAULT is what a new game gets when its config doesn't say (GameScreen.starting_state).

## Whether a new game plays province defense when its config doesn't say. The lane's one switch.
static var DEFAULT := false  # the play branch (12-23): off until its balance is right; flip here to have new games play levies

## A diagnosis switch (12-22, off): a battle won against a levy standing alone is no victory to feed on. It relights no flame
## (WickRules.battle_facts), raises no dead (TurnResolver._fight) and is no fuel to the computer (AIWick). The bench sets it with
## ASCENDANT_DEFENSE_NOSPOILS=1, to test whether levies unbalance the game by feeding the faction that is paid for won battles.
static var no_spoils := false
static var _alone_now := false  # set by TurnResolver._levy_battle around the battle of a levy standing alone

static var _types := {}  # faction id -> its levy UnitType (made once)


static func in_play(state: GameState) -> bool:
	return state != null and state.defense


## Whether any province can be held by fighters who never leave it: by this rule, or because the Clans live in dens (12-30, DenRules). A den's
## people fight through levy() like any levy, in a game with province defense or without.
static func any_levies(state: GameState) -> bool:
	return in_play(state) or DenRules.on(state) or WaxRules.on(state)


## Design B (12-22, off; the director's ask after the bench: a levy that buys the defender time). In a game with it:
##   - an army that beats a province's levy does not take the province that turn. The province is contested: it changes hands at
##     the end of the NEXT turn if an army of that faction still stands there alone (TurnResolver._capture). The owner keeps it,
##     and its income, for that turn, and has that turn to drive the army out; if it does, or the army leaves, nothing is lost
##     but the levy.
##   - open land stops at the natural level: only a fort or a capital can be raised to the cap (cap()).
## A game carries it in GameState.defense_delay, set when it is created ("defense_delay" in the flags; the bench: ASCENDANT_DEFENSE_DELAY=1).
static func delays(state: GameState) -> bool:
	return in_play(state) and state.defense_delay


## Stronger levies (12-22, off): each level is a fighter of DefenseData.STRONG_STATS. GameState.defense_strong, set when the game
## is created ("defense_strong" in the flags; the bench: ASCENDANT_DEFENSE_STRONG=1).
static func strong(state: GameState) -> bool:
	return in_play(state) and state.defense_strong


## The most `p`'s levy can be raised to: DefenseData.CAP, or with design B the natural level in open land.
static func cap(state: GameState, p: Province) -> int:
	if delays(state) and p != null and not (p.is_capital or p.has_fort or p.fort_level > 0):
		return DefenseData.NATURAL
	return DefenseData.CAP


## The faction that contests `p` (design B), or "".
static func contester(state: GameState, p: Province) -> String:
	return String(p.contested.get("faction", "")) if delays(state) and p != null else ""


## The defense level of `p` as the rules use it: 0 for a neutral province and in a game without the rule. In a view, a level
## the viewer can't see comes back as guess().
static func level(state: GameState, p: Province) -> int:
	if not in_play(state) or p == null or p.owner.is_empty():
		return 0
	return guess() if p.defense == DefenseData.UNKNOWN else clampi(p.defense, 0, DefenseData.CAP)


## True when `p`'s level is hidden from the view's owner (fog).
static func is_unknown(state: GameState, p: Province) -> bool:
	return in_play(state) and p != null and not p.owner.is_empty() and p.defense == DefenseData.UNKNOWN


## What a forecast assumes of a level it can't see: the natural level, which any quiet province reaches by itself.
static func guess() -> int:
	return DefenseData.NATURAL


## The level `p` will have at the start of next turn if nothing happens there and `raised` more levels are paid for.
static func next_level(state: GameState, p: Province, raised: int = 0) -> int:
	var now := level(state, p)
	if not in_play(state) or p == null or p.owner.is_empty():
		return now
	var out := mini(cap(state, p), now + raised) if raised > 0 else now
	if now < DeepResearch.levy_natural(state, p.owner) and p.defense_wait + 1 >= DefenseData.GROW_TURNS:
		out = mini(DefenseData.CAP, out + 1)
	return out


## Turns until `p` grows a level by itself if nothing happens there (1 = at the end of this turn); 0 when it won't.
static func turns_to_grow(state: GameState, p: Province) -> int:
	if not in_play(state) or p == null or p.owner.is_empty() or level(state, p) >= DeepResearch.levy_natural(state, p.owner):
		return 0
	return maxi(1, DefenseData.GROW_TURNS - p.defense_wait)


## The levy unit type of `faction_id` (one object per faction, made once): DefenseData.STATS with the faction's trait.
static func unit_type(faction_id: String, strong: bool = false) -> UnitType:
	var stats: Dictionary = DefenseData.STRONG_STATS if strong else DefenseData.STATS
	var key := "%s|%s" % [faction_id, strong]
	if not _types.has(key):
		var row := DefenseData.row(faction_id)
		var ut := UnitType.new()
		ut.id = String(row.id)
		ut.name = String(row.unit)
		ut.hp = int(stats.hp)
		ut.attack = int(stats.attack)
		ut.defense = int(stats.defense)
		ut.morale = int(stats.morale)
		ut.cost = 0
		ut.trait_id = String(row.trait)
		ut.trait_description = String(AutoBattleResolver.TRAIT_TEXT.get(ut.trait_id, ""))
		_types[key] = ut
	return _types[key]


## The levy unit type with this id, or null (codex, tooltips and art look types up by id).
static func type_by_id(type_id: String) -> UnitType:
	for fid in DefenseData.LEVIES:
		if String(DefenseData.LEVIES[fid].id) == type_id:
			return unit_type(fid)
	return unit_type("") if type_id == String(DefenseData.DEFAULT.id) else null


## The levy of `province_id` as an army for one battle or one forecast: `level` fresh fighters of its owner's, id
## "levy-<province id>", standing there. null when the province has none (level 0, neutral, no rule). Never added to the
## state: the caller hands it to the battle and reads what is left of it.
static func levy(state: GameState, province_id: String) -> Army:
	var p: Province = state.find_province(province_id) if state != null else null
	var n := level(state, p)
	var living := DenRules.count(state, p)
	var asleep := WaxRules.sleepers(state, p)  # 12-31: the dead who rise against an invader of Deep Wake
	if n + living + asleep <= 0:
		return null
	var army := Army.new()
	army.id = DefenseData.ARMY_PREFIX + province_id
	army.owner = p.owner
	army.location = province_id
	var ut := unit_type(p.owner, strong(state))
	for i in n:
		army.units.append(Unit.new(ut, p.owner))
	for i in living:
		army.units.append(Unit.new(DenRules.fighter(state, p.owner, false), p.owner))
	if asleep > 0:
		var dead := TurnResolver.recruitable_type(state.find_faction(p.owner), String(WaxRules.rule(state).horde[0]))
		for i in asleep:
			army.units.append(Unit.new(dead, p.owner))
	return army


## Whether `p` is a fort the siege rules run (walls, a garrison inside): there the levy stands aside for an army.
static func at_fort(state: GameState, p: Province) -> bool:
	return state != null and state.sieges and p != null and p.fort_level > 0


## The levy that would meet an army of `attacker` marching into `province_id` on the board as `state` shows it, or null:
## none in the attacker's own land, and at a fort none while an army of the owner's stands there (walls or levy).
## `ghost` is the view note level of an army only remembered there (a forecast on a player's view passes it): such an army is not
## there as far as the viewer knows, so it doesn't stand the levy down.
static func levy_against(state: GameState, province_id: String, attacker: String, ghost: String = "") -> Army:
	var p: Province = state.find_province(province_id) if state != null else null
	if p == null or p.owner.is_empty() or p.owner == attacker:
		return null
	if at_fort(state, p):
		for a in state.armies:
			if a.location == province_id and a.owner == p.owner and (ghost.is_empty() or String(a.seen.get("level", "")) != ghost):
				return null
	return levy(state, province_id)


## "the Stonegate Watch": the levy of `p` under its owner (or `owner`, for a province that has just changed hands).
static func levy_title(state: GameState, p: Province, owner: String = "") -> String:
	if p == null:
		return "the levy"
	if DenRules.count(state, p) > 0 and not in_play(state):
		return DenRules.title(p)
	if WaxRules.sleepers(state, p) > 0 and not in_play(state):
		return "the sleepers of %s" % p.name  # 12-31
	return "the %s %s" % [p.name, DefenseData.levy_name(owner if not owner.is_empty() else p.owner)]


## Why `faction_id` can't raise the defense of `province_id`, as {"code", "reason"}, or {} when it can. `start` is the state
## at the start of the turn (the level and cap are read there; "still yours" from `state`); `raised` is {province id: Defend
## orders already accepted for it this turn}.
static func check_raise(state: GameState, faction_id: String, province_id: String, start: GameState = null, raised: Dictionary = {}) -> Dictionary:
	if not in_play(state):
		return _reject("no_defense", "This game doesn't have province defense.")
	var p := state.find_province(province_id)
	if p == null:
		return _reject("unknown_province", "That is not a province on the map.")
	if p.owner != faction_id:
		return _reject("not_yours", "You can only raise the defense of a province you own, and %s isn't yours." % p.name)
	var before: Province = start.find_province(province_id) if start != null else p
	if before == null or before.owner != faction_id:
		return _reject("not_yours", "You can only raise the defense of a province you owned when the turn began, and %s wasn't yours." % p.name)
	if not contester(state, p).is_empty():
		return _reject("contested", "%s is contested: a new levy would stand only after it has fallen. Drive the army out first." % p.name)
	if int(raised.get(province_id, 0)) >= DefenseData.RAISES_A_TURN:
		return _reject("already_raised", "%s is already being raised this turn: one level a turn in each province." % RulerRules._cap(levy_title(state, p)))
	if level(start if start != null else state, before) >= cap(state, before):
		return _reject("defense_full", "%s is at %d, the most %s." % [RulerRules._cap(levy_title(state, p)), level(start if start != null else state, before),
			"a province holds" if cap(state, before) == DefenseData.CAP else "open land holds: only a fort or a capital can be raised further"])
	return {}


## The battle is over: `levy_army` is what is left of the levy that fought in `p` for `owner`. Sets the level (0 when the
## owner lost) and returns the block for the battle event: {"faction", "name", "before", "after", "text"}.
static func after_battle(state: GameState, p: Province, owner: String, levy_army: Army, before: int, winner: String) -> Dictionary:
	var left := levy_army.units.size() if winner == owner else 0
	var title := RulerRules._cap(levy_title(state, p, owner))
	var fell := before - left
	var den := p.den  # 12-30: the levy proper falls first
	p.den = mini(p.den, left)
	if in_play(state):
		p.defense = mini(p.defense, left - p.den) if p.defense >= 0 else left - p.den
		p.defense_wait = 0
	var text: String
	if WaxRules.is_waxen(state, owner) and den <= 0 and not in_play(state):
		text = "%s rose to fight too (%d). %s" % [title, before, "None of them is left." if left <= 0 else "The %d still standing sank back into the wax." % left]
	elif left <= 0:
		text = "%s fought too (%d) and was wiped out." % [title, before]
	elif fell <= 0:
		text = "%s fought too (%d) and lost nobody." % [title, before]
	elif den > 0 and not in_play(state):
		text = "%s fought too (%d): %d fell, so %d are left." % [title, before, fell, left]
	else:
		text = "%s fought too (%d): %d fell, so its defense is %d." % [title, before, fell, left]
	return {"faction": owner, "name": DefenseData.levy_name(owner), "before": before, "after": left, "text": text, "alone": _alone_now}


## A province changed hands (or lost its owner): the levy is gone and the wait starts again.
static func on_owner_change(state: GameState, p: Province) -> void:
	if p != null:
		p.den = 0
	if in_play(state) and p != null:
		p.defense = DeepResearch.levy_capture_start(state, p.owner) if not p.owner.is_empty() else 0  # 12-22: March Law; else 0
		p.defense_wait = 0
		p.contested = {}


## The end of a turn: natural growth. `battle_sites` is {province id: true} where a battle was fought this turn. A province
## with a battle or an army of another faction waits again from 0; a quiet one below the natural level counts a turn, and
## gains a level when it has counted DefenseData.GROW_TURNS. No event: the province's card says when.
static func grow_step(state: GameState, battle_sites: Dictionary) -> void:
	if not in_play(state):
		return
	var foreign := {}
	for a in state.armies:
		var p := state.find_province(a.location)
		if p != null and a.owner != p.owner:
			foreign[p.id] = true
	for p in state.provinces:
		if p.owner.is_empty():
			p.defense = 0
			p.defense_wait = 0
		elif battle_sites.has(p.id) or foreign.has(p.id):
			p.defense_wait = 0
		elif p.defense < DeepResearch.levy_natural(state, p.owner):
			p.defense_wait += 1
			if p.defense_wait >= DefenseData.GROW_TURNS:
				p.defense += 1
				p.defense_wait = 0
		else:
			p.defense_wait = 0


## Turns the rule on for a new game (before turn 1): owned land starts at DefenseData.START.
static func setup(state: GameState) -> void:
	state.defense = true
	for p in state.provinces:
		p.defense = DefenseData.START if not p.owner.is_empty() else 0
		p.defense_wait = 0


## What is wrong with the defense fields of `state`, in plain words ([] when fine). A view may carry UNKNOWN.
static func problems(state: GameState) -> Array:
	var out := []
	for p in state.provinces:
		if not state.defense:
			if p.defense != 0 or p.defense_wait != 0 or not p.contested.is_empty():
				out.append("Province '%s' has a defense level, but this game has no province defense." % p.id)
			continue
		var low := DefenseData.UNKNOWN if state.is_view else 0
		if p.defense < low or p.defense > DefenseData.CAP:
			out.append("Province '%s' has defense %d; it must be from 0 to %d." % [p.id, p.defense, DefenseData.CAP])
		if p.defense_wait < 0 or p.defense_wait >= DefenseData.GROW_TURNS:
			out.append("Province '%s' has waited %d turns for its defense; it must be under %d." % [p.id, p.defense_wait, DefenseData.GROW_TURNS])
		if not p.contested.is_empty() and (not state.defense_delay or state.find_faction(String(p.contested.get("faction", ""))) == null):
			out.append("Province '%s' is contested, but not by a faction in a game where levies delay a capture." % p.id)
		if p.owner.is_empty() and p.defense > 0:
			out.append("Province '%s' is neutral, so it can't have a defense level." % p.id)
	return out


# --- words every screen shares --------------------------------------------------------------------------

## One line for the province's card: "Watch 2 of 4 · 3 next turn" (the growth or a queued raise), "Watch 2 of 4".
static func line(state: GameState, p: Province, raised: int = 0) -> String:
	if not in_play(state) or p == null or p.owner.is_empty():
		return ""
	if is_unknown(state, p):
		return "%s ? (out of sight)" % DefenseData.levy_name(p.owner)
	var now := level(state, p)
	var text := "%s %d of %d" % [DefenseData.levy_name(p.owner), now, cap(state, p)]
	var next := next_level(state, p, raised)
	if next != now:
		text += " · %d next turn" % next
	return text


## The hover for that line: what a level is, how it grows, what raising costs.
static func detail(state: GameState, p: Province) -> String:
	if not in_play(state) or p == null or p.owner.is_empty():
		return ""
	var ut := unit_type(p.owner, strong(state))
	var text := "%s: %d levy fighter%s (%d hit points, attack %d, defense %d%s) who never leave %s. They fight beside any army of its owner's here, or alone." % [
		RulerRules._cap(levy_title(state, p)), level(state, p), "" if level(state, p) == 1 else "s", ut.hp, ut.attack, ut.defense,
		", " + ut.trait_id if not ut.trait_id.is_empty() else "", p.name]
	if is_unknown(state, p):
		text = "%s: you can't see how many. A quiet province grows to %d by itself." % [RulerRules._cap(levy_title(state, p)), DefenseData.NATURAL]
	var wait := turns_to_grow(state, p)
	if wait > 0 and not is_unknown(state, p):
		text += " Grows by 1 in %d quiet turn%s (to %d by itself)." % [wait, "" if wait == 1 else "s", DefenseData.NATURAL]
	text += " %d gold raises it by 1, up to %d. Whoever takes the province starts from 0." % [DefenseData.COST, cap(state, p)]
	if delays(state):
		text += " An army that beats it takes the province a turn later, if it still stands here alone."
	if not contester(state, p).is_empty():
		text += " The %s beat it: %s is theirs when this turn ends unless they are driven out or leave." % [
			state.find_faction(contester(state, p)).faction_name, p.name]
	if at_fort(state, p):
		text += " At a fort it fights only when no army is inside, and without the walls."
	return text


## One line for a move forecast into `p`: "The Stonegate Watch (2 levies) fights too." "" when none would.
static func forecast_line(state: GameState, p: Province, attacker: String, ghost: String = "") -> String:
	var army := levy_against(state, p.id if p != null else "", attacker, ghost)
	if army == null:
		return ""
	var n := army.units.size()
	if is_unknown(state, p):
		return "%s defends it: you can't see how many, probably %d." % [RulerRules._cap(levy_title(state, p)), n]
	if DenRules.count(state, p) > 0 and not in_play(state):
		if p.den_seen == DenRules.HIDDEN:
			return "%s defends it, unless they are out raiding this turn: you can't see how many, %d at most." % [RulerRules._cap(levy_title(state, p)), n]
		return "%s (%s Hearthkin) defends it, unless they are out raiding this turn." % [RulerRules._cap(levy_title(state, p)), DenRules.count_text(state, p)]
	if WaxRules.sleepers(state, p) > 0 and not in_play(state):
		return "Deep Wake: %d of the dead rise there to fight whoever comes, and sink back when it is over." % n  # 12-31
	return "%s (%d %s) defends it." % [RulerRules._cap(levy_title(state, p)), n, "levy" if n == 1 else "levies"]


## Design B: what winning buys, for the march forecast. "" in a game without it.
static func delay_line(state: GameState, p: Province) -> String:
	if not delays(state) or p == null or p.fort_level > 0:  # a fort's walls are its delay
		return ""
	return "Beat it and %s is contested: it is yours at the end of the turn after, if your army still stands there alone." % p.name


static func _reject(code: String, reason: String) -> Dictionary:
	return {"code": code, "reason": reason}
