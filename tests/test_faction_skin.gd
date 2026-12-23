extends "res://tests/test_case.gd"
## 12-22 faction looks (FactionSkin, SkinData, SkinBox; docs/cloud-run-1222-factionui.md): every faction has a look and every file a look
## names is there; a look never makes a face lighter than today's (the colours by rule, the textures pixel by pixel), so text contrast
## can only rise; a look changes no size and no margin; the right look goes to the right seat, the cover between two players is today's
## interface, and the switch (GameSettings.faction_looks, Settings' "Faction looks") puts today's interface back box for box.

const GAME_SCENE := "res://ui/game_screen.tscn"
const PROBE := "res://tests/faction_skin_probe.gd"
const HOTSEAT := {"players": ["kingdom", "beasts"], "seed": 4242}
const VS_COMPUTER := {"players": ["beasts", "kingdom"], "seed": 4242, "ai": {"kingdom": "normal"}}
const TEXTS := {"primary": UiPalette.TEXT_PRIMARY, "secondary": UiPalette.TEXT_SECONDARY, "gilt": UiPalette.GILT, "negative": UiPalette.NEGATIVE,
	"positive": UiPalette.POSITIVE, "link": UiPalette.LINK}


# --- the looks and their files --------------------------------------------------------------------

func test_every_look_is_a_factions_and_every_file_it_names_is_there() -> void:
	assert_false(SkinData.LOOKS.is_empty(), "there are looks")
	for fid in SkinData.LOOKS:
		assert_true(FactionData.playable(true).has(fid), "the look %s is a faction's" % fid)
		for key in SkinData.TEXTURE_KEYS:
			var rel := String(SkinData.LOOKS[fid].get(key, ""))
			assert_false(rel.is_empty(), "%s names its %s" % [fid, key])
			assert_true(ResourceLoader.exists(SkinData.DIR + rel), "%s: %s exists" % [fid, rel])
			assert_true(SkinData.texture(fid, key) != null, "%s: %s loads as a texture" % [fid, rel])
		if SkinData.LOOKS[fid].has("veil"):  # optional, and it may only darken: every pixel black
			var veil := SkinData.texture(fid, "veil").get_image()
			if veil.is_compressed():
				veil.decompress()
			var black := true
			for y in range(0, veil.get_height(), 5):
				for x in range(0, veil.get_width(), 5):
					var px := veil.get_pixel(x, y)
					black = black and px.r + px.g + px.b < 0.01
			assert_true(black, "%s: its veil is black and clear, so it can only darken a face" % fid)
	assert_true(SkinData.texture("nobody", "tile") == null, "no look, no texture")
	assert_true(SkinData.look("").is_empty())


# --- readability: a face is never lighter than today's --------------------------------------------

func test_a_look_repaints_only_the_neutrals_and_never_lighter() -> void:
	var neutrals := [UiPalette.PANEL_BG, UiPalette.PANEL_RAISED, UiPalette.PANEL_BORDER, Color("#33314F"), Color("#212031"), Color("#34324C")]
	var kept := [UiPalette.GILT, UiPalette.NEGATIVE, UiPalette.POSITIVE, UiPalette.NEUTRAL, UiPalette.SELECTION, Color.BLACK, UiPalette.TEXT_SECONDARY]
	for c in UiPalette.PLAYER_COLORS:
		kept.append(c)
	for c in neutrals:
		assert_true(SkinData.is_neutral(c), "%s is one of the interface's neutrals" % c.to_html(false))
	for c in kept:
		assert_false(SkinData.is_neutral(c), "%s is not a neutral" % c.to_html(false))
	for fid in SkinData.LOOKS:
		for c in neutrals:
			var face := SkinData.paint(fid, c)
			assert_ne(face, c, "%s repaints %s" % [fid, c.to_html(false)])
			assert_true(SkinData.luminance(face) <= SkinData.luminance(c) + 0.00001, "%s: the face %s is no lighter than %s" % [fid, face.to_html(false), c.to_html(false)])
			assert_true(is_equal_approx(SkinData.paint(fid, Color(c.r, c.g, c.b, 0.6)).a, 0.6), "alpha is kept")
		for c in kept:
			assert_eq(SkinData.paint(fid, c), c, "%s leaves the face %s alone" % [fid, c.to_html(false)])
			if not SkinData.is_gilt(c):
				assert_eq(SkinData.paint(fid, c, true), c, "%s leaves the border %s alone" % [fid, c.to_html(false)])
		assert_eq(SkinData.paint(fid, UiPalette.GILT, true), SkinData.LOOKS[fid].accent, "%s: a gilt border takes the accent" % fid)
		assert_true(SkinData.contrast(SkinData.LOOKS[fid].accent, UiPalette.PANEL_BG) >= 3.0, "%s: the accent reads as an edge" % fid)
	assert_eq(SkinData.paint("", UiPalette.PANEL_BG), UiPalette.PANEL_BG, "no look, no paint")


## The worst pixel of each face texture against today's flat face, and the contrast every text colour keeps on it.
func test_no_texture_pixel_is_lighter_than_todays_face() -> void:
	var caps := {"tile": UiPalette.PANEL_BG, "raised": UiPalette.PANEL_RAISED}
	for fid in SkinData.LOOKS:
		for key in caps:
			var img := SkinData.texture(fid, key).get_image()
			if img.is_compressed():
				img.decompress()
			var worst := Color.BLACK
			var worst_l := 0.0
			for y in range(0, img.get_height(), 3):
				for x in range(0, img.get_width(), 3):
					var l := SkinData.luminance(img.get_pixel(x, y))
					if l > worst_l:
						worst_l = l
						worst = img.get_pixel(x, y)
			var cap: Color = caps[key]
			assert_true(worst_l <= SkinData.luminance(cap) + 0.0002, "%s %s: its lightest pixel %s is no lighter than today's %s" % [fid, key, worst.to_html(false), cap.to_html(false)])
			for t in TEXTS:
				var now := SkinData.contrast(TEXTS[t], worst)
				var today := SkinData.contrast(TEXTS[t], cap)
				assert_true(now >= today - 0.02, "%s %s: %s text keeps %.2f:1 at worst (today %.2f:1)" % [fid, key, t, now, today])


# --- a look moves nothing ---------------------------------------------------------------------------

func test_a_skinned_box_has_the_flats_margins_and_size() -> void:
	var flat := UiPalette.panel_style(14)
	flat.content_margin_top = 3
	flat.border_width_left = 5
	var box := SkinBox.wrap(flat, "candlewake")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_eq(box.get_margin(side), flat.get_margin(side), "side %d" % side)
	assert_eq(box.get_minimum_size(), flat.get_minimum_size())
	flat.content_margin_left = 30
	assert_eq(box.get_margin(SIDE_LEFT), 30.0, "a screen that restyles its flat restyles the box")
	assert_eq(SkinBox.flat_of(box), flat)
	assert_eq(SkinBox.flat_of(flat), flat)
	assert_true(SkinBox.flat_of(StyleBoxEmpty.new()) == null)
	var seat := StyleBoxFlat.new()
	seat.bg_color = UiPalette.seat_color(0)
	seat.border_color = UiPalette.seat_color(1)
	seat.set_border_width_all(2)
	assert_false(SkinBox.wants(seat), "a seat-coloured box is not a look's business")
	seat.border_color = UiPalette.GILT
	assert_true(SkinBox.wants(seat), "a gilt edge is")
	assert_true(SkinBox.wrap(flat, "beasts").edged, "a button or a card is edged")
	assert_false(SkinBox.wrap(flat, "beasts", false).edged, "a text tag is not: nothing runs into its letters")


func test_the_looks_theme_keeps_every_size_and_colour_of_the_projects() -> void:
	var base := ThemeDB.get_project_theme()
	assert_true(base != null, "the project has its theme")
	for fid in SkinData.LOOKS:
		var theme := FactionSkin.build_theme(base, fid)
		var wrapped := 0
		for type in base.get_stylebox_type_list():
			for box_name in base.get_stylebox_list(type):
				var was := base.get_stylebox(box_name, type)
				var now := theme.get_stylebox(box_name, type)
				assert_eq(now.get_minimum_size(), was.get_minimum_size(), "%s %s/%s: the same smallest size" % [fid, type, box_name])
				wrapped += 1 if now != was else 0
		assert_true(wrapped >= 8, "%s: the theme's boxes are the look's (%d)" % [fid, wrapped])
		assert_true(theme.get_stylebox("normal", "Button") is SkinBox)
		assert_true(theme.get_stylebox("panel", "TooltipPanel") is SkinBox)
		assert_true(theme.get_stylebox("separator", "HSeparator") is SkinLine)
		for type in base.get_color_type_list():
			for colour in base.get_color_list(type):
				assert_eq(theme.get_color(colour, type), base.get_color(colour, type), "%s %s/%s: text colours are today's" % [fid, type, colour])
		assert_eq(theme.get_icon("checked", "CheckBox"), base.get_icon("checked", "CheckBox"))


# --- the layer, live ---------------------------------------------------------------------------------

func test_the_look_is_the_viewers_and_the_cover_is_nobodys() -> void:
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.start_game(HOTSEAT)
	assert_eq(game.skin_faction(), "kingdom", "seat 1 plays in the Crown's look (a faction with no look gets today's interface: FactionSkin.apply)")
	game.end_turn()
	assert_true(game.handoff.visible, "the cover comes up between the two players")
	assert_eq(game.skin_faction(), "", "the cover between two players is today's interface")
	game.handoff.ready_button.pressed.emit()
	assert_eq(game.skin_faction(), "beasts", "seat 2 plays in the Clans'")
	assert_eq(game.skin_faction(), game.viewer(), "the look is the viewer's and says nothing more")
	game.free()
	var solo := load(GAME_SCENE).instantiate() as GameScreen
	solo.start_game(VS_COMPUTER)
	assert_eq(solo.skin_faction(), "beasts", "against the computer the look is the person's, whichever seat")
	solo.free()
	assert_eq(FactionSkin.shown(), "", "no Skin node runs under the test runner: every other test sees today's interface")


## The runner's tests run before the scene tree is live, so the layer itself (the autoload, panels dressed as they enter the tree, the
## game screen driving it, the switch, and that no control moves or changes size under any look) is checked by
## tests/faction_skin_probe.gd, a real headless main loop in a child process that prints a PASS or FAIL line a check.
func test_the_layer_dresses_and_undresses_a_live_game() -> void:
	var cmd := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", PROBE]
	var output := []
	var code := OS.execute(OS.get_executable_path(), cmd, output, true)
	var text := "\n".join(output)
	var passed := 0
	var failed := []
	for line in text.split("\n"):
		if line.begins_with("PASS "):
			passed += 1
		elif line.begins_with("FAIL "):
			failed.append(line)
	assert_true(passed >= 20, "the probe ran its checks (exit code %d, %d passed): %s" % [code, passed, text.right(600)])
	assert_eq(failed, [], "every panel follows the seat and comes back")
	assert_true(text.contains("SKIN_PROBE OK"), "and it said so")
	var scratch := "user://faction_skin_probe"
	if DirAccess.dir_exists_absolute(scratch):
		for file in DirAccess.get_files_at(scratch):
			DirAccess.remove_absolute(scratch.path_join(file))
		DirAccess.remove_absolute(scratch)


# --- the switch ------------------------------------------------------------------------------------

func test_the_setting_is_on_by_default_and_survives_a_save() -> void:
	var path := "user://test_skin_%d_%d.cfg" % [Time.get_ticks_usec(), randi()]
	var fresh := GameSettings.load_from(path)
	assert_true(fresh.faction_looks, "on by default")
	fresh.faction_looks = false
	assert_eq(fresh.save(), "")
	assert_false(GameSettings.load_from(path).faction_looks, "off survives a save")
	var was := FactionSkin.enabled
	var panel := SettingsPanel.new()
	panel.open(GameSettings.load_from(path))
	assert_false(panel.looks_toggle.button_pressed, "the Settings box shows it")
	assert_true(panel.looks_toggle.tooltip_text.contains("Faction looks"), "and explains it")
	panel.set_faction_looks(true)
	assert_true(FactionSkin.enabled, "ticking it takes effect at once")
	assert_true(GameSettings.load_from(path).faction_looks, "and is saved")
	panel.looks_toggle.toggled.emit(false)
	assert_false(FactionSkin.enabled)
	panel.free()
	FactionSkin.enabled = was
	DirAccess.remove_absolute(path)


func test_a_look_may_bring_its_own_press_only_if_the_sound_exists() -> void:
	var a := GameAudio.new()
	a.quiet = true
	for fid in SkinData.LOOKS:
		var event := String(SkinData.LOOKS[fid].get("click", ""))
		if not event.is_empty() and a.has_event(event):
			assert_true(ResourceLoader.exists(String(a.events[event].path)), "%s: its press %s has a file" % [fid, event])
	assert_eq(FactionSkin.click_event() if FactionSkin.current == null else "", "", "no skin running, the game's own click")
	a.free()
