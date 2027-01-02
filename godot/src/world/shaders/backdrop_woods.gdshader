shader_type spatial;
// Trees on the near slopes: pictures of the owner's trees (tools/trees/portraits.gd), each
// standing upright and turned to the eye. Colour: r = cherry, g = its own shade, b = open sky.
render_mode fog_disabled, shadows_disabled, world_vertex_coords, cull_disabled;
#include "res://src/world/shaders/backdrop.gdshaderinc"
uniform sampler2D trees : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 at;
varying float up_tree;

void vertex() {
	at = VERTEX;
	vec3 way = CAMERA_POSITION_WORLD - VERTEX;
	vec2 side = normalize(vec2(way.z, -way.x));
	VERTEX.xz += side * UV2.x;
	VERTEX.y += UV2.y;
	up_tree = sign(UV2.y) * 0.5 + 0.5;
	// Round like a crown: lit from the side the sun is on.
	NORMAL = normalize(NORMAL * 0.6 + vec3(side.x, 0.0, side.y) * sign(UV2.x) * 0.75 + normalize(way) * 0.35 + vec3(0.0, up_tree * 0.5, 0.0));
	POSITION = far_away(PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0), length(way));
}

void fragment() {
	vec4 t = texture(trees, UV);
	vec2 px = fwidth(UV) * vec2(1024.0, 512.0);
	ALPHA = t.a * (1.0 + clamp(log2(max(max(px.x, px.y), 1.0)) * 0.35, 0.0, 1.0));
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 c = t.rgb;
	float l = dot(c, vec3(0.35, 0.5, 0.15));
	float leaf = smoothstep(0.35, 0.5, up_tree);
	c = mix(c * mix(vec3(0.75, 0.9, 0.9), vec3(1.55, 1.35, 0.95), COLOR.g), mix(c, petal * l * 1.2, petal_mix * leaf) * (0.72 + 0.25 * COLOR.g), COLOR.r);
	c *= mix(0.45, 1.05, COLOR.b) * mix(0.55, 1.1, up_tree);
	c = mix(c, vec3(0.70, 0.74, 0.80), snow * smoothstep(0.3, 1.0, up_tree) * 0.6);
	vec4 a = air_before(at, CAMERA_POSITION_WORLD);
	ALBEDO = c * (1.0 - a.w);
	EMISSION = a.rgb * a.w;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
