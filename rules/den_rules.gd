class_name DenRules
## Dens (12-30; docs/design-notes/clan-dens-1230.md). Land the Clans have eaten down to nothing is where they live: it fills with their own people, who
## hold it and raid out of it. Part of the prosperity rule (ProsperityRules), at the end of the same string; a game saved without that part has no dens.
##
##   THE DEN     a province of theirs with nothing left to eat, never their capital. One Hearthkin moves in at the end of every quiet turn, `cap` at most, free. They
##               fight for the land as a levy does (DefenseRules.levy: a transient army, never in GameState.armies), and Province.den is how many there are.
##   THE RAID    a RaidOrder sends them all at a province next to the den. They leave with the marches, so whoever arrives at the den this turn finds it
##               empty. At the target they fight beside any army of theirs, against whoever is there. If they win and it isn't theirs, the land loses `meal` points
##               for the gold those are worth (once a turn, however many dens raid it); nothing changes hands. Walls keep them out: a province with a fort can't be raided.
##   THE WAY     whoever is left goes home the same turn. If another people's army stands in the den by then, they fight it for the den, as worn as the raid
##   HOME        left them, before the land changes hands. Win, and the den is still theirs.
##   THE PATHS   the Thorn Wild grows the dens (`wild_cap` fighters, `wild_defense` more defense at home), the Blood Pact the raids (`blood_attack` more attack out
##               there, `blood_meal` points eaten). The owner: "the green one would be more towards defense, and then the red ones would be offense".
##
##   ":CAP:MEAL:WILD_CAP:WILD_DEFENSE:BLOOD_ATTACK:BLOOD_MEAL"

const RULES := ":4:1:6:4:4:2"
const FIELDS := ["cap", "meal", "wild_cap", "wild_defense", "blood_attack", "blood_meal"]
const RAID_PREFIX := "raid-"  # a raiding band's army id while the turn resolves: "raid-<den province id>"
const CODEX := "dens"

static var _types := {}


static func on(state: GameState) -> bool:
	return ProsperityRules.on(state) and not _r(state).is_empty()


static func _r(state: GameState) -> Dictionary:
	return ProsperityRules.read(state.livelihoods).get("dens", {})


## The rule as {field: int}, or {} when `parts` is not one.
static func read(parts: Array) -> Dictionary:
	if parts.size() != FIELDS.size():
		return {}
	var out := {}
	for i in FIELDS.size():
		if not String(parts[i]).is_valid_int() or int(parts[i]) < 0:
			return {}
		out[FIELDS[i]] = int(parts[i])
	return out


static func _path(state: GameState, faction_id: String) -> String:
	return String(AscensionRules.province_rule(state, faction_id).get("id", ""))


static func wild(state: GameState, faction_id: String) -> bool:
	return _path(state, faction_id) == AscensionRules.WILD_SPREADS


static func blood(state: GameState, faction_id: String) -> bool:
	return _path(state, faction_id) == AscensionRules.DREAD_LANDS


## Whether `p` is a den: stripped land of a people that lives in it.
static func is_den(state: GameState, p: Province) -> bool:
	return p != null and on(state) and ProsperityRules.is_stripped(state, p)


## The fighters at home in `p`.
static func count(state: GameState, p: Province) -> int:
	return p.den if p != null and on(state) else 0


static func cap(state: GameState, faction_id: String) -> int:
	return int(_r(state).wild_cap if wild(state, faction_id) else _r(state).cap)


## The points of prosperity a raid of `faction_id`'s eats.
static func meal(state: GameState, faction_id: String) -> int:
	return int(_r(state).blood_meal if blood(state, faction_id) else _r(state).meal)


## The fighters at the end of this turn if nothing happens there.
static func next_count(state: GameState, p: Province) -> int:
	return mini(cap(state, p.owner), count(state, p) + 1) if is_den(state, p) and not _enemy_there(state, p) else count(state, p)


static func _enemy_there(state: GameState, p: Province) -> bool:
	return state.armies.any(func(a): return a.location == p.id and a.owner != p.owner)


## One Hearthkin of `faction_id`'s, at home or out raiding.
static func fighter(state: GameState, faction_id: String, raiding: bool) -> UnitType:
	var base := DefenseRules.unit_type(faction_id)
	var more_attack := int(_r(state).blood_attack) if raiding and blood(state, faction_id) else 0
	var more_defense := int(_r(state).wild_defense) if not raiding and wild(state, faction_id) else 0
	if more_attack == 0 and more_defense == 0:
		return base
	var key := "%s|%d|%d" % [faction_id, more_attack, more_defense]
	if not _types.has(key):
		var ut := UnitType.new()
		for field in ["id", "name", "hp", "attack", "defense", "morale", "cost", "trait_id", "trait_description"]:
			ut.set(field, base.get(field))
		ut.attack += more_attack
		ut.defense += more_defense
		_types[key] = ut
	return _types[key]


## The band that would leave `den` this turn, as an army standing at `at`; null when nobody is home. Never kept in the state: TurnResolver puts it there for
## the battles and takes it out again.
static func band(state: GameState, den: Province, at: String) -> Army:
	var n := count(state, den)
	if n <= 0:
		return null
	var army := Army.new()
	army.id = RAID_PREFIX + den.id
	army.owner = den.owner
	army.location = at
	var ut := fighter(state, den.owner, true)
	for i in n:
		army.units.append(Unit.new(ut, den.owner))
	return army


static func is_band(army_id: String) -> bool:
	return army_id.begins_with(RAID_PREFIX)


## What a raid of `faction_id`'s on `p` eats: {"points", "gold", "from", "to"}.
static func bite(state: GameState, faction_id: String, p: Province) -> Dictionary:
	var n := mini(meal(state, faction_id), ProsperityRules.left_to_eat(state, p))
	return {"points": n, "gold": n * ProsperityRules.point_gold(state), "from": p.prosperity, "to": p.prosperity - n}


## Why `faction_id` can't raid `to` from its den at `from`, as {"code", "reason"}, or {}. `sent` is {den id: true} for the dens already raiding this turn.
static func check_raid(state: GameState, faction_id: String, from: String, to: String, sent: Dictionary = {}) -> Dictionary:
	if not on(state):
		return _no("no_dens", "Nobody lives in dens in this game, so there is nobody to send raiding.")
	var den := state.find_province(from)
	var target := state.find_province(to)
	if den == null or target == null:
		return _no("unknown_province", "That is not a province on the map.")
	if den.owner != faction_id:
		return _no("not_yours", "%s isn't yours, so you have no den there." % den.name)
	if count(state, den) <= 0:
		return _no("empty_den", "Nobody lives at %s yet. %s" % [den.name, "One Hearthkin moves in each quiet turn." if is_den(state, den) else "Land becomes a den once your people have eaten it."])
	if sent.has(from):
		return _no("already_raiding", "The den at %s is already raiding this turn." % den.name)
	return check_target(state, den, target)


## The same for the target alone.
static func check_target(state: GameState, den: Province, target: Province) -> Dictionary:
	if not den.neighbors.has(target.id):
		return _no("not_next_door", "%s is not next to %s. A den raids the land beside it." % [target.name, den.name])
	if target.owner == den.owner:
		return _no("your_own", "%s is your own land. Your people don't raid each other." % target.name)
	if target.fort_level > 0:
		return _no("walls", "%s has walls, and a den's people can't get over them. Send an army." % target.name)
	if ProsperityRules.left_to_eat(state, target) == 0:
		return _no("nothing_to_eat", "%s has nothing left to eat (prosperity %d)." % [target.name, target.prosperity])
	return {}


## The provinces the den at `den` could raid, by id in map order.
static func targets(state: GameState, den: Province) -> Array:
	return state.provinces.filter(func(p): return check_target(state, den, p).is_empty()) if count(state, den) > 0 else []


# --- the turn --------------------------------------------------------------------------------------------

## The bands leave, after the marches: {den id: true} for the raids given, the bands put on the board at their targets, and the dens left empty.
## `raids` is [{"faction", "from", "to"}]. A den that changed hands since the orders were given can't be, so each one goes.
static func leave(state: GameState, raids: Array) -> Array:
	var out := []
	for r in raids:
		var den := state.find_province(r.from)
		var army := band(state, den, r.to)
		if army == null:
			continue
		out.append({"faction": r.faction, "from": r.from, "to": r.to, "army": army.id, "sent": army.units.size()})
		state.armies.append(army)
		den.den = 0
	return out


## The end of a turn: a den nobody disturbs takes in one more; land that is no den any longer has nobody.
static func grow_step(state: GameState) -> void:
	if not on(state):
		return
	for p in state.provinces:
		if not is_den(state, p):
			p.den = 0
		else:
			p.den = mini(cap(state, p.owner), next_count(state, p))


static func problems(state: GameState) -> Array:
	var out := []
	for p in state.provinces:
		if p.den == 0:
			continue
		if not on(state):
			out.append("Province '%s' has a den, but this game has no dens." % p.id)
		elif p.den < 0 or p.den > maxi(int(_r(state).cap), int(_r(state).wild_cap)):
			out.append("Province '%s' has a den of %d; it must be from 0 to %d." % [p.id, p.den, maxi(int(_r(state).cap), int(_r(state).wild_cap))])
		elif not is_den(state, p):
			out.append("Province '%s' has a den, but it is not stripped land of a people that lives in dens." % p.id)
	return out


# --- words ----------------------------------------------------------------------------------------------

## What `faction_id`'s transformation does for its dens, after the path's own province rule: " Your dens hold 6 (not 4), ...", or "" without dens.
static func path_text(state: GameState, faction_id: String, own: bool = true) -> String:
	if not on(state):
		return ""
	var r := _r(state)
	var their := "Your" if own else "Their"
	if wild(state, faction_id):
		return " %s dens hold %d Hearthkin (not %d), with %d more defense at home." % [their, r.wild_cap, r.cap, r.wild_defense]
	if blood(state, faction_id):
		return " %s dens raid with %d more attack and eat %s a raid (not %d)." % [their, r.blood_attack, ProsperityRules.points(int(r.blood_meal)), r.meal]
	return ""



static func people(n: int) -> String:
	return "%d Hearthkin" % n


static func title(p: Province) -> String:
	return "the den at %s" % p.name


## The card's line: "Den: 3 of 4 Hearthkin, 4 next turn".
static func card_text(state: GameState, p: Province) -> String:
	var now := count(state, p)
	var next := next_count(state, p)
	return "Den: %d of %s%s" % [now, people(cap(state, p.owner)), ", %d next turn" % next if next != now else ""]


static func card_tip(state: GameState, p: Province) -> String:
	var home := fighter(state, p.owner, false)
	var said := "Land the Clans have stripped is where they live. One Hearthkin moves in each turn no enemy army is there, up to %d, free. They fight for it (%d hit points, attack %d, defense %d), beside any army of the Clans or alone, and never join one." % [
		cap(state, p.owner), home.hp, home.attack, home.defense]
	var points := meal(state, p.owner)
	said += " They can raid a province next door that has no walls: win there and they eat %s for %d gold, then come home the same turn. While they are out the den is empty; if somebody has walked in, they fight for it on the way home." % [
		ProsperityRules.points(points), points * ProsperityRules.point_gold(state)]
	if wild(state, p.owner):
		said += " The Thorn Wild has grown over it: more live here, and they are harder to drive out."
	elif blood(state, p.owner):
		said += " The Blood Pact drives their raids: they strike harder (attack %d) and eat more." % fighter(state, p.owner, true).attack
	return said


## What a raid is sure and likely to do, before it is ordered. `armies` true when somebody can be seen there.
static func raid_text(state: GameState, den: Province, target: Province) -> String:
	var b := bite(state, den.owner, target)
	return "%s from %s strike %s and come home this turn. If they win they eat %s of prosperity (%d → %d) for %d gold; the land stays %s. The den is empty while they are out." % [
		people(count(state, den)), den.name, target.name, ProsperityRules.points(int(b.points)), b.from, b.to, b.gold,
		"with the %s" % _name(state, target.owner) if not target.owner.is_empty() else "nobody's"]


## The turn report's line of one raid. `r` is TurnResolver._raids_home's row.
static func report_text(state: GameState, r: Dictionary) -> String:
	var den := state.find_province(r.from)
	var target := state.find_province(r.to)
	var who := "%s of the %s from %s" % [people(int(r.sent)), _name(state, r.faction), den.name]
	if int(r.back) == 0 and int(r.left) == 0:
		return "Raid: %s struck %s and were beaten there. None came home; the den fills again, one a turn." % [who, target.name]
	var out := "Raid: %s struck %s" % [who, target.name]
	if bool(r.taken):
		out += " beside their own army, which took it"
	elif int(r.gold) > 0:
		out += " and ate %s of its prosperity (%d → %d) for %d gold" % [ProsperityRules.points(int(r.points)), r.ate_from, r.ate_to, r.gold]
	else:
		out += " and found nothing left to eat"
	if String(r.squatter).is_empty():
		return out + ". %d came home." % int(r.back)
	if int(r.back) > 0:
		return out + ". The %s had walked into the den, and they fought for it and won it back: %d are home." % [_name(state, r.squatter), r.back]
	return out + ". The %s had walked into the den, and the %d who came back fell fighting for it." % [_name(state, r.squatter), r.left]


static func _name(state: GameState, faction_id: String) -> String:
	var f := state.find_faction(faction_id)
	return f.faction_name if f != null else (IndependentData.FACTION_NAME if IndependentData.is_independent(faction_id) else faction_id)


static func rule_text(r: Dictionary, meal_gold: int) -> String:
	if r.is_empty():
		return ""
	return (" Land they have stripped becomes a den: one Hearthkin moves in each quiet turn, up to %d, free, and they hold it. A den can raid a province beside it that has no walls: if they win there they eat %s (%d gold) and are home the same turn. "
		% [r.cap, ProsperityRules.points(int(r.meal)), int(r.meal) * meal_gold]
		+ "The den is empty while they are out, and if somebody has walked in they fight for it on the way home. "
		+ "The Thorn Wild makes dens of %d with %d more defense; the Blood Pact gives raiders %d more attack and %s a raid." % [
			r.wild_cap, r.wild_defense, r.blood_attack, ProsperityRules.points(int(r.blood_meal))])


static func _no(code: String, reason: String) -> Dictionary:
	return {"code": code, "reason": reason}
