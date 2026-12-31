class_name OrderGlance
extends RefCounted
## Playtest note 5 (12-22, the owner, with a screenshot of three walls of text): "there's just a lot of shit on the screen ... It should
## be very simple at a glance. I should be able to know exactly what that force is doing." The one line that says what an order does,
## and the compact card its hover shows. Built once and read by the army's card, the tray, the Plan and the Armies panel, from the same
## cached forecasts the long sentence was built from (OrdersController.march_odds, MoveGlance): no test battle is fought for it twice.
##
## The layers: AT A GLANCE line() ("→ Westwatch · turn 3 · likely win"); ON HOVER tip() (a few short lines that fit any window); the long
## paragraph is the "i" of the march forecast, cut to TooltipText.MAX_LINES; how a forecast is worked out is the Codex's (F1, right-click).
##
##   line(c, index) -> String          the order at `index` of c.orders() in one line
##   verdict(c, index) -> String       a march's battle verdict alone ("likely win", "besiege", ""), the last part of its line
##   risky(c, index) -> bool           that verdict is one to stop for (a likely loss, or close)
##   tip(c, index) -> String           the hover card: the title, the line, a march's glance lines (its codex link adds where the rule is)
##   gold_line(c) -> String            "Gold 28 − 20 = 8 · next turn 29"

const TIP_LINES := 12


static func line(c: OrdersController, index: int) -> String:
	var list := c.orders()
	if index < 0 or index >= list.size():
		return ""
	var o = list[index]
	var m := OrderMarks.mark_at(c, index)
	var label := String(m.get("label", ""))
	if o is MoveOrder:
		var parts := ["→ %s" % _place(c, o.to)]
		if o.is_road_move():  # two provinces in a turn: by which rule, and through where
			parts[0] += " (%s, via %s)" % [c.road_rule_name(o.army_id, o.to, o.via), _place(c, o.via)]
		var f := c._move_forecast_at(index)
		if bool(f.get("ok", false)):
			parts.append("turn %d" % int(f.arrival_turn))
		else:
			parts.append("can't march")
		var v := verdict(c, index)
		if not v.is_empty():
			parts.append(v)
		return " · ".join(parts)
	if o is RecruitOrder:
		var r := c._recruit_result_at(index)
		var name := c._unit_name(o.unit_type_id)
		if not bool(r.get("ok", false)):
			return "Recruit %s · not paid for" % name
		var where := OrderMarks.recruit_place(c, o)
		var f := c.state.find_faction(c.faction_id)
		var at := "" if f == null or where == f.capital or where.is_empty() else " at %s" % _place(c, where)
		return "Recruit %s%s · %d gold" % [name, at, int(r.cost)]
	if o is FortifyOrder:
		return "Fortify %s · %s" % [label, String(m.get("board", ""))]
	if o is CastOrder:
		return "Cast %s%s" % [label, "" if String(o.target).is_empty() else " on %s" % _place(c, o.target)]
	if o is MusterOrder:
		var whose := TurnReportText.army_name(c.muster_board_before(index), o.from_army, c.faction_id)
		return "%s · %s" % [label, whose]
	if o is SiegeOrder and o.is_storm():  # players, round 1 (Clans, t13): "each with its forecast", and the order that won the game had none
		var siege := FortView.siege_forecast(c.view_state(), c.faction_id, String(o.province), list)
		var glance := Forecast.storm_glance(siege)
		return label if glance.is_empty() else "%s · %s" % [label, glance]
	if o is SiegeOrder and o.is_sally():  # players, round 1 (Crown, t15): three lines that all read "Sally Crownkeep"
		var fort := FortView.siege_forecast(c.view_state(), c.faction_id, String(m.get("place", "")), list)
		if int(fort.get("relief_ordered", 0)) > 0:  # one battle, one forecast: it stands on the relief's line (players, round 6)
			return "%s · %s · with the relief" % [label, TurnReportText.army_name(c.view_state(), o.army_id, c.faction_id)]
		var out: Dictionary = fort.get("sally_odds", {})
		return "%s · %s%s" % [label, TurnReportText.army_name(c.view_state(), o.army_id, c.faction_id), " · %s" % Forecast.odds_tight(out) if bool(out.get("ok", false)) and out.has("label") else ""]
	if o is ResearchOrder:
		var fc := Forecast.research(c.state, c.faction_id, list)
		var done := " · done turn %d" % int(fc.done_turn) if bool(fc.get("ok", false)) and int(fc.get("done_turn", 0)) > 0 else ""
		return "Research: %s%s" % [label, done]
	if o is SacrificeOrder:
		var cost := RulerRules.sacrifice_cost(o.mandate_id)
		return "Sacrifice for %s · %d power, keeping %d" % [label, cost, RulerRules.kept_power(c.state, c.faction_id) - cost]
	if o is WaxOrder:  # 12-31
		return OrderBook.short_text(c.view_state(), c.faction_id, o)
	if o is RaidOrder:  # 12-30
		var plan := c.raid_forecast(o.from, o.to)
		var odds: Dictionary = plan.get("odds", {})
		return "%s · %s" % [label, "likely unopposed" if odds.is_empty() else Forecast.odds_tight(odds)]
	if o is RiteOrder:  # 12-23
		return "Begin %s" % RiteRules.rite_name(c.faction_id)
	return label if not label.is_empty() else String(OrderMarks.CLASS_NAME.get(String(m.get("class", "")), "Order"))


## A march's verdict in a word or two: the battle's label, "besiege" for a march onto standing walls (no battle this turn), "undefended"
## for land nobody holds, "" for a march through your own land or one that can't be forecast.
static func verdict(c: OrdersController, index: int) -> String:
	var list := c.orders()
	if index < 0 or index >= list.size() or not (list[index] is MoveOrder):
		return ""
	var o: MoveOrder = list[index]
	var kind := c.siege_kind(o.army_id, o.to)
	var march := c.march_odds(o.army_id, o.to)
	var label := String((march.odds as Dictionary).get("label", ""))
	match kind:
		"besiege":
			if c.storm_index(o.to) >= 0:
				return "joins the storm"
			# How long, for every army ordered there together: the forecast on the way in was one army's, 6 turns, and all seven took 1; and the
			# rivals who could fall on them first (players, round 5, Clans t13 and t14: both were only in a hover).
			var siege := FortView.siege_forecast(c.view_state(), c.faction_id, o.to, list)
			var length := TooltipText.count(int(siege.get("turns_to_breach", 0)), "turn") if int(siege.get("turns_to_breach", 0)) > 0 else ""
			var relief := c.arrival_odds(o.army_id, o.to)
			if Forecast.loss_risky(relief) and relief.has("label"):
				return "%s if rivals come%s" % [String(relief.label), "" if length.is_empty() else ", siege %s" % length]
			return "besiege" if length.is_empty() else "besiege, %s" % length
		"breach", "relief":
			return "%s · %s" % [kind, Forecast.verdict(march.odds)] if not label.is_empty() else kind
		"own":
			return _own_land(c, o)
	if not label.is_empty():
		var reach := c.arrival_odds(o.army_id, o.to)
		if Forecast.loss_risky(reach) and reach.has("label") and String(reach.label) != label:
			return "%s if rivals come, else %s" % [String(reach.label), label]  # the bad half first: a narrow row cuts the end (players, round 2)
		if label == "likely win":
			var words := [Forecast.verdict(march.odds)]
			var chance := Forecast.loss_chance(march.odds)
			if not chance.is_empty():
				words.append("%s loses it all" % chance)
			var cost: Dictionary = (march.odds as Dictionary).get("cost", {})
			if int(cost.get("fell", 0)) > 0 and int(cost.fell) * 2 >= int(cost.get("fighters", 0)):
				words.append("%s of %d fall" % [Forecast.fell_count(cost), int(cost.fighters)])  # players, round 2 (Crown, t6): a dear win read as a cheap one
			return ", ".join(words)
		return Forecast.verdict(march.odds)
	var info := c.move_odds(o.army_id, o.to)
	if bool((info.get("odds", {}) as Dictionary).get("no_odds", false)):
		return "out of sight"
	var view := c.view_state()
	var dest: Province = view.find_province(o.to) if view != null else null
	if dest != null and dest.owner != c.faction_id:
		var reach2 := c.arrival_odds(o.army_id, o.to)
		if Forecast.loss_risky(reach2) and reach2.has("label"):
			return "%s if rivals come, else empty" % String(reach2.label)
		return "undefended"
	return _own_land(c, o)


## A march through your own land: "" unless a rival next door could make a losing battle of it. Players, round 2 (Crown, t29): "→ Umberweald"
## printed red, and no word why.
static func _own_land(c: OrdersController, o: MoveOrder) -> String:
	var into := c.arrival_odds(o.army_id, o.to)
	return "%s if rivals come" % String(into.label) if Forecast.loss_risky(into) and into.has("label") else ""


static func risky(c: OrdersController, index: int) -> bool:
	var list := c.orders()
	if index < 0 or index >= list.size() or not (list[index] is MoveOrder):
		return false
	var o: MoveOrder = list[index]
	return Forecast.loss_risky(c.march_odds(o.army_id, o.to).odds) or Forecast.loss_risky(c.arrival_odds(o.army_id, o.to))


## The hover card of an order: never more than TIP_LINES lines.
static func tip(c: OrdersController, index: int) -> String:
	var list := c.orders()
	if index < 0 or index >= list.size():
		return ""
	var o = list[index]
	var cls := OrderMarks.class_of(o)
	var number := c.number_of(index)
	var title := "%d · %s" % [number, String(OrderMarks.CLASS_NAME.get(cls, ""))] if number > 0 else "%s · a realm order" % String(OrderMarks.CLASS_NAME.get(cls, ""))
	var out := PackedStringArray([title, line(c, index)])
	if o is MoveOrder:
		var view := c.view_state()
		var army: Army = view.find_army(o.army_id) if view != null else null
		if army != null:
			out.append("%s, from %s" % [RulerRules._cap(TurnReportText.army_title(view, army, false)), _place(c, army.location)])  # which army: the line says only where to
		# Under fog: what the seat has seen of each rival there, in a line ("about 12 (9-15)"): a number to plan on (the director, 12-23).
		# How the forecast uses it is the Codex's.
		if view != null and Forecast.is_fog_view(view):
			var rivals := []
			for x in view.armies:
				if x.location == o.to and x.owner != c.faction_id and not rivals.has(x.owner):
					rivals.append(x.owner)
			rivals.sort()
			for fid in rivals:
				out.append(PlanModel.first_sentence(Forecast.sighting_text(view, c.faction_id, String(fid), o.to)))
		for l in MoveGlance.for_order(c, index).get("lines", []):
			out.append(String(l))
	else:
		# what it does, in the rules' own words (cut to the card's lines below); a muster's is its forecast (each army before and after)
		out.append(String(c.order_breakdown(index).get("description", "")) if o is MusterOrder else c.order_text(index))
	return TooltipText.capped("\n".join(Array(out).map(func(l): return TooltipText.wrap_text(String(l)))), TIP_LINES)


## The gold after the orders as numbers: "Gold 28 − 20 = 8 · next turn 29" ("Gold 28 · next turn 49" with nothing queued).
static func gold_line(c: OrdersController) -> String:
	var g := c.gold_after_recruits()
	var s := c.spendable()
	# what is recruited is kept from the turn it joins: "31", "+105 per turn" and "next turn 135" did not add up (players, round 4)
	var f := c.state.find_faction(c.faction_id)
	var more := (UpkeepRules.cost(c.state, c.faction_id, UpkeepRules.size(c.state, c.faction_id) + int(g.joining))
		- UpkeepRules.cost(c.state, c.faction_id, UpkeepRules.size(c.state, c.faction_id))) if f != null and UpkeepRules.on(c.state) else 0
	var keep := " (%d more for upkeep)" % more if more > 0 else ""
	if int(s.queued) <= 0:
		return "Gold %d · next turn %d" % [int(s.left), int(g.gold_next_turn)]
	return "Gold %d − %d = %d · next turn %d%s" % [int(s.treasury), int(s.queued), int(s.left), int(g.gold_next_turn), keep]


static func _place(c: OrdersController, province_id: String) -> String:
	var p := c.state.find_province(province_id)
	return p.name if p != null else province_id
