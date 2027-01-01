shader_type spatial;
// Daylight let in by a window: `lattice` > 0 = the patch on the floor with the shadow of
// its bars, 0 = the beam hanging in the air.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
uniform vec3 colour : source_color = vec3(1.0, 0.88, 0.66);
uniform float strength = 0.3;
uniform float lattice = 0.0;     // bars across
uniform float rails = 0.0;       // bars along

void fragment() {
	vec2 q = UV;                 // x across the window, y 0 at the window .. 1 far into the room
	float blur = mix(0.05, 0.22, q.y);
	float side = smoothstep(0.0, blur, q.x) * smoothstep(1.0, 1.0 - blur, q.x);
	float a = side * smoothstep(0.0, 0.10, q.y) * (1.0 - smoothstep(0.35, 1.0, q.y));
	if (lattice > 0.0) {
		float bx = abs(fract(q.x * lattice) - 0.5) * 2.0;
		float by = abs(fract(q.y * rails) - 0.5) * 2.0;
		a *= 1.0 - 0.55 * smoothstep(0.72 - blur, 0.95, bx) * (1.0 - q.y * 0.5);
		a *= 1.0 - 0.45 * smoothstep(0.78 - blur, 0.97, by) * (1.0 - q.y * 0.5);
	} else {
		a *= 0.75 + 0.25 * sin(q.x * 9.0 + TIME * 0.2);
	}
	ALBEDO = colour * a * strength;
}
