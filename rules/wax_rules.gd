class_name WaxRules
extends RefCounted
## The wax economy (12-31; docs/design-notes/candlewake-economy-1230.md): the Candlewake pay for everything in wax, and only wax. Played in a game
## whose harvest design (DeadData) names a WaxData row; in every other game nothing here runs and nothing here is saved.
##
##   THE MONEY    Faction.gold is their wax. Land pays them only a share (income_parts), their capital in full, and the Wake costs nothing to live in.
##                The rest is what they bring home: an army told to carry (Army.hauling) loads the dead it stands among instead of raising them
##                (load_up, a few a fighter), and where it ends a turn at their capital or a pillar they are melted down (wake_step). An army that
##                falls drops its load where it fell, and those dead lie there for anyone.
##   THE ARMY     The horde rises free and is worth little. The elites cost wax, and while one of a kind stands, the whole horde beside it is
##                lifted (AutoBattleResolver: lift_of). When the last of them falls the horde loses heart ("unlit").
##   THE CANDLE   What they leave unspent at a turn's end is the Great Candle; its stage (GameState.candle) is public, the wax is not. Nothing it gives
##                is wax, so it doesn't feed itself. It goes out, and the wax with it, when their capital falls.
##   THE PILLARS  Wax, and a caster who stays put (Province.pillar: {"by", "left"}), and everyone is told. Broken by whoever takes the land.
##   THE ANSWERS  A rival with land next to the Wake pays to push it back (snuff); takes pillars and capitals; kills what carries the dead.
##
## Events (phase "wake" unless said), codex "wax":
##   wax_loaded     {"army", "province", "count", "load"}      theirs alone
##   wax_melted     {"province", "count", "wax"}               theirs alone
##   pillar_began   {"province", "faction", "turns"} (rituals) public
##   pillar_stands  {"province", "faction", "deeper"}          public
##   pillar_broken  {"province", "faction", "by", "loot", "standing", "why"}  public
##   wake_snuffed   {"province", "faction", "by", "back", "melted"} (rituals)  public
##   candle_stage   {"faction", "stage", "from"}               public
##   candle_out     {"faction", "by"}                          public

const CODEX := "wax"
const EVENT_TYPES := ["wax_loaded", "wax_melted", "pillar_began", "pillar_stands", "pillar_broken", "wake_snuffed", "candle_stage", "candle_out"]
const PILLAR_KEYS := ["by", "left"]
const INCOME_KEY := "wax_land"
const PINNED := "pillar"  # what MagicRules.pinned_armies says such an army is casting
const LIFT_PREFIX := "lift_"  # a battle part's key: "lift_hundred_wick"
const UNLIT := "unlit"
const ONLY_WAX := "The Candlewake pay for everything in wax, and only wax."
const STAGE_NAMES := ["unlit", "burning low", "burning bright", "burning like a sun"]


# --- the game -------------------------------------------------------------------------------------------

## The WaxData row `state` plays, or {}.
static func rule(state: GameState) -> Dictionary:
	return WaxData.row(String(DeadRules.rule(state).get("wax", ""))) if state != null and not state.harvest.is_empty() else {}


static func on(state: GameState) -> bool:
	return not rule(state).is_empty()


## The faction that lives by wax in `state`, or "".
static func waxen(state: GameState) -> String:
	return DeadRules.raiser(state) if on(state) else ""


static func is_waxen(state: GameState, faction_id: String) -> bool:
	return not faction_id.is_empty() and waxen(state) == faction_id


## What `faction_id` pays with, as a word: "wax" or "gold".
static func money(state: GameState, faction_id: String) -> String:
	return "wax" if is_waxen(state, faction_id) else "gold"


## Gives a new game's Candlewake this rule's roster (GameState._finish): the horde worse, the elites better and dearer. Written on the game's own
## unit types, which are saved with it.
static func setup(state: GameState) -> void:
	var f := state.find_faction(waxen(state)) if on(state) else null
	if f == null:
		return
	var units: Dictionary = rule(state).units
	for ut in f.unit_types:
		for stat in units.get(ut.id, {}):
			ut.set(stat, int(units[ut.id][stat]))
	for a in state.armies:
		if a.owner == f.id:
			for u in a.units:
				if units.has(u.type.id):
					u.current_hp = RulerRules.unit_max_hp(state, u)


# --- the land's share -----------------------------------------------------------------------------------

## What a province keeps back from the Candlewake, given what it would pay (`total`): RulerRules.province_income_parts. [] for everyone else, for
## their capital, and for land that pays nothing.
static func income_parts(state: GameState, p: Province, total: int) -> Array:
	if p == null or total <= 0 or not is_waxen(state, p.owner) or _is_home(state, p):
		return []
	var kept := total - ceili(total * int(rule(state).land) / 100.0)
	return [] if kept <= 0 else [{"key": INCOME_KEY, "name": "The dead have no use for coin", "value": -kept,
		"note": "wax: land outside the capital pays the Candlewake %d%%; the rest comes from the dead they bring home" % int(rule(state).land)}]


static func income_rule() -> String:
	return "The Candlewake live by wax: land outside their capital pays them only a share. The rest is what they carry home from battlefields."


static func _is_home(state: GameState, p: Province) -> bool:
	var f := state.find_faction(p.owner)
	return f != null and f.capital == p.id


# --- the dead carried home -----------------------------------------------------------------------------

## The most dead `army` carries.
static func load_cap(state: GameState, army: Army) -> int:
	return 0 if army == null or not is_waxen(state, army.owner) else DeadRules.fighters_in([army]) * int(rule(state).load)


## Whether the dead brought to `province_id` are melted down there by `faction_id`: its own capital, or a pillar of its own that stands.
static func melts_at(state: GameState, faction_id: String, province_id: String) -> bool:
	var p := state.find_province(province_id)
	return p != null and is_waxen(state, faction_id) and p.owner == faction_id and (_is_home(state, p) or standing(p))


## The armies of `armies` told to carry.
static func haulers(state: GameState, armies: Array) -> Array:
	return armies.filter(func(a): return a.hauling) if on(state) else []


## The dead `armies` (haulers, in id order) take up from a pile of `count` at `province_id`; how many were taken.
static func load_up(state: GameState, province_id: String, count: int, armies: Array, events: Array) -> int:
	var taken := 0
	for a in armies:
		var n := clampi(load_cap(state, a) - a.bodies, 0, count - taken)
		if n <= 0:
			continue
		a.bodies += n
		taken += n
		events.append(_event("wax_loaded", MarkRules.PHASE, [province_id], [a.owner], [a.id], {"army": a.id, "province": province_id, "count": n, "load": a.bodies},
			"%s took up %d of the dead at %s and carries %d: %d wax once they are home." % [RulerRules._cap(TurnReportText.army_name(state, a.id, a.owner)), n,
				_name(state, province_id), a.bodies, a.bodies * int(rule(state).body)]))
	return taken


## The loads of the armies a battle destroyed, which lie where it was fought with everyone else (DeadRules.after_battle).
static func dropped(state: GameState, sides: Dictionary, destroyed: Array) -> int:
	var n := 0
	if on(state):
		for fid in sides:
			for a in sides[fid]:
				if destroyed.has(a.id):
					n += a.bodies
	return n


# --- pillars -------------------------------------------------------------------------------------------

## Whether a finished pillar stands in `p`, for whoever raised it and still holds the land.
static func standing(p: Province) -> bool:
	return p != null and not p.pillar.is_empty() and int(p.pillar.left) <= 0 and String(p.pillar.by) == p.owner


static func rising(p: Province) -> bool:
	return p != null and not p.pillar.is_empty() and int(p.pillar.left) > 0


static func beside_pillar(state: GameState, faction_id: String, province_id: String) -> bool:
	var p := state.find_province(province_id)
	return p != null and p.neighbors.any(func(n):
		var q := state.find_province(String(n))
		return standing(q) and q.owner == faction_id)


## Whether `army` holds someone who can raise a pillar: a caster, or in a game without magic anyone who leads.
static func can_raise(state: GameState, army: Army) -> bool:
	if army == null:
		return false
	return not MagicRules.casters(state, army).is_empty() if MagicRules.has_magic(state) else army.commander != null or army.ruler != null


# --- the orders ----------------------------------------------------------------------------------------

## Why `faction_id` can't give `order` beside the orders `before` it, as {"code", "reason"}, or {} when it can: the rules, then the money.
static func check(state: GameState, faction_id: String, order: WaxOrder, before: Array = []) -> Dictionary:
	var why := refusal(state, faction_id, order, before)
	var cost := cost_of(state, order)
	if not why.is_empty() or cost <= 0:
		return why
	var left := int(MagicRules._gold_left(state, faction_id, before).left)
	if cost > left:
		return _reject("not_enough_gold", "%s costs %d %s, and you have %d left." % [RulerRules._cap("a pillar" if order.action == WaxOrder.PILLAR else "snuffing the Wake"), cost,
			money(state, faction_id), maxi(0, left)])
	return {}


static func cost_of(state: GameState, order: WaxOrder) -> int:
	match order.action:
		WaxOrder.PILLAR: return int(Dictionary(rule(state).get("pillar", {})).get("cost", 0))
		WaxOrder.SNUFF: return int(Dictionary(rule(state).get("snuff", {})).get("cost", 0))
	return 0


## check without the money.
static func refusal(state: GameState, faction_id: String, order: WaxOrder, before: Array = []) -> Dictionary:
	if not on(state):
		return _reject("no_wax", "This game isn't played with the wax economy.")
	var others := before.filter(func(o): return o is WaxOrder and o != order)
	if order.action == WaxOrder.SNUFF:
		if others.any(func(o): return o.action == WaxOrder.SNUFF):
			return _reject("one_a_turn", "You can snuff the Wake in one province a turn.")
		return snuff_refusal(state, faction_id, order.province)
	if not [WaxOrder.CARRY, WaxOrder.RAISE, WaxOrder.PILLAR].has(order.action):
		return _reject("unknown_order", "That is not an order the wax economy knows.")
	if not is_waxen(state, faction_id):
		return _reject("not_waxen", "Only the Candlewake carry the dead and raise pillars.")
	var army := state.find_army(order.army_id)
	if army == null or army.owner != faction_id:
		return _reject("unknown_army", "That army isn't yours, or isn't on the map any more.")
	if order.action != WaxOrder.PILLAR:
		if others.any(func(o): return o.action != WaxOrder.PILLAR and o.army_id == order.army_id):
			return _reject("already_told", "That army has already been told what to do with the dead this turn.")
		if army.hauling == (order.action == WaxOrder.CARRY):
			return _reject("no_change", "That army already %s." % ("carries the dead home" if army.hauling else "raises the dead where they lie"))
		return {}
	if others.any(func(o): return o.action == WaxOrder.PILLAR):
		return _reject("one_pillar", "You can raise one pillar at a time.")
	for q in state.provinces:
		if rising(q) and String(q.pillar.by) == faction_id:
			return _reject("one_pillar", "A pillar is already rising at %s. You can raise one at a time." % q.name)
	if before.any(func(o): return o is CastOrder and o.army_id == order.army_id):
		return _reject("casting", "The caster there is casting a ritual this turn.")
	if not can_raise(state, army):
		return _reject("no_caster", "Raising a pillar takes a caster: a ruler or a commander who knows the rites. Nobody in this army does." if MagicRules.has_magic(state) else
			"Raising a pillar takes someone to lead it: a commander or your ruler.")
	return pillar_site_refusal(state, faction_id, army.location)


## Why no pillar of `faction_id`'s can rise at `province_id`, or {}.
static func pillar_site_refusal(state: GameState, faction_id: String, province_id: String) -> Dictionary:
	var p := state.find_province(province_id)
	if p == null or p.owner != faction_id:
		return _reject("not_yours", "A pillar rises only in land you own.")
	if _is_home(state, p):
		return _reject("capital", "Your capital needs no pillar: the Great Candle stands there.")
	if not p.pillar.is_empty():
		return _reject("has_pillar", "A pillar already stands at %s." % p.name)
	if beside_pillar(state, faction_id, province_id):
		return _reject("too_close", "A pillar stands next to %s already. They need a province between them." % p.name)
	return {}


## Why `faction_id` can't snuff the Wake at `province_id`, or {}.
static func snuff_refusal(state: GameState, faction_id: String, province_id: String) -> Dictionary:
	var who := waxen(state)
	if who.is_empty() or faction_id == who:
		return _reject("your_wake", "The Wake is yours. It is the living who snuff it.")
	var p := state.find_province(province_id)
	var mark: Dictionary = Dictionary(state.marks.get(province_id, {})).get("mark", {}) if p != null else {}
	if p == null or p.owner != who or String(mark.get("faction", "")) != who:
		return _reject("no_wake", "There is no Wake to snuff there.")
	if _is_home(state, p):
		return _reject("capital", "The Great Candle burns at %s. Only taking it puts that out." % p.name)
	if standing(p):
		return _reject("pillar", "A pillar feeds the Wake at %s. Take the land to break it." % p.name)
	if not p.neighbors.any(func(n): return state.find_province(String(n)) != null and state.find_province(String(n)).owner == faction_id):
		return _reject("not_beside", "You can snuff the Wake only in a province next to one of yours.")
	if int(mark.since_turn) >= MarkRules.end_clock(state):
		return _reject("no_wake", "The Wake has barely begun at %s: there is nothing to push back." % p.name)
	return {}


## The gold (or wax) the wax orders in `orders` hold back from everything else, as MagicRules.queued_gold does for rituals.
static func queued(state: GameState, faction_id: String, orders: Array) -> int:
	var total := 0
	if on(state):
		var before := []
		for o in orders:
			if o is WaxOrder and refusal(state, faction_id, o, before).is_empty():
				total += cost_of(state, o)
			before.append(o)
	return total


## The armies whose caster raises a pillar this turn, {army id: PINNED}: they hold (MagicRules.pinned_armies).
static func pinned(state: GameState, faction_id: String, orders: Array) -> Dictionary:
	var out := {}
	if on(state):
		for o in orders:
			if o is WaxOrder and o.action == WaxOrder.PILLAR and check(state, faction_id, o, orders.slice(0, orders.find(o))).is_empty():
				out[o.army_id] = PINNED
	return out


## Why an army can't cast a ritual beside the orders `before` it: its caster raises a pillar. {} otherwise.
static func cast_refusal(army_id: String, before: Array) -> Dictionary:
	if before.any(func(o): return o is WaxOrder and o.action == WaxOrder.PILLAR and o.army_id == army_id):
		return _reject("raising", "The caster there is raising a pillar this turn.")
	return {}


## Carries out this turn's wax orders ({"faction", "order"}, checked), with the rituals and before anyone moves.
static func orders_phase(s: GameState, calls: Array, events: Array) -> void:
	for c in calls:
		var o: WaxOrder = c.order
		var f := s.find_faction(String(c.faction))
		match o.action:
			WaxOrder.CARRY, WaxOrder.RAISE:
				s.find_army(o.army_id).hauling = o.action == WaxOrder.CARRY
			WaxOrder.PILLAR:
				var army := s.find_army(o.army_id)
				var p := s.find_province(army.location)
				f.gold -= cost_of(s, o)
				p.pillar = {"by": f.id, "left": int(rule(s).pillar.turns)}
				events.append(_event("pillar_began", "rituals", [p.id], [f.id], [], {"province": p.id, "faction": f.id, "turns": int(p.pillar.left)},
					"The Candlewake begin to raise a pillar of wax at %s. It stands in %s, unless its caster is driven off or the land is taken." % [p.name,
						MarkRules._turns(int(p.pillar.left))]))
			WaxOrder.SNUFF:
				var p := s.find_province(o.province)
				var row: Dictionary = rule(s).snuff
				f.gold -= int(row.cost)
				var mark: Dictionary = s.marks[p.id].mark
				var since := mini(int(mark.since_turn) + int(row.back), MarkRules.end_clock(s))
				var back := since - int(mark.since_turn)
				mark["since_turn"] = since
				var them := s.find_faction(waxen(s))
				var melted := mini(int(row.melts), maxi(0, them.gold))
				them.gold -= melted
				events.append(_event("wake_snuffed", "rituals", [p.id], [f.id, them.id], [], {"province": p.id, "faction": them.id, "by": f.id, "back": back, "melted": melted},
					"%s sent snuffers into %s: the Wake there goes back %s, and %d wax is lost." % [RulerRules._cap(EliminationRules.the_name(s, f.id)), p.name, MarkRules._turns(back), melted]))


# --- the wake phase -------------------------------------------------------------------------------------

## After the marks and the dead: loads that are home are melted down, and the pillars rise, stand or are broken. `moved`: {army id: true} for those
## that marched this turn. `start`: the board the turn began on.
static func wake_step(s: GameState, events: Array, start: GameState, moved: Dictionary) -> void:
	var fid := waxen(s)
	if fid.is_empty():
		return
	var f := s.find_faction(fid)
	for p in TurnResolver._sorted_provinces(s):
		if not p.pillar.is_empty():
			_pillar_turn(s, p, events, moved)
	var home := s.find_province(f.capital)
	var was := start.find_province(f.capital) if start != null else null
	if home != null and was != null and was.owner == fid and home.owner != fid and f.gold > 0:
		f.gold = 0
		events.append(_event("candle_out", MarkRules.PHASE, [home.id], [fid], [], {"faction": fid, "by": home.owner},
			"The Great Candle at %s is put out, and the wax with it." % home.name))
	var melted := {}
	for a in TurnResolver._sorted_armies(s):
		if a.owner == fid and a.bodies > 0 and melts_at(s, fid, a.location):
			melted[a.location] = int(melted.get(a.location, 0)) + a.bodies
			a.bodies = 0
	for pid in melted:
		var wax := int(melted[pid]) * int(rule(s).body)
		f.gold += wax
		events.append(_event("wax_melted", MarkRules.PHASE, [pid], [fid], [], {"province": pid, "count": int(melted[pid]), "wax": wax},
			"%d dead were brought to %s and melted down: +%d wax." % [int(melted[pid]), _name(s, pid), wax]))


static func _pillar_turn(s: GameState, p: Province, events: Array, moved: Dictionary) -> void:
	var by := String(p.pillar.by)
	var stood := int(p.pillar.left) <= 0
	if p.owner != by:
		var loot := int(rule(s).pillar.loot) if stood and s.find_faction(p.owner) != null and not IndependentData.is_independent(p.owner) else 0
		var end := "" if stood else " before it stood"
		if loot > 0:
			end = ": %s sell its wax for %d gold" % [EliminationRules.the_name(s, p.owner), loot]
			s.find_faction(p.owner).gold += loot
		p.pillar = {}
		events.append(_event("pillar_broken", MarkRules.PHASE, [p.id], [by] + ([p.owner] if loot > 0 else []), [],
			{"province": p.id, "faction": by, "by": p.owner, "loot": loot, "standing": stood, "why": "taken"},
			"The Candlewake's pillar at %s is broken%s." % [p.name, end]))
		return
	if stood:
		return
	if not s.armies.any(func(a): return a.owner == by and a.location == p.id and not moved.has(a.id) and can_raise(s, a)):
		p.pillar = {}
		events.append(_event("pillar_broken", MarkRules.PHASE, [p.id], [by], [], {"province": p.id, "faction": by, "by": "", "loot": 0, "standing": false, "why": "left"},
			"The pillar at %s sinks back: the caster who was raising it is gone, and so is the wax." % p.name))
		return
	p.pillar["left"] = int(p.pillar.left) - 1
	if int(p.pillar.left) > 0:
		return
	var e := MarkRules.end_clock(s)
	var deeper := []
	for pid in [p.id] + p.neighbors:
		var mark: Dictionary = Dictionary(s.marks.get(String(pid), {})).get("mark", {})
		if mark.is_empty() or String(mark.faction) != by or s.find_province(String(pid)).owner != by:
			continue
		var before := MarkRules.stage_at(s, String(pid), e)
		mark["since_turn"] = int(mark.since_turn) - int(rule(s).pillar.deepens)
		deeper.append(String(pid))
		if MarkRules.stage_at(s, String(pid), e) > before:
			events.append(MarkRules.stage_event(s, by, String(pid), MarkRules.stage_at(s, String(pid), e)))
	events.append(_event("pillar_stands", MarkRules.PHASE, [p.id], [by], [], {"province": p.id, "faction": by, "deeper": deeper.size()},
		"A pillar of wax stands at %s. The Wake runs %s deeper there and in the Candlewake's land around it." % [p.name, MarkRules._turns(int(rule(s).pillar.deepens))]))


# --- the Great Candle -----------------------------------------------------------------------------------

## The stage unspent wax of `wax` is, 0 to the last.
static func stage_of(state: GameState, wax: int) -> int:
	var n := 0
	for need in rule(state).get("candle", []):
		if wax >= int(need):
			n += 1
	return n


## The last thing in a turn: pillars on land lost since the wake phase break, and the Candle is what is left unspent now, and stays so until the next turn ends.
static func candle_step(s: GameState, events: Array) -> void:
	if on(s):  # land can go after the wake phase too (a faction put out, a rite marched on): no pillar outlives its holder
		for p in TurnResolver._sorted_provinces(s):
			if not p.pillar.is_empty() and String(p.pillar.by) != p.owner:
				_pillar_turn(s, p, events, {})
	var f := s.find_faction(waxen(s)) if on(s) else null
	if f == null:
		return
	var home := s.find_province(f.capital)
	var now := stage_of(s, f.gold) if home != null and home.owner == f.id else 0
	if now == s.candle:
		return
	var from := s.candle
	s.candle = now
	events.append(_event("candle_stage", MarkRules.PHASE, [f.capital], [f.id], [], {"faction": f.id, "stage": now, "from": from},
		"The Great Candle is %s. %s" % [STAGE_NAMES[mini(now, STAGE_NAMES.size() - 1)], stage_words(s, now) if now > from else "It has burned down: what it gave is gone until the wax is saved again."]))


## How many turns into its Wake a province `faction_id` takes now begins (MarkRules.wake_step).
static func head_start(state: GameState, faction_id: String, province_id: String) -> int:
	if not is_waxen(state, faction_id):
		return 0
	var line := MarkRules.threshold(state, faction_id, MarkData.stage_index(faction_id, "wake_line"))
	if state.candle >= 3 or beside_pillar(state, faction_id, province_id):
		return maxi(line, 1)
	return 1 if state.candle >= 1 else 0


## How many of the dead rise in `p` against an invader: its own Deep Wake, more under a bright candle. They sink back when it is over.
static func sleepers(state: GameState, p: Province) -> int:
	if p == null or not is_waxen(state, p.owner):
		return 0
	if MarkRules.stage_now(state, p.id) < MarkData.stage_index(p.owner, "deep_wake"):
		return 0
	return int(rule(state).risen) + (1 if state.candle >= 2 else 0)


## Whether the Candle alone has earned `faction_id` the Ascension (RiteRules.earned).
static func earns_rite(state: GameState, faction_id: String) -> bool:
	return is_waxen(state, faction_id) and state.candle >= Array(rule(state).candle).size()


# --- in battle -----------------------------------------------------------------------------------------

## What kind `type_id` lifts the horde by, {"attack", "defense", "morale"}, or {}.
static func lift_of(state, type_id: String) -> Dictionary:
	return Dictionary(rule(state).get("lifts", {})).get(type_id, {}) if state is GameState else {}


## A lift part's name: "lift_hundred_wick" is "the Hundred-Wick's light".
static func lift_name(key: String) -> String:
	return "the %s light" % {"hundred_wick": "Hundred-Wick's", "guttering_bear": "Guttering Bear's", "tallow_stag": "Tallow Stag's", "wax_hounds": "Wax Hounds'",
		"amber_saints": "Amber Saints'", "pyre_walkers": "Pyre-Walkers'"}.get(key.trim_prefix(LIFT_PREFIX), "elites'")


## What `horde` of the horde and `others` count for against a leader's command.
static func command_units(state, horde: int, others: int) -> int:
	return others + (ceili(float(horde) / maxi(1, int(rule(state).get("command", 1)))) if state is GameState and horde > 0 else horde)


static func is_horde(state, type_id: String) -> bool:
	return state is GameState and Array(rule(state).get("horde", [])).has(type_id)


# --- validity and the saved form -----------------------------------------------------------------------

static func problems(state: GameState) -> Array:
	var out := []
	var live := on(state)
	if state.candle < 0 or state.candle > Array(rule(state).get("candle", [])).size():
		out.append("The Great Candle is at stage %d, which this game doesn't have." % state.candle)
	for p in state.provinces:
		if p.pillar.is_empty():
			continue
		if not live:
			out.append("Province '%s' has a pillar, but this game has no wax economy." % p.id)
		elif String(p.pillar.get("by", "")) != p.owner or p.owner != waxen(state):
			out.append("Province '%s' has a pillar of '%s', who doesn't hold it." % [p.id, str(p.pillar.get("by", ""))])
		elif int(p.pillar.get("left", -1)) < 0 or int(p.pillar.left) > int(rule(state).pillar.turns):
			out.append("Province '%s' has a pillar %s turns from standing." % [p.id, str(p.pillar.get("left", ""))])
	for a in state.armies:
		if a.bodies != 0 or a.hauling:
			if a.bodies < 0 or not live or a.owner != waxen(state):
				out.append("Army '%s' carries %d dead, which it can't." % [a.id, a.bodies])
	return out


static func pillar_copy(pillar: Dictionary) -> Dictionary:
	return {} if pillar.is_empty() else {"by": str(pillar.get("by", "")), "left": Serial.to_int(pillar.get("left", 0))}


# --- words ---------------------------------------------------------------------------------------------

## What the Candle gives from stage `stage` on.
static func stage_words(state: GameState, stage: int) -> String:
	var ascends: bool = state != null and state.ending == RiteData.ASCENSION
	match stage:
		1: return "Land the Candlewake take starts its Wake a turn deeper."
		2: return "One more of the dead rises against whoever invades their Deep Wake."
		3: return "Land they take starts on the Wake-Line%s." % (", and their ruler has earned the Ascension" if ascends else "")
	return ""


## What `order` does, in a sentence: the order list, the tray and the button's hover.
static func order_text(state: GameState, order: WaxOrder) -> String:
	var r := rule(state)
	if r.is_empty():
		return "An order of the wax economy, which this game doesn't play."
	var army := state.find_army(order.army_id)
	var at := _name(state, order.province if order.action == WaxOrder.SNUFF else (army.location if army != null else ""))
	match order.action:
		WaxOrder.CARRY:
			return "From this turn it carries the dead home: up to %d of them, %d for each fighter, where it ends a turn among them with no battle. At your capital or a pillar of yours each is melted down for %d wax. If the army is beaten, the dead it carries lie where it fell." % [
				load_cap(state, army), int(r.load), int(r.body)]
		WaxOrder.RAISE:
			return "From this turn it raises the dead where they lie, free, instead of carrying them home.%s" % (" It keeps the %d it carries until they are home." % army.bodies if army != null and army.bodies > 0 else "")
		WaxOrder.PILLAR:
			return "Raise a pillar of wax at %s for %d wax. Its caster stays %s, and everyone is told. Once it stands, the Wake is %s deeper there and in your land beside it, the dead can be melted down there, and land you take next to it starts on the Wake-Line." % [
				at, int(r.pillar.cost), MarkRules._turns(int(r.pillar.turns)), MarkRules._turns(int(r.pillar.deepens))]
		WaxOrder.SNUFF:
			return "Snuff the Wake at %s for %d gold: it goes back %s there, and the Great Candle loses %d wax. Once a turn, next to land of yours." % [
				at, int(r.snuff.cost), MarkRules._turns(int(r.snuff.back)), int(r.snuff.melts)]
	return ""


## The army card's line on the dead an army carries: "Carries 6 of the dead: 30 wax once they are home." "" when it neither carries nor is told to.
static func army_text(state: GameState, army: Army) -> String:
	if not on(state) or army == null or (army.bodies <= 0 and not army.hauling):
		return ""
	var line := "Carries %d of the dead: %d wax once they are home." % [army.bodies, army.bodies * int(rule(state).body)] if army.bodies > 0 else ""
	if army.hauling:
		line += ("%s It takes up the dead where it ends a quiet turn, up to %d." % [line, load_cap(state, army)]).strip_edges().trim_prefix(line)
	return line.strip_edges()


## The province card's line on a pillar in `p`, "" where there is none.
static func pillar_text(state: GameState, p: Province, viewer: String = "") -> String:
	if not on(state) or p == null or p.pillar.is_empty():
		return ""
	if standing(p):
		if viewer == p.owner:
			return "Your pillar stands here: the dead are melted down in its fires, and land you take next to it starts on the Wake-Line."
		return "A pillar of wax stands here. Whoever takes this land breaks it, and sells its wax for %d gold." % int(rule(state).pillar.loot)
	return "A pillar of wax is rising here: %s more. It sinks back if its caster is driven off or the land is taken." % MarkRules._turns(int(p.pillar.left))


## The Great Candle, on the Candlewake's capital: its stage for everyone, and for its owner what the next one takes.
static func candle_text(state: GameState, p: Province, viewer: String) -> String:
	if not on(state) or p == null or p.owner != waxen(state) or not _is_home(state, p):
		return ""
	var line := "The Great Candle is %s." % STAGE_NAMES[mini(state.candle, STAGE_NAMES.size() - 1)]
	var steps: Array = rule(state).candle
	if viewer == p.owner and state.candle < steps.size():
		line += " End a turn with %d wax unspent and it burns %s." % [int(steps[state.candle]), ["low", "bright", "like a sun"][state.candle]]
	elif viewer != p.owner:
		line += " Take this capital and it goes out, and all their wax with it."
	return line


## For the top bar of whoever keeps the Candle: where `left`, the wax their orders and this turn's income leave them, puts it when the turn ends.
## {"line": "Candle 57 of 75", "tip", "drops": true when it burns lower than it does now}; {} for anybody else.
static func candle_ahead(state: GameState, faction_id: String, left: int) -> Dictionary:
	if state == null or not on(state) or not is_waxen(state, faction_id):
		return {}
	var steps: Array = rule(state).candle
	var next := stage_of(state, left)
	var now := mini(state.candle, steps.size())
	var out := {"drops": next < now}
	var goes := "stays %s" % STAGE_NAMES[next] if next == now else "will be %s" % STAGE_NAMES[next]
	if next < now:
		out["line"] = "Candle dims: %d of %d" % [left, int(steps[now - 1])]
		goes += ", and what it gave until now is gone"
	elif next >= steps.size():
		out["line"] = "Candle full"
	else:
		out["line"] = "Candle %s%d of %d" % ["rises, " if next > now else "", left, int(steps[next])]
	out["tip"] = "Your orders and this turn's income leave %d wax unspent, before any dead you melt down. The Great Candle %s." % [left, goes]
	return out


static func candle_tip(state: GameState) -> String:
	var lines := ["The Great Candle is the wax the Candlewake leave unspent at the end of a turn. Everyone sees how bright it burns."]
	var steps: Array = rule(state).get("candle", [])
	for i in steps.size():
		lines.append("%s (%d wax): %s" % [RulerRules._cap(STAGE_NAMES[i + 1]), int(steps[i]), stage_words(state, i + 1)])
	return "\n".join(lines)


## The codex page, in the numbers of the row design `rule_id` plays, or "" for a design without wax.
static func codex_text(rule_id: String) -> String:
	var r := WaxData.row(String(DeadData.row(rule_id).get("wax", "")))
	if r.is_empty():
		return ""
	return ONLY_WAX + "\n" \
		+ "Income: their capital pays in full, other land %d%%. The rest is the dead. Tell an army to carry, and where it ends a turn among the unburied with no battle it takes up %d for each fighter instead of raising them. At the capital or a pillar each is melted down for %d wax. A beaten army drops its load where it fell.\n" % [int(r.land), int(r.load), int(r.body)] \
		+ "The horde: Wickwardens and Gleaners rise free and are weak. The elites cost wax, and while one of a kind stands, the whole horde beside it is lifted: %s. Two of a kind lift no more than one; different kinds add up. When the last of them falls, the horde loses %d morale. %d of the horde count as one unit against what a leader commands.\n" % [_lift_list(r), int(r.unlit), int(r.command)] \
		+ "The Great Candle is the wax they leave unspent at a turn's end, and everyone sees how bright it burns. From %d, land they take starts its Wake a turn deeper. From %d, one more of the dead rises in Deep Wake. From %d, land they take starts on the Wake-Line, and in a game with the Ascension their ruler has earned it.\n" % [int(r.candle[0]), int(r.candle[1]), int(r.candle[2])] \
		+ "Pillars: %d wax, and a caster who stays %s in land of theirs. The Wake is then %s deeper there and in their land beside it, and the dead can be melted down there. Everyone is told when one is begun. Pillars never stand side by side.\n" % [int(r.pillar.cost), MarkRules._turns(int(r.pillar.turns)), MarkRules._turns(int(r.pillar.deepens))] \
		+ "Deep Wake: %d of the dead rise there against whoever invades it, and sink back into the wax after.\n" % int(r.risen) \
		+ "Against them: harry them early, while the Candle is small and their land thinly held. Every province taken from them costs them its wax and its Wake. Bury the dead before they come for them. Beat the armies that carry. Drive off the caster at a rising pillar, or take the land and sell the pillar's wax for %d gold. Pay %d gold once a turn to snuff the Wake beside your land: it goes back %s, and the Candle loses %d wax. Kill the elites, and the horde goes to pieces. Take the capital, and the Candle goes out with every drop of their wax." % [int(r.pillar.loot), int(r.snuff.cost), MarkRules._turns(int(r.snuff.back)), int(r.snuff.melts)]


static func _lift_list(r: Dictionary) -> String:
	var out := []
	for id in r.lifts:
		if Array(["amber_saints", "pyre_walkers"]).has(id):
			continue  # the paths' own units: their cards say it
		for stat in r.lifts[id]:
			out.append("%s +%d %s" % [DeadRules._type_name(String(id)), int(r.lifts[id][stat]), stat])
	return ", ".join(out)


static func _event(type: String, phase: String, provinces: Array, factions: Array, armies: Array, numbers: Dictionary, text: String) -> Dictionary:
	return TurnResolver._event(type, phase, provinces, factions, armies, type, numbers, text, CODEX)


static func _name(state: GameState, province_id: String) -> String:
	return TurnResolver._province_name(state, province_id)


static func _reject(code: String, reason: String) -> Dictionary:
	return {"code": code, "reason": reason}
