shader_type spatial;
// Stream water, phone-cheap: ripples from a few sines and one small normal picture that
// flow along the ribbon, clear at the edge and green where it is deep (the depth is baked
// into the ribbon), a broken line of foam along the banks, and the sky on top.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://src/world/shaders/through.gdshaderinc"
#include "res://src/world/shaders/mirror.gdshaderinc"

uniform vec4 shallow_color : source_color = vec4(0.34, 0.40, 0.33, 0.12);
uniform vec4 deep_color : source_color = vec4(0.075, 0.145, 0.125, 0.74);
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float flow_speed = 0.35;
uniform float wave_scale = 0.35;
uniform float wave_amp = 0.022;
uniform float water_roughness = 0.08;
uniform float rain = 0.0;
uniform vec3 ripple = vec3(0.0);   // rings around a point: world x, z, strength 0..1

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * flow_speed;
	float depth = COLOR.r;             // metres to the bed
	vec2 along = vec2(UV.x * 5.0, UV.y * 8.0);
	vec2 p = wp.xz * wave_scale;
	float dx = cos(p.x * 1.3 + t * 2.0) * 1.3 + cos((p.x + p.y) * 0.9 + t) * 0.9;
	float dz = cos(p.y * 1.1 - t * 1.6) * 1.1 + cos((p.x + p.y) * 0.9 + t) * 0.9;
	// Two sheets of small ripples slide over each other down the stream.
	vec2 small = texture(bumps, along * 0.42 - vec2(0.0, t * 0.55)).rg + texture(bumps, along.yx * 0.23 - vec2(t * 0.33, 0.0)).rg - 1.0;
	dx += small.x * 9.0;
	dz += small.y * 9.0;
	vec2 away = wp.xz - ripple.xy;
	float r = length(away);
	float ring = sin(r * 16.0 - TIME * 9.0) * exp(-r * 1.9) * ripple.z;
	dx += away.x / max(r, 0.02) * ring * 20.0;
	dz += away.y / max(r, 0.02) * ring * 20.0;
	if (rain > 0.0) {                  // a drop now and then in every patch of water
		vec2 cell = floor(wp.xz * 2.6);
		float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
		vec2 o = fract(wp.xz * 2.6) - 0.5 - 0.25 * vec2(h - 0.5, fract(h * 57.0) - 0.5);
		float age = fract(TIME * 1.1 + h * 17.0);
		float d = length(o);
		float drop = smoothstep(0.06, 0.0, abs(d - age * 0.42)) * (1.0 - age) * step(h, rain);
		vec2 dir = o / max(d, 0.01) * drop * 16.0;
		dx += dir.x;
		dz += dir.y;
	}
	vec3 wn = normalize(vec3(-dx * wave_amp, 1.0, -dz * wave_amp));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(normalize(-VERTEX), NORMAL), 0.0, 1.0), 4.0);
	float deep = 1.0 - exp(-max(depth, 0.0) * 2.0);
	vec4 body = mix(shallow_color, deep_color, deep);
	float lace = texture(grain, along * 0.55 - vec2(0.0, t * 0.30)).r * 0.6 + texture(grain, along * 1.3 - vec2(0.0, t * 0.42)).r * 0.4;
	float edge = depth + 0.025 * sin(TIME * 0.9 + along.y * 1.7);
	float foam = smoothstep(0.50, 0.66, lace + 0.16 * (1.0 - smoothstep(0.0, 0.10, edge)) - smoothstep(0.03, 0.17, edge) * 0.5);
	ALBEDO = mix(body.rgb * (1.0 - fres * 0.7), vec3(0.62, 0.66, 0.64), foam * 0.5) + vec3(0.30, 0.33, 0.33) * max(ring, 0.0);
	ROUGHNESS = mix(water_roughness, 0.7, foam);
	METALLIC = 0.0;
	SPECULAR = 0.35;
	ALPHA = clamp(mix(body.a, 0.95, fres) + foam * 0.35, 0.0, 1.0);
	// The banks, the bridge and the sky, broken up by the ripples; less so far off, where many
	// ripples share a pixel. Little when seen from above, nearly a mirror when seen flat.
	vec3 look = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	vec3 calm = normalize(mix(wn, vec3(0.0, 1.0, 0.0), 0.72 + 0.16 * smoothstep(6.0, 30.0, -VERTEX.z)));
	vec4 seen = mirrored(reflect(look, calm), 1.0);
	float graze = 1.0 - clamp(-dot(look, calm), 0.0, 1.0);
	float gives = (0.05 + 0.95 * pow(graze, 3.6)) * (1.0 - foam) * seen.a;
	RADIANCE = vec4(0.0, 0.0, 0.0, seen.a);      // the blurred sky is no longer needed
	float whole = gives + ALPHA * (1.0 - gives);
	ALBEDO *= ALPHA * (1.0 - gives) / max(whole, 0.001);
	EMISSION = seen.rgb * gives / max(whole, 0.001);
	// The sun itself, on the ripples that happen to face it: points brighter than white.
	vec3 lively = normalize(mix(wn, vec3(0.0, 1.0, 0.0), 0.55));
	EMISSION += sun_tint.rgb * pow(max(dot(reflect(look, lively), sun_way.xyz), 0.0), 700.0) * 2.2;
	ALPHA = whole * smoothstep(0.0, 0.02, depth);
}
