shader_type spatial;
// Furniture: its own painted picture, plus a fine grain that only shows up close, where the
// picture alone would look soft.
uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D finish : filter_linear_mipmap;      // g = roughness, b = metal
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float tall = 1.0;
uniform float mute = 0.82;
uniform float glass = 0.0;      // 1 = the dressing table with its looking-glass
// In a room: how much daylight gets here, where it comes from (x, z), 1. Zero elsewhere.
instance uniform vec4 lit = vec4(0.0);
#include "res://src/world/shaders/daylight.gdshaderinc"
varying vec3 turned;
varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = NORMAL;
	turned = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 c = texture(look, UV).rgb;
	vec2 f = texture(finish, UV).gb;
	float near = 1.0 - smoothstep(0.7, 2.6, -VERTEX.z);
	if (near > 0.0) {
		vec3 w = abs(face);
		vec2 p = w.y > max(w.x, w.z) ? at.xz : (w.x > w.z ? at.zy : at.xy);
		float g = texture(grain, p * 5.0).r * 0.5 + texture(grain, p * 17.0).r * 0.5 - 0.5;
		c *= 1.0 + g * 0.75 * near;
		f.x = clamp(f.x - g * 0.3 * near, 0.05, 1.0);
	}
	// Worn smooth in places, dusty on what nobody touches: broad parts of each piece differ.
	vec3 wf = abs(face);
	vec2 q = wf.y > max(wf.x, wf.z) ? at.xz : (wf.x > wf.z ? at.zy : at.xy);
	float part = texture(grain, q * 0.9 + 0.37).r - 0.5;
	float lies = smoothstep(0.6, 0.95, face.y) * smoothstep(0.02, 0.18, part);
	f.x = clamp(f.x + part * 0.45 * (1.0 - f.y) + lies * 0.22, 0.05, 1.0);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, mute);
	c *= mix(0.38, 1.0, smoothstep(0.0, clamp(tall * 0.45, 0.03, 0.22), at.y));   // dark where it meets the floor
	if (lit.w > 0.0) {
		vec2 nm = (texture(relief, UV).rg * 2.0 - 1.0) * 1.15;
		vec3 n = normalize(turned + (INV_VIEW_MATRIX * vec4(TANGENT * nm.x + BINORMAL * nm.y, 0.0)).xyz);
		float side = dot(n, normalize(vec3(lit.y, 0.35, lit.z)));
		float open = 0.34 + 0.50 * max(side, 0.0) + 0.24 * max(n.y, 0.0) - 0.20 * max(-n.y, 0.0);
		EMISSION = c * room_daylight(lit.x) * open;
		AO = mix(1.0, 0.30, house_day.a);
		AO_LIGHT_AFFECT = 0.0;
	}
	float silver = 0.0;
	if (glass > 0.0) {       // the pane of tools/furniture/more.py mirror(): a rounded oblong
		vec2 pane = pow(abs(vec2(at.x, at.y - 0.60) / vec2(0.180, 0.258)), vec2(4.0));
		silver = (1.0 - smoothstep(0.97, 1.0, pane.x + pane.y)) * step(0.9, face.z) * (1.0 - smoothstep(0.03, 0.08, c.r - c.b));   // not the cloth over it
	}
	EMISSION *= 1.0 - silver;
	ALBEDO = mix(c, vec3(0.80, 0.84, 0.84), silver);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15 * (1.0 - silver);
	ROUGHNESS = mix(f.x, 0.02, silver);
	METALLIC = max(f.y, silver);
	AO = mix(AO, 1.0, max(METALLIC, 1.0 - f.x) * step(0.5, lit.w));     // what shines shows the room (RoomMirrors)
	SPECULAR = 0.4;
}

void light() {
	float k = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float part = mix(1.0, 0.25, house_day.a * lit.w);     // the day is in EMISSION already
	DIFFUSE_LIGHT += k * LIGHT_COLOR / PI * part;
	float s = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(120.0, 6.0, ROUGHNESS));
	SPECULAR_LIGHT += s * k * LIGHT_COLOR * (1.0 - ROUGHNESS) * 0.35;
}
