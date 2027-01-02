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
#include "res://src/world/shaders/wear.gdshaderinc"
uniform vec4 age = vec4(0.0);        // cracks, damp and soot, dust, scratches and tread
uniform float gold = 0.0;            // painted doors: the gold leaf shines, the paint does not
uniform vec2 house = vec2(0.0);      // another part of the noise for every house
uniform sampler2D stood : hint_default_black, filter_linear, repeat_disable;   // RoomShade
uniform vec4 stood_area = vec4(0.0, 0.0, 1.0, 1.0);
#include "res://src/world/shaders/daylight.gdshaderinc"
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
	float old = 0.0;       // how dull the years have made it
	float split = 0.0;
	vec3 tilt = vec3(0.0);
	if (worn > 0.0) {
		vec4 w = wear_at(flat_uv + house);
		float near = 1.0 - smoothstep(2.5, 7.0, -VERTEX.z);
		float wall = 1.0 - smoothstep(0.3, 0.7, abs(up.y));
		c *= 1.0 + (w.x - 0.5) * 0.55 * (age.y + age.w) + (w.y - 0.5) * 0.30 + (w.z - 0.5) * 0.35 * near;
		// Damp climbs from the floor with a ragged edge, darkest at the edge; smoke hangs high up.
		float rise = 0.16 + (w.x - 0.5) * 1.5 + (w.y - 0.5) * 0.5;
		float damp = wall * age.y * (1.0 - smoothstep(-0.12, 0.06, place.y - rise));
		float tide = wall * age.y * (1.0 - smoothstep(0.0, 0.035, abs(place.y - rise))) * step(0.02, rise);
		float soot = age.y * smoothstep(1.7, 3.4, place.y + (w.y - 0.5) * 1.4);
		c *= 1.0 - damp * 0.20 - tide * 0.13 - soot * 0.30;
		// Dust lies where nobody walks: in the corners and under the walls.
		float corner = 1.0 - smoothstep(0.10, 0.34, COLOR.a);
		float dust = age.z * max(up.y, 0.0) * clamp(corner * 0.5 + smoothstep(0.50, 0.68, w.x * 0.4 + w.y * 0.6) * 0.6, 0.0, 1.0) * (0.5 + w.z);
		c = mix(c, vec3(0.22, 0.18, 0.13), dust * 0.30);
		// Scratches: the grit drawn out along one way, only seen close by.
		float scratch = smoothstep(0.60, 0.74, texture(wear_map, TURN_A * (flat_uv + house) * vec2(0.9, 11.0)).b) * age.w * near * smoothstep(0.45, 0.6, w.y);
		c *= 1.0 + scratch * 0.22;
		split = w.w * age.x * (0.35 + 0.65 * near);
		c *= 1.0 - split * 0.62;
		tilt = wear_tilt(wear_slope(flat_uv + house, w.w), up) * near * age.x * 0.5;
		// Boards trodden smooth in the middle of the room, dull along the walls and under dust.
		float trodden = max(up.y, 0.0) * age.w * (1.0 - corner) * smoothstep(0.42, 0.62, w.x * 0.6 + w.y * 0.4);
		old = dust * 0.45 + (w.y - 0.5) * 0.45 * (age.w + 0.3) + (w.z - 0.5) * 0.25 * near - scratch * 0.1 - trodden * 0.22 + split * 0.3;
		old -= (damp * 0.5 + tide * 0.3) * 0.25;         // damp plaster is a little smoother
		old += soot * 0.1;
	}
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = depth;
	// The furniture's shade: on the floor as it lies, on a wall up to the height of the piece.
	vec3 foot = texture(stood, (place.xz + up.xz * 0.07 - stood_area.xy) / stood_area.zw).rgb;
	float on_floor = step(0.7, up.y) * step(place.y, 0.1);
	float high = foot.g * 2.55;
	float on_wall = (1.0 - step(0.5, abs(up.y))) * (1.0 - smoothstep(high * 0.75, high + 0.15, place.y));
	float touch = foot.r * max(on_floor, on_wall * 0.75);
	c *= 1.0 - touch * 0.82;
	vec3 day = room_daylight(COLOR.a) * (1.0 - foot.b * on_floor * 0.68);
	// The daylight is baked, so it is told here which way the little dents face.
	vec2 nm = (texture(relief, UV).rg * 2.0 - 1.0) * depth;
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(tilt, 0.0)).xyz);
	vec3 dents = (INV_VIEW_MATRIX * vec4(TANGENT * nm.x + BINORMAL * nm.y, 0.0)).xyz - tilt;
	vec3 from = vec3(0.0);
	for (int i = 0; i < panes; i++) {
		vec2 inside = step(pane_room[i].xy - 0.1, place.xz) * step(place.xz, pane_room[i].zw + 0.1);
		vec3 to = pane_at[i].xyz - place;
		from += to / (0.4 + dot(to, to)) * inside.x * inside.y * pane_at[i].w;
	}
	float l = length(from);
	if (l > 0.001) {
		float catches = dot(dents, from / l) * smoothstep(0.0, 0.25, l);
		day *= clamp(1.0 + catches * 0.9, 0.55, 1.5);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough + old + (0.5 - t.g) * 0.4 + (patina - 0.5) * 0.25, 0.1, 1.0);
	float leaf = gold * smoothstep(0.10, 0.28, t.r - t.b) * smoothstep(0.25, 0.5, t.r);
	ROUGHNESS = clamp(mix(ROUGHNESS, 0.30 + patina * 0.25, leaf), 0.1, 1.0);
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
		shine *= clamp(1.1 - old * 1.7, 0.15, 1.7) * graze * polish * (0.55 + 0.9 * (patina * 0.5 + t.g * 0.5));
	}
	EMISSION = c * day + shine * 2.0 * (1.0 - touch) * house_day.rgb * house_day.a;
}

void light() {
	// By day the light is already in the corners; the lamp by the window only adds the shadows.
	float k = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += k * ATTENUATION * LIGHT_COLOR / PI * mix(1.0, 0.22, house_day.a);
	float s = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(90.0, 8.0, ROUGHNESS));
	SPECULAR_LIGHT += s * k * ATTENUATION * LIGHT_COLOR * (1.0 - ROUGHNESS) * 0.16;
}
