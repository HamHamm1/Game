shader_type spatial;
// The shade where a thing stands on the ground: a dark patch the size of its foot, soft
// at the edge. The quad's scale says how big; `soft` metres of it are edge.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform float strength = 0.55;
uniform float soft = 0.16;
uniform bool oval = false;
instance uniform float fade = 1.0;
varying vec2 size;

void vertex() {
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz)) * 0.5;
}

void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float d;
	if (oval) {
		d = 1.0 - smoothstep(0.1, 1.0, length(q));
	} else {
		vec2 m = max(q * size - (size - 2.0 * soft), 0.0) / (2.0 * soft);
		d = 1.0 - smoothstep(0.0, 1.0, length(m));
	}
	ALBEDO = vec3(0.025, 0.018, 0.015);
	ALPHA = d * strength * fade;
}
