shader_type spatial;
render_mode unshaded;
// Senjata di tangan (first person): model rinci dengan cahaya peta yang sudah dipanggang
// ditambah pantulan lampu tetap di ruang kamera, jadi selalu terbaca walau di tempat gelap.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"
#include "relic_motion.gdshaderinc"

uniform float shrink = 1.0;        // skala rig di scripts/viewmodel.gd, untuk relief

varying vec3 light;
varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = abs(NORMAL);
	relic_move(VERTEX, NORMAL, CUSTOM0, CUSTOM1, CUSTOM2);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	float moon = mix(lit.g, 1.0, 0.45);
	light = vec3(0.24, 0.27, 0.36) + MOON * moon * max(dot(n, MOON_DIR), 0.0) + WARM * lit.r * 1.3 * (0.6 + 0.4 * n.y) + flash_at(p) * 0.5;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec2 uv = box_uv(at, face);
	vec3 d = texture(detail_map, uv * 2.4).rgb;
	float fine = texture(detail_map, uv * 7.0).r;
	float kind = UV.y;
	float metal = 1.0 - min(1.0, abs(abs(kind) - 0.5) * 2.0);
	float pearl = max(0.0, kind - 0.5) * 2.0;
	float h = (d.r + fine * 0.6 - d.b * 0.7) * mix(0.0011, 0.0002, pearl) * (kind < -0.1 ? 0.22 : 1.0) * shrink;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL), r2 = cross(NORMAL, px);
	float area = dot(px, r1);
	vec3 slope = sign(area) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 n = normalize(abs(area) * NORMAL - slope);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 col = relic_color(COLOR.rgb, kind, d);
	col *= mix(vec3(1.0), nacre(facing, d.g) * 1.1, pearl);
	float rough = clamp(UV.x + (fine - 0.5) * 0.25, 0.08, 1.0);
	float rim = pow(1.0 - facing, 5.0);
	vec3 shine = mix(vec3(0.045), col, metal) + (1.0 - rough) * rim * 0.4;
	// Lampu isi lembut dari atas kamera supaya bentuknya terbaca.
	float fill = 0.30 + 0.45 * max(n.y * 0.7 + n.z * 0.45, 0.0);
	vec3 body = col * (light + fill) * (1.0 - metal * 0.45) + shine * studio(reflect(-VIEW, n), rough) * (1.0 - rough * 0.72) * mix(0.7, 1.35, metal);
	float flow = texture(detail_map, uv * 1.6 + vec2(TIME * 0.05, TIME * 0.02)).g;
	ALBEDO = mix(body, relic_glow(COLOR.rgb, kind, facing, flow) * 1.5, COLOR.a);
}
