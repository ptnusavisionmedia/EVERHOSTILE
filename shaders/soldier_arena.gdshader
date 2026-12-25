shader_type spatial;
render_mode unshaded;
// Prajurit di arena: cahaya peta yang sudah dipanggang, dua pembacaan tekstur per piksel.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"
#include "soldier.gdshaderinc"

varying vec3 light;
varying vec3 edge_lit;
varying vec3 at;
varying vec3 face;

void vertex() {
	follow_bones(CUSTOM2, CUSTOM3, VERTEX, NORMAL);
	at = CUSTOM0.xyz;
	face = abs(CUSTOM1.xyz);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	float moon = mix(lit.g, 1.0, 0.3);
	light = SHADE * 2.3 + vec3(0.06) + MOON * moon * max(dot(n, MOON_DIR), 0.0) * 1.25 + WARM * lit.r * 1.7 + flash_at(p);
	edge_lit = vec3(0.34, 0.46, 0.56) * moon + WARM * lit.r * 0.5;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	dress = uniform_kind(UV);
}

void fragment() {
	vec2 uv = box_uv(at, face);
	vec3 d = calm(texture(detail_map, uv * 2.4).rgb);
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	vec3 col = relic_color(COLOR.rgb * cloth(uv), UV.y, d);
	col *= mix(vec3(1.0), nacre(facing, d.g) * 1.1, max(0.0, UV.y - 0.5) * 2.0);
	ALBEDO = mix(col * light + edge_lit * edge * edge * (1.1 - UV.x), relic_glow(COLOR.rgb, UV.y, facing, d.g) * 1.7, COLOR.a);
}
