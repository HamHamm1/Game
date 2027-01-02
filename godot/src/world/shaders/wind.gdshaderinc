// Gusts cross the village in broad waves, over grass and trees alike. 0..1
// Petals follow the same waves (Foliage.gust).
float gust_at(vec2 p, float t) {
	float along = dot(p, vec2(0.86, 0.50));
	float across = dot(p, vec2(-0.50, 0.86));
	float a = sin(t * 1.25 - along * 0.20 + sin(across * 0.11 + t * 0.13) * 1.4);
	float b = sin(t * 0.37 - along * 0.07 + 1.3);
	return mix(0.16, 1.0, smoothstep(-0.7, 1.4, a + b * 0.6));
}

