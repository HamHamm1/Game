// The eyes of the villagers, drawn from where on the face a point is (UV2, tools/villagers):
// sharp at any distance. Measures are in millimetres, x away from the nose.
uniform vec3 eye_tone = vec3(0.085, 0.040, 0.020);
uniform vec4 eye_shape = vec4(1.0, 1.0, 0.08, 0.5);   // width, how open, how the outer corner rises, lashes
uniform float eye_age = 0.0;                          // heavy lids, duller white

const vec2 EYE_MIDDLE = vec2(-6.2, 100.5);            // between the eyes: x, height above 1.45 m
const float EYE_APART = 31.8;

float eye_band(float d, float wide, float soft) { return 1.0 - smoothstep(wide - soft, wide + soft, abs(d)); }

// Returns the colour of the skin `c` with the eye over it; `wet` = 1 on the eye itself.
vec3 draw_eyes(vec3 c, vec2 face, float lids, vec2 gaze, out float wet) {
	wet = 0.0;
	vec2 f = vec2(face.x * 200.0 - 100.0, (1.0 - face.y) * 200.0) - EYE_MIDDLE;
	float side = sign(f.x);
	vec2 p = vec2(f.x * side - EYE_APART, f.y);
	float soft = clamp(length(fwidth(f)) * 0.6, 0.12, 3.0);
	if (abs(p.x) > 21.0 || abs(p.y) > 14.0) {
		return c;
	}
	float skin = smoothstep(0.03, 0.09, c.r - c.b);     // never over hair
	p.y -= eye_shape.z * p.x;
	float w = 14.2 * eye_shape.x;
	float t = clamp(p.x / w, -1.0, 1.0);
	float tu = clamp((p.x + 1.2) / (w + 1.2 * sign(p.x + 1.2)), -1.0, 1.0);    // highest a little to the nose
	float tl = clamp((p.x - 2.0) / (w - 2.0 * sign(p.x - 2.0)), -1.0, 1.0);    // lowest a little outwards
	float low = -4.3 * eye_shape.y * (1.0 - pow(abs(tl), 2.3));
	float top = mix(6.4 * eye_shape.y * (1.0 - pow(abs(tu), 2.1)), low + 0.2, lids);
	float in_x = 1.0 - smoothstep(w - soft, w + soft, abs(p.x));
	float open = smoothstep(-soft, soft, min(top - p.y, p.y - low)) * in_x;

	// The white: shaded by the lid, warmer to the corners.
	vec3 ball = mix(vec3(0.50, 0.475, 0.455), vec3(0.44, 0.38, 0.32), eye_age * 0.6);
	ball = mix(ball, vec3(0.50, 0.27, 0.21), smoothstep(0.62, 1.0, abs(t)) * 0.6);
	ball = mix(ball, vec3(0.52, 0.19, 0.15), smoothstep(-w * 0.80, -w * 0.94, p.x));
	// The iris: dark rim, lighter at the foot, fine threads.
	vec2 o = vec2(p.x - gaze.x * side, p.y - 0.7 - gaze.y);
	float r = length(o) / 6.1;
	float a = atan(o.y, o.x);
	float threads = 0.5 + 0.5 * sin(a * 23.0 + sin(a * 9.0) * 2.0);
	vec3 iris = eye_tone * mix(0.35, 1.45, smoothstep(0.7, -0.9, o.y / 6.1)) * mix(0.82, 1.12, threads * smoothstep(0.4, 0.7, r));
	iris *= 1.0 - 0.72 * smoothstep(0.74, 0.98, r);
	iris = mix(vec3(0.006, 0.005, 0.005), iris, smoothstep(0.40, 0.50, r));
	ball = mix(iris, ball, smoothstep(1.0 - soft * 0.2 - 0.05, 1.0 + soft * 0.2 + 0.03, r));
	ball *= 1.0 - 0.58 * exp(-max(top - p.y, 0.0) / 1.9);
	// Two lights in it, on the same side in both eyes.
	vec2 g = vec2(o.x * side, o.y);
	float glint = 1.0 - smoothstep(1.35 - soft, 1.35 + soft, length((g - vec2(-2.2, 2.3)) * vec2(1.0, 0.85)));
	glint += 0.35 * (1.0 - smoothstep(0.7 - soft, 0.7 + soft, length(g - vec2(2.3, -2.5))));
	ball = mix(ball, vec3(0.95), clamp(glint, 0.0, 1.0) / (1.0 + max(soft - 0.25, 0.0) * 3.0));

	// Round it: the hollow under the brow, the fold of the lid, lashes.
	vec3 dark = vec3(0.010, 0.006, 0.005);
	vec3 deep = c * vec3(0.62, 0.45, 0.38);
	float near_x = 1.0 - smoothstep(w * 0.75, w * 1.12, abs(p.x));
	vec3 s = mix(c, deep, 0.30 * exp(-pow((p.y - top - 1.5) / 3.0, 2.0)) * near_x);
	s = mix(s, deep, 0.16 * exp(-pow((p.y - low + 2.2) / 1.6, 2.0)) * near_x * (1.0 + eye_age * 1.5));
	float fold = top + mix(2.5, 1.5, eye_age) + 0.5 * t;
	s = mix(s, deep * 0.8, eye_band(p.y - fold, 0.28, 0.45 + soft) * near_x * (0.62 + eye_age * 0.2) * (1.0 - lids * 0.5));
	s = mix(s, ball, open);
	wet = open * skin;
	float thick = max(mix(0.35, 0.95, smoothstep(-1.0, 0.7, t)) * (0.75 + eye_shape.w * 0.7), soft * 0.9);   // seen from afar too
	float line = eye_band(p.y - top - thick * 0.45, thick, soft) * in_x;
	float wing = smoothstep(w * 0.80, w * 0.95, p.x) * (1.0 - smoothstep(w * 1.0, w * (1.02 + eye_shape.w * 0.2), p.x));
	line = max(line, eye_band(p.y - (p.x - w) * 0.45 - 0.5, thick * 0.8, soft) * wing);
	s = mix(s, dark, line * (0.80 + 0.16 * eye_shape.w) * (1.0 - eye_age * 0.25));
	s = mix(s, dark * 3.0, eye_band(p.y - low + 0.25, 0.22, 0.25 + soft) * in_x * smoothstep(-0.7, 0.6, t) * (0.28 + 0.25 * eye_shape.w));
	return mix(c, s, skin);
}
