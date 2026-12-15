extends "res://tests/test_case.gd"
## Newcomer round 4 (t01_battle_framing): turn 1's battle opened with a side's musician and standard bearer half off the screen's edge,
## and a big figure past the framing, until F. The whole-battle framing (BattleStage3D._points) left out the extras (standard bearers
## and musicians) and measured every fighter by its type's plain model at a single point, not by the figure drawn (its transformed
## variant, its width). Now every figure on the field, extras included, is inside the band the screen leaves clear when a battle opens,
## feet, head and flanks, on the round's own turn-1 battle and every stored fixture; and F frames it the same way.

const Watch := preload("res://ui/battle/battle_watch.gd")
const Fx := preload("res://tests/battle_playback_fixtures.gd")
const Cam := preload("res://world3d/battle_camera.gd")


func _inside(s: BattleStage3D, name: String) -> void:
	var band := s._band().grow(4.0)
	for i in s.figures.figs.size():
		var f: Dictionary = s.figures.figs[i]
		var home: Vector2 = f["home"]
		var y := float(f["y"])
		var h := float(f["h"])
		var r := maxf(float(f["w"]), float(f["len"])) * 0.5
		var pts := [Vector3(home.x, y, home.y), Vector3(home.x, y + h, home.y)]
		for d in [Vector2(r, 0.0), Vector2(-r, 0.0), Vector2(0.0, r), Vector2(0.0, -r)]:
			pts.append(Vector3(home.x + d.x, y + h * 0.5, home.y + d.y))
		for p in pts:
			var v := Cam.project(s.wv.rig, s._view, p)
			assert_true(band.has_point(v), "%s: figure %d (%s%s) is whole inside the band at the start (%s, band %s)" % [name, i, f["type"],
				", an extra" if i >= s.figures.n_fighters else "", v, band])


func test_the_turn_one_battle_opens_with_everyone_framed_whole() -> void:
	Board3D.terrain_now()
	var fx := Watch.load_fixture("newcomer4_ironspike")
	assert_false(fx.is_empty(), "the round's turn-1 battle loads")
	var s := BattleStage3D.new()
	assert_eq(s.show_battle(fx.log, fx.report), "", "it plays")
	assert_true(s.figures.figs.size() > s.figures.n_fighters, "it has standard bearers and musicians")
	_inside(s, "Ironspike")
	var opened: Dictionary = s.rig.duplicate()
	s.reframe()
	assert_eq(s.goal, opened, "F frames it exactly as it opened")
	s.free()


func test_every_stored_battle_opens_with_its_extras_in_view() -> void:
	Board3D.terrain_now()
	var s := BattleStage3D.new()
	for name in ["king_falls_wins", "starting_plains", "forest_fort", "newcomer4_storm"]:
		var fx := Fx.battle(name) if name != "newcomer4_storm" else Watch.load_fixture(name)
		assert_eq(s.show_battle(fx.log, fx.report), "", "%s plays" % name)
		_inside(s, name)
	s.free()
