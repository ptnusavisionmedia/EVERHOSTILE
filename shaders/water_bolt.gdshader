shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
// Jejak cahaya di belakang peluru, dalam satu pita: UV.x melintang, UV.y dari ekor (0) ke ujung (1).
// Seluruh gerak dan belokannya dihitung di GPU. Matriks instance dipakai sebagai data:
// kolom X = titik belok, Y = sasaran (dari laras), Z = (waktu lahir, panjang pita, lebar), W = laras.
// COLOR.a = sisa jalur lurus setelah sasaran, dalam meter.

uniform float clock = 0.0;
uniform float speed = 75.0;
varying vec3 tint;

void vertex() {
	vec3 bend = MODEL_MATRIX[0].xyz;
	vec3 goal = MODEL_MATRIX[1].xyz;
	vec3 info = MODEL_MATRIX[2].xyz;
	tint = COLOR.rgb;
	float curve = (length(bend) + length(goal - bend) + 2.0 * length(goal)) / 3.0;
	float whole = curve + COLOR.a;
	float head = (clock - info.x) * speed;
	float s = clamp(head - info.y * (1.0 - UV.y), 0.0, whole);
	float t = min(s / max(curve, 0.01), 1.0);
	vec3 way = normalize(mix(bend, goal - bend, t) + vec3(0.00001, 0.0, 0.0));
	vec3 at = 2.0 * t * (1.0 - t) * bend + t * t * goal + way * max(s - curve, 0.0);
	// Pita selalu menghadap kamera. Dekat mata ia menipis, supaya tembakan sendiri tidak menutup layar.
	vec3 eye = CAMERA_POSITION_WORLD - (MODEL_MATRIX[3].xyz + at);
	vec3 side = normalize(cross(eye, way) + vec3(0.0, 0.0, 0.00001));
	// Pita habis masuk ke titik akhir, lalu hilang.
	float alive = step(0.0, head) * step(head, whole + info.y * 0.6) * step(0.001, info.y);
	VERTEX = MODEL_MATRIX[3].xyz + at + side * (UV.x - 0.5) * info.z * clamp(length(eye) / 9.0, 0.12, 1.0) * alive;
}

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float along = UV.y;
	// Ujung meruncing, ekor menipis; riak kecil supaya tidak seperti laser lurus.
	float width = mix(0.3, 1.0, along) * (1.0 - smoothstep(0.88, 1.0, along) * 0.75);
	width *= 0.86 + 0.14 * sin(along * 34.0);
	float body = 1.0 - smoothstep(width * 0.55, width, across);
	float core = (1.0 - smoothstep(width * 0.1, width * 0.42, across)) * smoothstep(0.45, 0.8, along);
	ALBEDO = mix(tint, mix(tint, vec3(1.0), 0.87), core);
	ALPHA = body * along * (0.45 + 0.35 * along);
}
