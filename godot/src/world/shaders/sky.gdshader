shader_type sky;
// Day/night sky for the whole game: horizon -> zenith gradient, sun or moon disc,
// drifting clouds, stars. Colours come from LightingProfile (SkyDome), so the sky,
// the fog and the light always agree. Two texture reads per pixel: phone-cheap.
uniform vec3 zenith : source_color = vec3(0.3, 0.5, 0.8);
uniform vec3 horizon : source_color = vec3(0.7, 0.8, 0.9);
uniform vec3 glow : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 ground : source_color = vec3(0.35, 0.30, 0.22);
uniform float cloud_cover = 0.4;   // 0 clear .. 1 overcast
uniform float night = 0.0;         // 0 day .. 1 night
uniform float moon = 1.0;          // how large, 1 = ordinary
uniform sampler2D noise_tex : repeat_enable, filter_linear;

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = max(d.y, 0.0);
	vec3 col = mix(horizon, zenith, 1.0 - pow(1.0 - up, 3.0));
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	float day = 1.0 - night;
	// Near the ground the air is thick: paler all round, and lit up under a low sun.
	float haze = pow(1.0 - up, 9.0);
	float low_sun = 1.0 - smoothstep(0.08, 0.5, LIGHT0_DIRECTION.y);
	col = mix(col, mix(horizon, glow, 0.55) * 1.08, haze * low_sun * (0.25 + 0.75 * s * s) * day * 0.8);
	col += glow * (pow(s, 6.0) * 0.16 + pow(s, 60.0) * 0.25 + pow(s, 500.0) * 0.35) * day;
	col += vec3(0.30, 0.36, 0.50) * (pow(s, 40.0) * 0.10 + pow(s, 400.0) * 0.18) * night;
	if (d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.22);
		float n = texture(noise_tex, uv * 0.11 + TIME * 0.0006).r * 0.65
			+ texture(noise_tex, uv * 0.33 - TIME * 0.0009).r * 0.35;
		float edge = mix(0.70, 0.12, cloud_cover);
		float c = smoothstep(edge, edge + 0.26, n) * smoothstep(0.02, 0.22, d.y);
		// Stars sit in fixed cells so they do not crawl; clouds hide them.
		if (night > 0.0) {
			vec2 g = d.xz / (d.y + 0.35) * 70.0;
			vec2 id = floor(g);
			float h = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);
			vec2 o = fract(vec2(h * 57.0, h * 113.0)) * 0.6 + 0.2;
			float star = smoothstep(0.16, 0.0, length(fract(g) - o)) * step(0.965, h) * (0.35 + 0.65 * fract(h * 331.0));
			col += vec3(star * night * (1.0 - c) * smoothstep(0.0, 0.3, d.y) * 0.8);
		}
		float disc = mix(smoothstep(0.9988, 0.9993, s), smoothstep(1.0 - 0.0010 * moon * moon, 1.0 - 0.0007 * moon * moon, s) * 0.8, night);
		col += mix(glow * 1.5, vec3(0.85, 0.88, 0.95), night) * disc * (1.0 - c);
		vec3 cc = mix(cloud_lit * 0.80, cloud_lit, smoothstep(edge + 0.45, edge, n)) + glow * pow(s, 8.0) * 0.2 * day;
		cc += glow * pow(s, 24.0) * (1.0 - smoothstep(edge + 0.05, edge + 0.3, n)) * 0.7 * day;   // thin edges light up near the sun
		col = mix(col, cc, c * 0.85);
	}
	// What the ground sends back up, for the light on undersides and walls.
	if (AT_CUBEMAP_PASS && d.y < 0.0) { col = mix(col, ground, smoothstep(0.0, -0.25, d.y)); }
	COLOR = col;
}
