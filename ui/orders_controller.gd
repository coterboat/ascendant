class_name OrdersController
extends RefCounted
## The orders UI's side of issue #6: the orders of the faction at the controls.
## Holds no rules math. Whether an order is allowed comes from OrderBook.submit (the resolver's own
## checks, with their plain-language reasons) and every forecast number comes from Forecast.
## Only reads the GameState, never changes it.
##
## Two modes:
##   standalone      (map preview, tests) the orders live in this controller's own OrderBook.
##   session-backed  (the game screen, #7) pass a GameSession: the orders live in the session's books,
##                   the single source of truth, so they survive map rebuilds and resolve with the
##                   turn. orders() is empty unless `faction_id` is the session's current player, so
##                   one player's orders can never show up on another player's map.
##
## Sacrifice (M2-6, design/M2_RULER.md §2.4): the sacrifice phase resolves first, so every forecast here
## reads view_state(), the start-of-turn state with the queued Sacrifice order applied (the same copy
## OrderBook checks against). Cancelling an order checks the others again; last_removed() names the ones
## that no longer pass, with the reason.
##
## Forts and sieges (M3c S-3, #101; design/M3C_SIEGES.md §9), only in a game with sieges: Fortify orders
## (queue_fortify, fortify_preview), the storm of a fort (set_storm) and per-army sallies (set_sally), each
## checked by OrderBook with the rules' reasons before it is offered (storm_check, sally_check); recruits at any
## fort you own (queue_recruit(type, at), recruit_places() for the "Recruit at" picker); and a move into a fort
## previewed and listed as what it will be: a siege ("Besiege", with "Storm now"), a relief (whose garrison comes
## out to join it: queue_move ties a sally to it for every garrison army but the ruler's), or an empty fort taken.
## Recruits and Fortify orders share one gold pool (paid_orders). Every number comes from SiegeRules, Forecast
## and Breakdown; odds come through FortView.siege_odds, S-2's seam.

## Shown instead of battle odds when no enemy army is in the destination (M1 has no fog of war).
const NO_ENEMY_TEXT := "No enemy army there now; enemies may still move in."

var state: GameState
var faction_id := ""
## M5-2, fog of war (design/M5_MAGIC_FOG.md §2.10): in a fog game `state` is this faction's view, and the forecasts say
## so (Forecast.view_odds): the short line with two odds and its guesses (ⓘ), or "no odds" out of sight. The map sets
## the viewer's memory and intel (GameSession.memory, intel) here, for "last seen" and a known kept power.
var fog_memory := {}
var fog_intel := {}
var book := OrderBook.new()
var session: GameSession = null
var _odds_cache := {}  # "army ids>province" -> move_odds() result; the state never changes under us
var _view: GameState = null  # view_state() for the plan in _view_key
var _view_key := ""  # plan_key(): the queued sacrifice and musters _view was built for
var _view_of: GameState = null  # the state _view was built from
## ARM-1: the partner Merge all and Swap commanders work with, per army ({army id: partner id}), kept for the card's rebuilds.
var muster_partners := {}
var _removed: Array = []  # texts of the orders the last queue or cancel removed (M2-6)
## M3c: the garrison armies the last queue_move sent out to join its relief (tied sallies), by id.
var last_relief: Array = []


func _init(p_state: GameState = null, p_faction_id: String = "", p_session: GameSession = null) -> void:
	state = p_state
	faction_id = p_faction_id
	session = p_session


## Queues a move. A province two steps away that King's Roads reach is ordered as a road move through
## the first legal province by id (move_order_for). Returns "" when accepted, otherwise the rules' reason
## it was refused.
## M3c: a move into your own besieged fort is a relief, and the garrison comes out to join it (§3.6, §9.2):
## a sally tied to the relief is queued for every garrison army but the ruler's (last_relief names them), and a
## sally ticked before the relief is tied to it. Since ticket 15 the whole garrison comes out beside a relief
## anyway (SiegeRules.next_battle), so these sallies are kept but change nothing.
func queue_move(army_id: String, to_province: String) -> String:
	last_relief = []
	var merged := merge_refusal(army_id)
	if not merged.is_empty():
		return merged
	var garrison := relief_garrison(army_id, to_province)
	var why := ""
	if OfficerRules.led_march_on(view_state()):
		why = _queue_led(army_id, to_province)  # 12-30: the ruler and the army they lead march on one click, from either card
	else:
		why = _queue(move_order_for(army_id, to_province))
		if why.is_empty():
			_ruler_rides_with(army_id, to_province)  # 12-22: the ruler marches with the army it leads
	if not why.is_empty() or garrison.is_empty():
		return why
	var removed := _removed.duplicate()
	for a in garrison:
		var i := sally_index(a.id)
		if i >= 0 and String(orders()[i].with_army).is_empty():
			cancel(i)  # a sally ticked before the relief now goes out with it, and stays in if the relief never comes
			removed.append_array(_removed)
		elif a.ruler != null or i >= 0:
			continue
		if _queue(SiegeOrder.sally(a.id, army_id)).is_empty():
			last_relief.append(a.id)
		removed.append_array(_removed)
	_removed = removed
	return ""


## 12-22 (OfficerRules.ruler_led): when `army_id` is the army this faction's ruler leads and the ruler has no march of its own yet,
## the ruler is given the same march, as its own order (cancel it to send the army on alone). `ruler_rode` names the ruler's army
## when that happened, for the card's line; "" otherwise. Marching the ruler's own army never moves the army it leads.
var ruler_rode := ""


## 12-30, the led march (docs/cloud-run-1230-ledmarch.md): which army marches with the ruler, as picked on the ruler's card: an army's id,
## ALONE, or "" for the usual one, the first there without a commander. Only for the turn it was picked in; it orders nothing by itself.
const ALONE := "alone"
var ruler_pick := ""
var _pick_turn := -1


func pick_company(id: String) -> void:
	ruler_pick = id
	_pick_turn = state.current_turn if state != null else -1


## Whether the player picked that the ruler marches alone this turn.
func pick_is_alone() -> bool:
	return state != null and _pick_turn == state.current_turn and ruler_pick == ALONE


## The armies of yours standing with your ruler that could march with them, those without a commander first: [Army], [] in a game without
## the led march.
func company_choices() -> Array:
	var view := view_state()
	if not OfficerRules.led_march_on(view):
		return []
	var ruler := RulerRules.ruler_army(view, faction_id)
	if ruler == null:
		return []
	var here: Array = TurnResolver._sorted_armies(view).filter(func(a): return a.owner == faction_id and a.ruler == null and a.location == ruler.location \
		and not a.units.is_empty())
	return here.filter(func(a): return a.commander == null) + here.filter(func(a): return a.commander != null)


## The id of the army that marches when your ruler does, or "": the picked one while it stands with them, else the first without a commander.
func company() -> String:
	var here := company_choices()
	if here.is_empty():
		return ""
	if _pick_turn == state.current_turn:
		if ruler_pick == ALONE:
			return ""
		if here.any(func(a): return a.id == ruler_pick):
			return ruler_pick
	return here[0].id if here[0].commander == null else ""


## Who marches with `army_id` on one click, or "": the ruler's company for the ruler; the ruler for an army only they can lead, and for the
## army picked as their company.
func companion(army_id: String) -> String:
	var view := view_state()
	var army := view.find_army(army_id) if view != null else null
	var ruler := RulerRules.ruler_army(view, faction_id) if army != null else null
	if ruler == null or army.owner != faction_id or not OfficerRules.led_march_on(view):
		return ""
	if ruler.id == army_id:
		return company()
	if ruler.location != army.location:
		return ""
	return ruler.id if OfficerRules.needs_leader(view, army) or company() == army_id else ""


## The army whose queued march goes with that of `army_id` (one of the two is the ruler's), or "": what a cancel takes back together.
func marching_with(army_id: String) -> String:
	var view := view_state()
	var to := march_target(army_id)
	if to.is_empty() or not OfficerRules.led_march_on(view):
		return ""
	var ruler := RulerRules.ruler_army(view, faction_id)
	if ruler == null or march_target(ruler.id) != to:
		return ""
	var led := ""
	for a in company_choices():
		if march_target(a.id) == to and (OfficerRules.needs_leader(view, a) or a.id == company()):
			led = a.id
			break
	if army_id == ruler.id:
		return led
	return ruler.id if army_id == led else ""


## queue_move under the led march: the ruler's order goes first, as the army's is checked beside it, and the two go or stay together.
func _queue_led(army_id: String, to: String) -> String:
	ruler_rode = ""
	var with := companion(army_id)
	if not with.is_empty() and not march_target(with).is_empty():
		with = ""  # it has its order: the rules say whether the two go together
	var ruler := RulerRules.ruler_army(view_state(), faction_id)
	if with.is_empty() or ruler == null:
		return _queue(move_order_for(army_id, to))
	var led := with if ruler.id == army_id else army_id
	var why := _queue(move_order_for(ruler.id, to))
	if not why.is_empty():
		return why if ruler.id == army_id or OfficerRules.needs_leader(view_state(), view_state().find_army(led)) else _queue(move_order_for(led, to))
	var removed := _removed.duplicate()
	why = _queue(move_order_for(led, to))
	removed.append_array(_removed)
	if not why.is_empty():
		for i in orders().size():
			if orders()[i] is MoveOrder and orders()[i].army_id == ruler.id:
				_cancel(i)
				break
		_removed = removed
		return why
	ruler_rode = ruler.id
	_removed = removed
	return ""


## The id of the ruler's army that a click on `to` would send along with `army_id` (_ruler_rides_with), "" when none would: every forecast
## made before the click counts it. A fresh player of the first-game lane (12-24): "close 15/24" on hover and "likely win" once clicked.
func rider(army_id: String, to: String) -> String:
	if not march_target(army_id).is_empty():
		return ""  # ordered already: whoever rides has an order of its own
	var view := view_state()
	if OfficerRules.led_march_on(view):  # 12-30: from the ruler's card this is the army they lead
		var with := companion(army_id)
		return with if not with.is_empty() and march_target(with).is_empty() and bool(move_forecast(with, to).get("ok", false)) else ""
	var army := view.find_army(army_id) if view != null else null
	var ruler := OfficerRules.leading_ruler(view, army) if army != null else null
	if ruler == null or ruler.id == army_id or not march_target(ruler.id).is_empty() or not bool(move_forecast(ruler.id, to).get("ok", false)):
		return ""
	return ruler.id


## The moves a click on `to` with `army_id` selected would queue: its own and its rider's.
func click_moves(army_id: String, to: String) -> Array:
	var out: Array = [move_order_for(army_id, to)]
	var with := rider(army_id, to)
	if not with.is_empty():
		out.append(move_order_for(with, to))
	return out


func _ruler_rides_with(army_id: String, to_province: String) -> void:
	ruler_rode = ""
	var view := view_state()
	var army := view.find_army(army_id) if view != null else null
	var ruler := OfficerRules.leading_ruler(view, army) if army != null else null
	if ruler == null:
		return
	for o in orders():
		if o is MoveOrder and o.army_id == ruler.id:
			return
	var removed := _removed.duplicate()
	if _queue(move_order_for(ruler.id, to_province)).is_empty():
		ruler_rode = ruler.id
	removed.append_array(_removed)
	_removed = removed


## Queues one recruit at the capital, or (M3c, a game with sieges) at the fort `at` names. Returns "" when
## accepted, otherwise the rules' reason.
func queue_recruit(unit_type_id: String, at: String = RecruitOrder.AT_CAPITAL) -> String:
	return _queue(RecruitOrder.new(unit_type_id, at))


## Queues one recruit with the ruler (Warband Muster: the unit appears where the Ninth Fang ends the
## turn). Returns "" when accepted, otherwise the rules' reason.
func queue_recruit_with_ruler(unit_type_id: String) -> String:
	return _queue(RecruitOrder.new(unit_type_id, RecruitOrder.AT_RULER))


## Queues a Sacrifice order (§2.4): the ruler gives up power for `mandate_id`. Returns "" when accepted,
## otherwise the rules' reason. Orders it makes fail are removed: see last_removed().
func queue_sacrifice(mandate_id: String) -> String:
	return _queue(SacrificeOrder.new(mandate_id))


## Queues a cast order (M5-6, design/M5_MAGIC_FOG.md §6.1): `army_id`'s caster casts `ritual` on `target`, paid in
## `pay` (gold, or blood under Tithe of Blood), with Call the Pack's `size`; CW-5: `target_army` the army of yours a one-army
## ritual lands on ("" for the rules' pick). Returns "" when accepted, otherwise the rules' reason. A move given to that army is
## removed (the army holds): see last_removed().
func queue_cast(ritual: String, army_id: String, target: String, pay: String = CastOrder.GOLD, size: int = 0, target_army: String = "") -> String:
	return _queue(CastOrder.new(ritual, army_id, target, pay, size, target_army))


## What the cast dialog offers `army_id` (M5-6): one row per ritual of the faction's schools it knows, and Far Sight in a fog
## game (§6.2: without fog it has nothing to show, so it is never offered), in the Magic tab's order:
## {"ritual", "name", "price" (words), "ok", "reason" (why not), "line" (where it can go), "targets" (legal province
## ids; [""] for a ritual with no target), "sizes" (Call the Pack's [least, most] wolves, else []), "blood" (whether it
## may be paid in blood: Tithe of Blood and a mage casting it)}.
func cast_options(army_id: String) -> Array:
	var out := []
	var view := view_state()
	var army: Army = view.find_army(army_id) if view != null else null
	if army == null or not MagicRules.has_magic(view) or army.owner != faction_id:
		return out
	var rituals := []
	for school in MagicRules.schools(faction_id):
		for nid in MagicRules.school_data(school).nodes:
			if MagicRules.is_ritual(String(nid)) and MagicRules.knows(view, faction_id, String(nid)):
				rituals.append(String(nid))  # the ones still to research are in the Magic tab
	if view.fog:
		rituals.append("far_sight")
	for rid in rituals:
		var sp := MagicRules.spell_data(rid)
		var targets := MagicRules.ritual_targets(view, faction_id, rid, army_id)
		var sizes: Array = MagicRules.pack_sizes(view, faction_id, army, rid) if MagicRules.is_pack(rid) else []
		var probe := String(targets[0]) if not targets.is_empty() else ("" if String(sp.target) == "none" else army.location)
		var caster := MagicRules.caster_for(view, faction_id, army, rid)
		var blood: bool = RulerRules.has_mandate(view, faction_id, MagicRules.TITHE_OF_BLOOD) and String(caster.get("kind", "")) == MagicRules.MAGE
		var check := OrderBook.check_order(state, faction_id, CastOrder.new(rid, army_id, probe, CastOrder.GOLD,
			int(sizes[0]) if not sizes.is_empty() else 0), orders())
		if not check.is_empty() and blood:
			var in_blood := OrderBook.check_order(state, faction_id, CastOrder.new(rid, army_id, probe, CastOrder.BLOOD,
				int(sizes[0]) if not sizes.is_empty() else 0), orders())
			if in_blood.is_empty():
				check = in_blood
		var names := targets.map(func(pid): return _province_name(String(pid)))
		var line := "Covers every battle." if String(sp.target) == "none" else "Can be cast on %s." % RulerRules._and_list(names)
		if names.size() > 4:
			line = "Can be cast on %d provinces in reach." % names.size()
		var price := MagicRules.price_words(rid)
		out.append({"ritual": rid, "name": MagicRules.spell_name(rid), "price": price, "ok": check.is_empty(),
			"reason": String(check.get("reason", "")), "line": line, "targets": targets, "sizes": sizes, "blood": blood})
	return out


## The cast dialog's forecast (MagicRules.forecast_ritual) for one choice, with this faction's queued orders.
func cast_preview(ritual: String, army_id: String, target: String, pay: String = CastOrder.GOLD, size: int = 0,
		target_army: String = "") -> Dictionary:
	var order := CastOrder.new(ritual, army_id, target, pay, size, target_army)
	var list := orders()
	list.append(order)
	return MagicRules.forecast_ritual(state, faction_id, order, list, Forecast.veiled_provinces(view_state(), faction_id))


## The queued Sacrifice order, or null.
func queued_sacrifice() -> SacrificeOrder:
	return RulerRules.queued_sacrifice(orders())


## The state this faction's orders and forecasts read: the start-of-turn state, or a copy with the
## queued Sacrifice order applied (RulerRules.state_after_orders), because the sacrifice phase resolves
## first. Never changes `state`.
func view_state() -> GameState:
	if state == null:
		return state
	var list := orders()
	var key := plan_key(list)
	if key.is_empty():
		return state
	# ARM-1 (design/ARM1_SPLIT_MERGE.md §3): a queued muster projects the board too, and any change to the sacrifice or the
	# musters (queue, replace, remove, cancel) gives another key, so the board is rebuilt exactly when the plan changed
	# (it used to be cached by the sacrifice's mandate alone).
	if _view == null or _view_key != key or not is_same(_view_of, state):
		_view = RulerRules.state_after_orders(state, faction_id, list)
		_view_key = key
		_view_of = state
	return _view


## Queues a muster (ARM-1): a split, a transfer, a merge or a swap of commanders between two armies of yours in one
## province. Returns "" when accepted, otherwise the rules' reason. Orders it makes fail are removed: see last_removed().
func queue_muster(order: MusterOrder) -> String:
	return _queue(order)


## The board the muster at `index` applies to: the state with the queued sacrifice and the musters before it applied (the
## sacrifice phase runs first, then the musters in the order given).
func muster_board_before(index: int) -> GameState:
	var prior := []
	var list := orders()
	for i in list.size():
		if list[i] is SacrificeOrder or (list[i] is MusterOrder and i < index):
			prior.append(list[i])
	return RulerRules.state_after_orders(state, faction_id, prior)


## The id of the army the muster at `index` forms (a split into a new army), or "". The order itself names none: the next number
## the faction hands out on the board before it.
func muster_forms(index: int) -> String:
	var list := orders()
	if index < 0 or index >= list.size() or not (list[index] is MusterOrder) or not list[index].is_new_army():
		return ""
	return String(muster_board_before(index).peek_army_ids(faction_id, 1)[0])


## What the projected board depends on in `list`: the queued sacrifice and the musters, in order, as text; "" when the list
## holds neither (the board is then the state itself).
static func plan_key(list: Array) -> String:
	var parts := []
	var sac := RulerRules.queued_sacrifice(list)
	if sac != null:
		parts.append(sac.mandate_id)
	for o in list:
		if o is MusterOrder:
			parts.append(JSON.stringify(o.to_dict()))
	return "|".join(parts)


## Every mandate on this faction's list for the sacrifice dialog (Forecast.sacrifice_options).
func sacrifice_options() -> Array:
	return Forecast.sacrifice_options(state, faction_id, orders())


## The sacrifice dialog's before → after preview for `mandate_id` (Forecast.sacrifice), with this
## faction's other queued orders.
func sacrifice_preview(mandate_id: String) -> Dictionary:
	return Forecast.sacrifice(state, faction_id, mandate_id, orders())


## Plain lines for the orders the last queue or cancel removed because they no longer pass ("Road move to
## Westwatch removed: you no longer have King's Roads."); [] when none were.
func last_removed() -> Array:
	return _removed.duplicate()


## The order a click on `to` gives `army_id`: a one-step move to a neighbour, or, for a province further
## away, a road move through the first legal province by id when King's Roads allow one (§2.3).
## Anything else stays a one-step move, which the rules then refuse with their reason.
func move_order_for(army_id: String, to: String) -> MoveOrder:
	var army: Army = view_state().find_army(army_id) if state else null  # ARM-1: an army a queued muster forms is on the view
	var here: Province = state.find_province(army.location) if army else null
	if here != null and not here.neighbors.has(to):
		var vias := RulerRules.road_vias(view_state(), faction_id, army_id, to)
		if not vias.is_empty():
			return MoveOrder.new(army_id, to, vias[0])
	return MoveOrder.new(army_id, to)


## The provinces two steps away that `army_id` can reach by the King's Roads this turn, {province id:
## [legal vias, sorted]}: the map draws them as road destinations. Empty when the army is not yours,
## already has a move, or your faction has no King's Roads.
func road_destinations(army_id: String) -> Dictionary:
	var army: Army = view_state().find_army(army_id) if state else null
	if army == null or army.owner != faction_id:
		return {}
	for o in orders():
		if o is MoveOrder and o.army_id == army_id:
			return {}
	return RulerRules.road_destinations(view_state(), faction_id, army_id)


## Every legal way through for the queued road move at `index` ([] for any other order).
func road_vias_at(index: int) -> Array:
	var list := orders()
	if index < 0 or index >= list.size() or not (list[index] is MoveOrder) or not list[index].is_road_move():
		return []
	return RulerRules.road_vias(view_state(), faction_id, list[index].army_id, list[index].to)


## Sends the queued road move at `index` through the next legal province instead (the player's other
## choice, §2.3). The order is given again, so it moves to the end of the list, but it keeps its number (ticket 01). "" or the reason.
func change_via(index: int) -> String:
	var vias := road_vias_at(index)
	if vias.size() < 2:
		return "This road move has only one way through."
	var o: MoveOrder = orders()[index]
	var next: String = vias[(vias.find(o.via) + 1) % vias.size()]
	var number := number_of(index)
	var ruler := RulerRules.ruler_army(view_state(), faction_id)
	var beside: MoveOrder = null  # 12-30: the march of the army the ruler leads, which goes when the ruler's does
	if ruler != null and ruler.id == o.army_id:
		for x in orders():
			if x is MoveOrder and x.army_id == marching_with(ruler.id):
				beside = x
	var beside_number := number_of(orders().find(beside)) if beside != null else 0
	var why := _cancel(index)
	if not why.is_empty():
		return why
	why = _queue(MoveOrder.new(o.army_id, o.to, next))
	if why.is_empty() and beside != null and march_target(beside.army_id).is_empty() and _queue(beside).is_empty():
		_keep_number(orders().size() - 2, number)
		_keep_number(orders().size() - 1, beside_number)
	elif why.is_empty():  # ticket 01: the same order to the player, so it keeps its number
		_keep_number(orders().size() - 1, number)
	return why


func _keep_number(index: int, number: int) -> void:
	if session != null:
		session.keep_order_number(index, number)
	else:
		book.keep_number(faction_id, index, number)


## Withdraws the order at `index` (as listed by orders()). Returns "" or why it could not. The other
## orders are checked again: cancelling a sacrifice removes the orders that relied on it (last_removed()).
## 12-30, the led march: the marches of the ruler and the army they lead are taken back together.
func cancel(index: int) -> String:
	var list := orders()
	var o = list[index] if index >= 0 and index < list.size() else null
	var with := marching_with(o.army_id) if o is MoveOrder else ""
	var why := _cancel(index)
	if with.is_empty() or not why.is_empty() or march_target(with).is_empty():
		return why
	var removed := _removed.duplicate()
	list = orders()
	for i in list.size():
		if list[i] is MoveOrder and list[i].army_id == with:
			if _cancel(i).is_empty():
				removed.append("%s's march to %s: they were going together." % [RulerRules._cap(TurnReportText.army_name(view_state(), with, faction_id)), _province_name(list[i].to)])
			break
	_removed = removed + _removed
	return why


func _cancel(index: int) -> String:
	_removed = []
	if session != null:
		var why := _not_my_turn()
		if not why.is_empty():
			return why
		why = session.cancel_order(index)
		_removed = session.removed_orders()
		return why
	_removed = book.cancel(state, faction_id, index).map(func(d): return String(d.text))
	return ""


func orders() -> Array:
	if session != null:
		return session.current_orders() if session.current_player() == faction_id else []
	return book.orders_for(faction_id)


func recruit_orders() -> Array:
	var out := []
	for o in orders():
		if o is RecruitOrder:
			out.append(o)
	return out


# --- numbering (UX-4, design/UX_WAR_TABLE.md §3.4; ticket 01) ---------------------------------------------------
# The placed orders (march, recruit, fortify, storm or siege, ritual, and ARM-1's musters) are numbered on the board and in the
# tray; the realm orders (research, spellbook, mandate) are not. Ticket 01: a number is given when the order is (one more than the
# highest number then held) and STAYS for the turn (OrderBook.number_of): cancelling an order leaves its number as a gap
# (number_gaps) and every other order keeps its own; a road move sent another way (change_via) keeps its number too. Nothing here
# is saved, and nothing here changes an order. (§3.4 as approved says numbers re-flow: the owner's amendment is pending.)

## Whether `order` is a placed order: it has a place on the board and a number. The realm orders (one per turn, no place) are not.
static func is_placed(order) -> bool:
	return OrderBook.is_placed(order)


## The indexes (into `list`) of the placed orders, in list order.
static func placed_in(list: Array) -> Array:
	var out := []
	for i in list.size():
		if is_placed(list[i]):
			out.append(i)
	return out


## The indexes (into `list`) of the realm orders, in list order.
static func realm_in(list: Array) -> Array:
	var out := []
	for i in list.size():
		if not is_placed(list[i]):
			out.append(i)
	return out


## The indexes (into orders()) of the placed orders, by their numbers (lowest first).
func placed_indices() -> Array:
	var out := placed_in(orders())
	var numbers := {}
	for i in out:
		numbers[i] = number_of(int(i))
	out.sort_custom(func(a, b): return int(numbers[a]) < int(numbers[b]) if int(numbers[a]) != int(numbers[b]) else int(a) < int(b))
	return out


## The indexes (into orders()) of the realm orders.
func realm_indices() -> Array:
	return realm_in(orders())


## How many placed orders are queued.
func placed_count() -> int:
	return placed_in(orders()).size()


## The number of the order at `index`: the one it was given, kept for the turn. 0 for a realm order or an index that is no order.
func number_of(index: int) -> int:
	if session != null:
		return session.order_number(index) if session.current_player() == faction_id else 0
	var list := book.orders_for(faction_id)
	return book.number_of(faction_id, list[index]) if index >= 0 and index < list.size() else 0


## The index (into orders()) of the order numbered `number`, or -1 when there is none (a gap, or past the highest).
func index_of_number(number: int) -> int:
	if number < 1:
		return -1
	var list := orders()
	for i in list.size():
		if number_of(i) == number:
			return i
	return -1


## The numbers of orders given this turn and cancelled since, below the highest number still held: the gaps the tray shows.
func number_gaps() -> Array:
	if session != null:
		return session.order_number_gaps() if session.current_player() == faction_id else []
	return book.number_gaps(faction_id)


## The orders paid from gold in the recruitment phase, in the order given: recruits and (M3c) Fortify orders.
func paid_orders() -> Array:
	return orders().filter(func(o): return o is RecruitOrder or o is FortifyOrder or o is DefendOrder)


## Where army `id` goes when the turn ends, by your queued musters: {"army": the army it ends up in, on the board the card reads,
## "number": the tray number of the order that takes it there}, or {} when no muster of yours empties it. (The rules refuse a muster
## into an army a muster already emptied, so one hop is the whole story; the loop just stops on anything stranger.)
func merged_into(id: String) -> Dictionary:
	var marks := OrderMarks.marks(self)
	var list := orders()
	var at := id
	var number := 0
	for _hop in list.size():
		var next := ""
		for i in list.size():
			var o = list[i]
			if o is MusterOrder and o.from_army == at and o.kind != MusterOrder.SWAP and not String(o.to_army).is_empty():
				next = o.to_army
				for m: Dictionary in marks:
					if int(m.index) == i:
						number = int(m.number)
				break
		if next.is_empty() or next == id:
			break
		at = next
		if view_state().find_army(at) != null:
			return {"army": at, "number": number}
	return {}


## Newcomer round 13 (t15): what cancelling the order at `index` undoes beyond itself, in plain words, so the order's card can say it before
## the click and the status line after it; "" when nothing. A merge: the army merged in stays apart, and a march of the army it joins
## goes without it ("If you cancel this merge, the Crown's 3rd (22 fighters) stays at Crownkeep: the Crown's 6th marches to Goldmead
## without them (order 2)."). Any order the cancel would also take back (OrderBook.recheck, as cancel() runs it) is named too. `done`:
## the words for after the cancel ("Merge cancelled: ...").
func cancel_warning(index: int, done: bool = false) -> String:
	var list := orders()
	if index < 0 or index >= list.size():
		return ""
	var o = list[index]
	var parts := []
	if o is MusterOrder and o.kind == MusterOrder.MERGE:
		var from := state.find_army(o.from_army)
		var from_name := TurnReportText.army_name(state, o.from_army, faction_id)
		var into := TurnReportText.army_name(state, o.to_army, faction_id)
		var where := state.find_province(from.location).name if from != null and state.find_province(from.location) != null else "where it stands"
		var who := "%s (%d fighters)" % [from_name, Forecast.fighters_of(from)] if from != null else from_name
		var march := ""
		for i in list.size():
			if list[i] is MoveOrder and list[i].army_id == o.to_army:
				var dest := state.find_province(list[i].to)
				march = "%s marches to %s without them%s" % [into, dest.name if dest != null else list[i].to, "" if done else " (order %d)" % number_of(i)]
		var what := "%s stays at %s: %s" % [who, where, march] if not march.is_empty() else "%s stays a separate army at %s, beside %s" % [who, where, into]
		parts.append(("Merge cancelled: %s." if done else "If you cancel this merge, %s.") % what)
	var rest := list.duplicate()
	rest.remove_at(index)
	var dropped: Array = OrderBook.recheck(state, faction_id, rest).dropped
	var with := marching_with(o.army_id) if o is MoveOrder and not done else ""
	if not with.is_empty():  # 12-30: the ruler and the army they lead go together, and are taken back together
		return "%s march together: this takes back both." % RulerRules._cap(RulerRules._and_list([TurnReportText.army_name(state, o.army_id, faction_id), TurnReportText.army_name(state, with, faction_id)]))
	if not dropped.is_empty() and not done:  # after the cancel, the status line names them already (_removed_text)
		parts.append("It would also take back: %s" % " ".join(dropped.map(func(d): return String(d.text))))
	return " ".join(parts)


## Newcomer round 2: a merge is an order, and the army it empties can't march that turn; nothing said so (the rules' own refusal reads
## "There is no such army on the map"). The refusal of a march for an army a queued merge of yours empties, or "" for any other army.
func merge_refusal(army_id: String) -> String:
	if view_state() == null or view_state().find_army(army_id) != null:
		return ""
	var into := merged_into(army_id)
	if into.is_empty():
		return ""
	var name := TurnReportText.army_name(view_state(), String(into.army), faction_id)
	return "%s is part of %s now (order %d merged them), so it has no march of its own. March %s, which takes everyone with it, or cancel order %d to keep them apart." % [
		RulerRules._cap(TurnReportText.army_name(state, army_id, faction_id)), name, int(into.number), name, int(into.number)]


## Forecast for a move that is not queued yet (catches a second move for the same army). A province
## two steps away is forecast as the road move a click would order.
func move_forecast(army_id: String, to: String) -> Dictionary:
	var merged := merge_refusal(army_id)
	if not merged.is_empty():
		return {"ok": false, "code": "merged", "reason": merged, "text": merged}
	return Forecast.move(view_state(), faction_id, move_order_for(army_id, to), orders())


## Battle odds for moving `army_id` to `to`, counting every army you have already ordered there.
## Returns {"enemy_present", "odds" (Forecast.battle_odds result, {} when no enemy is there),
## "line" (verdict and main reasons, for the forecast line), "text" (the full odds text, for tooltips)}.
func move_odds(army_id: String, to: String) -> Dictionary:
	return _odds_for([army_id], to)


func _odds_for(first: Array, to: String) -> Dictionary:
	var ids := first.duplicate()
	for id in first:  # each of them brings whoever rides with it (12-30: and not only the first)
		var with := rider(String(id), to) if id == first[0] or OfficerRules.led_march_on(view_state()) else ""
		if not with.is_empty() and not ids.has(with):
			ids.append(with)
	for o in orders():
		if o is MoveOrder and o.to == to and not ids.has(o.army_id):
			ids.append(o.army_id)
	ids.sort()
	var view := view_state()
	var key := "%s>%s|%s" % [",".join(ids), to, _view_key if view != state else ""]
	if _odds_cache.has(key):
		return _odds_cache[key]
	# Forecast.battle_odds checks for enemy armies there itself (M1 has no fog: all are visible). A queued
	# sacrifice counts: its mandate fights in this turn's battles.
	if Forecast.is_fog_view(view):
		_odds_cache[key] = _fog_odds(view, ids, to)  # M5-2: odds against what you can see
		return _odds_cache[key]
	var odds := Forecast.battle_odds(view, faction_id, ids, to)
	var out := {"enemy_present": false, "odds": {}, "line": NO_ENEMY_TEXT, "text": NO_ENEMY_TEXT}
	if odds.get("ok", false):
		var line := "Odds: %s." % Forecast.odds_text(odds)  # newcomer round 2: the one odds format
		line += Forecast.more_reasons(odds)  # newcomer round 5: the main reason of a likely loss is in odds_text, said once
		var text := String(odds.text)
		var spells := Forecast.spells_forecast(view, faction_id, ids, to)  # M5-8 (§11.2): the spells each side will cast, and what is skipped
		if bool(spells.ok):
			line += " " + String(spells.text)
			text += " " + String(spells.text)
		out = {"enemy_present": true, "odds": odds, "line": line, "text": text, "spells": spells}
	_odds_cache[key] = out
	return out


## Where `army_id` is ordered to march, or "".
func march_target(army_id: String) -> String:
	for o in orders():
		if o is MoveOrder and o.army_id == army_id:
			return o.to
	return ""


## The other armies standing with `army_id` that could march to `to` too this turn: yours, with no order yet, never your ruler's.
func stack_beside(army_id: String, to: String) -> Array:
	var view := view_state()
	var me := view.find_army(army_id)
	if me == null:
		return []
	var busy := {}
	for o in orders():
		if "army_id" in o:
			busy[o.army_id] = true
	var out: Array = view.armies.filter(func(a): return a.owner == faction_id and a.location == me.location and a.id != army_id and not busy.has(a.id) \
		and a.ruler == null and bool(move_forecast(a.id, to).get("ok", false))).map(func(a): return a.id)
	if OfficerRules.led_march_on(view):  # 12-30: the ruler leads one army without a commander: the one that goes with this march, or the first
		var taken := army_id == company() or me.ruler != null or OfficerRules.needs_leader(view, me)
		var one := company() if out.has(company()) else ""
		for id in out.duplicate():
			if OfficerRules.needs_leader(view, view.find_army(id)):
				if taken or (not one.is_empty() and id != one):
					out.erase(id)
				one = id if one.is_empty() and not taken else one
	return out


## The odds at `to` if they all came with `army_id`: {"count" (those others), "odds"}, or {} when there is none or nobody to fight. Newcomer
## round 17 (t7): the first of four armies read "likely loss 0/24", all four together 24 of 24, and nothing said so before the last was ordered.
func joint_odds(army_id: String, to: String) -> Dictionary:
	var others := stack_beside(army_id, to)
	if others.is_empty():
		return {}
	var info := _odds_for([army_id] + others, to)
	return {"count": others.size(), "odds": info.get("odds", {})} if bool(info.get("enemy_present", false)) else {}


## M5-2: move_odds in a fog game (§2.10): the forecast's short line ("Odds against what you can see: 58% (close), 41% if
## they are at the top of the range ⓘ", or "You can't see ... No odds."), with its guesses in "text" for the tooltip.
func _fog_odds(view: GameState, ids: Array, to: String) -> Dictionary:
	var vo := Forecast.view_odds(view, faction_id, ids, to, fog_memory, fog_intel)
	if bool(vo.get("no_odds", false)):
		return {"enemy_present": false, "odds": vo, "line": String(vo.short), "text": "%s %s" % [String(vo.short), RulesCodex.text("view_odds")], "fog": true}
	if not bool(vo.get("ok", false)):
		return {"enemy_present": false, "odds": {}, "line": NO_ENEMY_TEXT, "text": NO_ENEMY_TEXT, "fog": true}
	var line := String(vo.short)
	if not vo.reasons.is_empty():
		line += " Main reasons: %s." % "; ".join(vo.reasons)
	var text := "%s %s %s: %s %s" % [String(vo.short), String(vo.text), Forecast.INFO, " ".join(vo.assumptions), RulesCodex.text("view_odds")]
	var spells := Forecast.spells_forecast(view, faction_id, ids, to)  # M5-8: a rival's unknown spells are assumed, and it says so
	if bool(spells.ok):
		line += " " + String(spells.text)
		text += " " + String(spells.text)
	return {"enemy_present": true, "odds": vo, "line": line, "text": text, "fog": true, "spells": spells}


## Newcomer round 2 (t15): the march glance for a relief of the besieged capital said "likely loss" while the paragraph on the same
## destination said "close": the paragraph fought the relief with the garrison that a click sends out to join it, the glance without
## it. THE battle forecast of a march of `army_id` to `to`, before the click, as the click would order it: every place that forecasts
## that march (the glance, the paragraph, the order line once queued) reads its odds here. {"kind": "fight" | "storm" (a march onto
## walls besieges; this is Storm now's battle) | "breach" | "relief" | "" (no battle), "odds" (battle_odds' shape, {} for none),
## "ruler" (a ruler of yours fights in it)}.
func march_odds(army_id: String, to: String) -> Dictionary:
	var kind := siege_kind(army_id, to)
	var view := view_state()
	var with_move: Array = orders() + click_moves(army_id, to)
	var odds := {}
	var out_kind := kind
	match kind:
		"besiege":
			out_kind = "storm"
			odds = FortView.siege_odds("storm", view, faction_id, to, with_move)
		"breach":
			odds = FortView.siege_odds("breach", view, faction_id, to, with_move)
		"relief":
			odds = FortView.siege_odds("relief", view, faction_id, to, relief_click_orders(army_id, to))
		"empty", "own":
			out_kind = ""
		_:
			var info := move_odds(army_id, to)
			odds = info.get("odds", {}) if bool(info.get("enemy_present", false)) else {}
			out_kind = "fight" if not odds.is_empty() else ""
	if not bool(odds.get("ok", false)) or not odds.has("label"):
		odds = {}
	var out := {"kind": out_kind if not odds.is_empty() else "", "odds": odds, "ruler": ruler_fights(army_id, to, out_kind), "border": {}, "border_ruler": false}
	if kind == "besiege":
		# Newcomer round 3 (t13, t14): no battle at the walls, but the army inside may march out toward you, and you meet on the border.
		out.border = border_odds(army_id, to)
		out.border_ruler = not out.border.is_empty() and border_armies(army_id, to).any(func(a): return a.ruler != null)
	return out


## Newcomer round 3 (t13, t14): "Blackwood: besiege, no battle this turn", and the army inside marched out toward the player; the two met
## on the border and the player lost two armies and the ruler. The odds of that border battle (Forecast.border_odds: nobody defends, no
## terrain, no walls) for a march of `army_id` to `to`, with your other one-step marches from the same province to the same place, against
## every army there you can see that could march toward you. {} for a road move (it never meets anyone on a border) or when nobody there
## could march out. march_odds carries it for a siege; the glance, the paragraph and the order line all read it there.
func border_odds(army_id: String, to: String) -> Dictionary:
	var view := view_state()
	var ours := border_armies(army_id, to)
	if ours.is_empty() or Forecast.border_rivals(view, faction_id, to).is_empty():
		return {}
	var ids: Array = ours.map(func(a): return a.id)
	ids.sort()
	var key := "border|%s>%s|%s" % [",".join(ids), to, _view_key if view != state else ""]
	if _odds_cache.has(key):
		return _odds_cache[key]
	var odds := Forecast.border_odds(view, faction_id, ids, ours[0].location, to)
	if not bool(odds.get("ok", false)) or not odds.has("label"):
		odds = {}
	_odds_cache[key] = odds
	return odds


## Newcomer round 6 (t29, t23): the rival armies next door to `to` that could march in this turn too, fought as if they all came, beside
## `army_id` and your other marches there (Forecast.arrival_odds, on your view: only what you see or remember). {} when nobody could come.
## Cached per board like the other odds. The glance and the paragraph read it; resolution never does.
func arrival_odds(army_id: String, to: String) -> Dictionary:
	var view := view_state()
	if view == null or Forecast.arrivals(view, faction_id, to).is_empty():
		return {}
	var ids := [army_id]
	var with := rider(army_id, to)
	if not with.is_empty():
		ids.append(with)
	for o in orders():
		if o is MoveOrder and o.to == to and not ids.has(o.army_id):
			ids.append(o.army_id)
	ids.sort()
	var key := "arrive|%s>%s|%s" % [",".join(ids), to, _view_key if view != state else ""]
	if _odds_cache.has(key):
		return _odds_cache[key]
	var odds := Forecast.arrival_odds(view, faction_id, ids, to)
	if not bool(odds.get("ok", false)) or (not bool(odds.get("safe", false)) and not odds.has("label")):
		odds = {}
	# Players, round 4 (Candlewake, t9): two armies marched on "likely win 24/24" and all 13 fell. With the neighbours the shown numbers still
	# won (20 of 24), so nothing was said; at the most that was glimpsed they lost. That is tested too, and when it turns the verdict it is the
	# one shown, with its count ("top_count").
	if not odds.is_empty() and Forecast.is_fog_view(view) and not Forecast.loss_risky(odds):
		var most := view
		for pid in [to] + Forecast.arrivals(view, faction_id, to).map(func(a): return a.location):
			most = Forecast.top_of_range(most, faction_id, String(pid))
		var top := Forecast.arrival_odds(most, faction_id, ids, to)
		if bool(top.get("ok", false)) and top.has("label") and Forecast.loss_risky(top):
			var n := 0
			for a in Forecast.arrivals(most, faction_id, to):
				n += Forecast.fighters_of(a)
			for a in most.armies:
				n += Forecast.fighters_of(a) if a.location == to and a.owner != faction_id and String(a.seen.get("level", "")) != FogData.MEMORY else 0
			top["top_count"] = n
			odds = top
	_odds_cache[key] = odds
	return odds


## The paragraph's sentence for arrival_odds ("Next door, ... could march into Redfallow this turn too. If they all came ..."), or "".
func arrival_text(army_id: String, to: String) -> String:
	var odds := arrival_odds(army_id, to)
	return "" if odds.is_empty() else Forecast.arrivals_text(view_state(), faction_id, to, odds)


## Your armies that would meet the rivals of `to` on the border if they marched out: `army_id` and every other army of yours queued to march
## from the same province into `to` in one step. [] for a road move.
func border_armies(army_id: String, to: String) -> Array:
	var view := view_state()
	var army: Army = view.find_army(army_id) if view != null else null
	if army == null or not move_order_for(army_id, to).via.is_empty():
		return []
	var out := [army]
	var with := view.find_army(rider(army_id, to))
	if with != null:
		out.append(with)
	for o in orders():
		if o is MoveOrder and o.to == to and o.via.is_empty() and o.army_id != army_id:
			var a := view.find_army(o.army_id)
			if a != null and a.location == army.location and not out.has(a):
				out.append(a)
	return out


## The paragraph's and the order line's sentence for the border battle of a siege march (border_odds, march_odds' "border"): "If the Clans' 7th marches out toward you
## instead, you meet on the border, where nobody gets walls or ground: likely loss · won 0 of 24 test battles." and what a loss costs.
## "" when nobody there could march toward you.
func border_text(army_id: String, to: String) -> String:
	var odds := border_odds(army_id, to)  # march_odds' own "border" (cached), read directly so a queued order line doesn't count its move twice
	if odds.is_empty():
		return ""
	var view := view_state()
	var rivals := Forecast.border_rivals(view, faction_id, to)
	var names := RulerRules._and_list(rivals.map(func(a): return TurnReportText.army_name(view, a.id, a.owner)))
	var text := "If %s %s out toward you instead, you meet on the border, where nobody gets walls or ground: %s." % [
		names, "marches" if rivals.size() == 1 else "march", Forecast.odds_text(odds)]
	if Forecast.loss_risky(odds):
		text += " " + Forecast.LOSS_WARNING
		if border_armies(army_id, to).any(func(a): return a.ruler != null):
			text += " " + Forecast.ruler_loss_text(view, faction_id)
	return text


## The orders a click relieving `to` with `army_id` would leave queued (queue_move's): the move, and a sally tied to it for every garrison
## army with no move but the ruler's, a sally ticked before the relief among them.
func relief_click_orders(army_id: String, to: String) -> Array:
	var list: Array = orders() + click_moves(army_id, to)
	for a in relief_garrison(army_id, to):
		var i := sally_index(a.id)
		if (i >= 0 and String(orders()[i].with_army).is_empty()) or (i < 0 and a.ruler == null):
			list.append(SiegeOrder.sally(a.id, army_id))
	return list


## Whether a ruler of yours fights in the battle a march of `army_id` to `to` brings (`kind` as march_odds'): the marching army, another
## march there, or, at a fort you storm or attack through the breach, your armies already there.
func ruler_fights(army_id: String, to: String, kind: String) -> bool:
	var view := view_state()
	var ids := [army_id, rider(army_id, to)]
	for o in orders():
		if o is MoveOrder and o.to == to:
			ids.append(o.army_id)
	if kind in ["storm", "breach"]:
		for a in view.armies:
			if a.owner == faction_id and a.location == to:
				ids.append(a.id)
	for id in ids:
		var a := view.find_army(String(id))
		if a != null and a.ruler != null:
			return true
	return false


## What clicking `to` with `army_id` selected would do, before the click (the map's hover preview):
## {"ok", "text"}. When the move is allowed, the text has the arrival forecast and the battle odds.
func move_preview(army_id: String, to: String) -> Dictionary:
	var f := move_forecast(army_id, to)
	if not f.ok:
		return {"ok": false, "text": "This move can't be ordered: %s" % f.reason}
	var siege := siege_move_text(army_id, to, orders(), false)  # M3c: a move into a fort says what it will be
	var others := arrival_text(army_id, to)  # newcomer round 6: who else could get there this turn
	# Newcomer round 16: when rivals who could come make it anything but a likely win, that is said first, as the card's glance does.
	var worst_first := not others.is_empty() and Forecast.loss_risky(arrival_odds(army_id, to))
	if not siege.is_empty():
		return {"ok": true, "text": siege if others.is_empty() else ("%s %s" % ([others, siege] if worst_first else [siege, others]))}
	var odds := move_odds(army_id, to)
	var line := String(odds.line)
	if bool(odds.get("enemy_present", false)) and Forecast.loss_risky(odds.get("odds", {})):
		line += " " + Forecast.LOSS_WARNING  # newcomer round 1: say what a loss costs before the march, not after
		if ruler_fights(army_id, to, "fight"):
			line += " " + Forecast.ruler_loss_text(view_state(), faction_id)  # newcomer round 2: the ruler is in it
	var said := String(f.text)
	if not others.is_empty():
		var p := view_state().find_province(to)
		said = said.replace("%s is undefended:" % p.name, "Nobody holds %s now:" % p.name)  # newcomer round 6: empty now is not safe
	var text := "Click to order this move. %s %s" % [said, line]
	return {"ok": true, "text": text if others.is_empty() else ("%s %s" % ([others, text] if worst_first else [text, others]))}


## Gold after the queued recruits and the income forecast. Your queued moves count for Royal Court,
## which pays where the King ends the turn.
func gold_after_recruits() -> Dictionary:
	# M5-6: gold-paid rituals queued are paid first (the rituals phase), so recruits are priced from what they leave.
	return Forecast.gold_after_recruits(view_state(), faction_id, paid_orders(), orders(),
		MagicRules.queued_gold(view_state(), faction_id, orders()))


## Playtest note 7 (12-22, the owner: "It's also not clear when or how much health a unit is going to get back from waiting its turn ...
## it'll show green, showing where that bar would be the next turn"): the healing forecast for this faction's armies with the orders as
## they stand, MendRules.forecast's own result (every source: rest, a province rule, Mending Light, the ruler's, blessings, curses,
## guttering), worked out once per change of orders and looked up by the cards. {} for an army that is not this faction's.
var _mend_key := "?"
var _mend := {}


func mend_forecast() -> Dictionary:
	if state == null or state.find_faction(faction_id) == null:
		return {}
	var key := "%d|%d|%s" % [state.get_instance_id(), state.current_turn, str(orders())]
	if key != _mend_key:
		_mend_key = key
		_mend = MendRules.forecast(state, faction_id, orders())
	return _mend


## An army's healing in a few words, for a list or a plate: {"total": hit points it gains by next turn (negative: loses), "text": "+15 hp
## next turn" | "-3 hp next turn" | "no healing" (somebody is hurt and nothing mends) | "" (nobody is hurt, or it fights this turn so
## nothing honest can be said), "why": the forecast's own sentence}.
func mend_glance(army_id: String) -> Dictionary:
	var e := mend_entry(army_id)
	if e.is_empty():
		return {"total": 0, "text": "", "why": ""}
	var hurt: bool = (e.fighters as Array).any(func(f): return int(f.before) < int(f.max))
	var total := int(e.total)
	var text := ""
	if bool(e.battle):
		text = ""
	elif total > 0:
		text = "+%d hp next turn" % total
	elif total < 0:
		text = "%d hp next turn" % total
	elif hurt:
		text = "no healing"
	return {"total": 0 if bool(e.battle) else total, "text": text, "why": String(e.why)}


func mend_entry(army_id: String) -> Dictionary:
	return mend_forecast().get(army_id, {})


## Playtest note 8 (12-22: "the gold is not updating ... it looks like I still have 47 gold"): the one figure of what is left to spend,
## for the realm plaque, the recruit rows and a refusal's arithmetic; the Plan's foot reads the same forecast (gold_after_recruits).
## {"treasury": the gold you hold, "queued": what your queued recruits, forts and gold-paid rituals take, "left": treasury - queued}.
func spendable() -> Dictionary:
	if state == null or state.find_faction(faction_id) == null:
		return {"treasury": 0, "queued": 0, "left": 0}
	var g := gold_after_recruits()
	return {"treasury": int(g.gold_now), "queued": int(g.gold_now) - int(g.gold_after), "left": int(g.gold_after)}


## "47 − 40 queued = 7 left", or "7 left" when nothing is queued: a refusal's sum (MapScreen), a greyed recruit row's hover.
func spendable_sum() -> String:
	var g := spendable()
	if int(g.queued) <= 0:
		return "%d left" % int(g.left)
	return "%d − %d queued = %d left" % [int(g.treasury), int(g.queued), int(g.left)]


## The price of one unit, the same the recruitment phase charges (Muster Grounds included).
func recruit_cost(unit_type_id: String) -> int:
	return Forecast.recruit_cost(view_state(), faction_id, unit_type_id)


## "16 gold (20 - Muster Grounds 4)", or "20 gold" when no mandate changes the price.
func price_text(unit_type_id: String) -> String:
	var f := state.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id, state) if f else null
	return RulerRules.price_text(view_state(), faction_id, ut) if ut else ""


## The roster this faction can recruit from at its capital.
func recruitable_types() -> Array:
	var f := state.find_faction(faction_id)
	return f.unit_types.duplicate() if f else []


## The Warband Muster part of the recruit panel (§1.4): {"ok", "army_id", "province", "ruler", "limit",
## "used", "left", "text"} for this faction. "ok" is false when its ruler can't recruit in the field
## (another ruler, no rulers, or not on the map).
func ruler_recruit_info() -> Dictionary:
	var view := view_state()
	var limit := RulerRules.field_recruit_limit(view, faction_id)
	var army := RulerRules.ruler_army(view, faction_id)
	if limit <= 0 or army == null:
		return {"ok": false}
	var used := 0
	for o in orders():
		if o is RecruitOrder and o.is_with_ruler():
			used += 1
	var name := RulerRules.current_name(view, faction_id)
	var f := view.find_faction(faction_id)
	var where := view.find_province(army.location)
	var text := "%s can recruit %d regular %s per turn (Warband Muster at ability rank %d), at the usual prices. They gather at %s, where %s starts this turn, and join your armies there at the end of the turn, even if %s marches on; if you no longer own %s then, or %s has fallen, they are cancelled and cost nothing. %s." % [
		RulerRules._cap(name), limit, "unit" if limit == 1 else "units", RulerRules.ability_rank(f.kept_power),
		where.name if where else "off the map", name, name, where.name if where else "it", name,
		"A commander can be hired here too, and counts as one of them (%s)" % LeaderRules.title(f.ruler_type) if LeaderRules.hires_in_field(view, faction_id)  # 12-31
			else "Commanders come only from %s" % ("a keep or a citadel" if view.sieges else "your capital")]
	return {"ok": true, "army_id": army.id, "province": army.location, "ruler": name, "limit": limit, "used": used,
		"left": maxi(0, limit - used), "text": text}


## The road rule of a legal road move of `army_id` to `to` through `via`, by name ("King's Roads" or "Forest
## Stride", M4-2), for the map's road destination marks.
func road_rule_name(army_id: String, to: String, via: String) -> String:
	return TurnResolver.road_rule_name(TurnResolver.road_rule(view_state(), faction_id, MoveOrder.new(army_id, to, via)))


## Every transformation's province rule forecast on the board (M4-2, §9.4), in faction id order:
## Forecast.province_rules for each faction with a rule now (your own counts a transformation your research
## completes this turn; a rival's never reads its private target), plus "faction".
func province_rule_forecasts() -> Array:
	var out := []
	if state == null or not AscensionRules.has_paths(state):
		return out
	var fids := []
	for f in state.factions:
		fids.append(f.id)
	fids.sort()
	for fid in fids:
		var pr := Forecast.province_rules(state, fid, orders() if fid == faction_id else [], faction_id)
		if pr.ok:
			pr["faction"] = fid
			out.append(pr)
	return out


## Every Sworn Vassals forecast on the board (§2.3), one per faction with the mandate, in faction id
## order: Forecast.vassal with this faction's queued moves (other armies hold), plus "faction".
func vassal_forecasts() -> Array:
	var out := []
	if state == null:
		return out
	var view := view_state()  # Sworn Vassals bought by a queued sacrifice joins this turn
	var fids := []
	for f in view.factions:
		if RulerRules.has_mandate(view, f.id, LeaderRules.vassal_mandate(view, f.id)):
			fids.append(f.id)
	fids.sort()
	for fid in fids:
		# Players, round 3 (two at one computer): the Clans saw a red flag for the Crown's vassal, on the wrong province at that, for it counts the
		# rival's armies where they stand now. In a game with fog a rival's plans are the rival's; without fog it is the board's own forecast.
		if fid != faction_id and Forecast.is_fog_view(view):
			continue
		var v := Forecast.vassal(view, fid, orders(), faction_id)
		v["faction"] = fid
		out.append(v)
	return out


## One plain-language line per queued order (names, never ids), with its forecast.
func order_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for i in orders().size():
		out.append(order_text(i))
	return out


func order_text(index: int) -> String:
	var list := orders()
	if index < 0 or index >= list.size():
		return ""
	var o = list[index]
	if o is MoveOrder:
		var f := _move_forecast_at(index)
		if f.ok:  # M3c: a move into a fort is listed as the siege, relief or capture it will be
			var others := list.duplicate()
			others.remove_at(index)
			var siege := siege_move_text(o.army_id, o.to, others, true, o)
			if not siege.is_empty():
				return siege
		return "%s %s" % [f.text, move_odds(o.army_id, o.to).line] if f.ok else f.reason
	if o is SacrificeOrder:
		return sacrifice_text(o)
	if o is MusterOrder:  # ARM-1: the sentence, on the board the musters before it leave
		return MusterRules.order_text(muster_board_before(index), faction_id, o)
	if o is FortifyOrder:  # M3c
		return fortify_text(index)
	if o is RiteOrder:  # 12-23
		return RiteRules.preview_text(state, faction_id)
	if o is DefendOrder:  # 12-22
		return defend_text(index)
	if o is WaxOrder:  # 12-31
		return WaxRules.order_text(view_state(), o)
	if o is RaidOrder:  # 12-30
		return String(raid_forecast(o.from, o.to).text)
	if o is SiegeOrder:  # M3c
		return siege_order_text(o)
	if o is ResearchOrder:  # M4-4: the research target, with its forecast (only its own player sees it)
		var fc := Forecast.research(state, faction_id, list)
		return "Research: %s" % String(fc.text) if fc.ok else "Not researched: %s" % String(fc.reason)
	if o is SpellbookOrder:  # M5-5: the battle spellbook, kept until changed
		return "Battle spellbook: %s. Your casters try the spells in this order each round, from this turn's battles on; it is kept until you change it." % MagicRules.spellbook_text(o.order, o.off)
	if o is CastOrder:  # M5-5; M5-6: with what it will do (its forecast; the tooltip has the rest)
		var army := view_state().find_army(o.army_id)  # ARM-1: it may be an army a queued muster forms
		var paid := "paid in blood" if o.pay == CastOrder.BLOOD else "%d gold" % int(MagicRules.price(view_state(), faction_id, o.ritual, o.size).gold)
		var at := "at" if String(MagicRules.spell_data(o.ritual).get("kind", "")) == "summon" else "on"
		var text := "Cast %s%s from your army at %s (%s). That army holds this turn." % [MagicRules.spell_name(o.ritual),
			" %s %s" % [at, _province_name(o.target)] if not o.target.is_empty() else "", _province_name(army.location) if army else "nowhere", paid]
		var fc := MagicRules.forecast_ritual(state, faction_id, o, list)
		return "%s %s" % [text, String(fc.get("effect_text", ""))] if fc.ok else text
	var r := _recruit_result_at(index)
	if not r.ok:
		return "Not recruited: %s" % r.reason
	if state.sieges and r.has("fort") and r.at != RecruitOrder.AT_RULER:  # M3c: at a fort, with its count
		var head := "Recruit %s at %s (%d of %d this turn) for %d gold, leaving %d gold." % [_unit_phrase(String(r.unit_type)),
			_province_name(String(r.province)), int(r.count), int(r.limit), int(r.cost), int(r.gold_after)]
		if bool(r.get("engine", false)):
			head += " It rides with an army of yours there and never fights."
		return head + _arrival_note(r)
	if r.at == RecruitOrder.AT_RULER:
		var name := RulerRules.current_name(state, faction_id)
		return "Recruit %s with %s for %d gold, leaving %d gold. It gathers at %s, where %s starts this turn, and joins your armies there at the end of the turn, if you still own %s then and %s stands; if not, it is cancelled and costs nothing." % [
			_unit_phrase(String(r.unit_type)), name, r.cost, r.gold_after, _province_name(r.province), name, _province_name(r.province), name] + _arrival_note(r)
	var text := "Recruit %s at %s for %d gold, leaving %d gold." % [_unit_phrase(String(r.unit_type)), _capital_name(), r.cost, r.gold_after]
	return text + _arrival_note(r)


## M4-2, Blood Levy (§9.4): " It arrives wounded, 11 of 14 hit points (Blood Levy ...)." for a recruit that
## arrives below its maximum (price_recruits' "hp"), "" otherwise, so other lines read as before.
func _arrival_note(r: Dictionary) -> String:
	if int(r.get("hp", 0)) >= int(r.get("max_hp", 0)):
		return ""
	var f := state.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, String(r.unit_type), state) if f else null
	return " " + AscensionRules.arrival_text(ut, int(r.hp), int(r.max_hp), AscensionRules.blood_levy_divisor(view_state(), faction_id)).replace("They arrive", "It arrives")


## Breakdown (rules/breakdown.gd shape) behind an order line's numbers, for its tooltip.
func order_breakdown(index: int) -> Dictionary:
	var o = orders()[index]
	if o is SacrificeOrder:
		var b := Breakdown.sacrifice_kept_power(state, faction_id, o.mandate_id)
		b.description = "%s %s %s" % [String(RulerRules.mandate_data(o.mandate_id).get("effect", "")),
			Forecast.mandate_now(view_state(), faction_id, o.mandate_id, orders()), RulesCodex.text("sacrifice")]
		return b
	if o is MusterOrder:  # ARM-1: the muster as the forecast says it (each army before and after), with the rule behind it
		var plan := orders()
		plan.remove_at(index)
		var fc := MusterForecast.of(state, faction_id, o, plan)
		var lines := []
		for row in fc.get("armies", []):
			lines.append(_line("Strength of %s after" % row.name, int(row.after.get("strength", 0)) if not row.after.is_empty() else 0, "was %d before" % int(row.before.get("strength", 0)) if not row.before.is_empty() else "it is a new army"))
		return _bd("Muster", "%s %s" % [String(fc.get("text", "")), RulesCodex.text("muster")], lines, "Armies you change", fc.get("armies", []).size())
	if o is MoveOrder:
		var f := _move_forecast_at(index)
		if not f.ok:
			return _bd("Move order", f.reason, [], "Arrives at the start of turn", 0)
		var odds := move_odds(o.army_id, o.to)
		var odds_desc: String = "%s %s" % [odds.text, RulesCodex.text("battle_odds")] if odds.enemy_present and not odds.get("fog", false) else odds.text
		var step := _line("Moving one province", 1, "armies move one neighboring province per turn")
		var rule := RulesCodex.text("move")
		if o.is_road_move() and TurnResolver.road_rule(view_state(), faction_id, o) == "forest_stride":
			step = _line("Moving two provinces by Forest Stride", 1, "a road move takes one turn, through a forest you own into another forest")
			rule = RulesCodex.text("forest_stride")
		elif o.is_road_move():
			step = _line("Moving two provinces by the King's Roads", 1, "a road move takes one turn, through land you own")
			rule = RulesCodex.text("road_move")
		if o.is_road_move():
			if road_vias_at(index).size() > 1:
				rule += " Another way through is open: use the button next to this order to change it."
		return _bd("Move forecast", "%s %s %s" % [f.text, odds_desc, rule],
			[_line("Turn now", state.current_turn + 1, "turns count from 1"), step],
			"Arrives at the start of turn", f.arrival_turn)
	if o is ResearchOrder:  # M4-4
		return Breakdown.research_progress(state, faction_id, orders())
	if o is FortifyOrder:  # M3c
		return fortify_breakdown(index)
	if o is RiteOrder:  # 12-23
		return _bd("Begin %s" % RiteRules.rite_name(faction_id), RiteRules.preview_text(state, faction_id), [], "Turns it takes", RiteRules.turns_needed(state))
	if o is DefendOrder:  # 12-22
		return defend_breakdown(index)
	if o is WaxOrder:  # 12-31
		var w := _bd(OrderBook.short_text(view_state(), faction_id, o), WaxRules.order_text(view_state(), o), [], "%s it costs" % WaxRules.money(state, faction_id).capitalize(), WaxRules.cost_of(state, o))
		w["codex"] = WaxRules.CODEX
		return w
	if o is RaidOrder:  # 12-30
		var b := _bd("Raid on %s" % _province_name(o.to), String(raid_forecast(o.from, o.to).text), [], "Gold if they win",
			0 if not _marching_to(o.to).is_empty() else int(DenRules.bite(state, faction_id, state.find_province(o.to)).gold))
		b["codex"] = DenRules.CODEX
		return b
	if o is SiegeOrder:  # M3c
		return siege_order_breakdown(o)
	if o is SpellbookOrder:  # M5-5: one line per spell switched on, in order
		var lines := []
		for sid in o.order:
			if not o.off.has(sid):
				lines.append(_line(MagicRules.spell_name(String(sid)), 1, "known" if MagicRules.knows(view_state(), faction_id, String(sid)) else "not researched yet"))
		return _bd("Battle spellbook", "%s %s" % [MagicRules.spellbook_text(o.order, o.off), RulesCodex.text("spellbook")], lines, "Spells switched on", lines.size())
	if o is CastOrder:  # M5-5: the ritual's price; M5-6: under the forecast
		var b := Breakdown.ritual_price(view_state(), faction_id, o.ritual, o.size)
		var fc := MagicRules.forecast_ritual(state, faction_id, o, orders())
		b.description = "%s %s" % [String(fc.get("text", "")), String(b.get("description", ""))]
		return b
	var r := _recruit_result_at(index)
	if not r.ok:
		return _bd("Recruit order", r.reason, [], "Gold spent", 0)
	var rules := RulesCodex.text("field_recruit" if r.at == RecruitOrder.AT_RULER else "recruit")
	return _bd("Recruit %s" % _unit_name(r.unit_type), "Recruits are paid in the order given. %s" % rules,
		[_line("Gold before this recruit", r.gold_after + r.cost, ""), _line("Cost", -r.cost, _price_note(r.unit_type))],
		"Gold left after this recruit", r.gold_after)


## Which kind of number an order line is, for its codex link (TooltipText.CODEX): a move into an
## enemy army links to the battle odds, a road move to road moves, any other move to moving, a recruit
## with the ruler to recruiting in the field, any other recruit to recruiting.
func order_codex_kind(index: int) -> String:
	var list := orders()
	if index < 0 or index >= list.size():
		return ""
	var o = list[index]
	if o is SacrificeOrder:
		return "sacrifice"
	if o is MusterOrder:  # ARM-1
		return MusterRules.CODEX
	if o is ResearchOrder:  # M4-4
		return "research_order"
	if o is SpellbookOrder:  # M5-5
		return "spellbook_order"
	if o is CastOrder:  # M5-5
		return "cast_order"
	if o is FortifyOrder:  # M3c
		return "fortify_order"
	if o is RiteOrder:  # 12-23
		return RiteRules.CODEX
	if o is DefendOrder:  # 12-22
		return "province_defense"
	if o is WaxOrder:  # 12-31
		return WaxRules.CODEX
	if o is RaidOrder:  # 12-30
		return DenRules.CODEX
	if o is SiegeOrder:  # M3c
		return "storm_order" if o.is_storm() else "sally_order"
	if o is MoveOrder:
		var kind := siege_kind(o.army_id, o.to)  # M3c: a siege, a relief, the breach or an empty fort
		if kind in ["besiege", "relief", "breach", "empty"]:
			return {"besiege": "siege_move", "relief": "relief", "breach": "breach", "empty": "empty_fort"}[kind]
		var odds := move_odds(o.army_id, o.to)
		if odds.get("fog", false) and (odds.enemy_present or bool(odds.odds.get("no_odds", false))):
			return "view_odds"  # M5-2: odds against what you can see
		if odds.enemy_present:
			return "move_odds"
		return "road_move" if o.is_road_move() else "move_order"
	if o is RecruitOrder and o.is_with_ruler():
		return "field_recruit"
	return "recruit"


func gold_breakdown() -> Dictionary:
	var g := gold_after_recruits()
	var lines := [_line("Gold now", g.gold_now, "")]
	if int(g.get("rituals", 0)) > 0:
		lines.append(_line("Queued rituals", -int(g.rituals), "paid first, in the rituals phase"))  # M5-6
	lines.append(_line("Queued recruits", -g.spent, ""))
	var title := "Gold after recruits and rituals" if int(g.get("rituals", 0)) > 0 else "Gold after recruits"
	return _bd(title, g.text, lines, title, g.gold_after)


## Tooltip numbers for a recruit button: what one more of this unit would leave you with. `at` is
## RecruitOrder.AT_RULER for the "Recruit with the Ninth Fang" buttons (Warband Muster).
## `refused`: the hover's head already says why it can't be recruited (RecruitSection.refused_tip), so the mage gate and a refused fort
## line are not said again in it (newcomer round 7, t10: "can be recruited once the Aurel Crown knows a spell" three times).
func recruit_breakdown(unit_type_id: String, at: String = RecruitOrder.AT_CAPITAL, refused: bool = false) -> Dictionary:
	var g := gold_after_recruits()
	var cost := recruit_cost(unit_type_id)
	var f := state.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id, state) if f else null
	# Newcomer rounds 1 and 2: this hover was half a screen (every stat explained, the recruiting rules for every faction). Now: the
	# breakdown, where it goes and whom it joins, the unit in one line, and what is special to this recruit; the rules are the codex's
	# (the hover's F1).
	var rules := ""
	var title := "Recruit %s" % _unit_name(unit_type_id)
	if at == RecruitOrder.AT_RULER:
		var info := ruler_recruit_info()
		rules = String(info.get("text", RulesCodex.text("field_recruit")))
		title = "Recruit %s with %s" % [_unit_name(unit_type_id), RulerRules.current_name(state, faction_id)]
	var unit_line := Breakdown.unit_type_short(ut) if ut != null and not SiegeRules.is_engine(ut) else ""
	if ut != null and not state.sieges and SiegeRules.is_engine(ut):
		unit_line = "%s: %s" % [ut.trait_id, ut.get_trait_desc()]
	var desc := "%s %s" % [unit_line, rules]
	if MagicRules.is_mage(ut) and not MagicRules.knows_a_spell(view_state(), faction_id) and not refused:  # M5-5: the mage gate
		desc = "%s %s" % [MagicRules.mage_gate_reason(view_state(), faction_id, ut), desc]
	if MagicRules.is_mage(ut):  # M5-8 (§11.2): the mage's card lists the spellbook in order, one line each
		desc = "%s\n\n%s" % [desc, MagicView.mage_card(view_state(), faction_id)]
	var rank_note := MagicView.recruit_note(view_state(), faction_id, unit_type_id, at, orders())  # M5-8: the second rank, with counts
	if not rank_note.is_empty():
		desc = "%s\n\n%s" % [desc, rank_note]
	var fc := Forecast.recruit(state, faction_id, unit_type_id, orders())  # M4-2: Blood Levy's wounded arrivals
	if fc.ok and int(fc.hp) < int(fc.max_hp):
		desc = "%s %s" % [fc.text, desc]
	if state.sieges and at != RecruitOrder.AT_RULER:  # M3c: the fort, its count, and the army it joins
		var at_fort := Forecast.recruit_at(state, faction_id, unit_type_id, at, orders())
		if not (refused and not bool(at_fort.ok)):
			desc = "%s %s" % [String(at_fort.text), desc]
	return _bd(title, desc.strip_edges(), [_line("Gold left after queued recruits", g.gold_after, ""),
		_line("Cost of one %s" % _unit_name(unit_type_id), -cost, _price_note(unit_type_id))],
		"Gold left if you recruit it", g.gold_after - cost)


# --- forts and sieges (M3c S-3, #101; design/M3C_SIEGES.md §9) -----------------------------------------

## What a move of `army_id` into `to` meets at a fort (§3.9, §9.2): "besiege" (an enemy fort with standing walls
## and a garrison inside), "breach" (its walls are down), "empty" (an enemy or neutral fort nobody holds),
## "relief" (your own besieged fort), "own" (your own fort, with no siege), or "" (no sieges, or no fort there, or a
## neutral fort held by the Free Holds: that is a battle in the open, forecast like any garrison's).
func siege_kind(army_id: String, to: String) -> String:
	var view := view_state()
	if view == null or not view.sieges:
		return ""
	var dest := view.find_province(to)
	var army := view.find_army(army_id)
	if dest == null or army == null or dest.fort_level <= 0 or army.location == to:
		return ""
	if dest.owner == faction_id:
		return "relief" if SiegeRules.siege_stands(view, to) else "own"
	if dest.owner.is_empty() and view.garrison_at(to) != null:
		return ""  # MVP-3 (#177): a neutral fort's Free Holds garrison fights you in the open: an ordinary move into a defended province
	if SiegeRules.garrison(view, to).is_empty():
		return "empty"
	return "breach" if dest.walls <= 0 else "besiege"


## The garrison armies that come out to join a relief of `to` by `army_id` (§3.6): your armies inside with no
## move queued, the ruler's included (the caller leaves it in). [] when the move is no relief, or the walls are
## down (the battle there then comes on its own).
func relief_garrison(army_id: String, to: String) -> Array:
	if siege_kind(army_id, to) != "relief" or view_state().find_province(to).walls <= 0:
		return []
	var moving := {}
	for o in orders():
		if o is MoveOrder:
			moving[o.army_id] = true
	return SiegeRules.garrison(view_state(), to).filter(func(a): return not moving.has(a.id) and a.id != army_id)


## The move preview (queued false) or the order line (queued true) of a move into a fort: Besiege with Storm now,
## a relief with the garrison coming out, the breach, an empty fort taken, or your own fort. "" for any other
## move. `others` are the faction's other orders (the move itself left out); `queued_move` is the queued order
## itself for an order line (a click's move for a preview).
func siege_move_text(army_id: String, to: String, others: Array, queued: bool, queued_move: MoveOrder = null) -> String:
	var kind := siege_kind(army_id, to)
	if kind.is_empty():
		return ""
	var view := view_state()
	var move: MoveOrder = queued_move if queued_move != null else move_order_for(army_id, to)
	var f := Forecast.move(view, faction_id, move, others)
	if not f.ok:
		return ""
	var arrive := _arrival_sentence(f)
	var p := view.find_province(to)
	var with_move: Array = others + ([move] if queued else click_moves(army_id, to))
	match kind:
		"besiege":
			var fc := FortView.siege_forecast(view, faction_id, to, with_move)  # with S-2's odds lines: they are on screen
			var storm_raw := FortView.siege_odds("storm", view, faction_id, to, with_move)
			var storm_odds := FortView.odds_text(storm_raw)
			if not storm_odds.is_empty() and Forecast.loss_risky(storm_raw):
				storm_odds += ". A lost storm destroys every army of yours there"  # newcomer round 1: the cost of a loss, before it
				if ruler_fights(army_id, to, "storm"):
					storm_odds += ". " + Forecast.ruler_loss_text(view, faction_id).trim_suffix(".")  # newcomer round 2
			var odds := ""  # the forecast's own lines carry the storm, the breach and a relief's odds
			if queued and storm_index(to) >= 0:
				var ruler := storm_armies(to).any(func(a): return a.ruler != null)
				return "Storm %s from the march: %s Every army of yours there attacks its garrison behind its walls (%d of %d: +%d defense)%s.%s" % [
					p.name, _decap(arrive), p.walls, SiegeRules.walls_max(p.fort_level), SiegeRules.walls_defense(p.walls),
					", your ruler's included" if ruler else "", " Odds: %s." % storm_odds if not storm_odds.is_empty() else ""]
			var joins := SiegeRules.besiegers(view, to).any(func(a): return a.owner == faction_id)
			var verb := "Join the siege of %s" % p.name if joins else "Besiege %s" % p.name
			var border := border_text(army_id, to)  # newcomer round 3: the army inside may march out and meet you on the border
			if not border.is_empty():
				odds = " " + border
			if queued:
				return "%s: %s %s To storm instead, tick Storm now under this order.%s" % [verb, _decap(arrive), String(fc.text), odds]
			return "Click to %s: no battle %sthis turn. %s %s To attack the walls this turn instead, click, then tick Storm now on the army's card.%s" % [
				verb.left(1).to_lower() + verb.substr(1), "at the walls " if not border.is_empty() else "", arrive, String(fc.text), odds]
		"breach":
			var fc2 := Forecast.siege(view, faction_id, to, with_move)
			var breach_odds := FortView.odds_text(FortView.siege_odds("breach", view, faction_id, to, with_move))
			return "%s %s %s%s" % ["Attack through the breach at %s:" % p.name if queued else "Click to attack through the breach at %s." % p.name,
				_decap(arrive) if queued else arrive, String(fc2.text), " Odds: %s." % breach_odds if not breach_odds.is_empty() else ""]
		"empty":
			var fc3 := Forecast.siege(view, faction_id, to, with_move)
			return "%s %s %s" % ["Take the fort at %s:" % p.name if queued else "Click to take the fort at %s." % p.name,
				_decap(arrive) if queued else arrive, String(fc3.text)]
		"relief":
			return _relief_text(army_id, to, arrive, with_move, queued)
	var own := "%s %s %s is your own fort: the army goes inside its walls. If an enemy army arrives there this turn too, you meet outside the walls, where nobody gets walls or ground." % [
		"Move to %s:" % p.name if queued else "Click to order this move.", _decap(arrive) if queued else arrive, p.name]
	if p.walls > 0 and not SiegeRules.garrison(view, to).is_empty():  # ticket 15: the garrison comes out beside you then
		own += " Your garrison comes out to fight beside you, keeping +%d cover; if you lose, the garrison that came out falls too." % FortData.COVER_DEFENSE
	return own


func _relief_text(army_id: String, to: String, arrive: String, with_move: Array, queued: bool) -> String:
	var view := view_state()
	var p := view.find_province(to)
	var lead := ("Relief for %s:" if queued else "Click to send relief to %s.") % p.name
	if queued:
		arrive = _decap(arrive)
	if p.walls <= 0:
		return "%s %s The walls are down, so the battle there comes this turn on its own, in the open: your army fights beside the garrison, whose fighters keep +%d cover; yours get none." % [
			lead, arrive, FortData.COVER_DEFENSE]
	var text := "%s %s It meets the siege lines outside the walls, in the open, where nobody gets walls or ground and the relief gets no cover." % [lead, arrive]
	# Ticket 15 (the owner's ruling, 2026-12-11): the whole garrison comes out to fight beside the relief, the ruler's army too,
	# whatever the Sally ticks say (SiegeRules.next_battle).
	var out := SiegeRules.garrison(view, to).filter(func(a): return a.id != army_id)
	if not out.is_empty():
		text += " Your garrison comes out with you, keeping +%d cover: %s. If you lose, the garrison that came out falls too; if the relief doesn't arrive, it stays inside." % [
			FortData.COVER_DEFENSE, RulerRules._and_list(out.map(func(a): return TurnReportText.army_name(view, a.id, a.owner)))]
	# A preview's odds count the sallies the click will tie to the relief: march_odds', the glance's own (newcomer round 2, t15).
	var odds := FortView.odds_text(FortView.siege_odds("relief", view, faction_id, to, with_move) if queued else march_odds(army_id, to).odds)
	if not odds.is_empty():
		text += " Odds: %s." % odds
	return text


## "The Crown's 3rd" -> "the Crown's 3rd", for a sentence that goes on after a colon.
static func _decap(text: String) -> String:
	return "t" + text.substr(1) if text.begins_with("The ") else text


## "the Crown's 3rd (Knights) moves from Westwatch to Stonegate and is there at the start of turn 3." from a
## move forecast, without what it says about the enemy there (the siege text says that instead).
static func _arrival_sentence(f: Dictionary) -> String:
	var marker := "at the start of turn %d." % int(f.get("arrival_turn", 0))
	var text := String(f.get("text", ""))
	var at := text.find(marker)
	return text.substr(0, at + marker.length()) if at >= 0 else text


## The fort a queued move at `index` besieges, so its order row offers Storm now; "" for any other order.
func storm_target(index: int) -> String:
	var list := orders()
	if index < 0 or index >= list.size() or not (list[index] is MoveOrder):
		return ""
	return list[index].to if siege_kind(list[index].army_id, list[index].to) == "besiege" else ""


## The index of the queued storm of `province_id`, or -1.
func storm_index(province_id: String) -> int:
	var list := orders()
	for i in list.size():
		if list[i] is SiegeOrder and list[i].is_storm() and list[i].province == province_id:
			return i
	return -1


## The index of `army_id`'s queued sally, or -1.
func sally_index(army_id: String) -> int:
	var list := orders()
	for i in list.size():
		if list[i] is SiegeOrder and list[i].is_sally() and list[i].army_id == army_id:
			return i
	return -1


## The queued relief move into `province_id` (an army of yours from outside), as its army id, or "".
func relief_into(province_id: String) -> String:
	for o in orders():
		if o is MoveOrder and o.to == province_id and siege_kind(o.army_id, province_id) == "relief":
			return o.army_id
	return ""


## Whether a storm of `province_id` would be accepted now: {} or the rules' {"code", "reason"} (OrderBook's).
func storm_check(province_id: String) -> Dictionary:
	if storm_index(province_id) >= 0:
		return {}
	return OrderBook.check_order(state, faction_id, SiegeOrder.storm(province_id), orders())


## Whether `army_id` could sally now (tied to a queued relief into its fort): {} or the rules' reason.
func sally_check(army_id: String) -> Dictionary:
	if sally_index(army_id) >= 0:
		return {}
	var a := view_state().find_army(army_id)
	var relief := relief_into(a.location) if a != null else ""
	return OrderBook.check_order(state, faction_id, SiegeOrder.sally(army_id, relief), orders())


## The Storm toggle: queues the storm of `province_id` (on) or cancels it. "" or the rules' reason.
func set_storm(province_id: String, on: bool) -> String:
	var i := storm_index(province_id)
	if on and i < 0:
		return _queue(SiegeOrder.storm(province_id))
	if not on and i >= 0:
		return cancel(i)
	return ""


## A Sally tick: queues `army_id`'s sally (tied to a queued relief into its fort, if any) or cancels it.
func set_sally(army_id: String, on: bool) -> String:
	var i := sally_index(army_id)
	if on and i < 0:
		var a := view_state().find_army(army_id)
		return _queue(SiegeOrder.sally(army_id, relief_into(a.location) if a != null else ""))
	if not on and i >= 0:
		return cancel(i)
	return ""


## Your armies that would storm `province_id` this turn: those there now and those marching in, in id order.
func storm_armies(province_id: String) -> Array:
	var out := []
	var coming := {}
	for o in orders():
		if o is MoveOrder and o.to == province_id:
			coming[o.army_id] = true
	for a in TurnResolver._sorted_armies(view_state()):  # the armies your queued musters leave
		if a.owner == faction_id and (a.location == province_id or coming.has(a.id)):
			out.append(a)
	return out


## Queues a Fortify order for `province_id`. "" or the rules' reason.
func queue_fortify(province_id: String) -> String:
	return _queue(FortifyOrder.new(province_id))


## 12-22 (province defense): queues a Defend order for `province_id`. "" or the rules' reason.
func queue_defend(province_id: String) -> String:
	return _queue(DefendOrder.new(province_id))


## 12-30 (dens): queues a raid from the den at `from` on `to`. "" or the rules' reason.
func queue_raid(from: String, to: String) -> String:
	return _queue(RaidOrder.new(from, to))


## 12-31 (the wax economy): queues a WaxOrder. "" or the rules' reason.
func queue_wax(action: String, army_id: String, province_id: String = "") -> String:
	return _queue(WaxOrder.new(action, army_id, province_id))


## Why that order can't be given now, or "" when it can.
func wax_reason(action: String, army_id: String, province_id: String = "") -> String:
	return String(WaxRules.check(view_state(), faction_id, WaxOrder.new(action, army_id, province_id), orders()).get("reason", ""))


## The index of the queued WaxOrder of `action` for that army or province, or -1.
func wax_index(action: String, army_id: String, province_id: String = "") -> int:
	var list := orders()
	for i in list.size():
		if list[i] is WaxOrder and list[i].action == action and list[i].army_id == army_id and list[i].province == province_id:
			return i
	return -1


## The index of the queued raid from the den at `from`, or -1.
func raid_index(from: String) -> int:
	var list := orders()
	for i in list.size():
		if list[i] is RaidOrder and list[i].from == from:
			return i
	return -1


## What a raid from the den at `from` on `to` would do, with your armies already ordered there (Forecast.raid).
func raid_forecast(from: String, to: String) -> Dictionary:
	return Forecast.raid(view_state(), faction_id, from, to, _marching_to(to))


func _marching_to(to: String) -> Array:
	return orders().filter(func(o): return o is MoveOrder and o.to == to).map(func(o): return o.army_id)


## 12-23 (the Ascension): queues the order to begin it. "" or the rules' reason.
func queue_rite() -> String:
	return _queue(RiteOrder.new())


## The index of the queued order to begin the Ascension, or -1.
func rite_index() -> int:
	var list := orders()
	for i in list.size():
		if list[i] is RiteOrder:
			return i
	return -1


## Why it can't be begun now, "" when it can.
func rite_reason() -> String:
	return String(OrderBook.check_order(state, faction_id, RiteOrder.new(), orders().filter(func(o): return not (o is RiteOrder))).get("reason", ""))


## The index of the queued Defend order for `province_id`, or -1.
func defend_index(province_id: String) -> int:
	var list := orders()
	for i in list.size():
		if list[i] is DefendOrder and list[i].province == province_id:
			return i
	return -1


## Why a Defend order for `province_id` can't be queued now ("" when it can): the rules' check and the gold your orders leave.
func defend_reason(province_id: String) -> String:
	var paid := orders().filter(func(x): return x is RecruitOrder or x is FortifyOrder or x is DefendOrder)
	var last: Dictionary = TurnResolver.price_recruits(state, faction_id, paid + [DefendOrder.new(province_id)], null,
		MagicRules.queued_gold(state, faction_id, orders())).results.back()
	return "" if last.ok else String(last.reason)


## The order line of the Defend order at `index`.
func defend_text(index: int) -> String:
	var d: DefendOrder = orders()[index]
	var r := _recruit_result_at(index)
	if not r.ok:
		return "Not raised: %s" % String(r.reason)
	var p := state.find_province(d.province)
	return "Raise defense at %s: %s %d next turn, for %d gold (%d gold left)." % [_province_name(d.province), DefenseData.levy_name(faction_id),
		DefenseRules.next_level(state, p, 1), int(r.cost), int(r.gold_after)]


func defend_breakdown(index: int) -> Dictionary:
	var d: DefendOrder = orders()[index]
	var r := _recruit_result_at(index)
	if not r.ok:
		return _bd("Raise defense", String(r.reason), [], "Gold spent", 0)
	var b := _bd("Raise defense at %s" % _province_name(d.province), "%s %s" % [DefenseRules.detail(state, state.find_province(d.province)), RulesCodex.text("province_defense")],
		[_line("Gold before this order", int(r.gold_after) + int(r.cost), ""),
		_line("One level of the %s" % DefenseData.levy_name(faction_id), -int(r.cost), "paid with your recruits, in the order given")], "Gold left after it", int(r.gold_after))
	b["codex"] = "province_defense"
	return b


## The index of the queued Fortify order for `province_id`, or -1.
func fortify_index(province_id: String) -> int:
	var list := orders()
	for i in list.size():
		if list[i] is FortifyOrder and list[i].province == province_id:
			return i
	return -1


## The Fortify preview (Forecast.fortify) for `province_id`, after your queued recruits and Fortify orders (those
## before it, when it is queued itself).
func fortify_preview(province_id: String) -> Dictionary:
	var list := orders()
	var i := fortify_index(province_id)
	return Forecast.fortify(state, faction_id, province_id, list.slice(0, i) if i >= 0 else list)


## The order line of the Fortify order at `index`.
func fortify_text(index: int) -> String:
	var o: FortifyOrder = orders()[index]
	var r := _recruit_result_at(index)
	if not r.ok:
		return "Not fortified: %s" % String(r.reason)
	var fc := fortify_preview(o.province)
	if not fc.ok:
		return "Not fortified: %s" % String(fc.reason)
	return "Fortify %s: %s for %d gold (%d gold left). It stands at the end of turn %d if no enemy army stands there, and takes %d recruits a turn from turn %d." % [
		_province_name(o.province), SiegeRules.fort_phrase(int(fc.level)), int(fc.cost), int(r.gold_after), int(fc.stands), int(fc.recruits), int(fc.recruit_from)]


func fortify_breakdown(index: int) -> Dictionary:
	var o: FortifyOrder = orders()[index]
	var r := _recruit_result_at(index)
	if not r.ok:
		return _bd("Fortify order", String(r.reason), [], "Gold spent", 0)
	var desc := "%s %s" % [String(fortify_preview(o.province).text), RulesCodex.text("fortify")]
	var b := _bd("Fortify %s" % _province_name(o.province), desc, [_line("Gold before this order", int(r.gold_after) + int(r.cost), ""),
		_line(SiegeRules.level_name(int(r.to)), -int(r.cost), "paid with your recruits, in the order given")], "Gold left after it", int(r.gold_after))
	b["codex"] = "fortify"
	return b


## The order line of a storm or a sally.
func siege_order_text(o: SiegeOrder) -> String:
	if o.is_storm():
		var p := state.find_province(o.province)
		if p == null:
			return "Storm a place that is not on the map."
		# The odds are fought on the board your queued musters leave (view_state), as the march glance's are: newcomer round 1 merged
		# an army into the one that marched, and a storm line on the bare state would not have counted the merge.
		var who := storm_armies(o.province).map(func(a): return TurnReportText.army_name(view_state(), a.id, a.owner))
		var storm_raw := FortView.siege_odds("storm", view_state(), faction_id, o.province, orders())
		var odds := FortView.odds_text(storm_raw)
		if not odds.is_empty() and Forecast.loss_risky(storm_raw):
			odds += ". A lost storm destroys every army of yours there"
		return "Storm the walls of %s with %s: the garrison defends behind %d of %d walls (+%d defense) and its %s. To keep an army out, move it away.%s" % [
			p.name, RulerRules._and_list(who) if not who.is_empty() else "every army of yours there", p.walls, SiegeRules.walls_max(p.fort_level),
			SiegeRules.walls_defense(p.walls), p.terrain, " Odds: %s." % odds if not odds.is_empty() else ""]
	var a := view_state().find_army(o.army_id)
	if a == null:
		return "Sally out with an army that is not on the map."
	var where := _province_name(a.location)
	var text := "Sally out of %s with %s: it fights the siege lines in the open, keeping +%d cover from the walls. If it loses, it is destroyed." % [
		where, TurnReportText.army_name(state, a.id, a.owner), FortData.COVER_DEFENSE]
	if not o.with_army.is_empty():
		var relief := view_state().find_army(o.with_army)
		text += " It goes out together with the relief from %s, and stays inside if that relief doesn't arrive." % (_province_name(relief.location) if relief else "an army that is not on the map")
	var odds2 := FortView.odds_text(FortView.siege_odds("sally", view_state(), faction_id, a.location, orders()))
	return text + (" Odds: %s." % odds2 if not odds2.is_empty() else "")


func siege_order_breakdown(o: SiegeOrder) -> Dictionary:
	if o.is_storm():
		var b := Breakdown.walls_defense(state, o.province)
		b.description = "%s %s" % [siege_order_text(o), RulesCodex.text("storm")]
		b["codex"] = "storm"
		return b
	var a := view_state().find_army(o.army_id)
	var t := FortView.troops_breakdown(state, [a] if a != null else [], "Sallying out", "sally")
	t.description = "%s %s" % [siege_order_text(o), RulesCodex.text("sally")]
	return t


## The forts you can recruit at, for the "Recruit at" picker (§9.1): [{"province", "name", "level", "count"
## (recruits queued there), "limit", "ok", "code", "reason"}], the capital first, then by name. A fort refused by
## the rules (cut off, full, just captured) carries SiegeRules.check_recruit_at's reason.
## Ticket 02: what the faction recruited at `at` ("" the capital, or a fort's id) in the last resolved turn, [{"unit_type", "n"}]: the
## "Repeat last turn's recruits" button's source (RecruitRepeat). [] without a session or before any turn was resolved.
func last_turn_recruits(at: String) -> Array:
	var view := view_state()
	var f := view.find_faction(faction_id) if view != null else null
	if session == null or f == null:
		return []
	return RecruitRepeat.last_turn(session.last_orders_of(faction_id), f.capital, at)


## Whether any recruit (not the ruler's) is already queued at `at` this turn: the repeat button is for an empty list, and stays put after.
func recruits_queued_at(at: String) -> bool:
	var view := view_state()
	var f := view.find_faction(faction_id) if view != null else null
	if f == null:
		return false
	var want: String = f.capital if at.is_empty() else at
	for o in orders():
		if o is RecruitOrder and not o.is_with_ruler() and (f.capital if o.at.is_empty() else String(o.at)) == want:
			return true
	return false


func recruit_places() -> Array:
	var out := []
	var view := view_state()
	var f := view.find_faction(faction_id) if view != null else null
	if f == null or not view.sieges or f.unit_types.is_empty():
		return out
	var counts := {}
	for o in orders():
		if o is RecruitOrder and not o.is_with_ruler():
			var place := SiegeRules.recruit_place(view, f, TurnResolver.recruit_at(view, f, o))
			counts[place] = int(counts.get(place, 0)) + 1
	var forts := view.provinces.filter(func(p): return p.owner == faction_id and p.fort_level > 0)
	forts.sort_custom(func(a, b): return a.id == f.capital or (b.id != f.capital and a.name < b.name))
	for p in forts:
		var n := int(counts.get(p.id, 0))
		var check := SiegeRules.check_recruit_at(view, faction_id, p.id, f.unit_types[0], n)
		out.append({"province": p.id, "name": p.name, "level": p.fort_level, "count": n, "limit": SiegeRules.recruit_limit_for(view, p.owner, p.fort_level),
			"ok": check.is_empty(), "code": String(check.get("code", "")), "reason": String(check.get("reason", ""))})
	return out


## 12-22 (OfficerRules): the commanders this faction can hire at `province_id` ("" its capital), in a game with hired commanders: its
## three kinds where commanders are hired at all (the capital; with forts, a keep or a citadel). [] in every other game, where the
## recruit rows stay the roster.
func hireable_commanders(province_id: String = "") -> Array:
	var view := view_state()
	var f := view.find_faction(faction_id) if view != null else null
	if f == null or not OfficerRules.in_play(view):
		return []
	var p := view.find_province(province_id if not province_id.is_empty() else f.capital)
	if p == null or (view.sieges and not SiegeRules.may_recruit(p.fort_level, f.commander_type)):
		return []
	var out := OfficerRules.kinds(f)
	out.sort_custom(func(a, b): return a.cost < b.cost)  # the cheap one first
	return out


## What can be recruited at the fort `province_id`: the roster, and the siege engine at a keep or a citadel, in the recruit rows' stable
## order (recruit_row_order).
func recruitable_types_at(province_id: String) -> Array:
	var out := recruitable_types()
	var view := view_state()
	var p := view.find_province(province_id) if view != null else null
	var engine := SiegeRules.engine_type(faction_id)
	if p != null and view.sieges and engine != null and SiegeRules.may_recruit(p.fort_level, engine):
		out.append(engine)
	return recruit_row_order(out)


## The recruit rows' order (newcomer round 2, t09_recruit_list_shifted.png: after the Oath a new unit took a row in the middle and
## the same spots bought other units): the starting roster as it was, then the siege engine, then the units a transformation added,
## in the order they joined. A unit that joins never pushes an old row down.
static func recruit_row_order(types: Array) -> Array:
	var old := []
	var engines := []
	var joined := []
	for ut in types:
		if SiegeRules.is_engine(ut):
			engines.append(ut)
		elif not AscensionRules.new_unit_data(String(ut.id)).is_empty():
			joined.append(ut)
		else:
			old.append(ut)
	return old + engines + joined


## "Spearmen", "a Siege Ram", "an Iron Colossus", "Wallbreakers" for a recruit order line (UX-9: a unit named in the plural is
## one recruit already; "one Knights" read wrong).
func _unit_phrase(unit_type_id: String) -> String:
	var name := _unit_name(unit_type_id)
	if name.ends_with("s"):
		return name
	return ("an %s" if "AEIOU".contains(name.left(1).to_upper()) else "a %s") % name


# --- helpers --------------------------------------------------------------------------------------

## Queues `order` through the session's books (session-backed) or this controller's own book.
func _queue(order) -> String:
	_removed = []
	if session != null:
		var why := _not_my_turn()
		if not why.is_empty():
			return why
		why = session.queue_order(order)
		_removed = session.removed_orders()
		return why
	var reason := book.submit(state, faction_id, order)
	_removed = book.last_dropped().map(func(d): return String(d.text))
	return reason


## The orders list's line for a queued Sacrifice order.
func sacrifice_text(order: SacrificeOrder) -> String:
	var mid := order.mandate_id
	var kept := RulerRules.kept_power(state, faction_id)
	return "Sacrifice for %s: %s gives up %d power (%d, +%d for a mid-game sacrifice), keeping %d. It resolves first, so it already counts for your other orders this turn." % [
		RulerRules.mandate_name(mid), RulerRules._cap(RulerRules.current_name(state, faction_id)), RulerRules.sacrifice_cost(mid),
		RulerRules.mandate_cost(mid), MandateData.SACRIFICE_PREMIUM, kept - RulerRules.sacrifice_cost(mid)]


## The price breakdown as a line note when a mandate changes the price ("16 gold (20 - Muster Grounds
## 4)"), "" otherwise, so an M1 tooltip reads exactly as before.
func _price_note(unit_type_id: String) -> String:
	var f := state.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id, state) if f else null
	return price_text(unit_type_id) if ut and not RulerRules.price_mods(view_state(), faction_id, ut).is_empty() else ""


func _province_name(province_id: String) -> String:
	var p: Province = state.find_province(province_id) if state else null
	return p.name if p else "a place not on the map"

func _not_my_turn() -> String:
	if session.current_player() == faction_id:
		return ""
	var f: Faction = state.find_faction(faction_id) if state else null
	return "It is not %s's turn, so these orders can't be changed now." % (f.faction_name if f else "this player")


func _move_forecast_at(index: int) -> Dictionary:
	var list := orders()
	var others := list.duplicate()
	others.remove_at(index)
	return Forecast.move(view_state(), faction_id, list[index], others)


func _recruit_result_at(index: int) -> Dictionary:
	var list := orders()
	var k := 0
	for i in index:
		if list[i] is RecruitOrder or list[i] is FortifyOrder or list[i] is DefendOrder:  # M3c: Fortify orders are paid in the same list
			k += 1
	return gold_after_recruits().results[k]


func _unit_name(unit_type_id: String) -> String:
	var f := state.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id, state) if f else null
	return ut.name if ut else "unknown unit"


func _capital_name() -> String:
	var f := state.find_faction(faction_id)
	var p: Province = state.find_province(f.capital) if f else null
	return p.name if p else "your capital"


static func _bd(title: String, description: String, lines: Array, total_label: String, total: int) -> Dictionary:
	return {"title": title, "description": description, "lines": lines, "total_label": total_label, "total": total}


static func _line(label: String, value: int, note: String) -> Dictionary:
	return {"label": label, "value": value, "note": note}
