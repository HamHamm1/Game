shader_type spatial;
// 8-texture ground blend for the hero-village terrain. Each vertex carries eight
// zone weights (COLOR.rgba = grass/dry/gravel/moist, CUSTOM0.rgba = farming/
// leaves/river-rock/path-rock).
//
// The owner's ground photos are NOT tileable (opposite edges don't match) and
// are ~1.8:1, so plain repeat showed seams, stretching and an obvious grid. Here
// each photo is sampled as overlapping hex patches: every hex cell takes its own
// random rotation + position INSIDE the photo, with the patch kept small enough
// that it never crosses the photo's edge. No seam is ever sampled and no patch
// layout repeats. Cost control for mobile: zones and hex patches whose weight is
// negligible are skipped, so a typical pixel takes ~2-6 taps, not 24.
render_mode diffuse_burley;
#include "res://src/world/shaders/clouds.gdshaderinc"
#include "res://src/world/shaders/mirror.gdshaderinc"

uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_dry : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_gravel : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_moist : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_farming : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_river : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_path : source_color, filter_linear_mipmap, repeat_disable;

// The season (SeasonFx).
uniform float snow = 0.0;
uniform vec3 ground_tint = vec3(1.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float relief = 1.0;      // small stones and hollows catch the light (0 on LOW)
uniform float wet = 0.0;         // rain soaked in
uniform float rain = 0.0;        // falling now
// What stands on the ground (GroundShade): r = shade at its foot, g = how thick the grass is.
uniform sampler2D stood : hint_default_black, filter_linear, repeat_disable;
uniform vec4 stood_area = vec4(0.0, 0.0, 1.0, 1.0);   // x, z, width, depth in metres

// Metres of sunlight between this spot and what stops it (SunReach), as a root of 40.
uniform sampler2D sun_reach : hint_default_black, filter_linear, repeat_disable;
uniform vec4 reach_area = vec4(0.0, 0.0, 1.0, 1.0);
const float SUN_WIDE = 0.018;    // how much an edge spreads for each metre (the sun, a little hazy)

// Hex cell edge (m). Must stay below half the smallest photo height (photo width
// * ASPECT) or patches would reach the photo edge.
const float CELL = 0.75;
const float ASPECT = 0.55;   // photo height / width (all eight are ~0.53-0.57)
const float SKIP = 0.05;

varying vec2 world_uv;   // world XZ (metres)
varying vec4 w_hi;       // CUSTOM0: farming, leaves, river, path

void vertex() {
	world_uv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	w_hi = CUSTOM0;
}

vec3 hash3(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash3(i).x, hash3(i + vec2(1.0, 0.0)).x, f.x),
		mix(hash3(i + vec2(0.0, 1.0)).x, hash3(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// One hex patch: `local` = rotated offset from the cell centre (m), `h` = the
// cell's random numbers, `width` = metres the photo's width covers.
vec3 patch_tap(sampler2D t, vec2 local, vec2 dx, vec2 dy, vec3 h, float width) {
	vec2 size = vec2(width, width * ASPECT);
	vec2 margin = min(vec2(CELL) / size, vec2(0.5));
	vec2 centre = mix(margin, 1.0 - margin, h.xy);
	// A little sharper than the exact mip: the phone draws below full resolution.
	return textureGrad(t, centre + local / size, dx * 0.6 / size, dy * 0.6 / size).rgb;
}

// How bright the photo of one zone is there: pebbles and blades stand out light from the dark.
float zone_light(int zone, vec2 l, vec2 dx, vec2 dy, vec3 h) {
	vec3 t;
	if (zone == 0) { t = patch_tap(tex_grass, l, dx, dy, h, 3.2); }
	else if (zone == 1) { t = patch_tap(tex_dry, l, dx, dy, h, 3.6); }
	else if (zone == 2) { t = patch_tap(tex_gravel, l, dx, dy, h, 3.2); }
	else if (zone == 3) { t = patch_tap(tex_moist, l, dx, dy, h, 3.6); }
	else if (zone == 4) { t = patch_tap(tex_farming, l, dx, dy, h, 3.2); }
	else if (zone == 5) { t = patch_tap(tex_leaves, l, dx, dy, h, 3.2); }
	else if (zone == 6) { t = patch_tap(tex_river, l, dx, dy, h, 3.6); }
	else { t = patch_tap(tex_path, l, dx, dy, h, 3.8); }
	return sqrt(dot(t, vec3(0.3, 0.55, 0.15)));
}

void fragment() {
	vec4 wl = COLOR;
	vec4 wh = w_hi;
	wl /= max(dot(wl, vec4(1.0)) + dot(wh, vec4(1.0)), 0.0001);
	wh /= max(dot(COLOR, vec4(1.0)) + dot(w_hi, vec4(1.0)), 0.0001);

	// Triangle grid around this point -> its three nearest hex cells.
	vec2 g = world_uv / CELL;
	vec2 sk = vec2(g.x - g.y * 0.57735027, g.y * 1.15470054);
	vec2 b = floor(sk);
	vec2 f = sk - b;
	float up = step(1.0, f.x + f.y);
	vec2 id[3];
	id[0] = b + vec2(up);
	id[1] = b + vec2(1.0, 0.0);
	id[2] = b + vec2(0.0, 1.0);
	vec3 bary = mix(vec3(1.0 - f.x - f.y, f.x, f.y),
		vec3(f.x + f.y - 1.0, 1.0 - f.y, 1.0 - f.x), up);
	// Sharpen so patches stay crisp instead of averaging to mush.
	bary = bary * bary * bary;
	bary *= bary;
	bary /= bary.x + bary.y + bary.z;

	vec2 gx = dFdx(world_uv);
	vec2 gy = dFdy(world_uv);
	vec3 c = vec3(0.0);
	float total = 0.0;
	for (int i = 0; i < 3; i++) {
		if (bary[i] < SKIP) { continue; }
		vec2 centre = vec2(id[i].x + id[i].y * 0.5, id[i].y * 0.8660254) * CELL;
		vec3 h = hash3(id[i] + 57.0);
		float a = h.z * 6.2831853;
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		vec2 l = r * (world_uv - centre);
		vec2 dx = r * gx;
		vec2 dy = r * gy;
		float w;
		w = wl.r * bary[i]; if (wl.r > SKIP) { c += patch_tap(tex_grass, l, dx, dy, h, 3.2) * w; total += w; }
		w = wl.g * bary[i]; if (wl.g > SKIP) { c += patch_tap(tex_dry, l, dx, dy, h, 3.6) * w; total += w; }
		w = wl.b * bary[i]; if (wl.b > SKIP) { c += patch_tap(tex_gravel, l, dx, dy, h, 3.2) * w; total += w; }
		w = wl.a * bary[i]; if (wl.a > SKIP) { c += patch_tap(tex_moist, l, dx, dy, h, 3.6) * w; total += w; }
		w = wh.r * bary[i]; if (wh.r > SKIP) { c += patch_tap(tex_farming, l, dx, dy, h, 3.2) * w; total += w; }
		w = wh.g * bary[i]; if (wh.g > SKIP) { c += patch_tap(tex_leaves, l, dx, dy, h, 3.2) * w; total += w; }
		w = wh.b * bary[i]; if (wh.b > SKIP) { c += patch_tap(tex_river, l, dx, dy, h, 3.6) * w; total += w; }
		w = wh.a * bary[i]; if (wh.a > SKIP) { c += patch_tap(tex_path, l, dx, dy, h, 3.8) * w; total += w; }
	}
	c /= max(total, 0.0001);

	// Broad, soft light/dark drift so large areas don't read as one flat tone.
	float macro = vnoise(world_uv * 0.13) * 0.65 + vnoise(world_uv * 0.41 + 17.0) * 0.35;
	c *= mix(vec3(1.0), ground_tint, clamp(wl.r + wh.g, 0.0, 1.0)) * mix(0.86, 1.12, macro);
	// Uneven ground at the player's feet: small lumps and hollows, gone further off.
	float near = 1.0 - smoothstep(4.0, 11.0, -VERTEX.z);
	if (near > 0.0) {
		float lump = texture(grain, world_uv * 0.37).r * 0.45 + texture(grain, world_uv * 1.3).r * 0.55;
		c *= mix(1.0, 0.72 + 0.56 * lump, near);
	}
	if (relief > 0.0 && near > 0.0) {
		// From the photo that shows most here: how its light changes a centimetre on.
		int k = bary.x > max(bary.y, bary.z) ? 0 : (bary.y > bary.z ? 1 : 2);
		int zone = 0;
		float most = 0.0;
		for (int i = 0; i < 4; i++) {
			if (wl[i] > most) { most = wl[i]; zone = i; }
			if (wh[i] > most) { most = wh[i]; zone = i + 4; }
		}
		vec2 centre = vec2(id[k].x + id[k].y * 0.5, id[k].y * 0.8660254) * CELL;
		vec3 h = hash3(id[k] + 57.0);
		float a = h.z * 6.2831853;
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		vec2 l = r * (world_uv - centre);
		const float STEP = 0.012;
		float here = zone_light(zone, l, r * gx, r * gy, h);
		vec2 rise = vec2(zone_light(zone, l + r * vec2(STEP, 0.0), r * gx, r * gy, h), zone_light(zone, l + r * vec2(0.0, STEP), r * gx, r * gy, h)) - here;
		float stony = zone == 0 || zone == 5 ? 0.55 : 1.0;
		vec2 slope = clamp(rise * 1.4, -0.45, 0.45) * most * smoothstep(0.34, 0.7, bary[k]) * stony * near * relief * (1.0 - snow * 0.8);
		NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);
	}
	vec2 foot = texture(stood, (world_uv - stood_area.xy) / stood_area.zw).rg;
	c = mix(c, c * vec3(0.58, 0.74, 0.34), foot.g * (1.0 - snow));
	float soaked = wet * (1.0 - snow);
	float pool = 0.0;
	if (soaked > 0.05) {        // puddles a step or two across, in the bare hollows
		float bare = clamp(wl.b + wh.a + wl.g + wl.a, 0.0, 1.0);
		float low = vnoise(world_uv * 0.62 + 5.0) * 0.72 + vnoise(world_uv * 1.9) * 0.22 + vnoise(world_uv * 6.0) * 0.06;
		float from = mix(0.80, 0.585, soaked);       // they grow as it rains, and dry from the edge
		pool = smoothstep(from, from + 0.045, low) * smoothstep(0.45, 0.8, bare);
	}
	c *= mix(1.0, 0.55, soaked);
	if (snow > 0.0) {   // deep on the meadow, trodden thin on paths and yards
		float worn = clamp(wl.b + wh.a + wh.b * 0.6 + wl.g * 0.5, 0.0, 1.0);
		float fine = vnoise(world_uv * 2.1) * 0.6 + vnoise(world_uv * 6.3) * 0.4;
		float s = snow * smoothstep(worn * 0.62 - 0.12, worn * 0.62 + 0.18, fine + macro * 0.25);
		c = mix(c, vec3(0.48, 0.52, 0.59) * mix(0.82, 1.08, fine), s * 0.96);
	}
	ALBEDO = c * (1.0 - foot.r * 0.72) * under_clouds(world_uv, TIME);
	// Dry soil and dust are dull. The bank by the stream is always damp, and feet have
	// polished the stones of the paths; both only in places.
	float fine = dot(c, vec3(0.3, 0.55, 0.15));
	float damp = (wl.a + wh.b * 0.7) * smoothstep(0.38, 0.62, macro) * (1.0 - snow);
	float trod = (wh.a + wl.b * 0.4) * smoothstep(0.10, 0.30, fine) * (1.0 - snow);
	float dull = mix(1.0 - damp * 0.48 - trod * 0.30, 0.66 - smoothstep(0.05, 0.25, fine) * 0.22, soaked);
	if (pool > 0.01) {          // standing water is flat, whatever lies under it
		vec3 flat_up = vec3(0.0, 1.0, 0.0);
		if (rain > 0.0) {       // rings of the drops
			vec2 cell = floor(world_uv * 3.4);
			vec3 h = hash3(cell);
			vec2 o = fract(world_uv * 3.4) - 0.5 - 0.3 * (h.xy - 0.5);
			float age = fract(TIME * 1.2 + h.z * 17.0);
			float d = length(o);
			flat_up.xz = o / max(d, 0.01) * smoothstep(0.07, 0.0, abs(d - age * 0.40)) * (1.0 - age) * step(h.x, rain) * near * 0.35;
			flat_up = normalize(flat_up);
		}
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(flat_up, 0.0)).xyz, pool));
		vec3 look = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
		vec4 seen = mirrored(reflect(look, flat_up), pool);
		float gives = (0.08 + 0.92 * pow(1.0 - clamp(-dot(look, flat_up), 0.0, 1.0), 2.4)) * seen.a;
		RADIANCE = vec4(0.0, 0.0, 0.0, seen.a);
		ALBEDO = mix(ALBEDO, mix(ALBEDO, vec3(0.085, 0.068, 0.050), 0.72) * 0.75, pool) * (1.0 - gives);
		EMISSION = seen.rgb * gives;
	}
	ROUGHNESS = mix(dull, 0.06, pool);
	SPECULAR = mix(max(0.5 * soaked, damp * 0.40 + trod * 0.28), 0.6, pool);
	METALLIC = 0.0;
	// A shadow is sharp where its caster stands and soft far from it: look for it a little
	// to the side, further the longer the light has come. Neighbours look different ways.
	float way = texture(sun_reach, (world_uv - reach_area.xy) / reach_area.zw).r;
	float spread = min(way * way * 40.0 * SUN_WIDE, 0.25) * (1.0 - snow);   // plain snow would show the grain
	if (spread > 0.01) {
		float turn = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
		float far = sqrt(fract(turn * 1.7320508 + 0.37 * mod(FRAGCOORD.x + 2.0 * FRAGCOORD.y, 5.0)));
		LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * vec4(cos(turn) * far * spread, 0.0, sin(turn) * far * spread, 0.0)).xyz;
	}
}
