shader_type spatial;
// The glow in the air around a lit lantern. Turns to the viewer and stands a little in
// front of the lantern, so nothing cuts it in half.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 colour : source_color = vec3(1.0, 0.62, 0.28);
uniform float strength = 0.0;

varying flat float core;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec4 mid = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	core = mix(0.85, 3.0, smoothstep(3.0, 14.0, length(mid.xyz)));   // close by, the lantern itself is seen
	mid.xyz *= 1.0 - min(0.35 / max(length(mid.xyz), 0.5), 0.5);
	float breathe = 1.0 + 0.04 * sin(TIME * 2.3 + MODEL_MATRIX[3].x * 3.0) + 0.03 * sin(TIME * 7.1 + MODEL_MATRIX[3].z);
	mid.xy += VERTEX.xy * size * breathe;
	POSITION = PROJECTION_MATRIX * mid;
}

void fragment() {
	float d = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = colour * (d * d * 0.35 + pow(d, 6.0) * 0.5 + pow(d, 9.0) * core) * strength;
}
