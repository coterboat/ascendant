class_name OrderBook
## Collects each faction's orders for one turn (hotseat: player 1 fills theirs, then player 2).
## submit() checks an order with the same rules code the resolver uses and returns a plain-language
## reason when it is rejected ("" when accepted). Nothing resolves until TurnResolver.resolve() is
## called with orders_by_faction(), so both players' orders are resolved together.
##
## Sacrifice orders (M2-6, design/M2_RULER.md §2.4): at most one per faction per turn. Because the
## sacrifice phase resolves first, every other order is checked against the state with the faction's
## queued sacrifice applied (RulerRules.state_after_orders): a road move or a Muster Grounds price may
## rely on a mandate the ruler is sacrificing for. When the sacrifice is cancelled (cancel()), or a new one
## makes an earlier order fail (a lower ability rank allows fewer recruits with the Ninth Fang), the
## other orders are checked again in the order given and the ones that no longer pass are removed, each
## with a plain reason (dropped(), last_dropped()).
##
## Research orders (M4, design/M4_ASCENSION.md §2.2): at most one per faction per turn. Queuing another
## replaces the queued one (it is reported in last_dropped(), "Research Drillyard replaced: ...").
##
## Forts and sieges (M3c, design/M3C_SIEGES.md §12), only in a game with sieges: a Fortify order is priced with
## the recruits, in the order given, from the same gold, one per faction per turn; a recruit may name a fort
## (`at`), counted against that fort's limit. Storm and sally orders (SiegeOrder) are checked against all the
## faction's queued orders, wherever they come in the list: a storm from the march needs a queued move into the
## fort, a sally needs no move for its army. Queuing a move for an army that sallies drops the sally; removing a
## move, by remove() as well as cancel(), checks the faction's storms and sallies again, and a storm that lost
## its move or a tied sally whose relief move is gone is dropped, each with its reason (last_dropped()). With no
## siege orders queued, remove() behaves exactly as before: it drops nothing and leaves last_dropped() alone.
##
## Musters (ARM-1, design/ARM1_SPLIT_MERGE.md): a MusterOrder (split, merge, swap commanders) is checked against the
## board as the faction's earlier musters leave it, and every OTHER order against the board after ALL its musters
## (RulerRules.state_after_orders hoists them before everything else, wherever they stand in the list), so a new army can
## be given a move, a cast, a sally or a recruit destination in the same turn. Adding, changing or cancelling a muster
## checks every other order again, and the ones that no longer hold are removed with their reasons (last_dropped()).
##
## Magic (M5-5, design/M5_MAGIC_FOG.md §5.1, §6.1), only in a game with magic: a cast order (CastOrder) pins its army,
## so queuing one drops any move given to that army, earlier or later ("Move to Thornvale removed: your army at
## Fangridge is casting Bloodrot this turn, so it holds."), and a move for an army that casts is refused. Gold-paid
## casts and recruits share one running budget: everything queued must fit the faction's gold, checked in the order
## given (MagicRules.check_cast; recruits are priced from what the casts leave). A spellbook order
## (SpellbookOrder) is one per turn: queuing another replaces it, as a research order does.

var _orders := {}  # faction id -> Array of orders, in the order given
var _last_dropped: Array = []  # what the last submit() or cancel() removed: [{"order", "code", "reason", "text"}]
var _state: GameState = null  # M3c: the state of the last submit() or cancel(), for remove()'s siege re-check
## Ticket 01 (stable order numbers): the number each placed order got when it was given, by the order itself. It stays for the turn:
## cancelling another order never changes it (the cancelled number is a gap), and clear() forgets them all. Not saved, not resolved:
## a number is what the player reads on the board and in the tray, nothing else.
var _numbers := {}  # order -> int


## Adds an order for `faction_id` if it is valid against `state` and the orders already given.
## Returns "" when accepted, otherwise the reason it was rejected. A Sacrifice order may make other
## queued orders fail; they are removed, and last_dropped() says which and why.
func submit(state: GameState, faction_id: String, order) -> String:
	_last_dropped = []
	_state = state
	var check := check_order(state, faction_id, order, orders_for(faction_id))
	if not check.is_empty():
		return check.reason
	if not _orders.has(faction_id):
		_orders[faction_id] = []
	if order is ResearchOrder:
		_last_dropped = _replace_research(state, faction_id, order)
	elif order is SpellbookOrder:
		_last_dropped = _replace_spellbook(state, faction_id)  # M5-5: one per turn, the new one replaces it
	_orders[faction_id].append(order)
	if is_placed(order):
		_numbers[order] = _highest_number(faction_id) + 1
	if order is SacrificeOrder or order is CastOrder or order is MusterOrder or order is WaxOrder:
		_last_dropped = _recheck(state, faction_id)  # M5-5: a cast drops its army's move, given before it; ARM-1: a muster re-checks the rest
	elif order is MoveOrder and _has_siege_orders(faction_id):
		_last_dropped = _recheck_sieges(state, faction_id)  # M3c: a sally by an army that now moves is dropped
	if order is MoveOrder and _orders[faction_id].any(func(o): return o is RiteOrder) and ruler_marches(state, faction_id, [order]):
		for o in _orders[faction_id].filter(func(x): return x is RiteOrder):  # 12-23: the ruler goes, so the rite does not begin
			_orders[faction_id].erase(o)
			_last_dropped.append({"order": o, "code": "ruler_marches", "reason": "your ruler marches instead.", "text": "%s removed: your ruler marches instead." % short_text(state, faction_id, o)})
	if order is MoveOrder:
		_last_dropped.append_array(_recheck_engines(state, faction_id))  # an engine its carrier now leaves is dropped at once
	return ""


## Withdraws the order at `index` in that faction's list. (cancel() also re-checks the rest.)
## M3c: removing a move while storms or sallies are queued checks them again against `state` (the state of the
## last submit() or cancel() when null) and drops those that no longer pass, with their reasons in
## last_dropped(). Without siege orders nothing else changes.
func remove(faction_id: String, index: int, state: GameState = null) -> void:
	var removed = _remove_at(faction_id, index)
	var board: GameState = state if state != null else _state
	if removed is MusterOrder and board != null:
		_last_dropped = _recheck(board, faction_id)  # ARM-1: what relied on the muster is checked again
	elif removed is MoveOrder and board != null and (_has_siege_orders(faction_id) or board.led_march):
		_last_dropped = _recheck(board, faction_id) if board.led_march else _recheck_sieges(board, faction_id)  # 12-30: the army the ruler led stays too


## Withdraws the order at `index` and checks the faction's other orders again against `state`, in the
## order given (§2.4: cancelling a sacrifice removes the orders that relied on it). Returns what was
## removed besides the cancelled order: [{"order", "code", "reason", "text"}], where "text" reads
## "Road move to Westwatch removed: you no longer have King's Roads." Also in last_dropped().
func cancel(state: GameState, faction_id: String, index: int) -> Array:
	_last_dropped = []
	_state = state
	_remove_at(faction_id, index)
	_last_dropped = _recheck(state, faction_id)
	_last_dropped.append_array(_recheck_engines(state, faction_id))
	return _last_dropped.duplicate()


## Removes and returns the order at `index` (null when there is none).
func _remove_at(faction_id: String, index: int):
	if _orders.has(faction_id) and index >= 0 and index < _orders[faction_id].size():
		var order = _orders[faction_id][index]
		_orders[faction_id].remove_at(index)
		_prune_numbers()
		return order
	return null


## What the last submit() or cancel() removed besides the order it was about ([] when nothing).
func last_dropped() -> Array:
	return _last_dropped.duplicate()


func orders_for(faction_id: String) -> Array:
	return _orders.get(faction_id, []).duplicate()


## Copy of all orders, keyed by faction id, ready for TurnResolver.resolve().
func orders_by_faction() -> Dictionary:
	var out := {}
	for fid in _orders:
		out[fid] = _orders[fid].duplicate()
	return out


func clear() -> void:
	_orders.clear()
	_numbers.clear()
	_last_dropped = []


# --- numbers (ticket 01) --------------------------------------------------------------------------------------------

## Whether `order` is a placed order: it has a place on the board and a number (a march, recruit, fortify, storm or sally, ritual,
## muster). The realm orders (research, spellbook, mandate: one a turn, no place) have none.
static func is_placed(order) -> bool:
	return order is MoveOrder or order is RecruitOrder or order is FortifyOrder or order is DefendOrder or order is RaidOrder or order is SiegeOrder or order is WaxOrder \
		or order is CastOrder or order is MusterOrder


## The number `order` wears this turn: given when it was queued (one more than the highest number then in the faction's list) and
## kept until the turn resolves, whatever is cancelled around it. 0 for a realm order or an order this book doesn't hold.
func number_of(faction_id: String, order) -> int:
	if not _numbers.has(order) or not (_orders.get(faction_id, []) as Array).has(order):
		return 0
	return int(_numbers[order])


## The numbers below the faction's highest that no order wears now: orders given this turn and then cancelled (or removed by a
## re-check). Ascending. A cancelled LAST order leaves no gap: the next order takes its number.
func number_gaps(faction_id: String) -> Array:
	var held := {}
	for o in _orders.get(faction_id, []):
		if _numbers.has(o):
			held[int(_numbers[o])] = true
	var out := []
	for n in range(1, _highest_number(faction_id)):
		if not held.has(n):
			out.append(n)
	return out


## Gives the faction's order at `index` the number `number` (a road move sent another way is the same order to the player, so it
## keeps its number: OrdersController.change_via). False, and nothing changes, when another order wears it or `index` is no placed order.
func keep_number(faction_id: String, index: int, number: int) -> bool:
	var list: Array = _orders.get(faction_id, [])
	if index < 0 or index >= list.size() or number < 1 or not is_placed(list[index]):
		return false
	for o in list:
		if o != list[index] and int(_numbers.get(o, 0)) == number:
			return false
	_numbers[list[index]] = number
	return true


func _highest_number(faction_id: String) -> int:
	var top := 0
	for o in _orders.get(faction_id, []):
		top = maxi(top, int(_numbers.get(o, 0)))
	return top


## Forgets the numbers of orders no list holds any more (after a cancel or a re-check).
func _prune_numbers() -> void:
	var held := {}
	for fid in _orders:
		for o in _orders[fid]:
			held[o] = true
	for o in _numbers.keys():
		if not held.has(o):
			_numbers.erase(o)


## {} when `order` may join `existing` (that faction's orders so far, in the order given), otherwise
## {"code", "reason"}. A Sacrifice order is checked against `state` (the start of the turn); every other
## order against `view`, which defaults to RulerRules.state_after_orders(state, faction_id, existing).
static func check_order(state: GameState, faction_id: String, order, existing: Array, view: GameState = null) -> Dictionary:
	if order is SacrificeOrder:
		var prior := RulerRules.queued_sacrifice(existing)
		return RulerRules.sacrifice_check(state, faction_id, order.mandate_id, prior.mandate_id if prior != null else "")
	var board: GameState = view if view != null else RulerRules.state_after_orders(state, faction_id, existing)
	if order is MusterOrder:
		# ARM-1: a muster acts on the board its predecessors leave, not on the final one: `view`, when a caller gives it, is
		# that board; otherwise the state with `existing`'s sacrifice and musters applied (all of them come before this one).
		return MusterForecast.refusal(board, faction_id, order)  # the forecast asks the same question, so its words are these
	if order is MoveOrder:
		var pins := MagicRules.pinned_armies(board, faction_id, existing)  # M5-5: {} without casts
		if pins.has(order.army_id):
			return {"code": "pinned", "reason": "%s It can't move this turn." % MagicRules.pinned_reason(board, order.army_id, String(pins[order.army_id]))}
		var ordered := {}
		for o in existing:
			if o is MoveOrder:
				ordered[o.army_id] = true
		return TurnResolver.check_move(board, faction_id, order, ordered, existing.filter(func(o): return o is MoveOrder))  # 12-30: a ruler who leads it must march there too
	if order is RecruitOrder or order is FortifyOrder or order is DefendOrder:
		# Recruits and Fortify orders (M3c) share one gold pool, paid in the order given; gold-paid casts (M5-5)
		# reserve theirs first (the running budget).
		var recruits := []
		for o in existing:
			if o is RecruitOrder or o is FortifyOrder or o is DefendOrder:
				recruits.append(o)
		recruits.append(order)
		var last: Dictionary = TurnResolver.price_recruits(board, faction_id, recruits, null,
			MagicRules.queued_gold(board, faction_id, existing), TurnResolver.marches_of(existing)).results.back()
		if last.ok and order is RecruitOrder and not order.into.is_empty():
			return TurnResolver.check_into(board, faction_id, order, String(last.province))  # CW-2: the army it names
		return {} if last.ok else {"code": last.code, "reason": last.reason}
	if order is CastOrder:
		var raising := WaxRules.cast_refusal(order.army_id, existing)  # 12-31
		return raising if not raising.is_empty() else MagicRules.check_cast(board, faction_id, order, existing)  # M5-5
	if order is SpellbookOrder:
		return MagicRules.check_spellbook(board, faction_id, order)  # M5-5: one per turn, but a new one replaces it
	if order is RaidOrder:  # 12-30
		var sent := {}
		for o in existing:
			if o is RaidOrder:
				sent[o.from] = true
		return DenRules.check_raid(board, faction_id, order.from, order.to, sent)
	if order is WaxOrder:  # 12-31
		return WaxRules.check(board, faction_id, order, existing)
	if order is RiteOrder:  # 12-23
		if existing.any(func(o): return o is RiteOrder):
			return {"code": "second_rite", "reason": "You have already given the order to begin it this turn."}
		if ruler_marches(board, faction_id, existing):
			return {"code": "ruler_marches", "reason": "Your ruler is ordered to march this turn. They have to stay where they are to begin it."}
		return RiteRules.check_begin(board, faction_id)
	if order is SiegeOrder:
		# M3c: against every queued move and siege order of the faction, wherever it comes in the list.
		var moves := []
		var given := []
		for o in existing:
			if o is MoveOrder:
				moves.append(o)
			elif o is SiegeOrder:
				given.append(o)
		return SiegeRules.check_siege_order(board, faction_id, order, moves, given)
	if order is ResearchOrder:
		# M4: one per turn, but a new one replaces the queued one (submit), so only the rule is checked here.
		return AscensionRules.check_research_order(board, faction_id, order)
	return {"code": "unknown_order", "reason": "That is not an order this game knows. Orders are moves, recruits, sacrifices and research."}


## Whether one of `orders` marches `faction_id`'s ruler away (12-23: that and beginning the Ascension exclude each other).
static func ruler_marches(state: GameState, faction_id: String, orders: Array) -> bool:
	var army := RulerRules.ruler_army(state, faction_id)
	return army != null and orders.any(func(o): return o is MoveOrder and o.army_id == army.id)


## Checks `orders` again in the order given, as submit() would take them one by one, against the state
## with their (first legal) Sacrifice order applied. Returns {"kept": [orders that pass], "dropped":
## [{"order", "code", "reason", "text"}]}. Pure: `state` and `orders` are not changed.
## M3c: storms and sallies are checked after every other order, against all of those that pass, as the
## resolver checks them after every move; they keep their place in the list.
## ARM-1: the musters are checked first, each against the board the sacrifice and the musters kept before it leave (a
## muster that no longer holds is dropped, and the ones after it are checked on what remains), then every other order
## against the board after all the kept musters, wherever the musters stand in the list.
static func recheck(state: GameState, faction_id: String, orders: Array) -> Dictionary:
	var dropped := []
	var sacrifices: Array = orders.filter(func(o): return o is SacrificeOrder)
	var kept_musters := []
	var surviving: Array = orders
	if MusterRules.has_musters(orders):
		for order in orders:
			if not (order is MusterOrder):
				continue
			var mcheck := check_order(state, faction_id, order, sacrifices + kept_musters)
			if mcheck.is_empty():
				kept_musters.append(order)
			else:
				dropped.append({"order": order, "code": mcheck.code, "reason": mcheck.reason,
					"text": dropped_text(state, faction_id, order, mcheck)})
		surviving = orders.filter(func(o): return not (o is MusterOrder) or kept_musters.has(o))
	var view := RulerRules.state_after_orders(state, faction_id, surviving)
	var kept := []
	for order in surviving:
		if order is SiegeOrder:
			continue
		if order is MusterOrder:
			kept.append(order)  # already checked above
			continue
		var beside := kept
		if order is MoveOrder and OfficerRules.led_march_on(view):
			beside = kept + _ruler_march(view, faction_id, surviving, order)  # 12-30: the ruler who leads it may stand later in the list
		var check := _army_gone(state, view, faction_id, order, check_order(state, faction_id, order, beside, view))
		if check.is_empty():
			kept.append(order)
		else:
			dropped.append({"order": order, "code": check.code, "reason": check.reason,
				"text": dropped_text(state, faction_id, order, check)})
	if kept.any(func(o): return o is CastOrder or o is WaxOrder):
		# M5-5: a move given before its army's cast was kept above; the cast pins the army, so the move goes now.
		var pins := MagicRules.pinned_armies(view, faction_id, kept)
		var unpinned := []
		for order in kept:
			if order is MoveOrder and pins.has(order.army_id):
				var check := {"code": "pinned", "reason": MagicRules.pinned_reason(view, order.army_id, String(pins[order.army_id]), true)}
				dropped.append({"order": order, "code": check.code, "reason": check.reason, "text": dropped_text(state, faction_id, order, check)})
			else:
				unpinned.append(order)
		kept = unpinned
	for order in unled_marches(view, faction_id, kept):  # 12-30: whose ruler no longer marches with them
		var check := OfficerRules.march_refusal(view, view.find_army(order.army_id), order.to, kept.filter(func(o): return o is MoveOrder), true)
		kept.erase(order)
		dropped.append({"order": order, "code": check.code, "reason": check.reason, "text": dropped_text(state, faction_id, order, check)})
	var passed := {}
	for order in surviving:
		if not (order is SiegeOrder):
			continue
		var check := _army_gone(state, view, faction_id, order, check_order(state, faction_id, order, kept + passed.keys(), view))
		if check.is_empty():
			passed[order] = true
		else:
			dropped.append({"order": order, "code": check.code, "reason": check.reason,
				"text": dropped_text(state, faction_id, order, check)})
	if not passed.is_empty():
		kept = surviving.filter(func(o): return kept.has(o) or passed.has(o))
	return {"kept": kept, "dropped": dropped}


## 12-30 (the led march): the marches in `orders` nobody leads any more: an army without a commander whose ruler's own march is gone or goes
## elsewhere. [] in every game without the rule.
static func unled_marches(board: GameState, faction_id: String, orders: Array) -> Array:
	if not OfficerRules.led_march_on(board):
		return []
	var ride := _ruler_march(board, faction_id, orders, null)
	return orders.filter(func(o):
		if not (o is MoveOrder):
			return false
		var a := board.find_army(o.army_id)
		return a != null and a.owner == faction_id and OfficerRules.needs_leader(board, a) and not ride.any(func(r): return r.to == o.to))


## The march of `faction_id`'s ruler in `orders` as [order], unless it is `but`; [] when there is none.
static func _ruler_march(board: GameState, faction_id: String, orders: Array, but) -> Array:
	var ruler := RulerRules.ruler_army(board, faction_id)
	return [] if ruler == null else orders.filter(func(o): return o is MoveOrder and o.army_id == ruler.id and o != but).slice(0, 1)


## ARM-1: when `check` refused `order` because an army it names isn't on the board (code "unknown_army"), says why in
## the muster's terms: the army is gone because your musters left it empty, or it was to be formed by a muster that is no
## longer in the plan. Any other result, and a game with no musters, comes back as it was.
static func _army_gone(state: GameState, board: GameState, faction_id: String, order, check: Dictionary) -> Dictionary:
	if check.is_empty() or String(check.get("code", "")) != "unknown_army":
		return check
	var ids := []
	if order is MoveOrder or order is CastOrder:
		ids = [order.army_id]
	elif order is SiegeOrder:
		ids = [order.army_id, order.with_army]
	for id in ids:
		var why := gone_reason(state, board, faction_id, String(id))
		if not why.is_empty():
			return {"code": "army_gone", "reason": why}
	return check


## Why army `army_id` is not on `board` when the plan expects it, in plain words; "" when it is there, or when it is
## simply an army this game never had. `state` is the start of the turn.
static func gone_reason(state: GameState, board: GameState, faction_id: String, army_id: String) -> String:
	if army_id.is_empty() or board.find_army(army_id) != null:
		return ""
	var name := TurnReportText.army_name(state, army_id, faction_id)
	if state.find_army(army_id) != null:
		return "%s is not there after your musters: they leave it with no one in it." % RulerRules._cap(name)
	if TurnReportText.faction_of(army_id) == faction_id and TurnReportText.army_number(army_id) >= int(state.next_army_ids.get(faction_id, 1)):
		return "%s doesn't exist now: the muster that was to form it is no longer in your plan." % RulerRules._cap(name)
	return ""


## The plain line for an order removed by a re-check: what it was, then why. "Road move to Westwatch
## removed: you no longer have King's Roads."
static func dropped_text(state: GameState, faction_id: String, order, check: Dictionary) -> String:
	var why := String(check.get("reason", ""))
	if String(check.get("code", "")) == "no_kings_roads":
		why = "you no longer have %s." % RulerRules.mandate_name(RulerRules.KINGS_ROADS)
	return "%s removed: %s" % [short_text(state, faction_id, order), why]


## An order in a few words, for lists of removed orders: "Road move to Westwatch", "Move to Highcrag",
## "Recruit Knights at Crownkeep", "Recruit Tuskers with the Ninth Fang", "Sacrifice for Royal Armories".
static func short_text(state: GameState, faction_id: String, order) -> String:
	if order is MoveOrder:
		var to := TurnResolver._province_name(state, order.to)
		if order.is_road_move():
			return "Road move to %s through %s" % [to, TurnResolver._province_name(state, order.via)]
		return "Move to %s" % to
	if order is RecruitOrder:
		var unit := TurnResolver._unit_type_name(state, order.unit_type_id)
		if order.is_with_ruler():
			var who := RulerRules.current_name(state, faction_id)
			return "Recruit %s with %s" % [unit, who if not who.is_empty() else "your ruler"]
		var f := state.find_faction(faction_id)
		if state.sieges and not order.at.is_empty():  # M3c: a recruit at a fort
			return "Recruit %s at %s" % [unit, TurnResolver._province_name(state, order.at)]
		return "Recruit %s at %s" % [unit, TurnResolver._province_name(state, f.capital) if f else "your capital"]
	if order is FortifyOrder:  # M3c
		return "Fortify %s" % TurnResolver._province_name(state, order.province)
	if order is WaxOrder:  # 12-31
		var army := state.find_army(order.army_id)
		var at := TurnResolver._province_name(state, order.province if order.action == WaxOrder.SNUFF else (army.location if army != null else ""))
		return {WaxOrder.CARRY: "Carry the dead home from %s", WaxOrder.RAISE: "Raise the dead at %s", WaxOrder.PILLAR: "Raise a pillar at %s",
			WaxOrder.SNUFF: "Snuff the Wake at %s"}.get(order.action, "An unknown order at %s") % at
	if order is RiteOrder:  # 12-23
		return "Begin %s" % RiteRules.rite_name(faction_id)
	if order is RaidOrder:  # 12-30
		return "Raid on %s from %s" % [TurnResolver._province_name(state, order.to), TurnResolver._province_name(state, order.from)]
	if order is DefendOrder:  # 12-22
		return "Raise defense at %s" % TurnResolver._province_name(state, order.province)
	if order is SiegeOrder:  # M3c
		if order.is_storm():
			return "Storm of %s" % TurnResolver._province_name(state, order.province)
		var army := state.find_army(order.army_id)
		return "Sally by %s" % (TurnResolver._army_name(state, army) if army else "an army that is not on the map")
	if order is SacrificeOrder:
		return "Sacrifice for %s" % RulerRules.mandate_name(order.mandate_id)
	if order is ResearchOrder:
		return "Research %s" % AscensionRules.node_name(order.node_id) if order.queue.is_empty() \
			else "Research %s, then %s" % [AscensionRules.node_name(order.node_id), AscensionRules.queue_names(order.queue)]
	if order is CastOrder:  # M5-5
		var where := " on %s" % TurnResolver._province_name(state, order.target) if not order.target.is_empty() else ""
		return "Cast %s%s" % [MagicRules.spell_name(order.ritual), where]
	if order is SpellbookOrder:  # M5-5
		return "Battle spellbook"
	if order is MusterOrder:  # ARM-1
		return MusterRules.short_text(state, faction_id, order)
	return "An unknown order"


## The plain reasons of the malformed musters in `orders` ({faction id: [orders]}), in faction id order: [] when there are
## none. A record holding one fails to load (GameSession.replay and from_record), never skips it (ARM-1 §1).
static func malformed_musters(orders: Dictionary) -> Array:
	var out := []
	var fids: Array = orders.keys()
	fids.sort()
	for fid in fids:
		var list = orders[fid]
		if not (list is Array):
			continue
		for i in list.size():
			if list[i] is MusterOrder and not list[i].malformed.is_empty():
				out.append("Order %d for '%s' is a malformed muster order: %s." % [i + 1, fid, list[i].malformed])
	return out


## Serializable form of all orders, for saved replays.
func to_dict() -> Dictionary:
	var out := {}
	for fid in _orders:
		var list := []
		for o in _orders[fid]:
			list.append(o.to_dict())
		out[fid] = list
	return out


## Rebuilds an orders_by_faction dictionary from to_dict() output. Unknown order types, a faction's
## orders that are not a list and an order that is not a group of named values (#49) are reported in
## plain language (to `errors` when it is an Array, otherwise push_error) and skipped.
static func orders_from_dict(data: Dictionary, errors = null) -> Dictionary:
	var out := {}
	for fid in data:
		var list := []
		var given = data[fid]
		if given != null and Serial.check(given, TYPE_ARRAY, errors, "the orders for '%s'" % fid):
			for i in given.size():
				if not Serial.check(given[i], TYPE_DICTIONARY, errors, "order %d for '%s'" % [i + 1, fid]):
					continue
				var order = order_from_dict(given[i], errors)
				if order != null:
					list.append(order)
		out[str(fid)] = list
	return out


## Old records without "via" or "at" load as M1 orders (design/M2_RULER.md §9). A sacrifice is
## {"type": "sacrifice", "mandate": id} (M2-6), a research order {"type": "research", "node": id} (M4-1). A muster
## (ARM-1) is read STRICTLY (MusterOrder.parse): one that is malformed is reported and returned as a MusterOrder with
## `malformed` set, so orders_from_dict keeps it and a loader can fail on it (has_malformed_muster).
static func order_from_dict(data: Dictionary, errors = null):
	match str(data.get("type", "")):
		"move":
			return MoveOrder.new(str(data.get("army", "")), str(data.get("to", "")), str(data.get("via", "")))
		"recruit":
			return RecruitOrder.new(str(data.get("unit_type", "")), str(data.get("at", "")), str(data.get("into", "")))
		"sacrifice":
			return SacrificeOrder.new(str(data.get("mandate", "")))
		"research":
			var research := ResearchOrder.new(str(data.get("node", "")), bool(data.get("auto", false)))
			if data.get("then") is Array:  # 12-22: the queue behind the target
				research.sets_queue = true
				research.queue = Serial.to_string_array(data.get("then"))
			return research
		"fortify":  # M3c
			return FortifyOrder.new(str(data.get("province", "")))
		"raid":  # 12-30: a den's raid
			return RaidOrder.new(str(data.get("from", "")), str(data.get("to", "")))
		"defend":  # 12-22: province defense
			return DefendOrder.new(str(data.get("province", "")))
		"wax":  # 12-31: the wax economy
			return WaxOrder.new(str(data.get("action", "")), str(data.get("army", "")), str(data.get("province", "")))
		"rite":  # 12-23: the Ascension
			return RiteOrder.new()
		"siege":  # M3c
			var action := str(data.get("action", ""))
			var target := str(data.get("province", "")) if action == SiegeOrder.STORM else str(data.get("army", ""))
			return SiegeOrder.new(action, target, str(data.get("with", "")))
		"cast":  # M5-5; "size" only for Call the Pack; CW-5: "target_army" only for a one-army ritual that names its army
			return CastOrder.new(str(data.get("ritual", "")), str(data.get("army", "")), str(data.get("target", "")),
				str(data.get("pay", CastOrder.GOLD)), Serial.to_int(data.get("size", 0)), str(data.get("target_army", "")))
		"spellbook":  # M5-5
			return SpellbookOrder.new(Serial.to_string_array(data.get("order", [])), Serial.to_string_array(data.get("off", [])))
		"muster":  # ARM-1 (design/ARM1_SPLIT_MERGE.md §1): STRICT, unlike the lenient parsers above
			var parsed := MusterOrder.parse(data)
			if not String(parsed.problem).is_empty():
				# Never skipped: the malformed order comes back (MusterOrder.malformed) so the load can fail on it.
				var why := "A muster order is malformed: %s." % parsed.problem
				if errors is Array:
					errors.append(why)
				else:
					push_error(why)
			return parsed.order
	var msg := "Unknown order type '%s'. Orders are 'move', 'recruit', 'sacrifice' and 'research'." % str(data.get("type", ""))
	if errors is Array:
		errors.append(msg)
	else:
		push_error(msg)
	return null


## Removes the faction's queued research order, if any, before `order` replaces it (one per turn, §2.2; in a game of two tracks
## one for the research and one for the Oath, each replacing its own kind).
## Returns what it removed, as last_dropped() reports it.
func _replace_research(state: GameState, faction_id: String, order: ResearchOrder) -> Array:
	var out := []
	var kept := []
	for o in _orders.get(faction_id, []):
		if o is ResearchOrder and DeepResearch.paid_by_deeds(state, faction_id, o.node_id) == DeepResearch.paid_by_deeds(state, faction_id, order.node_id):
			out.append({"order": o, "code": "replaced", "reason": "you chose %s instead." % AscensionRules.node_name(order.node_id),
				"text": "%s replaced: you chose %s instead." % [short_text(state, faction_id, o), AscensionRules.node_name(order.node_id)]})
		else:
			kept.append(o)
	_orders[faction_id] = kept
	return out


## M5-5: removes the faction's queued spellbook order, if any, before a new one replaces it (one per turn).
func _replace_spellbook(state: GameState, faction_id: String) -> Array:
	var out := []
	var kept := []
	for o in _orders.get(faction_id, []):
		if o is SpellbookOrder:
			out.append({"order": o, "code": "replaced", "reason": "you set it again.",
				"text": "%s replaced: you set it again." % short_text(state, faction_id, o)})
		else:
			kept.append(o)
	_orders[faction_id] = kept
	return out


## Newcomer round 1 (a Siege Ram refused only after End turn, its carrier having marched out): prices the faction's recruits again
## with every queued march, wherever it stands in the list, and drops the siege engines nothing would carry, with the rules' reason,
## as the recruitment phase would refuse them. Returns what it dropped, as last_dropped() reports it.
func _recheck_engines(state: GameState, faction_id: String) -> Array:
	var all: Array = _orders.get(faction_id, [])
	var paid := all.filter(func(o): return o is RecruitOrder or o is FortifyOrder or o is DefendOrder)
	if paid.is_empty() or not state.sieges:
		return []
	var board := RulerRules.state_after_orders(state, faction_id, all)
	var priced: Array = TurnResolver.price_recruits(board, faction_id, paid, null, MagicRules.queued_gold(board, faction_id, all),
		TurnResolver.marches_of(all)).results
	var dropped := []
	for r in priced:
		if not bool(r.ok) and String(r.get("code", "")) == "engine_no_army":
			dropped.append({"order": r.order, "code": r.code, "reason": r.reason,
				"text": dropped_text(state, faction_id, r.order, {"code": r.code, "reason": r.reason})})
	if not dropped.is_empty():
		_orders[faction_id] = all.filter(func(o): return not dropped.any(func(d): return d.order == o))
	return dropped


## Whether the faction has a storm or sally queued (M3c).
func _has_siege_orders(faction_id: String) -> bool:
	for o in _orders.get(faction_id, []):
		if o is SiegeOrder:
			return true
	return false


## M3c: checks the faction's storms and sallies again against its other queued orders (they keep their place)
## and drops those that no longer pass. Returns what it dropped, as last_dropped() reports it.
func _recheck_sieges(state: GameState, faction_id: String) -> Array:
	var view := RulerRules.state_after_orders(state, faction_id, _orders[faction_id])
	var others: Array = _orders[faction_id].filter(func(o): return not (o is SiegeOrder))
	var passed := []
	var dropped := []
	for order in _orders[faction_id]:
		if not (order is SiegeOrder):
			continue
		var check := check_order(state, faction_id, order, others + passed, view)
		if check.is_empty():
			passed.append(order)
		else:
			dropped.append({"order": order, "code": check.code, "reason": check.reason,
				"text": dropped_text(state, faction_id, order, check)})
	_orders[faction_id] = _orders[faction_id].filter(func(o): return not (o is SiegeOrder) or passed.has(o))
	return dropped


## Replaces the faction's orders with what recheck() keeps and returns what it dropped.
func _recheck(state: GameState, faction_id: String) -> Array:
	if not _orders.has(faction_id):
		return []
	var result := recheck(state, faction_id, _orders[faction_id])
	_orders[faction_id] = result.kept
	return result.dropped
