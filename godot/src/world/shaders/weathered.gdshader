shader_type spatial;
// The owner's houses and things as they stand outdoors: their own picture, and over it what
// years leave behind. Mud thrown up at the foot, rain running down the walls, dust, moss on
// the shaded side and cracks. Each stands elsewhere, so no two look the same. Snow on top.
#include "res://src/world/shaders/wear.gdshaderinc"
#include "res://src/world/shaders/through.gdshaderinc"
uniform float painted = 0.0;    // 1 = the model carries its colours in its vertices
uniform float laid = 0.0;       // 1 = no picture at all: a plinth, laid of cut stones
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float bump_depth = 1.0;
uniform sampler2D open_sky : hint_default_white, filter_nearest, repeat_disable;   // ShadeMaps: one value a vertex
uniform float has_sky = 0.0;
uniform float rough = 1.0;
uniform float canopy = 0.0;      // oiled paper from this height up (a parasol); 0 = none
uniform float snow = 0.0;
instance uniform float ground = -100.0;   // the height it stands on
instance uniform float eaves = 0.0;       // 1 = a house: what is under its roof stays dry
uniform float wet = 0.0;                  // rain on it (SeasonFx)

varying vec3 face;
varying vec3 at;
varying float sky;   // how much sky it sees

void vertex() {
	face = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sky = has_sky > 0.0 ? texelFetch(open_sky, ivec2(VERTEX_ID % 256, VERTEX_ID / 256), 0).r : 1.0;
}

float pick(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Stones in rows of uneven length: x = tone of this stone, y = how deep in a joint.
vec2 stones(vec2 p, float wobble) {
	p += (wobble - 0.5) * 0.035;
	float row = floor(p.y / 0.17);
	float along = p.x / 0.46 + pick(vec2(row, 3.0)) * 7.0;
	float cell = floor(along);
	float f = along - cell;
	float a = 0.14 * (pick(vec2(cell, row)) - 0.5);            // the joints are not in line
	float b = 1.0 + 0.14 * (pick(vec2(cell + 1.0, row)) - 0.5);
	float stone = cell + (f < a ? -1.0 : (f > b ? 1.0 : 0.0));
	float side = min(abs(f - a), abs(f - b)) * 0.46;
	float v = p.y / 0.17 - row;
	float joint = min(side, min(v, 1.0 - v) * 0.17);
	return vec2(pick(vec2(stone, row) + 11.0), 1.0 - smoothstep(0.004, 0.016, joint));
}

void fragment() {
	vec3 n = normalize(face);
	vec3 c = texture(tex, UV).rgb * tint.rgb * mix(vec3(1.0), COLOR.rgb, painted);
	float r = texture(rough_tex, UV).g * rough;
	float dent = 0.0;
	float wave = 0.0;
	float joint = 0.0;
	float sheen = 0.5;
	if (worn > 0.0) {
		vec2 p = wear_side(at, n);
		vec4 w = wear_at(p);
		wave = (w.y - 0.5) * 0.5;
		float far = -VERTEX.z;
		float near = 1.0 - smoothstep(5.0, 14.0, far);
		float steep = 1.0 - smoothstep(0.25, 0.6, abs(n.y));
		float up = smoothstep(0.35, 0.8, n.y);
		float high = at.y - ground;
		if (laid > 0.0) {
			vec2 s = n.y > 0.7 ? vec2(0.5, 0.0) : stones(p, w.y);
			c *= (0.62 + 0.34 * s.x) * mix(vec3(1.03, 1.0, 0.94), vec3(0.94, 0.99, 1.02), s.x);
			c *= 1.0 - s.y * 0.62;
			dent = s.y;
			joint = s.y;
		}
		float grey = dot(c, vec3(0.3, 0.55, 0.15));
		// Large: sun-bleached and darker parts. Middle: blotches. Fine: grit, close by.
		c *= 1.0 + ((w.x - 0.5) * 0.95 + (w.y - 0.5) * 0.55 + (w.z - 0.5) * 0.60 * near) * worn;
		c = mix(c, vec3(grey) * vec3(1.05, 1.02, 0.97), smoothstep(0.55, 0.8, w.x) * 0.35 * worn);
		// Rain runs down the walls: the noise drawn out long.
		float run = texture(wear_map, vec2(p.x * 0.83, p.y * 0.045 + 0.3)).r * 0.6 + texture(wear_map, vec2(p.x * 2.9, p.y * 0.09)).r * 0.4;
		c *= 1.0 - smoothstep(0.50, 0.72, run) * steep * 0.42 * worn;
		// Dust and mud: up to the knee, ragged at the top.
		float mud = (1.0 - smoothstep(0.0, max(0.55 + (w.y - 0.5) * 1.3, 0.12), high)) * steep * step(-50.0, ground);
		float dust = clamp(mud * 0.62 + up * smoothstep(0.48, 0.70, w.y * 0.7 + w.z * 0.3) * 0.16, 0.0, 1.0);
		c = mix(c, vec3(0.168, 0.118, 0.072) * (0.7 + 0.6 * w.z), dust * worn);
		// Moss where the sun seldom comes (north is -z), and low on stone.
		float shade = clamp(0.35 - n.z * 0.55, 0.0, 1.0);
		float damp = max(up * shade, (1.0 - smoothstep(0.1, 0.45, high)) * shade * (0.5 + 0.5 * laid));
		float moss = smoothstep(0.50, 0.66, w.x * 0.35 + w.y * 0.45 + w.z * 0.20 + dent * 0.06) * damp;
		c = mix(c, vec3(0.072, 0.092, 0.030) * (0.55 + w.z), moss * 0.78 * worn);
		// Cracks: hardly in dark wood, clear in plaster and stone.
		float crack = w.w * near * mix(0.35, 0.85, smoothstep(0.06, 0.25, grey)) * (1.0 - moss);
		c *= 1.0 - crack * 0.72 * worn;
		dent = max(dent, crack);
		if (near > 0.0) {       // dents, grit, cracks and joints catch the light
			vec2 tilt = wear_slope(p, w.w) * 0.55 * (1.0 - moss * 0.5);
			if (laid > 0.0 && n.y < 0.7) {       // each stone is round at its edges
				float e = 0.008;
				tilt += vec2(joint - stones(p + vec2(e, 0.0), w.y).y, joint - stones(p + vec2(0.0, e), w.y).y) * 0.55;
			}
			NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(wear_tilt(tilt, n), 0.0)).xyz * near * worn);
		}
		// How it shines. The models bring nearly one value for a whole house, so what it is
		// made of is told by its colour: grey-blue tiles are smooth, bare wood and plaster dull.
		float warm = smoothstep(-0.02, 0.05, c.r - c.b);
		float tile = (1.0 - warm) * smoothstep(0.2, 0.5, n.y);
		r = mix(r, mix(0.50, 0.86, warm), 0.65);
		r += (w.y - 0.5) * 0.60 + (w.x - 0.5) * 0.35 + (w.z - 0.5) * 0.30 * near;
		// Hands and feet polish boards within reach; dust, moss, cracks and bleached wood are dull.
		float touched = warm * smoothstep(0.50, 0.66, w.x * 0.5 + w.y * 0.5) * (1.0 - smoothstep(1.1, 1.7, high)) * smoothstep(0.15, 0.4, high);
		r -= touched * 0.28;
		r = mix(r, 0.97, clamp(dust * 1.3 + moss + crack * 0.7 + joint * 0.6, 0.0, 1.0));
		// Rain: roofs run with water, walls only where it splashes or runs down; it gathers in the joints.
		if (wet > 0.0) {
			float open = mix(1.0, max(smoothstep(1.9, 2.5, high), 1.0 - smoothstep(0.15, 0.45 + (w.y - 0.5) * 0.3, high)), eaves);
			float soaked = wet * open * max(smoothstep(-0.1, 0.5, n.y), smoothstep(0.44, 0.62, run) * 0.8) * (1.0 - snow);
			c *= 1.0 - soaked * mix(0.42, 0.22, tile);
			float film = soaked * smoothstep(0.35, 0.62, w.y + joint * 0.3 + 0.12);
			r = mix(r, mix(0.55, 0.12, film), soaked);
			sheen = mix(sheen, 0.65, film);
		}
		r = clamp(r, 0.10, 1.0);
	}
	float s = snow * smoothstep(0.38, 0.62, n.y + wave * 0.4);
	ALBEDO = mix(c, vec3(0.50, 0.54, 0.61), s * 0.95);
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = bump_depth * (1.0 - s * 0.7);
	ROUGHNESS = mix(r, 0.95, s);
	// Gaps, corners and the underside of eaves see less of the sky. Sunlight hardly minds.
	AO = (1.0 - dent * 0.5) * mix(0.38, 1.0, sky);
	AO_LIGHT_AFFECT = 0.25;
	// Sunlit ground throws warm light back at walls and the underside of eaves, most low down.
	float back = (0.55 - 0.45 * n.y) * (1.0 - 0.45 * smoothstep(0.0, 4.5, at.y - ground)) * step(-50.0, ground);
	EMISSION = ALBEDO * sun_tint.rgb * vec3(0.62, 0.50, 0.36) * mix(0.4, 1.0, worn) * back * (1.0 - dent * 0.6) * mix(0.55, 1.0, sky);
	if (canopy > 0.0) {      // from below, the sun stands in the paper
		float under = clamp(dot(-n * sign(dot(n, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)), sun_way.xyz), 0.0, 1.0);
		float paper = smoothstep(canopy, canopy + 0.05, at.y - ground) * smoothstep(0.03, 0.12, c.r - c.g) * (1.0 - s);
		EMISSION += c * vec3(1.0, 1.1, 1.0) * sun_tint.rgb * under * paper * 0.24;
	}
	METALLIC = 0.0;
	SPECULAR = mix(sheen, 0.3, s);
}
