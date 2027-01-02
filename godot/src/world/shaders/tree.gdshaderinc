// The owner's trees. SPRAYS = the small pictures of blossom or needles over the crown
// (tools/trees/dress.py); without it, trunk, branches and the inside of the crown.
#include "res://src/world/shaders/clouds.gdshaderinc"
#include "res://src/world/shaders/through.gdshaderinc"
#include "res://src/world/shaders/wind.gdshaderinc"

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
varying float shine;
#else
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D wear_map : filter_linear_mipmap, repeat_enable;   // tools/make_wear.py
uniform float wet = 0.0;
uniform sampler2D wear_relief : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying flat float big;
#endif
varying vec3 cloud;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	float k = clamp((VERTEX.y - root.y - base_y * size) / (tall * size), 0.0, 1.0);
	cloud = under_clouds(root.xz, TIME);
	vec3 place = VERTEX;
	vec3 here = (place - root) / size;
	// The wind: the whole tree leans with each gust that crosses the village, its boughs
	// ride up and down after it, each in its own time, and the sprays shiver on them.
	float far_out = smoothstep(0.12, 0.85, length(here.xz)) * smoothstep(0.25, 0.6, k);
	float gust = gust_at(place.xz - vec2(0.86, 0.50) * k * size, TIME);
	float mine = sin(TIME * 1.7 + root.x * 1.7 + root.z * 2.3);
	float limb = dot(here, vec3(3.1, 1.3, 2.7)) + root.x * 2.0;
	float bob = sin(TIME * 2.1 + limb) * 0.6 + sin(TIME * 3.3 + limb * 1.7) * 0.4;
	vec3 lean = vec3(0.86, 0.0, 0.50) * (gust * 1.5 + mine * 0.3) * k * k;
	lean += vec3(0.5, 1.0, -0.4) * bob * far_out * (0.35 + 0.95 * gust) * 0.55;
	lean.y -= gust * far_out * 0.35;
	VERTEX += lean * sway * wind * size * 0.38;      // big trees swing wider
#ifdef SPRAYS
	shine = gust * wind;
	own = COLOR.g;
	float leaf = sin(TIME * (3.2 + own * 2.6) + own * 40.0 + limb * 2.0);
	vec2 o = UV2 * size;
	vec3 side = INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(mix(INV_VIEW_MATRIX[1].xyz, vec3(0.0, 1.0, 0.0), 0.5));
	// A sprig grows out of the crown: turn the picture the way the crown faces there.
	vec2 grow = vec2(dot(NORMAL, side), dot(NORMAL, up) + mix(-0.35, 0.55, needles));
	grow = mix(vec2(0.0, 1.0), normalize(grow + vec2(0.001, 0.0)), COLOR.b);
	o = vec2(o.x * grow.y + o.y * grow.x, -o.x * grow.x + o.y * grow.y);
	float t = (leaf * (0.10 + 0.36 * gust) - gust * 0.34 * dot(side, vec3(0.86, 0.0, 0.50))) * wind * mix(1.0, 0.7, needles);
	o = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * o;
	VERTEX += side * o.x + up * o.y;
	VERTEX.y += leaf * flutter * (0.4 + gust);
#else
	at = here;
	big = size;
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
	ALPHA = t.a * (1.0 + far * mix(0.75, 0.30, needles));
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	float light = dot(t.rgb, vec3(0.35, 0.50, 0.15));
	float seen = light;
	light = mix(light, 0.31, far * 0.55 * (1.0 - needles));   // no glitter in the distance
	float green = smoothstep(0.0, 0.10, t.g - t.r) * (1.0 - far * 0.6);
	float bough = COLOR.r;                                   // whole boughs differ a little
	float deep = 1.0 - smoothstep(0.15, 0.75, COLOR.a);
	vec3 bloom = mix(vec3(0.50, 0.215, 0.275), vec3(1.0, 0.84, 0.855), smoothstep(0.08, 0.50, light));
	bloom = mix(bloom, bloom * vec3(0.98, 0.74, 0.80), smoothstep(0.35, 0.8, bough) * 0.55 + deep * 0.45);
	bloom = mix(bloom, vec3(0.20, 0.135, 0.075) + light * vec3(0.20, 0.22, 0.05), green * 0.75);
	vec3 turned = petal * (0.02 + seen * 1.75) * mix(1.0, 0.75, green) * mix(vec3(0.72, 0.60, 0.80), vec3(1.30, 1.65, 0.95), bough * 0.55 + own * 0.45) * mix(1.0, 0.6, deep);
	bloom = mix(bloom, turned, petal_mix);
	bloom *= 0.88 + own * 0.20;
	float tip = clamp(light * 2.1 - 0.30 + (0.5 - UV.y) * 0.35, 0.0, 1.0);
	vec3 pine = mix(vec3(0.022, 0.058, 0.034), vec3(0.175, 0.235, 0.075), tip * mix(1.0, 0.45, deep));
	pine *= mix(vec3(0.78, 0.95, 1.10), vec3(1.22, 1.06, 0.78), bough * 0.7 + own * 0.3);
	c = mix(bloom, pine, needles) * (1.0 + shine * 0.16);     // a gust turns the leaves' pale side
	float lie = snow * smoothstep(0.1, 0.8, up_dir.y) * mix(0.9, smoothstep(0.75, 0.35, UV.y), needles);
	// A low sun strikes blossom full on: it stays a flower and does not turn into a lamp.
	float struck = (1.0 - needles) * (1.0 - smoothstep(0.18, 0.45, sun_way.y)) * smoothstep(0.3, 1.2, sun_tint.r);
	c *= 1.0 - 0.24 * struck * smoothstep(0.25, 0.7, c.r);
	BACKLIGHT = c * mix(0.45, 0.22, needles) * open * (1.0 - 0.5 * struck);
	// Thin at the rim of the crown, thick in its middle.
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	float thin = smoothstep(0.35, 0.95, COLOR.a) * mix(0.35, 1.0, rim) * (1.0 - lie);
	vec3 passes = c * mix(vec3(1.10, 0.90, 0.82), vec3(1.35, 1.20, 0.55), max(needles, green));
	EMISSION = passes * cloud * (1.0 - 0.55 * struck) * sun_through((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz, thin * mix(1.10, 0.65, needles));
#else
	float crown = mix(smoothstep(0.58, 0.68, COLOR.r) * smoothstep(0.50, 0.58, COLOR.b / max(COLOR.r, 0.01)), smoothstep(0.0, 0.03, COLOR.g - COLOR.r), needles);
	vec3 inner = mix(mix(vec3(0.30, 0.165, 0.18), petal * 0.28, petal_mix), vec3(0.018, 0.036, 0.020), needles);
	// Bark: long plates with dark cracks between them, pale lichen on the weather side.
	// Laid on from two sides and blended, so a crooked trunk does not drag it out of shape.
	vec3 gn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 part = pow(abs(gn.xz) + 0.01, vec2(5.0));
	part /= part.x + part.y;
	vec3 m = at * big;                       // metres
	vec2 pa = vec2(m.z, m.y);
	vec2 pb = vec2(m.x + 5.3, m.y);
	float plate = texture(grain, pa * vec2(3.4, 0.62)).r * part.x + texture(grain, pb * vec2(3.4, 0.62)).r * part.y;
	vec3 wa = texture(wear_map, pa * vec2(4.1, 1.5)).rgb * part.x + texture(wear_map, pb * vec2(4.1, 1.5)).rgb * part.y;
	// Cherry bark also has short pale lines lying across it.
	float across = texture(wear_map, (part.x > 0.5 ? pa : pb) * vec2(0.9, 8.0)).b;
	float fine = wa.b;
	float crack = smoothstep(0.24, 0.62, plate * 0.50 + wa.r * 0.28 + fine * 0.22) * (1.0 - wa.g * 0.55);
	vec3 bark = mix(vec3(0.075, 0.056, 0.046), mix(vec3(0.27, 0.215, 0.18), vec3(0.31, 0.21, 0.15), needles), crack) * (0.55 + 0.9 * fine);
	bark *= 1.0 + smoothstep(0.60, 0.72, across) * (1.0 - needles) * 0.45 * crack;
	float moss = smoothstep(0.52, 0.72, texture(grain, at.xz * 0.9 + at.y * 0.6).r) * smoothstep(-0.3, 0.6, up_dir.y + 0.3);
	bark = mix(bark, vec3(0.20, 0.24, 0.13) * (0.6 + 0.8 * fine), moss * 0.55);
	c = mix(bark, inner, crown);
	float lie = snow * smoothstep(0.35, 0.9, up_dir.y);
	// Plates stand out between the cracks: how the bark changes a little to the side.
	vec2 side_uv = part.x > 0.5 ? pa : pb;
	float next = texture(grain, (side_uv + vec2(0.012, 0.0)) * vec2(3.4, 0.62)).r;
	float here = texture(grain, side_uv * vec2(3.4, 0.62)).r;
	vec2 rough_slope = (texture(wear_relief, side_uv * vec2(4.1, 1.5)).ba * 2.0 - 1.0) * 0.5;
	rough_slope.x += clamp((next - here) * 5.0, -0.7, 0.7);
	// Fades out where the two sides meet, so no edge shows down the trunk.
	rough_slope *= smoothstep(0.0, 0.5, abs(part.x - part.y));
	vec3 tilt = part.x > 0.5 ? vec3(0.0, rough_slope.y, rough_slope.x) : vec3(rough_slope, 0.0);
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(tilt, 0.0)).xyz * (1.0 - crown) * clamp(4.0 / -VERTEX.z, 0.0, 1.0));
#endif
	c *= open * mix(vec3(0.90, 0.96, 1.06), vec3(1.0), COLOR.a);
	c = mix(c, vec3(0.60, 0.64, 0.70), lie * 0.9);
	ALBEDO = c * cloud;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
#ifndef SPRAYS
	// Plates are a little smooth, cracks and lichen dull; rain blackens bark and makes it shine.
	float gloss = crack * (1.0 - moss) * (1.0 - crown);
	float soaked = wet * (1.0 - crown) * (1.0 - snow);
	ALBEDO *= 1.0 - soaked * 0.40;
	ROUGHNESS = mix(0.98 - gloss * 0.26 + (fine - 0.5) * 0.25, 0.84 - gloss * 0.24, soaked);
	SPECULAR = mix(0.1 + gloss * 0.1, 0.22, soaked);
#endif
}
