class_name OrderMarks
extends RefCounted
## UX-4 (design/UX_WAR_TABLE.md §3.4, issue #213): what each queued order of the viewing faction looks like on the board and in the
## tray. Pure: no nodes, and it only reads the OrdersController (which reads the GameState), so the numbers, the places and the words
## are tested without a scene and the two boards and the tray all draw from the same list.
##
## A MARK is one dictionary per queued order, in orders() order:
##   index     the order's index in orders()
##   number    its number: given when the order was, kept for the turn (ticket 01); 0 for a realm order (research, spellbook, mandate)
##   class     "march", "recruit", "fortify", "siege" (a storm or a sally), "ritual", "muster" (a split, transfer, merge or swap),
##             "research", "spellbook" or "mandate", or "raid" (12-30: a den's raid)
##   realm     true for the three that have no number
##   icon      the UiIcons name the token wears
##   label     the tray token's short words ("Westwatch", "Spearmen", "Merge")
##   board     the board token's short words ("+2 units", "Keep", "Storm"); "" for a march, whose token is its number alone
##   place     the province the order's mark stands in and a click on its token focuses: where the army starts a march, the fort a
##             recruit is made at, the province fortified, stormed or the target of a ritual, the province a muster happens in;
##             "" for a realm order, which stands nowhere
##   army      the army it is about (a march, a sally, a ritual's caster, a muster's source), "" when it has none
##   to, via   a march's destination and the province a road move goes through
##   units     a recruit's one unit
##   unit      a recruit's unit type id, and unit_name its whole name (the tray folds a run of the same recruit into one token)
## A BOARD MARK folds every recruit made at one place into one token (several recruits at a capital are one block of ghosts), and
## has "indices", "numbers" and "units" instead of one index and number (board_marks).
##
## Ticket 01: a number stays with its order for the turn. Cancelling an order leaves its number as a gap (gap_marks: the tray shows
## it as an empty slot), and a road move sent another way keeps its number. A new list is read from the controller each time
## (marks), so nothing here can go stale.

const CLASS_ICON := {
	"march": "march", "recruit": "recruit", "fortify": "walls", "siege": "siege", "ritual": "magic", "muster": "muster",
	"research": "research", "spellbook": "codex", "mandate": "ruler", "raid": "march",
}
## The plain name of each class, for a token's tooltip title and its card's header.
const CLASS_NAME := {
	"march": "March", "recruit": "Recruit", "fortify": "Fortify", "siege": "Storm or sally", "ritual": "Ritual", "muster": "Muster",
	"research": "Research", "spellbook": "Battle spellbook", "mandate": "Mandate", "raid": "Raid",
}
## What a tooltip ends with: why the numbers move, and what a token without one is.
const RENUMBER_NOTE := "An order keeps its number all turn: cancel one and the others keep theirs, on the board and here (the tray shows the cancelled number as an empty slot). Right-click a token, or press its cross, to cancel it."
## Ticket 01: the hover of a cancelled number's empty slot in the tray.
const GAP_NOTE := "You cancelled this order. Its number stays empty for the rest of the turn so your other orders keep theirs: the number you read on the board a moment ago still means the same order."
const REALM_NOTE := "A realm order has no number: you give one a turn, and a new one replaces it in place."
## A label longer than this is cut (the tray token's text; the tooltip has the rest). Newcomer round 3 (1280x720): at 14 it cut
## "Storm Blackwood" and "2 Sunstone Adepts" to "Storm Blackwo…" with the tray half empty: the token has room for 150 px of words
## (OrderToken.LABEL_MAX, about 20 letters), and where the tray has no room for every token's words it shows them all as number and
## icon instead (OrderTray's fit), so a word is only ever cut past what a token can hold, with the whole of it on hover.
const LABEL_MAX := 20


## The class of an order (CLASS_ICON's keys).
static func class_of(order) -> String:
	if order is MoveOrder:
		return "march"
	if order is RecruitOrder:
		return "recruit"
	if order is FortifyOrder or order is DefendOrder:  # 12-22: a levy raised wears the fortify mark
		return "fortify"
	if order is SiegeOrder:
		return "siege"
	if order is RaidOrder:  # 12-30: a den's raid
		return "raid"
	if order is CastOrder:
		return "ritual"
	if order is MusterOrder:
		return "muster"
	if order is ResearchOrder:
		return "research"
	if order is SpellbookOrder:
		return "spellbook"
	if order is WaxOrder:  # 12-31: a pillar and the snuffers are rites on the land; carrying is the army's own business
		return "ritual" if order.action in [WaxOrder.PILLAR, WaxOrder.SNUFF] else "muster"
	if order is SacrificeOrder or order is RiteOrder:  # 12-23: the ruler's own orders
		return "mandate"
	return ""


## Every queued order of `c`'s faction as a mark, in orders() order. [] with no controller or no state.
static func marks(c: OrdersController) -> Array:
	var out := []
	if c == null or c.state == null:
		return out
	var list := c.orders()
	for i in list.size():
		var o = list[i]
		var cls := class_of(o)
		if cls.is_empty():
			continue
		var number := c.number_of(i)
		var m := {"index": i, "number": number, "class": cls, "realm": not OrdersController.is_placed(o), "icon": String(CLASS_ICON[cls]),
			"label": "", "board": "", "place": "", "army": "", "to": "", "via": "", "units": 0}
		_describe(c, i, o, m)
		m["label"] = _cut(String(m.label))
		out.append(m)
	return out


## The mark of the order at `index`, or {} when there is none.
static func mark_at(c: OrdersController, index: int) -> Dictionary:
	for m in marks(c):
		if int(m.index) == index:
			return m
	return {}


## The province an order's mark stands in ("" for a realm order or an order that is no longer there).
static func place_of(c: OrdersController, index: int) -> String:
	return String(mark_at(c, index).get("place", ""))


## The marks the BOARD draws: the realm orders are not on the board; every recruit made at one place is one token; each of the
## others is its own. Each has "indices", "numbers" (ascending) and, for a recruit token, "units", and "board" is its words.
static func board_marks(all: Array) -> Array:
	var out := []
	var by_place := {}
	for m in all:
		if bool(m.realm):
			continue
		var board_mark: Dictionary = (m as Dictionary).duplicate()
		board_mark["indices"] = [int(m.index)]
		board_mark["numbers"] = [int(m.number)]
		if String(m["class"]) == "recruit":
			var key := String(m.place)
			if by_place.has(key):
				var into: Dictionary = by_place[key]
				into.indices.append(int(m.index))
				into.numbers.append(int(m.number))
				into.units = int(into.units) + int(m.units)
				into.board = "+%s" % TooltipText.count(int(into.units), "unit")
				continue
			by_place[key] = board_mark
		out.append(board_mark)
	return out


## The marks the TRAY shows (newcomer round 2: eight recruits were eight tokens, and the strip scrolled the first orders out of sight):
## a run of recruits of the same unit at the same place, one after another in the list, is one token, "×5 Tuskers" numbered "4-8";
## every other order is its own token. Only a run folds, so a token's numbers are always one range and the tokens keep the list's
## order. Each has "indices" and "numbers" (ascending) and "units", like a board mark.
static func tray_marks(all: Array) -> Array:
	var out := []
	var by_number: Array = all.filter(func(m): return not bool(m.realm))
	by_number.sort_custom(func(a, b): return int(a.number) < int(b.number))  # ticket 01: a changed road move keeps its number, not its place
	for m in by_number + all.filter(func(m): return bool(m.realm)):
		var mark: Dictionary = (m as Dictionary).duplicate()
		mark["indices"] = [int(m.index)]
		mark["numbers"] = [int(m.number)]
		var last: Dictionary = out.back() if not out.is_empty() else {}
		if String(m["class"]) == "recruit" and not last.is_empty() and String(last["class"]) == "recruit" \
				and String(last.get("unit", "")) == String(m.get("unit", "")) and String(last.place) == String(m.place) \
				and int(last.numbers.back()) + 1 == int(m.number):
			last.indices.append(int(m.index))
			last.numbers.append(int(m.number))
			last.units = int(last.units) + int(m.units)
			last.label = "×%d %s" % [last.indices.size(), _cut(String(m.get("unit_name", m.label)))]
			continue
		out.append(mark)
	return out


## Ticket 01: `tray` (tray_marks) with a gap mark where a number was cancelled: {"gap": true, "number", "numbers": [n], "class": "gap",
## "realm": false, "index": -1, "indices": []}, each before the first token with a higher number (the realm tokens stay last).
static func with_gaps(tray: Array, gaps: Array) -> Array:
	var out := []
	var left := gaps.duplicate()
	for m in tray:
		while not left.is_empty() and (bool(m.realm) or int(left[0]) < int(m.numbers[0])):
			out.append(gap_mark(int(left.pop_front())))
		out.append(m)
	for n in left:
		out.append(gap_mark(int(n)))
	return out


static func gap_mark(number: int) -> Dictionary:
	return {"gap": true, "number": number, "numbers": [number], "class": "gap", "realm": false, "index": -1, "indices": [],
		"icon": "", "label": "", "board": "", "place": "", "army": "", "to": "", "via": "", "units": 0}


## "3", "3, 6", "3-5": a token's number or numbers in words.
static func numbers_text(numbers: Array) -> String:
	var parts := []
	var i := 0
	while i < numbers.size():
		var j := i
		while j + 1 < numbers.size() and int(numbers[j + 1]) == int(numbers[j]) + 1:
			j += 1
		parts.append(str(numbers[i]) if j == i else ("%d, %d" % [numbers[i], numbers[j]] if j == i + 1 else "%d-%d" % [numbers[i], numbers[j]]))
		i = j + 1
	return ", ".join(parts)


## A token's tooltip (playtest note 5, 12-22): its title ("2 · March" or "Research · a realm order"), the order in one line, a march's
## glance lines and where the rest is: OrderGlance.tip, a few lines that fit any window. It was the whole sentence, the breakdown behind
## its numbers and the numbering note, thirty-five lines for a march under fog.
static func tip(c: OrdersController, index: int) -> String:
	return OrderGlance.tip(c, index)


## The tooltip of a board token that folds several recruits (OrderMarks.board_marks): its numbers, each order's sentence, and what the
## gold comes to.
static func group_tip(c: OrdersController, board_mark: Dictionary) -> String:
	var out := ["%s · %s" % [numbers_text(board_mark.numbers), String(CLASS_NAME.get(String(board_mark["class"]), ""))]]
	for i in board_mark.indices:
		out.append("%d. %s" % [c.number_of(int(i)), OrderGlance.line(c, int(i))])
	out.append(OrderGlance.gold_line(c))
	return TooltipText.capped("\n".join(out))


# --- what each class says -------------------------------------------------------------------------------------------

static func _describe(c: OrdersController, i: int, o, m: Dictionary) -> void:
	var st: GameState = c.state
	var board: GameState = c.view_state()
	if o is MoveOrder:
		var a: Army = board.find_army(o.army_id)
		m.army = o.army_id
		m.to = o.to
		m.via = o.via if o.is_road_move() else ""
		m.place = a.location if a != null else ""
		m.label = _pname(st, o.to)
		m.board = ""  # the board shows only its number, in the middle of the arrow
	elif o is RecruitOrder:
		m.place = recruit_place(c, o)
		m.units = 1
		m.unit = o.unit_type_id
		m.unit_name = _unit_name(c, o.unit_type_id)
		m.label = m.unit_name
		m.board = "+1 unit"
	elif o is FortifyOrder:
		var p: Province = st.find_province(o.province)
		m.place = o.province
		m.label = _pname(st, o.province)
		m.board = SiegeRules.level_name(mini((p.fort_level if p != null else 0) + 1, FortData.MAX_BUILT))
	elif o is WaxOrder:  # 12-31
		var bearer: Army = board.find_army(o.army_id)
		m.army = o.army_id
		m.place = o.province if o.action == WaxOrder.SNUFF else (bearer.location if bearer != null else "")
		m.label = _pname(st, m.place)
		m.board = {WaxOrder.CARRY: "Carry the dead", WaxOrder.RAISE: "Raise the dead", WaxOrder.PILLAR: "Raise a pillar", WaxOrder.SNUFF: "Snuff the Wake"}.get(o.action, "")
	elif o is RaidOrder:  # 12-30: its mark stands where it strikes
		m.place = o.to
		m.label = "Raid %s" % _pname(st, o.to)
		m.board = "Raid"
	elif o is DefendOrder:  # 12-22
		m.place = o.province
		m.label = _pname(st, o.province)
		m.board = "+1 defense"
	elif o is SiegeOrder:
		var where: String = o.province
		if o.is_sally():
			var a2: Army = board.find_army(o.army_id)
			m.army = o.army_id
			where = a2.location if a2 != null else ""
		m.place = where
		m.board = "Storm" if o.is_storm() else "Sally"
		m.label = "%s %s" % [m.board, _pname(st, where)]
	elif o is CastOrder:
		var a3: Army = board.find_army(o.army_id)
		m.army = o.army_id
		m.place = o.target if not o.target.is_empty() else (a3.location if a3 != null else "")
		m.label = MagicRules.spell_name(o.ritual)
		m.board = m.label
	elif o is MusterOrder:
		var before: GameState = c.muster_board_before(i)
		var from_army: Army = before.find_army(o.from_army)
		m.army = o.from_army
		m.place = from_army.location if from_army != null else ""
		m.label = muster_word(o)
		m.board = m.label
		if o.is_transfer() and not o.is_new_army():  # players, round 1 (t9): six tokens that all read "Transfer"
			m.label = "%d to %s" % [o.units.size() + (1 if o.commander else 0), TurnReportText.army_name(before, o.to_army, c.faction_id).get_slice(" ", TurnReportText.army_name(before, o.to_army, c.faction_id).get_slice_count(" ") - 1)]
	elif o is ResearchOrder:
		m.label = AscensionRules.node_name(o.node_id)
	elif o is SpellbookOrder:
		m.label = "Spellbook"
	elif o is SacrificeOrder:
		m.label = RulerRules.mandate_name(o.mandate_id)
	elif o is RiteOrder:  # 12-23
		m.label = RulerRules._cap(RiteRules.rite_name(c.faction_id).trim_prefix("the "))


## "Split", "Transfer", "Merge" or "Swap": what a muster does, in one word.
static func muster_word(o: MusterOrder) -> String:
	match o.kind:
		MusterOrder.MERGE:
			return "Merge"
		MusterOrder.SWAP:
			return "Swap"
	return "Split" if o.is_new_army() else "Transfer"


## Where a recruit order is made (the board's ghost block stands there): the capital, a fort of the faction's, or where the ruler is
## (Warband Muster). Plan_of_orders in the 3D board reads the same rule.
static func recruit_place(c: OrdersController, o: RecruitOrder) -> String:
	var st: GameState = c.state
	var f: Faction = st.find_faction(c.faction_id)
	if f == null:
		return ""
	if o.is_with_ruler():
		var ra := RulerRules.ruler_army(st, c.faction_id)
		return ra.location if ra != null else ""
	if st.sieges:
		return SiegeRules.recruit_place(st, f, TurnResolver.recruit_at(st, f, o))
	return f.capital


static func _pname(st: GameState, province_id: String) -> String:
	var p: Province = st.find_province(province_id) if st != null else null
	return p.name if p != null else ""


static func _unit_name(c: OrdersController, unit_type_id: String) -> String:
	var f: Faction = c.state.find_faction(c.faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id, c.state) if f != null else null
	return ut.name if ut != null else "Unit"


static func _cut(text: String) -> String:
	return text if text.length() <= LABEL_MAX else text.left(LABEL_MAX - 1).strip_edges() + "…"
