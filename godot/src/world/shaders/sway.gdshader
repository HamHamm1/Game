shader_type spatial;
// Cloth fish in the wind and real ones in the water: the model bends in a wave that
// grows along `along`, from `from` to `to` metres.
render_mode cull_disabled;

#include "res://src/world/shaders/through.gdshaderinc"

uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec3 along = vec3(0.0, 0.0, -1.0);
uniform float from = 0.0;
uniform float to = 1.0;
uniform float amount = 0.1;
uniform float waves = 6.0;
uniform float speed = 5.0;
uniform float lift = 0.0;
uniform float cloth = 0.0;       // light comes through it

void vertex() {
	float d = dot(VERTEX, along);
	float k = smoothstep(from, to, d) * amount;
	float t = TIME * speed + MODEL_MATRIX[3].x * 1.7 + VERTEX.y * lift;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), along));
	VERTEX += side * sin(d * waves - t) * k;
	VERTEX.y += (sin(d * waves * 0.7 - t * 0.8) - 0.6) * k * lift;
}

void fragment() {
	ALBEDO = texture(skin, UV).rgb;
	ROUGHNESS = 0.7;
	EMISSION = ALBEDO * sun_through((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz, cloth * 0.55);
}
