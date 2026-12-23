extends "res://tests/test_case.gd"
## 12-22 (docs/cloud-run-1222-neutrals.md): what the screens say about the kinds of neutral holder and the Noonmarks: a mark on
## the province's plate (strength pips, a sun for a Noonmark), one line on its card, and the Neutrals picker on the new game
## screen. A game made as it ships shows none of it.

const CROWN := "kingdom"
const CLANS := "beasts"
const BOARD_SIZE := Vector2(1200, 836)


func _state(set_id: String) -> GameState:
	return GameState.create(11, [CROWN, CLANS], {"independents": true, "neutrals": set_id, "paths": true, "sieges": true})


func _board_for(state: GameState) -> Board3D:
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	map.set_state(state, state.factions[0].id)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = BOARD_SIZE
	b.build_now()
	return b


func test_every_neutral_plate_shows_its_holders_strength_and_a_noonmark_its_sun() -> void:
	var st := _state(NeutralData.VARIED)
	var b := _board_for(st)
	b.overlay.refresh()
	for p in st.provinces:
		var mark: Dictionary = b.overlay.hold_mark(p.id)
		if st.garrison_at(p.id) == null:
			assert_eq(mark, {}, "%s has no holder, so no mark" % p.id)
			continue
		assert_eq(int(mark.tier), NeutralRules.tier(st, p), "%s: one pip for each step of strength" % p.id)
		assert_eq(bool(mark.prize), not p.prize.is_empty(), "%s: the sun only on a Noonmark" % p.id)
	assert_eq(b.overlay.hold_mark("thornvale"), {"tier": NeutralData.TIER_MAX, "prize": true})
	# a Noonmark someone took keeps its sun and loses its pips
	st.armies.erase(st.garrison_at("thornvale"))
	st.find_province("thornvale").owner = CROWN
	b.overlay._build_province_plates()
	assert_eq(b.overlay.hold_mark("thornvale"), {"tier": 0, "prize": true})
	b.map.free()


func test_a_game_made_as_it_ships_shows_no_marks_and_no_line() -> void:
	var st := _state("")
	var b := _board_for(st)
	b.overlay.refresh()
	for p in st.provinces:
		assert_eq(b.overlay.hold_mark(p.id), {}, "%s has no mark" % p.id)
	b.map.select_province("thornvale")
	assert_eq(b.map.details.find_children("NeutralLabel", "Label", true, false), [], "and its card no line")
	b.map.free()


func test_the_province_card_says_who_holds_it_in_one_line_with_the_codex_a_click_away() -> void:
	var st := _state(NeutralData.VARIED)
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	map.set_state(st, CROWN)
	for pid in ["thornvale", "stonegate", "greenglade", "highcrag", "westwatch"]:
		map.select_province(pid)
		var found: Array = map.details.find_children("NeutralLabel", "Label", true, false)
		assert_eq(found.size(), 1, "%s's card has the line" % pid)
		var label := found[0] as Label
		var p := st.find_province(pid)
		assert_eq(label.text, NeutralRules.line(st, p))
		assert_true(label.text.contains(NeutralRules.garrison_name(p)) and label.text.contains("strength %d of %d" % [NeutralRules.tier(st, p), NeutralData.TIER_MAX]), label.text)
		var hover := " ".join(" ".join(label.tooltip_text.split("\n")).split(" ", false))
		assert_true(hover.contains(String(NeutralData.kind(p.hold if not p.hold.is_empty() else NeutralData.HOLD).line)), "the hover has the trait's sentence: %s" % hover)
		assert_eq(String(label.get_meta(CodexLink.META, "")), NeutralRules.CODEX)
	map.select_province("thornvale")
	var noon := map.details.find_children("NeutralLabel", "Label", true, false)[0] as Label
	assert_true(noon.text.contains("The Sun-Nail (Noonmark)"), noon.text)
	map.free()


func test_the_new_game_screen_offers_the_sets_and_the_config_names_only_another_than_the_games_own() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	assert_eq(screen.neutrals(), NewGameScreen.NEUTRALS_DEFAULT, "a new game starts on the default set")
	assert_eq(screen.neutrals_picker.item_count, NeutralData.SETS.size())
	screen.set_neutrals("")
	assert_false(screen.config().has("neutrals"), "the game as it ships adds no key")
	for id in [NeutralData.VARIED, NeutralData.SHUFFLED]:
		screen.set_neutrals(id)
		assert_eq(screen.config().get("neutrals", ""), id)
		assert_true(screen.neutrals_picker.tooltip_text.contains(String(NeutralData.SET_LINES[id]).substr(0, 30)), "the hover says what %s is" % id)
		var st := GameScreen.starting_state(screen.config())
		assert_true(st != null and st.neutrals == id and NeutralRules.in_play(st), "and the game is made with it")
	screen.set_independents(false)
	assert_false(screen.config().has("neutrals"), "without independents there is nobody to vary")
	assert_true(screen.neutrals_picker.disabled)
	screen.set_neutrals("dragons")
	assert_eq(screen.neutrals(), "", "a name that is no set picks the game's own")
	screen.free()
