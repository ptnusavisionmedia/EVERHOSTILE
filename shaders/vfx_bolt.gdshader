shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
// Peluru model Blender (tools/blender/vfx.py). Tiap titik model diletakkan sendiri di jalur peluru,
// jadi badan dan ekornya ikut menikung. CPU hanya menulis satu instance saat ditembakkan.
// Matriks instance dipakai sebagai data: X = titik belok, Y = sasaran (dari laras), Z.x = waktu lahir, W = laras.
// INSTANCE_CUSTOM: x = sisa jalur lurus setelah sasaran (m), y = ukuran, z = putaran (radian/detik).
// COLOR.a = nyala, UV.x = kasar.

uniform float clock = 0.0;
uniform float speed = 75.0;
uniform vec3 tint = vec3(0.2, 0.7, 1.0);   // cahaya tepi, sudah linear
varying float place;
varying float whole;
varying vec3 at_model;

void vertex() {
	at_model = VERTEX;
	vec3 bend = MODEL_MATRIX[0].xyz;
	vec3 goal = MODEL_MATRIX[1].xyz;
	vec3 from = MODEL_MATRIX[3].xyz;
	float curve = (length(bend) + length(goal - bend) + 2.0 * length(goal)) / 3.0;
	whole = curve + INSTANCE_CUSTOM.x;
	float age = clock - MODEL_MATRIX[2].x;
	float head = age * speed;
	// Dekat mata model mengecil, supaya tembakan sendiri terlihat jelas tanpa menutup layar.
	vec3 nose = from + normalize(goal + vec3(0.00001, 0.0, 0.0)) * clamp(head, 0.0, whole);
	float size = INSTANCE_CUSTOM.y * clamp(length(CAMERA_POSITION_WORLD - nose) / 4.5, 0.08, 1.0);
	place = head - VERTEX.z * size;
	float t = clamp(place / max(curve, 0.01), 0.0, 1.0);
	vec3 way = normalize(mix(bend, goal - bend, t) + vec3(0.00001, 0.0, 0.0));
	vec3 at = 2.0 * t * (1.0 - t) * bend + t * t * goal + way * (max(place - curve, 0.0) + min(place, 0.0));
	vec3 side = normalize(cross(way, vec3(0.0, 1.0, 0.0)) + vec3(0.0, 0.0, 0.00001));
	vec3 up = cross(side, way);
	float a = age * INSTANCE_CUSTOM.z;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 p = turn * VERTEX.xy * size;
	vec2 n = turn * NORMAL.xy;
	float alive = step(0.0, head) * step(head, whole + 2.4 * size) * step(0.001, size);
	VERTEX = (VIEW_MATRIX * vec4(from + (at + side * p.x + up * p.y) * alive, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * (side * n.x + up * n.y - way * NORMAL.z);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	// Bagian yang belum keluar dari laras atau sudah sampai tidak digambar.
	if (place < 0.0 || place > whole) {
		discard;
	}
	// Api, air dan arwah di ekor terkoyak makin ke belakang, tidak tampak padat.
	float torn = sin(at_model.x * 31.0 + at_model.z * 17.0) * sin(at_model.y * 27.0 - at_model.z * 23.0 + clock * 40.0) * 0.5 + 0.5;
	if (COLOR.a > 0.5 && torn < (at_model.z - 0.30) * 0.55) {
		discard;
	}
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	float top = 0.5 + 0.5 * dot(n, mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
	float shine = pow(clamp(dot(n, normalize(VIEW + mat3(VIEW_MATRIX) * vec3(0.4, 0.8, -0.2))), 0.0, 1.0), 24.0) * (1.0 - UV.x);
	vec3 solid = COLOR.rgb * (0.65 + 0.75 * top) + tint * edge * edge * 0.8 + shine * 0.9;
	vec3 glow = COLOR.rgb * (0.95 + 0.35 * facing) + vec3(0.30) * facing * facing * facing;
	ALBEDO = mix(solid, glow, COLOR.a);
}
