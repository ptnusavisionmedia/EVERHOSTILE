shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Ruang pamer senjata: satu bahan untuk dinding (part 0) dan lantai (part 1).
uniform vec3 accent = vec3(1.0, 0.55, 0.1);
uniform int part = 0;
varying vec3 at;

float line(float d, float w) {
	float f = fwidth(d);
	return 1.0 - smoothstep(w, w + f * 1.5, abs(d));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col;
	if (part == 0) {
		vec2 p = vec2(at.x, at.y - 1.45);
		float halo = exp(-dot(p * vec2(0.42, 0.75), p * vec2(0.42, 0.75)));
		col = mix(vec3(0.004, 0.007, 0.014), vec3(0.020, 0.030, 0.050), smoothstep(-1.6, 1.5, p.y));
		col += accent * halo * 0.20 + vec3(0.05, 0.07, 0.11) * halo;
		// Panel miring dan garis lampu vertikal di kedua sisi.
		float slant = fract((p.x + p.y * 0.55) * 0.42);
		col *= 0.86 + 0.28 * smoothstep(0.0, 0.5, slant);
		col += (accent * 0.05 + vec3(0.02)) * line(slant - 0.5, 0.004) * (0.3 + halo);
		float side = abs(abs(p.x) - 3.0);
		col += accent * (line(side, 0.022) * 0.9 + exp(-side * 5.0) * 0.10) * smoothstep(2.6, 1.2, abs(p.y));
		// Berkas lampu dari atas.
		float beam = smoothstep(0.55, 0.0, abs(p.x) / (1.0 + (1.8 - p.y) * 0.8));
		col += mix(vec3(0.10, 0.12, 0.15), accent * 0.14, 0.45) * beam * smoothstep(-1.4, 1.8, p.y) * 0.55;
		// Menggelap ke lantai supaya sambungannya tidak terlihat.
		col = mix(vec3(0.004, 0.007, 0.014), col, smoothstep(-1.35, 0.35, p.y));
	} else {
		float r = length(at.xz);
		float ang = atan(at.x, at.z);
		col = vec3(0.010, 0.014, 0.022) + accent * 0.16 * exp(-r * r * 0.45) + vec3(0.05, 0.06, 0.08) * exp(-r * r * 0.8);
		vec2 g = abs(fract(at.xz * 0.9) - 0.5);
		col += vec3(0.020, 0.026, 0.036) * line(min(0.5 - g.x, 0.5 - g.y), 0.006) * exp(-r * 0.35);
		// Cincin panggung, garis ukur, dan sapuan cahaya yang berputar.
		col += accent * (line(r - 1.55, 0.016) * 1.1 + line(r - 1.05, 0.006) * 0.5 + exp(-abs(r - 1.55) * 9.0) * 0.18);
		float tick = line(fract(ang * 48.0 / 6.28318) - 0.5, 0.10) * step(1.62, r) * step(r, 1.72);
		float sweep = pow(fract(ang / 6.28318 + TIME * 0.06), 8.0);
		col += accent * (tick * 0.45 + sweep * step(1.05, r) * step(r, 1.55) * 0.35);
		col = mix(col, vec3(0.004, 0.007, 0.014), smoothstep(2.0, 5.0, r));
	}
	ALBEDO = col;
}
