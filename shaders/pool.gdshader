shader_type spatial;
render_mode unshaded;
// Permukaan kolam bercahaya di bawah etalase senjata.
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz * 0.30;
	float a = texture(detail_map, p + TIME * vec2(0.012, 0.008)).g;
	float b = texture(detail_map, p * 1.35 - TIME * vec2(0.010, 0.014)).g;
	float web = 1.0 - smoothstep(0.0, 0.07, abs(a - b));
	float r = length(at.xz);
	float ring = smoothstep(0.05, 0.0, abs(fract(r * 1.3 - TIME * 0.12) - 0.5) - 0.02) * 0.12;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(view.y, 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.004, 0.10, 0.15), vec3(0.01, 0.24, 0.30), a) + vec3(0.12, 0.62, 0.62) * (web * 0.55 + ring) + vec3(0.02, 0.16, 0.20) * edge;
}
