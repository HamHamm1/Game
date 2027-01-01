// The owner's trees. SPRAYS = the small pictures of blossom or needles over the crown
// (tools/trees/dress.py); without it, trunk, branches and the inside of the crown.
#include "res://src/world/shaders/clouds.gdshaderinc"

uniform float base_y = -0.95;
uniform float tall = 1.9;
uniform float sway = 0.05;       // metres at the top, in a full breeze
uniform float flutter = 0.01;
uniform float wind = 0.5;
uniform float needles = 0.0;     // 1 = a pine
uniform vec3 petal = vec3(1.0);  // the season (SeasonFx)
uniform float petal_mix = 0.0;
uniform float snow = 0.0;
#ifdef SPRAYS
uniform sampler2D spray : source_color, filter_linear_mipmap, repeat_disable;
varying flat float own;
#else
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
#endif
varying vec3 cloud;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	float k = clamp((VERTEX.y - root.y - base_y * size) / (tall * size), 0.0, 1.0);
	cloud = under_clouds(root.xz, TIME);
	float gust = 0.5 + 0.5 * sin(TIME * 0.8 - root.x * 0.19 - root.z * 0.13);
	float mine = sin(TIME * 2.0 + root.x * 1.7 + root.z * 2.3);
	vec3 place = VERTEX;
	VERTEX.xz += vec2(0.86, 0.50) * (0.75 * gust + 0.25 * mine) * sway * wind * k * k;
#ifdef SPRAYS
	own = fract(sin(dot(place, vec3(12.9, 78.2, 37.7))) * 437.5);
	float leaf = sin(TIME * (2.5 + own * 2.0) + dot(place, vec3(3.0, 2.0, 4.0)));
	vec2 o = UV2 * size;
	float t = leaf * (0.05 + 0.10 * wind * gust);      // each spray rocks a little
	o = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * o;
	vec3 side = INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(mix(INV_VIEW_MATRIX[1].xyz, vec3(0.0, 1.0, 0.0), needles * 0.6));
	VERTEX += side * o.x + up * o.y;
	VERTEX.y += leaf * flutter;
#else
	at = (place - root) / size;
#endif
}

void fragment() {
	float open = mix(mix(0.52, 0.34, needles), 1.0, smoothstep(0.10, 0.80, COLOR.a));
	vec3 up_dir = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 c;
#ifdef SPRAYS
	vec4 t = texture(spray, UV);
	vec2 px = fwidth(UV) * vec2(1024.0, 512.0);
	float far = clamp(log2(max(max(px.x, px.y), 1.0)) * 0.5, 0.0, 1.0);   // small in the distance: keep it full
	ALPHA = t.a * (1.0 + far * mix(1.2, 0.7, needles));
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	float light = dot(t.rgb, vec3(0.35, 0.50, 0.15));
	float green = smoothstep(0.0, 0.10, t.g - t.r);
	vec3 bloom = mix(mix(vec3(0.60, 0.34, 0.37), vec3(1.0, 0.86, 0.86), smoothstep(0.06, 0.48, light)), vec3(0.34, 0.27, 0.16) + light * 0.3, green * 0.5);
	bloom = mix(bloom, petal * (0.25 + light * 1.1) * mix(1.0, 0.8, green), petal_mix);
	bloom *= 0.92 + own * 0.16;
	vec3 pine = mix(vec3(0.028, 0.070, 0.034), vec3(0.155, 0.215, 0.075), clamp(light * 1.7 - 0.22 + (0.5 - UV.y) * 0.45, 0.0, 1.0));
	pine *= mix(vec3(0.82, 0.96, 1.08), vec3(1.14, 1.03, 0.82), own);
	c = mix(bloom, pine, needles);
	float lie = snow * smoothstep(0.1, 0.8, up_dir.y) * mix(0.9, smoothstep(0.75, 0.35, UV.y), needles);
	BACKLIGHT = c * mix(0.45, 0.22, needles) * open;
#else
	float crown = mix(smoothstep(0.58, 0.68, COLOR.r) * smoothstep(0.50, 0.58, COLOR.b / max(COLOR.r, 0.01)), smoothstep(0.0, 0.03, COLOR.g - COLOR.r), needles);
	vec3 inner = mix(mix(vec3(0.50, 0.33, 0.35), petal * 0.5, petal_mix), vec3(0.040, 0.070, 0.032), needles);
	// Bark: long plates with dark cracks between them, pale lichen on the weather side.
	float turn = atan(at.z, at.x);
	vec2 b = vec2(turn * 0.45 + at.x * 1.6 + at.z * 1.1, at.y * 0.55);
	float plate = texture(grain, b * vec2(5.0, 1.0)).r;
	float fine = texture(grain, b * vec2(17.0, 5.0) + 0.3).r;
	float crack = smoothstep(0.30, 0.58, plate * 0.65 + fine * 0.35);
	vec3 bark = mix(vec3(0.045, 0.032, 0.026), mix(vec3(0.20, 0.155, 0.125), vec3(0.25, 0.165, 0.115), needles), crack) * (0.75 + 0.5 * fine);
	float moss = smoothstep(0.52, 0.72, texture(grain, at.xz * 0.9 + at.y * 0.6).r) * smoothstep(-0.3, 0.6, up_dir.y + 0.3);
	bark = mix(bark, vec3(0.20, 0.24, 0.13) * (0.6 + 0.8 * fine), moss * 0.55);
	c = mix(bark, inner, crown);
	float lie = snow * smoothstep(0.35, 0.9, up_dir.y);
	vec3 bump = vec3(dFdx(crack + fine * 0.5), dFdy(crack + fine * 0.5), 0.0);
	NORMAL = normalize(NORMAL - bump * vec3(0.9, -0.9, 0.0) * (1.0 - crown) * clamp(2.0 / -VERTEX.z, 0.0, 1.0));
#endif
	c *= open * mix(vec3(0.90, 0.96, 1.06), vec3(1.0), COLOR.a);
	c = mix(c, vec3(0.60, 0.64, 0.70), lie * 0.9);
	ALBEDO = c * cloud;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
