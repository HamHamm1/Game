shader_type spatial;
// The owner's plants, moving: colour comes from the model's own vertices; only their
// positions sway. Whole plants lean with passing gusts, leaves flutter, and low plants
// part around the player's feet.
render_mode cull_disabled, world_vertex_coords;

uniform float base_y = -0.95;    // the model's lowest point and height (mesh units)
uniform float tall = 1.9;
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

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	float k = clamp((VERTEX.y - root.y - base_y * size) / (tall * size), 0.0, 1.0);
	lie = snow * mix(smoothstep(0.05, 0.75, NORMAL.y), smoothstep(0.35, 0.95, k), low);
	k *= k;
	float gust = 0.5 + 0.5 * sin(TIME * 0.8 - root.x * 0.19 - root.z * 0.13);
	float own = sin(TIME * 2.0 + root.x * 1.7 + root.z * 2.3);
	vec2 push = vec2(0.86, 0.50) * (0.75 * gust + 0.25 * own) * sway * wind;
	float leaf = sin(TIME * 5.5 + dot(VERTEX, vec3(6.0, 4.0, 7.0))) * flutter * (0.35 + wind * gust);
	vec2 away = root.xz - walker.xz;
	float near = 1.0 - smoothstep(0.15, 0.95, length(away));
	near *= 1.0 - smoothstep(0.8, 1.6, abs(root.y - walker.y));
	push += normalize(away + vec2(0.001)) * near * part;
	VERTEX.xz += push * k + leaf * k * vec2(0.7, -0.7);
	VERTEX.y += leaf * k * 0.6 - near * part * k * 0.5;
}

void fragment() {
	// Blossom is the bright red-leaning part of the model's own colours.
	float b = smoothstep(0.30, 0.50, COLOR.r) * step(COLOR.g, COLOR.r) * petal_mix;
	vec3 c = mix(COLOR.rgb * mix(green, vec3(1.0), step(COLOR.g, COLOR.r)), petal * COLOR.r * 1.18, b);
	ALBEDO = mix(c, vec3(0.50, 0.54, 0.61), lie * 0.85);
	ROUGHNESS = 1.0;
	SPECULAR = 0.3;
}
