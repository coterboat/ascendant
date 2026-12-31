class_name RecruitSection
extends CardBase
## UX-3 (design/UX_WAR_TABLE.md §3.2): the province card's Recruit section, moved from the side panel. The Recruit button on
## an owned province opens it, and it holds what the panel showed when that province was selected:
##   - a game with sieges: "Recruit at <fort>" with its count this turn, the recruit buttons for the fort selected (the engine too, at
##     a keep or a citadel), each with its price breakdown and, where it would leave a mage's rank exposed, the warning, and under
##     them a picker of every fort you own (each with its count, greyed with the rules' reason when it can't take recruits);
##   - a game without: "Recruit at <capital>" and its buttons;
##   - "View fortress" on the 3D board, at a capital;
##   - with Warband Muster, "Recruit with <ruler>": how many are left and one button per regular unit;
##   - "Gold after recruits", with its breakdown, so the price of the next recruit is never a surprise.
## Each recruit row (the engine's too) is the unit's button (a click is one recruit) and, beside it, "+5" and "Max N" (newcomer rounds 1 and 2: one
## click per unit, 6-8 clicks a turn): each says how many it queues and its hover what they cost, the gold they leave and the fort's
## recruits a turn after them (Forecast.recruit_room), before anything is queued. They queue one RecruitOrder a unit, as that many
## clicks would (MapScreen.queue_recruits). The rows keep one order (OrdersController.recruit_row_order: a unit that joins goes last),
## and a row's warnings and refusals are under all the rows, so a line that appears never pushes a row down under the pointer.
## Every button queues through the map screen (queue_recruit, queue_recruit_at, queue_recruit_with_ruler), so the order is checked
## by the same rules it always was. The card builds it hidden when the section is closed and the Recruit button shows it.

var province_id := ""


## True when the viewer can recruit in `pid` (the section has something to show): the capital, or a fort of yours in a game
## with sieges, or the province where your ruler stands when it can recruit in the field.
static func available(host: MapScreen, pid: String) -> bool:
	if host.orders == null or host.state == null:
		return false
	var f := host.state.find_faction(host.viewing_faction_id)
	if f == null:
		return false
	if host.state.sieges:
		if host.orders.recruit_places().any(func(r): return r.province == pid):
			return true
	elif pid == f.capital:
		return true
	var info := host.orders.ruler_recruit_info()
	return bool(info.get("ok", false)) and info.province == pid


static func make(host: MapScreen, pid: String) -> RecruitSection:
	var section := RecruitSection.new()
	section.map = host
	section.province_id = pid
	section._build()
	return section


func _init() -> void:
	super()
	name = "RecruitSection"


func _build() -> void:
	var f: Faction = state.find_faction(viewing_faction_id)
	if orders == null or f == null:
		return
	if state.sieges:
		_add_fort_recruit_section(f)  # M3c S-3: recruit at any fort you own
	elif province_id == f.capital:
		var capital := state.find_province(f.capital)
		add_heading("Recruit at %s" % capital.name, 18)
		_add_repeat_button(RecruitOrder.AT_CAPITAL)
		var notes := []
		_add_commander_rows(f, RecruitOrder.AT_CAPITAL, true, notes)  # 12-22: hired commanders, one row above the units
		for ut in OrdersController.recruit_row_order(orders.recruitable_types()):
			var b := Button.new()
			b.name = "Recruit_%s" % ut.id.validate_node_name()
			b.text = _recruit_text(ut)
			b.tooltip_text = TooltipText.from_breakdown(orders.recruit_breakdown(ut.id, RecruitOrder.AT_CAPITAL, _mage_locked(ut)))
			_style_unit_button(b, ut.id, f.id)  # a scout's line joins the tooltip, then the codex link ends it
			link(b, "recruit")
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.pressed.connect(map.queue_recruit.bind(ut.id))
			if _grey_if_mage_locked(b, ut, notes):  # newcomer round 6: the mage shows, greyed with how to unlock it
				pass
			elif not _grey_if_unpoured(b, ut, f.capital, notes):  # CW-12: a candlebeast greys where it can't be poured
				notes.append(_add_rank_warning.bind(ut, ""))  # M5-8
			_add_row(b, ut, RecruitOrder.AT_CAPITAL)
		_add_fortress_view_button(f.capital)  # under the recruit buttons: it shows once the board is ready, and must never push them
		for note in notes:
			(note as Callable).call()
	_add_ruler_recruit_section()
	_add_upkeep_line()
	add_gold_after(self)


## 12-23, in a game with upkeep (UpkeepRules): "Keeping your armies: 6 gold a turn; 5 more Knights make it 8.", the recruits ordered so far counted.
func _add_upkeep_line() -> void:
	var next := UpkeepRules.dearest(orders.view_state(), viewing_faction_id, orders.recruitable_types())
	var said := UpkeepRules.line(state, viewing_faction_id, int(orders.gold_after_recruits().get("joining", 0)), next)
	if said.is_empty():
		return
	var l := add_text(said, TooltipText.plain("Upkeep", "%s Soldiers are worth what they cost to recruit, and the recruits you have ordered are counted here." % UpkeepRules.rule_text(state.upkeep)),
		UiPalette.TEXT_SECONDARY)
	l.name = "UpkeepLabel"
	link(l, UpkeepRules.CODEX)


## M5-8 (§3.2, §11.2): under the recruit rows, "Crossbowmen: this army will have 8 second-rank and 6 front-rank fighters: its second rank is
## exposed", when recruiting it would leave the army's second rank exposed (MagicView.recruit_warning). Nothing otherwise.
## Ticket 02 (12-17): "Repeat last turn's recruits" above the rows when the last resolved turn recruited here. Round 16's newcomer, with it
## under the rows (below the card's fold), wrote that no such thing existed. It is above them now: it is there for the whole turn, so no row moves
## under the pointer within it. It queues the same units again, each checked as a click on its row would be. It is there for the whole
## turn and greys once recruits are ordered here, so it never comes or goes under the pointer.
func _add_repeat_button(at: String) -> void:
	var rows: Array = orders.last_turn_recruits(at)
	if rows.is_empty():
		return
	var f: Faction = state.find_faction(viewing_faction_id)
	var names := unit_names(state, f)
	var gold := 0
	for r in rows:
		gold += int(r.n) * orders.recruit_cost(String(r.unit_type))
	var b := Button.new()
	b.name = "RepeatLastRecruits"
	b.text = "Repeat last turn: %s" % RecruitRepeat.words(rows, names)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var queued := orders.recruits_queued_at(at)
	b.disabled = queued
	b.tooltip_text = TooltipText.plain("Repeat last turn's recruits", "Orders %s again, as many as the gold and the fort allow, at today's prices (about %d gold). %s" % [
		RecruitRepeat.words(rows, names), gold,
		"You have already ordered recruits here this turn; cancel them to repeat last turn's instead." if queued else "Each is checked as a click on its row would be, and you can cancel any of them in the tray."])
	link(b, "recruit")
	b.pressed.connect(func(): map.repeat_last_recruits(at))
	add_child(b)


func _add_rank_warning(ut: UnitType, at: String) -> void:
	var unit_type_id := String(ut.id)
	var rank := MagicView.recruit_warning(orders.view_state(), viewing_faction_id, unit_type_id, at, orders.orders())
	if rank.is_empty():
		return
	var warn := add_text("%s: %s" % [ut.name, rank], TooltipText.plain("Exposed second rank", "%s %s" % [rank, RulesCodex.text("trait_mage")]), UiPalette.GILT)
	warn.name = "RecruitExposed_%s" % unit_type_id.validate_node_name()
	warn.add_theme_font_size_override("font_size", 15)
	warn.set_meta("rule_text", true)
	CodexLink.attach(warn, "trait_mage", map.request_codex)


## M3a.2: on the 3D board, "View fortress" swoops the camera into the capital's muster yard, where each
## queued recruit appears at once as a ghost in its slot (and back to the map when the view is open).
func _add_fortress_view_button(capital_id: String) -> void:
	var board := map.board
	if board == null or not board.has_method("can_closeup") or not board.can_closeup(capital_id):
		return
	var open: bool = String(board.closeup) == capital_id
	var b := Button.new()
	b.name = "ViewFortressButton"
	b.text = "Back to the map (Esc)" if open else "View fortress: see your muster yard"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", UiPalette.GILT)
	b.tooltip_text = TooltipText.plain("View fortress",
		"A close look at %s's muster yard. Your armies stand there a block to a slot, facing the gate, and each recruit you queue below appears at once as a translucent figure in the slot it will take. An army the yard can't hold musters in the war camp outside the walls. Esc or zooming out goes back to the map." % state.find_province(capital_id).name)
	b.pressed.connect(func():
		if String(board.closeup) == capital_id:
			board.exit_closeup()
		else:
			board.enter_closeup(capital_id))
	add_child(b)


## Warband Muster (§1.4): with the Ninth Fang's province selected, a "Recruit with the Ninth Fang"
## section: how many recruits are left this turn and one button per regular unit, at the same prices.
func _add_ruler_recruit_section() -> void:
	var info := orders.ruler_recruit_info()
	if not info.get("ok", false) or province_id != info.province:
		return
	var heading := add_heading("Recruit with %s" % info.ruler, 18)
	heading.name = "RulerRecruitHeading"
	var left := add_text("%d of %d left this turn (Warband Muster). They join your armies here at the end of the turn, even if %s moves on." % [
		info.left, info.limit, info.ruler],
		TooltipText.plain("Recruit with %s" % info.ruler, info.text), UiPalette.TEXT_SECONDARY)
	left.name = "RulerRecruitLeft"
	link(left, "field_recruit")
	var notes := []
	var types := OrdersController.recruit_row_order(orders.recruitable_types())
	if LeaderRules.hires_in_field(orders.view_state(), viewing_faction_id):  # 12-31: the Warband Answers
		types += OfficerRules.kinds(state.find_faction(viewing_faction_id))
	for ut in types:
		var b := Button.new()
		b.name = "RecruitWithRuler_%s" % ut.id.validate_node_name()
		b.text = "Recruit %s with %s (%d gold)" % [ut.name, info.ruler, orders.recruit_cost(ut.id)]
		b.tooltip_text = TooltipText.from_breakdown(orders.recruit_breakdown(ut.id, RecruitOrder.AT_RULER, _mage_locked(ut)))
		_style_unit_button(b, ut.id, viewing_faction_id)
		link(b, "field_recruit")
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = info.left <= 0
		b.pressed.connect(map.queue_recruit_with_ruler.bind(ut.id))
		if not _grey_if_mage_locked(b, ut, notes):  # newcomer round 6
			_grey_if_unpoured(b, ut, String(info.province), notes)  # CW-12
		_add_row(b, ut, RecruitOrder.AT_RULER, "RecruitWithRuler")
	for note in notes:
		(note as Callable).call()


## A greyed row's hover: `title` and the `reason` over the row's own `tip`, the reason once. The recruit breakdown often
## carries the same reason in its description already (a Siege Ram with no army to carry it): then only the title goes on top
## (newcomer round 5: the greyed Siege Ram's hover said its sentence twice).
static func refused_tip(title: String, reason: String, tip: String) -> String:
	var flat := func(t: String) -> String: return " ".join(t.replace("\n", " ").split(" ", false))
	if not reason.strip_edges().is_empty() and String(flat.call(tip)).contains(String(flat.call(reason))):
		return "%s\n\n%s" % [title, tip]
	return TooltipText.plain(title, reason) + "\n\n" + tip


## CW-12 (design/CANDLEWAKE.md §4.5): greys recruit button `b` for `ut` when it can't be poured at `pid` (a candlebeast outside
## Deep Wake), with the rules' reason at the head of its tooltip and under it, as a fort's refusals read. True when it did.
## Its line goes in `notes` (the section adds them under all the rows).
func _grey_if_unpoured(b: Button, ut: UnitType, pid: String, notes: Array) -> bool:
	var poured := MarkRules.pour_reason(orders.view_state(), viewing_faction_id, ut, pid)
	if poured.is_empty():
		return false
	b.disabled = true
	b.tooltip_text = refused_tip("Can't recruit %s here" % ut.name, poured, b.tooltip_text)
	notes.append(_add_reason.bind(ut, poured))
	return true


## Newcomer round 6 (t17: the player never found Chandler's Apprentices to recruit): a mage the faction can't recruit yet (it knows no
## spell) keeps its row, greyed, with the rules' reason and where to research, so the recruit list says how to get one. True when it
## greyed `b`.
## Newcomer round 7: a mage the faction can't recruit yet (it knows no spell), whose row greys with the reason at the head of its hover.
func _mage_locked(ut: UnitType) -> bool:
	return MagicRules.is_mage(ut) and not MagicRules.knows_a_spell(orders.view_state(), viewing_faction_id)


func _grey_if_mage_locked(b: Button, ut: UnitType, notes: Array) -> bool:
	if not MagicRules.is_mage(ut) or MagicRules.knows_a_spell(orders.view_state(), viewing_faction_id):
		return false
	var reason := mage_locked_reason(MagicRules.mage_gate_reason(orders.view_state(), viewing_faction_id, ut))
	if DeepResearch.is_deep(state, viewing_faction_id):  # spells come with the roads there, and the Magic tab researches none (players, round 4)
		var teach := []
		for nid in DeepResearch.node_ids(viewing_faction_id):
			if String(DeepResearch.node(nid).step) != DeepPathData.HEIGHT and Array(DeepResearch.node(nid).grants).any(func(g):
					return AscensionRules.is_arcana(String(g)) and String(MagicData.SPELLS.get(String(g), {}).get("tier", "")) == "I"):
				teach.append(String(DeepResearch.node(nid).name))
		reason = "%s can be recruited once you know a spell. In this game a road teaches it: research %s (the Research button)." % [ut.name, RulerRules._or_list(teach)]
	b.disabled = true
	b.tooltip_text = refused_tip("Can't recruit %s yet" % ut.name, reason, b.tooltip_text)
	notes.append(_add_reason.bind(ut, reason))
	return true


## Newcomer round 6: the mage gate's reason as the recruit list says it, with where research is chosen: "... Research Draw the Warmth or
## Wax Skin (10 research) in the Magic tab (the top bar's Magic button). ...". Any other reason as it is.
static func mage_locked_reason(reason: String) -> String:
	var at := reason.find(" research).")
	if at < 0:
		return reason
	return reason.substr(0, at) + " research) in the Magic tab (the Magic button in the top bar)." + reason.substr(at + " research).".length())


## A recruit row's words: "Recruit Knights (20 gold)", or, 12-22, for a unit no gold buys in this game: "Wickwardens: they only rise".
func _recruit_text(ut: UnitType) -> String:
	if not DeadRules.no_buy_reason(orders.view_state(), viewing_faction_id, ut).is_empty():
		return "%s: they only rise" % ut.name
	return "Recruit %s (%d gold)" % [ut.name, orders.recruit_cost(ut.id)]


## A refusal's line under the rows: "Siege Ram: needs an army at Crownkeep to carry it...".
func _add_reason(ut: UnitType, reason: String) -> void:
	var text := reason if reason.begins_with(ut.name) else "%s: %s" % [ut.name, reason]
	var why := add_text(text, TooltipText.plain("Why not", reason), UiPalette.NEGATIVE.lightened(0.25))
	why.name = "RecruitReason_%s" % ut.id.validate_node_name()
	why.add_theme_font_size_override("font_size", 15)


## A recruit button: the unit's portrait (its face) at the left, then "Recruit <unit> (<cost> gold)",
## on a raised card that lights its border gilt on hover. M5-2: under fog a scout says so on its card.
func _style_unit_button(b: Button, unit_type_id: String, faction_id: String, cut := true) -> void:
	if FogView.active(state):
		var f := state.find_faction(faction_id)
		for ut in (f.unit_types if f != null else []):
			if ut.id == unit_type_id and not FogView.scout_line(ut).is_empty():
				b.tooltip_text += "\n\n" + TooltipText.wrap_text("%s An army with a scout sees that far." % FogView.scout_line(ut))  # the rest is the codex's
	# Playtest note 5 part 2 (12-22): a recruit row's hover (the Sunstone Adepts' ran to 35 lines) is held to a hover's length; the codex
	# link the caller adds next has the rest.
	if cut:  # not a commander's hire row: its hover is the commanders lane's, with the price rule last
		b.tooltip_text = TooltipText.capped(b.tooltip_text, TooltipText.MAX_LINES - 2)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, ROW_PORTRAIT.y + 10)
	b.icon = Art.face(Art.unit_portrait(state, faction_id, unit_type_id))
	b.set_meta(&"skin_picture", true)  # 12-23: a portrait, not a glyph: a look with light buttons must not ink it dark (FactionSkin)
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", int(ROW_PORTRAIT.x))
	b.add_theme_constant_override("h_separation", 12)
	b.add_theme_font_size_override("font_size", 17)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiPalette.PANEL_RAISED.lightened(0.06 if state_name == "hover" else 0.0)
		sb.border_color = UiPalette.GILT if state_name in ["hover", "pressed"] else UiPalette.PANEL_BORDER
		sb.set_border_width_all(2 if state_name in ["hover", "pressed"] else 1)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 5
		sb.content_margin_right = 10
		sb.content_margin_top = 5
		sb.content_margin_bottom = 5
		if state_name == "disabled":
			sb.bg_color = UiPalette.PANEL_BG
		b.add_theme_stylebox_override(state_name, sb)
	b.add_theme_color_override("font_hover_color", UiPalette.GILT)
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.4))


## The fort's count under the "Recruit at" heading, above the rows: "Crownkeep (citadel): 0 of 8 this turn" with its breakdown. One line
## that never wraps nor grows, whatever forts you own (newcomer round 13, t26): when the fort can't take recruits it says so in a word ("· full") and its hover, and the rules' reason goes under the
## recruit rows (newcomer round 4, t03: a reason appearing here mid-turn pushed every row down and a "Max" click missed).
func _add_here_line(parent: Control, r: Dictionary) -> void:
	var limit := Breakdown.recruit_limit(state, String(r.province), viewing_faction_id, orders.orders())
	var tip := TooltipText.from_breakdown(limit)
	if not r.ok:
		tip = TooltipText.plain("%s can't take recruits" % r.name, String(r.reason)) + "\n\n" + tip
	var count := add_text(place_line(r), tip, UiPalette.TEXT_PRIMARY, parent)
	count.name = "RecruitHere"
	count.add_theme_font_size_override("font_size", 16)
	_one_line(count)
	link(count, "recruit_at")


## A picker row's words: "Blackwood (keep): 2 of 4 this turn", or, when the fort can't take recruits, its count and a word for why
## ("Blackwood (keep): 4 of 4 · full", "Stonegate (keep): 0 of 4 · from turn 10"); the whole reason is in the row's hover and under
## the recruit rows.
static func place_line(r: Dictionary) -> String:
	var head := "%s (%s): %d of %d" % [r.name, SiegeRules.level_word(int(r.level)), int(r.count), int(r.limit)]
	if bool(r.ok):
		return head + " this turn"
	return head + " · " + place_marker(r)


## A word for why a fort can't take recruits, from the rules' code (the reason itself is SiegeRules.check_recruit_at's).
static func place_marker(r: Dictionary) -> String:
	match String(r.get("code", "")):
		"fort_full":
			return "full"
		"fort_just_taken":
			var m := RegEx.create_from_string("from turn (\\d+)").search(String(r.reason))
			return "from turn %s" % m.get_string(1) if m != null else "just taken"
		"fort_cut_off":
			return "cut off"
		"fort_not_held":
			return "not yours"
	return "closed"


## A picker row never wraps: its height can't change with its words.
func _one_line(c: Control) -> void:
	if c is Label:
		(c as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
		(c as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		(c as Label).clip_text = true
	elif c is Button:
		(c as Button).autowrap_mode = TextServer.AUTOWRAP_OFF
		(c as Button).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		(c as Button).clip_text = true


## A fort's reason under the recruit rows: "Blackwood has taken 4 of its 4 recruits this turn (keep)."
func _add_place_reason(r: Dictionary) -> void:
	var why := add_text(String(r.reason), TooltipText.plain("Why not", String(r.reason)), UiPalette.NEGATIVE.lightened(0.25))
	why.name = "RecruitAtReason_%s" % String(r.province).validate_node_name()
	why.add_theme_font_size_override("font_size", 15)


## M3c S-3: "Recruit at <fort>" and its count, the recruit buttons for the fort selected on the map, then a picker of every fort you own
## (each with its count this turn, greyed with the rules' reason when it can't take recruits).
func _add_fort_recruit_section(f: Faction) -> void:
	var places := orders.recruit_places()
	var here := places.filter(func(r): return r.province == province_id)
	if here.is_empty():
		return
	var place: Dictionary = here[0]
	var every := places
	var heading := add_heading("Recruit at %s" % place.name, 18)
	heading.name = "RecruitHeading"
	heading.tooltip_text = TooltipText.plain("Recruit at", RulesCodex.text("recruit_at_forts"))
	heading.mouse_filter = Control.MOUSE_FILTER_PASS
	link(heading, "recruit_at")
	# Newcomer round 13 (t26): the picker of your forts sat here, above the rows, and grew a row for each fort taken; two keeps taken
	# in one turn pushed every recruit row two rows down and the usual "Max" click recruited ×8 Crossbowmen in place of the knights.
	# Above the rows is now only this fort's count, on one line that never wraps, whatever forts you own; the picker is under them.
	_add_here_line(self, place)
	_add_repeat_button("" if place.province == f.capital else String(place.province))
	# Every fort's reason is a line under the recruit rows, never in the picker above them: a fort that fills up mid-turn says so
	# without pushing a row down under the pointer (newcomer round 4, t03). The fort picked that can't take recruits keeps its rows,
	# greyed, so nothing below the picker comes or goes either.
	var notes := []
	var place_notes := []
	for r in every:
		if not r.ok:
			place_notes.append(_add_place_reason.bind(r))
	var at: String = "" if place.province == f.capital else String(place.province)
	_add_commander_rows(f, at, bool(place.ok), notes)  # 12-22: hired commanders, one row above the units
	for ut in orders.recruitable_types_at(String(place.province)):
		var b := Button.new()
		b.name = "Recruit_%s" % ut.id.validate_node_name()
		b.text = _recruit_text(ut)
		var fc := Forecast.recruit_at(orders.view_state(), viewing_faction_id, ut.id, at, orders.orders())
		# newcomer round 7 (t10: the mage's reason three times in one hover): a refusal said at the hover's head is not said again in it
		var refused: bool = bool(place.ok) and not bool(fc.ok) and String(fc.get("code", "")) != "not_enough_gold"
		var tip := TooltipText.from_breakdown(orders.recruit_breakdown(ut.id, at, refused))
		if not place.ok:
			b.disabled = true  # the fort's reason, once, under the rows
			tip = refused_tip("Can't recruit at %s" % place.name, String(place.reason), tip)
		elif not fc.ok and String(fc.code) != "not_enough_gold":
			b.disabled = true
			if String(fc.code) == "mage_needs_spell":  # newcomer round 6: where to research, too
				fc.reason = mage_locked_reason(String(fc.reason))
			tip = refused_tip("Can't recruit %s here" % ut.name, String(fc.reason), tip)
		elif not fc.ok:
			# Playtest note 8 (12-22): a unit the gold left can't pay for is greyed, with the sum in its hover, so the click that could only
			# be refused can't be made. No line is added under the rows for it (nothing moves under the pointer).
			b.disabled = true
			tip = refused_tip("Not enough gold for %s" % ut.name, "Needs %d gold: %s." % [orders.recruit_cost(ut.id), orders.spendable_sum()], tip)
		b.tooltip_text = tip
		_style_unit_button(b, ut.id, f.id)
		link(b, "recruit_at" if not SiegeRules.is_engine(ut) else "recruit")
		if SiegeRules.is_engine(ut):
			CodexLink.attach(b, SiegeRules.engine_codex(ut.id), map.request_codex)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var type_id: String = ut.id
		b.pressed.connect(func(): map.queue_recruit_at(type_id, at))
		_add_row(b, ut, at)
		if place.ok:
			if b.disabled and String(fc.code) == "not_enough_gold":
				pass  # its reason is its hover
			else:
				notes.append(_add_reason.bind(ut, String(fc.reason)) if b.disabled else _add_rank_warning.bind(ut, at))
	if every.size() > 1:
		_add_picker(every)
	# Under the recruit buttons, never above them: it appears once the 3D board is ready, which would push the buttons down under
	# the pointer (newcomer playtest, 12-09).
	if place.province == f.capital:
		_add_fortress_view_button(f.capital)
	for note in place_notes + notes:
		(note as Callable).call()


## Under the recruit rows (newcomer round 13, t26: above them, each fort taken pushed every row down): "Recruit at another fort" and a
## row per fort of yours (each with its count this turn, greyed with the rules' reason when it can't take recruits). A click on one moves
## the card there with the section open, so its rows take the place of these, at the same height.
func _add_picker(places: Array) -> void:
	var title := add_text("Recruit at another fort: click it", TooltipText.plain("Recruit at another fort",
		"Each fort you own can take recruits every turn, up to its own count. Click a fort here to show its recruit buttons in place of these. %s" % RulesCodex.text("recruit_at_forts")),
		UiPalette.TEXT_SECONDARY)
	title.name = "RecruitAtPickerTitle"
	title.add_theme_font_size_override("font_size", 15)
	link(title, "recruit_at")
	var picker := VBoxContainer.new()
	picker.name = "RecruitAtPicker"
	picker.add_theme_constant_override("separation", 2)
	add_child(picker)
	for r in places:
		var b := Button.new()
		b.name = "RecruitAt_%s" % String(r.province).validate_node_name()
		b.toggle_mode = true
		b.button_pressed = r.province == province_id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		b.text = place_line(r)
		_one_line(b)
		var limit := Breakdown.recruit_limit(state, String(r.province), viewing_faction_id, orders.orders())
		var tip := TooltipText.from_breakdown(limit)
		if not r.ok:
			b.disabled = true
			tip = refused_tip("%s can't take recruits" % r.name, String(r.reason), tip)
		else:
			tip = TooltipText.plain("Recruit at %s" % r.name, "Click to recruit here: the recruit buttons show %s's units, and they join your armies there." % r.name) + "\n\n" + tip
		b.tooltip_text = tip
		link(b, "recruit_at")
		var pid := String(r.province)
		b.pressed.connect(func():
			map.cards.carry_sections = true  # the picker moves between your forts: the Recruit section stays open
			# Newcomer round 10 (t14): the pick is never the second click of a move. With an army of yours still picked for a march,
			# select_province took this click as that march's destination and left the card on the capital, whose rows the next
			# click recruited at. The army is let go first, so the card always moves to the fort whose row was clicked.
			map.disarm_move()
			map.selected_army_id = ""
			map.select_province(pid))
		picker.add_child(b)


## One recruit row: the unit's button `b` (a click is one recruit) and "+5" and "Max N"
## beside it. Each quantity button says how many it queues, and its hover what they cost, the gold left and the fort's count after
## them, from Forecast.recruit_room (the rules' own pricing, before anything is queued). Every row has them, the siege engine's too
## (newcomer round 4, t08: the Wallbreakers row had none while every other row did): greyed, with what stops them in their hover,
## when fewer than two fit (an engine needs an army there to carry it, at most FortData.ARMY_ENGINES_MAX an army).
func _add_row(b: Button, ut: UnitType, at: String, prefix: String = "Recruit") -> void:
	var row := HBoxContainer.new()
	row.name = "%sRow_%s" % [prefix, String(ut.id).validate_node_name()]
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	var room := Forecast.recruit_room(orders.view_state(), viewing_faction_id, String(ut.id), at, orders.orders())
	var side := VBoxContainer.new()
	side.name = "Quantity"
	side.add_theme_constant_override("separation", 2)
	row.add_child(side)
	var most := int(room.max)
	# "+5" is always five (greyed when five don't fit), so its label never changes under the pointer; "Max N" is what fits, from two up
	side.add_child(_qty_button("%sFive_%s" % [prefix, String(ut.id).validate_node_name()], "+%d" % QTY_STEP,
		QTY_STEP if most >= QTY_STEP else 0, ut, at, room, b.disabled))
	side.add_child(_qty_button("%sMax_%s" % [prefix, String(ut.id).validate_node_name()], "Max %d" % most if most >= 2 else "Max",
		most, ut, at, room, b.disabled))


## How many the "+5" button adds.
const QTY_STEP := 5
const QTY_W := 80.0


func _qty_button(node_name: String, text: String, n: int, ut: UnitType, at: String, room: Dictionary, row_disabled: bool) -> Button:
	var q := Button.new()
	q.name = node_name
	q.text = text
	q.focus_mode = Control.FOCUS_NONE
	q.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	q.custom_minimum_size = Vector2(QTY_W, (ROW_PORTRAIT.y + 10.0 - 2.0) / 2.0)
	q.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q.add_theme_font_size_override("font_size", 15)
	q.disabled = row_disabled or n < 2
	q.tooltip_text = qty_tip(ut, n, room, at) if n >= 2 else TooltipText.plain("Recruit several",
		_room_words(int(room.max), String(room.stop_reason)))
	link(q, "recruit")
	var type_id := String(ut.id)
	q.pressed.connect(func(): map.queue_recruits(type_id, at, n))
	return q


## What `n` more `ut` would do, for the quantity button's hover: "5 Tuskers: 55 gold, leaving 21. Fangridge: 8 of 8 this turn."
func qty_tip(ut: UnitType, n: int, room: Dictionary, at: String) -> String:
	var left := int((room.gold_after as Array)[n - 1])
	var lines := ["%d %s: %d gold, leaving %d." % [n, ut.name, int(room.price) * n, left]]
	if int(room.limit) > 0:
		var where := state.find_province(at) if not at.is_empty() and at != RecruitOrder.AT_RULER else state.find_province(state.find_faction(viewing_faction_id).capital)
		lines.append("%s: %d of %d this turn after them." % [where.name if where != null else "Here", int(room.count) + n, int(room.limit)])
	if n == int(room.max) and not String(room.stop_reason).is_empty():
		lines.append("No room for more: %s" % String(room.stop_reason))
	return TooltipText.plain("Recruit %d" % n, " ".join(lines) + " Each is its own order; the tray's cross takes them back one at a time.")


## "Room for 3 more now. After that: Mosswatch has taken 3 of its 3 recruits": it read as one sentence that denied itself (players, round 6).
static func _room_words(room: int, stop: String) -> String:
	if stop.is_empty():
		return "Room for %d more now: click the row for one." % room
	return "Room for %d more now. After that: %s" % [room, stop] if room > 0 else "Room for 0 more now: %s" % stop


## 12-22 (docs/cloud-run-1222-commanders.md): the commanders to hire here, in a game with hired commanders (OrdersController.
## hireable_commanders; nothing in any other game). One row above the unit rows, there from turn 1, so no row ever moves: a small
## heading with the price rule in its hover, then a button a kind, its face, name and price ("Banneret\n20 gold"). The hover has its
## numbers, its trait, its Codex line and the price's parts. One a turn, so there are no quantity buttons. A kind that can't be hired
## now (gold aside) is greyed with the rules' reason under the rows.
func _add_commander_rows(f: Faction, at: String, place_ok: bool, notes: Array) -> void:
	var kinds: Array = orders.hireable_commanders(at)
	if kinds.is_empty():
		return
	var view := orders.view_state()
	var dearer := OfficerRules.surcharge(view, f.id)  # players, rounds 1 and 2 (four of six): "prices rise by 10 each time, nothing says why"
	var head := add_text("Hire a commander to lead an army (one a turn)%s" % ("" if dearer <= 0 else ". %d gold dearer, as you have %d" % [dearer, OfficerRules.living(view, f.id)]), TooltipText.plain("Hire a commander",
		"A commander leads one army: +%d morale while it stands, its trait, and under fog its army sees further. An army has one leader. %s" % [
		AutoBattleResolver.COMMANDER_MORALE, OfficerRules.price_rule(view, f.id)]), UiPalette.TEXT_SECONDARY)
	head.name = "HireHeading"
	head.add_theme_font_size_override("font_size", 15)
	link(head, OfficerRules.CODEX)
	var row := HBoxContainer.new()
	row.name = "HireRow"
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	for ut in kinds:
		var b := Button.new()
		b.name = "Hire_%s" % ut.id.validate_node_name()
		b.text = "%s\n%d gold · leads %d" % [ut.name, orders.recruit_cost(ut.id), int(OfficerData.COMMAND.get(ut.id, OfficerData.COMMAND_OTHER))]  # 12-23, a fresh player: "it never says how many units each can lead"
		var fc: Dictionary = Forecast.recruit_at(view, viewing_faction_id, ut.id, at, orders.orders()) if state.sieges \
			else Forecast.recruit(view, viewing_faction_id, ut.id, orders.orders())
		var refused: bool = place_ok and not bool(fc.ok) and String(fc.get("code", "")) != "not_enough_gold"
		var tip := TooltipText.from_breakdown(orders.recruit_breakdown(ut.id, at, refused))
		tip += "\n\n" + TooltipText.wrap_text("%s. %s %s" % [hire_line(ut), OfficerRules.line(ut.id), OfficerRules.price_rule(view, f.id)])
		if not place_ok:
			b.disabled = true
		elif refused:
			b.disabled = true
			tip = refused_tip("Can't hire %s %s now" % ["an" if "AEIOU".contains(ut.name.left(1)) else "a", ut.name], String(fc.reason), tip)
			if not hire_refused:
				hire_refused = true  # one line for the row: the kinds share their reasons (one a turn; nowhere to lead)
				notes.append(_add_reason.bind(ut, String(fc.reason)))
		elif not fc.ok:  # players, round 1 (two of three): the unit rows greyed for want of gold and the commanders beside them did not
			b.disabled = true
			tip = refused_tip("Not enough gold for %s %s" % ["an" if "AEIOU".contains(ut.name.left(1)) else "a", ut.name],
				"Needs %d gold: %s." % [orders.recruit_cost(ut.id), orders.spendable_sum()], tip)
		b.tooltip_text = tip
		_style_unit_button(b, ut.id, f.id, false)
		# three to a row: the face above, then the name and the price, whole
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 40)
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", UiPalette.GILT)
		b.custom_minimum_size = Vector2(0, 110 if kinds.size() <= 3 else 126)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if kinds.size() > 3 else TextServer.AUTOWRAP_OFF  # four to a row: a long name takes two lines
		if kinds.size() > 3:  # "Packmoth er" (players, round 4)
			for look in ["normal", "hover", "pressed", "disabled"]:
				var box := b.get_theme_stylebox(look)
				box.content_margin_left = 2
				box.content_margin_right = 2
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link(b, OfficerRules.CODEX)
		var type_id: String = ut.id
		if state.sieges:
			b.pressed.connect(func(): map.queue_recruit_at(type_id, at))
		else:
			b.pressed.connect(map.queue_recruit.bind(type_id))
		row.add_child(b)
	# Where a hire would go, always one line under the row (so nothing moves): the army he will lead, or that every army here has a
	# leader and he will wait as an army of his own.
	var place := view.find_province(at if not at.is_empty() else f.capital)
	var unled: Army = null
	for a in TurnResolver._sorted_armies(view):
		if place != null and a.owner == f.id and a.location == place.id and a.ruler == null and a.commander == null \
				and not OfficerRules.ruler_keeps_out(view, a) and orders.march_target(a.id) in ["", place.id]:  # players, round 2 (Crown, t9): not one marching out
			unled = a
			break
	# Players, round 2: "A hire will lead the Crown's 3rd", and the ruler, marching in that turn, led it instead.
	var ruler_in: Army = RulerRules.ruler_army(view, f.id)
	var coming: bool = not OfficerRules.led_march_on(view) and unled != null and ruler_in != null and ruler_in.location != place.id and orders.march_target(ruler_in.id) == place.id
	var goes := add_text("%s arrives and leads %s: a hire waits here as an army of his own." % [RulerRules._cap(RulerRules.current_name(view, f.id)),
		TurnReportText.army_name(view, unled.id, f.id)] if coming else "A hire will lead %s." % TurnReportText.army_name(view, unled.id, f.id) if unled != null \
		else "Every army staying here has a leader: a hire waits here as an army of his own.",
		TooltipText.plain("Where a hire goes", ("Units march only when led, so a hire is what an army here with no leader waits for; it can march next turn. " if OfficerRules.led_march_on(view) else "") + "A new commander leads the first army here that has no leader. When every army here has one (your ruler leads the army it stands with), he waits as an army of his own: open an army's card and use Give commander or Swap commanders under Armies here to place him, or recruit units, which join the first army that takes them."),
		UiPalette.TEXT_SECONDARY)
	goes.name = "HireGoes"
	goes.add_theme_font_size_override("font_size", 14)


var hire_refused := false


## A commander kind in a line: "+2 morale while it stands · Inspire: +2 morale".
static func hire_line(ut: UnitType) -> String:
	var short := OfficerRules.trait_short(ut.trait_id)
	return "Leads %d units · +%d morale while it stands · %s%s" % [int(OfficerData.COMMAND.get(ut.id, OfficerData.COMMAND_OTHER)), OfficerRules.leader_morale(ut), ut.trait_id, ": %s" % short if not short.is_empty() else ""]


## {unit id: its name} of everything `f` can order: its units, the commanders ("1 lord_marshal") and, with sieges, its engine ("1 siege_ram",
## players, round 3).
static func unit_names(p_state: GameState, f: Faction) -> Dictionary:
	var names := {}
	for ut in f.unit_types + OfficerRules.kinds(f):
		names[ut.id] = ut.name
	if p_state.sieges:
		var engine := SiegeRules.engine_type(f.id)
		names[engine.id] = engine.name
	return names
