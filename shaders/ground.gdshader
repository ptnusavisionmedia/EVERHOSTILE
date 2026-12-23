shader_type spatial;
render_mode unshaded;
// Tanah: rumput, tanah becek, dan jalan batu bercampur menurut tinggi tekstur.
// Relief terhadap bulan sudah dipanggang ke tekstur *_lit (tools/make_textures.py).
#include "arena.gdshaderinc"

uniform sampler2D arena_mask : filter_linear, repeat_disable; // R jalan, G tanah, B variasi besar
uniform sampler2D grass_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_c : source_color, filter_linear_mipmap, repeat_enable;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 uv = (at - ARENA_POS) / ARENA_SIZE + 0.5;
	vec3 mask = texture(arena_mask, uv).rgb;
	vec3 lit = texture(arena_light, uv).rgb;
	vec4 g = texture(grass_c, at * 0.36);
	vec4 s = texture(soil_c, at * 0.43);
	vec4 c = texture(cobble_c, at * 0.40);
	float to_soil = smoothstep(-0.12, 0.12, mask.g * 1.5 - 0.42 + s.a * 0.35 - g.a * 0.55);
	float to_path = smoothstep(-0.07, 0.07, mask.r * 1.7 - 0.95 + c.a * 0.55 - g.a * 0.3);
	vec3 col = mix(g.rgb * mix(vec3(0.62, 0.72, 0.62), vec3(1.0, 0.98, 0.8), mask.b), s.rgb, to_soil);
	col = mix(col, c.rgb * mix(0.72, 1.12, mask.b), to_path);
	// Genangan di bagian rendah jalan dan tanah.
	float low = 1.12 - mix(s.a, c.a, to_path);
	float wet = smoothstep(0.64, 0.78, mask.b) * smoothstep(0.35, 0.75, low) * max(to_path, to_soil);
	col *= 1.0 - 0.62 * wet;
	vec3 warm = WARM * lit.r * 2.1;
	vec3 light = SHADE * lit.b + MOON * (0.643 * lit.g) + warm + flash_at(vec3(at.x, 0.0, at.y));
	vec3 sheen = (warm * 0.12 + vec3(0.012, 0.019, 0.036) * lit.g) * wet;
	// Kabut tipis yang merayap di tanah.
	float m = smoothstep(0.46, 0.85, texture(detail_map, at * 0.024 + vec2(TIME * 0.006, TIME * 0.002)).g) * 0.34;
	col = mix(col * light + sheen, vec3(0.022, 0.033, 0.058) + warm * 0.05, m);
	ALBEDO = mix(col, NIGHT, beyond(vec3(at.x, 0.0, at.y)));
}
