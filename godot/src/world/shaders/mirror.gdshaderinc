// The village as the water sees it (Mirror).
global uniform mat4 mirror_view;
global uniform float mirror_on;
uniform sampler2D mirror : source_color, hint_default_black, filter_linear, repeat_disable;

// What comes from direction `r` (world), for RADIANCE: a = how much to believe it.
vec4 mirrored(vec3 r, float amount) {
	r.y = max(r.y, 0.01);
	vec4 p = mirror_view * vec4(r, 0.0);
	vec2 uv = p.xy / max(p.w, 0.0001) * vec2(0.5, -0.5) + 0.5;
	return vec4(texture(mirror, clamp(uv, 0.002, 0.998)).rgb, step(0.0001, p.w) * mirror_on * amount);
}
