shader_type spatial;
render_mode unshaded, cull_disabled;
// Rumpun rumput bergoyang; cahayanya dihitung per ujung helai agar sangat murah.
#include "arena.gdshaderinc"

varying vec3 tone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float sway = sin(TIME * 1.7 + root.x * 0.7 + root.z * 0.5) * 0.05 + sin(TIME * 3.9 + root.x * 2.1) * 0.015;
	VERTEX.x += sway * UV.y * UV.y;
	vec3 lit = arena_at(root.xz);
	vec3 base = mix(vec3(0.030, 0.045, 0.016), COLOR.rgb * 1.5, UV.y);
	tone = base * (vec3(0.13, 0.18, 0.33) + vec3(0.42, 0.52, 0.80) * lit.g + WARM * lit.r * 2.1);
}

void fragment() {
	ALBEDO = tone;
}
