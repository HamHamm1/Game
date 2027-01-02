shader_type spatial;
// The owner's river stones with a surface: grain, mottling, moss on what faces the sky,
// dark feet, and a wet line where they stand in the stream.
#include "res://src/world/shaders/clouds.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float snow = 0.0;
uniform float wet = 0.0;
uniform float water_y = -0.35;

varying vec3 at;
varying vec3 face;
varying float foot;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	foot = at.y - MODEL_MATRIX[3].y;
}

void fragment() {
	vec3 n = normalize(face);
	vec3 w = abs(n);
	w = w * w * w;
	w /= w.x + w.y + w.z;
	float big = texture(grain, at.zy * 0.45).r * w.x + texture(grain, at.xz * 0.45).r * w.y + texture(grain, at.xy * 0.45).r * w.z;
	vec2 uv = w.y > max(w.x, w.z) ? at.xz : (w.x > w.z ? at.zy : at.xy);
	float fine = texture(grain, uv * 2.6).r;
	vec3 c = COLOR.rgb * mix(vec3(0.60, 0.58, 0.54), vec3(1.08, 1.05, 1.0), smoothstep(0.3, 0.7, big));
	c *= 0.62 + 0.76 * fine;
	float moss = smoothstep(0.25, 0.85, n.y) * smoothstep(0.48, 0.62, big * 0.7 + fine * 0.3);
	c = mix(c, vec3(0.085, 0.105, 0.035) * (0.6 + fine), moss * 0.75);
	float soaked = max(1.0 - smoothstep(water_y + 0.03, water_y + 0.13 + 0.06 * big, at.y), wet * 0.8);
	c *= mix(1.0, 0.48, soaked);
	c *= mix(0.55, 1.0, smoothstep(-0.25, 0.5, n.y));   // undersides see only ground
	float s = snow * smoothstep(0.35, 0.65, n.y + (fine - 0.5) * 0.3);
	ALBEDO = mix(c, vec3(0.50, 0.54, 0.61), s * 0.95) * under_clouds(at.xz, TIME);
	vec2 b = (texture(bumps, uv * 1.7).rg * 2.0 - 1.0) * 0.7 * (1.0 - s * 0.7);
	vec3 wn = n + (w.y > max(w.x, w.z) ? vec3(b.x, 0.0, b.y) : (w.x > w.z ? vec3(0.0, b.y, b.x) : vec3(b.x, b.y, 0.0)));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn), 0.0)).xyz);
	ROUGHNESS = mix(0.92, 0.25, soaked * (1.0 - s));
	SPECULAR = mix(0.25, 0.5, soaked);
}
