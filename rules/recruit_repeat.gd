class_name RecruitRepeat
## Ticket 02 (12-17), the small first step: "Repeat last turn's recruits". Pure: reads the session's history (the recorded orders of each
## resolved turn) and says what `faction_id` recruited at one place last turn, so the recruit panel can queue the same again in one click.
## It is not a rule and changes nothing in a turn's resolution: the orders it queues are ordinary RecruitOrders, checked as any are.
##
##   last_turn(history, faction_id, capital, place)   [{"unit_type": id, "n": count}] in the order the unit types first appeared, for the
##                                                    recruits of the last recorded turn whose place is `place` ("" and the capital's own
##                                                    id both mean the capital). The ruler's own recruits ("at": "ruler") never count.
##   words(rows, names)                               "6 Spearmen and 2 Knights"


static func last_turn(history: Array, faction_id: String, capital: String, place: String) -> Array:
	if history.is_empty():
		return []
	var want := capital if place.is_empty() else place
	var orders: Array = (history[history.size() - 1].get("orders", {}) as Dictionary).get(faction_id, [])
	var rows := []
	for o in orders:
		if String(o.get("type", "")) != "recruit":
			continue
		var at := String(o.get("at", ""))
		if at == RecruitOrder.AT_RULER:
			continue
		if (capital if at.is_empty() else at) != want:
			continue
		var type_id := String(o.get("unit_type", ""))
		var found := false
		for r in rows:
			if r.unit_type == type_id:
				r.n = int(r.n) + 1
				found = true
				break
		if not found:
			rows.append({"unit_type": type_id, "n": 1})
	return rows


## "6 Spearmen and 2 Knights"; `names` maps a unit type id to its name (an unknown id is shown as it is).
static func words(rows: Array, names: Dictionary) -> String:
	var parts := []
	for r in rows:
		parts.append("%d %s" % [int(r.n), String(names.get(r.unit_type, r.unit_type))])
	return RulerRules._and_list(parts)
