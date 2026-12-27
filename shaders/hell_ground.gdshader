shader_type spatial;
render_mode unshaded;
// Tanah Neraka: batuan hangus berurat lahar, jalan batu basal, dan lautan lahar di luar tembok.
#include "arena.gdshaderinc"

uniform sampler2D arena_mask : filter_linear, repeat_disable; // R jalan, G tanah, B variasi besar
uniform sampler2D stone_dark_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_c : source_color, filter_linear_mipmap, repeat_enable;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float lum(vec3 c) {
	return dot(c, vec3(0.30, 0.59, 0.11));
}

void fragment() {
	vec2 uv = (at - ARENA_POS) / ARENA_SIZE + 0.5;
	vec3 mask = texture(arena_mask, uv).rgb;
	vec3 lit = texture(arena_light, uv).rgb;
	vec4 rock = texture(stone_dark_c, at * 0.19);
	vec4 ash = texture(soil_c, at * 0.27);
	vec4 c = texture(cobble_c, at * 0.285);
	// Batuan hangus, dengan petak abu yang lebih merah.
	vec3 base = lum(rock.rgb) * vec3(0.66, 0.34, 0.36);
	base = mix(base, lum(ash.rgb) * vec3(0.80, 0.36, 0.30), smoothstep(0.42, 0.48, mask.b));
	// Urat lahar: garis sempit tempat dua nilai derau bertemu, lebih rapat di tanah terbuka.
	float n = texture(detail_map, at * 0.047).g + (texture(detail_map, at * 0.19).g - 0.5) * 0.45;
	float gap = abs(n - 0.5);
	float wide = 0.004 + 0.011 * mask.g;
	float vein = smoothstep(wide + 0.004, wide, gap);
	float pulse = 0.82 + 0.18 * sin(TIME * 1.7 + at.x * 0.31 + at.y * 0.23);
	float path = mask.r * 1.5 - 0.95 + c.a * 0.40;
	float paved = smoothstep(-0.02, 0.02, path);
	base *= 1.0 - 0.55 * smoothstep(wide + 0.035, wide + 0.010, gap) * (1.0 - paved);
	base = mix(base * (1.0 - 0.45 * smoothstep(-0.14, -0.02, path)), lum(c.rgb) * vec3(0.74, 0.46, 0.46), paved);
	float moon = smoothstep(0.42, 0.58, lit.g);
	vec3 light = SHADE * mix(0.62, 1.0, smoothstep(0.55, 0.75, lit.b)) + MOON * (0.80 * moon) + WARM * (pool(lit.r) * 0.50) + flash_at(vec3(at.x, 0.0, at.y));
	vec3 col = base * light;
	vec3 hot = mix(vec3(1.0, 0.26, 0.02), vec3(1.0, 0.72, 0.14), smoothstep(wide * 0.6, 0.0, gap));
	col = mix(col, hot * pulse, vein * (1.0 - paved));
	// Di luar tembok: lahar mengalir, meredup di kejauhan.
	float out_side = beyond(vec3(at.x, 0.0, at.y));
	float flow = texture(detail_map, at * 0.05 + vec2(TIME * 0.006, 0.0)).g * 0.65 + texture(detail_map, at * 0.13 - vec2(0.0, TIME * 0.009)).g * 0.35;
	vec3 sea = mix(vec3(1.0, 0.62, 0.10), vec3(0.78, 0.13, 0.02), smoothstep(0.40, 0.49, flow));
	sea = mix(sea, vec3(0.17, 0.035, 0.045), smoothstep(0.52, 0.56, flow));
	col = mix(col, sea, smoothstep(0.08, 0.16, out_side));
	ALBEDO = mix(col, NIGHT, smoothstep(0.55, 1.0, out_side));
}
