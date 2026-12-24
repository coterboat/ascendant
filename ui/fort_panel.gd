class_name FortPanel
extends VBoxContainer
## The fort section of the province panel (M3c S-3, #101; design/M3C_SIEGES.md §9.1-§9.3), under the "Fort:"
## line of a game with sieges. Everything a player needs to run a fort, or a siege of one, from the panel alone:
##   - the siege's state: "Besieged by the Thornmane Clans: turn 2 of the siege", or not;
##   - the walls (a WallsBar marking the storm steps), "Walls 5 of 6" and "+4 defense if stormed";
##   - the recruits a turn, and any construction;
##   - during a siege: who is inside and outside the walls, the siege damage, the turn the walls reach 0 and the
##     cut-off;
##   - the viewer's choices: Fortify or Upgrade with its preview, the Storm toggle (naming every army that goes),
##     the Sally ticks (one per army, the ruler's unticked) with what a sally risks, and whether a relief can come.
## Every number shows its breakdown on hover (meta BREAKDOWN), straight from Breakdown or from FortView's
## breakdowns that add up to SiegeRules; a line quoting the rules' own words carries meta REASON instead. Every
## line links its codex entry. The panel reads the state and the viewer's own orders (the map's
## OrdersController), never another seat's; the choices go back through the map (queue_fortify, set_storm,
## set_sally), so they are checked by OrderBook like every order.

## The meta a numbers label keeps its breakdown in (tests read it), and the meta of a line in the rules' words.
const BREAKDOWN := "breakdown"
const REASON := "rules_reason"
const FONT := 17
## UX-3: the lines the province card shows while the panel is closed (the walls, the recruits a turn, a construction, a siege that
## stands); every other line is "the fort panel" the card's button opens (set_expanded).
const SUMMARY := ["WallsBar", "WallsRow", "RecruitLimitLabel", "ConstructionLabel"]

var map: MapScreen
var province_id := ""
## UX-3: the Fortify controls are the province card's own action (FortifyControls), not part of the panel there.
var with_fortify := true
## UX-3: all of the panel shows (the card's "Fort panel" is open), or only its SUMMARY lines.
var expanded := true


## The fort section for `province_id` on `host`'s card, or null when there is nothing to show (no sieges, or no fort, no site
## and nothing the viewer could build there). `with_fortify` false leaves the Fortify controls out (the province card shows them
## as its own action, FortifyControls). `open` false shows only the SUMMARY lines until set_expanded(true).
static func make(host: MapScreen, pid: String, with_fortify_controls: bool = true, open: bool = true) -> FortPanel:
	var s := host.board_state()
	var p := s.find_province(pid) if s != null else null
	if p == null or not s.sieges:
		return null
	if p.fort_level <= 0 and p.works.is_empty() and not _may_fortify_here(host, p):
		return null
	var panel := FortPanel.new()
	panel.map = host
	panel.province_id = pid
	panel.with_fortify = with_fortify_controls
	panel._build()
	panel.set_expanded(open)
	if panel.get_child_count() == 0:
		panel.free()  # an owned province with nothing built: only the Fortify controls would have been here
		return null
	return panel


## What a siege asks of the viewer at `pid`: "storm" (their armies are at an enemy fort with a garrison inside: Storm or wait),
## "sally" (their own fort is besieged with walls left: Sally, or hold) or "". The panel's choices and the army card's siege
## action follow the same rule.
static func siege_choice(host: MapScreen, pid: String) -> String:
	var s := host.board_state()
	var p := s.find_province(pid) if s != null else null
	if p == null or not s.sieges or host.orders == null or s.find_faction(host.viewing_faction_id) == null:
		return ""
	var viewer := host.viewing_faction_id
	var stands := p.fort_level > 0 and SiegeRules.siege_stands(s, pid)
	if stands and p.owner == viewer and p.walls > 0:
		return "sally"
	if p.fort_level > 0 and p.owner != viewer and not SiegeRules.garrison(s, pid).is_empty() and not host.orders.storm_armies(pid).is_empty():
		return "storm"
	return ""


## Shows all of the panel, or only the lines the card keeps in view (SUMMARY).
func set_expanded(on: bool) -> void:
	expanded = on
	for c in get_children():
		if c is CanvasItem:
			c.visible = on or SUMMARY.has(String(c.name)) or c.has_meta("summary")


## Whether the viewer could ever fortify `p` (theirs, not a capital, below a keep): the Fortify button shows.
static func _may_fortify_here(host: MapScreen, p: Province) -> bool:
	if RiteRules.is_site(host.state, p.id):
		return false  # 12-23: no wall stands on a Noonmark in a game that can end there; the card's Noonmark line says what the place is for
	return host.orders != null and not host.viewing_faction_id.is_empty() and p.owner == host.viewing_faction_id \
		and not p.is_capital and p.fort_level < FortData.MAX_BUILT and p.works.is_empty()


func _init() -> void:
	name = "FortSection"
	add_theme_constant_override("separation", 4)


func _build() -> void:
	var s := map.board_state()  # ARM-1: the board a queued muster leaves, so an army it forms can sally
	var p := s.find_province(province_id)
	var viewer := map.viewing_faction_id
	var stands := p.fort_level > 0 and SiegeRules.siege_stands(s, province_id)
	if p.fort_level > 0:
		_add_status(p, stands)
		_add_walls(p)
		_add_recruits(p, viewer)
	if not p.works.is_empty():
		var c := Breakdown.construction(s, province_id)
		var to := int(p.works.to)
		var turns := int(SiegeRules.level_data(to).turns)
		var left := int(p.works.left)
		var text := "Building %s: %s left (%d of %d done), standing at the end of turn %d" % [SiegeRules.fort_phrase(to),
			_count(left, "turn of work", "turns of work"), turns - left, turns, s.current_turn + left]
		if not SiegeRules.besiegers(s, province_id).is_empty():
			text = "Building %s: %s left, stopped while an enemy army is here" % [SiegeRules.fort_phrase(to), _count(left, "turn of work", "turns of work")]
		_number("ConstructionLabel", text, c, UiPalette.GILT)
	if stands:
		_add_siege(p, viewer)
	if map.orders == null or s.find_faction(viewer) == null:
		return
	match siege_choice(map, province_id):
		"sally":
			_add_sally(p, viewer)
		"storm":
			_add_storm(p, viewer)
		_:
			if stands and p.owner == viewer and p.walls <= 0:
				_add_breach_hold(p, viewer)  # newcomer round 6: breached, the panel still shows the odds of holding
	if with_fortify and _may_fortify_here(map, p):
		var fortify := FortifyControls.make(map, province_id)
		if fortify != null:
			add_child(fortify)


# --- what the fort is ----------------------------------------------------------------------------------

func _add_status(p: Province, stands: bool) -> void:
	var s := map.board_state()  # ARM-1: the board a queued muster leaves, so an army it forms can sally
	if stands:
		var who := FortView.besieger_name(s, province_id)
		var n := SiegeRules.turn_of_siege(s, province_id)
		var text := ("Breached, with the %s outside: turn %d of the siege" if p.walls <= 0 else "Besieged by the %s: turn %d of the siege") % [who, n]
		var vf := s.find_faction(map.viewing_faction_id)
		if vf != null and vf.capital == province_id and p.owner == vf.id:
			text += ". " + Forecast.capital_stake_text(s, vf.id)  # newcomer round 5: what is at stake at the capital, where the siege is
		var status := _number("SiegeStatusLabel", text, FortView.turn_of_siege_breakdown(s, province_id), UiPalette.NEGATIVE.lightened(0.15))
		status.set_meta("summary", true)  # a siege that stands shows on the closed card
		return
	var quiet := "Not besieged: the walls repair while no army of another faction is here." \
		if p.walls < SiegeRules.walls_max(p.fort_level) else "Not besieged, walls whole."
	if p.walls <= 0:
		quiet = "Breached, and not besieged: the walls repair while no enemy is here."
	_rules_line("SiegeStatusLabel", quiet, "Not besieged", RulesCodex.text("siege"), "siege", UiPalette.TEXT_SECONDARY)


func _add_walls(p: Province) -> void:
	var s := map.board_state()  # ARM-1: the board a queued muster leaves, so an army it forms can sally
	var walls := Breakdown.walls(s, province_id)
	var bar := WallsBar.new(p.walls, SiegeRules.walls_max(p.fort_level), 14.0, 1.0)
	bar.name = "WallsBar"
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.tooltip_text = TooltipText.from_breakdown(walls)
	bar.set_meta(BREAKDOWN, walls)
	CodexLink.attach(bar, "walls", map.request_codex)
	add_child(bar)
	var row := HFlowContainer.new()
	row.name = "WallsRow"
	row.add_theme_constant_override("h_separation", 14)
	add_child(row)
	var w := _number("WallsLabel", "Walls %d of %d" % [p.walls, SiegeRules.walls_max(p.fort_level)], walls, UiPalette.TEXT_PRIMARY, row)
	var d := Breakdown.walls_defense(s, province_id)
	var text := "+%d defense if stormed" % int(d.total) if p.walls > 0 else "+0 defense: breached, nothing to storm"
	if p.owner.is_empty() and p.walls > 0:  # "+4 if stormed" on a Free Holds keep, and a siege engine bought for walls that give it nothing (players, round 5, Clans t4)
		text = "no use to the Free Holds; +%d once owned" % int(d.total)
	var sd := _number("StormDefenseLabel", text, d, UiPalette.TEXT_SECONDARY, row)
	for l in [w, sd]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF  # in a flow row, each keeps its words together and wraps as a whole


func _add_recruits(p: Province, viewer: String) -> void:
	var s := map.board_state()  # ARM-1: the board a queued muster leaves, so an army it forms can sally
	var mine := p.owner == viewer and map.orders != null
	var b := Breakdown.recruit_limit(s, province_id, viewer if mine else p.owner, map.orders.orders() if mine else [])
	var text := "Recruits: %d a turn (%s)" % [int(b.total), SiegeRules.level_word(p.fort_level)]
	if bool(SiegeRules.cut_off_info(s, province_id).cut_off):
		text += ", none this turn: cut off"
	elif mine:
		text += ", %d ordered" % int(b.ordered)
	_number("RecruitLimitLabel", text, b)


# --- the siege -----------------------------------------------------------------------------------------

func _add_siege(p: Province, viewer: String) -> void:
	var s := map.board_state()  # ARM-1: the board a queued muster leaves, so an army it forms can sally
	var inside := SiegeRules.garrison(s, province_id)
	var outside := SiegeRules.besiegers(s, province_id)
	_number("InsideLabel", "Inside the walls: %s (%s)" % [_names(inside), _count(SiegeRules.troops(inside), "troop")],
		FortView.troops_breakdown(s, inside, "Inside the walls of %s" % p.name))
	var engines := SiegeRules.engines_of(outside)
	var force := _count(SiegeRules.troops(outside), "troop")
	if engines > 0:
		force += " and %s" % SiegeRules.engines_text(SiegeRules.besieging_faction(s, province_id), engines)
	_number("OutsideLabel", "Outside the walls: %s (%s)" % [_names(outside), force],
		FortView.troops_breakdown(s, outside, "Outside the walls of %s" % p.name))
	var dmg := Breakdown.siege_damage(s, province_id)
	_number("SiegeDamageLabel", "Siege damage: %d a turn" % int(dmg.total), dmg)
	var stay := FortView.IF_YOU_STAY if p.owner != viewer and outside.any(func(a): return a.owner == viewer) else FortView.IF_THEY_STAY
	if p.walls > 0:
		var turn := s.current_turn + 1
		var bb := FortView.breach_breakdown(s, province_id, int(dmg.total), stay)
		var end := int(bb.total)
		_number("BreachLabel", "The walls reach 0 %s, %s." % [TurnReportText.reader_end(end, turn), stay], bb, UiPalette.GILT)
	else:
		var l := _rules_line("BreachLabel", "Breached: no walls and no %s for anyone; the garrison fights with +%d cover. The battle comes on its own this turn, in the open, unless one side leaves." % [
			p.terrain, FortData.COVER_DEFENSE], "The breach", RulesCodex.text("breach"), "breach", UiPalette.GILT)
		l.set_meta(REASON, true)
	_add_cut_off(p)


func _add_cut_off(p: Province) -> void:
	var s := map.board_state()  # ARM-1: the board a queued muster leaves, so an army it forms can sally
	var info := SiegeRules.cut_off_info(s, province_id)
	var b := Breakdown.cut_off(s, province_id)
	var who := FortView.besieger_name(s, province_id)
	var text := ""
	if bool(info.cut_off):
		text = "Cut off by %s outside (%d needed): no recruits here, and its %d gold a turn goes to the %s." % [
			_count(int(info.besieger_troops), "troop"), int(info.need), p.income, who]
	elif bool(info.pickets):
		text = "Not cut off: the %s outside are only pickets (%d needed)." % [_count(int(info.besieger_troops), "troop"), int(info.need)]
	else:
		text = "Not cut off yet: from next turn (%d), if the %s outside stay (%d needed)." % [s.current_turn + 2,
			_count(int(info.besieger_troops), "troop"), int(info.need)]
	_number("CutOffLabel", text, b, UiPalette.NEGATIVE.lightened(0.2) if bool(info.cut_off) else UiPalette.TEXT_SECONDARY)


# --- the viewer's choices ------------------------------------------------------------------------------

func _add_sally(p: Province, viewer: String) -> void:
	var s := _odds_state()
	var o := map.orders
	# Newcomer round 5 (t22): the choice and its "Nobody sallies" default sat under a long scroll of odds. The choice comes first, with
	# holding as a choice of its own, ticked while no army sallies; the odds of each choice follow it.
	_heading("SallyHeading", "Sally: come out and fight", "sally")
	var inside := SiegeRules.garrison(s, province_id)
	var ticked := []
	for a in inside:
		if o.sally_index(a.id) >= 0:
			ticked.append(a.id)
	var hold := CheckBox.new()
	hold.name = "SallyHold"
	hold.text = "Nobody sallies: the garrison holds inside the walls"
	hold.button_pressed = ticked.is_empty()
	hold.focus_mode = Control.FOCUS_NONE
	hold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hold.add_theme_font_size_override("font_size", FONT)
	hold.tooltip_text = TooltipText.plain("Hold: the default", "Unless you tick an army below, nobody comes out: the garrison stays inside and, if they storm, fights behind the walls. Ticking this again calls back every sally you ticked.")
	CodexLink.attach(hold, "sally", map.request_codex)
	var queued_ids := ticked.duplicate()
	hold.toggled.connect(func(on: bool):
		if not on:
			hold.set_pressed_no_signal(true)  # holding is undone by ticking an army, not by unticking this
			return
		for id in queued_ids:
			map.set_sally(String(id), false))
	add_child(hold)
	for a in inside:
		var queued := ticked.has(a.id)
		var tick := CheckBox.new()
		tick.name = "SallyTick_%s" % a.id.validate_node_name()
		var title := TurnReportText.army_name(s, a.id, a.owner)
		tick.text = "Sally with %s (%s)" % [title, "your ruler" if a.ruler != null else _count(a.units.size(), "troop")]
		tick.button_pressed = queued
		tick.focus_mode = Control.FOCUS_NONE
		tick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tick.add_theme_font_size_override("font_size", FONT)
		var tip := "Tick to bring %s out of the walls this turn to fight every army outside, in the open: nobody gets walls or ground, but your fighters from inside keep +%d cover. If it loses, it is destroyed; armies left inside are unharmed." % [
			title, FortData.COVER_DEFENSE]
		if a.ruler != null:
			tip = "This is your ruler's army. A sally risks your ruler: if the sally loses, the ruler falls with it. " + tip
		var check := o.sally_check(a.id)
		if not check.is_empty() and not queued:
			tick.disabled = true
			tip = "%s\n\n%s" % [String(check.reason), tip]
		tick.tooltip_text = TooltipText.plain(tick.text, tip)
		CodexLink.attach(tick, "sally", map.request_codex)
		var army_id: String = a.id
		tick.toggled.connect(func(on: bool): map.set_sally(army_id, on))
		add_child(tick)
		if not check.is_empty() and not queued:
			_reason("SallyReason_%s" % a.id.validate_node_name(), String(check.reason))
	if not ticked.is_empty():
		var risk := FortView.staying_breakdown(s, province_id, inside, ticked)
		_number("SallyRisk", FortView.risk_text(s, province_id, inside, ticked), risk, UiPalette.TEXT_SECONDARY)
	var sally_odds := FortView.siege_odds("sally", s, viewer, province_id, o.orders())
	var odds := FortView.odds_text(sally_odds)
	if not odds.is_empty() and not ticked.is_empty():
		_number("SallyOdds", "Sallying now: %s." % odds, FortView.odds_breakdown(sally_odds, "Sally odds"), UiPalette.GILT)
	_add_garrison_odds(p, viewer)
	var relief := o.relief_into(province_id)
	var text := ""
	if not relief.is_empty():
		var ra := s.find_army(relief)
		text = "Relief from %s: %s marches in this turn and meets the siege lines in the open; the whole garrison goes out with it, ticked or not." % [
			s.find_province(ra.location).name, TurnReportText.army_name(s, ra.id, ra.owner)]
	else:
		var reach := []
		var near := 0
		for a in TurnResolver._sorted_armies(s):
			if a.owner == viewer and a.location != province_id and p.neighbors.has(a.location):
				near += 1
				if not reach.has(s.find_province(a.location).name):  # "Nettlefield, Nettlefield and Nettlefield" (players, round 6)
					reach.append(s.find_province(a.location).name)
		if reach.is_empty():
			text = "Relief: no army of yours can reach %s this turn." % p.name
		else:
			text = "Relief: your %s at %s can reach %s this turn. Select one and click %s: the whole garrison comes out to fight beside it." % [
				"army" if near == 1 else "%d armies" % near, RulerRules._and_list(reach), p.name, p.name]
	var l := _rules_line("ReliefNote", text, "Relief", RulesCodex.text("relief"), "relief", UiPalette.TEXT_SECONDARY)
	l.set_meta(REASON, true)


## Newcomer round 6 (t39: once the walls were down the panel no longer showed the odds of holding): at your own fort with its walls
## down and the besiegers outside, the battle through the breach comes on its own this turn. The panel says so and gives your odds of
## holding it, as the garrison stands with your queued orders (FortView.siege_odds "breach", the Needs you line's odds), and what else
## you can do.
func _add_breach_hold(p: Province, viewer: String) -> void:
	var s := map.board_state()
	_heading("OddsHeading", "Your odds this turn", "breach")
	var odds := FortView.siege_odds("breach", s, viewer, province_id, map.orders.orders())
	_odds_line("HoldOdds", "Holding %s through the breach (the battle comes on its own this turn): %%s." % p.name, odds, "Odds at the breach")
	var text := "Hold: stay and fight it in the open; your fighters from inside keep +%d cover. Or bring a relief in, or march out and give %s up." % [
		FortData.COVER_DEFENSE, p.name]
	var l := _rules_line("BreachChoice", text, "The breach", RulesCodex.text("breach"), "breach", UiPalette.TEXT_SECONDARY)
	l.set_meta(REASON, true)


## The garrison's odds lines (S-2, §9.2), before its choices: holding a storm, a sally with every army but the
## ruler's, and a relief with that sally.
func _add_garrison_odds(p: Province, viewer: String) -> void:
	var s := _odds_state()
	var fc := FortView.siege_forecast(s, viewer, province_id, map.orders.orders())
	if not fc.has("storm_odds") and not fc.has("sally_odds"):
		return
	_heading("OddsHeading", "Your odds this turn", "battle_odds")
	# Newcomer round 10 (t14): the army card's danger ("close · won 3 of 6", those next door and those at the walls together) and this
	# line ("likely win · won 24 of 24", only those already at the walls) read as two answers to one question. Each says its scenario,
	# and where others next door could join the storm, the danger's own odds are here too, in the army card's words.
	var joined := _storm_dangers_from_outside(s, viewer)
	var hold := "If they storm this turn, your odds of holding: %s."
	if not joined.is_empty():
		hold = "If only the %s already at %s storm this turn, your odds of holding: %%s." % [
			Forecast._faction_name(s, String(fc.get("besieger", ""))), p.name]
	_odds_line("HoldOdds", hold, fc.get("storm_odds", {}), "If they storm")
	for i in joined.size():
		var d: Dictionary = joined[i]
		_odds_line("HoldOddsJoined" if i == 0 else "HoldOddsJoined%d" % i, "If they attack you here, %s together, your odds of holding: %%s." % String(d.who),
			d.odds, "If they attack you here")
	var others := SiegeRules.garrison(s, province_id).filter(func(a): return a.ruler == null).size()
	if int(fc.get("relief_ordered", 0)) <= 0:  # with a relief on its way nobody sallies alone
		_odds_line("SallyAllOdds", "Sallying with %s: %%s." % ("your army" if others == 1 else "all %d armies but your ruler's" % others),
			fc.get("sally_odds", {}), "Sally odds")
	if fc.has("relief_words"):
		_odds_line("ReliefOdds", "%s: %%s." % String(fc.relief_words), fc.get("relief_odds", {}), "Relief odds")


## The board this turn's battles are fought on: yours with your queued sacrifice and musters done, as the march forecasts have it. The panel
## kept "won 17 of 24" to the digit after 3 power went into Drilled Ranks, which counts this turn (players, round 6, Clans t6).
func _odds_state() -> GameState:
	return map.orders.view_state() if map.orders != null and map.orders.state != null else map.board_state()


## The storm dangers at this fort (Forecast.dangers, the army card's danger line) that count armies from next door as well as those
## already at its walls: the scenario the fort's own "if they storm" line leaves out.
func _storm_dangers_from_outside(s: GameState, viewer: String) -> Array:
	var out := []
	for d in Forecast.dangers(s, viewer, province_id):
		if String(d.kind) == "storm" and (d.get("from", []) as Array).any(func(pid): return String(pid) != province_id):
			out.append(d)
	return out


## An odds line, "<text with the verdict>", explained by its test battles; nothing when there are no odds.
func _odds_line(node_name: String, text: String, odds: Dictionary, title: String) -> void:
	var words := FortView.odds_text(odds)
	if words.is_empty():
		return
	_number(node_name, text % words, FortView.odds_breakdown(odds, title), UiPalette.GILT)


func _add_storm(p: Province, viewer: String) -> void:
	var s := _odds_state()
	var o := map.orders
	_heading("StormHeading", "Storm or wait", "storm")
	var toggle := CheckButton.new()
	toggle.name = "StormToggle"
	toggle.text = "Storm the walls this turn"
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.add_theme_font_size_override("font_size", FONT)
	toggle.button_pressed = o.storm_index(province_id) >= 0
	var check := o.storm_check(province_id)
	# Newcomer round 2: this hover ran the whole siege forecast into its first lines. The answer first, in two short lines; the forecast
	# after a blank line; the rules behind F1.
	var tip := "On: every army of yours at %s attacks the garrison this turn, behind its walls (+%d defense).\nOff: you wait, and the walls drop." % [
		p.name, SiegeRules.walls_defense(p.walls)]
	if not check.is_empty():
		toggle.disabled = true
		tip = "%s\n\n%s" % [String(check.reason), tip]
	var fc := FortView.siege_forecast(s, viewer, province_id, o.orders())  # S-2's §9.2 text, odds included
	var head := []
	for line in tip.split("\n"):
		head.append(TooltipText.wrap_text(line))
	var body := "\n".join(head)
	if fc.ok and not String(fc.text).is_empty():
		body += "\n\n" + TooltipText.wrap_text(String(fc.text))
	toggle.tooltip_text = "Storm\n\n" + body
	CodexLink.attach(toggle, "storm", map.request_codex)
	var pid := province_id
	toggle.toggled.connect(func(on: bool): map.set_storm(pid, on))
	add_child(toggle)
	if not check.is_empty():
		_reason("StormReason", String(check.reason))
		return  # nothing to choose: the reason says why
	var armies := o.storm_armies(province_id)
	var here := armies.filter(func(a): return a.location == province_id).size()
	var b := FortView._make("Armies that storm %s" % p.name, RulesCodex.text("storm"), [
		FortView._line("Your armies at %s" % p.name, here, ""), FortView._line("Marching in this turn", armies.size() - here, "a storm from the march")],
		"Armies that storm", armies.size())
	b["codex"] = "storm"
	var ruler := armies.any(func(a): return a.ruler != null)
	var lead := "Storming this turn:" if toggle.button_pressed else "If you storm,"
	var text := ""
	if armies.size() == 1:
		text = "%s your army at %s goes: %s. To keep an army out, move it away." % [lead, p.name, _names(armies)]
	else:
		var who := "both of your armies" if armies.size() == 2 else "all %d of your armies" % armies.size()
		text = "%s %s at %s go%s: %s. To keep an army out, move it away." % [lead, who, p.name,
			", your ruler's included" if ruler else "", _names(armies)]
	_number("StormNote", text, b, UiPalette.TEXT_SECONDARY)
	# S-2's odds lines (§9.2): storm now, or wait for the breach, and what a relief of theirs would change.
	_odds_line("StormOdds", "Storming now: %s.", fc.get("storm_odds", {}), "Storm odds")
	_odds_line("BreachOdds", "Waiting instead, against their garrison with its +%d cover (a sally or the breach): %%s." % FortData.COVER_DEFENSE,
		fc.get("breach_odds", {}), "Odds at the breach")
	if not Array(fc.get("reach", [])).is_empty():
		_odds_line("ReliefStormOdds", "Storming with %s arriving too: %%s." % Forecast.relief_from(s, fc.reach),
			fc.get("relief_storm_odds", {}), "Storm odds with their relief")


# --- nodes ------------------------------------------------------------------------------------------

## A line showing a number: its breakdown on hover (and kept in meta BREAKDOWN), linked to its codex entry.
func _number(node_name: String, text: String, b: Dictionary, colour: Color = UiPalette.TEXT_PRIMARY, parent: Control = null) -> Label:
	var l := _label(node_name, text, colour, parent)
	l.tooltip_text = TooltipText.from_breakdown(b)
	l.set_meta(BREAKDOWN, b)
	CodexLink.attach(l, TooltipText.codex_for("", b) if b.has("codex") else "fort", map.request_codex)
	return l


## A line in the rules' own words, with a plain tooltip and its codex entry.
func _rules_line(node_name: String, text: String, title: String, rule: String, codex: String, colour: Color = UiPalette.TEXT_PRIMARY) -> Label:
	var l := _label(node_name, text, colour)
	l.tooltip_text = TooltipText.plain(title, rule)
	CodexLink.attach(l, codex, map.request_codex)
	return l


## The rules' reason an order can't be given, on screen under its control.
func _reason(node_name: String, reason: String) -> Label:
	var l := _label(node_name, reason, UiPalette.NEGATIVE.lightened(0.25))
	l.add_theme_font_size_override("font_size", FONT - 2)
	l.tooltip_text = TooltipText.plain("Why not", "%s Orders are checked with the same rules the turn uses." % reason)
	l.set_meta(REASON, true)
	CodexLink.attach(l, "orders", map.request_codex)
	return l


func _heading(node_name: String, text: String, codex: String) -> Label:
	var l := _label(node_name, text, UiPalette.GILT)
	l.add_theme_font_size_override("font_size", 18)
	l.tooltip_text = TooltipText.plain(text, RulesCodex.text(codex))
	CodexLink.attach(l, codex, map.request_codex)
	return l


func _label(node_name: String, text: String, colour: Color, parent: Control = null) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_font_size_override("font_size", FONT)
	l.add_theme_color_override("font_color", colour)
	(parent if parent != null else self).add_child(l)
	return l


## "the Crown's 3rd and King Corvane I" for armies; armies the viewer can't tell apart are counted, not repeated (FortView.army_list).
func _names(armies: Array) -> String:
	return FortView.army_list(map.board_state(), armies)


static func _count(n: int, singular: String, plural: String = "") -> String:
	return "%d %s" % [n, singular if n == 1 else (plural if not plural.is_empty() else singular + "s")]

