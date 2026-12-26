shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Tanah kubur yang merekah: lempeng tanah, celah api hijau, dan lingkar aksara.
// INSTANCE_CUSTOM: x = kekuatan (0..1), y = umur (detik).
varying float power;
varying float age;

void vertex() {
	power = INSTANCE_CUSTOM.x;
	age = INSTANCE_CUSTOM.y;
}

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float edge(float d) {
	float f = fwidth(d);
	return smoothstep(-f, f, d);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// Jarak ke tepi sel Voronoi = celah tanah.
	vec2 g = p * 4.2;
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float a = 8.0;
	float b = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float d = length(o + 0.15 + 0.7 * hash(cell + o) - f);
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	float gap = b - a;
	float open = power * mix(0.34, 0.05, smoothstep(0.1, 0.95, r)) * (0.88 + 0.12 * sin(age * 9.0 + r * 8.0));
	float crack = 1.0 - edge(gap - open);
	float core = 1.0 - edge(gap - open * 0.45);
	vec3 col = mix(vec3(0.20, 0.09, 0.26), vec3(0.30, 0.15, 0.36), edge(a - 0.34));
	col = mix(col, vec3(0.07, 0.03, 0.14), 1.0 - edge(gap - open - 0.045));
	col = mix(col, vec3(0.30, 0.86, 0.14), crack);
	col = mix(col, vec3(0.88, 1.0, 0.55), core);
	// Lingkar kutukan: dua garis dan deretan aksara yang berputar.
	float turn = atan(p.y, p.x) + age * 0.7;
	float ring = max(1.0 - edge(abs(r - 0.90) - 0.012), 1.0 - edge(abs(r - 0.72) - 0.010));
	float slot = turn * 18.0 / 6.28318;
	vec2 rune = vec2(fract(slot) - 0.5, (r - 0.81) * 9.0);
	vec2 kind = hash(vec2(mod(floor(slot), 18.0), 3.0));
	float mark = 1.0 - edge(min(abs(rune.x + (kind.x - 0.5) * 0.3), abs(rune.y - rune.x * (kind.y * 3.0 - 1.5)) * 0.7) - 0.07);
	mark *= step(abs(rune.x), 0.30) * step(abs(rune.y), 0.48);
	float sign_ = max(ring, mark);
	col = mix(col, vec3(0.74, 0.36, 1.0), sign_ * (1.0 - crack));
	float soil = 1.0 - edge(r - 0.70 * power);
	ALBEDO = col;
	ALPHA = clamp(max(soil * 0.92, max(sign_, crack * step(r, 0.97)) * smoothstep(0.0, 0.5, power)), 0.0, 1.0) * smoothstep(0.0, 0.15, power);
}
