// Shared by the land and the woods of the mountains around the village.
uniform vec3 air : source_color = vec3(0.7, 0.8, 0.9);      // the haze in the distance
uniform vec3 glow : source_color = vec3(1.0, 0.9, 0.7);     // and towards a low sun
uniform float mist = 0.3;                                   // lying in the valleys
uniform float thick = 0.0;                                  // 0 clear .. 1 misty air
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
	// Misty air lies low: the feet of the mountains sink in it, the tops stand out.
	float deep = thick * exp(-max(at.y - 6.0, 0.0) / 34.0);
	float veil = mix(0.50, 0.80, deep) * (1.0 - exp(-d * mix(0.0080, 0.0240, deep)));
	float low = exp(-max(at.y, 0.0) / mix(13.0, 22.0, thick)) * mix(mist, 1.0, thick * 0.7) * smoothstep(mix(70.0, 30.0, thick), mix(260.0, 130.0, thick), d);
	float s = pow(max(dot(way / d, to_sun), 0.0), 3.0);
	return vec4(mix(air, glow, s * low_sun * 0.55), 1.0 - (1.0 - veil) * (1.0 - low));
}
