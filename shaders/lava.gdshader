shader_type spatial;
render_mode unshaded;
// Lahar kartun: kerak gelap mengapung di atas pijar jingga, mengalir pelan.
#include "arena.gdshaderinc"

varying vec2 at;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Bidang tegak (air terjun lahar, pusaran portal) memakai tinggi sebagai arah alir.
	at = p.xz + vec2(0.0, p.y);
}

void fragment() {
	float a = texture(detail_map, at * 0.16 + vec2(TIME * 0.011, TIME * 0.004)).g;
	float b = texture(detail_map, at * 0.41 - vec2(TIME * 0.007, TIME * 0.016)).g;
	float heat = a * 0.65 + b * 0.35;
	vec3 col = mix(vec3(1.0, 0.80, 0.18), vec3(1.0, 0.36, 0.02), smoothstep(0.38, 0.47, heat));
	col = mix(col, vec3(0.66, 0.07, 0.03), smoothstep(0.49, 0.54, heat));
	col = mix(col, vec3(0.16, 0.035, 0.05), smoothstep(0.585, 0.60, heat));
	ALBEDO = col;
}
