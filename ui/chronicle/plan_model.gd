class_name PlanModel
extends RefCounted
## UX-5 (design/UX_WAR_TABLE.md §5.3): the Chronicle's Plan side, as pure code: what the Plan page lists for the person giving
## orders. It reads only an OrdersController (the viewer's own orders this turn, priced and forecast on the state as the viewer sees
## it) and ChronicleModel, so every word is one the tray, the board's marks and the cards already say:
##   - the sentences: the placed orders by their number (the tray's, OrdersController.number_of), then the realm orders. Each is the
##     order's own sentence with its forecast (OrdersController.order_text: the battle odds of a march into a fight, a recruit's price
##     and the gold it leaves, research's finish turn), and its tooltip is the tray token's (OrderMarks.tip: the sentence, the breakdown
##     behind its numbers, the numbering note). Nothing here forecasts anything itself.
##   - the checks: the current-state needs as Needs-you cards, from the one pure function the Read side uses (ChronicleModel.needs and
##     need_items), so an order queued this turn that answers a need takes its card away on both sides. (The spec calls these "today's
##     end-turn warnings"; the game has none besides these needs.)
##   - the gold after the orders (OrdersController.gold_after_recruits, the tray's last token).
##
## A sentence this long or shorter shows whole (research with its finish turn, a recruit with its price); a longer one shows its first sentence.
const WHOLE := 140

## A SENTENCE is {"index" (into orders()), "number" (0 for a realm order), "realm", "class" (OrderMarks.class_of), "title" (its class's
## name: "March"), "icon" (UiIcons), "text" (the whole sentence, order_text), "head" (the sentence, or its first sentence when it is
## longer than WHOLE: the order itself), "forecast" (a march into a fight: the battle odds line as order_text has it, cut to its first sentence; "" for
## the rest), "risky" (that forecast is a likely loss: the page writes it in red), "tip", "codex" (its codex entry), "place" (the province its board mark stands in, "" for a realm order)}. The page shows
## the head and the forecast, the whole sentence and its breakdown on hover: the essential line visible, the rest a hover away.

## When the seal opens the Plan first: ChronicleSettings.review, and whether this is the player's first game.
static func review_on(mode: String, first_game: bool) -> bool:
	return mode == "always" or (mode == "first_game" and first_game)


## Every order `c` has queued, as sentences: the placed ones by number, then the realm ones in the order they were given.
static func sentences(c: OrdersController) -> Array:
	var out := []
	if c == null or c.state == null:
		return out
	for i in c.placed_indices() + c.realm_indices():
		out.append(sentence(c, int(i)))
	return out


static func sentence(c: OrdersController, index: int) -> Dictionary:
	var o = c.orders()[index]
	var cls := OrderMarks.class_of(o)
	var number := c.number_of(index)
	var text := c.order_text(index)
	var forecast := ""
	var risky := false  # newcomer round 17 (t4): a 5 in 24 attack stood in the Plan looking like a good one
	if o is MoveOrder:
		var odds := c.move_odds(o.army_id, o.to)
		var line := String(odds.get("line", ""))
		if (bool(odds.get("enemy_present", false)) or bool(odds.get("fog", false))) and line != OrdersController.NO_ENEMY_TEXT and text.contains(line):
			forecast = first_sentence(line).get_slice(" ⓘ", 0).strip_edges()  # the fog forecast's ⓘ: its guesses are in the tooltip
			risky = String((odds.get("odds", {}) as Dictionary).get("label", "")) == "likely loss"
	# Playtest note 5 (12-22): one line an order, the tray's grammar ("→ Thornvale · turn 3 · likely win"); the verdict is in the line, so
	# there is no second line. The whole sentence is still "text".
	var head := OrderGlance.line(c, index)
	if o is MoveOrder:  # which army: three lines read "→ Thistlemead · turn 4 · likely win" (players, round 5, two of three)
		var mover := c.view_state().find_army(o.army_id)
		if mover != null:
			var who := RulerRules.current_name(c.view_state(), c.faction_id) if mover.ruler != null else ArmyPanel.short_name(TurnReportText.army_name(c.view_state(), o.army_id, c.faction_id))
			head = "%s %s" % [RulerRules._cap(who.trim_prefix("the ")), head]
	forecast = ""
	risky = risky or OrderGlance.risky(c, index)
	return {"index": index, "number": number, "realm": number == 0, "class": cls, "title": String(OrderMarks.CLASS_NAME.get(cls, "Order")),
		"icon": String(OrderMarks.CLASS_ICON.get(cls, "orders")), "text": text, "head": head, "forecast": forecast, "risky": risky,
		"tip": OrderMarks.tip(c, index), "codex": TooltipText.codex_for(c.order_codex_kind(index), c.order_breakdown(index)),
		"place": OrderMarks.place_of(c, index), "gold": int(c._recruit_result_at(index).get("cost", 0)) if o is RecruitOrder else 0}


## Playtest note 5 part 2 (12-22): the lines the page draws. The same recruit ordered several times at one place is one line,
## "Recruit Crossbowmen ×2 · 20 gold" (the gold is the sum), numbered by all of them ("2–3"). Every other order is its own line. A ROW is
## its first sentence with "count", "indexes" and "numbers" (all of the group's), "span" (the numbers in words: "2–3", "2, 5"; "" for one)
## and "head" rewritten for a group. The sentences themselves are untouched: one an order.
static func rows(list: Array) -> Array:
	var out := []
	var at := {}  # group key -> index into out
	for s in list:
		var key := "%s|%s" % [String(s.get("head", "")), String(s.get("place", ""))]
		if String(s.get("class", "")) == "recruit" and at.has(key):
			var g: Dictionary = out[int(at[key])]
			g["count"] = int(g.count) + 1
			(g.indexes as Array).append(int(s.index))
			(g.numbers as Array).append(int(s.number))
			g["gold"] = int(g.gold) + int(s.get("gold", 0))
			continue
		var row: Dictionary = (s as Dictionary).duplicate()
		row["count"] = 1
		row["indexes"] = [int(s.index)]
		row["numbers"] = [int(s.number)]
		row["span"] = ""
		if String(s.get("class", "")) == "recruit":
			at[key] = out.size()
		out.append(row)
	for row in out:
		if int(row.count) < 2:
			continue
		var head := String(row.head)
		var tail := head.get_slice(" · ", head.get_slice_count(" · ") - 1)
		row["head"] = "%s ×%d · %s" % [head.left(head.length() - tail.length() - 3), int(row.count), "%d gold" % int(row.gold) if int(row.gold) > 0 else tail]
		row["span"] = span(row.numbers)
		row["tip"] = "%s\n\nOrders %s: the same order %d times, %d gold in all. The cross takes one back." % [TooltipText.capped(String(row.tip), TooltipText.MAX_LINES - 3), String(row.span), int(row.count), int(row.gold)]
	return out


## Order numbers in words: [2, 3, 4] is "2–4", [2, 5] is "2, 5", [2, 3, 6] is "2–3, 6".
static func span(numbers: Array) -> String:
	var parts := []
	var i := 0
	while i < numbers.size():
		var j := i
		while j + 1 < numbers.size() and int(numbers[j + 1]) == int(numbers[j]) + 1:
			j += 1
		parts.append(str(int(numbers[i])) if j == i else "%d–%d" % [int(numbers[i]), int(numbers[j])])
		i = j + 1
	return ", ".join(parts)


## The first sentence of `text`: up to the first full stop outside brackets that is followed by a space and a capital letter or a digit
## (so "(Spearmen, Knights)" and "1.5" stay whole). The whole text when it is one sentence.
static func first_sentence(text: String) -> String:
	var depth := 0
	for i in text.length():
		var ch := text[i]
		if ch == "(":
			depth += 1
		elif ch == ")":
			depth = maxi(0, depth - 1)
		elif ch == "." and depth == 0 and i + 2 < text.length() and text[i + 1] == " ":
			var nx := text[i + 2]
			if nx == nx.to_upper() and nx != nx.to_lower() or nx.is_valid_int():
				return text.substr(0, i + 1)
	return text


## `text` up to the end of the first sentence that contains `needle` (the whole text when none does).
static func through_sentence_with(text: String, needle: String) -> String:
	var rest := text
	var out := ""
	while not rest.is_empty():
		var one := first_sentence(rest)
		out += one
		if one.contains(needle):
			return out
		rest = rest.substr(one.length())
	return text


## The checks: the viewer's current-state needs (ChronicleModel.needs, with the orders queued now) as Needs-you announcements.
static func checks(state: GameState, viewer: String, report_turn: int, orders: Array) -> Array:
	if state == null or viewer.is_empty():
		return []
	return ChronicleModel.need_items(ChronicleModel.needs(state, viewer, report_turn, orders), state, report_turn)


## "\nSworn Vassals: Willowfield joins you" under the Plan's gold, "" without that mandate. Players, round 2 (Clans, t8): "the vassal pennant is
## not on the map any more and no province joined; nothing told me why". The why is Forecast.vassal's, on the gold's hover and here in short.
static func vassal_line(c: OrdersController) -> String:
	for v in c.vassal_forecasts():
		if String(v.faction) != c.faction_id:
			continue
		if String(v.province).is_empty():
			return "\n" + String(v.text)
		var p := c.view_state().find_province(String(v.province))
		return "\n%s: %s %s" % [RulerRules.mandate_name(LeaderRules.vassal_mandate(c.view_state(), c.faction_id)), p.name, "is sought by a rival too, so joins nobody" if not (v.contested_with as Array).is_empty() else "joins you this turn"]
	return ""


## The Plan as the page draws it: {"sentences", "checks", "gold" (the gold after the orders, in words), "gold_tip"}. Empty lists and
## words for nobody (no controller, or nobody in particular looking).
static func build(c: OrdersController, state: GameState, viewer: String, report_turn: int) -> Dictionary:
	if c == null or c.state == null or viewer.is_empty():
		return {"sentences": [], "checks": [], "gold": "", "gold_tip": ""}
	var g := c.gold_after_recruits()
	var dead := DeadRules.plan_words(c.view_state(), viewer, c.orders(), int(g.get("gold_after", -1)))  # 12-22: what standing still raises
	return {"sentences": sentences(c), "checks": checks(state, viewer, report_turn, c.orders()),
		"gold": OrderGlance.gold_line(c) + vassal_line(c) + ("\n" + dead if not dead.is_empty() else ""),  # note 5: numbers; the sentence is the hover
		"gold_tip": TooltipText.capped(TooltipText.wrap_text(String(g.get("text", ""))) + "\n\n" + TooltipText.from_breakdown(c.gold_breakdown()))}
