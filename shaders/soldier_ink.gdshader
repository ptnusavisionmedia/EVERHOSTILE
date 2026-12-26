shader_type spatial;
render_mode unshaded, cull_front;
// Garis tinta prajurit (next_pass), mengikuti tulang yang sama.
#include "soldier.gdshaderinc"

uniform float weight = 0.0019;

void vertex() {
	follow_bones(CUSTOM2, CUSTOM3, VERTEX, NORMAL);
	float size = length(MODEL_MATRIX[0].xyz);
	float far = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * min(far * weight, 0.03) / size;
	dress = vec3(0.0);
}

void fragment() {
	ALBEDO = vec3(0.070, 0.030, 0.140);
}
