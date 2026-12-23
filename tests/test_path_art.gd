extends "res://tests/test_case.gd"
## 12-22, the owner looking at the research screen: "It'd be cool to have art for the Ascension paths too. Maybe we could use what we
## have for concept art." And his loudest note of the night: too much text on screen. The research screen's pictures (PathArt), the
## cards cut to picture, name, one effect line and cost, the foot of the panel behind "?", and the one call changed: an Oath goes
## into the research queue only from its lock-in preview.

const GAME_SCENE := "res://ui/game_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"


func _paths(players: Array = [CROWN, CLANS]) -> GameState:
	var errors := []
	var s := GameState.create(21, players, {"rulers": true, "paths": true}, {}, errors)
	assert_true(s != null, ", ".join(errors))
	return s


func _panel(s: GameState, fid: String, orders: Array = []) -> ResearchPanel:
	var panel := ResearchPanel.new()
	panel.show_for(s, fid, orders, true)
	return panel


func _label(panel: ResearchPanel, nid: String, name: String) -> Label:
	return panel.cards[nid].find_child(name, true, false) as Label


# --- the pictures -------------------------------------------------------------------------------------------

func test_every_oath_and_transformation_of_the_crown_and_the_clans_wears_its_concept_art() -> void:
	for fid in [CROWN, CLANS]:
		for side in AscensionRules.branches_for(fid):
			for nid in [String(AscensionRules.branch_data(side).oath), String(AscensionRules.branch_data(side).transformation)]:
				var art := PathArt.pick(nid, fid)
				assert_eq(String(art.kind), "cut", "%s: cut from the canon concept art" % nid)
				assert_true(art.texture != null and art.texture.get_width() >= 480, "%s: at a size that is not mush" % nid)
		assert_true(PathArt.header(fid) != null, "%s: the path has its own picture" % fid)
	var readme := FileAccess.get_file_as_string("res://assets/ui/paths/README.md")
	for f in DirAccess.get_files_at("res://assets/ui/paths"):
		if f.ends_with(".webp"):
			assert_true(readme.contains("`%s`" % f), "%s names the art it was cut from" % f)


func test_ordinary_nodes_wear_the_unit_or_the_land_they_change_and_gaps_are_known() -> void:
	var expect := {
		"crown_drillyard": "unit", "crown_arbalests": "unit", "crown_stables": "unit", "crown_charters": "plate",
		"beasts_boar_hide": "unit", "beasts_bone_fangs": "unit",
		"beasts_forest_stride": "plate",
		"beasts_raiding": "",  # the one gap of the two shipped factions: no approved picture of a raid
	}
	for nid in expect:
		var fid := String(AscensionRules.node_data(nid).faction)
		assert_eq(PathArt.source(nid, fid), String(expect[nid]), nid)
	# the Candlewake's pictures arrive with the art accepted on 12-22 (claude/ascendant-artin-1222): portraits when they are there, a gap
	# until then, never an error
	for nid in AscensionRules.node_ids(WAKE):
		var art := PathArt.pick(nid, WAKE)
		assert_true(["cut", "unit", "plate", ""].has(String(art.kind)))
		assert_eq(art.texture == null, String(art.kind).is_empty(), nid)


func test_a_card_is_its_picture_its_name_one_effect_line_and_its_cost() -> void:
	var s := _paths()
	var panel := _panel(s, CROWN)
	for nid in AscensionRules.node_ids(CROWN):
		var card: PanelContainer = panel.cards[nid]
		assert_true(panel.pictures[nid] != null, "%s has a picture" % nid)
		for gone in ["Kind", "Numbers", "Reason"]:
			assert_true(card.find_child(gone, true, false) == null, "%s: no %s line on the face" % [nid, gone])
		var effect := _label(panel, nid, "Effect")
		assert_eq(effect.max_lines_visible, 2, "the effect never runs past two rows")
		assert_true(effect.text.length() <= 100, "%s: %s" % [nid, effect.text])
		assert_true(effect.tooltip_text.length() > effect.text.length(), "the full effect, with today's numbers, is on hover")
		assert_true(_label(panel, nid, "Name").tooltip_text.contains(AscensionRules.kind_name(nid).capitalize().left(4)), "the kind is on the name's hover")
	assert_eq(_label(panel, "crown_drillyard", "Cost").text, str(AscensionRules.node_cost("crown_drillyard")), "the cost, once, beside the flask")
	assert_eq(_label(panel, "crown_drillyard", "State").text, "Done turn %d" % int(Forecast.research(s, CROWN, [], "crown_drillyard").done_turn))
	assert_eq(_label(panel, "crown_arbalests", "State").text, "Needs Drillyard")
	assert_eq(_label(panel, "crown_oath_forge", "State").text, "Needs 2 more nodes")
	assert_eq(_label(panel, "crown_living_iron", "Effect").text, "Knights become Iron Knights. The Iron Colossus joins your roster.")
	assert_eq(_label(panel, "crown_oath_forge", "Effect").text, "Deep Mines: every hills province you own earns 4 more gold.")
	assert_true(_label(panel, "crown_living_iron", "Cost").has_meta("breakdown"), "the cost keeps its breakdown")
	assert_eq(String(panel.pictures["crown_living_iron"].get_meta("art")), "cut")
	assert_true(panel.pictures["crown_living_iron"].custom_minimum_size.y > panel.pictures["crown_oath_forge"].custom_minimum_size.y, "a transformation's picture is the larger")
	assert_eq(panel.pictures["crown_drillyard"].custom_minimum_size, ResearchPanel.NODE_ART)
	panel.set_orders([ResearchOrder.new("crown_drillyard")])
	assert_true(_label(panel, "crown_drillyard", "State").text.begins_with("Researching · turn "), _label(panel, "crown_drillyard", "State").text)
	var done := AscensionRules.with_nodes(s, CROWN, ["crown_drillyard", "crown_charters", "crown_oath_dawn"], 3)
	var later := _panel(done, CROWN)
	assert_eq(_label(later, "crown_drillyard", "State").text, "Researched, turn 3")
	assert_eq(_label(later, "crown_oath_forge", "State").text, "Closed")
	# the enemy's path, read-only: the same face, in "their" words
	later.show_enemy(CLANS)
	assert_eq(_label(later, "beasts_boar_hide", "State").text, "Not researched")
	assert_eq(_label(later, "beasts_boar_hide", "Cost").text, "10")
	assert_true(_label(later, "beasts_blood_pact", "Effect").text.ends_with("joins their army."), _label(later, "beasts_blood_pact", "Effect").text)
	assert_true(later.pictures["beasts_blood_pact"] != null)
	assert_true(later.pictures["beasts_raiding"] != null and String(later.pictures["beasts_raiding"].get_meta("art")).is_empty(), "a gap wears the faction's crest")
	panel.free()
	later.free()


func test_the_path_has_a_banner_and_the_foot_of_the_panel_is_behind_the_question_mark() -> void:
	var panel := _panel(_paths(), CROWN)
	assert_true(panel.banner_slot.visible and panel.banner_slot.get_child_count() == 1, "the Sunstone Path's picture is beside the title")
	assert_false(panel.footer_label.visible, "no paragraph at the foot")
	assert_true(panel.help_button.tooltip_text.replace("\n", " ").contains("Your research target is yours alone"), panel.help_button.tooltip_text)
	assert_eq(panel.status_label.max_lines_visible, 1, "the order line is one line; the whole of it is its hover")
	var asked := []
	panel.codex_requested.connect(func(key): asked.append(key))
	panel.help_button.pressed.emit()
	assert_eq(asked, ["research"])
	panel.free()


# --- an Oath is queued only from its lock-in preview ---------------------------------------------------------

func test_an_oath_goes_into_the_queue_only_from_its_lock_in_preview() -> void:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.start_game({"players": [CROWN, CLANS], "seed": 21, "paths": true})
	var hud := game.research_hud
	hud.open_panel()
	var panel := hud.panel
	panel.buttons["crown_drillyard"].pressed.emit()
	panel.queue_buttons["crown_charters"].pressed.emit()
	var q: Button = panel.queue_buttons["crown_oath_forge"]
	assert_eq(q.text, "Queue… (preview first)")
	q.pressed.emit()
	assert_eq(game.session.research_plan(), ["crown_drillyard", "crown_charters"], "the click queues nothing")
	assert_true(hud.preview != null and hud.preview.visible, "it opens the lock-in preview")
	assert_eq(hud.preview.confirm_button.text, "Queue the Oath")
	assert_false(hud.preview.confirm_button.disabled)
	assert_true(hud.preview.confirm_button.tooltip_text.replace("\n", " ").contains("closed for the rest of the game"), hud.preview.confirm_button.tooltip_text)
	assert_true(hud.preview.title_label.text.contains("closes"), "the preview says what swearing closes: %s" % hud.preview.title_label.text)
	hud.preview.confirm_button.pressed.emit()
	assert_eq(game.session.research_plan(), ["crown_drillyard", "crown_charters", "crown_oath_forge"], "Queue the Oath queues it")
	assert_false(hud.preview.visible)
	# the other Oath can't join behind it, and the preview says why instead of offering the button
	hud.open_preview("crown_oath_dawn", true)
	assert_true(hud.preview.confirm_button.disabled)
	assert_true(hud.preview.reason_label.text.contains("closes it"), hud.preview.reason_label.text)
	# opened the old way, the preview is as it always was
	hud.open_preview("crown_oath_dawn")
	assert_eq(hud.preview.confirm_button.text, "Swear the Oath")
	game.free()


func test_the_oath_and_transformation_panels_show_the_cards_picture() -> void:
	var panel := HeraldPanel.new()
	panel.present([{"id": "a", "title": "T", "lines": ["L"], "image": "oath_sworn", "kind": "realm", "node": "crown_oath_forge", "faction": CROWN}])
	var art: Control = panel.art_slot.get_child(0)
	assert_eq(String(art.name), "Picture")
	assert_true((art.get_node("Art") as TextureRect).texture == PathArt.texture("crown_oath_forge", CROWN), "the same picture as its card on the research screen")
	panel.present([{"id": "b", "title": "T", "lines": ["L"], "image": "research_done", "kind": "realm", "node": "", "faction": CROWN}])
	assert_true(panel.art_slot.get_child(0) is NoticeMedallion, "other news keeps its medallion")
	panel.free()
	var s := _paths()
	s.find_faction(CROWN).research_points = 500
	var session := GameSession.new(s, [CROWN, CLANS], 7)
	session.queue_research_plan(["crown_drillyard", "crown_charters", "crown_oath_forge"])
	for t in 3:
		for seat in 2:
			session.end_turn()
			if session.phase() == GameSession.Phase.HANDOFF:
				session.acknowledge_handoff()
	var items := Herald.build(session.turn_report_for(CROWN), session.state_for(CROWN), CROWN)
	assert_eq(String(items[0].node), "crown_oath_forge", "the Oath's panel names its node")
