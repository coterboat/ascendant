class_name ArmyRoster
extends RefCounted
## Playtest note 1 (12-22, the owner: "an army view ... at a glance see where all my armies are, without clicking on individual
## provinces ... control, select them, and do everything from there"): the list behind the Armies panel (ArmyPanel) and the order
## pips on the board's army plates (BoardOverlay). Pure: it reads the board the map shows (MapScreen.board_state: the viewer's own
## view under fog, with the armies their queued musters form) and the viewer's own orders (OrdersController), and changes nothing.
##
## Fog and hot seat: rows() lists only `viewer`'s armies; rival_rows() lists only the armies of other factions that are on that
## same view (what the map already draws for this seat: a clear sight, a glimpse's estimate or a remembered ghost), in the words
## their plates use. Orders are never read for anyone but the viewer.
##
##   rows(board, viewer, orders) -> [{id, name, leader, ruler, province_id, province, fighters, strength, orders: [index],
##       order_text, idle, note}]   the viewer's armies: the ruler's first, then by army number
##   rival_rows(board, viewer) -> [{id, owner, name, province_id, province, size}]   the others' armies this seat sees
##   order_indexes(orders, army_id) -> [index]   the orders the army owns (ArmyCard reads the same list)
##   has_orders(orders, army_id) -> bool
##   idle_ids(rows) -> [id]         the armies without orders, in the list's order
##   next_idle(rows, current, step) -> id   the next army without orders after `current`, going round ("" when none)
##   summary(rows) -> String        "4 armies · 2 without orders"

const NO_ORDERS := "No orders"
const NO_COMMANDER := "no commander"


## The indexes (in orders.orders()) of the orders army `army_id` owns: its move, its cast, its sally, and the muster that formed,
## merged or changed it. A storm is the fort's, not the army's.
static func order_indexes(orders: OrdersController, army_id: String) -> Array:
	var out := []
	if orders == null or orders.state == null:
		return out
	var list := orders.orders()
	for i in list.size():
		var o = list[i]
		if (o is MoveOrder or o is CastOrder) and o.army_id == army_id:
			out.append(i)
		elif o is SiegeOrder and o.is_sally() and o.army_id == army_id:
			out.append(i)
		elif o is MusterOrder and (o.from_army == army_id or o.to_army == army_id or orders.muster_forms(i) == army_id):
			out.append(i)
	return out


static func has_orders(orders: OrdersController, army_id: String) -> bool:
	return not order_indexes(orders, army_id).is_empty() or in_storm(orders, army_id)


## Whether the army stands at a fort its side storms this turn: the order is the fort's, but the army fights by it, so it is not one
## "without orders" (seen on a picture of round 3's own storm: "Stonegate · No orders" beside "Storming at end of turn").
static func in_storm(orders: OrdersController, army_id: String) -> bool:
	if orders == null or orders.state == null:
		return false
	var a := orders.state.find_army(army_id)
	return a != null and orders.storm_index(a.location) >= 0


## The viewer's armies on `board`, one row each.
static func rows(board: GameState, viewer: String, orders: OrdersController = null) -> Array:
	var out := []
	if board == null or viewer.is_empty():
		return out
	if orders != null and orders.faction_id != viewer:
		orders = null  # never another seat's orders
	for a: Army in board.armies:
		if a.owner != viewer:
			continue
		var p := board.find_province(a.location)
		var mine := order_indexes(orders, a.id)
		var texts := PackedStringArray()
		for i in mine:
			texts.append(OrderGlance.line(orders, i))  # playtest note 5: the one glance line, as the card, the tray and the Plan say it
		var storms := in_storm(orders, a.id)
		if storms and mine.is_empty():
			texts.append("Storm")
		out.append({
			"id": a.id,
			"name": RulerRules._cap(TurnReportText.army_name(board, a.id, a.owner)),
			"leader": leader_of(board, a),
			"ruler": a.ruler != null,
			"province_id": a.location,
			"province": p.name if p != null else a.location,
			"fighters": Forecast.fighters_of(a),
			"strength": StubBattleResolver.army_strength(a),
			"orders": mine,
			"order_text": ", ".join(texts) if not texts.is_empty() else NO_ORDERS,
			"idle": mine.is_empty() and not storms,
			"mend": orders.mend_glance(a.id) if orders != null and MendRules.on(board) else {"total": 0, "text": "", "why": ""},  # note 7
			"note": _siege_note(board, a),
		})
	# The ruler's army first, then by army number. Never by orders: a row that moved when its army was given a march would slide
	# another row under the pointer (the board's plates learned the same, ticket 17).
	out.sort_custom(func(x: Dictionary, y: Dictionary):
		if bool(x.ruler) != bool(y.ruler):
			return bool(x.ruler)
		var nx := TurnReportText.army_number(String(x.id))
		var ny := TurnReportText.army_number(String(y.id))
		return nx < ny if nx != ny else String(x.id) < String(y.id))
	return out


## Who leads the army: "ruler of the Aurel Crown" for a ruler's army (its name is the ruler's), its commander's kind, or "no commander".
static func leader_of(board: GameState, a: Army) -> String:
	if a.ruler != null:
		var f := board.find_faction(a.owner) if board != null else null
		return "ruler of the %s" % f.faction_name if f != null else "ruler"
	if a.commander != null and a.commander.type != null:
		if not a.commander.given_name.is_empty():
			return "%s · %s" % [OfficerRules.full_name(a.commander), OfficerRules.leads_text(board, a)]  # 12-22 (commanders lane): by name, in a game with hired commanders
		return a.commander.type.name
	if board != null and OfficerRules.needs_leader(board, a):
		var king := RulerRules.ruler_army(board, a.owner)  # 12-30: units nobody leads hold
		return "nobody leads them" if king == null or king.location != a.location else "%s can lead them" % RulerRules.current_name(board, a.owner)
	return NO_COMMANDER


## The armies of other factions on the viewer's board, as their plates name them: nothing here that the map doesn't already show.
static func rival_rows(board: GameState, viewer: String) -> Array:
	var out := []
	if board == null:
		return out
	for a: Army in board.armies:
		if a.owner == viewer:
			continue
		var p := board.find_province(a.location)
		var f := board.find_faction(a.owner)
		var whose := f.faction_name if f != null else ("Free Hold" if a.owner == IndependentData.FACTION_ID else a.owner)
		out.append({
			"id": a.id,
			"owner": a.owner,
			"name": whose + (" (ruler)" if a.ruler != null else ""),
			"province_id": a.location,
			"province": p.name if p != null else a.location,
			"size": _rival_size(board, a),
		})
	out.sort_custom(func(x: Dictionary, y: Dictionary):
		if String(x.owner) != String(y.owner):
			return String(x.owner) < String(y.owner)
		return String(x.province) < String(y.province))
	return out


static func idle_ids(list: Array) -> Array:
	var out := []
	for r in list:
		if bool(r.idle):
			out.append(String(r.id))
	return out


## The next army without orders after `current` in `list`'s order (`step` -1: the one before), going round; the first when `current`
## is not one of them. "" when every army has its orders.
static func next_idle(list: Array, current: String, step: int = 1) -> String:
	var idle := idle_ids(list)
	if idle.is_empty():
		return ""
	var at := idle.find(current)
	if at < 0:
		return String(idle[0] if step >= 0 else idle[idle.size() - 1])
	return String(idle[posmod(at + (1 if step >= 0 else -1), idle.size())])


static func summary(list: Array) -> String:
	if list.is_empty():
		return "No armies"
	var idle := idle_ids(list).size()
	var head := TooltipText.count(list.size(), "army", "armies")
	if idle == 0:
		return "%s · all have orders" % head
	return "%s · %d without orders" % [head, idle]


static func _siege_note(board: GameState, a: Army) -> String:
	if not SiegeRules.has_sieges(board) or not SiegeRules.is_besieged(board, a.location):
		return ""
	for b in SiegeRules.besiegers(board, a.location):
		if b == a or (b is Army and b.id == a.id):
			return "besieging"
	return "under siege"


static func _rival_size(board: GameState, a: Army) -> String:
	var memory := FogView.is_stand_in(a) and String(a.seen.get("level", "")) == FogData.MEMORY
	if a.ruler != null:
		return "Ruler" + (" · seen earlier" if memory else "")
	if FogView.is_stand_in(a):
		if a.units.is_empty() and a.commander != null:
			return a.commander.type.name
		if String(a.seen.get("level", "")) != FogRules.CLEAR:
			return FogView.badge_text(board, a)
	return str(Forecast.fighters_of(a))
