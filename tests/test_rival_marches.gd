extends "res://tests/test_case.gd"
## Playtest note 11 (12-22, the owner): "I also cannot see enemy armies walk, or march. I can only see mine ... I had a fort. I saw the
## army next to me, in the adjoining region. I moved all my units out of the fort, and then I lost all vision of the enemy army marching
## into the fort. I didn't see any animation on my screen." His case, staged: the Crown holds a fort at Westwatch and sees the Clans at
## Stonegate; the Crown marches out, the Clans march in. What the seat is told (the report, the playback's plan) and what the board
## draws for it (an arrow for every march of the plan, the frame on the province that changes hands).

const Playback := preload("res://world3d/playback.gd")
const MAP_SCENE := "res://ui/map_screen.tscn"


## {"before", "after", "events" (the Crown's own report), "view_before", "view_after"} for his case, with fog or without.
func _case(fog: bool) -> Dictionary:
	var s := GameState.with_sieges(9001, {}, {"rulers": true})
	if fog:
		s.setup_fog([])
	var ww := s.find_province("westwatch")
	ww.owner = "kingdom"
	ww.fort_level = 1
	ww.has_fort = true
	ww.walls = SiegeRules.walls_max(1)
	var mine: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	mine.location = "westwatch"
	var foe: Army = s.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	foe.location = "stonegate"
	s.find_province("stonegate").owner = "beasts"
	var orders := {"kingdom": [MoveOrder.new(mine.id, "crownkeep")], "beasts": [MoveOrder.new(foe.id, "westwatch")]}
	var memory := FogRules.new_memory(s, "kingdom") if fog else {}
	var intel := FogRules.new_intel(s, "kingdom") if fog else {}
	var res: Dictionary = TurnResolver.resolve(s, orders, TurnResolver.seed_for_turn(s))
	var after: GameState = res["new_state"]
	if not fog:
		return {"before": s, "after": after, "events": res["events"], "view_before": s, "view_after": after, "mine": mine.id}
	var t := FogRules.turn_for(res["events"], "kingdom", s, after, memory, intel)
	return {"before": s, "after": after, "events": t.events, "view_before": t.view_before, "view_after": t.view_after, "mine": mine.id}


func test_the_seat_is_told_of_the_march_and_of_the_fort_it_lost() -> void:
	for fog in [false, true]:
		var c := _case(fog)
		assert_eq(c.after.find_province("westwatch").owner, "beasts", "fog %s: the Clans took the fort the Crown left" % fog)
		var lost: Array = c.events.filter(func(e): return String(e.get("type", "")) == "captured" and e.get("provinces", []).has("westwatch"))
		assert_eq(lost.size(), 1, "fog %s: the Crown's report has the capture" % fog)
		var line := TurnReportText.line(lost[0], c.events, c.view_after, "kingdom", c.view_before)
		assert_true(line.contains("Westwatch") and line.contains("Thornmane") and line.contains("marched in"), "fog %s: in words, with who walked in: %s" % [fog, line])
		var plan := Playback.plan(c.view_before, c.events, c.view_after)
		var theirs: Array = plan.marches.filter(func(m): return String(m.owner) == "beasts")
		assert_eq(theirs.size(), 1, "fog %s: the playback has the Clans' march" % fog)
		assert_eq(theirs[0].hops, ["stonegate", "westwatch"], "from where the Crown saw them, into the fort")
		assert_false(bool(theirs[0].to_border), "the whole way: the Crown sees where it ends")
		assert_true(plan.captures.any(func(k): return String(k.province) == "westwatch" and String(k.owner) == "beasts"), "and the capture")


func test_a_march_from_land_the_seat_could_not_see_is_not_shown() -> void:
	# the fog rule as it stands (FogRules.filter_events): a rival's march is shown when the province it LEFT was in the seat's sight as the
	# turn began. One that starts under the veil is never drawn, whatever it walks into: its arrival is a new sighting.
	var s := GameState.with_sieges(9001, {}, {"rulers": true})
	s.setup_fog([])
	var foe: Army = s.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	var from := foe.location
	assert_eq(String(FogRules.sight(s, "kingdom").get(from, FogRules.VEILED)), FogRules.VEILED, "the Clans' capital is under the Crown's veil")
	var to := String(s.find_province(from).neighbors[0])
	var res: Dictionary = TurnResolver.resolve(s, {"kingdom": [], "beasts": [MoveOrder.new(foe.id, to)]}, TurnResolver.seed_for_turn(s))
	var t := FogRules.turn_for(res["events"], "kingdom", s, res["new_state"], FogRules.new_memory(s, "kingdom"), FogRules.new_intel(s, "kingdom"))
	var plan := Playback.plan(t.view_before, t.events, t.view_after)
	assert_true(plan.marches.filter(func(m): return String(m.owner) == "beasts").is_empty(), "no march of theirs is in the Crown's playback")
	assert_false(JSON.stringify(t.events).contains(foe.id), "and the report never names that army")


func _board(c: Dictionary) -> Board3D:
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(c.view_after, "kingdom")
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	return b


func test_the_board_draws_an_arrow_for_every_march_of_the_playback() -> void:
	for fog in [false, true]:
		var c := _case(fog)
		var b := _board(c)
		var ov: Control = b.overlay
		assert_eq(ov.play_march_arrows(), [], "fog %s: no arrows of a playback outside one" % fog)
		assert_true(b.play_turn(c.view_before, c.events, c.view_after), "the turn plays")
		var arrows: Array = ov.play_march_arrows()
		var theirs: Array = arrows.filter(func(a): return String(a.owner) == "beasts")
		var ours: Array = arrows.filter(func(a): return String(a.owner) == "kingdom")
		assert_eq(theirs.size(), 1, "fog %s: the rival's march has its arrow while the Movement phase plays" % fog)
		assert_eq([String(theirs[0].from), String(theirs[0].to)], ["stonegate", "westwatch"], "from Stonegate into Westwatch")
		assert_true((theirs[0].points as PackedVector2Array).size() >= 2, "with a line to draw")
		assert_eq(ours.size(), 1, "and the viewer's own march has one too")
		b.skip_playback()
		assert_eq(ov.play_march_arrows(), [], "none once the playback is over")
		b.map.free()


func test_the_frame_holds_the_province_the_viewer_lost() -> void:
	var c := _case(false)
	var b := _board(c)
	var plan := Playback.plan(c.view_before, c.events, c.view_after)
	var t = b.wv.terrain
	var reach := func(p: Dictionary, before: GameState) -> Dictionary:
		b._frame_action(p, before)
		return b._action_goal.duplicate()
	var with_capture: Dictionary = reach.call(plan, c.view_before)
	var bare := plan.duplicate(true)
	bare.captures = []
	bare.marches = bare.marches.filter(func(m): return String(m.owner) == "kingdom")
	var own_only: Dictionary = reach.call(bare, c.view_before)
	assert_false(with_capture.is_empty(), "the turn has a frame")
	assert_ne(var_to_str(with_capture), var_to_str(own_only), "a lost province and the column walking into it widen the frame beyond the viewer's own march")
	# a rival taking someone else's land is not the viewer's action
	var far := plan.duplicate(true)
	far.captures = [{"province": "fangridge", "owner": "beasts", "battle": -1, "kind": "captured", "rebuilt": false}]
	far.marches = far.marches.filter(func(m): return String(m.owner) == "kingdom")
	assert_eq(var_to_str(reach.call(far, c.view_before)), var_to_str(own_only), "a change of hands that is neither the viewer's loss nor its gain leaves the frame alone")
	assert_true(t.index_of("westwatch") >= 0, "")
	b.map.free()


## The director's call (12-23): a rival that walks out of the dark into land the seat sees is shown arriving. It is marked where it
## arrives, with its size as the seat sees it, and with no direction: where it came from stays hidden, whichever way it came.
func test_an_arrival_out_of_the_dark_is_marked_where_it_lands_and_never_where_it_came_from() -> void:
	var s := GameState.with_sieges(9001, {}, {"rulers": true})
	s.setup_fog([])
	var foe: Army = s.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	var sight := FogRules.sight(s, "kingdom")
	# walk the Clans' army, under the veil, to a province next to one the Crown can see into
	var from := ""
	var to := ""
	for p in s.provinces:
		if String(sight.get(p.id, FogRules.VEILED)) != FogRules.VEILED or p.owner == "kingdom":
			continue
		for n in p.neighbors:
			if String(sight.get(String(n), FogRules.VEILED)) != FogRules.VEILED and s.find_province(String(n)).owner != "kingdom" \
					and not s.armies.any(func(a): return a.location == String(n)):
				from = p.id
				to = String(n)
		if not from.is_empty():
			break
	assert_false(from.is_empty(), "the map has a veiled province next to one the Crown glimpses")
	if from.is_empty():
		return
	foe.location = from
	s.find_province(from).owner = "beasts"
	var res: Dictionary = TurnResolver.resolve(s, {"kingdom": [], "beasts": [MoveOrder.new(foe.id, to)]}, TurnResolver.seed_for_turn(s))
	var t := FogRules.turn_for(res["events"], "kingdom", s, res["new_state"], FogRules.new_memory(s, "kingdom"), FogRules.new_intel(s, "kingdom"))
	var plan := Playback.plan(t.view_before, t.events, t.view_after)
	assert_true(plan.marches.filter(func(m): return String(m.owner) == "beasts").is_empty(), "the fog rule is unchanged: no march of theirs, it left from under the veil")
	var b := _board({"view_after": t.view_after})
	assert_true(b.play_turn(t.view_before, t.events, t.view_after), "the turn plays")
	var arrows: Array = b.overlay.play_march_arrows().filter(func(a): return String(a.owner) == "beasts")
	assert_eq(arrows.size(), 1, "the arrival is marked")
	if arrows.size() == 1:
		assert_true(bool(arrows[0].arrival) and String(arrows[0].to) == to, "at the province it turned up in")
		assert_eq(String(arrows[0].from), "", "with no origin")
		assert_false(String(arrows[0].size).is_empty(), "and its size as the seat sees it (%s)" % String(arrows[0].size))
		var pts: PackedVector2Array = arrows[0].points
		assert_true(is_equal_approx(pts[0].x, pts[1].x) and pts[0].y < pts[1].y, "an arrow straight down onto the province: no direction of approach")
		assert_false(JSON.stringify(arrows).contains(from), "the province it left is nowhere in what the board draws")
	b.skip_playback()
	b.map.free()


## The director (12-23): "move the caption, not the action". The phase caption steps aside from a march arrow that would pass under it,
## by the least it must, stays inside the frame, and does not move when it is clear.
func test_the_caption_steps_off_a_march_arrow_and_stays_when_clear() -> void:
	var Overlay = load("res://world3d/board_overlay.gd")
	var rect := Rect2(500, 120, 200, 50)
	var clear := [PackedVector2Array([Vector2(100, 400), Vector2(900, 420)])]
	assert_eq(Overlay.caption_shift(rect, clear, 0.0, 1200.0), 0.0, "an arrow elsewhere leaves it where the Table put it")
	assert_eq(Overlay.caption_shift(rect, [], 0.0, 1200.0), 0.0)
	var under := [PackedVector2Array([Vector2(560, 60), Vector2(560, 300)])]  # straight down through the caption's left part
	var dx: float = Overlay.caption_shift(rect, under, 0.0, 1200.0)
	assert_true(dx != 0.0, "an arrow under it moves it")
	var moved := Rect2(rect.position + Vector2(dx, 0), rect.size)
	assert_false(moved.grow(8.0).has_point(Vector2(560, 140)), "off the arrow")
	assert_true(absf(dx) <= 3 * Overlay.CAPTION_STEP, "by the least it must (%.0f)" % dx)
	assert_true(moved.position.x >= 0.0 and moved.end.x <= 1200.0, "inside the frame")
	assert_eq(moved.position.y, rect.position.y, "only sideways")
	# nowhere to go: it stays put rather than leave the frame
	assert_eq(Overlay.caption_shift(rect, under, 490.0, 710.0), 0.0)
