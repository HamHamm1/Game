shader_type spatial;
// The owner's plants, moving: colour comes from the model's own vertices; only their
// positions sway. Whole plants lean with passing gusts, leaves flutter, and low plants
// part around the player's feet. Shade is painted in: dark at the roots and deep inside
// a crown, light where leaves are thin and the sun is behind them.
render_mode cull_disabled, world_vertex_coords;
#include "res://src/world/shaders/clouds.gdshaderinc"
#include "res://src/world/shaders/through.gdshaderinc"
#include "res://src/world/shaders/wind.gdshaderinc"

uniform float base_y = -0.95;    // the model's lowest point and height (mesh units)
uniform float tall = 1.9;
uniform float wide = 0.9;        // half its width
uniform float sway = 0.05;       // metres at the top, in a full breeze
uniform float flutter = 0.01;
uniform float part = 0.0;        // metres pushed aside by the player
uniform float wind = 0.5;
// The season (SeasonFx): blossom recoloured, green tinted, snow settling on top.
uniform vec3 petal = vec3(1.0);
uniform float petal_mix = 0.0;
uniform vec3 green = vec3(1.0);
uniform float snow = 0.0;
uniform float low = 0.0;         // 1 = grass and flowers: snow gathers on the tips
uniform vec3 walker = vec3(0.0, -100.0, 0.0);

varying float lie;   // how much snow lies here
varying vec3 cloud;
varying float open;  // how much sky this part of the plant sees

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	float k = clamp((VERTEX.y - root.y - base_y * size) / (tall * size), 0.0, 1.0);
	lie = snow * mix(smoothstep(0.05, 0.75, NORMAL.y), smoothstep(0.35, 0.95, k), low);
	float out_ = clamp(length(VERTEX.xz - root.xz) / (wide * size), 0.0, 1.0);
	open = mix(0.50 + 0.48 * smoothstep(0.1, 0.9, out_ * 0.7 + k * 0.45), 0.28 + 0.56 * smoothstep(0.0, 0.8, k), low);
	// Blades are lit like the meadow they make, not each by its own facing.
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), low * 0.65));
	cloud = under_clouds(root.xz, TIME);
	k *= k;
	float gust = gust_at(root.xz, TIME);
	float own = sin(TIME * 2.0 + root.x * 1.7 + root.z * 2.3);
	vec2 push = vec2(0.86, 0.50) * (1.15 * gust + 0.25 * own) * sway * wind;
	float leaf = sin(TIME * 5.5 + dot(VERTEX, vec3(6.0, 4.0, 7.0))) * flutter * (0.35 + wind * gust);
	vec2 away = root.xz - walker.xz;
	float near = 1.0 - smoothstep(0.15, 0.95, length(away));
	near *= 1.0 - smoothstep(0.8, 1.6, abs(root.y - walker.y));
	push += normalize(away + vec2(0.001)) * near * part;
	VERTEX.xz += push * k + leaf * k * vec2(0.7, -0.7);
	VERTEX.y += leaf * k * 0.6 - near * part * k * 0.5;
	open += low * k * gust * wind * 0.12;   // a gust runs silver over the grass
}

void fragment() {
	// Blossom is the bright red-leaning part of the model's own colours.
	float b = smoothstep(0.30, 0.50, COLOR.r) * step(COLOR.g, COLOR.r) * petal_mix;
	vec3 c = mix(COLOR.rgb * mix(green, vec3(1.0), step(COLOR.g, COLOR.r)), petal * COLOR.r * 1.18, b);
	// Bark is nearly black in the models: let some of its brown show.
	float bark = (1.0 - low) * step(COLOR.g, COLOR.r) * (1.0 - smoothstep(0.10, 0.28, COLOR.r));
	c = mix(c, c * 2.2 + vec3(0.055, 0.042, 0.032), bark);
	c *= mix(vec3(0.86, 0.95, 1.06), vec3(1.05, 1.02, 0.90), clamp(open, 0.0, 1.0)) * open;
	// Sunlit blades are yellow-green, not neon: take the edge off the model's green.
	float leafy = low * step(COLOR.r, COLOR.g);
	c = mix(c, vec3(dot(c, vec3(0.35, 0.55, 0.1))) * vec3(0.84, 0.92, 0.42), leafy * 0.36);
	// Young grass is duller than the model, and blossom is nearly white with a breath of pink.
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))) * mix(vec3(1.0), vec3(1.04, 1.0, 0.86), low), c, 0.80);
	float bloom = (1.0 - low) * step(COLOR.g, COLOR.r) * smoothstep(0.28, 0.5, COLOR.r);
	c = mix(c, vec3(dot(c, vec3(0.4, 0.4, 0.2))) * vec3(1.16, 1.00, 0.93), bloom * 0.6);
	c = mix(c, vec3(0.50, 0.54, 0.61), lie * 0.85);
	c *= cloud;
	ALBEDO = c;
	if (low > 0.5 && !FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = c * mix(0.28, 0.20, low) * (1.0 - lie);
	// Blades and petals with the sun behind them, most at the tips.
	vec3 passes = c * mix(vec3(1.0), vec3(1.30, 1.18, 0.55), step(COLOR.r, COLOR.g));
	EMISSION = passes * sun_through((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz, smoothstep(0.45, 0.95, open) * (1.0 - lie) * mix(0.35, 0.85, low));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
