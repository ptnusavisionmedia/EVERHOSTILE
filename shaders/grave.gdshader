shader_type spatial;
render_mode unshaded;
// Tangan dan Raja Kubur (tools/blender/vfx.py). INSTANCE_CUSTOM: x = keluar dari tanah (0..1),
// y = kepalan jari (tangan) atau ayunan badan dalam radian (raja), z = fase, w = tinggi dasar tangan.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"

uniform bool king = false;
const float PALM = 1.05;       // tinggi telapak model tangan
const float FINGER = 0.32;     // jarak jari dari poros telapak
varying vec3 light;
varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = abs(NORMAL);
	float tall = 2.6;
	if (king) {
		tall = 4.9;
		// Badan berputar makin ke atas makin jauh, jadi sabit menyapu sementara jubah tertanam di tanah.
		float h = clamp(VERTEX.y / 3.0, 0.0, 1.0);
		float a = INSTANCE_CUSTOM.y * h * h * (3.0 - 2.0 * h);
		mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX.xz = turn * VERTEX.xz;
		NORMAL.xz = turn * NORMAL.xz;
		VERTEX.xz += vec2(sin(TIME * 2.1 + VERTEX.y), cos(TIME * 1.7 + VERTEX.y)) * 0.05 * h;
	} else {
		float h = VERTEX.y - PALM;
		if (h > 0.0) {
			// Tiap jari melengkung ke poros telapak, makin ke ujung makin menekuk.
			float r = length(VERTEX.xz);
			vec2 way = VERTEX.xz / max(r, 0.001);
			float c = max(0.02, INSTANCE_CUSTOM.y + 0.10 * sin(TIME * 5.0 + INSTANCE_CUSTOM.z + way.x * 2.0));
			float a = c * h;
			float across = r - FINGER;
			float far = FINGER - (1.0 - cos(a)) / c + across * cos(a);
			VERTEX = vec3(way.x * far, PALM + sin(a) / c + across * sin(a), way.y * far);
			float out_n = dot(NORMAL.xz, way);
			vec2 side = NORMAL.xz - way * out_n;
			float n_far = out_n * cos(a) - NORMAL.y * sin(a);
			NORMAL = vec3(way.x * n_far + side.x, out_n * sin(a) + NORMAL.y * cos(a), way.y * n_far + side.y);
		}
		VERTEX.xz += vec2(sin(TIME * 3.3 + INSTANCE_CUSTOM.z), cos(TIME * 2.7 + INSTANCE_CUSTOM.z)) * 0.05 * max(0.0, VERTEX.y);
	}
	VERTEX.y -= (1.0 - INSTANCE_CUSTOM.x) * tall;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	light = WARM * arena_at(MODEL_MATRIX[3].xz).r * 0.35 + flash_at(p) * 0.6;
	// Api kubur dari retakan menerangi dari bawah.
	light += vec3(0.16, 0.42, 0.05) * clamp(1.0 - p.y / (king ? 2.6 : 1.2), 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 d = texture(detail_map, box_uv(at, face) * 1.3).rgb;
	vec3 col = relic_color(COLOR.rgb, UV.y, d) * (toon_fill(n) + light);
	col += vec3(0.9, 1.0, 0.7) * gleam(n, UV.x, UV.y) * 0.35;
	col = mix(col, vec3(0.07, 0.03, 0.14), ink_edge(facing) * 0.85);
	ALBEDO = mix(col, relic_glow(COLOR.rgb, UV.y, facing, d.g) * 1.15, COLOR.a);
}
