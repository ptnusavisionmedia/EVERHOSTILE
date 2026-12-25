shader_type spatial;
render_mode unshaded;
// Senjata laut di arena: cahaya peta yang sudah dipanggang, satu pembacaan tekstur per piksel.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"
#include "relic_motion.gdshaderinc"

varying vec3 light;
varying vec3 edge_lit;
varying vec3 at;
varying vec3 face;

void vertex() {
	// Tekstur memakai letak diam supaya tidak meluncur di permukaan.
	at = VERTEX;
	face = abs(NORMAL);
	relic_move(VERTEX, NORMAL, CUSTOM0, CUSTOM1, CUSTOM2);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	float moon = mix(lit.g, 1.0, 0.3);
	light = SHADE * 1.3 + MOON * moon * max(dot(n, MOON_DIR), 0.0) * 1.25 + WARM * lit.r * 1.7 + flash_at(p);
	edge_lit = vec3(0.22, 0.40, 0.55) * moon + WARM * lit.r * 0.5;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 d = texture(detail_map, box_uv(at, face) * 2.4).rgb;
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	vec3 col = relic_color(COLOR.rgb, UV.y, d);
	col *= mix(vec3(1.0), nacre(facing, d.g) * 1.1, max(0.0, UV.y - 0.5) * 2.0);
	ALBEDO = mix(col * light + edge_lit * edge * edge * (1.1 - UV.x), relic_glow(COLOR.rgb, UV.y, facing, d.g) * 1.7, COLOR.a);
}
