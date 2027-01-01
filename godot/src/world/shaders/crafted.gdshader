shader_type spatial;
// Furniture: its own painted picture, plus a fine grain that only shows up close, where the
// picture alone would look soft.
uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D finish : filter_linear_mipmap;      // g = roughness, b = metal
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec3 c = texture(look, UV).rgb;
	vec2 f = texture(finish, UV).gb;
	float near = 1.0 - smoothstep(0.7, 2.6, -VERTEX.z);
	if (near > 0.0) {
		vec3 w = abs(face);
		vec2 p = w.y > max(w.x, w.z) ? at.xz : (w.x > w.z ? at.zy : at.xy);
		float g = texture(grain, p * 5.0).r * 0.5 + texture(grain, p * 17.0).r * 0.5 - 0.5;
		c *= 1.0 + g * 0.75 * near;
		f.x = clamp(f.x - g * 0.3 * near, 0.05, 1.0);
	}
	ALBEDO = c;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15;
	ROUGHNESS = f.x;
	METALLIC = f.y;
	SPECULAR = 0.4;
}
