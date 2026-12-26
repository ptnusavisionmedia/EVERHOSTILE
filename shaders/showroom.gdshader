shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Ruang pamer senjata: satu bahan untuk dinding (part 0) dan lantai (part 1).
// Dindingnya gambar gudang senjata; panggung dan cahayanya memakai warna keluarga senjata.
uniform vec3 accent = vec3(1.0, 0.7, 0.2);
uniform int part = 0;
uniform sampler2D wall : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 at;

float edge(float d) {
	float f = fwidth(d);
	return smoothstep(-f, f, d);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 deep = accent * 0.16 + vec3(0.10, 0.05, 0.24);
	vec3 mid = accent * 0.27 + vec3(0.13, 0.07, 0.30);
	vec3 ink = vec3(0.070, 0.030, 0.140);
	vec3 col;
	if (part == 0) {
		// Dinding gudang senjata dari Blender, sedikit diperbesar supaya pajangannya
		// masuk di dalam gerbang ruangan.
		col = texture(wall, (UV - 0.5) / vec2(0.82, 0.90) + 0.5).rgb;
		// Cahaya warna keluarga senjata di ceruk, dan nyala obor yang bergoyang.
		vec2 p = vec2(at.x, at.y - 1.25);
		col += accent * 0.20 * (1.0 - smoothstep(0.1, 1.15, length(p)));
		float side = abs(abs(at.x) - 0.94);
		float flick = 0.5 + 0.3 * sin(TIME * 9.0 + at.x) + 0.2 * sin(TIME * 23.0);
		col += vec3(1.0, 0.45, 0.12) * flick * 0.10 * (1.0 - smoothstep(0.0, 0.55, length(vec2(side, at.y - 1.66))));
		col = mix(col, ink, 1.0 - edge(at.y - 0.03));
	} else {
		float r = length(at.xz);
		if (r > 1.80) discard;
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
