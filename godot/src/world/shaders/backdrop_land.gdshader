shader_type spatial;
// Mountains around the village (tools/trees/mountains.py). Lit by the real sun; the slopes,
// open sky and the stream come from one picture of the land.
render_mode fog_disabled, shadows_disabled, world_vertex_coords;
#include "res://src/world/shaders/backdrop.gdshaderinc"
uniform sampler2D land : filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 ground_tint = vec3(1.0);
const vec2 MID = vec2(0.0, -14.0);
const float SPAN = 1240.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
	POSITION = far_away(PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0), length(VERTEX - CAMERA_POSITION_WORLD));
}

void fragment() {
	vec4 l = texture(land, (at.xz - MID) / SPAN + 0.5);
	vec2 g = l.rg * 2.0 - 1.0;
	g = sign(g) * g * g * 3.0;
	float big = texture(grain, at.xz * 0.011).r;
	float mid = texture(grain, at.xz * 0.055).r;
	float fine = texture(grain, at.xz * 0.21).r;
	float d = length(at - CAMERA_POSITION_WORLD);
	// Tree tops: small round bumps all over the wooded slopes.
	vec2 e = vec2(0.011, 0.0);
	vec2 uv = at.xz * 0.095;
	float top = texture(grain, uv).r;
	vec2 bump = vec2(texture(grain, uv + e.xy).r - top, texture(grain, uv + e.yx).r - top);
	float steep = length(g);
	float rock = smoothstep(0.95, 1.35, steep + (mid - 0.5) * 0.9 + smoothstep(90.0, 230.0, at.y) * 0.45);
	float wood = smoothstep(2.0, 16.0, at.y + (big - 0.5) * 8.0) * (1.0 - rock);
	g += bump * 9.0 * wood;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 meadow = texture(grass, at.xz * 0.3).rgb * mix(0.75, 1.2, mid) * ground_tint;
	meadow = mix(meadow, vec3(0.155, 0.19, 0.075) * mix(0.7, 1.3, mid) * ground_tint, smoothstep(12.0, 60.0, d));
	vec3 pines = mix(vec3(0.026, 0.056, 0.030), vec3(0.085, 0.125, 0.045), smoothstep(0.35, 0.72, top));
	vec3 leafy = mix(vec3(0.060, 0.092, 0.030), vec3(0.165, 0.200, 0.065), smoothstep(0.3, 0.7, top)) * green;
	vec3 trees = mix(pines, leafy, smoothstep(0.48, 0.66, big * 0.6 + mid * 0.4));
	// Wild cherries in drifts on the lower slopes.
	float cherry = smoothstep(0.63, 0.71, texture(grain, at.xz * 0.019 + 0.4).r * 0.72 + fine * 0.28) * (1.0 - smoothstep(45.0, 95.0, at.y));
	vec3 bloom = mix(vec3(0.62, 0.40, 0.44), petal * 0.55, petal_mix) * (0.55 + 0.8 * top);
	trees = mix(trees, bloom, cherry * 0.75);
	vec3 stone = mix(vec3(0.105, 0.105, 0.11), vec3(0.27, 0.255, 0.235), smoothstep(0.3, 0.7, texture(grain, vec2(at.x + at.z, at.y * 2.4) * 0.06).r));
	vec3 c = mix(mix(meadow, trees, wood), stone, rock);
	c *= mix(0.42, 1.18, l.b);
	float white = max(snow * (1.0 - 0.45 * wood), smoothstep(175.0, 235.0, at.y + (mid - 0.5) * 60.0) * 0.85) * smoothstep(1.7, 0.7, steep);
	c = mix(c, vec3(0.72, 0.76, 0.82), white);
	vec4 a = air_before(at, CAMERA_POSITION_WORLD);
	// The stream going on down its valley, carrying the sky.
	float water = smoothstep(0.35, 0.65, l.a);
	c = mix(c, vec3(0.055, 0.085, 0.080), water);
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, water));
	float glance = pow(1.0 - clamp(normalize(CAMERA_POSITION_WORLD - at).y, 0.0, 1.0), 4.0);
	ALBEDO = c * (1.0 - a.w);
	EMISSION = a.rgb * a.w + a.rgb * water * glance * 0.75 * (1.0 - a.w);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
