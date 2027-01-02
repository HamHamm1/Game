shader_type spatial;
// Cloth and skin of the villagers: soft where it turns away from the light, a thin bright edge
// against it. With the sun behind them, sleeves and hair glow at the edge, and skin glows red.
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://src/world/shaders/through.gdshaderinc"
#include "res://src/world/shaders/eyes.gdshaderinc"
uniform sampler2D look : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D open_sky : hint_default_white, filter_linear_mipmap, repeat_enable;   // ShadeMaps

void fragment() {
	float wet;
	vec3 c = draw_eyes(texture(look, UV).rgb, UV2, 0.0, vec2(0.0), wet);
	ALBEDO = min(c * 1.06, vec3(0.68));        // faces keep their features in the noon sun
	ROUGHNESS = 0.35;                          // how far the light wraps around
	METALLIC = 0.0;
	SPECULAR = mix(0.08, 0.5, wet);
	RIM = 0.2;
	RIM_TINT = 0.6;
	AO = texture(open_sky, UV).r;
	AO_LIGHT_AFFECT = 0.25;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float skin = smoothstep(0.10, 0.28, c.r - c.b) * smoothstep(0.02, 0.10, c.g - c.b) * smoothstep(0.35, 0.6, c.r);
	vec3 passes = mix(c * 0.55, vec3(0.85, 0.24, 0.11), skin);
	EMISSION = passes * sun_through((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz, edge * edge * edge * 0.55);
	EMISSION += c * sun_way.w;                 // the light all around, so a face in the shade can be read
}
