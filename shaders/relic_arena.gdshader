shader_type spatial;
render_mode unshaded;
// Senjata di arena: cahaya peta yang sudah dipanggang, satu pembacaan tekstur per piksel.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"
#include "relic_motion.gdshaderinc"

varying vec3 light;
varying vec3 at;
varying vec3 face;

void vertex() {
	// Tekstur memakai letak diam supaya tidak meluncur di permukaan.
	at = VERTEX;
	face = abs(NORMAL);
	relic_move(VERTEX, NORMAL, CUSTOM0, CUSTOM1, CUSTOM2);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	light = vec3(0.10) * lit.g + WARM * lit.r * 0.35 + flash_at(p) * 0.6;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 d = texture(detail_map, box_uv(at, face) * 2.4).rgb;
	vec3 col = relic_color(COLOR.rgb, UV.y, d) * (toon_fill(n) + light) + vec3(0.20, 0.20, 0.34) * rim_of(facing);
	ALBEDO = mix(col, relic_glow(COLOR.rgb, UV.y, facing, d.g) * 1.1, COLOR.a);
}
