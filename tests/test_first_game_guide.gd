extends "res://tests/test_case.gd"
## MVP-1 (#141) acceptance, the first-game guide (ui/first_game_guide.gd): headless, through the real GameScreen.
## - the three steps tick from real orders (the map's own queue_move / queue_recruit, then End turn);
## - the card shows once, and Settings' "Show the first-game guide again" brings it back;
## - it never shows for a seat the computer plays, and a watch game has none;
## - hotseat shows a card per seat, behind the handoff cover, from that seat's own orders only;
## - one line per system that is on (rulers, paths, forts, fog, magic, independents), each linked to its codex entry;
## - the link to the new "How to play" codex entry works, and the entry says what the ticket asked;
## - nothing in the card reads a truth accessor (M5-2's static scan, tests/test_fog_ui.gd, run on this file too), and
##   in a hotseat fog game the second seat's card is the same whatever the first seat did.
## Settings go to the runner's temporary file: each test starts with the hint unseen and leaves it unseen.

const FogUi := preload("res://tests/test_fog_ui.gd")
const GAME_SCENE := "res://ui/game_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
const VS_COMPUTER := {"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "normal"}}
const HOTSEAT := {"players": [CROWN, CLANS], "seed": 4242}


# --- fixtures -------------------------------------------------------------------------------------

func _unseen() -> void:
	assert_eq(GameSettings.reset_hint(GameSettings.HINT_FIRST_GAME), "")
	assert_false(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "the guide has not been seen")


func _game(config: Dictionary) -> GameScreen:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(config)
	return game


## Presses Ready on the handoff cover, when there is one.
func _ready_up(game: GameScreen) -> void:
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()


## A legal move for the faction giving orders: its first army to a neighbor of where it stands. Through the map's own queue.
func _move(game: GameScreen) -> String:
	var s := game.session.state()
	var fid := game.session.current_player()
	for a in s.armies:
		if a.owner == fid:
			var to: String = s.find_province(a.location).neighbors[0]
			return game.map.queue_move(a.id, to)
	return "no army"


## A recruit for the faction giving orders: the first unit type it can pay for. Through the map's own queue.
func _recruit(game: GameScreen) -> String:
	var why := "nothing to recruit"
	for ut in game.map.orders.recruitable_types():
		why = game.map.queue_recruit(ut.id)
		if why.is_empty():
			return ""
	return why


## The text a person reads on the card, joined: labels, ticks, buttons and the system lines.
func _card_text(guide: FirstGameGuide) -> String:
	var out := PackedStringArray()
	_collect(guide, out)
	return "\n".join(out)


func _collect(node: Node, out: PackedStringArray) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is RichTextLabel:
		out.append((node as RichTextLabel).get_parsed_text())
	elif node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for c in node.get_children():
		_collect(c, out)


# --- the codex entry --------------------------------------------------------------------------------

func test_how_to_play_is_the_codex_entry_after_the_first() -> void:
	var keys := RulesCodex.ENTRIES.keys()
	assert_eq(keys[1], "how_to_play", "directly after the first entry")
	var e := RulesCodex.entry("how_to_play")
	assert_eq(e.title, "How to play")
	var text := String(e.text).to_lower()
	for word in ["read", "plan", "commit", "resolve", "watch"]:
		assert_true(text.contains(word), "the turn loop names %s" % word)
	assert_true(text.contains("same time") and text.contains("together"), "simultaneous orders")
	assert_true(text.contains("hover") and text.contains("right-click"), "where every number explains itself")
	assert_true(text.contains("how a turn resolves"), "and the entry on the resolution order, which the codex links")
	assert_false(String(e.text).contains("_") or String(e.text).contains("["), "plain text: no raw ids, no links")


func test_every_link_the_guide_makes_is_a_codex_entry() -> void:
	assert_true(RulesCodex.ENTRIES.has(FirstGameGuide.HOW_TO_PLAY))
	for step in FirstGameGuide.STEPS:
		assert_true(RulesCodex.ENTRIES.has(String(step.entry)), "step %s links %s" % [step.id, step.entry])
		assert_false(String(step.title).is_empty() or String(step.tip).is_empty(), "step %s says what to do" % step.id)
	for s in FirstGameGuide.SYSTEMS:
		assert_false(String(s.name).is_empty() or String(s.rest).is_empty() or String(s.tip).is_empty(), "system %s has its line and its tooltip" % s.id)
		assert_true(String(s.name).length() + String(s.rest).length() <= 48, "system %s is one short line (%d characters)" % [s.id, String(s.name).length() + String(s.rest).length()])
	for step in FirstGameGuide.STEPS:
		assert_true(String(step.title).length() <= 42, "step %s is one short line (%d characters)" % [step.id, String(step.title).length()])
	assert_eq(FirstGameGuide.STEPS.map(func(s): return s.id), ["move", "recruit", "research", "plan", "end_turn"], "the four of UX-9 and the Research of round 16, in the order a turn goes")
	for s in FirstGameGuide.SYSTEMS:
		assert_true(RulesCodex.ENTRIES.has(String(s.entry)), "%s links %s" % [s.id, s.entry])


# --- the steps tick from real orders ----------------------------------------------------------------

func test_the_steps_tick_from_real_orders() -> void:
	_unseen()
	var game := _game(VS_COMPUTER)
	var guide := game.first_game_guide
	assert_true(guide.visible, "the card is up on turn 1 of a first game")
	assert_eq(guide.showing(), CROWN)
	assert_eq(guide.steps(), {"move": false, "recruit": false, "plan": false, "end_turn": false}, "nothing done yet")
	assert_eq(guide.progress_label.text, "0 of 4")
	assert_eq(guide.next_step(), "move", "the first step is lit")
	assert_eq(_move(game), "")
	assert_eq(guide.steps(), {"move": true, "recruit": false, "plan": false, "end_turn": false}, "a queued move ticks the first step")
	assert_eq(_recruit(game), "")
	assert_eq(guide.steps(), {"move": true, "recruit": true, "plan": false, "end_turn": false}, "a queued recruit ticks the second")
	assert_eq(guide.progress_label.text, "2 of 4")
	assert_eq(guide.next_step(), "plan", "then the Plan's")
	# The ticks follow the orders, not a memory of having clicked: cancel the move and it unticks.
	var at := game.session.current_orders().find_custom(func(o): return o is MoveOrder)
	assert_eq(game.session.cancel_order(at), "")
	game.map.orders_changed.emit()
	assert_eq(guide.steps(), {"move": false, "recruit": true, "plan": false, "end_turn": false}, "a cancelled move unticks")
	assert_eq(_move(game), "")
	assert_eq(game.end_turn(), "")
	assert_eq(guide.steps(), {"move": true, "recruit": true, "plan": true, "end_turn": true}, "End turn ticks the third")
	assert_true(guide.lingering() and guide.closing_label.visible, "the card stays a moment over the playback, every step ticked")
	assert_eq(guide.showing(), "", "and is no longer asking for anything")
	guide.end_linger()
	assert_false(guide.visible, "then it goes")
	game.free()


func test_a_step_is_ticked_by_its_own_kind_of_order_only() -> void:
	var move := MoveOrder.new("a", "b")
	var recruit := RecruitOrder.new("spearmen")
	assert_eq(FirstGameGuide.step_states([], false), {"move": false, "recruit": false, "research": false, "plan": false, "end_turn": false})
	assert_eq(FirstGameGuide.step_states([move], false), {"move": true, "recruit": false, "research": false, "plan": false, "end_turn": false})
	assert_eq(FirstGameGuide.step_states([recruit], false), {"move": false, "recruit": true, "research": false, "plan": false, "end_turn": false})
	assert_eq(FirstGameGuide.step_states([recruit, move], true), {"move": true, "recruit": true, "research": false, "plan": true, "end_turn": true})
	assert_eq(FirstGameGuide.step_states([ResearchOrder.new("x")], false), {"move": false, "recruit": false, "research": true, "plan": false, "end_turn": false}, "round 16: a research choice ticks its own")


## Newcomer round 16: the Research button went unseen for three turns. In a game with paths the card asks for it; in one without, it doesn't.
func test_research_is_a_step_only_where_there_is_research() -> void:
	_unseen()
	var plain := _game(VS_COMPUTER)
	assert_false(plain.first_game_guide.steps().has("research"), "no paths, no step")
	assert_false((plain.first_game_guide.step_checks["research"] as Control).visible)
	plain.free()
	_unseen()
	var config := VS_COMPUTER.duplicate()
	config.merge({"rulers": true, "paths": true, "magic": true})
	var game := _game(config)
	var guide := game.first_game_guide
	assert_eq(guide.progress_label.text, "0 of 5")
	assert_true((guide.step_checks["research"] as Control).visible)
	assert_true((guide.step_checks["research"] as Control).tooltip_text.replace("\n", " ").contains("cast them by themselves"), "and says there is no cast button")
	game.free()
	_unseen()


## UX-9: the third step ticks once the Plan is shown, by the seal (review before sealing is on in a first game) or the Plan tab, for
## the person giving orders only.
func test_the_plan_step_ticks_when_the_plan_is_shown() -> void:
	assert_eq(FirstGameGuide.step_states([], false, true), {"move": false, "recruit": false, "research": false, "plan": true, "end_turn": false})
	_unseen()
	var game := _game(VS_COMPUTER)
	var guide := game.first_game_guide
	assert_eq(_move(game), "")
	assert_false(bool(guide.steps().plan), "not shown yet")
	game.plan_hud.open_plan()
	assert_true(bool(guide.steps().plan), "the Plan opened: its step ticks")
	assert_eq(guide.next_step(), "recruit", "the step not done yet is lit, in order")
	game.chronicle_hud.close()
	game.map.orders_changed.emit()
	assert_true(bool(guide.steps().plan), "and stays ticked")
	game.free()
	# The Plan tab of the Chronicle ticks it too.
	_unseen()
	var g2 := _game(VS_COMPUTER)
	g2.chronicle_hud.open()
	g2.chronicle_hud.column.plan_tab.pressed.emit()
	assert_true(bool(g2.first_game_guide.steps().plan), "the Plan tab")
	g2.free()


func test_each_step_explains_itself_and_links_its_entry() -> void:
	_unseen()
	var game := _game(VS_COMPUTER)
	var guide := game.first_game_guide
	for step in FirstGameGuide.STEPS:
		var check: CheckBox = guide.step_checks[step.id]
		assert_eq(check.text, step.title)
		assert_true(check.tooltip_text.contains(String(step.tip).substr(0, 24)), "%s has its tooltip" % step.id)
		assert_eq(CodexLink.key_at(check), step.entry, "%s: right-click or F1 opens %s" % [step.id, step.entry])
	# UX-1: the steps point at the Table (the card at the bottom left, the seal at the bottom right), not at the old bars.
	# UX-9: they point at the army and the March on its card, the capital's Recruit, the tray and the Plan, and the seal.
	assert_true(FirstGameGuide.STEPS[0].title.contains("army") and FirstGameGuide.STEPS[0].title.contains("March"), "the first names the army and March")
	assert_true(FirstGameGuide.STEPS[1].title.contains("capital") and FirstGameGuide.STEPS[1].title.contains("Recruit"), "the second the capital's Recruit")
	assert_true(FirstGameGuide.STEPS[3].title.contains("tray") and FirstGameGuide.STEPS[3].title.contains("Plan"), "the third the tray and the Plan")
	assert_true(FirstGameGuide.STEPS[4].title.contains("seal"), "the last the seal")
	for step in FirstGameGuide.STEPS:
		assert_false(String(step.title).contains("side panel") or String(step.title).contains("top right"), "%s names a place that is gone" % step.id)
	game.free()


# --- shown once, brought back by the setting --------------------------------------------------------

func test_the_card_shows_once_and_the_setting_brings_it_back() -> void:
	_unseen()
	var first := _game(VS_COMPUTER)
	assert_true(first.first_game_guide.visible, "the first game shows it")
	assert_false(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "showing it is not enough: the person has not finished turn 1")
	assert_eq(_move(first), "")
	assert_eq(first.end_turn(), "")
	assert_true(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "ending the first turn remembers it")
	first.free()
	var second := _game(VS_COMPUTER)
	assert_false(second.first_game_guide.visible, "the second game does not show it")
	assert_eq(second.first_game_guide.showing(), "")
	second.free()
	# Settings' button takes it back.
	var panel := SettingsPanel.new()
	panel.open(GameSettings.new(GameSettings.default_path))
	assert_eq(panel.guide_button.text, "Show the first-game guide again")
	assert_false(panel.guide_button.tooltip_text.is_empty(), "the button explains itself")
	panel.guide_button.pressed.emit()
	assert_false(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "the setting is back")
	assert_true(panel.guide_note.visible and panel.guide_note.text.contains("next game"), "and says when")
	panel.free()
	var third := _game(VS_COMPUTER)
	assert_true(third.first_game_guide.visible, "the next game shows it again")
	third.free()
	_unseen()


func test_hide_closes_the_card_and_remembers_it() -> void:
	_unseen()
	var game := _game(VS_COMPUTER)
	assert_true(game.first_game_guide.visible)
	game.first_game_guide.hide_button.pressed.emit()
	assert_false(game.first_game_guide.visible, "Hide closes the card")
	game.map.orders_changed.emit()
	assert_false(game.first_game_guide.visible, "and it stays closed while the orders change")
	assert_true(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "a person who hid it has seen it")
	game.free()
	_unseen()


func test_the_card_is_for_turn_1_only() -> void:
	_unseen()
	var game := _game(VS_COMPUTER)
	assert_eq(game.end_turn(), "")
	game.first_game_guide.end_linger()
	assert_eq(game.session.turn_number(), 2)
	assert_false(game.first_game_guide.visible, "turn 2 has no card")
	game.map.orders_changed.emit()
	assert_false(game.first_game_guide.visible, "however the orders change")
	assert_eq(game.first_game_guide.showing(), "")
	game.free()
	_unseen()


func test_the_card_never_blocks_the_map() -> void:
	_unseen()
	var game := _game(VS_COMPUTER)
	var guide := game.first_game_guide
	assert_true(_drawn_over(guide, game.map.map_view) and _drawn_over(guide, game.map.table()), "a small card over the board and the Table")
	assert_true(_layer_of(guide) < game.overlays.layer, "under every overlay layer")
	assert_true(guide.get_parent() != game.overlays, "not a modal")
	assert_eq(guide.mouse_filter, Control.MOUSE_FILTER_STOP, "only the card itself takes clicks")
	assert_true(guide.custom_minimum_size.x <= 400.0, "and it is small")
	assert_eq([guide.anchor_left, guide.anchor_top], [0.0, 0.0], "in the top-left corner: clear of the hover forecast along the bottom and of the capital")
	# UX-1: the Table hangs it under the realm plaque, inside the board's safe area (the hang point moved with the top bar).
	var hud := game.map.table()
	hud.relayout()
	assert_true(hud.placed().has("guide"), "the Table places the card")
	assert_true(TableLayout.safe_area(hud.viewport_size()).encloses(hud.placed()["guide"]), "inside the safe area, under the realm plaque and right of the notification stack")
	assert_true((hud.placed()["guide"] as Rect2).end.x <= hud.framing_area().position.x, "and left of the area the map is framed in: it never covers the map")
	assert_eq(guide.offset_top, (hud.placed()["guide"] as Rect2).position.y, "its offsets are the Table's")
	game.free()
	_unseen()


## #282: on turn 1 the card stayed on top of the Rulers panel and covered its heading, the ruler's name and the portrait: the panel is the
## map screen's own, and the card sat over the whole map screen. Every panel the player opens covers it now, the map screen's own (the
## Rulers panel, the sacrifice dialog over it, the cast dialog) as the overlays (the Codex, the research panel) always did, and the card is
## still up underneath, for when they close.
func test_a_panel_the_player_opens_covers_the_card() -> void:
	_unseen()
	var config := VS_COMPUTER.duplicate()
	config.merge({"rulers": true, "paths": true, "magic": true, "fog": true})
	var game := _game(config)
	var guide := game.first_game_guide
	var map := game.map
	assert_true(guide.visible, "turn 1 of a first game: the card is up")
	game.open_ruler_panel()
	assert_true(map.ruler_panel != null and map.ruler_panel.visible, "the Rulers panel is open")
	assert_true(_drawn_over(map.ruler_panel, guide), "and covers the card")
	map.open_sacrifice_dialog()
	assert_true(map.sacrifice_dialog != null and map.sacrifice_dialog.visible, "the sacrifice dialog is open over it")
	assert_true(_drawn_over(map.sacrifice_dialog, guide), "and covers the card too")
	map.close_ruler_panel()
	map.open_cast_dialog(RulerRules.ruler_army(game.session.state(), CROWN).id)  # the ruler casts Far Sight from turn 1 (fog)
	assert_true(map.cast_dialog != null and map.cast_dialog.visible, "the cast dialog is open")
	assert_true(_drawn_over(map.cast_dialog, guide), "and covers the card")
	map.close_cast_dialog()
	game.open_codex("ruler")
	assert_true(game.codex.visible and _drawn_over(game.codex, guide), "the Codex covers it, as it always did")
	game.codex.close()
	game.research_hud.open_panel()
	assert_true(game.research_hud.panel.visible and _drawn_over(game.research_hud.panel, guide), "and so does the research panel")
	game.research_hud.close_all()
	assert_true(guide.visible, "the card was up under them all along")
	game.free()
	_unseen()


## The canvas layer `n` draws on: its nearest CanvasLayer's, 0 without one.
static func _layer_of(n: Node) -> int:
	var p := n
	while p != null:
		if p is CanvasLayer:
			return (p as CanvasLayer).layer
		p = p.get_parent()
	return 0


## True when `a` draws over `b`: on a higher canvas layer, or on the same one and later in the tree (from their nearest common ancestor,
## the branch holding `a` comes after the one holding `b`, or `b` holds `a`). Neither sets a z_index.
static func _drawn_over(a: Node, b: Node) -> bool:
	if _layer_of(a) != _layer_of(b):
		return _layer_of(a) > _layer_of(b)
	var up_a: Array = []
	var p := a
	while p != null:
		up_a.append(p)
		p = p.get_parent()
	var up_b: Array = []
	p = b
	while p != null:
		up_b.append(p)
		p = p.get_parent()
	for i in up_a.size():
		var j := up_b.find(up_a[i])
		if j < 0:
			continue
		if i == 0:
			return false  # `a` holds `b`: a child draws over its parent
		if j == 0:
			return true  # `b` holds `a`
		return (up_a[i - 1] as Node).get_index() > (up_b[j - 1] as Node).get_index()
	return false


# --- who gets a card --------------------------------------------------------------------------------

func test_a_computer_seat_and_a_watch_game_have_no_card() -> void:
	_unseen()
	var seat2 := _game({"players": [CROWN, CLANS], "seed": 4242, "ai": {CROWN: "normal"}})
	assert_true(seat2.first_game_guide.visible, "the person in seat 2 gets theirs once the computer in seat 1 has played")
	assert_eq(seat2.first_game_guide.showing(), CLANS)
	seat2.free()
	var watch := _game({"players": [CROWN, CLANS], "seed": 4242, "ai": {CROWN: "normal", CLANS: "normal"}})
	assert_false(watch.first_game_guide.visible, "a game only the computer plays has none")
	assert_eq(watch.first_game_guide.showing(), "")
	watch.free()
	_unseen()


func test_hotseat_shows_a_card_per_seat_behind_the_cover() -> void:
	_unseen()
	var game := _game(HOTSEAT)
	var guide := game.first_game_guide
	assert_eq(guide.showing(), CROWN, "seat 1 first")
	assert_true(guide.title_label.text.contains("Player 1"), "the card says whose it is")
	assert_eq(_move(game), "")
	assert_eq(_recruit(game), "")
	assert_eq(guide.steps(), {"move": true, "recruit": true, "plan": false, "end_turn": false})
	assert_eq(game.end_turn(), "")
	assert_true(game.handoff.visible, "the cover is up")
	assert_false(guide.visible, "and no card shows behind it: nothing of seat 1's turn is on screen")
	assert_eq(guide.showing(), "")
	assert_false(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "seat 2 has not had their first turn yet")
	_ready_up(game)
	assert_eq(guide.showing(), CLANS, "seat 2 gets theirs when the cover lifts")
	assert_true(guide.title_label.text.contains("Player 2"))
	assert_eq(guide.steps(), {"move": false, "recruit": false, "plan": false, "end_turn": false}, "from seat 2's own orders: seat 1's ticks are not shown to them")
	assert_eq(_move(game), "")
	assert_eq(guide.steps(), {"move": true, "recruit": false, "plan": false, "end_turn": false})
	assert_eq(game.end_turn(), "")
	assert_true(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "remembered once every person has finished")
	_ready_up(game)
	assert_eq(game.session.turn_number(), 2)
	assert_false(guide.visible, "turn 2 has no card, for either seat")
	game.free()
	_unseen()


func test_in_hotseat_hide_is_per_seat() -> void:
	_unseen()
	var game := _game(HOTSEAT)
	var guide := game.first_game_guide
	guide.hide_button.pressed.emit()
	assert_false(guide.visible)
	assert_false(GameSettings.hint_seen(GameSettings.HINT_FIRST_GAME), "seat 2 still has theirs to see")
	assert_eq(game.end_turn(), "")
	_ready_up(game)
	assert_eq(guide.showing(), CLANS, "seat 1 hiding theirs leaves seat 2's")
	game.free()
	_unseen()


# --- the system lines -------------------------------------------------------------------------------

func test_one_line_per_system_that_is_on_each_linked() -> void:
	_unseen()
	var plain := _game(VS_COMPUTER)
	assert_false(plain.first_game_guide.systems_box.visible, "no system is on: no line")
	plain.free()
	var cases := {
		"rulers": {"rulers": true},
		"paths": {"paths": true},
		"sieges": {"sieges": true},
		"fog": {"fog": true},
		"magic": {"magic": true},
		"independents": {"independents": true},
	}
	for id in cases:
		var config := VS_COMPUTER.duplicate()
		config.merge(cases[id])
		var game := _game(config)
		var guide := game.first_game_guide
		var on: Array = []
		for line_id in guide.system_lines:
			if (guide.system_lines[line_id] as Control).visible:
				on.append(line_id)
		# Paths turn rulers on and magic turns paths and rulers on (the new game screen's boxes): the lines follow the game.
		var expect: Array = FirstGameGuide.systems_on(game.map.state).map(func(s): return s.id)
		assert_true(expect.has(id), "%s is on in its game" % id)
		assert_eq(on, expect, "%s: exactly the systems that are on have a line" % id)
		assert_true(guide.systems_box.visible)
		game.free()
	var all := VS_COMPUTER.duplicate()
	all.merge({"rulers": true, "paths": true, "sieges": true, "fog": true, "magic": true, "independents": true})
	var game := _game(all)
	var guide := game.first_game_guide
	var opened := []
	guide.codex_requested.connect(func(key: String): opened.append(key))
	assert_eq(FirstGameGuide.SYSTEMS.map(func(s): return s.id), ["rulers", "paths", "sieges", "fog", "magic", "independents"], "in a fixed order")
	for s in FirstGameGuide.SYSTEMS:
		var line: RichTextLabel = guide.system_lines[s.id]
		assert_true(line.visible, "%s has its line" % s.id)
		assert_true(line.get_parsed_text().begins_with(String(s.name)), "%s: the line starts with its name" % s.id)
		line.meta_clicked.emit(String(s.entry))
		assert_eq(opened.back(), s.entry, "%s: the name opens its codex entry" % s.id)
	game.free()
	_unseen()


## UI-FIT (#237): the Table folds the guide while a selection card needs the left column (the card outranks it, §1.3): its head, the step
## to do next and the fog line show, the "Also on" row waits, and the step shown follows the ticks. Unfolded, every step is back.
func test_folded_for_a_card_it_shows_the_step_to_do_next_and_the_fog_line() -> void:
	_unseen()
	var all := VS_COMPUTER.duplicate()
	all.merge({"rulers": true, "paths": true, "sieges": true, "fog": true, "magic": true, "independents": true})
	var game := _game(all)
	var guide := game.first_game_guide
	assert_true(guide.visible and not guide.folded(), "the guide is up, unfolded")
	guide.fold_for_card(true)
	assert_true(guide.folded())
	assert_eq(_steps_shown(guide), [guide.next_step()], "folded, only the step to do next shows")
	assert_true((guide.system_lines["fog"] as Control).visible and guide.systems_box.visible, "the fog line stays: it is what the board's fog means")
	assert_false(guide.systems_toggle.visible or guide.systems_lines_box.visible, "the Also on row waits for the unfold")
	for c in [guide.title_label, guide.progress_label, guide.how_button, guide.hide_button]:
		assert_true((c as Control).visible, "the head stays whole: %s" % c.name)
	var first := guide.next_step()
	assert_eq(_move(game), "")
	guide.sync(game.session, game.map.state)
	assert_ne(guide.next_step(), first, "the march ticked")
	assert_eq(_steps_shown(guide), [guide.next_step()], "and the step shown is the next one")
	assert_true(guide.progress_label.tooltip_text.contains("close the card"), "the progress says why the others are away")
	guide.fold_for_card(false)
	assert_eq(_steps_shown(guide).size(), FirstGameGuide.STEPS.size(), "unfolded, every step is back")
	assert_true(guide.systems_toggle.visible, "and the Also on row")
	game.free()
	_unseen()


func _steps_shown(guide: FirstGameGuide) -> Array:
	var out := []
	for step in FirstGameGuide.STEPS:
		if (guide.step_checks[String(step.id)] as Control).visible:
			out.append(String(step.id))
	return out


func test_the_how_to_play_link_opens_the_entry() -> void:
	_unseen()
	var game := _game(VS_COMPUTER)
	game.first_game_guide.how_button.pressed.emit()
	assert_true(game.codex.visible, "the codex opens over the game")
	assert_eq(game.codex.current_key(), "how_to_play", "at How to play")
	game.free()
	# A right-click on a step opens that step's entry, like any linked number.
	_unseen()
	var again := _game(VS_COMPUTER)
	var check: CheckBox = again.first_game_guide.step_checks["move"]
	check.gui_input.emit(CodexLink.right_click())
	assert_eq(again.codex.current_key(), "move")
	again.free()
	_unseen()


# --- fog: nothing leaks ------------------------------------------------------------------------------

## The card's source holds no truth accessor: M5-2's scan (tests/test_fog_ui.gd) on this one file, with no observer path
## to excuse a hit.
func test_the_guide_reads_no_truth_accessor() -> void:
	var path := "res://ui/first_game_guide.gd"
	var re := RegEx.new()
	re.compile("\\.(%s)\\(\\)|\\bOBSERVER\\b|\\bsession\\._[a-z_]+" % "|".join(FogUi.TRUTH))
	var hits := []
	var lines := FileAccess.get_file_as_string(path).split("\n")
	for i in lines.size():
		var code: String = FogUi._code_part(lines[i])
		if not code.is_empty() and re.search(code) != null:
			hits.append("%d: %s" % [i + 1, lines[i].strip_edges()])
	assert_eq(hits, [], "no truth accessor in the guide")
	assert_true(lines.size() > 100, "the scan read the guide")
	assert_false(FogUi.OBSERVER_PATHS.has(path), "and it is on no observer path")
	# It is also not a way round the scan: it may name only the per-viewer pieces of a session.
	var src := FileAccess.get_file_as_string(path)
	for banned in ["FogRules", "FogView", "state_for(", "turn_report", "battle_events", "history("]:
		assert_false(src.contains(banned), "the guide never touches %s" % banned)


func test_a_hotseat_fog_game_shows_seat_2_the_same_card_whatever_seat_1_did() -> void:
	_unseen()
	var texts := []
	for variant in 2:
		var game := _game({"players": [CROWN, CLANS], "seed": 4242, "fog": true})
		if variant == 0:
			assert_eq(_move(game), "")
			assert_eq(_recruit(game), "")
		assert_eq(game.end_turn(), "")
		assert_true(game.handoff.visible)
		assert_false(game.first_game_guide.visible, "nothing on screen behind the cover")
		_ready_up(game)
		assert_eq(game.first_game_guide.showing(), CLANS)
		texts.append(_card_text(game.first_game_guide))
		game.free()
		_unseen()
	assert_eq(texts[0], texts[1], "seat 2's card does not depend on anything seat 1 ordered")
	assert_true(texts[0].contains("Fog of war"), "a fog game has its line")
	var model := GameState.new()
	for f in model.factions:
		assert_false(texts[0].contains(f.faction_name), "the card names no faction (%s)" % f.faction_name)
	for p in model.provinces:
		if model.factions.any(func(f): return f.capital == p.id):
			continue  # the capitals, which every seat knows, are its goal line: "Win: take Crownkeep. Lose: Fangridge falls." (players, round 3)
		assert_false(texts[0].contains(p.name), "the card names no province (%s)" % p.name)
	assert_false(texts[0].contains("gold"), "and no number of the game")


func test_a_fog_game_card_is_the_viewers_own() -> void:
	_unseen()
	var game := _game({"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "normal"}, "fog": true})
	var guide := game.first_game_guide
	assert_true(guide.visible)
	assert_true(guide.system_lines["fog"].visible, "the fog line is there")
	var text := _card_text(guide)
	assert_true(text.contains(String(FirstGameGuide.STEPS[0].title)) and text.contains(String(FirstGameGuide.STEPS[4].title)), "its steps")
	for f in GameState.new().factions:
		assert_false(text.contains(f.faction_name), "no faction is named (%s)" % f.faction_name)
	game.free()
	_unseen()
