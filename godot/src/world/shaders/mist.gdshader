shader_type spatial;
// Banks of mist lying over the stream and the low ground (MistBanks). Each is a soft upright
// sheet turned to the eye; real sunlight and real shadows fall on it, so trees and houses
// draw their shafts in it. Gone within a few metres of the eye: whoever walks there is clear.
render_mode cull_disabled, depth_draw_never, specular_disabled;
#include "res://src/world/shaders/through.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float amount = 0.0;      // 0 none .. 1 a misty dawn
varying vec3 at;
varying float clear;
varying float own;

void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	own = INSTANCE_CUSTOM.x;
	mid.xz += vec2(sin(TIME * 0.05 + own * 40.0), cos(TIME * 0.04 + own * 23.0)) * 1.6;
	vec2 way = CAMERA_POSITION_WORLD.xz - mid.xz;
	float d = length(way);
	vec2 side = vec2(way.y, -way.x) / max(d, 0.01);
	clear = smoothstep(6.0, 13.0, d);
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * step(0.004, clear * amount);
	at = mid + vec3(side.x, 0.0, side.y) * VERTEX.x * size.x + vec3(0.0, VERTEX.y * size.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;     // where light and shadow are looked up
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float up = 1.0 - UV.y;                                    // 0 on the ground
	vec2 p = vec2(UV.x * 0.22 + own * 7.0 + TIME * 0.0035, up * 0.10 + own * 3.0);
	float n = texture(grain, p).r * 0.65 + texture(grain, p * 2.7 - vec2(TIME * 0.006, 0.0)).r * 0.35;
	float top = mix(0.35, 1.0, smoothstep(0.30, 0.70, n));    // wisps: no two places equally high
	float body = smoothstep(0.0, 0.16, up) * (1.0 - smoothstep(top * 0.25, top, up));
	float ends = 1.0 - smoothstep(0.35, 1.0, abs(q.x));
	ALPHA = body * ends * smoothstep(0.22, 0.62, n) * clear * amount * 0.55;
	ALBEDO = vec3(0.86, 0.90, 0.95);
	ROUGHNESS = 1.0;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		// Water drops throw light mostly onwards: bright against the sun, soft elsewhere.
		vec3 seen = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
		float d = clamp(dot(seen, sun_way.xyz), 0.0, 1.0);
		DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * (0.42 + 0.55 * d * d + 0.9 * pow(d, 10.0));
	} else {
		DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * 0.5;
	}
}
