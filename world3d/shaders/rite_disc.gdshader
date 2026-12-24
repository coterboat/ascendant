// 12-23 (RiteRules): the circle of light on the ground under an Ascension: a bright rim, slow rays inside it, and the land showing through.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled, depth_test_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform float strength = 0.7;
uniform float sway = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rim = smoothstep(0.80, 0.90, r) * (1.0 - smoothstep(0.93, 1.0, r));
	float rays = (0.5 + 0.5 * cos(a * 12.0 + TIME * 0.25 * sway)) * smoothstep(0.12, 0.45, r) * (1.0 - smoothstep(0.55, 0.86, r));
	float core = 1.0 - smoothstep(0.0, 0.35, r);
	ALBEDO = tint.rgb;
	ALPHA = clamp((rim * 0.9 + rays * 0.28 + core * 0.5) * strength, 0.0, 1.0);
}
