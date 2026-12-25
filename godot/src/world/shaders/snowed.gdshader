shader_type spatial;
// The owner's houses and props with snow on whatever faces the sky.
uniform float painted = 0.0;    // 1 = the model carries its colours in its vertices
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float bump_depth = 1.0;
uniform float rough = 1.0;
uniform float snow = 0.0;

varying float up;
varying vec3 at;

void vertex() {
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(tex, UV).rgb * tint.rgb * mix(vec3(1.0), COLOR.rgb, painted);
	float wave = sin(at.x * 2.3 + sin(at.z * 1.7) * 1.4) * sin(at.z * 2.9 + at.y) * 0.10;
	float s = snow * smoothstep(0.38, 0.62, up + wave);
	ALBEDO = mix(c, vec3(0.50, 0.54, 0.61), s * 0.95);
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = bump_depth * (1.0 - s * 0.7);
	ROUGHNESS = mix(texture(rough_tex, UV).g * rough, 0.95, s);
	METALLIC = 0.0;
}
