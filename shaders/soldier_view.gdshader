shader_type spatial;
render_mode unshaded;
// Tangan prajurit di first person: seperti di arena, dengan garis tinta di tepinya.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"
#include "soldier.gdshaderinc"

varying vec3 light;
varying vec3 at;
varying vec3 face;

void vertex() {
	follow_bones(CUSTOM2, CUSTOM3, VERTEX, NORMAL);
	at = CUSTOM0.xyz;
	face = abs(CUSTOM1.xyz);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	light = vec3(0.12) + vec3(0.08) * lit.g + WARM * lit.r * 0.28 + flash_at(p) * 0.35;
	dress = uniform_kind(UV);
}

void fragment() {
	vec2 uv = box_uv(at, face);
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	ALBEDO = mix(person_color(COLOR.rgb, uv, UV.y) * (toon_fill(n) + light), INK, ink_edge(facing));
}
