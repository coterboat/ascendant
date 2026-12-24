class_name MoveGlance
extends RefCounted
## UX-3 (design/UX_WAR_TABLE.md §3.3, the director's review of #208): the compact forecast of a hovered march destination. The full
## forecast the map has always shown (OrdersController.move_preview: the arrival, the battle odds with their reasons, the siege rows)
## is a paragraph, and a paragraph laid over the board hides the provinces you are choosing between. This is the same forecast in two or
## three short lines for the card (and the march strip) to show, and the paragraph is kept whole, word for word, as `full`: the card's
## and the strip's "i" shows it on hover.
##
## Pure: it reads the controller's view and its forecasts (the same calls the preview makes, so the odds are cached, never fought
## twice) and nothing of the scene.
##
##   build(orders, army_id, to) -> {
##     "ok": bool            false for a destination the rules refuse
##     "kind": String        "refused" | "fight" | "capture" | "own" | "unseen" | "besiege" | "breach" | "empty" | "relief" | "own_fort"
##     "icon": String        a UiIcons name for the glance's mark
##     "lines": Array        two or three short lines: where and what it would be, the odds and what winning costs (Forecast.odds_line,
##                           the one format; under fog the top of the range when it changes the verdict), what it brings or when it arrives
##     "alarm": bool         only when the first line is the worst case of rivals who could come too (lead_with_worst): drawn red
##     "full": String        move_preview's own words, unchanged
##     "codex": String       the codex entry the "i" links: battle odds where there are odds, the move rules otherwise }
## Every number in a line is the forecast's own: the odds are the battle test's win rate and verdict, the income is the province's, the
## arrival turn is the forecast's, the terrain is the battle's.


## Newcomer round 7 (t29: "likely win" here beside the army card's "Danger ... likely loss" read as a contradiction): a battle's glance
## names its scenario at its head, "If you march to Thornvale: fight ...", as the danger line names its own ("Danger, if they attack you
## here: ...": Forecast.IF_ATTACKED).
const IF_YOU_MARCH := "If you march to"


static func build(orders: OrdersController, army_id: String, to: String) -> Dictionary:
	return lead_with_worst(_build(orders, army_id, to), orders, army_id, to)


## Playtest note 5 (12-22): the same glance for a march that is already ordered (the order at `index` of orders.orders()), which build()
## can only refuse ("already has a move order"). The order's own forecast and sentence stand in for the click's. {} for any other order.
static func for_order(orders: OrdersController, index: int) -> Dictionary:
	var list := orders.orders()
	if index < 0 or index >= list.size() or not (list[index] is MoveOrder):
		return {}
	var o: MoveOrder = list[index]
	return lead_with_worst(_build(orders, o.army_id, o.to, index), orders, o.army_id, o.to)


## Newcomer round 16 (t6): "likely win 24/24" first and "if the Clans' ~4 come too: likely loss 0/24" under it: the player read the first,
## marched and lost the army. When rival armies next door could come and that is not a likely win (the controller's arrival_odds), the
## glance leads with that case, whatever the kind of march: "Likely loss 0/24 if the Clans' ~4 come too". Its own line goes from below,
## the rest keep their order, and "alarm" is true (ForecastGlance draws the first line in red). Any other glance is returned as it is.
static func lead_with_worst(g: Dictionary, orders: OrdersController, army_id: String, to: String) -> Dictionary:
	if not bool(g.get("ok", false)) or String(g.kind) == "unseen":
		return g
	var lines: Array = g.lines
	var at := -1
	for i in lines.size():
		if String(lines[i]).begins_with("if ") and String(lines[i]).contains(COME_TOO):
			at = i
	var worst := ""
	if at >= 0:
		worst = verdict_first(String(lines[at]))
		lines = lines.slice(0, at) + lines.slice(at + 1)
	else:
		var reach := orders.arrival_odds(army_id, to)
		if not ["capture", "empty", "own", "own_fort"].has(String(g.kind)) or bool(reach.get("safe", false)) or not Forecast.loss_risky(reach):
			return g
		var rivals := Forecast.arrivals(orders.view_state(), orders.faction_id, to)
		worst = verdict_first("if %s %s: %s %d/%d" % [Forecast.arrivals_short(orders.view_state(), rivals),
			"comes" if rivals.size() == 1 else "come", String(reach.label), int(reach.wins),
			int(reach.get("samples", AutoBattleResolver.ODDS_SAMPLES))])
		if ["capture", "empty"].has(String(g.kind)):
			var p := orders.view_state().find_province(to)
			lines = [lines[0], "+%d gold a turn if no one comes" % p.income]
		elif bool(reach.get("garrison_out", false)):
			lines = [lines[0], String(lines[2]).trim_prefix("%s %d/%d · " % [String(reach.label), int(reach.wins),
				int(reach.get("samples", AutoBattleResolver.ODDS_SAMPLES))])]
		else:
			lines = [lines[0], "lose: whole army lost"]
	g["lines"] = [worst] + lines
	g["alarm"] = true
	return g


## What an arrivals line says of its rivals ("if the Clans' ~4 come too: ..."): how lead_with_worst finds it.
const COME_TOO := " come too: "


## "if the Clans' ~4 come too: likely loss 0/24" with its verdict first: "Likely loss 0/24 if the Clans' ~4 come too".
static func verdict_first(line: String) -> String:
	var cut := line.find(": ")
	return line if cut < 0 else "%s %s" % [RulerRules._cap(line.substr(cut + 2)), line.substr(0, cut)]


static func _build(orders: OrdersController, army_id: String, to: String, queued: int = -1) -> Dictionary:
	var view := orders.view_state()
	var dest: Province = view.find_province(to) if view != null else null
	var preview := orders.move_preview(army_id, to) if queued < 0 else {"text": orders.order_text(queued)}
	var full := String(preview.get("text", ""))
	if dest == null:
		return {"ok": false, "kind": "refused", "icon": "needs-you", "lines": [full], "full": full, "codex": "move"}
	var f := orders.move_forecast(army_id, to) if queued < 0 else orders._move_forecast_at(queued)
	if not bool(f.get("ok", false)):
		var reason := String(f.get("reason", ""))
		var lines := ["%s: can't be ordered" % dest.name, reason]
		if String(f.get("code", "")) == "not_adjacent":
			# Newcomer round 6 (t26): Chimehill and Paleford looked side by side on Noonfork's board, and the march was refused. The hover
			# names where the army can go instead (the rules' own words stay in the "i").
			var here := view.find_province(view.find_army(army_id).location) if view.find_army(army_id) != null else null
			if here != null:
				if Board3D.ridge_between(here.id, dest.id):
					lines[0] = "%s: a ridge lies between, no way across" % dest.name  # players, round 2: they touch on the map
				lines[1] = "%s borders only %s." % [here.name, neighbours_text(view, here)]  # the rules' words are in the "i"
				full = "%s %s" % [full, "%s borders only %s: an army there can march to those, and nowhere else this turn." % [
					here.name, neighbours_text(view, here)]]
		return {"ok": false, "kind": "refused", "icon": "needs-you", "lines": lines,
			"full": full, "codex": "orders"}
	var arrive := arrival_text(view, f)
	var kind := orders.siege_kind(army_id, to)
	if not kind.is_empty():
		return _fort(orders, view, dest, army_id, kind, arrive, full)
	var info := orders.move_odds(army_id, to)
	var viewer := orders.faction_id
	if Forecast.is_fog_view(view) and String(FogRules.sight(view, viewer).get(to, FogRules.VEILED)) == FogRules.VEILED:
		return {"ok": true, "kind": "unseen", "icon": "sight", "lines": ["%s: out of sight" % dest.name, "it may hold anything: no odds", arrive],
			"full": full, "codex": "move"}
	var enemies := foes_at(view, viewer, to)
	if not enemies.is_empty() or bool(info.get("enemy_present", false)):
		var reward := "win: +%d gold a turn" % dest.income if dest.owner != viewer else "win: you hold it"
		var march := orders.march_odds(army_id, to)  # newcomer round 2: the one forecast of this battle, the paragraph's too
		var odds := odds_line(info)
		var ground_text := ground(dest)
		if Forecast.loss_risky(march.odds):
			reward = "lose: whole army lost"  # newcomer round 1: no retreats, said before the march (the win is in the "i")
			if bool(march.ruler):
				reward = "lose: army and ruler lost"  # newcomer round 2: the ruler fights in it (the cost is in the "i")
		elif not Forecast.loss_chance(march.odds).is_empty():
			# players, round 1: a likely win that can be lost says how often, and what is staked (the win's gold is in the "i")
			reward = "lose (%s): %s" % [Forecast.loss_chance(march.odds), "army and ruler lost" if bool(march.ruler) else "the whole army"]
			ground_text = ""
		var lines := ["%s %s: fight %s" % [IF_YOU_MARCH, dest.name, who_text(view, to, enemies)], odds,
			"%s · %s" % [ground_text, reward] if not ground_text.is_empty() else reward]
		var codex := "battle_odds" if not odds.is_empty() else "move"
		var breaks := Forecast.break_short(march.odds)
		if not breaks.is_empty() and not Forecast.loss_risky(march.odds) and Forecast.loss_chance(march.odds).is_empty():
			# Newcomer round 9 (t6): "likely win, won 21 of 24", and the army broke and was cut down to the last fighter. How often it broke
			# in the test battles, and what that costs, in place of the win's reward (that is in the "i"); the "i" opens the rule.
			lines[2] = breaks
		if not breaks.is_empty() and not Forecast.loss_risky(march.odds):
			codex = "battle_rounds"
		var more := if_more_line(march.odds)
		if not more.is_empty():
			lines[2] = more  # under fog, when the top of the range changes the verdict, that is the line (ground and cost are in the "i")
		var coming := arrivals_line(orders, army_id, to, march.odds)
		if not coming.is_empty():
			lines[2] = coming  # newcomer round 6: rivals next door could join it, and that turns the verdict (who and why are in the "i")
			lines[1] = nobody_else(march.odds, lines[1])  # newcomer round 9 (t35): which verdict is which
		elif Forecast.loss_risky(march.odds):
			var joint := orders.joint_odds(army_id, to)
			if not joint.is_empty() and not Forecast.loss_risky(joint.odds):
				lines[2] = "with %s: %s" % ["the other one here" if int(joint.count) == 1 else "%d others here" % int(joint.count), Forecast.tally(joint.odds)]
				full = "%s That is this army alone. March the others standing with it to %s too (once it has its order, its card has a button for that) and they fight as one side: %s." % [
					full, dest.name, Forecast.odds_text(joint.odds)]
		return {"ok": true, "kind": "fight", "icon": "battle", "lines": lines.filter(func(l): return not String(l).is_empty()), "full": full,
			"codex": codex}
	if dest.owner != viewer:
		var raid := AscensionRules.capture_gold(view, viewer, dest)
		var income := "+%d gold a turn if no enemy arrives too" % dest.income
		if int(raid.gold) > 0:
			income += ", +%d at once" % int(raid.gold)
		var reach := orders.arrival_odds(army_id, to)
		if not reach.is_empty():
			# Newcomer round 6 (t29): "undefended, capture it" with the Clans' ruler and six armies next door. Empty now is not safe: who can
			# come, and the odds if they do (the income and the arrival are in the "i").
			return {"ok": true, "kind": "capture", "icon": "battle" if Forecast.loss_risky(reach) else "march",
				"lines": empty_now_lines(orders.view_state(), orders.faction_id, dest.name, to, reach), "full": full,
				"codex": "battle_odds" if reach.has("label") else "move"}
		return {"ok": true, "kind": "capture", "icon": "march", "lines": ["%s: undefended, capture it" % dest.name, income, arrive], "full": full, "codex": "move"}
	var danger := own_danger_lines(orders, army_id, to, "%s: your land" % dest.name)
	if not danger.is_empty():  # newcomer round 8 (t10-t11): your own land with a rival next door is not safe either
		return {"ok": true, "kind": "own", "icon": "battle", "lines": danger, "full": full, "codex": "battle_odds"}
	return {"ok": true, "kind": "own", "icon": "march", "lines": ["%s: your land" % dest.name, arrive], "full": full, "codex": "move"}


## The siege rows (a move into a fort): what it would be, the walls or the odds, and when it arrives. The odds are the siege
## forecast's own (FortView.siege_odds, cached).
static func _fort(orders: OrdersController, view: GameState, dest: Province, army_id: String, kind: String, arrive: String, full: String) -> Dictionary:
	var viewer := orders.faction_id
	var level := SiegeRules.level_name(dest.fort_level)
	var with_move: Array = orders.orders() + orders.click_moves(army_id, dest.id)
	var lines := []
	var icon := "siege"
	match kind:
		"besiege":
			# Newcomer round 1: "besiege · storm now: likely win" read as "you fight and win". The first line says there is no battle; the
			# second the garrison you face (as fog allows: round 1 first saw Fangridge's ≈210 on turn 32) and the fighters a storm would
			# bring, counting your queued merges and other marches there (round 1, t30); the last how to fight now instead (Storm now, on
			# the army's card once the march is ordered) and the storm's odds. The rate the walls drop is in the paragraph.
			var joins := SiegeRules.besiegers(view, dest.id).any(func(a): return a.owner == viewer)
			var march := orders.march_odds(army_id, dest.id)
			var border: Dictionary = march.get("border", {})
			if not border.is_empty():
				# Newcomer round 3 (t13, t14): "no battle this turn", and the army inside marched out toward the player; they met on the border
				# and the player lost two armies and the ruler. There is no battle at the walls; there may be one on the border, and when it
				# could go against you (Forecast.loss_risky) that is what the other two lines say, with its odds (march_odds' "border"). The
				# garrison, the walls and the storm's odds are in the "i".
				lines.append("%s: %s, no fight at walls" % [dest.name, "join siege" if joins else "besiege"])
				if Forecast.loss_risky(border):
					var many := Forecast.border_rivals(view, viewer, dest.id).size() > 1
					lines.append("if the %s inside %s out at you:" % ["armies" if many else "army", "march" if many else "marches"])
					lines.append("border battle: %s" % Forecast.odds_short(border))
					return {"ok": true, "kind": kind, "icon": "battle", "lines": lines, "full": full, "codex": "swap"}
			else:
				lines.append("%s: join the siege, no battle" % dest.name if joins else "%s: besiege, no battle this turn" % dest.name)
			var g: Dictionary = FortView.garrison_facts(view, viewer, dest.id).garrison
			lines.append("garrison %s vs your %d · walls %d/%d" % [String(g.text), storm_fighters(view, viewer, dest.id, with_move), dest.walls,
				SiegeRules.walls_max(dest.fort_level)])
			var down := SiegeRules.walls_words(FortView.siege_forecast(view, viewer, dest.id, with_move))
			if not down.is_empty():  # how long, for every army there or ordered there (players, round 5, Clans)
				# without "garrison" and "of 9" it fits the strip with two large armies too
				lines[lines.size() - 1] = "%s vs your %d · walls %d, %s" % [String(g.text), storm_fighters(view, viewer, dest.id, with_move), dest.walls,
					down.trim_prefix("walls ")]
			# Newcomer round 2: the storm's odds in the one format (the line is short: "won 20 of 24", the test battles are in the "i").
			# Newcomer round 4: and what winning it costs ("Storm: likely win 24/24 · ~4 of 5 fall", in the strip's 40 characters; the words in
			# full are in the "i").
			var storm := Forecast.odds_tight(march.odds)
			lines.append("Storm: %s" % storm if not storm.is_empty() else "tick Storm now to fight, after the click")
			var coming := arrivals_line(orders, army_id, dest.id, {})
			if not coming.is_empty():  # newcomer round 6 (t23): a rival next door could fall on the besiegers (the storm is in the "i")
				lines[2] = coming
				return {"ok": true, "kind": kind, "icon": "battle", "lines": lines, "full": full, "codex": "battle_odds"}
			return {"ok": true, "kind": kind, "icon": icon, "lines": lines, "full": full, "codex": "storm"}
		"breach":
			lines.append("%s: attack through the breach" % dest.name)
			var breach := Forecast.odds_line(orders.march_odds(army_id, dest.id).odds)  # newcomer round 4: with what winning costs
			if not breach.is_empty():
				lines.append(breach)
			var coming := arrivals_line(orders, army_id, dest.id, orders.march_odds(army_id, dest.id).odds)
			if not coming.is_empty():
				if lines.size() > 1:
					lines[1] = nobody_else(orders.march_odds(army_id, dest.id).odds, lines[1])  # newcomer round 9: which verdict is which
				lines.append(coming)  # newcomer round 6: rivals next door could join it (the arrival is in the "i")
				return {"ok": true, "kind": kind, "icon": "battle", "lines": lines, "full": full, "codex": "battle_odds"}
		"empty":
			var reach := orders.arrival_odds(army_id, dest.id)
			if not reach.is_empty():  # newcomer round 6: an empty fort with rivals next door is not a free fort
				return {"ok": true, "kind": kind, "icon": "battle" if Forecast.loss_risky(reach) else icon,
					"lines": empty_now_lines(view, viewer, "%s %s" % [dest.name, level.to_lower()], dest.id, reach), "full": full,
					"codex": "battle_odds" if reach.has("label") else "siege"}
			lines.append("%s: take the empty %s" % [dest.name, level.to_lower()])
		"relief":
			# Newcomer round 2 (t15): these odds are march_odds', which the paragraph reads too: the garrison a click sends out counts.
			lines.append("%s: relieve the siege" % dest.name)
			var relief := Forecast.odds_line(orders.march_odds(army_id, dest.id).odds)  # newcomer round 4: with what winning costs
			# Newcomer round 8 (t16), ticket 15 (the owner's ruling, 2026-12-11): the whole garrison comes out to fight beside it.
			if not SiegeRules.garrison(view, dest.id).is_empty():
				lines.append("your garrison comes out with you" if dest.walls > 0 else "your garrison fights with you")
			if not relief.is_empty():
				lines.append(relief)
				var coming := arrivals_line(orders, army_id, dest.id, orders.march_odds(army_id, dest.id).odds)
				if not coming.is_empty():
					lines[lines.size() - 1] = coming  # newcomer round 6: more rivals next door could join the siege lines (the rest is in the "i")
				return {"ok": true, "kind": kind, "icon": icon, "lines": lines, "full": full, "codex": "siege"}  # the arrival is in the "i"
		_:
			# Newcomer round 8 (t10-t11, t14, t16): marching into your own keep said only "your own keep" while a rival next door could
			# come, and an army arriving at a fort you hold fights outside the walls on its own first. The danger line, as anywhere else.
			var danger := own_danger_lines(orders, army_id, dest.id, "%s: your own %s" % [dest.name, level.to_lower()])
			if not danger.is_empty():
				return {"ok": true, "kind": "own_fort", "icon": "battle", "lines": danger, "full": full, "codex": "relief"
					if bool(orders.arrival_odds(army_id, dest.id).get("garrison_out", false)) else "battle_odds"}
			lines.append("%s: your own %s" % [dest.name, level.to_lower()])
			icon = "walls"
	lines.append(arrive)
	return {"ok": true, "kind": kind if kind != "own" else "own_fort", "icon": icon, "lines": lines, "full": full,
		"codex": "storm" if kind == "besiege" else "siege"}


## "Vigilmere and Ashgate": the provinces next to `p`, by name, in map order.
static func neighbours_text(view: GameState, p: Province) -> String:
	var names := []
	for q in view.provinces:
		if p.neighbors.has(q.id):
			names.append(q.name)
	return RulerRules._and_list(names)


## Ticket 15: about how many characters the card's bold first line shows before it is cut.
const HEAD_CHARS := 38


## Newcomer round 8 (t10-t11, t14, t16): the lines for a march into your own province or fort when rival armies you can see next door could
## come this turn (the controller's arrival_odds, the same forecast the "empty now" lines read): where, who could come, and the odds if
## they do. At your own fort with its walls up and a garrison inside, the garrison comes out to fight beside the arriving army (ticket 15,
## Forecast.GARRISON_RULE), and the lines say so with that fight's own odds, the garrison counted. [] when nobody could come or what you
## bring far outweighs them.
static func own_danger_lines(orders: OrdersController, army_id: String, to: String, lead: String) -> Array:
	var reach := orders.arrival_odds(army_id, to)
	if reach.is_empty() or bool(reach.get("safe", false)) or not reach.has("label"):
		return []
	var view := orders.view_state()
	var rivals := Forecast.arrivals(view, orders.faction_id, to)
	var come := "%s %s" % [Forecast.arrivals_short(view, rivals), "comes" if rivals.size() == 1 else "come"]
	var dest := view.find_province(to)
	if bool(reach.get("garrison_out", false)):
		# Newcomer rounds 8-11 fought alone outside the walls; ticket 15 (the owner's ruling): the garrison comes out with it, and the odds
		# count the garrison.
		# The card's bold first line shows about HEAD_CHARS before it is cut ("Stonegate: your garrison comes out wi…").
		var head := "%s: garrison fights with you" % dest.name
		if head.length() > HEAD_CHARS:
			head = "%s: with your garrison" % dest.name
		return [head, "if %s:" % come, loss_verdict(reach)]
	return ["%s, but not safe" % lead, "if %s:" % come, Forecast.odds_line(reach)]


## The verdict of a fight at your own fort (Forecast.arrival_odds with "garrison_out"): a likely loss says every fighter of yours there
## falls, the garrison's too ("likely loss 3/24 · all 28 of yours fall"); otherwise the odds and the fighters that fall (Forecast.odds_line).
static func loss_verdict(odds: Dictionary) -> String:
	if Forecast.loss_risky(odds) and String(odds.get("label", "")) == "likely loss":
		var n := int(odds.get("fighters", 0))
		return "likely loss %d/%d · %s" % [int(odds.wins), int(odds.get("samples", AutoBattleResolver.ODDS_SAMPLES)),
			"your 1 fighter falls" if n == 1 else "all %d of yours fall" % n]
	return Forecast.odds_line(odds)


## Newcomer round 6 (t29): the lines for a place that is empty now but that rival armies next door could reach this turn (`reach`, the
## controller's arrival_odds): "Redfallow: empty now, but not safe", who ("the Clans' ruler (~30) + 5 more next door"), and the odds
## if they come in the one format ("if they come: likely loss · won 3 of 24"), or that what you bring far outweighs them.
static func empty_now_lines(view: GameState, viewer: String, place: String, to: String, reach: Dictionary) -> Array:
	var rivals := Forecast.arrivals(view, viewer, to)
	var come := "if it comes" if rivals.size() == 1 else "if they come"
	var verdict := "you far outnumber %s" % ("it" if rivals.size() == 1 else "them") if bool(reach.get("safe", false)) else Forecast.odds_short(reach)
	return ["%s: empty now, but not safe" % place, "%s next door" % Forecast.arrivals_short(view, rivals), "%s: %s" % [come, verdict]]


## A glance line for a battle or siege march when rival armies next door could join this turn and that would make it worse than `odds`
## (the march's own odds; {} when it has none, as a siege with no battle): "if the Clans' ~30 come: likely loss 3/24" (the armies next door;
## who and where are in the "i"). "" when
## nobody could come, or their coming would not turn a likely win into anything else.
static func arrivals_line(orders: OrdersController, army_id: String, to: String, odds: Dictionary) -> String:
	var reach := orders.arrival_odds(army_id, to)
	if reach.is_empty() or bool(reach.get("safe", false)) or not Forecast.loss_risky(reach):
		return ""
	if not odds.is_empty() and Forecast.loss_risky(odds) and String(odds.get("label", "")) == String(reach.label):
		return ""  # no worse than what the line above says already
	var view := orders.view_state()
	var rivals := Forecast.arrivals(view, orders.faction_id, to)
	var n := 0
	for a in rivals:
		n += Forecast.fighters_of(a)
	var owners := []
	for a in rivals:
		if not owners.has(a.owner):
			owners.append(a.owner)
	var who := RulerRules._possessive(TurnReportText.faction_short(view, String(owners[0]))) if owners.size() == 1 else "rivals'"
	if int(reach.get("top_count", 0)) > 0:  # lost only at the most that was glimpsed, those standing there counted too
		return "if %s neighbours, up to %d in all," % [who, int(reach.top_count)] + COME_TOO + Forecast.tally(reach)
	return "if %s ~%d" % [who, n] + COME_TOO + Forecast.tally(reach)


## Newcomer round 9 (t35): one glance carried "likely win 18/24" and "if the Clans' ~51 come: likely loss 0/24", and which was which was not
## plain. With an arrivals line under it, the march's own verdict says it counts nobody else: "if no one else comes: likely win 18/24".
## `fallback` (the line as it was) when there are no odds.
static func nobody_else(odds: Dictionary, fallback: String) -> String:
	if odds.is_empty() or not odds.has("label"):
		return fallback
	return "if no one else comes: %s" % Forecast.tally(odds)


## The fighters of `viewer`'s that a storm of `pid` would bring: every army of theirs there or marching in with `orders`, on `view` (the
## board after the queued musters), units, commanders and a ruler.
static func storm_fighters(view: GameState, viewer: String, pid: String, orders: Array) -> int:
	var coming := {}
	for o in orders:
		if o is MoveOrder and o.to == pid:
			coming[o.army_id] = true
	var n := 0
	for a in view.armies:
		if a.owner == viewer and (a.location == pid or coming.has(a.id)):
			n += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
	return n


## "likely win · won 20 of 24 test battles" (Forecast.odds_words, the one odds format: newcomer round 2) from a battle test, or with what
## winning costs, "likely win · won 20 of 24 · about 4 of your 5 fighters fall" (Forecast.odds_line: newcomer round 4); "" when there is no battle.
static func odds_line(info: Dictionary) -> String:
	var odds: Dictionary = info.get("odds", {})
	if odds.is_empty():
		return ""
	if bool(odds.get("no_odds", false)):
		return "no odds: out of sight"
	return Forecast.odds_line(odds)


## Under fog, the top of what you glimpsed, only when it changes the verdict: "if they have as many as 20: likely loss" (the test
## battles are in the "i"); "" otherwise.
static func if_more_line(odds: Dictionary) -> String:
	var top: Dictionary = odds.get("top", {})
	if Forecast.odds_if_more(odds).is_empty():
		return ""
	return "if they have as many as %d: %s" % [int(odds.get("top_count", 0)), String(top.label)]


## The terrain the defender fights on, in the battle's own numbers: "hills +1/+1" is +1 defense and +1 attack; a fort's walls are the siege rows'.
static func ground(p: Province) -> String:
	if p.fort_level > 0:
		return ""
	var bonus: Dictionary = AutoBattleResolver.TERRAIN.get(p.terrain, {})
	var defense := int(bonus.get("defense", 0))
	var attack := int(bonus.get("attack", 0))
	if defense == 0 and attack == 0:
		return p.terrain
	return "%s +%d/+%d" % [p.terrain, defense, attack]


## The owners of the armies standing in `pid` that are not `viewer`'s, other than ones only remembered (a ghost under fog), sorted.
static func foes_at(view: GameState, viewer: String, pid: String) -> Array:
	var out := []
	for a in view.armies:
		if a.location == pid and a.owner != viewer and String(a.seen.get("level", "")) != FogData.MEMORY and not out.has(a.owner):
			out.append(a.owner)
	out.sort()
	return out


## "the Free Holds" for a neutral garrison, "the Thornmane Clans" for a faction's army (and "X and Y" for two).
static func who_text(view: GameState, pid: String, owners: Array) -> String:
	if owners == [IndependentData.FACTION_ID] and view.garrison_at(pid) != null:
		return "the %s" % IndependentData.FACTION_NAME
	var names := []
	for fid in owners:
		var f := view.find_faction(String(fid))
		names.append(("the %s" % f.faction_name) if f != null else "an army")
	return " and ".join(names) if not names.is_empty() else "the army there"


## "there at the start of turn 3" (a road move says how it goes): the forecast's own arrival turn.
static func arrival_text(view: GameState, f: Dictionary) -> String:
	var turn := int(f.get("arrival_turn", 0))
	var by := ""
	if not String(f.get("via", "")).is_empty():
		var via := view.find_province(String(f.via))
		by = "by road through %s, " % (via.name if via != null else "the road")
	return "%sthere at the start of turn %d" % [by, turn]
