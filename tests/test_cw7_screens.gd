extends "res://tests/test_case.gd"
## CW-7 (#258, design/CANDLEWAKE.md §1, §12): the new game and build screens seat any two of the three factions (no mirrors),
## the Candlewake behind the "Candlewake (preview)" box, off by default; every capital is named as the game names it
## (`capital_name`: the Long Vigil); the title flies a banner for each faction a game can seat; the victory screen names the
## Candlewake and their capital. A Crown-Clans config is exactly what it was (the byte gate is tests/test_cw0_byte_gate.gd).

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NEW_GAME := "res://ui/new_game_screen.tscn"
const TITLE := "res://ui/title_screen.tscn"


func _screen() -> NewGameScreen:
	var screen := load(NEW_GAME).instantiate() as NewGameScreen
	assert_true(screen != null, "the new game screen instantiates")
	return screen


func _free(node: Node) -> void:
	if node != null:
		node.free()


# --- the preview box ------------------------------------------------------------------------------

func test_the_preview_box_starts_off_and_the_pickers_offer_the_crown_and_the_clans() -> void:
	var screen := _screen()
	assert_false(screen.preview_on(), "off by default")
	assert_false(screen.preview_toggle.button_pressed)
	assert_eq(screen.faction_ids(), [CROWN, CLANS] as Array[String])
	for picker in screen.seat_pickers:
		assert_eq(picker.item_count, 2, "two factions in each picker")
	assert_false(screen.select_faction(1, WAKE), "the Candlewake can't be picked while the box is off")
	assert_eq(screen.config().players, [CROWN, CLANS], "the default seats")
	assert_false(screen.config().has("preview"), "a Crown-Clans config gains no key")
	assert_false(screen.preview_label.visible)
	_free(screen)


func test_ticking_the_preview_offers_the_candlewake_to_either_seat_and_never_twice() -> void:
	var screen := _screen()
	var heard := []
	screen.preview_changed.connect(func(on: bool): heard.append(on))
	screen.set_preview(true)
	assert_eq(heard, [true], "the title hears it")
	assert_true(screen.preview_label.visible, "its line shows")
	assert_eq(screen.faction_ids(), [CROWN, CLANS, WAKE] as Array[String])
	assert_eq(screen.config().players, [CROWN, CLANS], "ticking it keeps the seats")
	for pairing in [[CROWN, WAKE], [WAKE, CROWN], [CLANS, WAKE], [WAKE, CLANS], [CROWN, CLANS], [CLANS, CROWN]]:
		assert_true(screen.set_seats(pairing), "%s can be seated" % [pairing])
		assert_true(screen.is_valid(), "%s is valid: %s" % [pairing, screen.error_text()])
		assert_eq(screen.config().players, pairing)
	assert_true(screen.set_seats([WAKE, WAKE]))
	assert_false(screen.is_valid(), "no mirrors")
	assert_true(screen.error_text().contains("Each player needs a different faction"), screen.error_text())
	assert_true(screen.start_button.disabled)
	_free(screen)


func test_clearing_the_preview_moves_a_candlewake_seat_to_a_free_faction() -> void:
	var screen := _screen()
	screen.set_preview(true)
	assert_true(screen.set_seats([WAKE, CROWN]))
	screen.set_preview(false)
	assert_eq(screen.config().players, [CLANS, CROWN], "seat 1 takes the faction seat 2 leaves free")
	assert_true(screen.is_valid())
	screen.set_preview(true)
	assert_true(screen.set_seats([CLANS, WAKE]))
	screen.preview_toggle.toggled.emit(false)  # as a click does
	assert_eq(screen.config().players, [CLANS, CROWN], "seat 2 takes the Crown")
	_free(screen)


func test_a_rematch_of_a_candlewake_game_ticks_the_preview_again() -> void:
	var screen := _screen()
	screen.prefill({"players": [WAKE, CLANS], "seed": 9, "ai": {CLANS: "easy"}, "rulers": true})
	assert_true(screen.preview_on(), "ticked again")
	assert_eq(screen.config().players, [WAKE, CLANS])
	assert_true(screen.rematch_label.visible, "the same seats")
	assert_eq(screen.seat_kind(2), "computer")
	assert_eq(screen.seat_level(2), "easy")
	_free(screen)
	var crown_clans := _screen()
	crown_clans.prefill({"players": [CLANS, CROWN], "seed": 9})
	assert_false(crown_clans.preview_on(), "a Crown-Clans rematch leaves the box as it was")
	_free(crown_clans)


func test_the_preview_box_and_the_candlewake_are_explained() -> void:
	var screen := _screen()
	var tip := screen.preview_toggle.tooltip_text.replace("\n", " ")
	for words in ["Candlewake", "Wick", "flame", "harbour", "Long Vigil", "Fangridge against the Aurel Crown",
			"Crownkeep against the Thornmane Clans", "different faction", "preview"]:
		assert_true(tip.contains(words), "the box's tooltip says %s: %s" % [words, tip])
	assert_false(tip.contains("_"), "no raw ids")
	screen.set_preview(true)
	var item_tip := screen.seat_pickers[0].get_popup().get_item_tooltip(2)
	assert_true(item_tip.begins_with("Candlewake (preview)"), item_tip)
	assert_true(item_tip.contains("Wick"), "the picker's item says what Wick is: %s" % item_tip)
	assert_true(item_tip.contains("the Long Vigil"), "and how they get a capital: %s" % item_tip)
	assert_true(item_tip.contains("Pall"), "and their units' traits: %s" % item_tip)
	_free(screen)


# --- capital_name everywhere a capital is named ---------------------------------------------------

func test_capital_shown_follows_the_seating() -> void:
	assert_eq(FactionData.capital_shown(CROWN, [CROWN, CLANS]), "Crownkeep")
	assert_eq(FactionData.capital_shown(CLANS, [WAKE, CLANS]), "Fangridge")
	assert_eq(FactionData.capital_shown(WAKE, [CROWN, WAKE]), "the Long Vigil")
	assert_eq(FactionData.capital_ground(WAKE, [CROWN, WAKE]), "Fangridge", "against the Crown they hold Fangridge")
	assert_eq(FactionData.capital_ground(WAKE, [WAKE, CLANS]), "Crownkeep", "against the Clans, Crownkeep")
	for pairing in [[CROWN, WAKE], [WAKE, CLANS]]:
		var state := GameState.create(5, pairing, {})
		for fid in pairing:
			var f := state.find_faction(fid)
			assert_eq(state.find_province(f.capital).name, FactionData.capital_shown(fid, pairing),
				"%s in %s: the screens name the capital as the game does" % [fid, pairing])


func test_each_seat_line_names_the_capital_as_the_game_will() -> void:
	var screen := _screen()
	screen.set_preview(true)
	screen.set_seats([CROWN, WAKE])
	assert_true(screen.faction_labels[0].text.begins_with("Plays in Vermilion. Capital Crownkeep,"), screen.faction_labels[0].text)
	var wake_line := screen.faction_labels[1].text
	assert_true(wake_line.begins_with("Plays in Cobalt. Capital the Long Vigil (at Fangridge), 45 gold to start."), wake_line)
	assert_true(wake_line.contains("Wick"), "their own rule in a line: %s" % wake_line)
	assert_true(wake_line.contains("with candlebeasts poured in Deep Wake"), "the candlebeasts after the rest: %s" % wake_line)
	assert_false(wake_line.contains("Wax Hounds"), "not listed as if recruited anywhere: %s" % wake_line)
	assert_true(screen.faction_labels[1].tooltip_text.contains("Capital the Long Vigil (at Fangridge)"), screen.faction_labels[1].tooltip_text)
	screen.set_seats([WAKE, CLANS])
	assert_true(screen.faction_labels[0].text.contains("Capital the Long Vigil (at Crownkeep)"), screen.faction_labels[0].text)
	assert_true(screen.faction_labels[1].text.contains("Capital Fangridge,"), screen.faction_labels[1].text)
	_free(screen)


# --- the build screen -----------------------------------------------------------------------------

func test_the_build_screen_builds_for_the_candlewake_on_their_own_capital() -> void:
	for pairing in [[WAKE, CROWN], [CLANS, WAKE]]:
		var screen := _screen()
		screen.set_preview(true)
		assert_true(screen.set_seats(pairing))
		screen.set_seat_kind(1, "human" if pairing[0] == WAKE else "computer")
		screen.set_seat_kind(2, "human" if pairing[1] == WAKE else "computer")
		var started := []
		screen.start_requested.connect(func(c: Dictionary): started.append(c))
		assert_true(screen.start(), "%s: Choose builds" % [pairing])
		var build := screen.build_screen
		assert_true(screen.build_screen_open(), "%s: the build screen opens" % [pairing])
		assert_eq(build.faction_id, WAKE, "the Candlewake build")
		assert_eq(build.step, BuildScreen.Step.BUILDING)
		assert_true(RulerRules.rulers_for(WAKE).has(build.ruler_id), "one of their rulers: %s" % build.ruler_id)
		var ground := FactionData.capital_ground(WAKE, pairing)
		var texts := PackedStringArray()
		for l in build.number_labels():
			texts.append((l as Label).text)
		var all := "\n".join(texts)
		assert_true(all.contains("from the Long Vigil"), "%s: income names the Long Vigil: %s" % [pairing, all])
		assert_false(all.contains(ground), "%s: never the map's name %s on this screen: %s" % [pairing, ground, all])
		assert_true(build.lock_in(), "%s: lock in" % [pairing])
		assert_eq(started.size(), 1, "%s: the game starts" % [pairing])
		var cfg: Dictionary = started[0]
		assert_true(cfg.builds.has(WAKE) and cfg.builds.has(pairing[0] if pairing[0] != WAKE else pairing[1]), "a build for each seat")
		var errors := []
		var state := GameState.create(int(cfg.seed), cfg.players, cfg, cfg.builds, errors)
		assert_eq(errors, [], "%s: the config starts a game" % [pairing])
		_free(screen)


# --- the title ------------------------------------------------------------------------------------

func test_the_title_flies_a_banner_for_each_faction_a_game_can_seat() -> void:
	var title := load(TITLE).instantiate() as TitleScreen
	title.store = SaveStore.new("user://test_cw7_title_saves")
	title._bind()
	assert_eq(title.banner_factions(), [CROWN, CLANS], "the preview off: the Crown and the Clans")
	assert_eq(title.get_node("KingdomBanner/KingdomCaption").text, "Aurel Crown")
	assert_eq(title.get_node("BeastsBanner/BeastsCaption").text, "Thornmane Clans")
	assert_true(title.get_node_or_null(TitleScreen.PREVIEW_BANNER) == null or not title.get_node(TitleScreen.PREVIEW_BANNER).visible,
		"no Candlewake banner")
	title.open_new_game()
	title.new_game_screen.set_preview(true)
	assert_eq(title.banner_factions(), [CROWN, CLANS, WAKE], "ticked: the Candlewake too")
	var banner := title.get_node(TitleScreen.PREVIEW_BANNER) as Control
	assert_true(banner.visible, "their banner hangs")
	assert_eq((banner.get_node("Caption") as Label).text, "Candlewake (preview)")
	assert_true(banner.tooltip_text.contains("Candlewake"), banner.tooltip_text)
	assert_eq(title.codex_factions(), [CROWN, CLANS, WAKE], "the title's codex lists their entries")
	title.new_game_screen.set_preview(false)
	assert_false(banner.visible, "cleared: gone again")
	assert_eq(title.codex_factions(), [CROWN, CLANS])
	_free(title)


func test_quick_start_follows_the_preview_box() -> void:
	var title := load(TITLE).instantiate() as TitleScreen
	title.store = SaveStore.new("user://test_cw7_title_saves")
	title._bind()
	assert_false(title.preview_on(), "off before the new game screen exists")
	title.open_new_game()
	title.new_game_screen.set_preview(true)
	assert_true(title.preview_on())
	var seen := {}
	for n in 40:
		var dice := RandomNumberGenerator.new()
		dice.seed = n
		for fid in title.quick_start_config(dice).players:
			seen[fid] = true
	assert_true(seen.has(WAKE), "with the box ticked Quick start can seat the Candlewake")
	title.new_game_screen.set_preview(false)
	for n in 40:
		var dice := RandomNumberGenerator.new()
		dice.seed = n
		assert_false(title.quick_start_config(dice).players.has(WAKE), "cleared, never")
	_free(title)


# --- the victory screen ---------------------------------------------------------------------------

func test_the_victory_screen_names_the_candlewake_and_the_long_vigil() -> void:
	var players := [WAKE, CROWN]
	var state := GameState.create(777, players, {})
	state.find_province("crownkeep").owner = WAKE
	var summary := VictoryCheck.summary(state, players, VictoryCheck.check(state, players), 14, 14, 9)
	var screen := VictoryScreen.new()
	screen.show_victory(summary, state, players, {CROWN: "normal"})
	assert_eq(screen.headline_label.text, "Candlewake wins")
	assert_eq(screen.capture_labels()[0].text, "Candlewake captured Crownkeep, the Aurel Crown capital.")
	assert_eq(screen.banner_box.get_child_count(), 1, "their banner (a pennant until their art lands)")
	_free(screen)
	var lost := GameState.create(777, players, {})
	lost.find_province("fangridge").owner = CROWN
	var summary2 := VictoryCheck.summary(lost, players, VictoryCheck.check(lost, players), 12, 12, 7)
	assert_true(String(summary2.text).contains("the Long Vigil, the Candlewake capital"), summary2.text)
	var screen2 := VictoryScreen.new()
	screen2.show_victory(summary2, lost, players)
	assert_eq(screen2.capture_labels()[0].text, "Aurel Crown captured the Long Vigil, the Candlewake capital.")
	screen2.show_victory(summary2, null, players)
	assert_eq(screen2.capture_labels()[0].text, "Aurel Crown captured the Long Vigil, the Candlewake capital.",
		"without a game the capital keeps its name")
	assert_true(screen2.province_labels()[0].text.begins_with("Candlewake: "), "named without a game too: %s" % screen2.province_labels()[0].text)
	_free(screen2)


## CW-7's lookups, brought over from cw-7-screens on 12-22: the Candlewake's mage and summons live in MagicData's PREVIEW_ tables, and the
## art asks which faction a unit is of before it looks for a picture.
func test_the_art_knows_the_candlewakes_mage_and_summons() -> void:
	for id in MagicData.PREVIEW_SUMMONS:
		assert_eq(Art.unit_faction(String(id)), "candlewake", String(id))
	assert_eq(Art.unit_faction(String(MagicData.PREVIEW_MAGES.candlewake.id)), "candlewake")
	assert_eq(Art.unit_faction(String(MagicData.MAGES.kingdom.id)), "kingdom", "the shipped ones as before")
