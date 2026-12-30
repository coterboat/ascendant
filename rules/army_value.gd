class_name ArmyValue
## 12-30 (Alex: "we should probably be calculating army value. That would help our balancing efforts and just anything else we need to
## calculate or tune"): what an army is worth, as one number, for everybody who asks. The card, the lists, the map's threat view, the
## danger check and the battle music all read it here.
##
## It is measured, not guessed. tools/balance/army_worth.gd fights thousands of random battles with the real rules and army_worth.py
## finds the worth of each kind of fighter that best says who wins (docs/design-notes/army-value-1230.md has the table). The rules of it:
##   - A fighter is worth what its kind is (WORTH: a Spearman is 10), more or less as research and mandates change its numbers.
##   - A wounded fighter keeps most of its worth (WOUNDS): at half its hit points it is still worth about three quarters, for it strikes
##     as hard as ever and still has to be reached.
##   - A leader doesn't add to an army, it multiplies it (LEADS): a Knight Captain makes ten Spearmen fight like sixteen.
##     The best leader there counts; a second one doesn't. A ruler with it fights too, and multiplies it again.
## It leaves out what depends on the day: terrain, walls, spells and who the enemy is. The forecast fights those out for real.
## Never read by a battle: it only describes one.

const WORTH := {
	"spearmen": 10.0, "crossbowmen": 13.3, "knights": 27.9,
	"fangthrowers": 11.7, "tuskers": 15.6, "war_bear": 30.6,
	"wickwardens": 10.9, "gleaners": 12.0, "wax_hounds": 8.8, "tallow_stag": 14.3, "guttering_bear": 19.9, "hundred_wick": 34.0,
	# rulers, for the blows they strike themselves; what they do for the army is in LEADS
	"aurel_king": 24.0, "ever_regent": 21.0, "thornmane_avatar": 25.0, "fang_chieftain": 25.0, "half_death": 7.0, "mother_tallow": 1.0,
}
const LEADS := {
	"banneret": 1.29, "knight_captain": 1.63, "lord_marshal": 1.43,
	"fang_sworn": 1.59, "warchief": 1.77, "packmother": 1.71,
	"pallbearer": 1.51, "lamplighter": 1.67, "wick_trimmer": 1.56,
	"aurel_king": 1.54, "ever_regent": 1.11, "thornmane_avatar": 1.58, "fang_chieftain": 1.18, "half_death": 1.26, "mother_tallow": 1.45,
}
## A leader of a kind nobody measured (the Free Holds' Hold Captain, or a new one).
const LEADS_OTHER := 1.4
## The power of its share of hit points a wounded fighter keeps.
const WOUNDS := 0.4
## Kinds nobody measured are worth what their own numbers say (`by_stats`), and most measured kinds are worth about that.
const TYPICAL_ATTACK := 9
const TYPICAL_DEFENSE := 6
const SPEARMAN := [9, 7, 8]  # attack, defense, hit points: 10 on this scale


## How much harm one blow does on average, by the battle's own hit chance and damage.
static func _blow(attack: int, defense: int) -> float:
	return AutoBattleResolver.hit_chance(attack, defense) / 100.0 * AutoBattleResolver.damage(attack, defense)


## What a fighter's numbers alone say it is worth, a Spearman being 10: how many typical blows it outlasts, times what its own do to a
## typical foe, evened out.
static func by_stats(attack: int, defense: int, hp: int) -> float:
	return 10.0 * _raw(attack, defense, hp) / _raw(SPEARMAN[0], SPEARMAN[1], SPEARMAN[2])


static func _raw(attack: int, defense: int, hp: int) -> float:
	return sqrt(maxf(hp, 0.0) / _blow(TYPICAL_ATTACK, defense) * _blow(attack, TYPICAL_DEFENSE))


## A whole fighter of kind `ut`. With the board, its owner's research and mandates are in it (RulerRules.unit_stats).
static func of_kind(ut: UnitType, state: GameState = null, owner := "") -> float:
	var plain := by_stats(ut.attack, ut.defense, ut.hp)
	var worth := float(WORTH.get(ut.id, plain))
	if state == null or owner.is_empty() or ut.is_ruler or ut.is_commander or plain <= 0.0:
		return worth
	var now := RulerRules.unit_stats(state, owner, ut.id)
	if not bool(now.get("ok", false)):
		return worth
	return worth * by_stats(int(now.attack), int(now.defense), int(now.hp)) / plain


## This fighter as it stands, wounds and all.
static func of_unit(u: Unit, state: GameState = null) -> float:
	return of_kind(u.type, state, u.owner) * pow(share(u, state), WOUNDS)


## The share of its hit points a fighter has, 0 to 1.
static func share(u: Unit, state: GameState = null) -> float:
	var whole: int = MagicRules._max_hp(state, u) if state != null else u.type.hp
	return clampf(float(u.current_hp) / maxf(whole, 1), 0.0, 1.0)


## What a leader of this kind multiplies its army by.
static func leads(ut: UnitType) -> float:
	return float(LEADS.get(ut.id, LEADS_OTHER))


## The army's value. A commander with nobody to lead is worth what its own numbers say.
static func of_army(army: Army, state: GameState = null) -> int:
	return PortableMath.round_i(_exact([army], state)) if army != null else 0


## What the army would be worth with nobody wounded.
static func of_whole(army: Army, state: GameState = null) -> int:
	var well := Army.new()
	well.owner = army.owner
	for u in army.units:
		well.units.append(_healed(u, state))
	well.commander = _healed(army.commander, state)
	well.ruler = _healed(army.ruler, state)
	return of_army(well, state)


static func _healed(u: Unit, state: GameState) -> Unit:
	if u == null:
		return null
	var out := Unit.new(u.type, u.owner)
	out.current_hp = MagicRules._max_hp(state, u) if state != null else u.type.hp
	return out


## Several armies fighting as one side: their best leader leads them all.
static func of_side(armies: Array, state: GameState = null) -> int:
	return PortableMath.round_i(_exact(armies, state))


## What of_army adds up, for a tooltip: [{"name", "value", "note"}], a line a kind, then the leaders. The values sum to of_army.
static func parts(army: Army, state: GameState = null) -> Array:
	var out := []
	var kinds := {}
	for u in army.units + ([army.ruler] if army.ruler != null else []):
		if not kinds.has(u.type.id):
			kinds[u.type.id] = {"name": u.type.name, "n": 0, "value": 0.0, "each": of_kind(u.type, state, u.owner), "hurt": 0}
		var k: Dictionary = kinds[u.type.id]
		k.n += 1
		k.value += of_unit(u, state)
		k.hurt += int(share(u, state) < 1.0)
	var total := of_army(army, state)
	var said := 0
	for id in kinds:
		var k: Dictionary = kinds[id]
		var note := "%d at %d each" % [k.n, PortableMath.round_i(k.each)] if k.n > 1 else "%d when whole" % PortableMath.round_i(k.each)
		if k.hurt > 0:
			note += ", less for %d wounded" % k.hurt
		out.append({"name": k.name, "value": PortableMath.round_i(k.value), "note": note})
		said += PortableMath.round_i(k.value)
	if kinds.is_empty() and army.commander != null:
		return [{"name": army.commander.type.name, "value": total, "note": "alone, with nobody to lead"}]
	var leaders := []
	for l in [army.commander, army.ruler]:
		if l != null:
			leaders.append("%s: times %.2f" % [l.type.name, leads(l.type)])
	if not leaders.is_empty():
		out.append({"name": "Led", "value": total - said, "note": ", ".join(leaders)})
	elif total != said and not out.is_empty():
		out[-1].value += total - said  # the rounding, so the lines add up
	return out


static func _exact(armies: Array, state: GameState) -> float:
	var total := 0.0
	var by := {false: 1.0, true: 1.0}  # the best commander's part and the best ruler's: a ruler's morale adds to a commander's
	var alone := 0.0
	for a: Army in armies:
		for u in a.units:
			total += of_unit(u, state)
		if a.commander != null:
			by[false] = maxf(by[false], leads(a.commander.type))
			alone = maxf(alone, of_unit(a.commander, state))
		if a.ruler != null:
			by[true] = maxf(by[true], leads(a.ruler.type))
			total += of_unit(a.ruler, state)
	return total * by[false] * by[true] if total > 0.0 else alone


## How big a battle was, from its log (AutoBattleResolver's), for whatever should grow with it: the battle music's layers. The lesser
## side's value, for a host that runs down a lone scout is not a great battle, and half again when rulers meet or a capital is at stake.
static func battle_size(log: Dictionary, state: GameState = null) -> float:
	var values := []
	var ruled := 0
	var fighters: Array = log.get("fighters", [])
	for side in log.get("sides", []):
		var total := 0.0
		var by := {"commander": 1.0, "ruler": 1.0}
		for id in side.get("fighters", []):
			var f: Dictionary = fighters[int(id)]
			var kind := String(f.type)
			if by.has(f.role):
				by[f.role] = maxf(by[f.role], float(LEADS.get(kind, LEADS_OTHER)))
			if f.role != "commander":
				total += float(WORTH.get(kind, by_stats(int(f.attack), int(f.defense), int(f.max_hp)))) \
					* pow(clampf(float(f.hp) / maxf(int(f.max_hp), 1), 0.0, 1.0), WOUNDS)
		ruled += int(side.get("fighters", []).any(func(id): return fighters[int(id)].role == "ruler"))
		values.append(total * by.commander * by.ruler)
	if values.size() < 2:
		return 0.0
	values.sort()
	var capital := false
	if state != null:
		for pid in log.get("provinces", []):
			var p := state.find_province(String(pid))
			capital = capital or (p != null and p.is_capital)
	return float(values[-2]) * (1.5 if ruled > 1 or capital else 1.0)
