shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Ruang pamer senjata bergaya komik: satu bahan untuk dinding (part 0) dan lantai (part 1).
// Berkas sinar berputar pelan, titik cetak, dan panggung bulat memakai warna keluarga senjata.
uniform vec3 accent = vec3(1.0, 0.7, 0.2);
uniform int part = 0;
varying vec3 at;

float edge(float d) {
	float f = fwidth(d);
	return smoothstep(-f, f, d);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 deep = mix(vec3(0.17, 0.09, 0.38), accent, 0.10);
	vec3 mid = mix(vec3(0.27, 0.15, 0.56), accent, 0.18);
	vec3 ink = vec3(0.070, 0.030, 0.140);
	vec3 col;
	if (part == 0) {
		vec2 p = vec2(at.x, at.y - 1.25);
		float r = length(p * vec2(0.82, 1.0));
		float ray = edge(sin(atan(p.y, p.x) * 14.0 + TIME * 0.10));
		col = mix(deep, mid, ray);
		// Lingkaran terang di belakang senjata, bertepi tegas.
		vec3 hot = mix(mix(vec3(0.42, 0.24, 0.78), accent, 0.42), vec3(1.0), 0.04);
		col = mix(col, mix(mid, hot, 0.55), 1.0 - edge(r - 1.95));
		col = mix(col, hot, 1.0 - edge(r - 1.45));
		// Titik cetak komik mengecil ke tengah.
		vec2 g = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p * 7.0;
		float dots = 1.0 - edge(length(fract(g) - 0.5) - clamp((r - 1.7) * 0.22, 0.0, 0.42));
		col = mix(col, col * 0.80, dots);
		col = mix(col, ink, 1.0 - edge(at.y - 0.03));
	} else {
		float r = length(at.xz);
		float ang = atan(at.x, at.z);
		vec3 top = mix(vec3(0.46, 0.30, 0.82), accent, 0.22);
		col = mix(deep, mid, edge(sin(ang * 14.0)) * 0.6);
		col = mix(col, ink, 1.0 - edge(r - 1.80));
		col = mix(col, accent, 1.0 - edge(r - 1.76));
		col = mix(col, ink, 1.0 - edge(r - 1.60));
		col = mix(col, top, 1.0 - edge(r - 1.57));
		col = mix(col, top * 1.14, (1.0 - edge(r - 1.12)));
		// Bintang pelan berputar dan garis ukur di cincin.
		float spin = fract((ang + TIME * 0.12) * 5.0 / 6.28318) - 0.5;
		col = mix(col, mix(top, accent, 0.55), 1.0 - edge(r - mix(0.92, 0.42, smoothstep(0.0, 0.5, abs(spin)))));
		float tick = 1.0 - edge(abs(fract(ang * 36.0 / 6.28318) - 0.5) - 0.12);
		col = mix(col, ink, tick * edge(r - 1.63) * (1.0 - edge(r - 1.72)) * 0.7);
	}
	ALBEDO = col;
}
