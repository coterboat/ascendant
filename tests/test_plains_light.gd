extends "res://tests/test_case.gd"
## 12-31 (world3d/world_view.gd GRASS_TOP, ground_common.gdshaderinc held_grass).
## Plains in clear sight glared yellow, nobody's and the Candlewake's most of all: the sun's pass and the ambient pass added up to more
## green than a screen has, and red went on up to meet it. 1-1: the ground adds all its light in one pass now. This works it out as WorldView.sunlit does. A headless run draws
## nothing, so the picture itself is checked by eye (tools/shots/landmark_shots.gd --only=land --nofog).


func test_open_plains_keep_their_hue_under_the_sun() -> void:
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	map.set_state(GameState.new(7), "kingdom")
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	var wv = b.wv
	var bare: Color = wv.Terrain3D.GROUND[wv.Terrain3D.TERRAINS.find("plains")]
	var wax := bare.lerp(Color(0.86 * wv.WAX_TONE.x, 0.80 * wv.WAX_TONE.y, 0.67 * wv.WAX_TONE.z), 0.56)  # Deep Wake, as the shader mixes it
	assert_true(wv.sunlit(bare).g < 1.0, "full paint is under what the screen can show (%s)" % wv.sunlit(bare))
	var top: float = wv.gmat.get_shader_parameter("grass_top") if wv.gmat.get_shader_parameter("grass_top") != null else 1.0
	var owners := {"nobody": Color.WHITE, "the gold seat": UiPalette.PLAYER_COLORS[2], "the sky seat": UiPalette.PLAYER_COLORS[3]}
	for who in owners:
		var tint := Color.WHITE.lerp(((owners[who] as Color) * 1.25).clamp(), 0.3)  # the owner's tint, as the shader lays it on
		var grass: Color = wv.sunlit(wv.held_grass(bare * tint, 0.0, top))
		assert_true(grass.g <= 1.0 and grass.g > 0.8, "%s: green is bright and not cut off (%.2f)" % [who, grass.g])
		assert_true(grass.g - grass.r > 0.12, "%s: grass is green, not yellow (red %.2f, green %.2f)" % [who, grass.r, grass.g])
		var wax_tint := Color.WHITE.lerp(((owners[who] as Color) * 1.25).clamp(), 0.3 * (1.0 - 0.85 * 0.56))  # wax takes less of it, as in the shader
		var waxed: Color = wv.sunlit(wv.held_grass(wax * wax_tint, 0.56, top))
		assert_true(maxf(waxed.r, waxed.g) <= 1.02 and waxed.b > 0.4, "%s: wax is not cut off (%s)" % [who, waxed])
	var wood: Color = wv.sunlit(Color(0.86 * wv.WAX_TONE.x, 0.80 * wv.WAX_TONE.y, 0.67 * wv.WAX_TONE.z))
	assert_true(wood.r >= wood.b, "wax itself is warm, never blue: a blue seat's waxed woods turned blue on 1-1 (%s)" % wood)
	var src := FileAccess.get_file_as_string("res://world3d/shaders/ground_common.gdshaderinc")
	var held := src.find("held_grass(col, waxed)")
	assert_true(held > src.find("col *= tint;") and held < src.find("float band = 1.0 - smoothstep(px * 4.2"), "the shader holds the tinted land, under every band and mark")
	assert_true(src.contains("grass = 0.0; // a veil"), "and leaves veiled land as it is")
	assert_true(wv.sunlit(bare * wv.MEADOW_TONE).g < 0.95, "meadows are painted light enough to stay green and dark enough to keep their grain")
	assert_eq(wv.gmat.get_shader_parameter("meadow_tone"), wv.MEADOW_TONE)
	var hills: Color = wv.Terrain3D.GROUND[wv.Terrain3D.TERRAINS.find("hills")]
	assert_true(wv.sunlit(hills * wv.HILL_TONE).r < 0.85, "dry hills too (%s)" % wv.sunlit(hills * wv.HILL_TONE))
	assert_true(wv.sunlit(wv.Terrain3D.ROAD_COL * wv.ROAD_TONE).r < 1.0, "and roads (%s)" % wv.sunlit(wv.Terrain3D.ROAD_COL * wv.ROAD_TONE))
	var rock := Color(0.77, 0.73, 0.69)
	assert_eq(wv.held_grass(rock, 0.0, top), rock, "rock keeps its look")
	wv.set_look("painted")
	assert_eq(wv.gmat.get_shader_parameter("meadow_tone"), 1.0)
	assert_eq(wv.gmat.get_shader_parameter("grass_top"), 1.0, "the painted look has a tonemap of its own")
	map.free()


func test_the_coast_the_ground_is_drawn_by_is_a_distance() -> void:
	# 1-1: noise in it painted the selection and the seats' bands in blotches far inland
	var terrain := load("res://world3d/terrain3d.gd")
	var t = terrain.build()
	var d: Image = t.data_image
	for id in t.ids:
		var c: Vector2 = t.centres[t.ids.find(id)]
		var k: int = t._k(c)
		assert_true(d.get_pixel(k % t.w, k / t.w).g8 >= 128 + 2 * 30, "%s's middle is far from the sea as drawn" % id)
	var wrong := 0
	for y in range(8, t.h - 8, 5):
		for x in range(8, t.w - 8, 5):
			var k: int = y * t.w + x
			if t.idx[k] == 255 or d.get_pixel(x, y).g8 > 128 + 2 * 10:
				continue
			var sea := false
			for dy in range(-6, 7):
				for dx in range(-6, 7):
					sea = sea or t.idx[k + dy * t.w + dx] == 255
			wrong += 0 if sea else 1
	assert_eq(wrong, 0, "no land away from the sea is drawn as shore")
