extends SceneTree
## 12-22 (docs/cloud-run-1222-artin.md): the art the owner approved in the Review Table, on screen. One staged picture per kind, on a
## real three-seat Noonfork game (the armies and the camera are put there for the picture, never the game's own position):
##   army_card     a Candlewake army of every unit it fields, selected: the army card's portraits and the banner
##   fortress      Vigilmere, the Candlewake's capital: its fortress model
##   fort          the border fort nearest Vigilmere: its fort model
##   codex_spell   the Codex on Kindle: the spell's icon in the list and on the page
##   codex_plate   the Codex on the Long Vigil: its plate
##   notices       every new medallion as NoticeMedallion draws it, beside the picture its event type borrowed until now
##   spell_icons   the six icons at the sizes the panels use
## --before draws the same scenes with the new files hidden (their lookups answer "not there", the model rows are taken out), which is
## what the game showed before them. Dev tool only.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##       -s res://tools/shots/artin_shots.gd -- --out=/abs/dir [--before]

const Models := preload("res://world3d/models.gd")
const WAKE := "candlewake"
const CROWN := "kingdom"
const CLANS := "beasts"
const FIELDED := ["wickwardens", "gleaners", "hundred_wick", "chandlers_apprentices", "snuffed", "wax_hounds", "guttering_bear", "tallow_stag"]
const ICONS := ["draw_the_warmth", "kindle", "bonfire_night", "wax_skin", "raise_the_snuffed", "candlemass"]
## event type -> the image its announcement borrowed (ChronicleModel.TABLE) and its kind
const NOTICES := {"mark_stage": ["terrain_changed", "land"], "scar_formed": ["terrain_changed", "land"], "scar_consumed": ["terrain_changed", "land"],
	"faction_out": ["province_seen", "abroad"], "flame_changed": ["muster", "realm"], "guttered": ["healing", "realm"],
	"harvest": ["recruits_raised", "battles"], "risen": ["recruits_raised", "realm"]}

var out := ""
var before := false
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a == "--before":
			before = true
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.gui_disable_input = true
	if before:
		_hide_the_new_art()
	_run()


## The game as it was before the files landed: every lookup of one answers "not there".
func _hide_the_new_art() -> void:
	for id in FIELDED + ["lamplighter", "amber_saints", "pyre_walkers"]:
		Art._cache[Art.PORTRAIT_PATH % [WAKE, id]] = null
	for id in ["half_death", "mother_tallow"]:
		Art._cache[Art.RULER_PORTRAIT_PATH % id] = null
	Art._cache[Art.BANNER_PATH % WAKE] = null
	for key in ["long_vigil", "fighting_the_candlewake", "the_wake", "path_candlewake", "wick"]:
		Art._cache[Art.CODEX_PLATE_PATH % key] = null
	for id in ICONS:
		Art._cache[Art.SPELL_ICON_PATH % id] = null
	for kind in ["fort", "fortress"]:
		(Models.table()["buildings"] as Dictionary).erase("%s.%s" % [kind, WAKE])


func _shot(name: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [name, "before" if before else "after"]))
	print("shot ", name)


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": [WAKE, CROWN, CLANS], "seed": 7, "map": "noonfork", "ai": {CROWN: "normal", CLANS: "normal"}, "magic": true, "sieges": true})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.5).timeout
	var s: GameState = game.map.state.deep_copy()
	var f := s.find_faction(WAKE)
	var army: Army = s.armies.filter(func(a): return a.owner == WAKE)[0]
	army.units.clear()
	for id in FIELDED:
		army.units.append(Unit.new(_type(f, id), WAKE))
	game.map.set_state(s, WAKE)
	# the fortress, with the army card open beside it
	game.map.select_province(f.capital)
	await create_timer(0.4).timeout
	game.map.select_army(army.id)
	await create_timer(3.0).timeout
	await _shot("army_card")
	var board: Board3D = game.map.board as Board3D
	game.map.select_province("")
	board.focus_on(f.capital, true)
	board.zoom = 0.72
	await create_timer(2.5).timeout
	await _shot("fortress")
	# the border fort that wears the Candlewake's kit
	var t = board.wv.terrain
	var fort := _wake_fort(t)
	if not fort.is_empty():
		board.focus_on(fort, true)
		board.zoom = 0.8
		await create_timer(2.5).timeout
		await _shot("fort")
	game.map.select_province("")
	game.open_codex("spell_kindle")
	await create_timer(1.0).timeout
	await _shot("codex_spell")
	game.open_codex("long_vigil")
	await create_timer(1.0).timeout
	await _shot("codex_plate")
	game.codex.visible = false
	await _sheet()
	quit()


## The border fort nearest the Candlewake's capital: the one that wears its kit (and the same fort in the "before" pass).
func _wake_fort(t) -> String:
	var home := MapRegistry.home_capital("noonfork", WAKE)
	var hi: int = t.index_of(home)
	var best := ""
	var best_d := 1.0e18
	for i in t.ids.size():
		if t.has_fort[i] and not t.is_capital[i]:
			var d: float = (t.centres[i] as Vector2).distance_squared_to(t.centres[hi])
			if d < best_d:
				best_d = d
				best = t.ids[i]
	return best


func _type(f: Faction, id: String) -> UnitType:
	var ut: UnitType = TurnResolver.recruitable_type(f, id)
	if ut != null:
		return ut
	var row: Dictionary = MagicData.PREVIEW_SUMMONS.get(id, {})
	for u in FactionData.row(WAKE).unit_types:
		if String(u.id) == id:
			row = u
	return UnitType.from_dict(row)


## The medallions and the icons as the game's own widgets draw them, on the panel colour, labelled.
func _sheet() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var bg := ColorRect.new()
	bg.color = UiPalette.PANEL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var grid := GridContainer.new()
	grid.columns = 9
	grid.position = Vector2(40, 30)
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 14)
	layer.add_child(grid)
	var saved := NoticeArt.viewer
	grid.add_child(_label("as its viewer sees it"))
	for type in NOTICES:
		grid.add_child(_label(type))
	for fid in [WAKE, CROWN, CLANS, ""]:
		grid.add_child(_label({WAKE: "the Candlewake", CROWN: "the Crown", CLANS: "the Clans", "": "nobody (watch mode)"}[fid]))
		for type in NOTICES:
			var item := {"id": "%s.%s" % [fid, type], "kind": NOTICES[type][1], "image": NOTICES[type][0], "art": "" if before else type, "headline": type}
			var holder := Control.new()
			holder.custom_minimum_size = Vector2(104, 104)
			var m := FactionMedallion.new(item, 104.0, false)
			m.faction = fid
			holder.add_child(m)
			grid.add_child(holder)
	await create_timer(0.3).timeout
	await _shot("notices")
	NoticeArt.viewer = saved
	grid.queue_free()
	var box := VBoxContainer.new()
	box.position = Vector2(60, 50)
	box.add_theme_constant_override("separation", 18)
	layer.add_child(box)
	for id in ICONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		for px in [128, 34, 22]:
			var r := SpellIcons.rect(id, px)
			if r == null:
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(px, px)
				row.add_child(gap)
			else:
				row.add_child(r)
		var sp: Dictionary = MagicData.PREVIEW_SPELLS[id]
		row.add_child(_label("%s  (%s, tier %s)%s" % [sp.name, sp.school, sp.tier, "" if SpellIcons.texture(id) != null else "   no icon: the name alone"]))
		box.add_child(row)
	await create_timer(0.3).timeout
	await _shot("spell_icons")


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## A medallion drawn as one faction's viewer sees it (NoticeArt.viewer is whoever is at the controls: set for the draw).
class FactionMedallion extends NoticeMedallion:
	var faction := ""

	func _draw() -> void:
		var was := NoticeArt.viewer
		NoticeArt.viewer = faction
		_art = null
		super._draw()
		NoticeArt.viewer = was
