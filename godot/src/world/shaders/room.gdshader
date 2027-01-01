shader_type spatial;
// What a house is made of, inside. The corner colours hold the tint and the shade of corners
// (rgb) and how much daylight gets there through the windows, off the walls, into the next
// room (alpha; tools/furniture/house.py works it out). Floors mirror the windows a little.
render_mode specular_schlick_ggx;
uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float rough = 0.8;
uniform float depth = 1.0;
uniform float polish = 0.0;          // how well it mirrors a window
uniform float mute = 1.0;            // less of its colour
uniform float wear = 0.25;           // broad lighter and darker places
global uniform vec4 house_day;       // colour and strength of the day outside
uniform int panes = 0;
uniform vec4 pane_at[8];             // middle, half width
uniform vec4 pane_in[8];             // looking in (x, z), half height, strength
uniform vec4 pane_room[8];           // the room it lights: from x, z to x, z
varying vec3 place;                  // in the house's own plan
varying vec3 look_from;

void vertex() {
	place = VERTEX;
	look_from = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 flat_uv = up.y > 0.7 || up.y < -0.7 ? place.xz : vec2(place.x + place.z, place.y);
	float patina = textureLod(grain, flat_uv * 0.31, 0.0).r * 0.65 + textureLod(grain, flat_uv * 1.3, 0.0).r * 0.35;
	vec4 t = texture(look, UV);
	vec3 c = t.rgb * COLOR.rgb * mix(1.0 - wear, 1.0 + wear, patina);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, mute);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = depth;
	float day = COLOR.a * COLOR.a * 2.8;
	day /= 1.0 + day * 0.45;            // eyes get used to the dark
	// Near the paper the light is the sky's; what has gone from wall to wall is warm.
	vec3 hue = mix(vec3(1.12, 0.86, 0.60), vec3(1.0, 0.985, 0.95), smoothstep(0.08, 0.50, day));
	ALBEDO = c;
	ROUGHNESS = clamp(rough + (0.5 - t.g) * 0.4 + (patina - 0.5) * 0.25, 0.1, 1.0);
	SPECULAR = 0.3;
	AO = mix(1.0, 0.30, house_day.a);
	AO_LIGHT_AFFECT = 0.0;
	vec3 shine = vec3(0.0);
	if (polish > 0.0 && up.y > 0.9) {
		vec3 eye = normalize(place - look_from);
		float ripple = (t.g - 0.8) * 0.10;
		vec3 r = reflect(eye, normalize(vec3(ripple, 1.0, ripple * 0.6)));
		float graze = 0.06 + 0.94 * pow(1.0 - clamp(-eye.y, 0.0, 1.0), 4.0);
		for (int i = 0; i < panes; i++) {
			vec2 into = pane_in[i].xy;
			float away = dot(place.xz - pane_at[i].xz, into);
			float toward = -dot(r.xz, into);
			if (toward < 0.02 || away < 0.0) { continue; }
			vec2 lo = step(pane_room[i].xy, place.xz) * step(place.xz, pane_room[i].zw);
			float l = away / toward;
			vec3 hit = place + r * l;
			float side = abs(dot(hit.xz - pane_at[i].xz, vec2(into.y, -into.x)));
			float soft = 0.05 + l * 0.16;
			float m = (1.0 - smoothstep(pane_at[i].w - soft, pane_at[i].w + soft, side))
				* (1.0 - smoothstep(pane_in[i].z - soft * 1.6, pane_in[i].z + soft * 1.6, abs(hit.y - pane_at[i].y)));
			shine += vec3(m * pane_in[i].w * lo.x * lo.y);
		}
		shine *= graze * polish * (0.55 + 0.9 * (patina * 0.5 + t.g * 0.5));
	}
	EMISSION = (c * hue * day * 3.9 + shine * 2.0) * house_day.rgb * house_day.a;
}

void light() {
	// By day the light is already in the corners; the lamp by the window only adds the shadows.
	float k = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += k * ATTENUATION * LIGHT_COLOR / PI * mix(1.0, 0.22, house_day.a);
	float s = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(90.0, 8.0, ROUGHNESS));
	SPECULAR_LIGHT += s * k * ATTENUATION * LIGHT_COLOR * (1.0 - ROUGHNESS) * 0.06;
}
