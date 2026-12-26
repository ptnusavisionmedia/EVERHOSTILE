shader_type spatial;
render_mode unshaded;
// Tanah kartun: rumput, tanah, dan jalan batu bertemu dengan bibir tegas bergaris tinta.
// Bayangan bangunan dan kolam cahaya lentera bertingkat, bukan memudar halus.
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
	vec4 g = texture(grass_c, at * 0.235);
	vec4 s = texture(soil_c, at * 0.30);
	vec4 c = texture(cobble_c, at * 0.285);
	float soil = mask.g * 1.5 - 0.60 - (g.a - 0.35) * 0.30;
	float path = mask.r * 1.5 - 0.95 + c.a * 0.40 - (g.a - 0.35) * 0.18;
	// Petak rumput besar berganti nada: hijau toska, hijau, dan kuning kehijauan.
	vec3 lawn = g.rgb * mix(vec3(0.86, 0.88, 1.12), vec3(1.0), smoothstep(0.40, 0.43, mask.b));
	lawn *= mix(vec3(1.0), vec3(1.12, 1.10, 0.84), smoothstep(0.62, 0.65, mask.b));
	vec3 col = mix(lawn * (1.0 - 0.45 * smoothstep(-0.16, -0.06, max(soil, path))), s.rgb, smoothstep(-0.02, 0.02, soil));
	col = mix(col * (1.0 - 0.45 * smoothstep(-0.14, -0.02, path)), c.rgb, smoothstep(-0.02, 0.02, path));
	float moon = smoothstep(0.42, 0.58, lit.g);
	vec3 light = SHADE * mix(0.62, 1.0, smoothstep(0.55, 0.75, lit.b)) + MOON * (0.80 * moon) + WARM * (pool(lit.r) * 0.50) + flash_at(vec3(at.x, 0.0, at.y));
	ALBEDO = mix(col * light, NIGHT, beyond(vec3(at.x, 0.0, at.y)));
}
