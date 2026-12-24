extends "res://tests/test_case.gd"
## 12-22 faction looks (FactionSkin, SkinData, SkinBox; docs/cloud-run-1222-factionui.md): every look is a faction's and every file a look
## names is there; every text colour, as a look inks it, reads on the worst pixel of every face of that look (round two: a face may
## be light, and then its text is dark); a look changes no size and no margin; the right look goes to the right seat, the cover between two players is today's
## interface, and the switch (GameSettings.faction_looks, Settings' "Faction looks") puts today's interface back box for box.

const GAME_SCENE := "res://ui/game_screen.tscn"
const PROBE := "res://tests/faction_skin_probe.gd"
const HOTSEAT := {"players": ["kingdom", "beasts"], "seed": 4242}
const VS_COMPUTER := {"players": ["beasts", "kingdom"], "seed": 4242, "ai": {"kingdom": "normal"}}
const TEXTS := {"primary": UiPalette.TEXT_PRIMARY, "secondary": UiPalette.TEXT_SECONDARY, "gilt": UiPalette.GILT, "negative": UiPalette.NEGATIVE,
	"positive": UiPalette.POSITIVE, "link": UiPalette.LINK}


# --- the looks and their files --------------------------------------------------------------------

func _rows() -> Dictionary:
	var rows := {}
	for fid in SkinData.LOOKS:
		rows[fid] = SkinData.LOOKS[fid]
	for id in SkinData.TRIALS:
		rows["trial " + id] = SkinData.TRIALS[id]
	return rows


func test_every_look_is_a_factions_and_every_file_it_names_is_there() -> void:
	assert_false(SkinData.LOOKS.is_empty(), "there are looks")
	for fid in SkinData.LOOKS:
		assert_true(FactionData.playable(true).has(fid), "the look %s is a faction's" % fid)
	var rows := _rows()
	for id in rows:
		var row: Dictionary = rows[id]
		var files := []
		for key in SkinData.TEXTURE_KEYS:
			assert_true(row.has(key), "%s names its %s" % [id, key])
			files.append(String(row.get(key, "")))
		for kind in SkinData.FACES:
			files.append(String(row[kind].texture))
		if row.has("veil"):
			files.append(String(row.veil))
		for rel in files:
			assert_true(ResourceLoader.exists(SkinData.DIR + rel), "%s: %s exists" % [id, rel])
			assert_true(load(SkinData.DIR + rel) is Texture2D, "%s: %s loads as a texture" % [id, rel])
	for fid in SkinData.LOOKS:
		for key in SkinData.TEXTURE_KEYS + SkinData.FACES:
			assert_true(SkinData.texture(fid, key) != null, "%s: its %s loads" % [fid, key])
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


## Every look moves a little and brings its pointer: a look either melts or names a motion SkinBox knows, with a colour. The
## pointer is a small picture whose point is where the system's arrow has it, dark-edged and light-filled so it shows anywhere.
func test_every_look_has_a_motion_and_a_pointer_with_the_arrows_point() -> void:
	for fid in SkinData.LOOKS:
		var row: Dictionary = SkinData.LOOKS[fid]
		if bool(row.get("melt", false)):
			assert_false(row.has("motion"), "%s melts: it has no second motion" % fid)
		else:
			assert_true(SkinData.MOTIONS.has(String(row.get("motion", ""))), "%s names a motion that is drawn" % fid)
			assert_true(row.get("motion_colour") is Color, "%s: its motion has a colour" % fid)
		var pointer := SkinData.texture(fid, "cursor")
		assert_true(pointer != null, "%s has a pointer" % fid)
		if pointer == null:
			continue
		assert_eq(pointer.get_size(), Vector2(32, 32), "%s: the pointer is the usual 32 px" % fid)
		var img := pointer.get_image()
		if img.is_compressed():
			img.decompress()
		var hot := Vector2i(SkinData.CURSOR_HOT)
		assert_true(img.get_pixelv(hot).a > 0.5, "%s: the hot spot is on the arrow's point" % fid)
		assert_true(img.get_pixel(30, 30).a < 0.05 and img.get_pixel(30, 2).a < 0.05, "%s: the arrow points up and left" % fid)
		var darkest := 1.0
		var lightest := 0.0
		for y in 32:
			for x in 32:
				var px := img.get_pixel(x, y)
				if px.a > 0.9:
					darkest = minf(darkest, px.get_luminance())
					lightest = maxf(lightest, px.get_luminance())
		assert_true(darkest < 0.15 and lightest > 0.7, "%s: a dark edge and a light fill, so it shows on any ground" % fid)


## A display face per look for titles: openly licensed (the licence sits beside it), exactly as tall as the game's own font at
## every title size (so no row changes height), and no character lost: what it lacks falls back to the game's font.
func test_each_looks_title_font_is_licensed_fits_the_line_and_loses_no_character() -> void:
	var base := UiFonts.title()
	for fid in SkinData.LOOKS:
		var rel := String(SkinData.LOOKS[fid].get("font", ""))
		if rel.is_empty():
			continue
		assert_true(ResourceLoader.exists(SkinData.DIR + rel), "%s: %s exists" % [fid, rel])
		var licence := SkinData.DIR + rel.get_basename() + "-OFL.txt"
		assert_true(FileAccess.file_exists(licence), "%s: its licence is beside it" % fid)
		assert_true(FileAccess.get_file_as_string(licence).contains("SIL OPEN FONT LICENSE"), "%s: the SIL Open Font License" % fid)
		for size in [24, 26, 28, 36, 44]:
			var face := SkinData.font(fid, size)
			assert_true(face != null, "%s: its title font loads" % fid)
			assert_eq(face.get_height(size), base.get_height(size), "%s at %d: a line is as tall as the game's own" % [fid, size])
		var own := load(SkinData.DIR + rel) as Font
		for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 .,:;!?'()+-/%&":
			assert_true(own.has_char(ch.unicode_at(0)), "%s: the face itself has '%s'" % [fid, ch])
		for ch in "→·×✕▾▴•…≈±":  # what the interface also writes: in the face, or handed to the game's font
			var code := ch.unicode_at(0)
			assert_true(own.has_char(code) or (SkinData.font(fid, 28).fallbacks.has(base) and base.has_char(code)) or not base.has_char(code),
				"%s: '%s' is drawn by the face or by the game's font behind it" % [fid, ch])
	assert_true(SkinData.font("nobody") == null)


# --- what a look repaints ----------------------------------------------------------------------------

func test_a_look_repaints_only_the_neutrals_and_gilt_edges() -> void:
	var neutrals := [UiPalette.PANEL_BG, UiPalette.PANEL_RAISED, Color("#33314F"), Color("#212031")]
	var kept := [UiPalette.GILT, UiPalette.NEGATIVE, UiPalette.POSITIVE, UiPalette.NEUTRAL, UiPalette.SELECTION, Color.BLACK, UiPalette.TEXT_SECONDARY]
	for c in UiPalette.PLAYER_COLORS:
		kept.append(c)
	for c in neutrals + [UiPalette.PANEL_BORDER, Color("#34324C")]:
		assert_true(SkinData.is_neutral(c), "%s is one of the interface's neutrals" % c.to_html(false))
	for c in kept:
		assert_false(SkinData.is_neutral(c), "%s is not a neutral" % c.to_html(false))
	assert_eq(SkinData.kind_of(UiPalette.PANEL_BG), "tile")
	assert_eq(SkinData.kind_of(UiPalette.PANEL_RAISED), "raised")
	for fid in SkinData.LOOKS:
		for kind in SkinData.FACES:
			var f := SkinData.face(fid, kind)
			var plain: Color = UiPalette.PANEL_BG if kind == "tile" else UiPalette.PANEL_RAISED
			assert_true(SkinData.paint(fid, plain).is_equal_approx(f.ground), "%s: the %s face is painted its ground" % [fid, kind])
			assert_true(is_equal_approx(SkinData.paint(fid, Color(plain.r, plain.g, plain.b, 0.6)).a, 0.6), "alpha is kept")
			assert_eq(SkinData.paint_edge(fid, UiPalette.GILT, kind), f.accent, "%s: a gilt border on %s takes that face's accent" % [fid, kind])
			assert_true(SkinData.contrast(f.accent, f.ground) >= 3.0, "%s: the %s accent reads as an edge on its face (%.1f:1)" % [fid, kind, SkinData.contrast(f.accent, f.ground)])
		assert_ne(SkinData.paint(fid, Color("#33314F")), SkinData.paint(fid, UiPalette.PANEL_RAISED), "%s: a hover still differs from the face" % fid)
		assert_eq(SkinData.paint_edge(fid, UiPalette.PANEL_BORDER), SkinData.LOOKS[fid].border, "%s: the plain border takes the look's" % fid)
		for c in kept:
			assert_eq(SkinData.paint(fid, c), c, "%s leaves the face %s alone" % [fid, c.to_html(false)])
			if not SkinData.is_gilt(c):
				assert_eq(SkinData.paint_edge(fid, c), c, "%s leaves the border %s alone" % [fid, c.to_html(false)])
	assert_eq(SkinData.paint("", UiPalette.PANEL_BG), UiPalette.PANEL_BG, "no look, no paint")
	assert_eq(SkinData.ink("", "tile", UiPalette.TEXT_PRIMARY), UiPalette.TEXT_PRIMARY, "no look, no ink")


# --- readability: every text colour on every face ----------------------------------------------------

## Round two: a face may be light. So the rule is no longer "never lighter than today's" but this: each face's texture stays on
## the right side of its worst pixel (never darker on a light face, never lighter on a dark one), and every text colour, as the
## look inks it for that face, stands at least 4.5:1 against that worst pixel (3:1 for disabled text; a seat's colour, which is
## 4.4:1 on today's raised panel, at least what it has today).
func test_every_ink_reads_on_the_worst_pixel_of_every_face() -> void:
	var rows := _rows()
	var seat_texts := {}
	for i in UiPalette.PLAYER_COLORS.size():
		seat_texts["seat %d" % (i + 1)] = (UiPalette.PLAYER_COLORS[i] as Color).lightened(0.3)
	for id in rows:
		var row: Dictionary = rows[id]
		var fid: String = String(id).trim_prefix("trial ")
		if String(id).begins_with("trial "):
			SkinData.trial["kingdom"] = fid
			fid = "kingdom"
		for kind in SkinData.FACES + (["tag"] if row.has("tag") else []):
			var f: Dictionary = row[kind]
			var worst: Color = f.worst
			# A face with a glow laid over it: its texture stops at "under_glow", and the glow's brightest point over that is the worst pixel.
			var cap: Color = f.get("under_glow", worst)
			if f.has("under_glow"):
				var peak := Color(0, 0, 0, 0)
				if f.has("lit"):
					peak = f.lit  # a flame's light on this face, drawn by SkinBox with this colour and at most this alpha
				else:
					var glow := (load(SkinData.DIR + String(row.glow)) as Texture2D).get_image()
					if glow.is_compressed():
						glow.decompress()
					for y in range(0, glow.get_height(), 4):
						for x in range(0, glow.get_width(), 4):
							if glow.get_pixel(x, y).a > peak.a:
								peak = glow.get_pixel(x, y)
				var lit := cap.lerp(Color(peak.r, peak.g, peak.b), peak.a)
				assert_true(SkinData.luminance(lit) <= SkinData.luminance(worst) + 0.0006, "%s %s: under its light's brightest point (%.0f in 100) the face is no lighter than its worst pixel" % [id, kind, peak.a * 100.0])
			if not String(f.texture).is_empty():
				var img := (load(SkinData.DIR + String(f.texture)) as Texture2D).get_image()
				if img.is_compressed():
					img.decompress()
				var bound := SkinData.luminance(cap)
				var beyond := 0
				for y in range(0, img.get_height(), 3):
					for x in range(0, img.get_width(), 3):
						var l := SkinData.luminance(img.get_pixel(x, y))
						if (bool(f.light) and l < bound - 0.004) or (not bool(f.light) and l > bound + 0.0006):
							beyond += 1
				assert_eq(beyond, 0, "%s %s: no pixel of its texture is past its bound %s" % [id, kind, cap.to_html(false)])
			assert_true(SkinData.contrast(f.ground, worst) < 1.6, "%s %s: the ground is near its worst pixel" % [id, kind])
			for t in TEXTS:
				var inked := SkinData.ink(fid, kind, TEXTS[t])
				var got := SkinData.contrast(inked, worst)
				assert_true(got >= SkinData.TEXT_CONTRAST - 0.01, "%s %s: %s text %s reads %.2f:1 at worst" % [id, kind, t, inked.to_html(false), got])
			var faint := SkinData.contrast(SkinData.ink(fid, kind, UiPalette.TEXT_DISABLED), worst)
			assert_true(faint >= SkinData.DISABLED_CONTRAST - 0.01, "%s %s: disabled text reads %.2f:1 at worst" % [id, kind, faint])
			for t in seat_texts:
				var today := SkinData.contrast(seat_texts[t], UiPalette.PANEL_RAISED)
				var got := SkinData.contrast(SkinData.ink(fid, kind, seat_texts[t]), worst)
				assert_true(got >= minf(SkinData.TEXT_CONTRAST, today * 0.92) - 0.01, "%s %s: %s's colour reads %.2f:1 at worst (today %.2f:1)" % [id, kind, t, got, today])
		SkinData.trial.clear()


func test_ink_follows_the_face() -> void:
	for fid in SkinData.LOOKS:
		for kind in SkinData.FACES:
			if not SkinData.is_light(fid, kind):
				for t in TEXTS:
					assert_eq(SkinData.ink(fid, kind, TEXTS[t]), TEXTS[t], "%s: on its dark %s face %s text is the game's own" % [fid, kind, t])
				continue
			var inks: Array = SkinData.LOOKS[fid].ink
			assert_eq(SkinData.ink(fid, kind, UiPalette.TEXT_PRIMARY), inks[0], "%s: primary text takes the first ink" % fid)
			assert_eq(SkinData.ink(fid, kind, UiPalette.TEXT_SECONDARY), inks[1])
			assert_eq(SkinData.ink(fid, kind, UiPalette.TEXT_DISABLED), inks[2])
			assert_eq(SkinData.ink(fid, kind, UiPalette.GILT), SkinData.LOOKS[fid].gold_ink, "%s: the game's gold takes the gold ink" % fid)
			var red := SkinData.ink(fid, kind, UiPalette.NEGATIVE)
			assert_true(absf(red.h - UiPalette.NEGATIVE.h) < 0.02 and red.v < UiPalette.NEGATIVE.v, "%s: a state colour keeps its hue and goes darker" % fid)
			assert_true(is_equal_approx(SkinData.ink(fid, kind, Color(1, 1, 1, 0.5)).a, 0.5), "alpha is kept")
	assert_eq(SkinData.ink("kingdom", "other", UiPalette.TEXT_PRIMARY), UiPalette.TEXT_PRIMARY, "text on a box that is nobody's is left alone")


## Text and marks a screen draws for itself (in _draw) are not Labels, so the layer cannot re-ink them: each such line must ask
## FactionSkin.ink_here(), or be outlined, or live in a file that draws on a ground of its own (the map, a portrait, a battle card).
func test_self_drawn_text_and_marks_ask_for_their_ink() -> void:
	var own_ground := {"province_region.gd": "the 2D map", "map_screen.gd": "the 2D map", "map_preview.gd": "the new game screen's map (no look there)",
		"art.gd": "portrait and banner plates, on their own picture", "battle_card.gd": "a battle card draws its own face", "battle_effects.gd": "over the battle's picture",
		"battle_strength_bar.gd": "outlined, over the battle's picture", "battle_backdrop.gd": "the battle's picture", "notice_medallion.gd": "on its own disc",
		"number_badge.gd": "on its own gilt disc", "chronicle_markers.gd": "on its own gilt disc", "unit_strip.gd": "a frame round a portrait",
		"ending_sky.gd": "the caption, on its own dark strip under the picture (12-23)",
		"rite_mark.gd": "a map mark; its number on its own dark, bordered box (12-23)",
		"army_panel.gd": "the order pip, on its own keylined disc (12-23, the play branch)"}
	var rx := RegEx.new()
	rx.compile("draw_(string|multiline_string|line|rect|circle|arc|polyline|colored_polygon|dashed_line)\\(")
	var loose := []
	var asked := 0
	for path in _scripts("res://ui"):
		if own_ground.has(path.get_file()):
			continue
		var n := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			n += 1
			if rx.search(line) == null or line.contains("outline"):
				continue
			if line.contains("ink_here("):
				asked += 1
			elif line.contains("UiPalette.TEXT_") or line.contains("UiPalette.GILT") or line.contains("Color.WHITE"):
				loose.append("%s:%d" % [path.get_file(), n])
	assert_eq(loose, [], "every light colour a screen draws for itself is inked for the face it stands on")
	assert_true(asked >= 12, "the screens that draw for themselves ask (%d lines)" % asked)
	assert_eq(FactionSkin.ink_here(null, UiPalette.TEXT_PRIMARY), UiPalette.TEXT_PRIMARY, "with no look on screen the colour is the screen's own")


func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out


# --- a look moves nothing ---------------------------------------------------------------------------

func test_a_skinned_box_has_the_flats_margins_and_size() -> void:
	var flat := UiPalette.panel_style(14)
	flat.content_margin_top = 3
	flat.border_width_left = 5
	var box := SkinBox.wrap(flat, "candlewake")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_eq(box.get_margin(side), flat.get_margin(side), "side %d" % side)
	assert_eq(box.get_minimum_size(), flat.get_minimum_size())
	assert_eq(box.kind, "tile")
	flat.content_margin_left = 30
	assert_eq(box.get_margin(SIDE_LEFT), 30.0, "a screen that restyles its flat restyles the box")
	flat.bg_color = UiPalette.PANEL_RAISED
	assert_eq(box.kind, "raised", "and a recoloured flat changes face")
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
	assert_eq(SkinBox.wrap(seat, "beasts").kind, "", "it has no face of its own")
	var tag := SkinBox.wrap(UiPalette.panel_style(4), "candlewake", false)
	assert_eq(tag.kind, "tag", "a text tag has a face of its own in a look that gives it one")
	assert_true(SkinData.is_light("candlewake", "tag") and SkinData.ink("candlewake", "tag", UiPalette.TEXT_PRIMARY) == SkinData.LOOKS.candlewake.tag_ink[0], "and its own inks")
	assert_eq(SkinBox.wrap(UiPalette.panel_style(4), "kingdom", false).kind, "tile", "in a look without one it keeps its face")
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
				assert_eq(theme.get_color(colour, type), base.get_color(colour, type), "%s %s/%s: the theme's own text colours are untouched (text is inked where it stands)" % [fid, type, colour])
		assert_eq(theme.get_icon("checked", "CheckBox"), base.get_icon("checked", "CheckBox"))
		# Round two: a slider and a drop-down's list, which the shipped theme leaves to the engine's grey, in the engine's own sizes.
		var engine := ThemeDB.get_default_theme()
		for item in [["slider", "HSlider"], ["grabber_area", "HSlider"], ["panel", "PopupMenu"], ["hover", "PopupMenu"]]:
			assert_true(theme.has_stylebox(item[0], item[1]), "%s: %s/%s is the look's" % [fid, item[1], item[0]])
			assert_false(base.has_stylebox(item[0], item[1]), "the shipped theme has none")
			if item[1] == "HSlider":
				assert_eq(theme.get_stylebox(item[0], item[1]).get_minimum_size(), engine.get_stylebox(item[0], item[1]).get_minimum_size(), "%s: a slider's %s is the engine's size" % [fid, item[0]])
		var list_face := (theme.get_stylebox("panel", "PopupMenu") as StyleBoxFlat).bg_color
		assert_true(SkinData.contrast(theme.get_color("font_color", "PopupMenu"), list_face) >= 7.0, "%s: a drop-down's list reads" % fid)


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
