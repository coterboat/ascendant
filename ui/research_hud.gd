class_name ResearchHud
extends RefCounted
## Research on the game screen (M4-4, #69; design/M4_ASCENSION.md §9.1): the top bar chip, the research
## panel and the lock-in preview, hosted for GameScreen with the smallest hooks there (one line builds it in
## _build_hud, one line in _update_hud calls refresh()). Everything goes through the GameSession: "Research
## this" and "Swear the Oath" call GameSession.queue_research, so the order lands in the current player's
## order book like any other and is checked by the same rules.
##
## The chip ("Research: Arbalests / 12/15 · this turn", or "Research: pick one / 14 points saved" in the attention
## colour) shows only in a game with paths, while a person gives orders; a click opens the panel. UX-1 (#194): the chips
## are the system row's Research and Magic buttons (TableHud.add_system_button), the progress badge being the chip's second line. The panel
## and the preview sit on the game's Overlays layer, so the codex opens above them. They follow the seat:
## refresh() closes them on the handoff cover, at game over, on a new turn or when another player is at the
## controls, so nothing of one player's research is left on screen for the next (hotseat).

var game: GameScreen
var chip: Button
var magic_chip: Button  # M5-8: "Magic: 3 spells / 2 mages · 1 cast ordered", in a game with magic; a click opens the Magic tab
var panel: ResearchPanel = null
var preview: LockInPreview = null


func _init(p_game: GameScreen) -> void:
	game = p_game
	chip = Button.new()
	chip.name = "ResearchChip"
	chip.focus_mode = Control.FOCUS_NONE
	chip.visible = false
	chip.custom_minimum_size = Vector2(0, 0)
	chip.add_theme_font_size_override("font_size", 15)
	chip.add_theme_constant_override("line_spacing", -7)  # UI-FIT: two lines at the floor still end inside the top band
	chip.pressed.connect(open_panel)
	game.map.table().add_system_button("research", chip)
	magic_chip = Button.new()  # M5-8
	magic_chip.name = "MagicChip"
	magic_chip.focus_mode = Control.FOCUS_NONE
	magic_chip.visible = false
	magic_chip.custom_minimum_size = Vector2(0, 0)
	magic_chip.add_theme_font_size_override("font_size", 15)
	magic_chip.add_theme_constant_override("line_spacing", -7)  # UI-FIT: two lines at the floor still end inside the top band
	magic_chip.pressed.connect(open_magic)
	game.map.table().add_system_button("magic", magic_chip)


## The viewing player's faction while a person gives orders in a game with paths; "" otherwise.
func viewer() -> String:
	var s := game.session
	var st := game.map.state if game.map else null
	if s == null or st == null or not AscensionRules.has_paths(st) or s.phase() != GameSession.Phase.ORDERS:
		return ""
	if game.is_watching() or s.is_computer(s.current_player()) or st.find_faction(s.current_player()) == null:
		return ""
	return s.current_player()


## GameScreen._update_hud: the chip's text and visibility; the panel and preview follow the seat.
func refresh() -> void:
	var fid := viewer()
	chip.visible = not fid.is_empty()
	magic_chip.visible = not fid.is_empty() and MagicRules.has_magic(game.map.state)
	if fid.is_empty():
		close_all()
		return
	var st := game.map.state
	if magic_chip.visible:  # M5-8
		var m := MagicView.chip(st, fid, game.session.current_orders()) if game.map.told == null else MagicView.chip(game.map.told, fid, [])
		magic_chip.text = String(m.text)
		magic_chip.add_theme_color_override("font_color", UiPalette.GILT if m.attention else UiPalette.TEXT_PRIMARY)
		magic_chip.set_meta("breakdown", m.breakdown)
		magic_chip.tooltip_text = "%s\n\n%s" % [TooltipText.from_breakdown(m.breakdown), TooltipText.wrap_text(String(m.tooltip))]
		CodexLink.attach(magic_chip, String(m.codex), game.open_codex)
	var c := PathView.chip(st, fid, game.session.current_orders(), game.session.carried_research())
	chip.text = String(c.text)
	if DeepResearch.is_tracks(st, fid):  # 12-23 (two tracks): the deed currency and the step it is saving toward, one line
		chip.text += "\n" + DeepResearch.track_line(PathView.view_state(st, fid, game.session.current_orders()), fid)
	var asks: bool = c.attention and not (game.guide_hud != null and game.guide_hud.hushes_research())
	chip.add_theme_color_override("font_color", UiPalette.GILT if asks else UiPalette.TEXT_PRIMARY)
	_set_attention(asks)
	var lead := "" if String(c.tooltip).is_empty() else "%s\n\n" % TooltipText.wrap_text(String(c.tooltip))
	chip.tooltip_text = "%s%s\n\n%s" % [lead, TooltipText.from_breakdown(c.breakdown), TooltipText.wrap_text("Click to open the research panel: your path, what each node does and when it would be done, and the enemy's path.")]
	if MagicRules.has_magic(st):  # M5-8: a spell researched ahead of the road says what it does to your transformation
		var target := String(Forecast.research(st, fid, game.session.current_orders()).get("target", ""))
		var delay := Forecast.arcana_delay(st, fid, target, game.session.current_orders()) if not target.is_empty() else {}
		if bool(delay.get("applies", false)):
			chip.tooltip_text = "%s\n\n%s\n\n%s" % [TooltipText.from_breakdown(c.breakdown), TooltipText.wrap_text(String(delay.text)),
				TooltipText.wrap_text("Click to open the research panel: your path, your arcana, and the enemy's path.")]
	CodexLink.attach(chip, String(c.codex), game.open_codex)
	if panel != null and panel.visible:
		if panel.viewer_fid != fid or panel.state == null or panel.state.current_turn != st.current_turn:
			close_all()
		else:
			panel.state = st
			panel.set_orders(game.session.current_orders(), panel.status_text)


## Newcomer round 1 (picks piled up unseen behind a chip whose only signal was its text colour): while nothing is being
## researched and nothing carries on by itself, the chip wears a gilt frame and a "!" pill on its corner, like the
## Chronicle's unread badge, until something is chosen.
var _attention_badge: PanelContainer = null


func _set_attention(on: bool) -> void:
	if on and _attention_badge == null:
		_attention_badge = PanelContainer.new()
		_attention_badge.name = "PickBadge"
		_attention_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = UiPalette.GILT
		style.set_corner_radius_all(9)
		style.content_margin_left = 6
		style.content_margin_right = 6
		_attention_badge.add_theme_stylebox_override("panel", style)
		var mark := Label.new()
		mark.text = "!"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.add_theme_font_size_override("font_size", 15)
		mark.add_theme_color_override("font_color", UiPalette.KEYLINE_INK)
		_attention_badge.add_child(mark)
		chip.add_child(_attention_badge)
		_attention_badge.anchor_left = 1.0
		_attention_badge.anchor_right = 1.0
		_attention_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_attention_badge.offset_left = 6.0
		_attention_badge.offset_right = 6.0
		_attention_badge.offset_top = -7.0
		_attention_badge.offset_bottom = -7.0
	if _attention_badge != null:
		_attention_badge.visible = on
	if on:
		# The button's own box with a gilt border, so the chip keeps its size (nothing moves under the pointer).
		var base = SkinBox.flat_of(chip.get_theme_stylebox("normal"))  # 12-22: the flat itself, whatever look it wears
		if not base is StyleBoxFlat:
			return
		var frame: StyleBoxFlat = (base as StyleBoxFlat).duplicate()
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			if frame.get_content_margin(side) < 0.0:
				frame.set_content_margin(side, base.get_margin(side))
		frame.set_border_width_all(2)
		frame.border_color = UiPalette.GILT
		for st in ["normal", "hover"]:
			chip.add_theme_stylebox_override(st, frame)
	else:
		for st in ["normal", "hover"]:
			chip.remove_theme_stylebox_override(st)


## True while the chip asks for a pick (the frame and the "!" pill are up).
func asks_for_pick() -> bool:
	return _attention_badge != null and _attention_badge.visible


## The chip: opens the research panel on your own path.
func open_panel() -> void:
	var fid := viewer()
	if fid.is_empty():
		return
	if panel == null:
		panel = ResearchPanel.new()
		panel.research_requested.connect(queue)
		panel.plan_requested.connect(queue_plan)  # 12-22: the research queue
		panel.queue_preview_requested.connect(func(nid: String): open_preview(nid, true))  # an Oath is queued only from its preview
		panel.spellbook_requested.connect(queue_spellbook)  # M5-5: the Magic tab's battle spellbook
		panel.preview_requested.connect(open_preview)
		panel.codex_requested.connect(game.open_codex)
		panel.closed.connect(func(): if preview != null: preview.visible = false)
		game.overlays.add_child(panel)
	_raise(panel)
	panel.show_for(game.map.state, fid, game.session.current_orders(), true)


## M5-8: the Magic chip opens the research panel on its Magic tab (the arcana, mastery and the battle spellbook).
func open_magic() -> void:
	open_panel()
	if panel != null:
		panel.show_magic()


## The lock-in preview of the side `node_id` is on, above the panel.
func open_preview(node_id: String, to_queue: bool = false) -> void:
	var fid := viewer()
	if fid.is_empty():
		return
	if preview == null:
		preview = LockInPreview.new()
		preview.confirmed.connect(_on_confirmed)
		preview.queue_confirmed.connect(_on_queue_confirmed)
		preview.codex_requested.connect(game.open_codex)
		game.overlays.add_child(preview)
	_raise(preview)
	preview.show_for(game.map.state, fid, node_id, game.session.current_orders(), to_queue)


## Queues a ResearchOrder for the current player through the session. Returns "" or the rules' reason,
## which the panel shows in its status line either way.
func queue(node_id: String) -> String:
	# 12-22: with a queue behind the target, "Research this" puts the node first and keeps the rest waiting behind it
	var plan := game.session.research_plan()
	var why := game.session.queue_research(node_id) if plan.size() < 2 \
		else game.session.queue_research_plan(AscensionRules.plan_with_head(game.map.state, viewer(), node_id, game.session.current_orders()))
	var status := why
	if why.is_empty():
		var fc := Forecast.research(game.map.state, viewer(), game.session.current_orders())
		status = "Research order given: %s It replaces any research order you gave this turn, and you can cancel it from its token in the tray until you end the turn." % String(fc.get("text", ""))
		if game.map.has_method("_orders_changed"):
			game.map._orders_changed()  # the tray's token, End turn's count and this chip
	if panel != null and panel.visible:
		panel.set_orders(game.session.current_orders(), status)
	return why


## 12-22 research queue: the whole plan after a click in the panel (a card's Queue, a row's Sooner, Later or Remove), as one research
## order through the session. Returns "" or the rules' reason, shown in the panel's status line either way.
func queue_plan(plan: Array) -> String:
	var why := game.session.queue_research_plan(plan)
	var status := why
	if why.is_empty():
		var names := plan.map(func(nid): return AscensionRules.node_name(String(nid)))
		status = "Research queue set: %s. When one is done the next starts the same turn, and spare points carry over." % ", then ".join(names)
		if game.map.has_method("_orders_changed"):
			game.map._orders_changed()
	if panel != null and panel.visible:
		panel.set_orders(game.session.current_orders(), status)
	return why


## M5-5: queues a SpellbookOrder (the Magic tab's battle spellbook) through the session; a new one replaces the
## one given this turn. Returns "" or the rules' reason, shown in the panel's status line either way.
func queue_spellbook(order: Array, off: Array) -> String:
	var why := game.session.queue_spellbook(order, off)
	var status := why
	if why.is_empty():
		status = "Battle spellbook set: %s. It applies from this turn and is kept until you change it; you can cancel it from its token in the tray until you end the turn." % MagicRules.spellbook_text(order, off)
		if game.map.has_method("_orders_changed"):
			game.map._orders_changed()
	if panel != null and panel.visible:
		panel.set_orders(game.session.current_orders(), status)
	return why


## 12-22: "Queue the Oath" on the lock-in preview: the Oath joins the end of the research queue.
func _on_queue_confirmed(node_id: String) -> void:
	if queue_plan(game.session.research_plan() + [node_id]).is_empty() and preview != null:
		preview.visible = false


func _on_confirmed(node_id: String) -> void:
	if queue(node_id).is_empty() and preview != null:
		preview.visible = false


func close_all() -> void:
	if preview != null:
		preview.visible = false
	if panel != null and panel.visible:
		panel.visible = false


func _raise(overlay: Control) -> void:
	game.overlays.move_child(overlay, game.overlays.get_child_count() - 1)
	overlay.visible = true
