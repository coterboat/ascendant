// 12-23 (RiteRules, docs/cloud-run-1223-ending.md): the light that stands on a Noonmark while a ruler ascends there: two crossed sheets,
// bright at the ground and gone at the top, soft at their sides, with a slow climb in it (still when motion is reduced).
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform float strength = 0.8;
uniform float sway = 1.0;

void fragment() {
	float side = 1.0 - smoothstep(0.0, 0.5, abs(UV.x - 0.5));
	float up = 1.0 - UV.y;
	float climb = 0.82 + 0.18 * sin((up * 9.0 - TIME * 1.1 * sway) * 3.14159);
	ALBEDO = tint.rgb;
	ALPHA = clamp(pow(side, 1.8) * pow(1.0 - up, 1.25) * climb * strength, 0.0, 1.0);
}
