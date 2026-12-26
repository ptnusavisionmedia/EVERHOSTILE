shader_type spatial;
render_mode unshaded;
// Tentakel Amukan Kraken. INSTANCE_CUSTOM: x = keluar dari tanah (0..1), y = lengkung ke pusat, z = fase gerak.
#include "arena.gdshaderinc"
#include "relic.gdshaderinc"

const float HEIGHT = 3.4;
varying vec3 light;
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
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	light = WARM * lit.r * 0.35 + flash_at(p) * 0.6;
	// Air pusaran memantulkan cahaya biru ke pangkalnya.
	light += vec3(0.02, 0.24, 0.36) * (1.0 - h);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 d = texture(detail_map, box_uv(at, face) * 1.3).rgb;
	vec3 col = relic_color(COLOR.rgb, UV.y, d) * (toon_fill(n) + light);
	col += vec3(0.75, 0.95, 1.0) * gleam(n, 0.2, UV.y) * 0.35 + vec3(0.12, 0.34, 0.44) * rim_of(facing);
	ALBEDO = mix(col, relic_glow(COLOR.rgb, UV.y, facing, d.g) * 1.1, COLOR.a);
}
