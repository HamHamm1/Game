// Age on every surface: the same noise at a large, a middle and a fine size. The sizes do not
// divide each other and each is turned, so nothing is seen to repeat (tools/make_wear.py).
uniform sampler2D wear_map : filter_linear_mipmap, repeat_enable;   // r clouds, g cracks, b grit
uniform float worn = 1.0;        // 0 = as the model came (LOW outdoors)

const mat2 TURN_A = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819));
const mat2 TURN_B = mat2(vec2(0.423, 0.906), vec2(-0.906, 0.423));

// The side of the noise a face looks at; `n` = its direction, `p` = where it is, in metres.
vec2 wear_side(vec3 p, vec3 n) {
	vec3 w = abs(n);
	return w.y > max(w.x, w.z) ? p.xz : (w.x > w.z ? p.zy + 3.7 : p.xy + 9.1);
}

// x = large (stains, metres across), y = middle (blotches), z = fine (grit), all around 0.5;
// w = cracks.
vec4 wear_at(vec2 p) {
	vec4 o;
	o.x = texture(wear_map, TURN_A * p * 0.137).r;
	vec3 m = texture(wear_map, TURN_B * p * 0.61).rgb;
	o.y = m.r;
	o.z = texture(wear_map, p * 2.3).b;
	// Cracks come in places, not everywhere.
	o.w = m.g * smoothstep(0.50, 0.62, o.x * 0.6 + texture(wear_map, TURN_B * p * 0.23 + 0.4).r * 0.4);
	return o;
}

uniform sampler2D wear_relief : filter_linear_mipmap, repeat_enable;   // slopes: rg cracks, ba grit

// How the surface tilts there, along the two ways of wear_side. `crack` = w of wear_at.
vec2 wear_slope(vec2 p, float crack) {
	vec4 t = texture(wear_relief, TURN_B * p * 0.61) * 2.0 - 1.0;
	vec2 split = t.rg * TURN_B;
	vec2 dent = t.ba * TURN_B;
	vec2 grit = texture(wear_relief, p * 2.3).ba * 2.0 - 1.0;
	return split * min(crack * 3.0, 1.0) * 1.3 + dent * 0.35 + grit * 0.45;
}

// The same tilt as a direction in the world, to be taken from the normal.
vec3 wear_tilt(vec2 slope, vec3 n) {
	vec3 w = abs(n);
	return w.y > max(w.x, w.z) ? vec3(slope.x, 0.0, slope.y) : (w.x > w.z ? vec3(0.0, slope.y, slope.x) : vec3(slope, 0.0));
}
