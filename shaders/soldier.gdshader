shader_type spatial;
render_mode unshaded;
// Prajurit di lobby: kain loreng rata, bayangan dua tingkat, dan tepi menyala.
#include "relic.gdshaderinc"
#include "soldier.gdshaderinc"

varying vec3 at;
varying vec3 face;

void vertex() {
	follow_bones(CUSTOM2, CUSTOM3, VERTEX, NORMAL);
	at = CUSTOM0.xyz;
	face = abs(CUSTOM1.xyz);
	dress = uniform_kind(UV);
}

void fragment() {
	vec2 uv = box_uv(at, face);
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	float edge = smoothstep(0.58, 0.65, 1.0 - facing);
	vec3 col = person_color(COLOR.rgb, uv, UV.y) * toon_fill(n);
	// Cahaya jingga lentera dari belakang kanan, ungu dari kiri.
	col += mix(vec3(0.20, 0.16, 0.42), vec3(0.62, 0.34, 0.12), step(0.0, n.x)) * edge * 0.8;
	col += vec3(1.0) * gleam(n, UV.x, UV.y) * 0.25;
	ALBEDO = mix(col, relic_glow(COLOR.rgb, UV.y, facing, 0.4), COLOR.a);
}
