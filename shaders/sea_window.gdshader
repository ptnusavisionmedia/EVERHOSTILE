shader_type spatial;
render_mode unshaded;
// Laut dalam di balik jendela bundar: berkas cahaya, rumput laut, dan ikan yang lewat.
// UV 0..1 menutupi kotak jendela.
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float fish(vec2 p, float size, float wag) {
	p /= size;
	p.y += sin(p.x * 2.2 + wag) * 0.10;
	float body = length(p * vec2(1.0, 2.5)) - 0.5;
	float tail = max(abs(p.y) - (-p.x - 0.36) * 0.62, max(-p.x - 0.82, p.x + 0.36));
	return min(body, tail) * size;
}

void fragment() {
	// Isi jendela tampak jauh di belakang kaca, jadi ikut bergeser dengan arah pandang.
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0) + look.xy / max(0.2, -look.z) * 0.8;
	float up = clamp(p.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(vec3(0.002, 0.030, 0.060), vec3(0.020, 0.300, 0.400), up * up);
	float slant = p.x + p.y * 0.35;
	float ray = texture(detail_map, vec2(slant * 0.16 + TIME * 0.004, 0.3)).g * texture(detail_map, vec2(slant * 0.31 - TIME * 0.006, 0.7)).g;
	col += vec3(0.10, 0.55, 0.60) * smoothstep(0.22, 0.46, ray) * up;
	float mist = texture(detail_map, p * 0.22 + vec2(TIME * 0.008, 0.0)).g;
	col *= 0.75 + mist * 0.5;
	// Batu karang di dasar.
	float rock = -0.62 + texture(detail_map, vec2(p.x * 0.17, 0.12)).g * 0.75 - 0.32;
	col = mix(vec3(0.003, 0.030, 0.045), col, smoothstep(-0.02, 0.05, p.y - rock));
	for (int i = 0; i < 7; i++) {
		float k = float(i);
		float x = -1.15 + k * 0.37 + sin(k * 5.1) * 0.12;
		float top = -0.15 + sin(k * 3.7) * 0.38;
		float bend = sin(p.y * 3.2 + TIME * 0.7 + k) * 0.055 * (p.y + 1.0);
		float w = 0.034 * smoothstep(top, top - 0.55, p.y) * (0.75 + 0.25 * sin(p.y * 38.0 + k));
		col = mix(col, vec3(0.004, 0.055, 0.050), smoothstep(0.012, 0.0, abs(p.x - x - bend) - w) * step(p.y, top) * 0.88);
	}
	for (int i = 0; i < 5; i++) {
		float k = float(i);
		float way = mod(k, 2.0) < 0.5 ? 1.0 : -1.0;
		float x = mod(TIME * (0.05 + k * 0.013) + k * 0.73, 3.4) - 1.7;
		vec2 c = vec2(x * way, 0.45 - k * 0.19 + sin(TIME * 0.4 + k * 2.0) * 0.05);
		float d = fish((p - c) * vec2(way, 1.0), 0.17 + 0.06 * sin(k * 4.0), TIME * 5.0 + k);
		col = mix(col, vec3(0.006, 0.075, 0.110), smoothstep(0.012, -0.012, d) * 0.85);
	}
	// Tepi kaca menggelap dan kilau lengkung di kiri atas.
	vec2 g = UV - 0.5;
	float r = length(g) * 2.0;
	col *= 1.0 - smoothstep(0.70, 1.02, r) * 0.75;
	col += vec3(0.20, 0.42, 0.46) * smoothstep(0.05, 0.0, abs(r - 0.86)) * smoothstep(0.35, 1.0, dot(normalize(g + 0.0001), vec2(-0.72, -0.69)));
	ALBEDO = col;
}
