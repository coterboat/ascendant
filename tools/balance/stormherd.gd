extends SceneTree
## Same seeds in each column, same armies. Only the defender changes.
func _initialize() -> void:
	for foe in ["kingdom", "beasts", "candlewake"]:
		var s := GameState.create(41, [foe, "stormherd"])
		var sides := [{"faction": foe, "armies": [s.armies[0]]}, {"faction": "stormherd", "armies": [s.armies[1]]}]
		for defender in [foe, "", "stormherd"]:
			var wins := 0
			for i in 200:
				var r := AutoBattleResolver.fight(sides, {"state": s, "defender": defender}, SeededRNG.new(i))
				if r.result.report.winner == "stormherd":
					wins += 1
			print(foe, " defender=", defender, " wins=", wins, "/200")
	quit()
