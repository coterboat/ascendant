class_name ArmySetupRows
extends RefCounted
## 12-30: what the army setup screen (ArmySetup) shows and orders, with no scene in it: who leads whom in a province, and the muster
## orders that move picked fighters from row to row. Pure: it reads the board and changes nothing.
##
##   places(board, viewer) -> [province id]     where the viewer has an army, by name
##   rows(board, viewer, place) -> [row]        the ruler's row, each commander's, then the garrison (fighters nobody leads)
##     row: {key, army_id ("" where no army stands behind it yet: a move there forms one), ruler_army, ruler, garrison, leader (Unit),
##           title, subtitle, empty, extra, units: [{index, unit}], command (-1: the rule is off)}
##   kinds(units) -> [{type, text, units}]      the row's fighters by kind, the most first
##   orders_for(board, row, picks, leader) -> {"orders": [MusterOrder], "reason"}   `picks` {army id: {unit index: true}}
##   command_of(row, joining) -> {text, short, over, morale, effect}


static func places(board: GameState, viewer: String) -> Array:
	var seen := {}
	for a: Army in board.armies:
		if a.owner == viewer and not FogView.is_stand_in(a):
			seen[a.location] = board.find_province(a.location).name
	var out := seen.keys()
	out.sort_custom(func(x, y): return String(seen[x]) < String(seen[y]))
	return out


static func rows(board: GameState, viewer: String, place: String) -> Array:
	var here: Array = board.armies.filter(func(a): return a.owner == viewer and a.location == place and not FogView.is_stand_in(a))
	here.sort_custom(func(x, y): return TurnReportText.army_number(x.id) < TurnReportText.army_number(y.id))
	var ruled := {}  # the armies a ruler leads, by id
	var out := []
	for a: Army in here:
		if a.ruler == null:
			continue
		var led: Army = null
		for b: Army in here:
			if b.ruler == null and OfficerRules.leading_ruler(board, b) == a:
				led = b
		var row := _row(board, led, a.ruler)
		row.ruler = true
		row.ruler_army = a.id
		row.key = a.id
		row.title = RulerRules._cap(RulerRules.current_name(board, viewer))
		row.subtitle = "Your ruler"
		row.command = OfficerRules.command_of(null, true) if OfficerRules.in_play(board) else -1
		row.empty = "Your ruler stands alone. Move fighters here and your ruler leads them. After that, others can stay behind as a garrison." if OfficerRules.in_play(board) \
			else "A ruler travels alone."
		if led != null:
			ruled[led.id] = true
		out.append(row)
	var loose := []
	for a: Army in here:
		if a.ruler != null or ruled.has(a.id):
			continue
		if a.commander == null:
			loose.append(a)
			continue
		var row := _row(board, a, a.commander)
		row.title = OfficerRules.short_name(a.commander)
		row.subtitle = a.commander.type.name if not a.commander.given_name.is_empty() else RulerRules._cap(TurnReportText.army_name(board, a.id, viewer))
		row.command = OfficerRules.command_of(a.commander) if OfficerRules.in_play(board) else -1
		row.empty = "Nobody follows %s yet. Move fighters here." % OfficerRules.short_name(a.commander)
		out.append(row)
	for a: Army in loose:
		var row := _garrison(board, a)
		if loose.size() > 1:
			row.subtitle = RulerRules._cap(TurnReportText.army_name(board, a.id, viewer))
		out.append(row)
	# A ruler who leads nobody takes the first fighters without a leader, so there is no garrison to leave them in until he has some.
	var ruler_waits: bool = OfficerRules.in_play(board) and out.any(func(r): return bool(r.ruler) and String(r.army_id).is_empty())
	if loose.is_empty() and not ruler_waits:
		out.append(_garrison(board, null))
	return out


static func _garrison(board: GameState, a: Army) -> Dictionary:
	var row := _row(board, a, null)
	row.garrison = true
	row.key = a.id if a != null else "garrison"
	row.title = "Garrison"
	row.subtitle = "No leader"
	row.empty = "Move fighters here to leave them behind without a leader. They stay and defend the province."
	row.command = OfficerData.COMMAND_NONE if OfficerRules.in_play(board) else -1
	return row


static func _row(board: GameState, a: Army, leader: Unit) -> Dictionary:
	var units := []
	var extra := PackedStringArray()
	if a != null:
		for i in a.units.size():
			units.append({"index": i, "unit": a.units[i], "horde": WaxRules.is_waxen(board, a.owner) and WaxRules.is_horde(board, a.units[i].type.id)})  # 12-31
		extra.append("Strength %d" % ArmyValue.of_army(a, board))
		if a.engines > 0:
			extra.append(SiegeRules.engines_text(a.owner, a.engines))
	return {"key": a.id if a != null else "", "army_id": a.id if a != null else "", "ruler_army": "", "ruler": false, "garrison": false,
		"leader": leader, "title": "", "subtitle": "", "empty": "", "extra": " · ".join(extra), "units": units, "command": -1, "per": int(WaxRules.rule(board).get("command", 1))}


static func kinds(units: Array) -> Array:
	var by := {}
	var order := []
	for u in units:
		var id := String(u.unit.type.id)
		if not by.has(id):
			by[id] = {"type": id, "text": "", "units": []}
			order.append(by[id])
		by[id].units.append(u)
	for g in order:
		g.text = "%s ×%d" % [g.units[0].unit.type.name, g.units.size()] if g.units.size() > 1 else String(g.units[0].unit.type.name)
	var at := {}
	for i in order.size():
		at[order[i].type] = i
	order.sort_custom(func(x, y): return x.units.size() > y.units.size() if x.units.size() != y.units.size() else int(at[x.type]) < int(at[y.type]))
	return order


## How many picked fighters (the leader too) stand in other rows, so would come to this one.
static func moving_into(row: Dictionary, picks: Dictionary, leader: String) -> int:
	var n := 1 if not leader.is_empty() and leader != String(row.army_id) else 0
	for id in picks:
		if String(id) != String(row.army_id):
			n += picks[id].size()
	return n


## The same, of the fighters alone.
static func units_into(row: Dictionary, picks: Dictionary) -> int:
	return moving_into(row, picks, "")


## Of the picked fighters that would come to this row, how many are of the Candlewake's horde (WaxRules): several of them count as one.
static func horde_into(row: Dictionary, picks: Dictionary, rows: Array) -> int:
	var n := 0
	for r in rows:
		if String(r.army_id) != String(row.army_id):
			n += r.units.filter(func(u): return bool(u.get("horde", false)) and Dictionary(picks.get(String(r.army_id), {})).has(u.index)).size()
	return n


## What the row's leader commands with `joining` fighters more (`horde` of them the Candlewake's horde). Without the rule (`command` -1), only the count.
static func command_of(row: Dictionary, joining: int, horde: int = 0) -> Dictionary:
	var n := joining - horde
	for u in row.units:
		if bool(u.get("horde", false)):
			horde += 1
		elif not u.unit.type.summoned:
			n += 1
	n += ceili(float(horde) / maxi(1, int(row.get("per", 1)))) if int(row.command) >= 0 else horde
	if int(row.command) < 0:
		return {"text": TooltipText.count(n, "fighter"), "short": str(n), "over": 0, "morale": 0, "effect": ""}
	var over := maxi(n - int(row.command), 0)
	var morale := OfficerRules.overstretch_of(n, int(row.command))
	var effect := ""
	if morale < 0:
		effect = "%d over: %d morale in battle" % [over, morale]
	elif over > 0:
		effect = "%d over, no penalty yet" % over
	return {"text": "%d of %d" % [n, int(row.command)], "short": "%d/%d" % [n, int(row.command)], "over": over, "morale": morale, "effect": effect}


## The muster orders that bring `picks` (and the commander of army `leader`) to `row`, one for each army they stand in; or the reason they
## can't. An army emptied by it sends its siege engines along. Orders to "" all mean the one new army the first of them forms.
static func orders_for(board: GameState, row: Dictionary, picks: Dictionary, leader: String = "") -> Dictionary:
	var to := String(row.army_id)
	var out := []
	if bool(row.ruler) and not OfficerRules.in_play(board):
		return {"orders": [], "reason": "A ruler travels alone: no fighters can join your ruler's army."}
	if not leader.is_empty() and leader != to:
		var target := board.find_army(to) if not to.is_empty() else null
		if bool(row.ruler):
			return {"orders": [], "reason": "%s leads here, and one leads each army. Move the fighters alone." % String(row.title)}
		if target != null and target.commander != null:
			if not picks.is_empty() and moving_into(row, picks, "") > 0:
				return {"orders": [], "reason": "%s already leads that army. Move the fighters alone, or drag one leader onto the other to swap them." % String(row.title)}
			return _checked(board, [MusterOrder.swap(leader, to)])
	var ids := picks.keys()
	if not leader.is_empty() and not ids.has(leader):
		ids.append(leader)
	ids.sort_custom(func(x, y): return String(x) == leader or (String(y) != leader and TurnReportText.army_number(String(x)) < TurnReportText.army_number(String(y))))
	for id in ids:
		if String(id) == to:
			continue
		var from := board.find_army(String(id))
		if from == null:
			continue
		var units: Array = picks[id].keys() if picks.has(id) else []
		units.sort()
		var goes := String(id) == leader
		if units.is_empty() and not goes:
			continue
		var emptied := units.size() == from.units.size() and (from.commander == null or goes)
		out.append(MusterOrder.transfer(String(id), to, units, goes, from.engines if emptied else 0))
	return _checked(board, out)


## The orders, or none and the rules' reason when one of them would be refused as the board stands.
static func _checked(board: GameState, list: Array) -> Dictionary:
	for o: MusterOrder in list:
		var from := board.find_army(o.from_army)
		var no := MusterForecast.refusal(board, from.owner if from != null else "", o)
		if not no.is_empty():
			return {"orders": [], "reason": String(no.reason)}
	return {"orders": list, "reason": ""}
