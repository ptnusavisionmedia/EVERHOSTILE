shader_type spatial;
render_mode unshaded;
// Prajurit di arena: cahaya peta yang sudah dipanggang, satu pembacaan tekstur per piksel.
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
	light = vec3(0.22) + vec3(0.10) * lit.g + WARM * lit.r * 0.35 + flash_at(p) * 0.6;
	dress = uniform_kind(UV);
}

void fragment() {
	vec2 uv = box_uv(at, face);
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 col = person_color(COLOR.rgb, uv, UV.y) * (toon_fill(n) + light) + vec3(0.34, 0.36, 0.44) * rim_of(facing);
	ALBEDO = mix(col, relic_glow(COLOR.rgb, UV.y, facing, 0.4), COLOR.a);
}
