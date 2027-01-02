shader_type spatial;
// Lamp paper with a flame inside: brightest where the eye looks straight through it, darker
// and redder towards the edges, where the light goes a longer way through the paper.
render_mode unshaded, cull_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 light : source_color = vec4(1.0);
uniform float lit = 0.0;         // 0 by day
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float fibre = texture(grain, vec2(place.x + place.z, place.y) * vec2(3.0, 7.0)).r - 0.5;
	vec3 deep = mix(vec3(1.0), mix(vec3(0.62, 0.44, 0.28), vec3(1.10, 1.06, 1.0), smoothstep(0.1, 0.95, facing)), 0.35 + 0.65 * lit);
	ALBEDO = light.rgb * deep * (1.0 + fibre * 0.18);
	// The flame is brighter than white: this is what the glow in the picture starts from.
	ALBEDO *= 1.0 + lit * 1.1 * smoothstep(0.35, 0.95, facing);
}
