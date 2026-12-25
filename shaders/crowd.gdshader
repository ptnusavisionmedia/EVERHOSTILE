shader_type spatial;
render_mode unshaded;
// Iblis: satu mesh per jenis, anggota badan digerakkan di GPU.
// CUSTOM0 = sendi (xyz) dan nomor bagian: 0 badan, 1-2 kaki, 3-4 tangan, 5-6 sayap.
// INSTANCE_CUSTOM = ayunan kaki, tangan, badan/sayap, kilat kena tembak (negatif = terbakar).
#include "arena.gdshaderinc"

uniform vec3 waist = vec3(0.0, 0.8, 0.0);
uniform float lean = 0.0;
uniform float hound = 0.0;
uniform vec3 ember : source_color = vec3(1.0, 0.25, 0.05);

varying vec3 light;
varying vec3 edge_lit;
varying vec3 skin;
varying float fire;
varying vec3 at;
varying vec3 face;
varying flat vec2 state;

vec3 rot_x(vec3 v, float a) {
	float s = sin(a), c = cos(a);
	return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
}

vec3 rot_y(vec3 v, float a) {
	float s = sin(a), c = cos(a);
	return vec3(v.x * c + v.z * s, v.y, v.z * c - v.x * s);
}

void vertex() {
	vec4 pose = INSTANCE_CUSTOM;
	int part = int(CUSTOM0.w + 0.5);
	at = VERTEX;
	face = abs(NORMAL);
	float side = (part == 1 || part == 3 || part == 5) ? 1.0 : -1.0;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float turn = 0.0;
	if (part == 1 || part == 2) {
		turn = pose.x * side;
	} else if (part == 3 || part == 4) {
		turn = hound > 0.5 ? mix(-pose.x * side, pose.y, clamp(pose.y * 2.0, 0.0, 1.0)) : pose.y;
	} else if (part == 0 && hound > 0.5) {
		turn = pose.z;
	}
	if (part >= 5) {
		v = rot_y(v, pose.z * side);
		n = rot_y(n, pose.z * side);
	} else {
		v = rot_x(v, turn);
		n = rot_x(n, turn);
	}
	v += CUSTOM0.xyz;
	if (hound < 0.5 && part != 1 && part != 2) {
		v = rot_x(v - waist, -lean) + waist;
		n = rot_x(n, -lean);
	}
	VERTEX = v;
	NORMAL = n;
	vec3 p = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	float moon = mix(lit.g, 1.0, 0.3);
	state = vec2(max(pose.w, 0.0), max(-pose.w, 0.0));
	float facing = max(dot(normalize(mat3(MODEL_MATRIX) * n), MOON_DIR), 0.0);
	light = SHADE + MOON * moon * facing + WARM * lit.r * 1.9 + flash_at(p);
	edge_lit = (vec3(0.20, 0.27, 0.45) * moon + WARM * lit.r * 0.6 + ember * 0.16) * (1.0 - state.y);
	// Kulit alami: lebih kusam dan bergradasi, bukan warna mainan.
	fire = COLOR.a < 0.5 ? 1.0 : 0.0;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float pulse = 0.8 + 0.25 * sin(TIME * 5.0 + p.x * 2.0 + p.z);
	skin = mix(mix(vec3(dot(base, vec3(0.3, 0.55, 0.15))), base, 0.80) * mix(0.42, 0.85, smoothstep(0.0, 1.0, p.y)),
		base * 2.6 * pulse * (1.0 - state.y), fire);
}

void fragment() {
	vec2 uv = face.y > max(face.x, face.z) ? at.xz : (face.x > face.z ? at.zy : at.xy);
	vec3 d = texture(detail_map, uv * 1.6).rgb;
	float pore = texture(detail_map, uv * 5.5).r;
	// Kulit kasar: noda besar, pori halus, dan retakan gelap.
	vec3 col = mix(skin * (0.35 + 1.25 * d.r + 0.9 * pore) * (1.0 - 0.7 * d.b), vec3(0.012), state.y);
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	// Lekuk badan digelapkan dan bagian yang menghadap kamera diberi kilau lembap.
	vec3 lit = light * mix(0.55, 1.0, smoothstep(0.0, 0.75, facing));
	col = mix(col * lit + light * pow(facing, 14.0) * (0.25 + pore) * 0.045 * (1.0 - state.y), skin, fire) + edge_lit * edge * edge;
	// Terang berlebih diredam supaya warnanya tidak rata seperti plastik.
	col = mix(col / (1.0 + 0.55 * max(col.r, max(col.g, col.b))), col, fire);
	col += ember * d.b * (0.10 + state.y * (1.0 - state.y) * 9.0);
	ALBEDO = col + vec3(1.0, 0.75, 0.6) * state.x * mix(0.30, 1.1, smoothstep(4.0, 13.0, -VERTEX.z));
}
