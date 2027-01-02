shader_type spatial;
// Window paper with the day behind it: fibres, brighter where the sky is, and the soft
// shadow of the bamboo outside, which moves a little.
render_mode unshaded, cull_disabled;
uniform sampler2D leaves : filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 light : source_color = vec4(1.0);
uniform float day = 1.0;
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 p = vec2(place.x + place.z, place.y);
	float sway = sin(TIME * 0.5 + p.x) * 0.012 + sin(TIME * 1.3 + p.x * 2.0) * 0.004;
	float shade = texture(leaves, vec2(p.x * 0.42 + sway * p.y, 1.0 - (p.y - 0.25) * 0.50)).r;
	float fibre = texture(grain, p * vec2(3.0, 7.0)).r - 0.5;
	float sky = mix(0.50, 1.0, smoothstep(0.3, 2.0, p.y));
	// Brightest where the eye looks straight through the paper.
	float through = mix(0.80, 1.08, smoothstep(0.1, 0.95, abs(dot(NORMAL, VIEW))));
	ALBEDO = light.rgb * through * sky * (1.0 + fibre * 0.16) * mix(vec3(1.0), mix(vec3(0.34, 0.37, 0.33), vec3(1.0), shade), 0.35 + 0.60 * day);
}
