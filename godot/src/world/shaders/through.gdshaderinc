// Sunlight that comes through thin things: leaves, petals, cloth, oiled paper, the edge of an
// ear. The phone renderer has no such thing of its own, and a crown's own shadow would hide it.
global uniform vec4 sun_way;         // towards the sun; w = light all around, for faces
global uniform vec4 sun_tint;        // its light; black indoors, at night and behind clouds

// `seen` = the way the eye looks at the spot (world), `thin` = how much gets through.
// A little shows from anywhere on the far side; most when looking into the sun.
vec3 sun_through(vec3 seen, float thin) {
	float d = clamp(dot(seen, sun_way.xyz), 0.0, 1.0);
	float d2 = d * d;
	return sun_tint.rgb * thin * (d2 * 0.30 + d2 * d2 * d2 * 0.70);
}
