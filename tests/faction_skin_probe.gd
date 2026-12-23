extends SceneTree
## The live half of tests/test_faction_skin.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process, because
## the runner's tests run before the scene tree is live (no autoload, no node entering the tree, no layout pass). A real (headless)
## main loop with the project's own `Skin` autoload:
##   * loose panels: one already on screen and one that arrives later are both dressed, a restyled one is dressed again around its new
##     box, a seat-coloured chip and a "skin_off" panel are left alone, the next look replaces the last, and no look gives back the
##     very boxes the screens made and the project theme;
##   * a game for two at one screen: today's interface behind the cover, the Crown's look for seat 1, today's again between the
##     players, the Clans' for seat 2; "Faction looks" off puts every box back at once and on again dresses them; leaving the game
##     leaves the look;
##   * no control of the game screen moves or changes size under any look, at 100% and at 125% (the large-text setting) in the
##     smallest supported window, with a province card, the Chronicle, the turn report and the menu open.
## It prints one PASS or FAIL line a check and a last line, "SKIN_PROBE OK" or "SKIN_PROBE FAILED n". Never touches the player's settings
## or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/faction_skin_probe.gd

const SCRATCH := "user://faction_skin_probe"
var results := []
var skin: FactionSkin


class Fixed extends Node:
	var fid := ""
	func skin_faction() -> String:
		return fid


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	GameSettings.default_path = SCRATCH.path_join("settings.cfg")
	SaveStore.default_root = SCRATCH.path_join("saves")
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	ChronicleSettings.default_auto_open = "never"
	ChronicleSettings.default_review = "never"
	_run()


func _check(ok: bool, what: String) -> void:
	results.append(("PASS " if ok else "FAIL ") + what)
	print(results.back())


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## The 3D board builds its land on worker threads: a game is only driven, and only freed, once they are done.
func _land() -> void:
	for i in 3000:
		await process_frame
		if BattleStage3D.land_ready():
			break
	await _frames(3)


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiPalette.panel_style(12))
	return p


## The look `fid` gets: its own, or today's interface ("") when that faction has none (its look's commit was reverted).
func _look(fid: String) -> String:
	return fid if SkinData.has_look(fid) else ""


func _worn(node: Node, fid: String) -> bool:
	return _skinned(node) >= 10 if SkinData.has_look(fid) else _skinned(node) == 0


## Whether the project theme (what every plain button, tooltip and divider falls back to) wears a look now.
func _theme_worn() -> bool:
	return ThemeDB.get_project_theme().get_stylebox("normal", "Button") is SkinBox


func _skinned(node: Node) -> int:
	var n := 0
	for c in node.find_children("*", "Control", true, false):
		for box_name in FactionSkin.BOX_NAMES:
			if (c as Control).has_theme_stylebox_override(box_name) and (c as Control).get_theme_stylebox(box_name) is SkinBox:
				n += 1
	return n


## Every visible control's place and size, by path. The 3D board's plates are left out: they follow the camera, which glides to a
## selected province for a second or two, look or no look.
func _layout(node: Node) -> Dictionary:
	var out := {}
	for c in node.find_children("*", "Control", true, false):
		if (c as Control).is_visible_in_tree() and not String(node.get_path_to(c)).contains("BoardOverlay"):
			out[String(node.get_path_to(c))] = (c as Control).get_global_rect()
	return out


## The controls on screen both times whose place or size differs. A look makes and frees no control, so one that came or went in
## between is the game's own doing (a notice arriving on its timer) and is not counted.
func _moved(a: Dictionary, b: Dictionary) -> Array:
	var out := []
	for k in a:
		if b.has(k) and not (a[k] as Rect2).is_equal_approx(b[k]):
			out.append("%s %s -> %s" % [k, a[k], b[k]])
	return out


func _run() -> void:
	await _frames(2)
	skin = FactionSkin.current
	_check(skin != null and skin.is_inside_tree(), "the Skin autoload runs")
	_check(FactionSkin.enabled, "faction looks are on in a fresh install")
	_check(FactionSkin.shown() == "" and not _theme_worn(), "with no game on screen the interface is today's")
	await _loose_panels()
	await _hotseat()
	await _layout_holds(Vector2i(1600, 900), 100)
	await _layout_holds(Vector2i(1280, 720), 125)
	var failed := results.filter(func(r): return String(r).begins_with("FAIL "))
	print("SKIN_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	quit()


func _loose_panels() -> void:
	var early := _panel()
	var early_flat := early.get_theme_stylebox("panel")
	root.add_child(early)
	var fixed := Fixed.new()  # a screen that says whose look, as the game screen does
	root.add_child(fixed)
	skin.source = fixed
	var looks: Array = SkinData.LOOKS.keys()
	var first: String = looks[0]
	var second: String = looks[looks.size() - 1]
	fixed.fid = first
	await _frames(2)
	_check(FactionSkin.shown() == first and _theme_worn() and (ThemeDB.get_project_theme().get_stylebox("panel", "TooltipPanel") as SkinBox).faction == first, "the project theme wears the look: buttons, tooltips, dividers")
	var worn := early.get_theme_stylebox("panel") as SkinBox
	_check(worn != null and worn.flat == early_flat and worn.faction == first, "a panel already on screen is dressed, around its own box")
	var late := _panel()
	root.add_child(late)
	_check(late.get_theme_stylebox("panel") is SkinBox, "a panel that arrives later is dressed as it enters")
	var restyled := UiPalette.panel_style(4)
	late.add_theme_stylebox_override("panel", restyled)
	_check(late.get_theme_stylebox("panel") is SkinBox and SkinBox.flat_of(late.get_theme_stylebox("panel")) == restyled, "a panel its screen restyles is dressed again, around the new box")
	var chip := _panel()
	var seat := StyleBoxFlat.new()
	seat.bg_color = UiPalette.seat_color(1)
	chip.add_theme_stylebox_override("panel", seat)
	root.add_child(chip)
	_check(chip.get_theme_stylebox("panel") == seat, "a seat-coloured chip is left as it is")
	var tag := Label.new()
	tag.text = "Computer (Normal)"
	var tag_box := UiPalette.panel_style(4)
	tag_box.bg_color = UiPalette.PANEL_RAISED
	tag.add_theme_stylebox_override("normal", tag_box)
	root.add_child(tag)
	var tag_worn := tag.get_theme_stylebox("normal") as SkinBox
	_check(tag_worn != null and not tag_worn.edged and worn.edged, "a text tag takes the face but no edge ornament")
	var plain := _panel()
	plain.set_meta(FactionSkin.OFF_META, true)
	var inner := _panel()
	plain.add_child(inner)
	root.add_child(plain)
	_check(plain.get_theme_stylebox("panel") is StyleBoxFlat and inner.get_theme_stylebox("panel") is StyleBoxFlat, "skin_off keeps a panel and everything in it plain")
	var button := Button.new()
	button.text = "Plain"
	root.add_child(button)
	await _frames(1)
	_check(button.get_theme_stylebox("normal") is SkinBox and not button.has_theme_stylebox_override("normal"), "a button with no box of its own wears the theme's")
	_check(button.get_theme_color("font_color") == ThemeDB.get_project_theme().get_color("font_color", "Button"), "its text colour is today's")
	fixed.fid = second
	await _frames(2)
	worn = early.get_theme_stylebox("panel") as SkinBox
	_check(worn != null and worn.faction == second and worn.flat == early_flat, "the next look replaces the last, around the same box")
	fixed.fid = ""
	await _frames(2)
	_check(early.get_theme_stylebox("panel") == early_flat and late.get_theme_stylebox("panel") == restyled, "no look: the very boxes the screens made are back")
	_check(not _theme_worn() and FactionSkin.shown() == "" and ThemeDB.get_project_theme().get_stylebox("separator", "HSeparator") is StyleBoxLine, "and the project theme is as it shipped")
	_check(button.get_theme_stylebox("normal") is StyleBoxFlat, "the plain button is flat again")
	fixed.fid = "somebody_new"
	await _frames(2)
	_check(FactionSkin.shown() == "", "a faction without a look gets today's interface")
	skin.source = null
	for n in [early, late, chip, plain, button, fixed, tag]:
		n.queue_free()
	await _frames(2)


func _hotseat() -> void:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	root.add_child(game)
	game.start_game({"players": ["kingdom", "beasts"], "seed": 4242})
	await _land()
	_check(skin.source == game, "the game screen says whose look, once it is in the tree")
	if game.handoff.visible:  # a game started on a live screen may open straight on seat 1's turn
		_check(FactionSkin.shown() == "" and _skinned(game) == 0, "behind the opening cover the interface is nobody's")
		game.handoff.ready_button.pressed.emit()
		await _frames(3)
	_check(FactionSkin.shown() == _look("kingdom"), "seat 1 plays in the Crown's look")
	_check(_worn(game, "kingdom"), "the game's own panels wear it (%d boxes)" % _skinned(game))
	game.open_menu()
	await _frames(2)
	var plain_buttons := game.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.has_theme_stylebox_override("normal") and b.get_class() == "Button")
	_check(not plain_buttons.is_empty() and plain_buttons.all(func(b): return b.get_theme_stylebox("normal") is SkinBox or not SkinData.has_look("kingdom")),
		"every plain button wears it too, on whatever layer (the menu's: %d)" % plain_buttons.size())
	game.close_menu()
	game.end_turn()
	await _frames(3)
	_check(game.handoff.visible and FactionSkin.shown() == "" and _skinned(game) == 0, "the cover between two players is today's interface again")
	game.handoff.ready_button.pressed.emit()
	await _frames(3)
	_check(FactionSkin.shown() == _look("beasts") and _worn(game, "beasts"), "seat 2 plays in the Clans'")
	var panel := SettingsPanel.new()
	root.add_child(panel)
	panel.open()
	panel.looks_toggle.button_pressed = false
	await _frames(2)
	_check(not FactionSkin.enabled and FactionSkin.shown() == "" and _skinned(game) == 0 and not _theme_worn(), "Faction looks off: today's interface at once, box for box")
	_check(not GameSettings.load_from().faction_looks, "and the choice is saved")
	panel.looks_toggle.button_pressed = true
	await _frames(2)
	_check(FactionSkin.shown() == _look("beasts") and _worn(game, "beasts"), "on again: the look is back")
	panel.queue_free()
	game.queue_free()
	await _frames(2)
	_check(FactionSkin.shown() == "" and skin.source == null and not _theme_worn(), "leaving the game leaves the look (the title and setup screens are today's)")


func _layout_holds(size: Vector2i, scale: int) -> void:
	root.size = size
	var s := GameSettings.load_from()
	s.ui_scale = scale
	s.save()
	s.apply(self)
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	root.add_child(game)
	game.start_game({"players": ["candlewake", "kingdom"], "seed": 7, "ai": {"kingdom": "normal"}, "rulers": true, "sieges": true})
	await _land()
	game.end_turn()
	await _frames(30)
	game.close_report()
	var fixed := Fixed.new()
	root.add_child(fixed)
	skin.source = fixed  # the look is set by hand here: the same screens under each faction's
	var tag := "%dx%d at %d%%" % [size.x, size.y, scale]
	for screen in ["card", "chronicle", "report", "menu"]:
		match screen:
			"card": game.map.select_province(game.session.state_for("candlewake").find_faction("candlewake").capital)
			"chronicle": game.chronicle_hud.open()
			"report": game.open_turn_report()
			"menu": game.open_menu()
		await _frames(40)  # the screen settles: cards slide, the Chronicle takes its room, a hint may arrive
		for fid in SkinData.LOOKS:
			# Today's interface is measured again right before each look, so only the look can have moved anything; and once more if
			# something did move, since the game's own timed notices can land between the two measurements.
			var plain := {}
			var moved := []
			for attempt in 2:
				FactionSkin.set_enabled(false)
				await _frames(6)
				plain = _layout(game)
				FactionSkin.set_enabled(true)
				fixed.fid = fid
				await _frames(6)
				moved = _moved(plain, _layout(game))
				if moved.is_empty():
					break
				await _frames(30)
			_check(moved.is_empty() and _skinned(game) >= 10, "%s, %s under %s: nothing moves (%d controls)%s" % [tag, screen, fid, plain.size(),
				"" if moved.is_empty() else ": " + "; ".join(moved.slice(0, 4))])
		match screen:
			"chronicle": game.chronicle_hud.close()
			"report": game.close_report()
			"menu": game.close_menu()
	skin.source = null
	fixed.queue_free()
	game.queue_free()
	await _frames(2)
