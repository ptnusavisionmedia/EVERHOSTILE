shader_type spatial;
render_mode unshaded;
// Zombie kartun: satu mesh per jenis, anggota badan digerakkan di GPU.
// Titik disimpan relatif ke sendinya. CUSTOM0 = sendi (xyz) dan nomor bagian: 0 badan, 1-2 kaki, 3-4 tangan,
// 5 kepala, 6 rahang; +10 = selubung garis tinta, +20 = ruas bawah (lewat lutut atau siku).
// INSTANCE_CUSTOM = ayunan kaki, tangan, miring badan, kilat kena tembak.
// Tanpa tekstur: warna rata dari vertex dengan dua tingkat cahaya dan tepi menyala.
#include "arena.gdshaderinc"

uniform vec3 waist = vec3(0.0, 0.8, 0.0);
uniform float lean = 0.0;

const vec3 NECK = vec3(0.0, 1.52, 0.0);
const vec3 KNEE = vec3(0.0, -0.36, -0.045);
const vec3 ELBOW = vec3(0.0, -0.29, 0.035);

varying vec3 glow;        // lentera dan kilatan tembakan
varying vec3 skin;
varying float facing_moon;
varying float open_sky;
varying flat vec3 state;  // x kilat kena, y bagian menyala, z garis tinta

vec3 rot_x(vec3 v, float a) {
	float s = sin(a), c = cos(a);
	return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
}

vec3 rot_y(vec3 v, float a) {
	float s = sin(a), c = cos(a);
	return vec3(v.x * c + v.z * s, v.y, v.z * c - v.x * s);
}

vec3 rot_z(vec3 v, float a) {
	float s = sin(a), c = cos(a);
	return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z);
}

void vertex() {
	vec4 pose = INSTANCE_CUSTOM;
	float code = CUSTOM0.w;
	float lower = step(19.5, code);
	code -= lower * 20.0;
	float ink = step(9.5, code);
	int part = int(code - ink * 10.0 + 0.5);
	// Tiap zombie sedikit berbeda ukuran; dipakai sebagai benih supaya geraknya tidak serempak.
	float seed = fract(length(MODEL_MATRIX[0].xyz) * 37.0) * 6.28;
	float attack = smoothstep(1.7, 2.5, pose.y);
	// Tangan terangkat: badan menarik ke belakang. Menghantam: badan maju.
	float lunge = (1.25 - pose.y) * 0.28;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (part == 1 || part == 2) {
		float side = part == 1 ? 1.0 : -1.0;
		float turn = pose.x * side;
		if (lower > 0.5) {
			float bend = -(0.10 + max(0.0, -turn) * 1.35 + max(0.0, turn) * 0.25);
			v = rot_x(v - KNEE, bend) + KNEE;
			n = rot_x(n, bend);
		}
		v = rot_x(v, turn);
		n = rot_x(n, turn);
	} else if (part == 3 || part == 4) {
		float side = part == 3 ? 1.0 : -1.0;
		// Kedua tangan tidak pernah sejajar: yang kiri lebih rendah, dan berayun bergantian.
		float turn = pose.y + side * -0.16 + pose.x * side * 0.18;
		if (lower > 0.5) {
			float bend = 0.20 + sin(TIME * 3.1 + seed + side) * 0.14 + attack * 0.75;
			v = rot_x(v - ELBOW, bend) + ELBOW;
			n = rot_x(n, bend);
		}
		v = rot_x(v, turn);
		n = rot_x(n, turn);
	}
	if (part == 6) {
		// Rahang mengunyah pelan, menganga lebar saat menyerang.
		float open = -(0.04 + max(0.0, sin(TIME * 2.7 + seed)) * 0.22 + attack * 0.45);
		v = rot_x(v, open);
		n = rot_x(n, open);
	}
	v += CUSTOM0.xyz;
	if (part == 5 || part == 6) {
		float nod = sin(TIME * 2.1 + seed) * 0.09 - lunge * 0.5 + lean * 0.45;
		float tilt = sin(TIME * 1.3 + seed * 2.0) * 0.17 + pose.z * 0.9;
		float look = sin(TIME * 0.9 + seed) * 0.22 * (1.0 - attack);
		v = rot_y(rot_z(rot_x(v - NECK, nod), tilt), look) + NECK;
		n = rot_y(rot_z(rot_x(n, nod), tilt), look);
	}
	if (part != 1 && part != 2) {
		float twist = pose.x * 0.22;
		v = rot_y(rot_z(rot_x(v - waist, -(lean + lunge)), pose.z), twist) + waist;
		n = rot_y(rot_z(rot_x(n, -(lean + lunge)), pose.z), twist);
	}
	// Badan naik-turun mengikuti langkah.
	v.y += abs(pose.x) * 0.07 - 0.015;
	vec3 p = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	v += n * ink * clamp(distance(CAMERA_POSITION_WORLD, p) * 0.0018, 0.005, 0.045);
	VERTEX = v;
	NORMAL = n;
	vec3 lit = arena_at(MODEL_MATRIX[3].xz);
	facing_moon = dot(normalize(mat3(MODEL_MATRIX) * n), MOON_DIR);
	open_sky = mix(lit.g, 1.0, 0.45);
	glow = WARM * lit.r * 0.5 + flash_at(p);
	skin = COLOR.rgb;
	state = vec3(max(pose.w, 0.0), COLOR.a < 0.5 ? 1.0 : 0.0, ink);
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float edge = rim_of(facing);
	// Zombie sedikit lebih terang dari tanah supaya selalu terbaca.
	vec3 col = skin * (vec3(0.66, 0.62, 0.80) + vec3(0.40, 0.44, 0.28) * smoothstep(0.12, 0.18, facing_moon) * open_sky + glow);
	col += (skin * 0.25 + vec3(0.10, 0.13, 0.20)) * edge * open_sky;
	col = mix(col, skin * 1.05, state.y);
	col = mix(col, vec3(1.0, 0.94, 0.86), min(state.x, 1.0) * 0.75);
	ALBEDO = mix(col, INK, state.z);
}
