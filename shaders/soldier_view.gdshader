shader_type spatial;
render_mode unshaded;
// Tangan prajurit di first person: cahaya peta ditambah isi lembut di ruang kamera.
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
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	float moon = mix(lit.g, 1.0, 0.45);
	light = vec3(0.24, 0.27, 0.36) + MOON * moon * max(dot(n, MOON_DIR), 0.0) + WARM * lit.r * 1.3 * (0.6 + 0.4 * n.y) + flash_at(p) * 0.5;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	dress = uniform_kind(UV);
}

void fragment() {
	// Kain dan karet: satu bacaan noda, tanpa pantulan studio, karena tangan menutupi banyak piksel.
	vec2 uv = box_uv(at, face);
	vec3 d = calm(texture(detail_map, uv * 2.4).rgb);
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	vec3 col = relic_color(COLOR.rgb * cloth(uv), UV.y, d);
	float fill = 0.46 + 0.45 * max(NORMAL.y * 0.7 + NORMAL.z * 0.45, 0.0);
	vec3 body = col * (light + fill) * mix(0.62, 1.0, facing) + vec3(0.10, 0.13, 0.18) * edge * edge * edge * (1.1 - UV.x * 0.6);
	ALBEDO = mix(body, relic_glow(COLOR.rgb, UV.y, facing, d.g) * 1.5, COLOR.a);
}
