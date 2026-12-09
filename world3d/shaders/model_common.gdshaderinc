// Models (figures, fortresses, trees, houses) for both looks. Colour comes from the vertex colours
// (linear) times an optional texture (the probe's GLBs). Player identity is drawn in code:
//   * a vertex colour with alpha 0 is a "team" part (a figure's base, a banner) painted in the
//     player's colour: the uniform `team`, or each instance's custom data in a MultiMesh;
//   * `key_hue` repaints one hue range of a texture in the player's colour (the Ludo fortress's
//     blue roofs), keeping its light and shade.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool use_tex = false;
uniform vec3 team : source_color = vec3(0.847, 0.263, 0.173);
uniform bool instanced_team = false;
uniform float key_hue = -1.0;
uniform float key_width = 0.06;
uniform float tint = 1.0;   // a whole-model brightness (a stage's sunlit stone vs the shade)
uniform vec3 stone_tint : source_color = vec3(1.0); // a kit variant's stone (multiplies the texture, not the keyed roofs)
uniform float fade = 1.0;
// M3b, the battle stage: the fallen are drawn desaturated (0 off; 0.3 for a fallen figure's material), and a
// struck figure takes a short red tint, carried by its instance's custom data alpha (1 = none; the board's
// figures and props always write 1).
uniform float desat = 0.0;
varying float v_hurt;
// M3a.2: pale, near-neutral stone in a building (a texture's walls, or a primitive's vertex colours)
// is pulled down toward a warm grey, so Look A's bright sun doesn't blow it out or tint it pink. Only
// low-saturation texels move; roofs, timber, gold and grass keep their colour. 0 for figures.
uniform float stone_grade = 0.0;
uniform vec3 stone_grey = vec3(1.10, 1.0, 0.82); // the warm grey's balance (luminance 1)
uniform float grade_knee = 0.10; // linear luminance where the pull starts
uniform float grade_keep = 0.34; // how much of the luminance above the knee stays
// M3a.2: the fortress close-up's see-through walls. On the camera's side of the plane (xyz its normal,
// w its offset) and above cut_y, a wall is drawn as a sparse dither (a ghost of itself) and casts no
// shadow, so the gate side's walls never hide or darken the muster yard.
uniform vec4 cut_plane = vec4(0.0);
uniform float cut_y = 0.0;
varying vec3 v_world;

bool cut_away() {
	return dot(cut_plane.xyz, cut_plane.xyz) > 0.25 && dot(cut_plane.xyz, v_world) > cut_plane.w && v_world.y > cut_y;
}

// The ghost wall's dither: one pixel in three on a diagonal screen pattern is kept.
bool ghost_drop(vec2 frag) {
	ivec2 q = ivec2(frag);
	return (q.x + q.y * 2) % 3 != 0;
}

varying vec3 v_team;
varying float v_mask;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

// (each shader's vertex() sets v_team: instanced_team ? INSTANCE_CUSTOM.rgb : team)

// Pale near-neutral colour -> a warm grey of compressed luminance (stone_grade), linear in and out.
vec3 grade_stone(vec3 c) {
	if (stone_grade <= 0.0) {
		return c;
	}
	vec3 hsv = rgb2hsv(c);
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float neutral = 1.0 - smoothstep(0.16, 0.34, hsv.y);
	float l2 = lum > grade_knee ? grade_knee + (lum - grade_knee) * grade_keep : lum;
	return mix(c, l2 * stone_grey, neutral * stone_grade);
}

// MVP-3 (#177), fog of war on the woods: the ground out of sight is veiled (ground_common.gdshaderinc), and a bright forest canopy
// on top of it competed with the veil. prop_fog is 1 on the woods', rocks' and cottages' materials of a fog game
// (WorldView.set_vision), 0 everywhere else, and then this is one branch and no fetch. The sight level is the province's own
// vision texel under the instance (the ground's data_n names the province), so the canopy takes the same look as the ground it
// stands on.
// UX-2: that look is Vision.look's (the same four, prop_look_* being look_* of the ground, indexed by the texel / 85): a glimpsed
// wood is a step darker, one out of sight two steps toward sepia, one never seen is drawn mostly in the flat parchment's tone.
// (The mist and the hatch are the ground's own; a prop keeps its shape and its shade.)
uniform float prop_fog = 0.0;
uniform sampler2D prop_data_n : filter_nearest, repeat_disable; // the ground's data_n: r province index (255 sea)
uniform sampler2D prop_vision : filter_nearest, repeat_disable; // the ground's vision_tex: Vision.WIDTH x 1 R8
uniform vec2 prop_origin = vec2(-100.0, -100.0);
uniform vec2 prop_extent = vec2(1200.0, 800.0);
uniform vec4 prop_look_tone[4];
uniform vec4 prop_look_lift[4];

vec3 fog_prop(vec3 c) {
	if (prop_fog < 0.5) {
		return c;
	}
	float id = floor(texture(prop_data_n, (v_world.xz - prop_origin) / prop_extent).r * 255.0 + 0.5);
	if (id > 254.5) {
		return c;
	}
	float v = texture(prop_vision, vec2((id + 0.5) / float(textureSize(prop_vision, 0).x), 0.5)).r;
	int li = int(floor(v * 3.0 + 0.5));
	if (li >= 3) {
		return c;
	}
	vec4 tone = prop_look_tone[li];
	vec4 lift = prop_look_lift[li];
	vec3 s = pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); // the look's sum is the ground's, which works in sRGB
	float luma0 = dot(s, vec3(0.299, 0.587, 0.114));
	vec3 lc = mix(s, vec3(luma0), lift.y);
	lc = mix(lc, tone.rgb, tone.a);
	lc *= luma0 * lift.x / max(dot(lc, vec3(0.299, 0.587, 0.114)), 0.02);
	lc = mix(tone.rgb, lc, 0.15 + 0.85 * lift.z);
	return pow(clamp(lc, 0.0, 1.0), vec3(2.2));
}

// UX-7 (design/UX_WAR_TABLE.md 4.0), a map lens on the woods, rocks and cottages: under a lens the ground is muted to the lens's mood,
// and a bright canopy on top of it would compete with the lens's colours as it once did with the veil. prop_lens_mode is the ground's
// lens_mode on the props' materials (WorldView.set_lens), 0 everywhere else, and then this is one branch and no fetch. The woods are
// muted as the ground is (drained, pulled to the mood's tone, darkened), and a wash (Owner) or an owner glow (Making) tints them a little,
// so a province reads as one piece. prop_lens is the ground's lens_tex (row 0: the tint and its strength).
uniform int prop_lens_mode = 0;
uniform sampler2D prop_lens : filter_nearest, repeat_disable;
uniform vec4 prop_lens_mood = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec3 prop_lens_tone = vec3(0.5, 0.5, 0.5);

vec3 lens_prop(vec3 c) {
	if (prop_lens_mode <= 0) {
		return c;
	}
	float id = floor(texture(prop_data_n, (v_world.xz - prop_origin) / prop_extent).r * 255.0 + 0.5);
	if (id > 254.5) {
		return c;
	}
	vec4 la = texture(prop_lens, vec2((id + 0.5) / float(textureSize(prop_lens, 0).x), 0.25));
	vec3 s = pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); // the ground's sum works in sRGB
	vec3 w = vec3(0.299, 0.587, 0.114);
	float l0 = dot(s, w);
	vec3 m = mix(s, vec3(l0), prop_lens_mood.x);
	m = mix(m, prop_lens_tone * (l0 / max(dot(prop_lens_tone, w), 0.02)), prop_lens_mood.z);
	m *= prop_lens_mood.y;
	float k = (prop_lens_mode == 1 || prop_lens_mode == 5) ? 0.3 : 0.12;
	m = mix(m, la.rgb * (dot(m, w) / max(dot(la.rgb, w), 0.02)), k * la.a);
	return pow(clamp(m, 0.0, 1.0), vec3(2.2));
}

// CW-8 (#259, design/CANDLEWAKE.md §3.5): the buildings melt in step with the Wake. prop_melts is 1 on the buildings' materials while
// the quality ladder draws the melt (WorldView.set_wake), 0 everywhere else, and then this is one branch and no fetch. prop_wake is the
// ground's wake texture (b: the melt, which a cold wake keeps), read under the instance's foot, so a building melts with its province:
// its roofline sags and its walls pool outward a little about its base (melt_pivot, its mesh's base centre, and melt_h its height, in
// the mesh's own units), and its colours go to tallow at their own lightness (so a door stays dark); on the ladder's top rungs
// (prop_drips) paler wax runs down its walls from the roofline. outline.gdshader melts its ink the same way.
uniform float prop_melts = 0.0;
uniform float prop_drips = 0.0;
uniform sampler2D prop_wake : filter_nearest, repeat_disable;
uniform vec3 melt_pivot = vec3(0.0);
uniform float melt_h = 1.0;
varying float v_melt;
varying vec3 v_mloc; // the vertex in the mesh's own space, before the melt (where the drips hang)

float wake_melt(vec3 foot) {
	if (prop_melts < 0.5) {
		return 0.0;
	}
	float id = floor(textureLod(prop_data_n, (foot.xz - prop_origin) / prop_extent, 0.0).r * 255.0 + 0.5);
	if (id > 254.5) {
		return 0.0;
	}
	return textureLod(prop_wake, vec2((id + 0.5) / float(textureSize(prop_wake, 0).x), 0.5), 0.0).b;
}

vec3 melted(vec3 v, float melt) {
	vec3 p = v - melt_pivot;
	p.xz *= 1.0 + melt * 0.07;
	p.y *= 1.0 - melt * 0.22;
	return p + melt_pivot;
}

// thin runs of wax hanging from the roofline, each column its own length (a hash of the column: cosmetic), longer as it melts
float wax_drips(vec3 p, float melt) {
	if (prop_drips < 0.5 || melt <= 0.0) {
		return 0.0;
	}
	float h = max(melt_h, 0.001);
	float down = 1.0 - clamp((p.y - melt_pivot.y) / h, 0.0, 1.0); // 0 at the roofline, 1 at the foot
	float u = ((p.x - melt_pivot.x) + (p.z - melt_pivot.z)) / h * 16.0;
	float run = (0.1 + 0.32 * fract(sin(floor(u) * 12.9898) * 43758.5453)) * melt;
	float thin = 1.0 - smoothstep(0.14, 0.24, abs(fract(u) - 0.5));
	return thin * (1.0 - smoothstep(run * 0.75, run, down));
}

vec3 wax_albedo(vec3 c) {
	if (v_melt <= 0.0) {
		return c;
	}
	vec3 lw = vec3(0.2126, 0.7152, 0.0722);
	vec3 tallow = vec3(1.0, 0.86, 0.6);
	vec3 wax = tallow * (dot(c, lw) * 1.08 / dot(tallow, lw));
	vec3 w = mix(c, wax, v_melt * 0.6);
	return mix(w, min(wax * 1.5 + 0.04, vec3(1.0)), wax_drips(v_mloc, v_melt) * 0.8);
}

vec3 model_albedo(vec4 vcol, vec2 uv) {
	vec3 c = vcol.rgb;
	if (use_tex) {
		vec3 t = texture(albedo_tex, uv).rgb;
		vec3 raw = t;
		t = grade_stone(t);
		t *= stone_tint;
		if (key_hue >= 0.0) {
			vec3 hsv = rgb2hsv(raw);
			float dh = abs(hsv.x - key_hue);
			dh = min(dh, 1.0 - dh);
			float key = (1.0 - smoothstep(key_width, key_width * 1.8, dh)) * smoothstep(0.30, 0.45, hsv.y) * smoothstep(0.05, 0.12, hsv.z);
			float l = dot(raw, vec3(0.2126, 0.7152, 0.0722));
			float tl = max(dot(v_team, vec3(0.2126, 0.7152, 0.0722)), 0.02);
			t = mix(t, clamp(v_team * (l / tl) * 1.1, 0.0, 1.0), key);
		}
		c *= t;
	}
	else {
		c = vcol.a > 0.5 ? grade_stone(c) : c;
		c *= stone_tint;
	}
	c = mix(v_team, c, vcol.a);
	c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), desat);
	c = mix(c, vec3(0.871, 0.144, 0.127), v_hurt * 0.4);
	return lens_prop(fog_prop(c * tint));
}
