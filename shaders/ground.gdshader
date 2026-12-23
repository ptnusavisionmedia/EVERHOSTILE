shader_type spatial;
render_mode specular_disabled;
// Tanah: rumput, tanah becek, dan jalan batu bercampur menurut tinggi tekstur.
#include "arena.gdshaderinc"

uniform sampler2D arena_mask : filter_linear, repeat_disable; // R jalan, G tanah, B variasi besar
uniform sampler2D grass_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_n : filter_linear_mipmap, repeat_enable;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec3 mask = texture(arena_mask, (p - ARENA_POS) / ARENA_SIZE + 0.5).rgb;
	vec3 lit = arena_at(p);
	vec4 g = texture(grass_c, p * 0.36);
	vec4 s = texture(soil_c, p * 0.43);
	vec4 c = texture(cobble_c, p * 0.40);
	float to_soil = smoothstep(-0.12, 0.12, mask.g * 1.5 - 0.42 + s.a * 0.35 - g.a * 0.55);
	float to_path = smoothstep(-0.07, 0.07, mask.r * 1.7 - 0.95 + c.a * 0.55 - g.a * 0.3);
	vec3 col = mix(g.rgb * mix(vec3(0.62, 0.72, 0.62), vec3(1.0, 0.98, 0.8), mask.b), s.rgb, to_soil);
	col = mix(col, c.rgb * mix(0.72, 1.12, mask.b), to_path);
	vec3 nt = mix(texture(grass_n, p * 0.36).xyz, texture(cobble_n, p * 0.40).xyz, to_path);
	// Genangan di bagian rendah jalan dan tanah.
	float low = 1.0 - mix(s.a, c.a, to_path);
	float wet = smoothstep(0.64, 0.78, mask.b) * smoothstep(0.35, 0.75, low + 0.12) * max(to_path, to_soil);
	col *= 1.0 - 0.62 * wet;
	vec2 slope = (nt.xy * 2.0 - 1.0) * mix(1.0, 0.12, wet);
	vec3 n = normalize(vec3(slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	gloss = mix(nt.z * 0.42, 0.30, wet);
	moon = lit.g;
	float m = mist_at(wpos, TIME);
	float far = beyond(wpos);
	float keep = (1.0 - m) * (1.0 - far);
	ALBEDO = col * keep;
	AO = lit.b;
	vec3 warm = WARM * lit.r * 2.1;
	EMISSION = col * warm * keep + (vec3(0.022, 0.033, 0.058) + warm * 0.05) * m * (1.0 - far) + NIGHT * far;
	EMISSION += (warm * 0.12 + vec3(0.010, 0.016, 0.030) * lit.g) * wet * keep;
}
#include "arena_light.gdshaderinc"
