extends SceneTree
## A screenshot walk of a whole game on the real screens: the title, the new game screen, the build screen,
## then a game against the computer where a second AIPlayer gives the person's orders through the session
## (the same OrderBook checks a click gets). At each step it saves a PNG, so a director or builder can see
## what a player sees before calling a change done. Dev tool only: it never runs in the game or the tests.
##
##   $GODOT --path . --resolution 1600x900 -s res://tools/shots/play_shots.gd -- --out=/abs/dir [options]
##
## Options (all optional):
##   --out=DIR          where the PNGs and walk.md go (default user://shots)
##   --seed=N           the game seed (default 4242)
##   --human=ID         the faction the bot plays for the person (default kingdom); the other seat is the computer
##   --foe=ID           the computer's faction (default: the first other playable faction, the Clans for the Crown); with
##                      --human or --foe set to candlewake the walk seats the Candlewake, as the preview box does
##   --map=ID           Maps: play on map ID (MapRegistry: isle, the default, or noonfork); the new game screen's shot picks it too
##   --three            three seats (needs a map for three, e.g. --map=noonfork): the third faction is a second computer at Normal
##   --stage-outs       with --three, STAGED for the shots (never the game's rules): before turn 1 ends, the foe's capital is handed
##                      to the person's faction with nobody in it, and before turn 2 ends the third faction's, so turn 2 opens on a
##                      rival-out notice and turn 2's end on the victory screen with the order they fell
##   --turns=N          stop after N turns (default 40) or when the game ends
##   --every=K          a map shot every K turns, plus every turn with a battle the person fought (default 5)
##   --battles=N        watch up to N of the person's battles in the battle host, one shot each (default 3)
##   --rulers / --paths / --sieges / --fog / --magic / --independents   switch those systems on (paths turn rulers on;
##                      magic turns paths and rulers on, as the new game screen's box does)
##   --defaults         MVP-2 (#163): the game as a new player gets it: every system on, and the new game screen left exactly
##                      as it ships (no box touched), so the shot shows the defaults. Combine with --fresh.
##   --ui-scale=N       the interface size in percent, 100 or 125, as Settings' "Interface size" sets it (MVP-3, #177): the window
##                      stays as launched, so `--resolution 1600x900 --ui-scale=125` lays the screens out at 1280x720
##   --no-menus         skip the title, new game and build screen shots
##   --fresh            the walk's settings are DIR/settings.cfg, deleted first, instead of the player's own: no settings
##                      file, so the first-game guide shows (MVP-1, #141), and the player's file is never read or written
## With --magic the person's seat also walks #116's playtest through the real screens: on turn 1 it opens the
## research panel's Magic tab (a shot), researches its first spell and sets the battle spellbook (a shot); once the
## spell is known it opens the tab again (a shot) and recruits two mages (an orders shot that turn). M5-8 (#119): once a
## mage stands in an army it shoots that army's panel (the casters line), the Magic tab with its spellbook preview and, when
## the army can cast a ritual (Far Sight with --fog, or any ritual researched), the cast dialog, then orders the cast: that
## turn's report (a shot) has the rituals rows.
##   --fast             skip the board's playback on turns that get no shot
##   --board=2d         the 2D map instead of the 3D board (UX-2: the label diet and the veil on the flat map); default 3d
##   --battle-view=V    UX-8: the battles watched play in the Simple view ("simple") or on the 3D stage ("3d"), as Settings' "Battle
##                      view" sets it; default: the setting as it is (3d for a fresh walk)
##   --stage            UX-2: on the last turn, after its orders shot, stage the VIEW the map shows (never the game) so every level of sight and every
##                      fort level is on the whole-map shot: one province you never saw is remembered, a palisade stands and another is
##                      being raised in your land, and a keep's walls are knocked down a step. Shot as tNN_fullmap_staged (needs --fullmap)
##   --split=N          UX-6: on turn N (after turn 1's recruits) the person's seat splits its biggest army in two before its other orders, so that
##                      turn's Chronicle shows ARM-1's muster entry (default: none)
##   --plan             UX-5: after each orders shot, press the End turn seal with review before sealing on (the Chronicle opens at
##                      the Plan: the orders as sentences with their forecasts, the checks, the seal) and shoot it as tNN_plan; on a build
##                      without the Plan, the Chronicle as it is (its Plan tab). Then the column closes and the walk ends the turn as ever.
##   --chronicle=MODE   UX-6: when the Chronicle opens by itself, whatever the player's settings say: setbacks (the default), important, needs_you, always,
##                      never (the medallions only, to see them lit and unread) or report (today's modal report)
##   --fullmap          UX-2: after each orders shot, frame the whole map (the F key) and shoot it again as tNN_fullmap, then put the
##                      camera back, so the four veil looks and the three fort levels can be named without hovering
##   --army-card        CRASH-1 (#249): on turn 1, after its orders shot, the person's first army's card scrolled to Armies here, with Split's
##                      forecast up as a hover shows it, shot as t01_army_card (the actions above the forecast, which grows under them)
##   --lenses           UX-7: on the last turn, after its orders shot, turn each map lens on in turn (as keys 1 to 6 do) and shoot it as
##                      tNN_lens_N_<id> (and framed whole with --fullmap), its legend's totals in walk.md; then the lens goes off again
## Windowed only: headless has no renderer, so the shots would be blank. walk.md lists every shot with the
## turn report's headline lines, so the walk can be read without opening the images.

const Vision := preload("res://world3d/vision.gd")
const W := 1600
const H := 900
var out := "user://shots"
var game_seed := 4242
var human := "kingdom"
var foe_id := ""  ## --foe: the computer's faction ("" for _opponent's default)
var map_id := ""  ## --map: the map ("" the default)
var three := false  ## --three: a third seat, the computer
var stage_outs := false  ## --stage-outs: staged eliminations for the shots
var max_turns := 40
var every := 5
var max_battles := 3
var flags := {"rulers": false, "paths": false, "sieges": false, "fog": false, "magic": false, "independents": false}
var menus := true
var fast := false
var fullmap := false
var lenses := false
var army_card := false
var stage := false
var board_kind := "3d"
var battle_view := ""
var split_turn := -1
var chronicle_mode := ""
var plan := false
var fresh := false
var defaults := false
var ui_scale := 100
var walk: PackedStringArray = []
var shot_n := 0
var mages_queued := 0  # --magic: the mages the person's seat has recruited
var spell_seen := false  # --magic: the Magic tab was shot once the first spell was known
var casters_seen := false  # --magic: the army panel and the spellbook preview were shot once a mage stood in an army
var cast_done := false  # --magic: the cast dialog was shot and a ritual ordered
var cast_turn := -1  # the turn that ritual was ordered: its report is shot


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		match kv[0]:
			"out": out = kv[1]
			"seed": game_seed = int(kv[1])
			"human": human = kv[1]
			"foe": foe_id = kv[1]
			"map": map_id = kv[1]
			"three": three = true
			"stage-outs": stage_outs = true
			"turns": max_turns = int(kv[1])
			"every": every = maxi(1, int(kv[1]))
			"battles": max_battles = int(kv[1])
			"no-menus": menus = false
			"fast": fast = true
			"fullmap": fullmap = true
			"lenses": lenses = true
			"army-card": army_card = true
			"stage": stage = true
			"board": board_kind = kv[1]
			"battle-view": battle_view = kv[1]
			"split": split_turn = int(kv[1])
			"chronicle": chronicle_mode = kv[1]
			"plan": plan = true
			"fresh": fresh = true
			"defaults": defaults = true
			"ui-scale": ui_scale = int(kv[1])
			_:
				if flags.has(kv[0]):
					flags[kv[0]] = true
	if defaults:
		for k in flags:
			flags[k] = true
	if flags.magic:
		flags.paths = true  # M5-5: magic needs paths, and paths need rulers
	if flags.paths:
		flags.rulers = true
	DirAccess.make_dir_recursive_absolute(out)
	if fresh:
		GameSettings.default_path = out.path_join("settings.cfg")
		if FileAccess.file_exists(GameSettings.default_path):
			DirAccess.remove_absolute(GameSettings.default_path)
	if GameSettings.UI_SCALES.has(ui_scale) and ui_scale != 100:
		# As a player sets it in Settings: a saved ui_scale, which the title screen applies when it first appears (with no
		# [hints] in the file the first-game guide still shows). The scale goes on the root now too, for --no-menus.
		var saved := GameSettings.new(GameSettings.default_path if fresh else "")
		saved.set_ui_scale(ui_scale)
		if fresh:
			saved.save()
		root.content_scale_factor = ui_scale / 100.0
	if not battle_view.is_empty():
		BattleFx.save_settings({"view": battle_view}, GameSettings.default_path if fresh else "")
	# The window stays as launched: `--resolution WxH` (see the header) takes a walk at another size, 1280x720 for
	# instance (MVP-1, #141: every screen fits both), and without it the window is the project's default, W x H.
	print("window: ", DisplayServer.window_get_size(), " (default ", Vector2i(W, H), ")")
	# Without vsync the frame loop never waits on the display, so a window covered by other windows (macOS stops
	# its display link) still renders at full speed and the walk doesn't stall.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# The walk drives the game through its API, never through input: a stray key or click from the real desktop (the window is
	# always on top) would press Continue on the title, or put a tooltip in a shot. (MVP-3, #177: a 125% walk loaded the
	# player's own autosave that way.)
	root.gui_disable_input = true
	_run()


func _frames(n: int) -> void:
	for k in n:
		await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String, note: String = "") -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	shot_n += 1
	var file := "%02d_%s.png" % [shot_n, name]
	root.get_texture().get_image().save_png(out.path_join(file))
	walk.append("- **%s**%s" % [file, ("  \n  " + note.replace("\n", "  \n  ")) if note != "" else ""])
	print("shot ", file)


## The computer's faction: --foe's, else the first playable faction (the preview's included, so a Candlewake person faces the
## Crown) that isn't the person's: the Clans for the Crown, as before.
func _opponent() -> String:
	if not foe_id.is_empty():
		return foe_id
	for fid in FactionData.playable(true):
		if fid != human:
			return String(fid)
	return ""


## Three seats: the faction neither the person nor the foe plays ("" without --three).
func _third() -> String:
	if not three:
		return ""
	for fid in FactionData.playable(true):
		if fid != human and fid != _opponent():
			return String(fid)
	return ""


func _seats() -> Array:
	return [human, _opponent()] + ([_third()] if three else [])


func _config() -> Dictionary:
	var foe := _opponent()
	var cfg := {"players": _seats(), "seed": game_seed, "ai": {foe: "normal"}}
	if three:
		cfg.ai[_third()] = "normal"
	if flags.rulers:
		cfg.rulers = true
		cfg.builds = {human: RulerRules.preset_build(RulerRules.balanced_preset(human)),
			foe: BuildScreen.computer_build(foe, game_seed, 1)}
		if three:
			cfg.builds[_third()] = BuildScreen.computer_build(_third(), game_seed, 2)
	for k in ["paths", "sieges", "fog", "magic", "independents"]:
		if flags[k]:
			cfg[k] = true
	if not map_id.is_empty() and map_id != MapRegistry.DEFAULT:
		cfg["map"] = map_id
	return cfg


func _run() -> void:
	await _frames(2)
	if menus:
		await _menus()
	if ChronicleModel.AUTO_OPEN.has(chronicle_mode):
		ChronicleSettings.default_auto_open = chronicle_mode
	var game: GameScreen = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(out.path_join("saves"))
	root.add_child(game)
	await _frames(2)
	game.start_game(_config())
	if board_kind != "3d":
		game.use_board(board_kind)
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await _wait(1.0)
	var brain := AIPlayer.new()
	var seat: int = game.session.players().find(human)
	brain.configure(game_seed, seat)
	var rng := SeededRNG.new(AISeat.seat_seed(game_seed + 1, seat))
	var watched := 0
	while not game.session.is_over() and game.session.turn_number() <= max_turns:
		var turn := game.session.turn_number()
		await _close_overlays(game)
		var magic_shot := false
		if flags.magic:
			magic_shot = await _magic_steps(game, turn)
		if turn == split_turn:
			_queue_split(game)
		var orders: Array = brain.plan_orders(game.session.state(), human, rng, "normal")
		var refused := []
		for o in orders:
			if flags.magic and o is ResearchOrder and not MagicRules.knows_a_spell(game.session.state(), human):
				continue  # the person's seat researches its first spell (_magic_steps), not the computer's pick
			var why := game.session.queue_order(o)
			if why != "":
				refused.append(why)
		if game.map.has_method("_orders_changed"):
			game.map._orders_changed()
		var texts := game.session.current_order_texts()
		if turn == 1 or turn % every == 0 or magic_shot:
			await _shot("t%02d_orders" % turn, "Turn %d orders: %s%s" % [turn, "; ".join(texts),
				("\n  REFUSED: " + "; ".join(refused)) if not refused.is_empty() else ""])
			if fullmap:
				await _fullmap_shot(game, "t%02d_fullmap" % turn, "Turn %d, the whole map framed (F): veil looks and forts at full zoom." % turn)
				if stage and turn == max_turns:
					var staged := _stage_view(game)
					await _fullmap_shot(game, "t%02d_fullmap_staged" % turn, "Turn %d, the whole map framed, the view staged: %s" % [turn, staged])
			if plan:
				await _plan_shot(game, turn)
			if army_card and turn == 1:
				await _army_card_shot(game, turn)
		if lenses and turn == max_turns:
			await _lens_shots(game, turn)
		if stage_outs and three and turn <= 2:
			_stage_out(game, _opponent() if turn == 1 else _third())
		print("turn %d: end turn" % turn)
		game.end_turn()
		await _settle(game, fast and not (turn % every == 0 or turn + 1 == max_turns))
		print("turn %d: settled" % turn)
		await _chronicle_shot(game, turn)
		if game.notice_panel.visible and game.notice_title.text.contains("out"):
			await _shot("t%02d_rival_out" % (turn + 1), "Turn %d starts with: %s — %s" % [turn + 1, game.notice_title.text, game.notice_label.text])
		var report := game.session.turn_report_for(human)
		var mine := BattleHost.battles_of(game.session.battle_events(), human)
		var lines := _headlines(report)
		if turn == 1 or turn % every == 0 or not mine.is_empty() or game.session.is_over() or turn == cast_turn:
			if not game.report_overlay.visible:
				game.open_turn_report()
			await _shot("t%02d_report" % turn, "Turn %d report: %s" % [turn, lines])
		if not mine.is_empty() and watched < max_battles:
			var why := game.watch_battles(mine, 0)
			if why == "":
				watched += 1
				await _wait(6.0)
				await _shot("t%02d_battle" % turn, "Battle watched: %s (view %s)" % [
					BattleHost.battle_title(mine[0]), game.battle_host.view_kind])
				# UX-9: play it out (the viewer opens paused before round 1), so the second shot is the result, not the deploy again
				var bview = game.battle_host.view
				if bview != null and bview.get("player") != null:
					bview.player.set_speed(4)
					bview.player.play()
				await _wait(14.0)
				await _shot("t%02d_battle_end" % turn, "Same battle, played at 4x for 14 s (the result card when it is over).")
				game.battle_host.close()
				print("turn %d: battle closed" % turn)
				await _frames(4)
			else:
				walk.append("- watch refused on turn %d: %s" % [turn, why])
	print("game loop done, over: ", game.session.is_over())
	if game.session.is_over():
		await _close_overlays(game)
		print("overlays closed")
		game.show_results()
		await _shot("victory", "Winner: %s after %d turns, %d battles." % [game.session.winner(),
			game.session.turns_played(), game.session.battles_fought()])
	else:
		walk.append("- stopped at the turn limit (%d) with no winner" % max_turns)
	_write_walk()
	quit()


## --magic: the person's seat walks #116's playtest through the real screens (see the header). Returns true on a turn
## whose orders should be shot (the mages were recruited).
func _magic_steps(game: GameScreen, turn: int) -> bool:
	var st := game.session.state()
	var hud := game.research_hud
	if turn == 1:
		hud.open_panel()
		hud.panel.show_magic()
		await _shot("t01_magic_tab", "The Magic tab on turn 1: the arcana, mastery and the battle spellbook.")
		var first := String(MagicRules.school_data(MagicRules.schools(human)[0]).nodes[0])
		var b: Button = hud.panel.buttons.get(first)
		if b != null:
			b.pressed.emit()
		var book := MagicView.spellbook(st, human, game.session.current_orders())
		var last := String(book.order.back())
		hud.panel._request_spellbook(MagicView.moved(book, last, -1))
		await _shot("t01_magic_tab_queued", "Researching %s; the spellbook changed: %s. Status: %s" % [MagicRules.spell_name(first),
			MagicRules.spellbook_text(MagicView.spellbook(st, human, game.session.current_orders()).order, []), hud.panel.status_label.text])
		hud.close_all()
		return false
	if not MagicRules.knows_a_spell(st, human):
		return false
	if not spell_seen:
		spell_seen = true
		hud.open_panel()
		hud.panel.show_magic()
		await _shot("t%02d_magic_tab_known" % turn, "The Magic tab once %s is known." % MagicRules.spell_name(MagicRules.known_spells(st, human)[0]))
		hud.close_all()
	var shot := false
	var mage := String(MagicRules.mage_data(human).id)
	while mages_queued < 2:
		var why: String = game.map.queue_recruit(mage)
		if why != "":
			walk.append("- turn %d: recruiting a mage refused: %s" % [turn, why])
			break
		mages_queued += 1
		shot = true
	await _magic_casters(game, turn)
	return shot


## M5-8: a mage stands in an army of the person's seat: its panel (the casters line), the Magic tab (the spellbook preview) and,
## when the army can cast a ritual, the cast dialog (a shot) and the cast, ordered for this turn.
func _magic_casters(game: GameScreen, turn: int) -> void:
	var st := game.session.state()
	var army: Army = null
	for a in st.armies:
		if a.owner == human and a.ruler == null and a.units.any(func(u): return MagicRules.is_mage(u.type)):
			army = a
			break
	if army == null:
		return
	if not casters_seen:
		casters_seen = true
		game.map.select_province(army.location)
		await _shot("t%02d_army_casters" % turn, "The army with the mages: the casters line and each spell with its number.")
		game.research_hud.open_panel()
		game.research_hud.panel.show_magic()
		await _shot("t%02d_magic_tab_spellbook" % turn, "The Magic tab with the spellbook previewed for each army that holds a caster.")
		game.research_hud.close_all()
	if cast_done:
		return
	for o in game.map.orders.cast_options(army.id):
		if not bool(o.ok):
			continue
		game.map.open_cast_dialog(army.id, String(o.ritual))
		await _wait(0.8)  # the board eases the lit provinces in
		await _shot("t%02d_cast_dialog" % turn, "The cast dialog for %s: targets lit on the board, the forecast, the risk, the budget." % MagicRules.spell_name(String(o.ritual)))
		game.map.cast_dialog.confirm()
		cast_done = true
		cast_turn = turn
		walk.append("- turn %d: ordered %s from the army at %s" % [turn, MagicRules.spell_name(String(o.ritual)), army.location])
		return


## UX-2 (--stage): stages the VIEW the map shows, not the game: a province you never saw is remembered (out of sight), a palisade
## stands in your land, another is being raised, and a keep's walls are knocked down a step, so the whole-map shot holds all four levels
## of sight and all three fort levels with whole and damaged walls. Returns what it did, for the walk.
func _stage_view(game: GameScreen) -> String:
	var map = game.map
	var st: GameState = map.state.deep_copy() ## a copy: the board stands a new state object, and the game's own is never touched
	var notes := []
	var memory: Dictionary = map.fog_memory
	var levels := Vision.levels(st, human, memory)
	for p in st.provinces:
		if String(levels.get(p.id, "")) == FogView.NEVER and not p.is_capital:
			if not memory.has("provinces"):
				memory["provinces"] = {}
			memory["provinces"][p.id] = {"seen_turn": 1}
			notes.append("%s remembered" % p.name)
			break
	var raised := 0
	for p in st.provinces:
		if p.owner != human or p.is_capital or p.fort_level > 0 or not p.works.is_empty() or raised >= 2:
			continue
		if raised == 0:
			p.fort_level = 1
			p.has_fort = true
			p.walls = SiegeRules.walls_max(1)
			notes.append("a palisade at %s" % p.name)
		else:
			p.works = {"to": 1, "left": 1}
			notes.append("a palisade being raised at %s" % p.name)
		raised += 1
	var keep: Province = null
	for p in st.provinces:
		if p.fort_level == 2 and p.walls == SiegeRules.walls_max(2):
			if keep == null or not st.armies.any(func(a): return a.location == p.id): ## a keep with nobody's plate over it, if there is one
				keep = p
				if not st.armies.any(func(a): return a.location == p.id):
					break
	if keep != null:
		keep.walls = maxi(1, keep.walls - FortData.WALL_STEP)
		notes.append("%s's keep damaged (walls %d of %d)" % [keep.name, keep.walls, SiegeRules.walls_max(2)])
	map.set_state(st, map.viewing_faction_id)
	return "; ".join(notes)


## --army-card: the person's first army with fighters to split, its card scrolled so Armies here shows, and Split's forecast up as the
## pointer over Split shows it (its mouse_entered: the walk takes no input). Then the army is unselected again.
func _army_card_shot(game: GameScreen, turn: int) -> void:
	var map = game.map
	for a in map.state.armies:
		if a.owner == human and a.ruler == null and a.units.size() >= 2:
			map.select_army(a.id)
			break
	await _frames(4)
	var found: Array = map.details.find_children("ArmiesHere", "", true, false)
	var board := found[0] as MusterBoard if not found.is_empty() else null
	if board == null:
		walk.append("- turn %d: no army card with Armies here to shoot" % turn)
		return
	board.split_button.mouse_entered.emit()
	await _frames(4)
	map.cards.scroll.scroll_vertical += int(board.global_position.y - map.cards.scroll.global_position.y)
	await _shot("t%02d_army_card" % turn, "Turn %d: %s's card at Armies here, with Split's forecast up as a hover shows it: %s" % [turn, board.army_id,
		" | ".join(board.forecast_lines.get_children().map(func(l): return String(l.text)))])
	board.split_button.mouse_exited.emit()
	map.dismiss_selection_card()
	await _frames(2)


## UX-7 (--lenses): each map lens on in turn, as its key does (the board's texture, the plates' values, the legend card), shot, and
## framed whole with --fullmap; then off. walk.md gets each legend's question and totals.
func _lens_shots(game: GameScreen, turn: int) -> void:
	var map = game.map
	# the compositing check (§4.0): one of the person's armies selected, so its province wears the selection band and its neighbours
	# the move target's glow under every lens (with --stage the view also holds all four looks of sight)
	for a in map.state.armies:
		if a.owner == human and a.ruler == null:
			map.select_army(a.id)
			walk.append("- lens shots: %s selected (its neighbours are move targets)" % a.id)
			break
	map.lens_ui.open_picker()  # the Lenses button's picker, as a click opens it
	await _wait(0.4)
	await _shot("t%02d_lens_picker" % turn, "The Lenses button's picker: the six lenses with their keys, and Off.")
	map.lens_ui.picker.hide()
	for id in MapLens.IDS:
		map.lens_host.activate(id)
		await _wait(0.8)
		var legend: Dictionary = map.lens_ui.result().get("legend", {})
		var note := "Turn %d, the %s lens (key %d): %s %s" % [turn, MapLens.title_of(id), MapLens.mode_of(id), String(MapLens.lens(id).question),
			" | ".join(legend.get("totals", []))]
		await _shot("t%02d_lens_%d_%s" % [turn, MapLens.mode_of(id), id], note)
		if fullmap:
			await _fullmap_shot(game, "t%02d_lens_%d_%s_fullmap" % [turn, MapLens.mode_of(id), id], note + " (the whole map framed)")
	map.lens_host.clear()
	await _frames(2)


## UX-2: the whole map framed as the F key does, shot, and the camera put back where it was. The glide takes a moment.
func _fullmap_shot(game: GameScreen, name: String, note: String) -> void:
	var b = game.map.board
	if b == null or not b.has_method("fit_whole") or not b.get("prepared"):
		return
	var was: Dictionary = (b.goal as Dictionary).duplicate()
	var was_zoom: float = b.zoom
	b.fit_whole()
	await _wait(1.6)
	await _shot(name, note)
	b.goal = was
	b.zoom = was_zoom
	await _wait(1.0)


## STAGED for the shots: `victim`'s capital goes to the person's faction with nobody in it (its ruler, if there, falls with its army),
## on the session's own board before the turn resolves, so the turn's end puts `victim` out by the real rules.
func _stage_out(game: GameScreen, victim: String) -> void:
	var s: GameState = game.session._state
	var f := s.find_faction(victim)
	var kept: Array[Army] = []
	for a in s.armies:
		if a.location == f.capital and a.owner == victim:
			if a.ruler != null:
				f.ruler_status = RulerRules.DEAD
				f.successor_turn = 0
			continue
		kept.append(a)
	s.armies = kept
	s.find_province(f.capital).owner = human
	var entry = s.marks.get(f.capital)
	if entry is Dictionary:  # the land's mark lifts with it, as a real capture turns it to a cold wake
		entry.erase("mark")
		if entry.is_empty():
			s.marks.erase(f.capital)
	walk.append("- STAGED before turn %d resolved: %s handed to %s, empty" % [game.session.turn_number(), f.capital, human])


func _menus() -> void:
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await _wait(1.0)
	await _shot("title")
	title.queue_free()
	await _frames(2)
	var ng: NewGameScreen = load("res://ui/new_game_screen.tscn").instantiate()
	root.add_child(ng)
	await _frames(2)
	ng.set_seat_kind(2, "computer")
	if not defaults:  # --defaults leaves every box as the screen ships it
		ng.set_rulers(flags.rulers)
		ng.set_paths(flags.paths)
		ng.set_sieges(flags.sieges)
		ng.set_fog(flags.fog)
		ng.set_magic(flags.magic)
		ng.set_independents(flags.independents)
	if not map_id.is_empty():
		ng.set_map(map_id)
		if _seats().any(func(fid): return FactionData.is_preview(String(fid))):
			ng.set_preview(true)
		if three:
			ng.set_seat_kind(3, "computer")
		ng.set_seats(_seats())
	await _shot("new_game", "Config: %s" % JSON.stringify(ng.config()))
	if flags.rulers:
		ng.start()
		await _frames(4)
		if ng.build_screen_open():
			await _shot("build_screen")
	ng.queue_free()
	await _frames(2)


## Waits for the board's playback after End turn: the report host hears the turn's report is ready once the playback has finished (or
## at once without one) (UX-6: the Chronicle presents it; the modal opens only on request). Gives up after 90 s.
func _settle(game: GameScreen, skip: bool = false) -> void:
	var start := Time.get_ticks_msec()
	while game.report_host.last_ready < game.session.turns_played() and not game.session.is_over() and Time.get_ticks_msec() - start < 90000:
		if skip and game.map.board != null and game.map.board.has_method("skip_playback") and game.map.board.is_playing():
			game.map.board.skip_playback()
		await process_frame
	await _wait(0.5)


func _close_overlays(game: GameScreen) -> void:
	if game.chronicle_hud != null:
		game.chronicle_hud.close()
	if game.battle_host.visible:
		game.battle_host.close()
	if game.report_overlay.visible:
		game.close_turn_report()
	await _frames(2)


## UX-6: the Chronicle at the start of a turn: how it came up by itself (a shot of the table as the player finds it), then, with a map
## shot every few turns or whenever something important happened, the column open at its first card.
func _chronicle_shot(game: GameScreen, turn: int) -> void:
	var hud := game.chronicle_hud
	if hud == null or game.session.is_over():
		return
	var important := hud.announcements.filter(func(it): return it.important)
	var note := "Turn %d begins: %d announcements (%d notable, %d important); the column %s by itself; %d unread." % [turn, hud.announcements.size(),
		ChronicleModel.notable(hud.items()).size(), important.size(), "opened" if hud.is_open() else "stayed shut", hud.unread_count()]
	if turn == 1 or turn % every == 0 or not important.is_empty() or turn == split_turn:
		await _shot("t%02d_start" % turn, note)
		if not hud.is_open():
			hud.open()
			await _shot("t%02d_chronicle" % turn, "Turn %d: the Chronicle opened from its button. Headlines: %s" % [turn, " | ".join(hud.items().map(func(it): return String(it.headline)).slice(0, 8))])
		else:
			walk.append("  headlines: %s" % " | ".join(hud.items().map(func(it): return String(it.headline)).slice(0, 8)))
		if turn == split_turn:  # ARM-1's muster entry: the column scrolled to the split's own card
			var musters := hud.items().filter(func(it): return ["army_split", "units_transferred", "armies_merged"].has(String(it.type)))
			if not musters.is_empty():
				hud.open(String(musters[0].id))
				await _frames(10)
				await _shot("t%02d_split" % turn, "Turn %d: the split's own card in the Chronicle: %s | %s" % [turn, musters[0].headline, musters[0].detail])
		hud.close()


## --plan (UX-5): the seal pressed with review before sealing on opens the Chronicle at the Plan; shot, then closed.
func _plan_shot(game: GameScreen, turn: int) -> void:
	var has_plan := "plan_hud" in game and game.get("plan_hud") != null
	if has_plan:
		var hud = game.get("plan_hud")
		hud.call("set_review", "always")
		game.call("seal")
	else:
		game.chronicle_hud.open()
	await _wait(0.6)
	await _shot("t%02d_plan" % turn, "Turn %d: the End turn seal with review before sealing on: %s" % [turn,
		"the Chronicle's Plan, the orders as sentences with their forecasts" if has_plan else "no Plan on this build (the Chronicle's Plan tab)"])
	if has_plan:
		game.get("plan_hud").call("set_review", "never")
	game.chronicle_hud.close()


## --split: the person's seat splits its biggest army (the units after the first half form a new one).
func _queue_split(game: GameScreen) -> void:
	var st := game.session.state()
	var best: Army = null
	for a in st.armies:
		if a.owner == human and a.ruler == null and a.units.size() >= 2 and (best == null or a.units.size() > best.units.size()):
			best = a
	if best == null:
		walk.append("- turn %d: nothing to split" % split_turn)
		return
	var indices := []
	for i in range(best.units.size() / 2, best.units.size()):
		indices.append(i)
	var why: String = game.session.queue_order(MusterOrder.transfer(best.id, "", indices))
	walk.append("- turn %d: split %s%s" % [split_turn, best.id, (" REFUSED: " + why) if why != "" else ""])


## The report's first few lines, flattened to one string for walk.md.
func _headlines(report: Dictionary) -> String:
	var out_lines := []
	for key in ["header", "events"]:
		var v = report.get(key)
		if v is String and v != "":
			out_lines.append(v)
		elif v is Array:
			for e in v.slice(0, 8):
				out_lines.append(String(e.get("text", "")) if e is Dictionary else str(e))
	return " | ".join(out_lines.filter(func(s): return s != ""))


func _write_walk() -> void:
	var f := FileAccess.open(out.path_join("walk.md"), FileAccess.WRITE)
	f.store_string("# play_shots walk (seed %d, %s vs computer, %s; window %s, interface %d%%: the screens are laid out at %s)\n\n%s\n" % [game_seed,
		human, JSON.stringify(flags), DisplayServer.window_get_size(), int(root.content_scale_factor * 100.0 + 0.5),
		root.get_visible_rect().size, "\n".join(walk)])
	f.close()
	print("walk written: ", out.path_join("walk.md"))
