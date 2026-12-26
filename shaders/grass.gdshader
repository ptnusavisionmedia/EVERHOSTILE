shader_type spatial;
render_mode unshaded, cull_disabled;
// Rumput dan bunga kartun: helai lebar bergoyang, pangkal gelap, ujung terang.
// Cahayanya dihitung per ujung helai agar sangat murah. UV.x = 1 untuk kelopak dan jamur menyala.
#include "arena.gdshaderinc"

varying vec3 tone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float sway = sin(TIME * 1.7 + root.x * 0.7 + root.z * 0.5) * 0.05 + sin(TIME * 3.9 + root.x * 2.1) * 0.015;
	VERTEX.x += sway * UV.y * UV.y;
	vec3 lit = arena_at(root.xz);
	vec3 base = mix(COLOR.rgb * vec3(0.34, 0.52, 0.68), COLOR.rgb, clamp(UV.y + UV.x, 0.0, 1.0));
	vec3 light = SHADE * 1.05 + MOON * smoothstep(0.35, 0.65, lit.g) + WARM * pool(lit.r) * 0.5 + flash_at(root);
	tone = mix(base * max(light, vec3(UV.x * 0.75)), NIGHT, beyond(root));
}

void fragment() {
	ALBEDO = tone;
}
