// The same daylight for the room and for what stands in it, so that they belong together.
global uniform vec4 house_day;       // colour and strength of the day outside

// `reach` = how much of the day gets to a place, as house.py keeps it (0..1).
vec3 room_daylight(float reach) {
	float day = reach * reach * 2.8;
	day /= 1.0 + day * 0.45;         // eyes get used to the dark
	// Near the paper the light is the sky's; what has gone from wall to wall is a little warm.
	vec3 hue = mix(vec3(1.08, 0.92, 0.74), vec3(0.99, 0.99, 0.98), smoothstep(0.08, 0.50, day));
	return hue * day * 3.9 * house_day.rgb * house_day.a;
}
