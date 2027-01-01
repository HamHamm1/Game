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

uniform vec3 hills : source_color = vec3(0.25, 0.34, 0.44);   // far mountains, in shade
uniform vec3 woods : source_color = vec3(0.20, 0.26, 0.17);
uniform float mist = 0.4;          // how deep they stand in it

// The skyline of one range at this bearing: a few big shoulders with smaller ones on them.
float ridge(float turn, float seed, float rough) {
	return texture(noise_tex, vec2(turn * 2.0, seed)).r * 0.60 + texture(noise_tex, vec2(turn * 5.0, seed + 0.37)).r * 0.28
		+ texture(noise_tex, vec2(turn * 17.0, seed + 0.71)).r * 0.12 * rough;
}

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
	// Painted mountains behind the village, range behind range, each paler than the one before.
	if (!AT_CUBEMAP_PASS && d.y > -0.35 && d.y < 0.34) {
		float turn = atan(d.z, d.x) / TAU + 0.5;
		for (int i = 0; i < 4; i++) {
			float k = float(i) / 3.0;                       // 0 = the farthest
			float top = mix(0.305, 0.115, k) * (0.34 + 1.02 * ridge(turn + k * 0.23, 0.13 + k * 0.57, k));
			float m = smoothstep(top + 0.0016, top - 0.0016, d.y);
			if (m <= 0.0) { continue; }
			float into = clamp((top - d.y) / mix(0.13, 0.07, k), 0.0, 1.0);
			vec3 air = mix(horizon, glow * 0.95, 0.45 * low_sun * s * day);
			vec3 rock = mix(mix(hills, air, 0.66), hills, k * 0.85);
			rock *= 1.0 - 0.16 * k * texture(noise_tex, vec2(turn * 60.0, d.y * 9.0 + k)).r;
			rock += glow * 0.10 * day * (1.0 - into) * s;
			col = mix(col, mix(rock, air, smoothstep(0.1, 1.0, into) * mist), m);
		}
	}
	// The country beyond the last house: woods and fields going off into the haze, so that
	// the village stands in a valley and not on nothing.
	if (!AT_CUBEMAP_PASS && d.y < 0.06) {
		float turn = atan(d.z, d.x) / TAU + 0.5;
		vec3 air = mix(horizon, glow * 0.95, 0.45 * low_sun * s * day);
		for (int i = 0; i < 3; i++) {
			float k = float(i) / 2.0;                       // 0 = the farthest wood
			float crowns = texture(noise_tex, vec2(turn * mix(40.0, 18.0, k), 0.2 + k * 0.3)).r - 0.5;
			float top = mix(0.030, 0.004, k) + (ridge(turn * 2.0 + k * 0.31, 0.45 + k * 0.2, 1.0) - 0.5) * 0.045 + crowns * mix(0.006, 0.016, k);
			float m = smoothstep(top + 0.0012, top - 0.0012, d.y);
			vec3 wood = woods * (0.80 + 0.5 * texture(noise_tex, vec2(turn * 55.0, d.y * 22.0 + k)).r);
			col = mix(col, mix(air, wood, mix(0.38, 0.72, k)), m);
		}
		float near = smoothstep(-0.005, -0.05, d.y);        // open land this side of them
		vec3 field = mix(woods * 1.5 + vec3(0.03, 0.02, 0.0) * day, air, 0.35);
		col = mix(col, field, near);
	}
	// What the ground sends back up, for the light on undersides and walls.
	if (AT_CUBEMAP_PASS && d.y < 0.0) { col = mix(col, ground, smoothstep(0.0, -0.25, d.y)); }
	COLOR = col;
}
