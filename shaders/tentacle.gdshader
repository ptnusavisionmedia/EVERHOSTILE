shader_type spatial;
render_mode unshaded;
// Tentakel Amukan Kraken. INSTANCE_CUSTOM: x = keluar dari tanah (0..1), y = lengkung ke pusat, z = fase gerak.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"

const float HEIGHT = 3.4;
varying vec3 light;
varying vec3 edge_lit;
varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = abs(NORMAL);
	float h = clamp(VERTEX.y / HEIGHT, 0.0, 1.0);
	float phase = INSTANCE_CUSTOM.z;
	// Lengkung bertambah ke ujung, seperti otot yang menggulung.
	float bend = -(INSTANCE_CUSTOM.y * h * h + 0.16 * h * sin(TIME * 3.1 + phase + h * 2.6));
	float sway = 0.34 * h * h * sin(TIME * 2.3 + phase * 1.7 + h * 4.0);
	float mid = bend * 0.4;
	float c = cos(bend);
	float s = sin(bend);
	float up = h * HEIGHT;
	vec3 spine = vec3(sway * HEIGHT * 0.5, up * cos(mid), up * sin(mid));
	VERTEX = spine + vec3(VERTEX.x, -VERTEX.z * s, VERTEX.z * c);
	NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	VERTEX.y -= (1.0 - INSTANCE_CUSTOM.x) * (HEIGHT + 0.2);

	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	float moon = mix(lit.g, 1.0, 0.45);
	light = SHADE * 1.7 + MOON * moon * max(dot(n, MOON_DIR), 0.0) * 1.3 + WARM * lit.r * 1.5 + flash_at(p);
	// Air pusaran memantulkan cahaya biru ke pangkalnya.
	light += vec3(0.02, 0.34, 0.52) * (1.0 - h) * 0.45;
	edge_lit = vec3(0.16, 0.62, 0.85) * (0.5 + 0.5 * moon);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 d = texture(detail_map, box_uv(at, face) * 1.3).rgb;
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	vec3 col = relic_color(COLOR.rgb, UV.y, d);
	// Kulit basah: kilap sempit yang ikut urat kulitnya.
	float wet = smoothstep(0.86, 0.99, facing) * smoothstep(0.35, 0.7, d.r) * 0.35;
	ALBEDO = mix(col * light + edge_lit * edge * edge * edge * 0.7 + wet, relic_glow(COLOR.rgb, UV.y, facing, d.g) * 1.7, COLOR.a);
}
