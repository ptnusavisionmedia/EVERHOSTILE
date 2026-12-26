shader_type spatial;
render_mode unshaded;
// Zombie kartun: satu mesh per jenis, anggota badan digerakkan di GPU.
// CUSTOM0 = sendi (xyz) dan nomor bagian: 0 badan, 1-2 kaki, 3-4 tangan; ditambah 10 = selubung garis tinta.
// INSTANCE_CUSTOM = ayunan kaki, tangan, miring badan, kilat kena tembak.
// Tanpa tekstur: warna rata dari vertex dengan dua tingkat cahaya dan tepi menyala.
#include "arena.gdshaderinc"

uniform vec3 waist = vec3(0.0, 0.8, 0.0);
uniform float lean = 0.0;

varying vec3 glow;        // lentera dan kilatan tembakan
varying vec3 skin;
varying float facing_moon;
varying float open_sky;
varying flat vec3 state;  // x kilat kena, y bagian menyala, z garis tinta

vec3 rot_x(vec3 v, float a) {
	float s = sin(a), c = cos(a);
	return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
}

vec3 rot_z(vec3 v, float a) {
	float s = sin(a), c = cos(a);
	return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z);
}

void vertex() {
	vec4 pose = INSTANCE_CUSTOM;
	float ink = step(9.5, CUSTOM0.w);
	int part = int(CUSTOM0.w - ink * 10.0 + 0.5);
	float side = (part == 1 || part == 3) ? 1.0 : -1.0;
	// Kedua tangan tidak pernah sejajar: yang kiri lebih rendah.
	float turn = part == 0 ? 0.0 : (part < 3 ? pose.x * side : pose.y + side * -0.16);
	vec3 v = rot_x(VERTEX, turn) + CUSTOM0.xyz;
	vec3 n = rot_x(NORMAL, turn);
	if (part != 1 && part != 2) {
		v = rot_z(rot_x(v - waist, -lean), pose.z) + waist;
		n = rot_z(rot_x(n, -lean), pose.z);
	}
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
