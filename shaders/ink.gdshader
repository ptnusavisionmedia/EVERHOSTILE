shader_type spatial;
render_mode unshaded;
// Garis tinta di sekeliling bangunan dan nisan: selubung yang sedikit lebih besar dan dibalik
// (Look.outline). Tebalnya mengikuti jarak supaya di layar tetap serupa.
#include "arena.gdshaderinc"

uniform vec3 color = vec3(0.070, 0.030, 0.140);

uniform float hide = 0.0;        // 1 = bangunannya sedang tembus pandang

varying vec3 tone;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wide = clamp(distance(CAMERA_POSITION_WORLD, p) * 0.0019, 0.007, 0.055);
	VERTEX = (VERTEX + NORMAL * wide) * (1.0 - hide);
	tone = mix(color, NIGHT, p.x > 100.0 ? beyond(p) : 0.0);
}

void fragment() {
	ALBEDO = tone;
}
