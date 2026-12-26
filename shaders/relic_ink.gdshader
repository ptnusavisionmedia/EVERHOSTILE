shader_type spatial;
render_mode unshaded, cull_front;
// Garis tinta senjata (next_pass): bentuk yang sama, sedikit lebih besar, hanya sisi belakangnya.
#include "relic_motion.gdshaderinc"

uniform float weight = 0.0019;

void vertex() {
	relic_move(VERTEX, NORMAL, CUSTOM0, CUSTOM1, CUSTOM2);
	float size = length(MODEL_MATRIX[0].xyz);
	float far = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * min(far * weight, 0.03) / size;
}

void fragment() {
	ALBEDO = vec3(0.070, 0.030, 0.140);
}
