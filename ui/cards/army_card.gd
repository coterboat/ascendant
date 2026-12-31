class_name ArmyCard
extends CardBase
## UX-3 (design/UX_WAR_TABLE.md §3.1): the army card. Click an army and you manage troops: where they go, how they are split up,
## and which armies join (the last is ARM-1's, and has its place here but no behaviour yet). Top to bottom:
##   - the header: the army's name as the turn report calls it, where it is, and who is in it;
##   - the portraits (UnitStrip) with their hit-point bars, the commander and a ruler framed in gilt;
##   - strength (its breakdown on hover, as it was: a size guide, the move forecast has the real odds), the unit count, and under
##     fog how far it sees;
##   - the army's own orders, as the orders list words them, with their forecasts;
##   - the actions, the order types the army really owns, each calling today's flow through the map screen:
##       March          MoveOrder: the card collapses to a slim strip while you pick the destination (SelectionCards.begin_march)
##       Change route   a road MoveOrder only (change_via): sends it through its other legal province
##       Storm / Sally  at a fort it besieges or that besieges it: opens the fort panel (SiegeOrder: Storm now or wait, or Sally)
##       Cast a ritual  when a caster stands in it: the cast dialog
##       Cancel order   withdraws its order (cancel_order)
##   - the commander and the fighters by kind, each with its breakdown, the magic lines (blessing, summoned fading, casters and
##     their spells) and, for a ruler's army, the ruler's numbers and the Ruler panel button;
##   - your other armies in the same province (ArmyRow), each on its own row of portraits: where ARM-1 will put drag, Split,
##     Merge all and Swap commanders.
## A rival's army shows what FogView allows and no actions: under fog its sighting (the range of every kind, last turn's
## sighting, how to see it exactly), and without fog what the side panel always showed of it.

const STRENGTH_GUIDE := "For your real chances, select one of your armies next to this one and hover its province: the move forecast fights that battle with the full rules and shows the odds."

var army_id := ""
var panel: PanelContainer = null
var action_row: HBoxContainer = null  # the pinned row: the buttons (actions), then the Storm now slot at its right end
var actions: HFlowContainer = null
var storm_slot: VBoxContainer = null  # ticket 17: the right end of the action row: Storm now first, then Change route and the cancels
var march_button: Button = null
var bring_button: Button = null  # sends the armies standing with this one after it
var recruit_button: Button = null
var route_button: Button = null
var siege_button: Button = null
var storm_toggle: CheckBox = null  # newcomer round 3: a besieger's Storm now
var storm_odds_line: Label = null
var cast_button: Button = null
var cancel_buttons: Array = []
var siege_panel: FortPanel = null
var others_box: VBoxContainer = null
var strip: UnitStrip = null
var muster_board: MusterBoard = null  # ARM-1: the card's Armies here (it is also others_box)


static func make(host: MapScreen, id: String) -> ArmyCard:
	var card := ArmyCard.new()
	card.map = host
	card.army_id = id
	card._build()
	return card


func _init() -> void:
	super()
	name = "ArmyCard"


## An army's header as [the one-line header: its report name and where it is ("The Crown's 1st at Crownkeep"), the line under
## it: who is in it ("Spearmen, Crossbowmen and Knight Captain"; a ruler's army: "Ruler of the Aurel Crown")], from
## TurnReportText.army_title's own words (#125).
## The most lines who is in an army takes under its name (the rest is in its hover), and the width they wrap in (the card's text
## column).
const MEMBERS_LINES := 2
const MEMBERS_W := TableLayout.CARD_W - 50.0


## Who is in army `a`, as its header says it (header_parts), when it fits MEMBERS_LINES lines of `width` in `font` at `size`;
## otherwise its first entries and "and N more", shortened at a whole entry (the hover has them all). Newcomer round 2: one
## clipped line cut it mid-word ("...and Thornmane Sha...").
static func members_line(st: GameState, a: Army, font: Font, size: int, width: float) -> String:
	var full := String(header_parts(st, a)[1])
	if a.ruler != null or font == null or _fits(full, font, size, width):
		return full
	var parts := []
	for role in ["unit", "commander", "ruler"]:
		for en in TurnReportText._army_entries(a):
			if en.role == role:
				parts.append(String(en.name) if int(en.count) == 1 else "%d %s" % [int(en.count), TurnReportText._plural_name(String(en.name))])
	for k in range(parts.size() - 1, 0, -1):
		var text := RulerRules._cap("%s and %d more" % [", ".join(parts.slice(0, k)), parts.size() - k])
		if _fits(text, font, size, width):
			return text
	return RulerRules._cap("%s and %d more" % [parts[0], parts.size() - 1])


static func _fits(text: String, font: Font, size: int, width: float) -> bool:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width * MEMBERS_LINES * 0.85  # wrapping wastes a little


static func header_parts(st: GameState, a: Army) -> Array:
	var name := TurnReportText.army_name(st, a.id, a.owner)
	var bare := TurnReportText.army_title(st, a, false)
	var placed := TurnReportText.army_title(st, a)
	var inside := bare.substr(name.length()).strip_edges().trim_prefix("(").trim_suffix(")")
	return [RulerRules._cap(name) + placed.substr(bare.length()), RulerRules._cap(inside)]


## The indexes (in orders.orders()) of the orders this army owns: its move, its cast and its sally. A storm is the fort's, not
## the army's, and shows in the fort panel.
func order_indexes(a: Army) -> Array:
	return ArmyRoster.order_indexes(orders, a.id)  # the Armies panel and the board's order pips read the same list


func _build() -> void:
	var a: Army = state.find_army(army_id) if state else null
	if a == null:
		_build_gone()
		return
	add_status([MapScreen.about_army(a.id)], a.owner == viewing_faction_id and orders != null)
	if FogView.is_stand_in(a):
		_build_stand_in(a)
		return
	var mine := a.owner == viewing_faction_id and orders != null
	_build_panel(a, mine)
	if mine:
		_add_siege_section(a)
		if a.ruler != null:
			_add_other_armies(a, self)  # a ruler's card lists the others at its foot; an army's own has Armies here under its portraits


## The army is not on the board the card reads. Newcomer playtest (12-09, turns 4 and 30): after a merge the card said only "This
## army is no longer on the map", which read as if it had died. When a queued muster of yours takes it into another army, the card
## says so, names that army and offers the way to it; the merge happens when the turn ends and its tray token cancels it.
func _build_gone() -> void:
	var into := merged_into(army_id)
	if into.is_empty():
		add_text("This army is no longer on the map: it was destroyed, or it left your sight. The turn report says what happened to it.",
			"", UiPalette.TEXT_SECONDARY)
		return
	var target: String = into.army
	var name := TurnReportText.army_name(state, target, viewing_faction_id)
	var number := int(into.number)
	# Newcomer round 2: the merged army can't march on its own this turn, and nothing said so.
	# Playtest note 10: merged at once, and said so. It read "merges ... when the turn ends ... it can't march on its own this turn".
	var line := add_text("Merged into %s (order %d in your tray): they are one army now. Give %s its march and everyone goes. To keep them apart, cancel order %d from its token in the tray." % [
		name, number, name, number],
		TooltipText.plain("Merge", "A merge moves every fighter, the commander (if the army it joins has none) and the engines into the other army. It shows on the board at once and costs no turn: the army they became can march this turn. The tray's token %d takes it back until you end the turn." % number),
		UiPalette.TEXT_PRIMARY)
	line.name = "MergedLine"
	link_key(line, "muster")
	var go := action_button("ShowMergedInto", "Show %s" % name, "", "Select %s, the army this one merges into." % name)
	go.pressed.connect(map.select_army.bind(target))
	add_child(go)


## Where army `id` goes when the turn ends, by your queued musters (OrdersController.merged_into).
func merged_into(id: String) -> Dictionary:
	return orders.merged_into(id) if orders != null else {}


# --- your army or a rival's, seen exactly -------------------------------------------------------------

func _build_panel(a: Army, mine: bool) -> void:
	panel = PanelContainer.new()
	panel.name = "Army_%s" % a.id.validate_node_name()
	panel.add_theme_stylebox_override("panel", raised_style(UiPalette.owner_color(state, a.owner, map.seat_order()), 3))
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var parts := header_parts(state, a)
	var title := add_text(String(parts[0]), "", UiPalette.TEXT_PRIMARY, box)  # the report's name and its place, on one line (#125)
	title.name = "ArmyTitle"
	title.add_theme_font_override("font", UiFonts.name())
	title.add_theme_font_size_override("font_size", UiPalette.TYPE_NAME)
	if a.ruler != null:
		# A ruler's army holds only its ruler (M2): show the ruler's numbers instead of units (RulerPanel).
		title.tooltip_text = RulerPanel.summary(state, a)
		CodexLink.attach(title, "ruler_army", map.request_codex)
	else:
		title.tooltip_text = TooltipText.from_breakdown(Breakdown.army_units(state, a.id))
		link(title, "army_units")
	if mine:
		_add_danger(a, box)  # newcomer round 2: the danger is the first line under the name, never behind "More"
	# Who is in it goes on the line under the name (#125: a big army's header wrapped to three lines), on one line here: the
	# full list is its tooltip and the fighters are under it.
	# Newcomer round 2: one clipped line cut it mid-word ("...and Thornmane Sha..."). Now up to two lines, cut only at a word with an
	# ellipsis when even that is too short, and the hover starts with the whole list.
	var who := add_text(String(parts[1]), "%s\n\n%s" % [TooltipText.wrap_text(String(parts[1])), title.tooltip_text], UiPalette.TEXT_SECONDARY, box)
	who.name = "ArmyMembers"
	who.add_theme_font_size_override("font_size", 15)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.max_lines_visible = MEMBERS_LINES
	who.text = members_line(state, a, who.get_theme_font("font"), 15, MEMBERS_W)
	_add_leader(a, box)  # 12-22: who leads it, in a game with hired commanders
	if mine:
		_add_actions(a, box)  # pinned: SelectionCards lifts it out of the scroll
		_add_orders(a, box)
		if danger_line == null or not danger_line.text.begins_with("Danger"):
			_add_sally_risk(a, box)  # a sally that is a likely win for you: the garrison's size, quietly, under the orders

	# Hit points are shown for your own army, and for any army in a game without fog (the state is the truth there).
	strip = UnitStrip.make(state, a, Vector2(40, 40), map.request_codex, mine or not FogView.active(state))
	if mine and orders != null:
		strip.show_mending(orders.mend_entry(a.id))  # playtest note 7: where each bar will be next turn, with the orders as they stand
	box.add_child(strip)
	_face_hover(strip.get_node_or_null("Chip_ruler") as Control, a)  # the ruler's face: what losing this army costs (RulerFace)

	if a.ruler == null:
		_add_stats(a, box)
		_add_rest_line(a, box)  # 12-23: what it mends this turn, or why it doesn't
		_add_flame_line(a, box)  # newcomer round 6: the flame on the card, not only in a march forecast
		_add_load_line(a, box)  # 12-31: the dead it carries home
		if mine:
			_add_other_armies(a, box)  # ARM-1: Armies here, right under the portraits, so a drag never has to scroll
	elif FogView.active(state):
		_add_sight_line(a, box)
	if a.ruler != null:
		RulerPanel.fill(box, state, a, map.request_codex, false)
		_add_magic_lines(a, box)  # M5-6
		var open := Button.new()
		open.name = "OpenRulerPanel"
		open.text = "Ruler panel: both rulers, mandates and sacrifice"
		open.alignment = HORIZONTAL_ALIGNMENT_LEFT
		open.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		open.focus_mode = Control.FOCUS_NONE
		open.tooltip_text = TooltipText.plain("Ruler panel", "Every number of your ruler and the enemy's, explained, with the mandates each side has. Your living ruler can sacrifice power for a new mandate there.")
		CodexLink.attach(open, "ruler", map.request_codex)
		open.pressed.connect(map.open_ruler_panel)
		box.add_child(open)
		return
	_add_composition(a, box)
	_add_magic_lines(a, box)  # M5-6


## Owner-approved polish (12-10): the ruler's face on its army's card says on hover what losing the army costs (RulerFace.loss_line),
## ahead of what the face said before.
func _face_hover(face: Control, a: Army) -> void:
	var tip := RulerFace.tooltip(state, viewing_faction_id, a)
	if face == null or tip.is_empty():
		return
	face.tooltip_text = tip + ("\n\n" + face.tooltip_text if not face.tooltip_text.is_empty() else "")
	if face.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		face.mouse_filter = Control.MOUSE_FILTER_PASS


## Units, strength and (under fog) sight: the numbers of the army, each explaining itself.
func _add_stats(a: Army, box: Control) -> void:
	var row := HFlowContainer.new()
	row.name = "ArmyStats"
	row.add_theme_constant_override("h_separation", 16)
	box.add_child(row)
	var unit_breakdown := fighters_breakdown(state, a)
	var units := add_text("Fighters: %d" % int(unit_breakdown.total), TooltipText.from_breakdown(unit_breakdown), UiPalette.TEXT_PRIMARY, row)
	units.name = "UnitsLabel"
	units.autowrap_mode = TextServer.AUTOWRAP_OFF
	link(units, "army_units", unit_breakdown)
	# A size guide only (RulesCodex "army_strength"): battles use the full rules, and the move forecast
	# has the real odds, so the label says "rough" and the tooltip points at the forecast.
	var sb := Breakdown.army_strength(state, a.id)
	sb.description = "%s %s" % [sb.get("description", ""), STRENGTH_GUIDE]
	var hurt: bool = (a.units + ([a.commander] if a.commander != null else [])).any(func(u): return u.current_hp < MagicRules._max_hp(state, u))
	# "76", the same as before the battle, over two bars at half (players, round 4): the wounds are in the figure now, and the whole beside it
	var strength := add_text("Rough strength: %d%s" % [int(sb.total), " (%d when healed)" % ArmyValue.of_whole(a, state) if hurt else ""], TooltipText.from_breakdown(sb), UiPalette.TEXT_SECONDARY, row)
	strength.name = "StrengthLabel"
	strength.autowrap_mode = TextServer.AUTOWRAP_OFF
	link(strength, "army_strength", sb)
	if FogView.active(state):
		_add_sight_line(a, box)  # M5-2: how far it sees


## Newcomer round 8 (t3, t5): a forecast said "lose 3 of your 8 fighters" while this card said "Fighters: 7", and a lone Lamplighter read
## "Fighters: 0". The card counts fighters as the forecasts, the plates and the battle report do (Forecast.fighters_of): every unit, the
## commander and the ruler. Breakdown-shaped: one line per kind of unit, then the commander, summing to the shown count.
static func fighters_breakdown(st: GameState, a: Army) -> Dictionary:
	var b := Breakdown.army_units(st, a.id)
	var lines: Array = (b.get("lines", []) as Array).duplicate()
	for lead in [a.commander, a.ruler]:
		if lead != null:
			lines.append({"label": "%s (%s)" % [lead.type.name, "commander" if lead == a.commander else "ruler"], "value": 1, "note": ""})
	b["lines"] = lines
	b["title"] = "Fighters in %s" % TurnReportText.army_name(st, a.id, a.owner)
	b["total_label"] = "Fighters"
	b["total"] = Forecast.fighters_of(a)
	b["description"] = "Fighters are everyone who fights: every unit, the commander and the ruler. Forecasts (\"about 1 of your 8 fighters falls\"), the plates on the map and the battle report count the same way. Each fighter can be lost in battle."
	return b


## Newcomer round 6 (design/CANDLEWAKE.md §2.5, "the army card: Flame 2: its regulars fight at +1 attack..."): an army that keeps a flame
## says it on its card, in the rules' words (WickRules.flame_text), linked to Wick (Guttering at flame 0). The hover says what moves it
## and what a harbour is. Nothing for an army with no flame.
func _add_flame_line(a: Army, box: Control) -> void:
	if a.owner != viewing_faction_id:
		_add_foe_flame_line(a, box)  # newcomer round 7: a rival's flame, in its opponent's words
		return
	var text := WickRules.flame_text(state, a) + DeadRules.stay_words(state, a)  # 12-22: what staying among the dead raises
	if text.is_empty():
		return
	var key := "guttering" if a.flame == 0 else "wick"
	var start_note := kindling_note(state, a)
	if not start_note.is_empty():
		text += " " + start_note  # newcomer round 8 (t1): Kindling said 2, the starting army said Flame 1
	var tip := "%s\n\nA win raises the flame by 1; a turn without a battle lowers it, unless the army ends the turn in a harbour (a fort of its own, or its own land on the Wake-Line or in Deep Wake). %s" % [
		text, "Here is a harbour." if WickRules.harbour(state, a.owner, a.location) else "Here is not a harbour."]
	var line := add_text(text, "", UiPalette.GILT if a.flame >= 2 else (UiPalette.NEGATIVE.lightened(0.25) if a.flame == 0 else UiPalette.TEXT_PRIMARY), box)
	line.name = "FlameLabel"
	line.add_theme_font_size_override("font_size", 15)
	line.tooltip_text = "Flame\n\n" + "\n".join(Array(tip.split("\n")).map(func(l): return TooltipText.wrap_text(String(l))))
	CodexLink.attach(line, TooltipText.codex_for(key), map.request_codex)


## 12-31 (WaxRules): what the army carries, for whoever can see it.
func _add_load_line(a: Army, box: Control) -> void:
	var text := WaxRules.army_text(state, a) if a.owner == viewing_faction_id else ("Carries %d of the dead home. Beat it and they lie here." % a.bodies if a.bodies > 0 else "")
	if text.is_empty():
		return
	var line := add_text(text, TooltipText.plain("Carrying the dead", RulesCodex.text(WaxRules.CODEX)), UiPalette.GILT, box)
	line.name = "LoadLabel"
	line.add_theme_font_size_override("font_size", 15)
	CodexLink.attach(line, WaxRules.CODEX, map.request_codex)


## 12-31 (WaxRules): the Candlewake's two orders to an army: carry the dead home (or raise them again), and raise a pillar.
func _add_wax_actions(a: Army) -> void:
	if orders == null or not WaxRules.is_waxen(state, viewing_faction_id):
		return
	var kind: String = WaxOrder.RAISE if a.hauling else WaxOrder.CARRY
	var told := orders.wax_index(kind, a.id) >= 0
	var carry := action_button("CarryButton", {WaxOrder.CARRY: "Carry the dead", WaxOrder.RAISE: "Raise the dead"}[kind] + (": ordered" if told else ""), "march",
		TooltipText.plain({WaxOrder.CARRY: "Carry the dead home", WaxOrder.RAISE: "Raise the dead"}[kind], "%s%s" % ["Ordered. Press again to take it back. " if told else "",
			WaxRules.order_text(state, WaxOrder.new(kind, a.id))]), WaxRules.CODEX)
	carry.pressed.connect(func(): map.toggle_wax(kind, a.id))
	actions.add_child(carry)
	if not WaxRules.can_raise(state, a):
		return
	var ordered := orders.wax_index(WaxOrder.PILLAR, a.id) >= 0
	var why := "" if ordered else orders.wax_reason(WaxOrder.PILLAR, a.id)
	var pillar := action_button("PillarButton", "Raising a pillar" if ordered else "Raise a pillar (%d wax)" % int(WaxRules.rule(state).pillar.cost), "magic",
		TooltipText.plain("Raise a pillar", "%s%s" % ["Ordered. Press again to take it back. " if ordered else ("" if why.is_empty() else why + " "),
			WaxRules.order_text(state, WaxOrder.new(WaxOrder.PILLAR, a.id))]), WaxRules.CODEX)
	pillar.disabled = not why.is_empty()
	pillar.pressed.connect(func(): map.toggle_wax(WaxOrder.PILLAR, a.id))
	actions.add_child(pillar)


## 12-23 (MendRules): on a card of ours with wounded in it, what they regain by the end of this turn with the orders as they stand, from every
## source, and why; the reason alone where they don't.
func _add_rest_line(a: Army, box: Control) -> void:
	if a.owner != viewing_faction_id or not MendRules.on(state):
		return
	var f := MendRules.forecast_army(state, a.owner, a.id, orders.orders() if orders != null else [])
	if f.is_empty() or not f.fighters.any(func(x): return int(x.before) < int(x.max)):
		return
	var n: Array = f.fighters.filter(func(x): return int(x.heal) > 0)
	var line := add_text(("No healing: %s" % String(f.why)) if (not bool(f.battle) and n.is_empty()) else String(f.why) if bool(f.battle) else "Mends %d hit points by next turn. %s" % [
		n.reduce(func(t, x): return t + int(x.heal), 0), f.why], "", UiPalette.POSITIVE if not bool(f.battle) and not n.is_empty() else UiPalette.TEXT_SECONDARY, box)
	line.name = "RestLabel"
	line.add_theme_font_size_override("font_size", 15)
	line.tooltip_text = TooltipText.plain("Rest", RulesCodex.text(MendRules.CODEX))
	CodexLink.attach(line, MendRules.CODEX, map.request_codex)


## Newcomer round 7 (facing the Candlewake: their flame was never visible to an opponent): a rival army that keeps a flame says it on its
## card as its opponent reads it (FoePrimer.flame_words): "Flame 3 (hot: its regulars hit harder, +2 attack). Make it wait outside its
## harbours: it cools 1 a turn." Under fog only an army in clear sight shows its flame (FogRules gives the stand-in its exact flame
## there and nowhere else), so a glimpsed or remembered one says "Flame unknown" and why. Linked to "Fighting the Candlewake".
func _add_foe_flame_line(a: Army, box: Control) -> void:
	var text := FoePrimer.flame_words(state, a)
	if text.is_empty():
		return
	var tip := "%s\n\nA hot army's regulars hit harder: they fight at the flame minus 1 attack. A win raises its flame by 1; a turn without a battle lowers it, unless it ends the turn in one of their harbours (their forts, and their land on the Wake-Line or in Deep Wake). At 0 it gutters. Under fog you see an army's flame only while it is in clear sight." % text
	var colour := UiPalette.NEGATIVE.lightened(0.25) if a.flame >= 2 else (UiPalette.GILT if a.flame == 0 else UiPalette.TEXT_SECONDARY)
	var line := add_text(text, "", colour, box)
	line.name = "FlameLabel"
	line.add_theme_font_size_override("font_size", 15)
	line.tooltip_text = "Their flame\n\n" + "\n".join(Array(tip.split("\n")).map(func(l): return TooltipText.wrap_text(String(l))))
	CodexLink.attach(line, FoePrimer.CODEX, map.request_codex)


## Newcomer round 8 (t1): Kindling says new armies start at flame 2, and the army you begin with read "Flame 1". The rules light the
## starting army before the build's mandates count (GameState: the start army burns at the faction's own start), and a mandate sacrificed
## for mid-game lights only the armies raised after it; an army's flame then moves only by its own wins and idle turns. So an army below
## the start flame says where new ones start: "New armies start at flame 2 (Kindling), from the next one raised." "" otherwise.
static func kindling_note(st: GameState, a: Army) -> String:
	if a == null or a.flame < 0 or a.flame >= WickRules.start_flame(st, a.owner):
		return ""
	return "New armies start at %s, from the next one raised." % WickRules.start_words(st, a.owner)


## The commander, then the fighters by kind, each with its portrait and count and the breakdown of the count.
func _add_composition(a: Army, box: Control) -> void:
	var commander_label: Label
	if a.commander:
		var row := unit_row(box, a.commander.type.id, a.owner, 1)
		commander_label = add_text("Commander: %s" % a.commander.type.name, TooltipText.plain("Commander: %s" % a.commander.type.name,
			Breakdown.unit_type_description(a.commander.type, RulerRules.price_text(state, a.owner, a.commander.type))), UiPalette.GILT, row)
		commander_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		commander_label = add_text("Commander: none", TooltipText.plain("No commander", "This army has no commander to lead it."),
			UiPalette.TEXT_SECONDARY, box)
	commander_label.name = "CommanderLabel"
	link(commander_label, "commander")
	var seen := []
	for u in a.units:
		if seen.has(u.type.name):
			continue
		seen.append(u.type.name)
		var b := Breakdown.unit_count(state, a.id, u.type.name)
		var row := unit_row(box, u.type.id, a.owner, int(b.total))
		var count_tip := TooltipText.from_breakdown(b)
		if FogView.active(state) and not FogView.scout_line(u.type).is_empty():
			count_tip += "\n\n" + TooltipText.wrap_text("%s %s" % [FogView.scout_line(u.type), RulesCodex.text("scouts")])
		if MagicRules.is_mage(u.type) and a.owner == viewing_faction_id and not FogView.is_stand_in(a):
			# M5-8: a mage's card lists the battle spellbook in order, one line a spell
			count_tip += "\n\n" + "\n".join(Array(MagicView.mage_card(state, a.owner).split("\n")).map(func(l): return TooltipText.wrap_text(String(l))))
		var count_label := add_text("%s ×%d" % [u.type.name, b.total], count_tip, UiPalette.TEXT_PRIMARY, row)
		count_label.name = "UnitCount"
		count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# The count's tooltip has the unit's stats and trait; its entry is Units, which links on to each.
		link(count_label, "unit_count", b)


# --- the army's orders and actions --------------------------------------------------------------------

## The army's own orders: each as the orders list words it, with its forecast. A move into a fort's Storm now is with the actions
## (pinned, so it is in view right after the march is ordered: newcomer round 1 found it only on turn 21).
func _add_orders(a: Army, box: Control) -> void:
	var list := order_indexes(a)
	if list.is_empty():
		return
	var ordered := VBoxContainer.new()
	ordered.name = "ArmyOrders"
	ordered.add_theme_constant_override("separation", 4)
	box.add_child(ordered)
	for i in list:
		var row := HBoxContainer.new()
		row.name = "ArmyOrder_%d" % i
		ordered.add_child(row)
		var line := add_order_line(row, i)
		line.add_theme_font_size_override("font_size", 16)


## The order types the army owns, as buttons, and the fort's Storm now tick at the row's right end.
## Ticket 17 (newcomer round 14, turns 22 and 26): Storm now followed the buttons, so it sat at about x 313 on a card with Recruit
## and at about x 212 on any other, where a card with Recruit has March. The player gave the Crown's 13th its march to Ravenhold
## (a walled keep), then made their usual click for March (250,179): it ticked the 13th's Storm now, and the tray read "3 Storm
## Ravenhold". Storm now orders at once, so it is never in the first two spots, where another card's routine buttons sit (as
## Fortify left the province card's first spot, 12-09, and Keep order came first on an order's card, ticket 16): it has its own
## place at the right end of the action row, the same on every army card, and the buttons flow to its left.
func _add_actions(a: Army, box: Control) -> void:
	action_row = HBoxContainer.new()
	action_row.name = "ArmyActions"
	action_row.add_theme_constant_override("separation", 6)
	box.add_child(action_row)
	pinned_nodes.append(action_row)
	actions = HFlowContainer.new()
	actions.name = "ArmyButtons"
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	action_row.add_child(actions)
	# Ticket 17, the director's ruling (12-12): with Storm now out of the flow, Cancel order became the second button of an army card
	# without Recruit, where 250,179 (March on a card with Recruit, the player's routine click) lands. A take-back never sits where a
	# routine click lands (as Keep order came first on an order's card, ticket 16): Change route and the cancels go in the right-hand
	# slot too, under Storm now, each against the right edge, and the flow on the left holds only Recruit, March and buttons that open
	# something (Siege details, Cast a ritual).
	storm_slot = VBoxContainer.new()
	storm_slot.name = "RightSlot"
	storm_slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	storm_slot.add_theme_constant_override("separation", 6)
	wants_forecast = orders == null or not ArmyRoster.order_indexes(orders, a.id).any(func(i): return orders.orders()[i] is MoveOrder)  # with its march ordered the slot stood empty (players, round 4); an army of yours: hovering a province shows what a march there would do
	var list := order_indexes(a)
	var cards := map.cards
	# March: MoveOrder through today's targeting; the card collapses to a strip while you pick the province.
	var holds := _march_refusal(a, list)
	# Newcomer round 3 (turn 16): the province card's first button is Recruit and this card's was March, in the same spot, so a click
	# meant for Recruit (an army at the capital had been selected by a click on its figures) started a march pick, and the next click
	# on the map would have ordered one. Where this army stands at a place you recruit in, the first button here is Recruit too, and
	# does what the province card's does: the province's card with its recruit list. March comes second.
	if RecruitSection.available(map, a.location):
		recruit_button = action_button("RecruitButton", "Recruit", "recruit",
			TooltipText.plain("Recruit", "Buy units at %s: this opens its province card with the recruit list, as the Recruit on that card does. They are paid, and join your armies there, when the turn ends. To move this army, use March next to it." % \
				state.find_province(a.location).name), "recruit")
		var here := a.location
		var to_recruit := func():
			map.select_province(here, false)
			cards.open_section("recruit", true)
		recruit_button.pressed.connect(to_recruit.call_deferred)  # this card is rebuilt by it: not inside its own button's signal
		actions.add_child(recruit_button)
	march_button = action_button("MarchButton", "March", "march", "", "move")
	march_button.tooltip_text = TooltipText.plain("March", "Order this army to move. Press March, then click a province next to it (or, with King's Roads, two away); the card folds into a slim strip while you choose, and Esc cancels. Nothing moves until the turn ends.") \
		if holds.is_empty() else TooltipText.plain("March", holds)
	CodexLink.attach(march_button, "move", map.request_codex)
	march_button.disabled = not holds.is_empty()
	march_button.pressed.connect(cards.begin_march)
	actions.add_child(march_button)
	# Change route: only for a road move with another way through (King's Roads).
	for i in list:
		var tip := via_tooltip(i)
		if tip.is_empty():
			continue
		route_button = action_button("ViaButton", "Change route", "", tip, "road_move")
		route_button.pressed.connect(map.change_via.bind(i))
		_to_right_slot(route_button)
	# Storm or lift a siege: at a fort it besieges (Storm now or wait), or inside a fort that is besieged (Sally): the fort panel.
	# Newcomer round 3: "Storm the walls" on a besieger only opened the fort panel, its toggle under "More", and the player found no
	# confirm. A besieger's card now has the march card's own "Storm now" tick in its action row, the storm's odds right under the row,
	# and the order's tray token as soon as it is ticked; "Siege details" opens the whole fort panel.
	var choice := FortPanel.siege_choice(map, a.location)
	if choice == "storm":
		storm_toggle = storm_now_toggle(a.location)
		_to_right_slot(storm_toggle, 0)
	if not choice.is_empty():
		siege_button = action_button("SiegeButton", "Siege details" if choice == "storm" else "Sally: lift the siege", "siege", "")
		# Newcomer round 2: this hover ended with the whole storm rule. The answer, and the codex behind F1.
		siege_button.tooltip_text = TooltipText.plain(siege_button.text, ("Your armies besiege %s. Opens the fort panel: the walls and when they fall, who is inside, and the odds of storming now or waiting. Storm now, at the right end of this row, orders the storm." \
			if choice == "storm" else "Your fort at %s is besieged. Open the fort panel to sally out (a win lifts the siege) or to stay inside, with the odds.") % [
				state.find_province(a.location).name])
		CodexLink.attach(siege_button, "storm" if choice == "storm" else "sally", map.request_codex)
		siege_button.toggle_mode = true
		siege_button.button_pressed = cards.section_open("siege")
		siege_button.toggled.connect(func(on: bool): cards.open_section("siege", on))
		actions.add_child(siege_button)
	if choice == "storm":
		_add_storm_odds(a.location)
	# Storm now: a move into an enemy fort besieges it (no battle this turn) unless the fort's storm is ticked. The toggle sits with
	# the actions, so it is in view as soon as the march is ordered.
	for i in list:
		var target := orders.storm_target(i)
		if target.is_empty():
			continue
		_to_right_slot(storm_now_toggle(target), 0)
	_add_bring_button(a)
	if bring_button != null and not list.any(func(i): return not orders.storm_target(i).is_empty()) and choice != "storm":
		# Players, round 1 (two of three, t11 and t18): "Storm now" stood exactly where "Bring the other army" had been on every march before, and
		# the usual click ordered a storm at 0 of 24. The top spot is Storm now's, kept empty where there is none.
		var kept := Control.new()
		kept.name = "StormSpot"
		kept.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kept.custom_minimum_size = Vector2(0, ceilf(bring_button.get_combined_minimum_size().y))
		_to_right_slot(kept, 0)
	# Cast a ritual: when a caster stands in the army (today's cast dialog).
	cast_button = _cast_button(a)
	if cast_button != null:
		actions.add_child(cast_button)
	_add_wax_actions(a)  # 12-31
	# Cancel its order.
	for i in list:
		var cancel := action_button("CancelButton", "Cancel order", "dismiss", "Cancel this order. Nothing happens until the turn ends, so you can change your mind.")
		if orders.orders()[i] is MusterOrder:  # ARM-1: say which: an army can have a muster and a move
			cancel.text = "Cancel muster"
			cancel.tooltip_text = TooltipText.plain("Cancel muster", "Cancel this split, merge or swap. Orders that rely on it, like a move for the army it formed, go with it, and the status line says which. Nothing happens until the turn ends.")
			var warning := orders.cancel_warning(i)  # newcomer round 13 (t15): what cancelling it leaves behind, before the click
			if not warning.is_empty():
				cancel.tooltip_text += "\n\n" + TooltipText.wrap_text(warning)
		cancel.pressed.connect(map.cancel_order.bind(i))
		cancel_buttons.append(cancel)
		_to_right_slot(cancel)
	if bring_button != null and not cancel_buttons.is_empty():
		# Players, round 2 (Candlewake, t18): "Bring the other 2" pressed twice on a slow screen; it was gone and "Cancel order" stood in its
		# place, so the second press took the ruler's march back. Last in the slot, its place is empty once it is used.
		storm_slot.move_child(bring_button, -1)
	if storm_slot.get_child_count() > 0:
		action_row.add_child(storm_slot)
	else:
		storm_slot.free()
		storm_slot = null


## Newcomer round 17: once this army has its march, one button sends the others standing with it. In the right slot, as it orders at once.
func _add_bring_button(a: Army) -> void:
	var to := orders.march_target(a.id)
	var others := orders.stack_beside(a.id, to) if not to.is_empty() else []
	if others.is_empty():
		return
	var names: Array = others.map(func(id): return TurnReportText.army_name(state, id))
	var here := state.find_province(a.location)
	var tip := "March %s to %s as well. Armies that arrive together fight as one side. %s, and each army gets its own order, to take back alone." % [
		RulerRules._and_list(names), state.find_province(to).name, _bring_ruler_words(a.id, others, to)]
	var joint := orders.joint_odds(a.id, to)
	if (joint.get("odds", {}) as Dictionary).has("label"):
		tip += " All together: %s." % Forecast.odds_text(joint.odds)
	if here.is_capital and here.owner == a.owner:
		var kept: Array = state.armies.filter(func(x): return x.owner == a.owner and x.location == a.location and x.ruler == null and x.id != a.id and not others.has(x.id) and OfficerRules.needs_leader(state, x))
		tip += " No army that can march stays to hold %s, your capital." % here.name if kept.is_empty() else " Those nobody leads stay and hold %s, your capital." % here.name
	bring_button = action_button("BringButton", "Bring the other army" if others.size() == 1 else "Bring the other %d" % others.size(), "march", TooltipText.plain("Bring the others", tip), "move")
	bring_button.pressed.connect(func(): map.march_stack.call_deferred(a.id))  # this card is rebuilt by it
	_to_right_slot(bring_button)


## What "Bring the others" does with the ruler. It said "never goes along", and he did: he led one of them (players, round 5, Clans t13).
func _bring_ruler_words(a_id: String, others: Array, to: String) -> String:
	for id in others:
		if not orders.rider(id, to).is_empty():
			return "%s leads %s, so your ruler goes too" % [RulerRules._cap(RulerRules.current_name(state, viewing_faction_id)), TurnReportText.army_name(state, id)]
	if OfficerRules.led_march_on(state) and orders.march_target(a_id) == to and not orders.marching_with(a_id).is_empty():
		return "Your ruler goes with the first"
	return "Your ruler does not go along"


## Ticket 17: `c` against the right edge of the action row's right-hand slot; `at` 0 puts it first (Storm now: the same place on
## every army card), else after what is there.
func _to_right_slot(c: Control, at: int = -1) -> void:
	c.size_flags_horizontal = Control.SIZE_SHRINK_END
	storm_slot.add_child(c)
	if at >= 0:
		storm_slot.move_child(c, at)


## Newcomer round 3: a besieger's storm odds, pinned under the action row beside its Storm now tick: what storming now gives, ticked
## or not, in the one odds format (FortView.siege_forecast, as the fort panel's StormOdds line), and what ticking it does.
func _add_storm_odds(pid: String) -> void:
	var fc := FortView.siege_forecast(orders.view_state(), viewing_faction_id, pid, orders.orders())
	var odds := FortView.odds_text(fc.get("storm_odds", {}))
	var on := orders.storm_index(pid) >= 0
	var place := state.find_province(pid).name
	# Playtest note 5 part 2 (12-22): the line is the odds; what the tick does is its hover.
	var text := ""
	var how := ""
	if on:
		text = "Storm ordered · %s" % odds if not odds.is_empty() else "Storm ordered"
		how = "Your armies at %s attack its walls when the turn ends. Untick Storm now to wait instead." % place
	else:
		text = "Storm now: %s" % odds if not odds.is_empty() else "Not storming: the walls drop while you wait"
		how = "Tick Storm now to storm %s this turn; unticked, you wait and the walls drop." % place
		if odds.is_empty() and state.find_province(pid).walls <= 0:  # it said the walls drop, at walls 0 (players, round 5, Clans t15 and t18)
			text = "Walls down: the battle comes this turn"
			how = "%s's walls are down, so its garrison is fought this turn without an order, in the open." % place
	if not String(fc.get("relief_short", "")).is_empty():  # the risk first, and the storm's own numbers in the hover
		text = "%s%s" % ["Storm ordered · " if on else "Storm now: ", Forecast.storm_glance(fc)]
	var tip := TooltipText.plain("Storm now", how)
	if not odds.is_empty():
		tip += "\n\n" + TooltipText.from_breakdown(FortView.odds_breakdown(fc.get("storm_odds", {}), "Storm odds"))
	storm_odds_line = add_text(text, tip, UiPalette.GILT if on else UiPalette.TEXT_SECONDARY)
	storm_odds_line.name = "StormOddsLine"
	storm_odds_line.add_theme_font_size_override("font_size", 15)
	link_key(storm_odds_line, "storm")
	pinned_nodes.append(storm_odds_line)


## An army of yours besieging a fort: the garrison's size (as fog allows) and the odds if it sallies (FortView.sally_risk), at the top
## of the card, so the risk of parking at the walls is in view without opening the fort panel.
func _add_sally_risk(a: Army, box: Control) -> void:
	var risk := FortView.sally_risk(state, viewing_faction_id, a.location, orders.orders())
	if not bool(risk.get("show", false)):
		return
	var line := add_text(String(risk.text), TooltipText.plain("Sally risk", String(risk.tip)),
		UiPalette.NEGATIVE.lightened(0.25) if bool(risk.risky) else UiPalette.TEXT_SECONDARY, box)
	line.name = "SallyRisk"
	link_key(line, "sally")


## Newcomer round 2 (t18): that the enemy at Greenglade could reach the besiegers of Deepwood was the sixth line behind "More", and the
## ruler died in a fight the player didn't know it was in (t10). When an enemy army you can see could beat this army where it stands
## (Forecast.dangers: next to it, or besieging it, with your odds in the one format), or a sally could (FortView.sally_risk, not a likely
## win), that is the first line under the army's name, in the bad tone; a ruler there adds what losing it costs (the tooltip has the
## succession). Nothing when there is no danger.
var danger_line: Label = null
## The coordinator's bound (round 1's turn 32: a 62-against-70 check took about a quarter of a second even screened): a card never waits
## for big test battles. When the answer isn't known yet (Forecast.dangers_known), the line says it is checking and is filled in on the
## next frame, in place, so nothing under it moves twice; the turn start has the capital's and the ruler's already.
var _danger_army := ""


func _add_danger(a: Army, box: Control) -> void:
	var known = Forecast.dangers_known(state, viewing_faction_id, a.location)
	if known == null:
		_danger_army = a.id
		danger_line = add_text("Checking whether an enemy army next to it could beat it here…", "", UiPalette.TEXT_SECONDARY, box)
		danger_line.name = "DangerLine"
		_fill_danger.call_deferred()
		return
	var words := _danger_words(a, known)
	if words.is_empty():
		return
	danger_line = add_text("", "", UiPalette.NEGATIVE.lightened(0.25), box)
	danger_line.name = "DangerLine"
	_show_danger(words)


## The deferred half of _add_danger: works the danger out and writes it into the line ("No enemy army next to it could beat it here." when
## there is none, so the line stays where it is).
func _fill_danger() -> void:
	if not is_instance_valid(map) or is_queued_for_deletion():  # a deferred call can outlive its card and map (leaving a game): reading `state` then crashes
		return
	if danger_line == null or not is_instance_valid(danger_line) or state == null:
		return
	var a := state.find_army(_danger_army)
	if a == null:
		return
	var words := _danger_words(a, Forecast.dangers(state, viewing_faction_id, a.location))
	if words.is_empty():
		danger_line.text = "No enemy army you can see next to it could beat it here this turn."
		danger_line.tooltip_text = TooltipText.plain("Danger", RulesCodex.text("battle_odds"))
		danger_line.mouse_filter = Control.MOUSE_FILTER_PASS
		link_key(danger_line, "battle_odds")
		return
	danger_line.add_theme_color_override("font_color", UiPalette.NEGATIVE.lightened(0.25))
	_show_danger(words)


## {"text", "tip", "codex"} of the danger line for army `a` with `dangers` (Forecast.dangers' list), the sally risk when there is none and
## it is not a likely win; {} for no danger.
func _danger_words(a: Army, dangers: Array) -> Dictionary:
	var text := ""
	var tip := ""
	var codex := "battle_odds"
	if not dangers.is_empty():
		if String(dangers[0].get("kind", "")) == "relief" and orders.storm_index(a.location) >= 0:
			# one verdict for one battle (the director, 12-24: "likely loss" on the banner beside "close" here): the storm's own, with them in it
			var with_them: Dictionary = FortView.siege_forecast(orders.view_state(), viewing_faction_id, a.location, orders.orders()).get("relief_storm_odds", {})
			if bool(with_them.get("ok", false)) and with_them.has("label"):
				dangers = dangers.duplicate()
				dangers[0] = (dangers[0] as Dictionary).duplicate()
				dangers[0]["text_short"] = "Danger: %s could relieve %s this turn as you storm it. Your odds then: %s." % [
					String(dangers[0].get("who_short", dangers[0].who)), state.find_province(a.location).name, Forecast.odds_short(with_them)]
				dangers[0]["text"] = dangers[0].text_short
				dangers[0]["odds"] = with_them
		text = String(dangers[0].get("text_short", dangers[0].text))  # ticket 07: one or two lines; the kinds are on the hover
		if dangers.size() > 1:
			text += " And %d more %s next to it." % [dangers.size() - 1, "rival" if dangers.size() == 2 else "rivals"]
		tip = "%s %s" % ["\n\n".join(dangers.map(func(d): return String(d.text))), RulesCodex.text("battle_odds")]
		if FogView.active(state):
			tip += " " + RulesCodex.text("view_odds")
		# Newcomer round 5: the same eight-line warning stood on every army card in the province. It is said in full once, on the card of
		# the province's lead army (danger_lead); the others say in one line that it is there, the whole of it on hover.
		var lead := danger_lead(state, viewing_faction_id, a.location)
		if lead != null and lead.id != a.id:
			text = "Danger here, %s %s. The whole warning is on %s's card (hover for it)." % [Forecast.IF_ATTACKED, Forecast.danger_short(dangers[0].odds),
				TurnReportText.army_name(state, lead.id, lead.owner)]
	else:
		var risk := FortView.sally_risk(state, viewing_faction_id, a.location, orders.orders())
		if not bool(risk.get("show", false)) or not bool(risk.risky):
			return {}
		text = "Danger: %s" % String(risk.text)
		tip = String(risk.tip)
		codex = "sally"
	var ruler := state.armies.any(func(x): return x.owner == viewing_faction_id and x.location == a.location and x.ruler != null)
	if ruler:
		var cost := Forecast.ruler_loss_text(state, viewing_faction_id)
		if not cost.is_empty():
			text += " Your ruler is here: lose, and it is lost too."
			tip = "%s\n\n%s" % [tip, cost]
	return {"text": text, "tip": tip, "codex": codex}


## The army whose card says a province's danger in full: `viewer`'s ruler's army there, else its first army there (board order). null for
## none.
static func danger_lead(st: GameState, viewer: String, pid: String) -> Army:
	var first: Army = null
	for x in st.armies:
		if x.owner != viewer or x.location != pid:
			continue
		if x.ruler != null:
			return x
		if first == null:
			first = x
	return first


func _show_danger(words: Dictionary) -> void:
	danger_line.text = String(words.text)
	danger_line.tooltip_text = TooltipText.plain("Danger", String(words.tip))
	danger_line.mouse_filter = Control.MOUSE_FILTER_PASS
	link_key(danger_line, String(words.codex))


## Why March is not offered, or "" when it is: an army that already has a move holds for it, one that casts holds still.
func _march_refusal(a: Army, list: Array) -> String:
	var name := RulerRules._cap(TurnReportText.army_name(state, a.id, a.owner))
	for i in list:
		var o = orders.orders()[i]
		if o is MoveOrder:
			return "%s already has a move order. Cancel it first, or change its route." % name
		if o is CastOrder:
			return "%s casts a ritual this turn, so it holds where it is. Cancel the ritual first." % name
		if o is SiegeOrder:
			return "%s sallies this turn. Cancel the sally first." % name
	return nobody_leads(a)


## 12-30, the led march: why no march of this army can be ordered as things stand, or "": nobody leads it here, or the ruler, who could, marches
## elsewhere or leads another army this turn.
func nobody_leads(a: Army) -> String:
	if orders == null or not OfficerRules.led_march_on(state):
		return ""
	var ruler := RulerRules.ruler_army(state, a.owner)
	var to := orders.march_target(ruler.id) if ruler != null else ""
	return String(OfficerRules.march_refusal(state, a, to, orders.orders()).get("reason", ""))


## M5-6: "Cast a ritual…" for an army of yours that holds a caster and knows a ritual (the cast dialog); null otherwise.
func _cast_button(a: Army) -> Button:
	if not MagicRules.has_magic(state) or orders == null or a.owner != viewing_faction_id or FogView.is_stand_in(a):
		return null
	if MagicRules.casters(state, a).is_empty() or orders.cast_options(a.id).is_empty():
		return null  # its casters know no ritual yet (Far Sight is offered only under fog): the Magic tab says what to research
	var cast := action_button("CastRitual", "Cast a ritual…", "magic", TooltipText.plain("Cast a ritual", "%s%s. %s" % [
		RulerRules._cap(TurnReportText.army_name(state, a.id)), " casts rituals" if a.ruler != null else " holds %s" % MagicView.casters_phrase(state, a),
		RulesCodex.text("cast_order")]), "cast_order")
	cast.pressed.connect(map.open_cast_dialog.bind(a.id, ""))
	return cast


# --- the siege section --------------------------------------------------------------------------------

## The fort panel for the province the army stands in, shown when the siege action is open: Storm now or wait, or Sally.
func _add_siege_section(a: Army) -> void:
	if siege_button == null:
		return
	siege_panel = FortPanel.make(map, a.location, false, true)
	if siege_panel == null:
		return
	var frame := PanelContainer.new()
	frame.name = "SiegeFrame"
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL_RAISED
	style.border_color = UiPalette.PANEL_BORDER
	style.border_width_left = 3
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	frame.add_theme_stylebox_override("panel", style)
	frame.add_child(siege_panel)
	frame.visible = map.cards.section_open("siege")
	add_child(frame)


# --- magic ---------------------------------------------------------------------------------------------

## M5-6 (design/M5_MAGIC_FOG.md §6.4, §11.2): an army's magic on its card: its blessing and when it ends, when its
## summoned creatures fade, and for an army of yours that holds a caster, each spell with its number. Only what the state shows:
## under fog a rival's blessing appears only where you can see it (the view's enchantments).
func _add_magic_lines(a: Army, box: Control) -> void:
	if not MagicRules.has_magic(state):
		return
	var blessing := MagicRules.blessing_of(state, a.id)
	if not blessing.is_empty():
		var heal := int(MagicRules.spell_numbers(String(blessing.ritual), int(blessing.bonus)).value)
		# ARM-1 (§2.1): the blessing covers fighters one by one; the ones that joined the army after it was cast are outside it
		var cov := MagicRules.blessing_coverage(state, a)
		var counts := ""
		var counts_tip := ""
		if int(cov.outside) > 0:
			counts = " (%s)" % MagicRules.coverage_words(cov)
			counts_tip = " It blesses %s. The others joined the army after it was cast, by a muster or as recruits, so it neither heals them nor counts them for morale; casting it again covers everyone in the army." % MagicRules.coverage_words(cov)
		var line := add_text("Blessed: %s, through turn %d%s" % [MagicRules.spell_name(String(blessing.ritual)), int(blessing.until_turn), counts],
			TooltipText.plain("Blessed", "This army heals %d hit points at the end of every turn through turn %d, one at a time to its most wounded fighter, wherever it goes, and a side at least half blessed fights with +1 morale.%s %s" % [
				heal, int(blessing.until_turn), counts_tip, RulesCodex.text("blessing")]), UiPalette.GILT, box)
		line.name = "BlessedLine"
		CodexLink.attach(line, "blessing", map.request_codex)
	var fading := {}
	for u in a.units:
		if u.until > 0:
			fading[u.type.name] = u.until
	for type_name in fading:
		var line := add_text("%s fade at the end of turn %d" % [type_name, int(fading[type_name])], TooltipText.plain("Summoned",
			RulesCodex.text("summoned")), UiPalette.TEXT_SECONDARY, box)
		line.name = "FadesLine"
		CodexLink.attach(line, "summoned", map.request_codex)
	if orders != null and a.owner == viewing_faction_id and not FogView.is_stand_in(a):
		_add_caster_lines(a, box)  # M5-8: "Casters: 2 Sunstone Adepts", then each spell with its number


## M5-8 (§11.2: "Casters: 2 Sunstone Adepts. Sunlance 4 damage, Shield of Law 6 units (mastery +0)."): the casters of one of
## your armies that cast in battle and each spell they cast in your spellbook's order, with its number now and its breakdown
## (mastery included). A spell the spellbook switches off says so. Nothing for an army with no such caster.
func _add_caster_lines(a: Army, box: Control) -> void:
	var line := MagicView.army_line(state, a)
	if line.is_empty():
		return
	var casters := MagicRules.casters(state, a).filter(func(c): return c.battle == true)
	var units_bd := Breakdown.army_units(state, a.id)
	var head := add_text(String(line.header), "%s\n\n%s" % [TooltipText.from_breakdown(units_bd), TooltipText.wrap_text("%s %s" % [
		RulesCodex.text("caster"), RulesCodex.text("mage")])], UiPalette.GILT, box)
	head.name = "CastersLine"
	head.add_theme_font_size_override("font_size", 16)
	head.set_meta("breakdown", units_bd)
	CodexLink.attach(head, "caster", map.request_codex)
	for s in line.spells:
		var l := add_text(String(s.text), TooltipText.from_breakdown(s.breakdown), UiPalette.TEXT_PRIMARY if s.on else UiPalette.TEXT_DISABLED, box)
		l.name = "Spell_%s" % String(s.spell)
		l.add_theme_font_size_override("font_size", 15)
		l.set_meta("breakdown", s.breakdown)
		CodexLink.attach(l, String(s.codex), map.request_codex)
	if line.spells.is_empty():
		var none := add_text("No spell known yet: research one in the Magic tab.", TooltipText.plain("No spell yet", RulesCodex.text("arcana")),
			UiPalette.TEXT_SECONDARY, box)
		none.name = "CastersNone"
		none.add_theme_font_size_override("font_size", 15)
		CodexLink.attach(none, "arcana", map.request_codex)
	elif casters.size() > 0:
		var mastery_bd := Breakdown.mastery(state, a.owner, String(MagicRules.spell_data(String(line.spells[0].spell)).school), String(casters[0].kind))
		var mastery := add_text(String(line.mastery_text), TooltipText.from_breakdown(mastery_bd), UiPalette.TEXT_SECONDARY, box)
		mastery.name = "MasteryLine"
		mastery.set_meta("breakdown", mastery_bd)
		mastery.add_theme_font_size_override("font_size", 15)
		CodexLink.attach(mastery, "mastery", map.request_codex)


## M5-2: one of your armies' sight line: "This army sees 2 provinces around it (it has Knights)."
func _add_sight_line(a: Army, box: Control) -> void:
	var line := FogView.army_sight_line(a)
	var l := add_text(line, TooltipText.plain("Sight", "%s %s" % [line, RulesCodex.text("sight")]), UiPalette.TEXT_SECONDARY, box)
	l.name = "ArmySight"
	l.add_theme_font_size_override("font_size", 15)
	link(l, "army_sight")


# --- your armies here (ARM-1) --------------------------------------------------------------------------

## Your armies in this province (design/ARM1_SPLIT_MERGE.md §8, UX_WAR_TABLE §3.5): the MusterBoard, where portraits are dragged between
## them or to a new army and Split, Merge all and Swap commanders reshape them, with the forecast before anything is ordered. It is
## shown for an army that has another of yours beside it, or more than one fighter to split. A ruler's army only lists the others,
## each a row that selects its army: a ruler travels alone.
func _add_other_armies(a: Army, parent: Control) -> void:
	var others := state.armies.filter(func(o): return o.location == a.location and o.id != a.id and o.owner == viewing_faction_id \
		and not FogView.is_stand_in(o))
	if a.ruler == null and (not others.is_empty() or a.units.size() + (1 if a.commander != null else 0) >= 2):
		muster_board = MusterBoard.make(map, a)
		parent.add_child(muster_board)
		others_box = muster_board
		if strip != null:
			muster_board.adopt_strip(strip)  # this army's own portraits are ticked and dragged from the top of the card
		return
	if others.is_empty():
		return
	add_heading("Your other armies here", 18, parent)
	others_box = VBoxContainer.new()
	others_box.name = "ArmiesHere"
	others_box.add_theme_constant_override("separation", 6)
	parent.add_child(others_box)
	var note := add_text("A ruler travels alone: its army can't be split, merged or swapped.", TooltipText.plain("Rulers travel alone", RulesCodex.text("ruler_army")),
		UiPalette.TEXT_SECONDARY, others_box)
	note.name = "RulerAlone"
	for o in others:
		others_box.add_child(ArmyRow.make(map, o, true))


# --- a rival's army, as FogView shows it ----------------------------------------------------------------

## M5-2: a rival army as the viewer sees it (§11.1): its sighting with the range of every type, its commander, last
## turn's sighting at that place, and how to see it exactly. A remembered army is greyed. Every number explains itself.
func _build_stand_in(a: Army) -> void:
	var level := String(a.seen.get("level", ""))
	panel = PanelContainer.new()
	panel.name = "Army_%s" % a.id.validate_node_name()
	var style := raised_style(UiPalette.owner_color(state, a.owner, map.seat_order()), 3)
	if level == FogData.MEMORY:
		style.bg_color = UiPalette.PANEL_BG
		panel.modulate = Color(1, 1, 1, 0.72)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var b := FogView.army_breakdown(state, viewing_faction_id, a, map.fog_before)
	var tip := TooltipText.from_breakdown(b)
	var kind := "remembered" if level == FogData.MEMORY else ("glimpse" if level == FogRules.GLIMPSE else "vision")
	var title := add_text(FogView.army_heading(state, a), tip, UiPalette.TEXT_PRIMARY, box)
	title.name = "ArmyTitle"
	title.add_theme_font_override("font", UiFonts.name())
	title.add_theme_font_size_override("font_size", UiPalette.TYPE_NAME)
	link(title, kind)
	if a.ruler != null:
		var note := add_text("A ruler is hard to hide: you see its name and numbers, but not its wounds or exactly where it goes next. Its kept power is what you know, or the most it could be.",
			TooltipText.plain("A rival ruler", RulesCodex.text("intel")), UiPalette.TEXT_SECONDARY, box)
		note.name = "RulerFogNote"
		link(note, "rival_known")
		# The ruler's face only while it is seen: a remembered ghost keeps its name but not its face (RulerFace.shows_face).
		RulerPanel.fill(box, state, a, map.request_codex, RulerFace.shows_face(state, viewing_faction_id, a))
		_face_hover(box.find_child("RulerPortrait", true, false) as Control, a)
		return
	var total: Dictionary = a.seen.get("total", {})
	var count_text := FogView.range_text(total)
	if level == FogData.MEMORY:
		count_text += ", %s" % FogView._ago(state, int(a.seen.get("turn", 0)))
	var count := add_text("Fighters: %s" % count_text, tip, UiPalette.TEXT_PRIMARY, box)
	count.name = "FightersLabel"
	link(count, kind, b)
	if a.ruler == null:
		_add_foe_flame_line(a, box)  # newcomer round 7: its flame in clear sight, "Flame unknown" and why otherwise
	for line in b.lines:
		var type_id := String(line.get("type", ""))
		var row: Control = unit_row(box, type_id, a.owner, int(line.value)) if not type_id.is_empty() else box
		var ut: UnitType = null
		for u in a.units:
			if u.type.id == type_id:
				ut = u.type
		var unit_tip := tip
		if ut != null:
			unit_tip = "%s\n\n%s" % [tip, TooltipText.wrap_text("%s %s" % [Breakdown.unit_type_description(ut), FogView.scout_line(ut)])]
		var l := add_text(String(line.label), unit_tip, UiPalette.TEXT_PRIMARY, row)
		l.name = "UnitCount"
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link(l, "unit_count")
	if a.commander != null:
		var crow := unit_row(box, a.commander.type.id, a.owner, 1)
		var c := add_text("Led by a %s" % a.commander.type.name, TooltipText.plain("Commander: %s" % a.commander.type.name,
			Breakdown.unit_type_description(a.commander.type)), UiPalette.GILT, crow)
		c.name = "CommanderLabel"
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link(c, "commander")
	var last := add_text("Last turn: %s" % FogView.last_turn_text(state, a, map.fog_before), TooltipText.plain("Last turn",
		"What you saw at %s at the start of the last turn, for comparison: a band crossing (about 15 to about 20) can be a few fighters, not five. %s" % [
			TurnResolver._province_name(state, a.location), RulesCodex.text("estimates")]), UiPalette.TEXT_SECONDARY, box)
	last.name = "LastTurnLabel"
	link(last, "glimpse")
	if level != FogRules.CLEAR:
		var how := add_text("Fight them, or cast Far Sight once you have a mage, to see them exactly." if state.magic else "Fight them to see them exactly.",
			TooltipText.plain("Seeing them exactly", RulesCodex.text("sight")), UiPalette.TEXT_SECONDARY, box)
		how.name = "SeeExactly"
		link(how, "vision")


## 12-30, the led march: on the ruler's card, who marches along when the ruler does: one button for each army standing there and one for
## none, the current choice pressed. Nothing where no army stands with the ruler, or once the ruler has a march (take it back to choose again).
func _add_company(a: Army, box: Control) -> void:
	if orders == null or a.owner != viewing_faction_id or not orders.march_target(a.id).is_empty():
		return
	var choices: Array = orders.company_choices().duplicate()
	if choices.is_empty():
		return
	choices.sort_custom(func(x, y): return TurnReportText.army_name(state, x.id, a.owner).naturalnocasecmp_to(TurnReportText.army_name(state, y.id, a.owner)) < 0)
	var row := HFlowContainer.new()
	row.name = "CompanyRow"
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	box.add_child(row)
	var who := RulerRules._cap(RulerRules.current_name(state, a.owner))
	var head := add_text("Marches with", TooltipText.plain("Marches with", OfficerRules.ruler_rule(state)), UiPalette.TEXT_SECONDARY, row)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	link(head, OfficerRules.MARCH_CODEX)
	var now: String = orders.company()
	for x: Army in choices:
		var name := TurnReportText.army_name(state, x.id, a.owner)
		var tip := "%s leads %s: one march order takes both. %s" % [who, name, OfficerRules.command_rule()] if x.commander == null \
			else "%s leads %s, and %s rides beside: one march order takes both." % [RulerRules._cap(OfficerRules.short_name(x.commander)), name, RulerRules.current_name(state, a.owner)]
		_company_button(row, ArmyPanel.short_name(name), x.id, now == x.id, tip)
	_company_button(row, "March alone", OrdersController.ALONE, now.is_empty(), "%s marches alone, and the armies here stay. One without a commander can't march while no one leads it." % who)


func _company_button(row: Control, words: String, id: String, on: bool, tip: String) -> void:
	var b := action_button("Company_%s" % id.replace("-", "_"), words, "", TooltipText.plain(words, tip), OfficerRules.MARCH_CODEX)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.pressed.connect(func():
		orders.pick_company(id)
		map.cards.refresh_selection.call_deferred())
	row.add_child(b)


## 12-22 (docs/cloud-run-1222-commanders.md): who leads this army, on its own line under its members, in a game with hired commanders
## (nothing in any other game): "Led by Ser Aldric Vane, Knight Captain" in gilt, "Led by King Corvane I" for a ruler's army, or "No
## commander: hire one where you recruit" for an army without. The hover says what the leader gives.
func _add_leader(a: Army, box: Control) -> void:
	if not OfficerRules.in_play(state):
		return
	var text := OfficerRules.led_by(a, RulerRules.current_name(state, a.owner) if a.ruler != null else "")
	var tip := ""
	var colour := UiPalette.GILT
	var ruler_army := OfficerRules.leading_ruler(state, a)
	var led_only := OfficerRules.led_march_on(state)  # 12-30: units march only when led
	var with_ruler := ""
	if led_only and orders != null and a.owner == viewing_faction_id:
		ruler_army = null
		var king := RulerRules.ruler_army(state, a.owner)
		if king != null and king.location == a.location:
			var going := orders.marching_with(king.id)
			with_ruler = going if not going.is_empty() else ("" if orders.pick_is_alone() and not orders.march_target(king.id).is_empty() else orders.company())
			if a.id == with_ruler and a.commander == null:
				ruler_army = king
	if a.ruler != null:
		var led := OfficerRules.ruler_led(state, a.owner)
		if led_only and orders != null and a.owner == viewing_faction_id:
			led = state.find_army(with_ruler)
		text = "Leads %s" % TurnReportText.army_name(state, led.id, a.owner) if led != null else "Rides alone"
		if led_only and led != null:
			text = "%s %s · %d/%d units" % ["Leads" if led.commander == null else "Rides with", TurnReportText.army_name(state, led.id, a.owner), led.units.size(),
				OfficerData.COMMAND_RULER + (OfficerRules.command_of(led.commander) if led.commander != null else 0)]
		tip = OfficerRules.ruler_rule(state)
	elif ruler_army != null:
		text = "Led by %s" % RulerRules.current_name(state, a.owner)
		tip = OfficerRules.ruler_rule(state)
	elif a.commander != null:
		tip = "%s. %s %s" % [RecruitSection.hire_line(a.commander.type), OfficerRules.trait_text(a.commander.type.trait_id), OfficerRules.line(a.commander.type.id)]
	else:
		text = "No commander"
		colour = UiPalette.TEXT_SECONDARY
		tip = "This army has no leader. It moves and fights as any army does, without the +%d morale a commander gives. Hire one where you recruit, or move one over from another army here (Armies here)." % AutoBattleResolver.COMMANDER_MORALE
		if OfficerRules.needs_leader(state, a):
			var why := nobody_leads(a) if a.owner == viewing_faction_id else ""
			var king := RulerRules.ruler_army(state, a.owner)
			if why.is_empty() and king != null and king.location == a.location:
				text = "No commander: %s can lead them" % RulerRules.current_name(state, a.owner)
				tip = "March this army and %s marches at its head. %s" % [RulerRules.current_name(state, a.owner), OfficerRules.ruler_rule(state)]
			else:
				text = "Nobody leads them: they hold"
				colour = UiPalette.NEGATIVE.lightened(0.25)
				tip = "%s %s" % [why, OfficerRules.march_rule()] if not why.is_empty() else OfficerRules.march_rule()
	var leads := OfficerRules.leads_text(state, a, ruler_army) if a.ruler == null else ""  # the command rule: "Leads 4/6"
	if ruler_army == null and OfficerRules.needs_leader(state, a) and not leads.contains(" over,"):
		leads = ""  # 12-30: that nobody leads them is the whole line
	if not leads.is_empty():
		text += " · " + leads
		tip = "%s %s" % [OfficerRules.command_rule(), tip]
		if leads.contains("morale in battle"):
			colour = UiPalette.NEGATIVE.lightened(0.25)
	var l := add_text(text, TooltipText.plain(text, tip), colour, box)
	l.name = "ArmyLeader"
	l.add_theme_font_size_override("font_size", 15)
	link(l, OfficerRules.MARCH_CODEX if led_only and a.commander == null else OfficerRules.CODEX)
	if a.ruler != null:
		_add_company(a, box)
	var casts := OfficerRules.casts_text(state, a)  # 12-23: a caster commander: "Casts Sunlance · Mastery 1"
	if not casts.is_empty():
		var c := add_text(casts, TooltipText.plain(casts, "%s Mastery makes the same spells stronger: your research raises it, to +3 at most." % a.commander.type.trait_description), UiPalette.GILT, box)
		c.name = "ArmyCaster"
		c.add_theme_font_size_override("font_size", 15)
		link(c, "caster_commanders")
