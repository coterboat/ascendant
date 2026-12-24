class_name VictoryScreen
extends Control
## End-of-game screen (#8): who won (or that it is a draw), the plain-language summary, and the game in
## numbers: turns played, battles fought, provinces each faction holds and the capitals captured.
## Shows GameSession.victory() (VictoryCheck.summary) and never changes rules state. Every number has
## a tooltip; explanations come from RulesCodex ("victory", "simultaneous_capture", "capture"), and each
## tooltip ends with its codex entry: right-click (or F1) emits codex_requested(key) for the host.
## Seat colours come from UiPalette.seat_color: Player 1 Vermilion, Player 2 Cobalt, whatever faction.
## Builds its children in code, so it works before it is in the tree (headless tests).
## Art (#10): the winner's banner hangs large beside the headline (both banners, smaller, on a draw),
## and each faction's row in "Provinces held" flies its banner by its seat emblem.
##
## M3c S-3 (#101): in a game with forts and sieges, a "Forts and sieges" block gives each faction's forts built,
## sieges won and storms fought, from `siege_stats` (SiegeChronicle.stats(), which the game screen sets), each
## line explained on hover and linked to the codex.
##
## M5-2 (#113, design/M5_MAGIC_FOG.md §2.1): in a fog game, "The fog lifts" block shows what every faction really had at
## the end (its ruler and kept power, mandates, path, gold and armies) and every "what you didn't see" of the game, from
## `fog_lift` (FogView.lift, which the game screen sets from the observer once the game is over).
##
## Layout (MVP-1, #141): the panel is as tall as the window leaves room for (1600x900 and 1280x720 both fit). The body
## scrolls when it is taller (a game with paths, sieges and fog adds blocks), and the buttons below it, New game and Back
## to title with the host's own actions above them, are pinned, so they are always on screen. tests/test_screens_fit.gd
## checks it at both sizes.
##
## API:
##   show_for(session) -> bool    shows session.victory(); false (and hidden) while the game runs
##   show_victory(victory, state = null, players = [], computer_seats = {}, temperaments = {})
##       victory  GameSession.victory() / VictoryCheck.summary()
##       state    the final GameState: display names, and the provinces listed in the tooltips.
##                Without it, names come from the faction and map data.
##       players  faction ids in seat order: row order and seat colours. Without it, the order of
##                victory.provinces_held (which VictoryCheck fills in seat order).
##       computer_seats  GameSession.computer_seats() ({faction id: level}): each computer faction's
##                row gets its "Computer (Normal)" tag (#35), and the seat line says who won in
##                human-vs-computer terms.
##       temperaments  #184: GameSession.computer_temperaments() ({faction id: temperament}): the tag's tooltip names each
##                computer's style ("normal" for a computer seat it doesn't list).
##   computer_tag(faction_name, level, open_codex) -> Label   the tag itself, shared with the game
##                               screen's top bar and the turn report header
##   signal new_game_requested   the "New game" button
##   signal title_requested      the "Back to title" button
##   signal codex_requested(key) a linked number or line was right-clicked (or F1)
##   add_action(name, text, tooltip) -> Button   a smaller button in a row above New game, for the
##                               host's own actions (the game screen's "Final turn report", "View the map")
##   settling() -> bool          newcomer round 2: true for the first moments the screen is up, while it takes no key or click
##
## Newcomer round 2 (turn 19): the player pressed Space twice to skip the last turn's replay, as every turn; the first press ended
## the replay and opened this screen, the second pressed New game, which had the focus, and they landed on a rematch without ever
## seeing they had lost. So the screen never puts the focus on a button by itself, and for its first KEY_SETTLE seconds (CLICK_SETTLE
## for a click) it swallows every key and click: a key held over from skipping can't start a rematch, leave the results or skip past
## "You won" / "You lost". After that a click on a button works; with the keys, Tab first lights a button (its focus ring and its
## name), then Enter or Space presses it. The line under the buttons (KeysLabel) says so.

signal new_game_requested
signal title_requested
signal codex_requested(key: String)

const BACKGROUND := Color("#14131F")  # a shade under UiPalette.PANEL_BG, so the screen reads as a full page
## The winner's banner (STYLE_BIBLE.md 2.1: 192 px tall in panels), and each banner on a draw.
const WINNER_BANNER_HEIGHT := 192.0
const DRAW_BANNER_HEIGHT := 140.0
const ROW_BANNER_HEIGHT := 40.0

var victory := {}
var caption_label: Label
var headline_label: Label
var seat_label: Label
var summary_label: Label
var turns_label: Label
var battles_label: Label
var provinces_box: VBoxContainer
var captures_box: VBoxContainer
var captures_heading: Label
var new_game_button: Button
var title_button: Button
var actions_row: HBoxContainer  # add_action() buttons; hidden while empty
var banner_box: HBoxContainer  # the winner's banner (both on a draw), left of the headline
var _province_labels: Array[Label] = []
var _capture_labels: Array[Label] = []
var paths_heading: Label  # M4-4: "Paths taken", only in a game with paths
var paths_box: VBoxContainer
var _path_labels: Array[Label] = []
## M3c S-3: {faction id: {"forts_built", "sieges_won", "storms"}} (SiegeChronicle.stats()); the host sets it.
var siege_stats := {}
var sieges_heading: Label
var sieges_box: VBoxContainer
## M5-2: {"factions": [{"faction", "name", "lines"}], "missed": [{"turn", "faction", "text"}]} (FogView.lift); {}: none.
var fog_lift := {}
var fog_heading: Label
var fog_box: VBoxContainer
var _scroll: ScrollContainer
var _box: VBoxContainer
## MVP-1 (#141): the panel is as tall as the window leaves room for (SCREEN_MARGIN around it). The body scrolls
## between the panel's top and its buttons, which are pinned, so New game and Back to title are always on screen.
const SCREEN_MARGIN := 20
const PANEL_PADDING := 26
## Newcomer round 2: how long the screen takes no key, and no click, once it is up (seconds).
const KEY_SETTLE := 1.2
const CLICK_SETTLE := 0.5
const KEYS_HELP := "Click a button to go on. With the keys: Tab picks a button, then Enter."
var keys_label: Label
var _shown_at_ms := -1
var _siege_labels: Array[Label] = []


func _init() -> void:
	name = "VictoryScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


## Shows the session's victory summary. Returns false, and stays hidden, while the game is running.
func show_for(session: GameSession) -> bool:
	if session == null or not session.is_over():
		visible = false
		return false
	show_victory(session.victory(), session.state(), session.players(), session.computer_seats(), session.computer_temperaments())
	return true


## Shows a victory summary dictionary (see GameSession.victory()).
func show_victory(summary: Dictionary, state: GameState = null, players: Array = [], computer_seats: Dictionary = {},
		temperaments: Dictionary = {}) -> void:
	victory = summary.duplicate(true)
	var is_draw: bool = summary.get("draw", false)
	var winner := String(summary.get("winner", ""))
	var held: Dictionary = summary.get("provinces_held", {})
	var seats: Array = players.duplicate() if not players.is_empty() else held.keys()
	var three_way := summary.has("fallen_order")  # three seats: the last one standing wins (VictoryCheck, EliminationRules)
	var by_rite := bool(summary.get("rite", false))  # 12-23: the Ascension
	var entry_key := RiteRules.CODEX if by_rite else LandWin.CODEX if summary.get("land", false) else "simultaneous_capture" if is_draw else ("last_standing" if three_way else "victory")
	var rule := RulesCodex.entry(entry_key)
	var rule_tip := TooltipText.plain(String(rule.get("title", "")), String(rule.get("text", "")))
	var turn := int(summary.get("turn", 0))

	var rule_kind := "draw" if is_draw else "game_over"
	caption_label.text = "Game over on turn %d" % turn
	caption_label.tooltip_text = TooltipText.plain("Game over", "The game ended when turn %d finished resolving. %s" % [turn, rule.get("text", "")])
	_link(caption_label, rule_kind)
	var seat := seats.find(winner)
	_clear_banners()
	for fid in (seats if is_draw else [winner]):
		var b := Art.banner_card(String(fid), DRAW_BANNER_HEIGHT if is_draw else WINNER_BANNER_HEIGHT)
		b.name = "Banner_%s" % String(fid).validate_node_name()
		banner_box.add_child(b)
	banner_box.visible = banner_box.get_child_count() > 0
	if is_draw:
		headline_label.text = "It's a draw"
		headline_label.add_theme_color_override("font_color", UiPalette.GILT)
		seat_label.text = "The last two capitals fell in the same turn, so nobody wins." if three_way \
			else "Both capitals fell in the same turn, so nobody wins."
	else:
		headline_label.text = "%s %s%s" % [_faction_name(winner, state), "win" if _faction_name(winner, state).ends_with("s") else "wins", " by land" if summary.get("land", false) else ""]
		if by_rite:
			headline_label.text = "The %s ascend" % _faction_name(winner, state)
		headline_label.add_theme_color_override("font_color", seat_color(seat).lightened(0.25))
		seat_label.text = "Player %d wins the game." % (seat + 1) if seat >= 0 else ""
		if seat >= 0 and not computer_seats.is_empty():
			seat_label.text = _computer_game_line(winner, seat, seats, computer_seats) + your_fall(seats, computer_seats, state)
	_show_ending(winner if by_rite else "", state)
	seat_label.visible = not seat_label.text.is_empty()
	headline_label.tooltip_text = rule_tip
	seat_label.tooltip_text = rule_tip
	summary_label.text = String(summary.get("text", ""))
	summary_label.tooltip_text = TooltipText.plain("How the game ended", String(rule.get("text", "")))
	for l in [headline_label, seat_label, summary_label]:
		_link(l, rule_kind)

	var turns := int(summary.get("turns_played", 0))
	turns_label.text = "Turns played: %d" % turns
	turns_label.tooltip_text = TooltipText.plain("Turns played: %d" % turns,
		"How many turns were resolved in this game, counting the last one. A turn resolves once every player has ended theirs. %s" % RulesCodex.text("hotseat"))
	_link(turns_label, "turns_played")
	var battles := int(summary.get("battles", 0))
	battles_label.text = "Battles fought: %d" % battles
	battles_label.tooltip_text = TooltipText.plain("Battles fought: %d" % battles,
		"Every battle in the whole game, including border battles between armies that tried to swap places. %s" % RulesCodex.text("battle_rounds"))
	_link(battles_label, "battles")

	_clear(provinces_box, _province_labels)
	for i in seats.size():
		var fid := String(seats[i])
		var count := int(held.get(fid, 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var row_banner := Art.banner_card(fid, ROW_BANNER_HEIGHT)
		row_banner.name = "RowBanner"
		row.add_child(row_banner)
		row.add_child(seat_emblem(i))
		var l := _label("%s: %s" % [_faction_name(fid, state), TooltipText.count(count, "province")], 22,
			seat_color(i).lightened(0.3))
		l.tooltip_text = _provinces_tooltip(fid, count, state)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		_link(l, "provinces_held")
		row.add_child(l)
		if computer_seats.has(fid):
			row.add_child(computer_tag(_faction_name(fid, state), String(computer_seats[fid]), codex_requested.emit,
				String(temperaments.get(fid, GameSession.COMPUTER_TEMPERAMENTS[0]))))
		provinces_box.add_child(row)
		_province_labels.append(l)

	_clear(captures_box, _capture_labels)
	var capture_tip := TooltipText.plain(String(RulesCodex.entry("capture").get("title", "")), "%s %s" % [RulesCodex.text("capture"), rule.get("text", "")])
	captures_heading.text = "The order they fell" if three_way else "Capitals captured"
	if three_way:
		var out_tip := TooltipText.plain(String(RulesCodex.entry("faction_out").get("title", "")), RulesCodex.text("faction_out"))
		var order: Array = summary.get("fallen_order", [])
		for k in order.size():
			var o: Dictionary = order[k]
			var l := _label(fallen_line(k + 1, o, state), 20, UiPalette.TEXT_PRIMARY)
			l.name = "Fallen%d" % (k + 1)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.tooltip_text = out_tip
			l.mouse_filter = Control.MOUSE_FILTER_PASS
			CodexLink.attach(l, "faction_out", codex_requested.emit)
			captures_box.add_child(l)
			_capture_labels.append(l)
	for c in ([] if three_way else summary.get("captures", [])):
		var l := _label("%s captured %s, the %s capital." % [_faction_name(String(c.get("captor", "")), state),
			_capital_name(String(c.get("capital", "")), String(c.get("of", "")), state), _faction_name(String(c.get("of", "")), state)], 20, UiPalette.TEXT_PRIMARY)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.tooltip_text = capture_tip
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		_link(l, "captures")
		captures_box.add_child(l)
		_capture_labels.append(l)
	captures_box.visible = not _capture_labels.is_empty()
	captures_heading.visible = captures_box.visible
	# M4-4 (design/M4_ASCENSION.md §9.1): each faction's path, the nodes in the order taken, with turns.
	_clear(paths_box, _path_labels)
	for line in (PathView.victory_lines(state) if state != null else []):
		var l := _label(String(line.text), 15, UiPalette.TEXT_PRIMARY)
		l.name = "Path_%s" % String(line.faction).validate_node_name()
		l.custom_minimum_size = Vector2(380, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.tooltip_text = String(line.tooltip)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		CodexLink.attach(l, "path", codex_requested.emit)
		paths_box.add_child(l)
		_path_labels.append(l)
	paths_box.visible = not _path_labels.is_empty()
	paths_heading.visible = paths_box.visible
	_show_siege_stats(state, seats)  # M3c S-3
	_show_fog_lift(state)  # M5-2
	if not visible:
		_shown_at_ms = Time.get_ticks_msec()
	visible = true
	# Newcomer round 2: no button takes the focus by itself (Space pressed New game), and whatever had it behind lets it go.
	if is_inside_tree():
		var owner_now := get_viewport().gui_get_focus_owner()
		if owner_now != null and not is_ancestor_of(owner_now):
			owner_now.release_focus()


## Newcomer round 2: true while the screen has just come up and takes no key (KEY_SETTLE) or click (`click`: CLICK_SETTLE).
func settling(click: bool = false) -> bool:
	if not visible or _shown_at_ms < 0:
		return false
	return Time.get_ticks_msec() - _shown_at_ms < int((CLICK_SETTLE if click else KEY_SETTLE) * 1000.0)


## Newcomer round 2: while settling, every key and click is swallowed before the GUI sees it. After that, Tab with no button of
## this screen focused lights the first one (Final turn report when the host added it), so a key never presses a button the player
## has not seen lit.
func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return
	var key := event is InputEventKey or event is InputEventJoypadButton
	var click := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	if (key and settling()) or (click and settling(true)):
		get_viewport().set_input_as_handled()
		return
	if key and event.is_pressed() and (event.is_action("ui_focus_next") or event.is_action("ui_focus_prev")):
		var f := get_viewport().gui_get_focus_owner()
		if f == null or not is_ancestor_of(f):
			_first_button().grab_focus()
			get_viewport().set_input_as_handled()


func _first_button() -> Button:
	for c in actions_row.get_children():
		if c is Button and (c as Button).visible and actions_row.visible:
			return c
	return new_game_button


## 12-23: an Ascension's own part of the screen: the sky it leaves across the top, and every rite of the game in a line each. Both go again
## for any other ending.
func _show_ending(winner: String, state: GameState) -> void:
	for n in ["EndingSky", "RitesHeading", "RitesBox"]:
		var old := _box.get_node_or_null(n)
		if old != null:
			_box.remove_child(old)
			old.queue_free()
	if not winner.is_empty():
		var sky := EndingSky.new(winner, String(RiteData.rite(winner).ends))
		_box.add_child(sky)
		_box.move_child(sky, 0)
	var lines := RiteRules.log_lines(state) if state != null and RiteRules.in_play(state) else []
	if lines.is_empty():
		return
	var at := captures_heading
	while at.get_parent() != _box:
		at = at.get_parent()
	var heading := _label("The Ascensions", 22, UiPalette.GILT)
	heading.name = "RitesHeading"
	var box := VBoxContainer.new()
	box.name = "RitesBox"
	for text in lines:
		var l := _label(String(text), 19, UiPalette.TEXT_PRIMARY)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.tooltip_text = TooltipText.plain("The Ascension", RiteRules.rule_text(state))
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		CodexLink.attach(l, RiteRules.CODEX, codex_requested.emit)
		box.add_child(l)
	_box.add_child(heading)
	_box.add_child(box)
	_box.move_child(heading, at.get_index())
	_box.move_child(box, heading.get_index() + 1)


## M3c S-3: each faction's forts built, sieges won and storms, in a game with sieges.
func _show_siege_stats(state: GameState, seats: Array) -> void:
	_clear(sieges_box, _siege_labels)
	var on := state != null and state.sieges
	sieges_box.visible = on
	sieges_heading.visible = on
	if not on:
		return
	for i in seats.size():
		var fid := String(seats[i])
		var st: Dictionary = siege_stats.get(fid, {})
		var built := int(st.get("forts_built", 0))
		var won := int(st.get("sieges_won", 0))
		var storms := int(st.get("storms", 0))
		var name := _faction_name(fid, state)
		var l := _label("%s: %s, %s, %s" % [name, TooltipText.count(built, "fort built", "forts built"),
			TooltipText.count(won, "siege won", "sieges won"), TooltipText.count(storms, "storm")], 19, seat_color(i).lightened(0.3))
		l.name = "Sieges_%s" % fid.validate_node_name()
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		var b := {"title": "%s: forts and sieges" % name,
			"description": "Forts built counts every fort level the %s finished (a palisade, or a keep). A siege is won by the besiegers when the fort falls to them, and by the fort's owner when the siege lines are destroyed (a sally, a relief, or a storm that failed). Storms count the storms the %s fought. %s" % [
				name, name, RulesCodex.text("siege")],
			"lines": [{"label": "Forts built", "value": built, "note": ""}, {"label": "Sieges won", "value": won, "note": ""},
				{"label": "Storms fought", "value": storms, "note": ""}],
			"total_label": "Siege deeds", "total": built + won + storms}
		l.tooltip_text = TooltipText.from_breakdown(b)
		CodexLink.attach(l, "siege", codex_requested.emit)
		sieges_box.add_child(l)
		_siege_labels.append(l)


## M5-2 (§2.1): "The fog lifts": each faction as it really was at the end, and every "what you didn't see" of the game.
func _show_fog_lift(state: GameState) -> void:
	for c in fog_box.get_children():
		fog_box.remove_child(c)
		c.queue_free()
	var on := state != null and state.fog and not fog_lift.is_empty()
	fog_box.visible = on
	fog_heading.visible = on
	if not on:
		return
	for row in fog_lift.get("factions", []):
		var l := _label("%s: %s" % [String(row.name), " ".join(row.lines)], 18, UiPalette.TEXT_PRIMARY)
		l.name = "Lift_%s" % String(row.faction).validate_node_name()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.tooltip_text = TooltipText.plain("What the %s really had" % String(row.name), RulesCodex.text("fog_of_war"))
		CodexLink.attach(l, "fog_of_war", codex_requested.emit)
		fog_box.add_child(l)
	var missed: Array = fog_lift.get("missed", [])
	var head := _label("What you didn't see (%d)" % missed.size() if not missed.is_empty() else "What you didn't see: nothing, every battle was what it looked like.",
		18, UiPalette.GILT)
	head.name = "MissedHeading"
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	head.tooltip_text = TooltipText.plain("What you didn't see", RulesCodex.text("view_odds"))
	CodexLink.attach(head, "view_odds", codex_requested.emit)
	fog_box.add_child(head)
	for m in missed:
		var l := _label("Turn %d, %s: %s" % [int(m.get("turn", 0)), _faction_name(String(m.get("faction", "")), state), String(m.get("text", ""))],
			16, UiPalette.TEXT_SECONDARY)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.tooltip_text = TooltipText.plain("What you didn't see", "Turn %d: the battle the %s fought was not what they saw at the start of the turn." % [
			int(m.get("turn", 0)), _faction_name(String(m.get("faction", "")), state)])
		fog_box.add_child(l)


## Adds a smaller button for the host's own action in a row above "New game". Returns it so the host
## can connect `pressed`.
func add_action(node_name: String, text: String, tooltip: String) -> Button:
	var b := _button(node_name, text, tooltip)
	b.custom_minimum_size = Vector2(220, 44)
	b.add_theme_font_size_override("font_size", 20)
	actions_row.add_child(b)
	actions_row.visible = true
	return b


## One label per faction in the provinces-held list, in row order.
func province_labels() -> Array[Label]:
	return _province_labels


## One label per captured capital.
func capture_labels() -> Array[Label]:
	return _capture_labels


## "Provinces held" as a breakdown: one line per province the faction owns in `state`, totalling the
## count from the victory summary. Without a state, a plain explanation.
func _provinces_tooltip(fid: String, count: int, state: GameState) -> String:
	var description := "How many provinces %s owned when the game ended. Provinces change hands by capture. %s" % [
		_faction_name(fid, state), RulesCodex.text("capture")]
	if state == null:
		return TooltipText.plain("Provinces held: %d" % count, description)
	var lines := []
	for p in state.provinces:
		if p.owner == fid:
			lines.append({"label": p.name, "value": 1, "note": "capital" if p.is_capital else ""})
	return TooltipText.from_breakdown({"title": "Provinces held by %s" % _faction_name(fid, state),
		"description": description, "lines": lines, "total_label": "Provinces held", "total": count})


func _on_new_game_pressed() -> void:
	new_game_requested.emit()


func _on_title_pressed() -> void:
	title_requested.emit()


# --- names and colours ----------------------------------------------------------------------------

static func _faction_name(fid: String, state: GameState) -> String:
	if state != null:
		var f := state.find_faction(fid)
		if f != null:
			return f.faction_name
	var r := FactionData.row(fid)  # CW-7: the preview factions too
	if not r.is_empty():
		return String(r.name)
	return "An unknown faction"


## CW-7 (#258): the name a captured capital goes by: the game's (the Long Vigil once the Candlewake hold it), or without a
## game the faction's own `capital_name`, else the map's.
static func _capital_name(pid: String, of_faction: String, state: GameState) -> String:
	if state == null:
		var named := String(FactionData.row(of_faction).get("capital_name", ""))
		if not named.is_empty():
			return named
	return _province_name(pid, state)


static func _province_name(pid: String, state: GameState) -> String:
	if state != null:
		var p := state.find_province(pid)
		if p != null:
			return p.name
	var named := MapRegistry.province_name(state.map_id if state != null else "", pid)  # the game's own map
	if not named.is_empty():
		return named
	return "a province"


## The seat line of a game with a computer seat: "You beat the computer (Normal)." when the only person
## won, "You lost: the computer (Normal) wins the game." when a computer seat did.
## Three seats: one line of the order the factions fell in: "1. The Thornmane Clans, out on turn 9: the Candlewake took Fangridge."
static func fallen_line(n: int, o: Dictionary, state: GameState = null) -> String:
	return "%d. The %s, out on turn %d: the %s took %s." % [n, _faction_name(String(o.get("faction", "")), state), int(o.get("turn", 0)),
		_faction_name(String(o.get("by", "")), state), _capital_name(String(o.get("capital", "")), String(o.get("faction", "")), state)]


## " You were out on turn 18." for the one person of a game of three whose capital fell before its end, else "" (players, round 2, Candlewake:
## the headline named a winner by land, and that their own capital had fallen stood three screens down).
static func your_fall(seats: Array, computer_seats: Dictionary, state: GameState) -> String:
	var people := seats.filter(func(fid): return not computer_seats.has(fid))
	var f: Faction = state.find_faction(String(people[0])) if state != null and people.size() == 1 else null
	return " You were out on turn %d." % f.out_turn if f != null and f.out_turn > 0 else ""


static func _computer_game_line(winner: String, seat: int, seats: Array, computer_seats: Dictionary) -> String:
	var people := seats.filter(func(fid): return not computer_seats.has(fid))
	if computer_seats.has(winner) and people.size() == 1:  # 12-23, a fresh player: "never 'you lost'"
		return "You lost: the computer (%s) wins the game." % AISeat.level_name(String(computer_seats[winner]))
	if computer_seats.has(winner):
		return "Player %d, the computer (%s), wins the game." % [seat + 1, AISeat.level_name(String(computer_seats[winner]))]
	var humans := seats.filter(func(fid): return not computer_seats.has(fid))
	if humans.size() == 1:
		var levels := []
		for fid in seats:
			if computer_seats.has(fid):
				levels.append(AISeat.level_name(String(computer_seats[fid])))
		return "You beat the computer (%s)." % ", ".join(levels)
	return "Player %d wins the game." % (seat + 1)


## The small "Computer (Normal)" tag shown next to a computer faction (#35): a chip in the panel style.
## Its tooltip says who plays the seat and how (#184: with its `temperament`, its style too), and links to the codex entry
## "computer_opponent"; `open_codex` gets the key on a right-click (or F1, through the host).
static func computer_tag(faction_name: String, level: String, open_codex: Callable = Callable(), temperament: String = "") -> Label:
	var tag := Label.new()
	tag.name = "ComputerTag"
	tag.text = AISeat.tag_text(level)
	tag.add_theme_font_size_override("font_size", 15)
	tag.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var chip := StyleBoxFlat.new()
	chip.bg_color = UiPalette.PANEL_RAISED
	chip.border_color = UiPalette.PANEL_BORDER
	chip.set_border_width_all(1)
	chip.set_corner_radius_all(10)
	chip.content_margin_left = 9
	chip.content_margin_right = 9
	chip.content_margin_top = 2
	chip.content_margin_bottom = 3
	tag.add_theme_stylebox_override("normal", chip)
	tag.mouse_filter = Control.MOUSE_FILTER_PASS
	tag.tooltip_text = TooltipText.plain(tag.text, AISeat.tag_help(faction_name, level, temperament))
	if open_codex.is_valid():
		CodexLink.attach(tag, "computer_opponent", open_codex)
	else:
		tag.tooltip_text = CodexLink.with_link(tag.tooltip_text, "computer_opponent")
	return tag


## The seat's player colour (UiPalette.seat_color, the one source of player colours).
static func seat_color(seat_index: int) -> Color:
	return UiPalette.seat_color(seat_index)


## The seat's emblem from design/STYLE_BIBLE.md 1.1 (P1 circle, P2 square, ...) in the seat colour with
## keylines. SeatEmblem draws it, the same mark the map uses.
static func seat_emblem(seat_index: int) -> SeatEmblem:
	return SeatEmblem.new(seat_index)


# --- nodes ----------------------------------------------------------------------------------------

## Links a label to the codex entry for its kind of number (TooltipText.CODEX).
func _link(l: Control, kind: String) -> void:
	CodexLink.attach(l, TooltipText.codex_for(kind), codex_requested.emit)


func _clear_banners() -> void:
	for c in banner_box.get_children():
		banner_box.remove_child(c)
		c.queue_free()


func _clear(box: Container, list: Array[Label]) -> void:
	list.clear()
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _label(text: String, font_size: int, color: Color) -> Label:
	font_size = maxi(font_size, UiPalette.TYPE_FLOOR)  # UI-FIT (#237): nothing the player reads below the floor
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _heading(text: String, tooltip: String) -> Label:
	var l := _label(text, 26, UiPalette.GILT)
	l.tooltip_text = tooltip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


func _build() -> void:
	var background := ColorRect.new()
	background.name = "Background"
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, SCREEN_MARGIN)
	add_child(margin)
	var centered := HBoxContainer.new()
	centered.name = "Centered"
	centered.alignment = BoxContainer.ALIGNMENT_CENTER
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(centered)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL_BG
	style.border_color = UiPalette.GILT
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(PANEL_PADDING)
	panel.add_theme_stylebox_override("panel", style)
	centered.add_child(panel)

	var frame := VBoxContainer.new()
	frame.name = "Frame"
	frame.add_theme_constant_override("separation", 12)
	panel.add_child(frame)

	# M5-2, MVP-1: the body scrolls when it is taller than the window leaves room for (a game with sieges and fog adds
	# blocks), and the buttons at its foot stay where they are.
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(_scroll)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.custom_minimum_size = Vector2(860, 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	_scroll.add_child(box)
	_box = box

	# The hero: the winner's banner, then the caption, the headline and who won.
	var hero := HBoxContainer.new()
	hero.name = "Hero"
	hero.add_theme_constant_override("separation", 28)
	box.add_child(hero)
	banner_box = HBoxContainer.new()
	banner_box.name = "Banners"
	banner_box.add_theme_constant_override("separation", 12)
	banner_box.visible = false
	hero.add_child(banner_box)
	var titles := VBoxContainer.new()
	titles.name = "Titles"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_theme_constant_override("separation", 8)
	hero.add_child(titles)
	caption_label = _label("Game over", 22, UiPalette.TEXT_SECONDARY)
	caption_label.name = "CaptionLabel"
	caption_label.mouse_filter = Control.MOUSE_FILTER_PASS
	titles.add_child(caption_label)
	headline_label = _label("", 60, UiPalette.GILT)
	headline_label.name = "HeadlineLabel"
	headline_label.mouse_filter = Control.MOUSE_FILTER_PASS
	headline_label.add_theme_color_override("font_outline_color", UiPalette.KEYLINE_INK)
	headline_label.add_theme_constant_override("outline_size", 6)
	titles.add_child(headline_label)
	seat_label = _label("", 24, UiPalette.TEXT_PRIMARY)
	seat_label.name = "SeatLabel"
	seat_label.mouse_filter = Control.MOUSE_FILTER_PASS
	titles.add_child(seat_label)
	box.add_child(HSeparator.new())
	summary_label = _label("", 20, UiPalette.TEXT_SECONDARY)
	summary_label.name = "SummaryLabel"
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(summary_label)

	var stats := HBoxContainer.new()
	stats.name = "Stats"
	stats.add_theme_constant_override("separation", 48)
	box.add_child(stats)
	turns_label = _label("", 26, UiPalette.TEXT_PRIMARY)
	turns_label.name = "TurnsLabel"
	turns_label.mouse_filter = Control.MOUSE_FILTER_PASS
	stats.add_child(turns_label)
	battles_label = _label("", 26, UiPalette.TEXT_PRIMARY)
	battles_label.name = "BattlesLabel"
	battles_label.mouse_filter = Control.MOUSE_FILTER_PASS
	stats.add_child(battles_label)

	# M4-4: in a game with paths, "Paths taken" stands beside "Provinces held", so the page grows little.
	var standing := HBoxContainer.new()
	standing.name = "Standing"
	standing.add_theme_constant_override("separation", 36)
	box.add_child(standing)
	var held := VBoxContainer.new()
	held.name = "Held"
	held.add_theme_constant_override("separation", 6)
	standing.add_child(held)
	held.add_child(_heading("Provinces held", TooltipText.plain("Provinces held",
		"How many provinces each side owned when the game ended. Hover a line to see which ones.")))
	provinces_box = VBoxContainer.new()
	provinces_box.name = "Provinces"
	provinces_box.add_theme_constant_override("separation", 6)
	held.add_child(provinces_box)
	var paths_col := VBoxContainer.new()
	paths_col.name = "PathsColumn"
	paths_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paths_col.add_theme_constant_override("separation", 4)
	standing.add_child(paths_col)
	paths_heading = _heading("Paths taken", TooltipText.plain(String(RulesCodex.entry("path").get("title", "")), RulesCodex.text("path")))
	paths_heading.name = "PathsHeading"
	paths_heading.visible = false
	paths_col.add_child(paths_heading)
	paths_box = VBoxContainer.new()
	paths_box.name = "Paths"
	paths_box.add_theme_constant_override("separation", 4)
	paths_box.visible = false
	paths_col.add_child(paths_box)

	# M3c S-3: forts and sieges, only in a game with sieges.
	sieges_heading = _heading("Forts and sieges", TooltipText.plain(String(RulesCodex.entry("siege").get("title", "")), RulesCodex.text("siege")))
	sieges_heading.name = "SiegesHeading"
	sieges_heading.visible = false
	box.add_child(sieges_heading)
	sieges_box = VBoxContainer.new()
	sieges_box.name = "Sieges"
	sieges_box.add_theme_constant_override("separation", 4)
	sieges_box.visible = false
	box.add_child(sieges_box)

	fog_heading = _heading("The fog lifts", TooltipText.plain("The fog lifts", "%s %s" % [
		"The game is over, so everything hidden is shown: what each side really had, and every battle that was not what it looked like.",
		RulesCodex.text("fog_of_war")]))
	fog_heading.name = "FogHeading"
	fog_heading.visible = false
	box.add_child(fog_heading)
	fog_box = VBoxContainer.new()
	fog_box.name = "FogLift"
	fog_box.add_theme_constant_override("separation", 4)
	fog_box.visible = false
	box.add_child(fog_box)

	captures_box = VBoxContainer.new()
	captures_box.name = "Captures"
	captures_box.add_theme_constant_override("separation", 6)
	box.add_child(captures_box)
	captures_heading = _heading("Capitals captured", TooltipText.plain(String(RulesCodex.entry("victory").get("title", "")), RulesCodex.text("victory")))
	captures_heading.name = "CapturesHeading"
	box.add_child(captures_heading)
	box.move_child(captures_heading, captures_box.get_index())

	actions_row = HBoxContainer.new()
	actions_row.name = "Actions"
	actions_row.add_theme_constant_override("separation", 16)
	actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	actions_row.visible = false
	frame.add_child(actions_row)
	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 20)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(buttons)
	new_game_button = _button("NewGameButton", "New game", "Set up a new game: choose who plays which faction, and a seed.")
	new_game_button.pressed.connect(_on_new_game_pressed)
	buttons.add_child(new_game_button)
	title_button = _button("TitleButton", "Back to title", "Leave this game and go back to the title screen.")
	title_button.pressed.connect(_on_title_pressed)
	buttons.add_child(title_button)
	keys_label = _label(KEYS_HELP, 15, UiPalette.TEXT_SECONDARY)
	keys_label.name = "KeysLabel"
	keys_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys_label.mouse_filter = Control.MOUSE_FILTER_PASS
	keys_label.tooltip_text = TooltipText.plain("Keys on this page",
		"For a moment after this page opens it takes no key or click, so a key still pressed from skipping the replay can't start a new game or leave it. Then click a button, or press Tab to light one and Enter to press it.")
	frame.add_child(keys_label)


func _button(node_name: String, text: String, tooltip: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.tooltip_text = tooltip
	b.custom_minimum_size = Vector2(240, 56)
	b.add_theme_font_size_override("font_size", 24)
	return b
