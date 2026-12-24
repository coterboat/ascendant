class_name ForecastMiss
extends RefCounted
## Newcomer round 16 (t18): "Sally+relief from Westwatch: likely win 19/24", and the battle was lost 38 against 58. The report said who
## won and why, and nothing said what the forecast had not counted (an army from Highcrag had marched in the same turn). For a battle the
## reader ordered on a "likely win" (or a march into an empty province) and lost, this says what differed: who arrived that turn, how
## many more were there than they could see, which of their own never got there, or that nothing differed and the odds just fell the
## other way.
##
## Pure: it asks the reader's own forecast again, on their own view at the start of the turn and with their own orders (the calls the
## march card made, so it is the figure they read), and compares it with the battle's report as they may read it. It never says more than
## the report already shows.

const CODEX := "battle_odds"

static var _cache := {}


## The sentence for `event` as `viewer` reads it, "" when there is nothing to explain. `before` is the viewer's view at the start of the
## turn (GameSession.view_before), `orders` what they ordered (GameSession.last_orders_of), `events` their report's.
static func text(event: Dictionary, viewer: String, before: GameState, orders: Array, events: Array) -> String:
	if before == null or viewer.is_empty() or orders.is_empty() or not GameSession.BATTLE_TYPES.has(String(event.get("type", ""))):
		return ""
	var numbers: Dictionary = event.get("numbers", {})
	var winner := String(numbers.get("winner", ""))
	if winner.is_empty() or winner == viewer or not Array(event.get("factions", [])).has(viewer):
		return ""
	var key := "%d|%s|%s|%s|%s" % [before.current_turn, viewer, JSON.stringify(event.get("armies", [])), JSON.stringify(orders), _board_key(before)]
	if not _cache.has(key):
		if _cache.size() > 32:
			_cache.clear()
		_cache[key] = _explain(event, viewer, before, orders, events)
	return String(_cache[key])


## The same for the session's last resolved turn; "" with no session.
static func for_session(session: GameSession, event: Dictionary, viewer: String) -> String:
	if session == null or not session.players().has(viewer):
		return ""
	return text(event, viewer, session.view_before(viewer), session.last_orders_of(viewer), session.turn_report_for(viewer).get("events", []))


static func _explain(event: Dictionary, viewer: String, before: GameState, orders: Array, events: Array) -> String:
	var f := _forecast(event, viewer, before, orders)
	if f.is_empty():
		return ""
	var place := before.find_province(String(f.to))
	var ours := 0
	var theirs := 0
	for s in BattleOfTheTurn.sides(event):
		if String(s.faction) == viewer:
			ours += int(s.start)
		else:
			theirs += int(s.start)
	var lead := ""
	if bool(f.get("empty", false)):
		lead = "%s was empty when you ordered this march." % place.name
	else:
		lead = "Your forecast said likely win (%d of %d test battles)." % [int(f.odds.wins), int(f.odds.get("samples", AutoBattleResolver.ODDS_SAMPLES))]
	if String(event.get("type", "")) == "border_battle":
		return "%s It was for a fight at %s: their army marched toward you the same turn, and you met on the border, with nobody defending." % [lead, place.name]
	var why := []
	var came := _arrived(event, viewer, before, events)
	var more := theirs - int(f.theirs)
	if more > 0 and int(f.theirs) > 0:
		why.append("It counted the %d you could see there, and %d fought you" % [int(f.theirs), theirs])
	elif more > 0:
		why.append("%d fought you" % theirs)
	if not came.is_empty():
		why.append("%s marched in the same turn" % RulerRules._cap(RulerRules._and_list(came)))
	elif more > 0:
		why.append("the rest were out of your sight or joined there during the turn" if int(f.theirs) > 0 else "they were out of your sight or came during the turn")
	var short := int(f.ours) - ours
	if short > 0:
		why.append("only %d of the %d fighters it counted on your side were in the battle" % [ours, int(f.ours)])
	# Players, round 3 (Clans, t9): "The same forces met" of a battle the enemy fought with Kindling, which only the end screen owned up to
	for side in event.get("numbers", {}).get("report", {}).get("sides", []):
		var foe := before.find_faction(String(side.get("faction", "")))
		if foe == null or foe.id == viewer or not foe.has_ruler() or not Forecast.is_fog_view(before):
			continue  # only fog hides a build; without rulers everyone fights with the starting mandates, which the forecast knows
		var hidden := FogView.unseen_mandates(side, before)
		if not hidden.is_empty():
			why.append("they fought with %s, a mandate you hadn't seen, so it wasn't counted" % hidden[0] if hidden.size() == 1
				else "they fought with %s, mandates you hadn't seen, so they weren't counted" % RulerRules._and_list(hidden))
	if why.is_empty():
		var n := int(f.odds.get("samples", AutoBattleResolver.ODDS_SAMPLES))
		var lost := n - int(f.odds.wins)
		if lost <= 0:
			return "%s The same forces met, and this time it went the other way: test battles are a sample, never a promise." % lead
		return "%s The same forces met: this was one of the times it goes the other way, as %d of those %d test battles did." % [lead, lost, n]
	var said := ". ".join(why.map(func(w): return RulerRules._cap(String(w)))) + "."
	var hint := " The march card's \"come too\" line counts armies next door." if not came.is_empty() else ""
	return "%s %s%s" % [lead, said, hint]


## What the viewer's own forecast said of this battle when they gave their orders: {"to", "odds", "theirs" and "ours" (the fighters it
## counted)}, or {"to", "empty": true, ...} for a march into a province nobody was seen in. {} when they ordered nothing there, or the
## forecast was no likely win.
static func _forecast(event: Dictionary, viewer: String, before: GameState, orders: Array) -> Dictionary:
	var places: Array = event.get("provinces", [])
	var given := []
	for d in orders:
		var o = OrderBook.order_from_dict(d) if d is Dictionary else d
		if o != null:
			given.append(o)
	var march: MoveOrder = null
	for o in given:
		if o is MoveOrder and places.has(o.to):
			var a := before.find_army(o.army_id)
			if a != null and (march == null or Array(event.get("armies", [])).has(o.army_id)):
				march = o
	var ctrl := OrdersController.new(before, viewer)
	for o in given:
		if o != march:
			ctrl._queue(o)
	var view := ctrl.view_state()
	var pid := march.to if march != null else String(places[0]) if not places.is_empty() else ""
	var p := view.find_province(pid)
	if p == null:
		return {}
	var odds := {}
	if march != null:
		var kind := ctrl.siege_kind(march.army_id, pid)
		if kind == "besiege" and ctrl.storm_index(pid) < 0:
			kind = "siege_only"
		odds = ctrl.march_odds(march.army_id, pid).odds if kind != "siege_only" else {}
		if odds.is_empty():
			var seen := MoveGlance.foes_at(view, viewer, pid)
			var veiled := Forecast.is_fog_view(view) and String(FogRules.sight(view, viewer).get(pid, FogRules.VEILED)) == FogRules.VEILED
			if p.owner != viewer and seen.is_empty() and not veiled:
				return {"to": pid, "empty": true, "theirs": 0, "ours": 0}
			return {}
	elif ctrl.storm_index(pid) >= 0:
		odds = FortView.siege_odds("storm", view, viewer, pid, ctrl.orders())
	elif given.any(func(o): return o is SiegeOrder and o.is_sally() and before.find_army(o.army_id) != null and before.find_army(o.army_id).location == pid):
		odds = FortView.siege_odds("sally", view, viewer, pid, ctrl.orders())
	if odds.is_empty() or Forecast.loss_risky(odds) or not odds.has("label"):
		return {}
	var theirs := 0
	var ours := 0
	var moving := {}
	for o in given:
		if o is MoveOrder:
			moving[o.army_id] = o.to
	for a in view.armies:
		var at := String(moving.get(a.id, a.location)) if a.owner == viewer else String(a.location)
		if at != pid:
			continue
		if a.owner == viewer:
			ours += Forecast.fighters_of(a)
		elif String(a.seen.get("level", "")) != FogData.MEMORY:
			theirs += Forecast.fighters_of(a)
	return {"to": pid, "odds": odds, "theirs": theirs, "ours": ours}


## The rivals' armies that marched into this battle that turn, as the reader's report names them: ["the Clans' 22nd from Highcrag"].
static func _arrived(event: Dictionary, viewer: String, before: GameState, events: Array) -> Array:
	var out := []
	var places: Array = event.get("provinces", [])
	var fought: Array = event.get("armies", [])
	for e in events:
		if String(e.get("type", "")) != "army_moved" or Array(e.get("factions", [])).has(viewer):
			continue
		var path: Array = e.get("provinces", [])
		var ids: Array = e.get("armies", [])
		if path.size() < 2 or ids.is_empty() or not places.has(path[path.size() - 1]) or not fought.has(ids[0]):
			continue
		var from := before.find_province(String(path[0]))
		var who := TurnReportText.faction_short(before, String(Array(e.get("factions", [""]))[0]))
		out.append("%s army from %s" % [RulerRules._possessive(who), from.name if from != null else "next door"])
	if out.size() > 3:
		return ["%d enemy armies" % out.size()]
	return out


static func _board_key(state: GameState) -> String:
	return "|".join(state.armies.map(func(a): return "%s@%s:%d" % [a.id, a.location, a.units.size()]))
