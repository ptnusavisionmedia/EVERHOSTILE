shader_type spatial;
render_mode unshaded;
// Senjata di tangan (first person): seperti di lobby, ditambah lentera dan kilatan di peta.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"
#include "relic_motion.gdshaderinc"

varying vec3 light;
varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = abs(NORMAL);
	relic_move(VERTEX, NORMAL, CUSTOM0, CUSTOM1, CUSTOM2);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	light = vec3(0.08) * lit.g + WARM * lit.r * 0.28 + flash_at(p) * 0.35;
}

void fragment() {
	vec2 uv = box_uv(at, face);
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 d = texture(detail_map, uv * 2.4).rgb;
	vec3 col = relic_color(COLOR.rgb, UV.y, d) * mix(vec3(1.0), nacre(facing, d.g), max(0.0, UV.y - 0.5) * 2.0);
	col = col * (toon_fill(n) + light) + vec3(1.0, 0.98, 0.92) * gleam(n, UV.x, UV.y) * 0.36;
	float flow = texture(detail_map, uv * 1.6 + vec2(TIME * 0.05, TIME * 0.02)).g;
	ALBEDO = mix(mix(col, relic_glow(COLOR.rgb, UV.y, facing, flow), COLOR.a), INK, ink_edge(facing));
}
