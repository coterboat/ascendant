class_name OfficerRules
## 12-22 (docs/cloud-run-1222-commanders.md): hired commanders, the rules. Pure: no scene, no RNG draw.
## A game with GameState.officers (create's flag "officers") changes five things; every other game is untouched:
##   kinds     each faction has three commander types, not one: Faction.commander_type as always, and Faction.officer_types
##             (OfficerData.KINDS), all recruitable where the old one is (TurnResolver.recruitable_type).
##   names     every commander is a person: Unit.given_name, taken from its faction's list when hired (next_name).
##   price     the first OfficerData.FREE living commanders cost their list price; each beyond makes the next
##             OfficerData.STEP gold dearer (price_part, a part of RulerRules.price_mods like a mandate's).
##   one hire  a faction hires at most OfficerData.HIRES_A_TURN commander a turn (TurnResolver.price_recruits).
##   march traits  Baggage Train and Lick Wounds heal their army at the end of the turn (tend), Trimmed Wick holds its army's
##             flame (flame_floor, read by WickRules.wick_step and its forecasts).
## One leads each army, as before: an army has at most one commander, and a ruler's army is the ruler alone.

const EVENT_TYPES := ["commander_tended", "commander_fell"]
const PHASE := "income"
const CODEX := "hired_commanders"
## Bench knobs (tools/autoplay/simulator.gd sets them from the environment; a game as played never does): the command rule on or
## off, Inspire's morale in a game with hired commanders, and prices to try for the old kinds over OfficerData.OLD_COSTS.
static var command_limit := true
static var inspire_morale := AutoBattleResolver.INSPIRE_MORALE
static var cost_trial := {}


static func in_play(state) -> bool:
	return state is GameState and state.officers


## Switches hired commanders on in a fresh game: each faction gains its kinds, and the commanders already on the map
## (the start armies') are named.
static func setup(state: GameState) -> void:
	state.officers = true
	for f in state.factions:
		if f.officer_types.is_empty():
			f.officer_types = make_types(f.id, state.casters)
			for kind in f.officer_types:
				if cost_trial.has(kind.id):
					kind.cost = int(cost_trial[kind.id])  # a bench's trial price
			if f.commander_type != null and (OfficerData.OLD_COSTS.has(f.commander_type.id) or cost_trial.has(f.commander_type.id)):
				f.commander_type.cost = int(cost_trial.get(f.commander_type.id, OfficerData.OLD_COSTS.get(f.commander_type.id, f.commander_type.cost)))  # the tuned price, in this game only
	for a in TurnResolver._sorted_armies(state):
		if a.commander != null and a.commander.given_name.is_empty():
			var f := state.find_faction(a.owner)
			if f != null and OfficerData.NAMES.has(f.id):
				a.commander.given_name = next_name(state, f, a.commander.type)


## The UnitTypes of OfficerData.KINDS for `faction_id`.
static func make_types(faction_id: String, with_caster: bool = false) -> Array:
	var out := []
	var rows: Array = OfficerData.kinds(faction_id).duplicate()
	if with_caster and OfficerData.CASTERS.has(faction_id):
		rows.append(OfficerData.CASTERS[faction_id])  # 12-23: the caster kind, in a game with casters
	for k in rows:
		var ut := UnitType.new()
		ut.id = k.id
		ut.name = k.name
		ut.hp = k.hp
		ut.attack = k.attack
		ut.defense = k.defense
		ut.morale = k.morale
		ut.cost = k.cost
		ut.trait_id = k.trait
		ut.trait_description = trait_text(String(k.trait)) + (OfficerData.VIGIL_TEXT if String(k.id) == OfficerData.KEEPS_VIGIL else "")
		ut.is_commander = true
		out.append(ut)
	return out


## Every commander type `faction` can hire, the one it always had first. [] for null.
static func kinds(faction: Faction) -> Array:
	var out := []
	if faction == null:
		return out
	if faction.commander_type != null:
		out.append(faction.commander_type)
	out.append_array(faction.officer_types)
	return out


## `faction`'s commander type called `type_id`, or null.
static func kind(faction: Faction, type_id: String) -> UnitType:
	for ut in kinds(faction):
		if ut.id == type_id:
			return ut
	return null


## What a trait does in words: a march trait's own text, otherwise the battle rules' (AutoBattleResolver.TRAIT_TEXT).
static func trait_text(trait_id: String) -> String:
	if OfficerData.is_march_trait(trait_id):
		return String(OfficerData.MARCH_TRAITS[trait_id].text)
	if trait_id == OfficerData.CASTER:
		return OfficerData.CASTER_TEXT
	return String(AutoBattleResolver.TRAIT_TEXT.get(trait_id, ""))


static func trait_short(trait_id: String) -> String:
	if OfficerData.is_march_trait(trait_id):
		return String(OfficerData.MARCH_TRAITS[trait_id].short)
	if trait_id == OfficerData.CASTER:
		return "casts like a mage, at mastery +%d" % OfficerData.CASTER_MASTERY
	return String(AutoBattleResolver.TRAIT_SHORT.get(trait_id, ""))


## The Codex line of commander type `type_id` ("" for one without).
static func line(type_id: String) -> String:
	if OfficerData.OLD_LINES.has(type_id):
		return String(OfficerData.OLD_LINES[type_id])
	for fid in OfficerData.KINDS:
		for k in OfficerData.KINDS[fid]:
			if String(k.id) == type_id:
				return String(k.line)
	for fid in OfficerData.CASTERS:
		if String(OfficerData.CASTERS[fid].id) == type_id:
			return String(OfficerData.CASTERS[fid].line)
	return ""


# --- names ------------------------------------------------------------------------------------------

## The name the next commander of `faction` takes, of type `ut`, and counts it (Faction.officers_named). The list starts at a
## place the game's seed picks and is walked in order; a faction that outlives its list starts over with "the Second".
static func next_name(state: GameState, faction: Faction, ut: UnitType) -> String:
	var book: Dictionary = OfficerData.NAMES.get(faction.id, {})
	var names: Array = book.get("names", [])
	if names.is_empty():
		return ""
	var n := faction.officers_named
	faction.officers_named += 1
	var start := absi(hash("%d|%s" % [state.seed_value, faction.id])) % names.size()
	var bare := String(names[(start + n) % names.size()])
	var address := String(Dictionary(book.get("address", {})).get(ut.id if ut != null else "", "%s"))
	var out := address % bare
	var lap := n / names.size()
	if lap > 0:
		out += " the %s" % ["Second", "Third", "Fourth", "Fifth"][mini(lap, 4) - 1]
	return out


## "Ser Aldric Vane, Knight Captain"; "a Knight Captain" without a name; "" for null.
static func full_name(unit: Unit) -> String:
	if unit == null or unit.type == null:
		return ""
	if unit.given_name.is_empty():
		return "%s %s" % ["an" if "AEIOU".contains(unit.type.name.left(1)) else "a", unit.type.name]
	return "%s, %s" % [unit.given_name, unit.type.name]


## "Ser Aldric Vane", or its type's name without one.
static func short_name(unit: Unit) -> String:
	if unit == null or unit.type == null:
		return ""
	return unit.given_name if not unit.given_name.is_empty() else unit.type.name


## "Led by Ser Aldric Vane, Knight Captain" / "No commander" / "Led by King Corvane I" for a ruler's army (`ruler_name`).
static func led_by(army: Army, ruler_name: String = "") -> String:
	if army == null:
		return ""
	if army.ruler != null:
		return "Led by %s" % (ruler_name if not ruler_name.is_empty() else army.ruler.type.name)
	if army.commander != null:
		return "Led by %s" % full_name(army.commander)
	return "No commander"


# --- the price ----------------------------------------------------------------------------------------

## How many commanders of `faction_id` are alive on the map.
static func living(state: GameState, faction_id: String) -> int:
	var n := 0
	for a in state.armies:
		if a.owner == faction_id and a.commander != null:
			n += 1
	return n


## What the next commander costs over its list price: OfficerData.STEP for every living one beyond OfficerData.FREE - 1.
static func surcharge(state: GameState, faction_id: String) -> int:
	if not in_play(state):
		return 0
	return maxi(0, living(state, faction_id) + 1 - OfficerData.FREE) * OfficerData.STEP


## The price part of `ut` for RulerRules.price_mods ([] when there is none): a commander's surcharge.
static func price_part(state: GameState, faction_id: String, ut: UnitType) -> Array:
	if ut == null or not ut.is_commander or not in_play(state):
		return []
	var extra := surcharge(state, faction_id)
	if extra <= 0:
		return []
	return [{"mandate": "", "key": "officers_in_pay", "name": "%d commanders in your pay" % living(state, faction_id), "value": extra}]


## The rule in one sentence, with this faction's numbers, for the recruit panel and the Codex.
static func price_rule(state: GameState, faction_id: String) -> String:
	var have := living(state, faction_id)
	return "Your first %d commanders cost their list price; every living commander beyond that makes the next one %d gold dearer. You have %d, so the next costs %s. You may hire %d a turn." % [
		OfficerData.FREE, OfficerData.STEP, have,
		"its list price" if surcharge(state, faction_id) == 0 else "%d gold more" % surcharge(state, faction_id), OfficerData.HIRES_A_TURN]


# --- the march traits ---------------------------------------------------------------------------------

static func march_trait(army: Army) -> String:
	if army == null or army.commander == null or army.commander.type == null:
		return ""
	var t := String(army.commander.type.trait_id)
	return t if OfficerData.is_march_trait(t) else ""


## Trimmed Wick: the flame `army` is held at or above (0 for none).
static func flame_floor(army: Army) -> int:
	return OfficerData.TRIM_FLOOR if march_trait(army) == OfficerData.TRIMMED_WICK else 0


## What `army`'s commander will heal each wounded unit at the end of a turn in which the army `fought` and `won` (0 for none).
static func heal_amount(army: Army, fought: bool, won: bool) -> int:
	match march_trait(army):
		OfficerData.BAGGAGE_TRAIN:
			return 0 if fought else OfficerData.BAGGAGE_HEAL
		OfficerData.LICK_WOUNDS:
			return OfficerData.LICK_HEAL if won else 0
	return 0


## The end of the turn, after the Wick step: Baggage Train and Lick Wounds heal their armies' wounded units (never the commander,
## summoned creatures or a ruler; not under a curse that stops healing). One commander_tended event an army that healed.
static func tend(state: GameState, events: Array) -> void:
	if not in_play(state):
		return
	var facts := WickRules.battle_facts(events)
	for a in TurnResolver._sorted_armies(state):
		var amount := heal_amount(a, facts.fought.has(a.id), facts.won.has(a.id))
		if amount <= 0 or not MagicRules.can_heal(state, a.owner, a.location):
			continue
		var units := 0
		var total := 0
		for u in a.units:
			if u.type.summoned:
				continue
			var gain := clampi(RulerRules.unit_max_hp(state, u) - u.current_hp, 0, amount)
			if gain > 0:
				u.current_hp += gain
				units += 1
				total += gain
		if total > 0:
			var e := {"type": "commander_tended", "phase": PHASE, "provinces": [a.location], "factions": [a.owner], "armies": [a.id],
				"cause": march_trait(a), "codex": AutoBattleResolver.codex_id_for_trait(march_trait(a)),
				"numbers": {"army": a.id, "trait": march_trait(a), "commander": short_name(a.commander), "units": units, "hp": total, "amount": amount}}
			e["text"] = event_sentence(state, e)
			events.append(e)


## The commanders on the map, for fallen(): {instance id: {"unit", "army", "owner", "location"}}.
static func roll(state: GameState) -> Dictionary:
	var out := {}
	if not in_play(state):
		return out
	for a in state.armies:
		if a.commander != null:
			out[a.commander.get_instance_id()] = {"unit": a.commander, "army": a.id, "owner": a.owner, "location": a.location}
	return out


## After the battles: one commander_fell event for every named commander of `before` (roll) that leads no army any more.
static func fallen(state: GameState, before: Dictionary, events: Array) -> void:
	if before.is_empty():
		return
	var now := roll(state)
	var gone := []
	for key in before:
		if not now.has(key) and not String(before[key].unit.given_name).is_empty():
			gone.append(before[key])
	gone.sort_custom(func(x, y): return String(x.army) < String(y.army))
	for g in gone:
		var e := {"type": "commander_fell", "phase": "battles", "provinces": [g.location], "factions": [g.owner], "armies": [g.army],
			"cause": "battle", "codex": "battle_commanders",
			"numbers": {"army": g.army, "commander": String(g.unit.given_name), "kind": String(g.unit.type.id), "kind_name": String(g.unit.type.name)}}
		e["text"] = event_sentence(state, e)
		events.append(e)


static func event_sentence(state: GameState, e: Dictionary) -> String:
	var n: Dictionary = e.get("numbers", {})
	var fid := String(Array(e.get("factions", [""])).front())
	var where := TurnResolver._province_name(state, String(Array(e.get("provinces", [""])).front()))
	match String(e.get("type", "")):
		"commander_tended":
			var army := TurnReportText.army_name(state, String(n.get("army", "")), fid)
			return "%s's %s: %d wounded %s of %s healed %d hit points at %s." % [String(n.get("commander", "")), String(n.get("trait", "")),
				int(n.get("units", 0)), "unit" if int(n.get("units", 0)) == 1 else "units", army, int(n.get("hp", 0)), where]
		"commander_fell":
			var f := state.find_faction(fid)
			return "%s, %s of %s, fell in battle at %s." % [String(n.get("commander", "")), String(n.get("kind_name", "")),
				f.faction_name if f != null else "its realm", where]
	return String(e.get("text", ""))


# --- caster commanders (12-23) ------------------------------------------------------------------------------

## Whether `ut` is a caster commander (OfficerData.CASTERS).
static func is_caster(ut: UnitType) -> bool:
	return ut != null and ut.is_commander and ut.trait_id == OfficerData.CASTER


## The morale a standing commander of type `ut` gives its side: a caster's CASTER_MORALE, any other's the battle rules' 2.
static func leader_morale(ut: UnitType) -> int:
	return OfficerData.CASTER_MORALE if is_caster(ut) else AutoBattleResolver.COMMANDER_MORALE


## Whether `army`'s commander keeps the Vigil in the field (the Vigil-Keeper): its flame does not fall on a quiet turn.
static func keeps_vigil(army: Army) -> bool:
	return army != null and army.commander != null and army.commander.type != null and army.commander.type.id == OfficerData.KEEPS_VIGIL


## "Casts Sunlance · Mastery 1" for an army a caster commander leads ("Casts nothing yet · Mastery 1" before a battle spell is
## researched); "" for any other army.
static func casts_text(state: GameState, army: Army) -> String:
	if army == null or army.commander == null or not is_caster(army.commander.type):
		return ""
	var best := 0
	for school in MagicRules.schools(army.owner):
		best = maxi(best, int(MagicRules.mastery_bonus(state, army.owner, String(school), MagicRules.COMMANDER).value))
	var spells: Array = MagicRules.battle_spells(state, army.owner, MagicRules.COMMANDER)
	var first := "nothing yet" if spells.is_empty() else String(MagicRules.spell_data(String(spells[0])).get("name", spells[0]))
	return "Casts %s · Mastery %d" % [first, best]


# --- a ruler at the head of an army (12-22, Alex: "They should be able to do both") --------------------------

## The army `faction_id`'s ruler leads, or null when it rides alone: the first army of its own (by id) standing in the ruler's
## province that has units and no commander. Nothing is stored: who leads is read from the board, so a ruler leads by standing
## with an unled army and rides alone by marching off without it. One leads each army: an army the ruler leads takes no
## commander (commander_refusal), and an army with a commander is led by that commander, with the ruler beside it.
static func ruler_led(state: GameState, faction_id: String) -> Army:
	if not in_play(state):
		return null
	var ruler := RulerRules.ruler_army(state, faction_id)
	if ruler == null:
		return null
	# The first by its number, as the rule says and the Armies list shows. Sorted by id the 10th came before the 3rd: three new knights marched in,
	# and the ruler left the nine he had led to lead them, in front of the enemy (players, round 5, Crown t11).
	var first: Army = null
	for a in TurnResolver._sorted_armies(state):
		if a.owner == faction_id and a.location == ruler.location and a.ruler == null and a.commander == null and not a.units.is_empty() \
				and (first == null or TurnReportText.army_number(a.id) < TurnReportText.army_number(first.id)):
			first = a
	return first


## The ruler's army that leads `army`, or null.
static func leading_ruler(state: GameState, army: Army) -> Army:
	if army == null or army.ruler != null or not in_play(state):
		return null
	var led := ruler_led(state, army.owner)
	return RulerRules.ruler_army(state, army.owner) if led != null and led.id == army.id else null


## Why `army` takes no commander ("" when it may): its ruler leads it.
static func commander_refusal(state: GameState, army: Army) -> String:
	if not ruler_keeps_out(state, army):
		return ""
	var who := RulerRules.current_name(state, army.owner)
	return "%s leads %s, and one leads each army. March %s off on its own first, or give the commander to another army." % [
		RulerRules._cap(who), TurnReportText.army_name(state, army.id, army.owner), who]


## The rule in a sentence, for hovers and the Codex.
static func ruler_rule(state = null) -> String:
	if led_march_on(state):
		return "Your ruler leads troops: one march order takes the ruler and the army they lead. When several armies stand with your ruler, choose which on the ruler's card, or march alone. A ruler commands %d units. Give that army a commander, who then leads it, and your ruler is free to lead another." % OfficerData.COMMAND_RULER
	return "Your ruler leads the first army without a commander that it stands with: march that army and the ruler rides with it, march the ruler alone and they part. A ruler commands %d units. An army the ruler leads takes no commander; an army with a commander is led by the commander, with the ruler fighting beside it as always." % OfficerData.COMMAND_RULER


# --- units march only when led (12-30, the owner: "units can't move without a commander") ----------------------

const MARCH_CODEX := "led_march"


## Whether this game plays the led march: GameState.led_march, which only a game with hired commanders can have.
static func led_march_on(state) -> bool:
	return in_play(state) and state.led_march


## Whether `army` is one the rule is about: it has regular units, no commander, and is not a ruler's own army. A ruler alone, a commander
## (with or without units) and summoned creatures on their own march as they always did.
static func needs_leader(state: GameState, army: Army) -> bool:
	return led_march_on(state) and army != null and army.ruler == null and army.commander == null \
		and army.owner != IndependentData.FACTION_ID and army.units.any(func(u): return not u.type.summoned)


## Why `army` can't march to `to` for want of a leader, or {}: {"code", "reason"}. An army that needs a leader marches only with the ruler
## of its faction, who stands with it, leads one such army a turn and goes to the same place. `marches` are the faction's MoveOrders it is
## judged beside (its own is skipped). `strict`: the ruler must already have his march there among them (the order book and the
## resolver); otherwise a ruler with no march yet will do, because the march that is offered takes him along (OrdersController.queue_move).
static func march_refusal(state: GameState, army: Army, to: String, marches: Array = [], strict: bool = false) -> Dictionary:
	if not needs_leader(state, army):
		return {}
	var who := RulerRules._cap(TurnReportText.army_name(state, army.id, army.owner))
	var ruler := RulerRules.ruler_army(state, army.owner)
	if ruler == null or ruler.location != army.location:
		return {"code": "no_leader", "reason": "Nobody leads %s, so they can't march. %s Until then they hold, and fight where they stand." % [
			TurnReportText.army_name(state, army.id, army.owner), leader_help(state, army)]}
	var king := RulerRules._cap(RulerRules.current_name(state, army.owner))
	var ride: MoveOrder = null
	for o in marches:
		if o is MoveOrder and o.army_id == ruler.id:
			ride = o
	if ride == null:
		return {} if not strict else {"code": "ruler_stays", "reason": "%s has no commander, and %s has no march there to lead them. March them together, or give them a commander." % [
			who, RulerRules.current_name(state, army.owner)]}
	if ride.to != to:
		return {"code": "ruler_elsewhere", "reason": "%s marches to %s this turn and nobody else leads %s, so they can only go there too. %s" % [
			king, TurnResolver._province_name(state, ride.to), TurnReportText.army_name(state, army.id, army.owner), leader_help(state, army)]}
	for o in marches:
		if o is MoveOrder and o.army_id != army.id and o.to == to:
			var other := state.find_army(o.army_id)
			if other != null and other.owner == army.owner and other.location == army.location and needs_leader(state, other):
				return {"code": "ruler_leads_another", "reason": "%s leads %s this turn, and one leads each army. Merge %s into it, or give it a commander of its own." % [
					king, TurnReportText.army_name(state, other.id, other.owner), TurnReportText.army_name(state, army.id, army.owner)]}
	return {}


## What to do for an army nobody leads, in one sentence.
static func leader_help(state: GameState, army: Army) -> String:
	for a in TurnResolver._sorted_armies(state):
		if a.owner == army.owner and a.location == army.location and a.commander != null:
			return "%s stands here too: give them that commander, or merge the armies." % RulerRules._cap(short_name(a.commander))
	if hires_at(state, army.owner, army.location):
		return "Hire a commander here, or bring one to them."
	var f := state.find_faction(army.owner)
	var home := state.find_province(f.capital) if f != null else null
	return "Bring a commander to them%s." % (", one you have or one hired at %s" % home.name if home != null and home.owner == army.owner else ", or your ruler")


## Whether `faction_id` can hire a commander at `pid` by the place alone (its capital, or a fort that recruits; not its gold).
static func hires_at(state: GameState, faction_id: String, pid: String) -> bool:
	var f := state.find_faction(faction_id)
	var p := state.find_province(pid)
	if f == null or p == null or p.owner != faction_id or kinds(f).is_empty():
		return false
	if state.sieges:
		return SiegeRules.check_recruit_at(state, faction_id, pid, kinds(f)[0], 0).is_empty()
	return pid == f.capital


## Whether `army` could march this turn as far as you can see: it needs no leader, or somebody of its own stands with it who could lead it
## (its ruler, or a commander: musters come before marches). A stand-in under fog that doesn't show who leads it counts as led.
static func may_march(state: GameState, army: Army) -> bool:
	if not needs_leader(state, army):
		return true
	if not army.seen.is_empty() and String(army.seen.get("level", "")) != FogRules.CLEAR:
		return true
	return state.armies.any(func(a): return a.owner == army.owner and a.location == army.location and (a.ruler != null or a.commander != null))


## The rule in words, for hovers and the Codex.
static func march_rule() -> String:
	return "Units march only when somebody leads them: a commander, or your ruler, who then marches with them. An army with no leader holds, and fights where it stands."


## Whether an army its ruler leads takes no commander: not under the led march, where a commander given to it leads it from then on and
## the ruler is free to lead another.
static func ruler_keeps_out(state: GameState, army: Army) -> bool:
	return not led_march_on(state) and leading_ruler(state, army) != null


# --- command -----------------------------------------------------------------------------------------

## How many units a leader commands: a commander by its kind, a ruler COMMAND_RULER.
static func command_of(unit: Unit, is_ruler: bool = false) -> int:
	if is_ruler:
		return OfficerData.COMMAND_RULER
	if unit == null or unit.type == null:
		return 0
	return int(OfficerData.COMMAND.get(unit.type.id, OfficerData.COMMAND_OTHER))


## The morale `units` units lose under leaders who command `command` between them (0 or negative): 1 for every COMMAND_STEP
## units beyond it, at most COMMAND_MAX.
static func overstretch_of(units: int, command: int) -> int:
	return -mini(OfficerData.COMMAND_MAX, maxi(0, units - command) / OfficerData.COMMAND_STEP)


## A battle side's overstretch now, from its fighter records (AutoBattleResolver._fighter): its standing units against what its
## standing leaders command (COMMAND_NONE with none).
static func overstretch(fighters: Array) -> int:
	var c := side_command(fighters)
	return overstretch_of(int(c.units), int(c.command))


## {"units", "command", "leaders"} of a battle side's fighter records, counting only who stands.
static func side_command(fighters: Array) -> Dictionary:
	var units := 0
	var command := 0
	var leaders := 0
	for f in fighters:
		if not f.alive:
			continue
		if f.cmd or f.get("ruler", false):
			command += command_of(f.unit, f.get("ruler", false))
			leaders += 1
		elif not f.type.summoned:
			units += 1
	return {"units": units, "command": command if leaders > 0 else OfficerData.COMMAND_NONE, "leaders": leaders}


## The same for armies standing together (a province's, or one army): {"units", "command", "leaders", "morale"}. For cards and
## forecasts; `state` only says whether the rule is on ({} when it is not).
static func armies_command(state: GameState, armies: Array) -> Dictionary:
	if not in_play(state):
		return {}
	var units := 0
	var command := 0
	var leaders := 0
	for a in armies:
		for u in a.units:
			if not u.type.summoned:
				units += 1
		for lead in [[a.commander, false], [a.ruler, true]]:
			if lead[0] != null:
				command += command_of(lead[0], lead[1])
				leaders += 1
	if leaders == 0:
		command = OfficerData.COMMAND_NONE
	return {"units": units, "command": command, "leaders": leaders, "morale": overstretch_of(units, command)}


## "Leads 4/6 units" for an army on its own; with more units than command, "Leads 7/6 units: 1 over, no penalty yet" or
## "Leads 14/6 units: 8 over, -4 morale in battle". "" when the rule is off.
static func leads_text(state: GameState, army: Army, ruler_army: Army = null) -> String:
	var c := armies_command(state, [army, ruler_army] if ruler_army != null else [army])
	if c.is_empty():
		return ""
	var head := "%s %d/%d units" % ["Leads" if int(c.leaders) > 0 else "Unled, commands", int(c.units), int(c.command)]  # "units": the card's Fighters count has the leader in it, this has not
	var over := int(c.units) - int(c.command)
	if over <= 0:
		return head
	return "%s: %d over, %s" % [head, over, "%d morale in battle" % int(c.morale) if int(c.morale) < 0 else "no penalty yet"]


## The rule in a sentence, for hovers and the Codex.
static func command_rule() -> String:
	return "Every leader commands so many units (a cheap commander %d, the usual kind %d, the dear kind %d, a ruler %d), and leaders fighting on one side add theirs together; a side with no leader commands %d. Every %d units beyond that cost the side 1 morale, at most %d. Two led armies are steadier than one great stack under one leader." % [
		OfficerData.COMMAND_CHEAP, OfficerData.COMMAND_USUAL, OfficerData.COMMAND_DEAR, OfficerData.COMMAND_RULER,
		OfficerData.COMMAND_NONE, OfficerData.COMMAND_STEP, OfficerData.COMMAND_MAX]


# --- checks -------------------------------------------------------------------------------------------

## The officers half of validate(): only a game with the switch may hold the extra kinds.
static func validate(state: GameState, errors = null) -> bool:
	var ok := true
	if state.casters and not (state.officers and state.magic):
		if errors is Array:
			errors.append("This game has caster commanders, which need hired commanders and magic.")
		ok = false
	if state.led_march and not state.officers:
		if errors is Array:
			errors.append("In this game units march only when led, which needs hired commanders.")
		ok = false
	if not state.officers:
		for f in state.factions:
			if not f.officer_types.is_empty():
				if errors is Array:
					errors.append("%s has hired-commander kinds, but this game doesn't play with hired commanders." % f.faction_name)
				ok = false
	return ok
