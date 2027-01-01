// Shadows of passing clouds over the village: soft, a few houses wide, never black.
global uniform float cloud_shade;   // 0 none (night, a grey sky) .. 1 a sunny day

float _cloud_cell(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float _cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(_cloud_cell(i), _cloud_cell(i + vec2(1.0, 0.0)), f.x),
		mix(_cloud_cell(i + vec2(0.0, 1.0)), _cloud_cell(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 under_clouds(vec2 xz, float time) {
	vec2 p = (xz + vec2(0.86, 0.50) * mod(time, 4000.0) * 0.55) * 0.055;
	float n = _cloud_noise(p) * 0.68 + _cloud_noise(p * 2.3 + 7.0) * 0.32;
	return mix(vec3(1.0), vec3(0.56, 0.63, 0.76), smoothstep(0.46, 0.66, n) * cloud_shade);
}
