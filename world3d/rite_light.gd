## 12-23 (RiteRules, docs/cloud-run-1223-ending.md): the pillar of light on the place an Ascension runs at, seen from the whole map. Its colour
## is the ending that people wants, never a player's colour (design/lore: "the sky tints toward the leading ending"): noon gold, the
## Clans' night, the Candlewake's candle-violet. It widens as the end comes nearer. Drawn in code: two crossed sheets and one shader. Cosmetic.
extends Node3D

const SHADER := preload("res://world3d/shaders/rite_light.gdshader")
const TINTS := {"kingdom": Color("#FFD36A"), "beasts": Color("#6FA8FF"), "candlewake": Color("#C79BFF")}
## The same, deep enough to stand on bright land: the light and the circle.
const DEEP := {"kingdom": Color("#FF9A1A"), "beasts": Color("#2456F0"), "candlewake": Color("#7A2FE0")}
const PLAIN := Color("#FFE7B0")
const DISC_SHADER := preload("res://world3d/shaders/rite_disc.gdshader")
const DISC := [70.0, 130.0]  # the circle on the ground, across, at the start and in the last turn
const HEIGHT := 170.0
const WIDE := [18.0, 34.0]  # at the start, and in the last turn

var shown := {}  # province id -> {"faction", "left"} as last drawn (tests)
var _sig := []


func sync(terrain, state: GameState, reduced: bool) -> void:
	var now := {}
	for fid in RiteRules.running(state):
		now[String(RiteRules.rite_of(state, fid).province)] = {"faction": String(fid), "left": RiteRules.turns_left(state, fid)}
	var sig := [now, reduced]
	if sig == _sig:
		return
	_sig = sig
	shown = now
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	for pid in now:
		var turns := float(maxi(1, RiteRules.turns_of(state, String(now[pid].faction)) - 1))
		var near := 1.0 - clampf((int(now[pid].left) - 1) / turns, 0.0, 1.0)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("tint", DEEP.get(now[pid].faction, PLAIN))
		mat.set_shader_parameter("strength", lerpf(0.75, 1.0, near))
		mat.set_shader_parameter("sway", 0.0 if reduced else 1.0)
		var wide := lerpf(WIDE[0], WIDE[1], near)
		var at: Vector3 = terrain.ground_at(terrain.centre_of(pid))
		var disc := QuadMesh.new()  # on the ground: the circle where the day is being settled, wider every turn
		disc.size = Vector2.ONE * lerpf(DISC[0], DISC[1], near)
		disc.orientation = PlaneMesh.FACE_Y
		var dm := ShaderMaterial.new()
		dm.shader = DISC_SHADER
		dm.set_shader_parameter("tint", DEEP.get(now[pid].faction, PLAIN))
		dm.set_shader_parameter("strength", lerpf(0.7, 1.0, near))
		dm.set_shader_parameter("sway", 0.0 if reduced else 1.0)
		var di := MeshInstance3D.new()
		di.name = "Disc_%s" % String(pid).validate_node_name()
		di.mesh = disc
		di.material_override = dm
		di.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		di.position = at + Vector3(0, 5.0, 0)
		add_child(di)
		for turn in 2:
			var quad := QuadMesh.new()
			quad.size = Vector2(wide, HEIGHT)
			var mi := MeshInstance3D.new()
			mi.name = "Light_%s_%d" % [String(pid).validate_node_name(), turn]
			mi.mesh = quad
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = at + Vector3(0, HEIGHT * 0.5 - 1.0, 0)
			mi.rotation.y = PI * 0.5 * turn + PI * 0.25
			add_child(mi)
