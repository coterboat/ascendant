extends "res://tests/test_case.gd"


func test_all_builds_and_forks() -> void:
	for preset in ["great_drive", "first_thunder", "bell_watch"]:
		var errors := []
		var s := GameState.create(41, ["kingdom", "stormherd"], {"paths": true},
				{"stormherd": RulerRules.preset_build(preset)}, errors)
		assert_eq(errors, [])
		assert_true(s != null)
		assert_eq(AscensionRules.branches_for("stormherd"), ["thunderborn", "floodborn"])


func test_weather_and_floodborn() -> void:
	var s := GameState.create(41, ["kingdom", "stormherd"], {"paths": true})
	var sides := [{"faction": "kingdom", "armies": [s.armies[0]]}, {"faction": "stormherd", "armies": [s.armies[1]]}]
	for flood in [false, true]:
		if flood:
			s.find_faction("stormherd").researched.append({"node": "herd_flood", "turn": 1})
		for defender in ["", "kingdom", "stormherd"]:
			var battle := AutoBattleResolver.fight(sides, {"state": s, "defender": defender}, SeededRNG.new(11), true)
			assert_eq(BattleLog.validate(battle.log), [])
			assert_eq(BattleLog.cross_check(battle.log, battle.result.report), [])
			var seen := 0
			for e in battle.log.events:
				if not e.has("attack") or not e.has("by"):
					continue
				var fighter: Dictionary = battle.log.fighters[int(e.by)]
				var regular := ["crooks", "thundersheep", "thunder_ram"].has(fighter.type)
				var active: bool = defender == "stormherd" if flood else defender == ""
				assert_eq(e.attack.parts.get("Breaking Weather", 0), 2 if regular and active else 0)
				if regular:
					seen += 1
			assert_true(seen > 0)


func test_free_capitals_are_stable_on_seat_swap() -> void:
	var pair := ["stormherd", "candlewake"]
	var capitals := FactionData.capitals_for(pair)
	assert_ne(capitals.stormherd, capitals.candlewake)
	pair.reverse()
	assert_eq(FactionData.capitals_for(pair), capitals)


func test_preview_picker_and_magic_guard() -> void:
	var screen: NewGameScreen = load("res://ui/new_game_screen.tscn").instantiate()
	Engine.get_main_loop().root.add_child(screen)
	screen.set_preview(true)
	screen.set_all_systems(false)
	assert_true(screen.set_seats(["stormherd", "candlewake"]))
	assert_true(screen.is_valid(), screen.error_text())
	screen.set_all_systems(true)
	assert_false(screen.is_valid())
	assert_true(screen.error_text().contains("Magic"))
	screen.free()
