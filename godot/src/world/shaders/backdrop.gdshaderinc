// Shared by the land and the woods of the mountains around the village.
uniform vec3 air : source_color = vec3(0.7, 0.8, 0.9);      // the haze in the distance
uniform vec3 glow : source_color = vec3(1.0, 0.9, 0.7);     // and towards a low sun
uniform float mist = 0.3;                                   // lying in the valleys
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform float low_sun = 0.0;
uniform float snow = 0.0;
uniform vec3 petal = vec3(1.0);
uniform float petal_mix = 0.0;
uniform vec3 green = vec3(1.0);

// Drawn behind everything in the village and never cut off by the camera's far edge.
vec4 far_away(vec4 clip, float metres) {
	clip.z = clip.w * 0.0004 / max(metres, 1.0);
	return clip;
}

// xyz = colour of the air before a place, w = how much of it there is.
vec4 air_before(vec3 at, vec3 eye) {
	vec3 way = at - eye;
	float d = length(way);
	float thick = 0.52 * (1.0 - exp(-d * 0.0090));
	float low = exp(-max(at.y, 0.0) / 13.0) * mist * smoothstep(70.0, 260.0, d);
	float s = pow(max(dot(way / d, to_sun), 0.0), 3.0);
	return vec4(mix(air, glow, s * low_sun * 0.55), 1.0 - (1.0 - thick) * (1.0 - low));
}
