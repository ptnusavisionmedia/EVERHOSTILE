shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Segel pemanggil di tanah: tanah hangus, dua lingkar, pentagram terbalik, dan aksara berputar.
// INSTANCE_CUSTOM: x = kekuatan (0..1), y = umur (detik).
varying float power;
varying float age;

void vertex() {
	power = INSTANCE_CUSTOM.x;
	age = INSTANCE_CUSTOM.y;
}

float edge(float d) {
	float f = fwidth(d);
	return smoothstep(-f, f, d);
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

vec2 corner(float i, float turn) {
	float a = turn + i * 6.28318 / 5.0;
	return vec2(cos(a), sin(a)) * 0.70;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = 1.5708 + age * 0.5;
	float star = 9.0;
	for (int i = 0; i < 5; i++) {
		star = min(star, line(p, corner(float(i), turn), corner(float(i) + 2.0, turn)));
	}
	float rings = min(abs(r - 0.93) - 0.016, min(abs(r - 0.72) - 0.012, abs(r - 0.22) - 0.010));
	float spin = atan(p.y, p.x) - age * 0.9;
	float slot = spin * 22.0 / 6.28318;
	vec2 rune = vec2(fract(slot) - 0.5, (r - 0.825) * 11.0);
	float kind = fract(sin(mod(floor(slot), 22.0) * 91.7) * 4375.5);
	float mark = min(abs(rune.x + (kind - 0.5) * 0.3), abs(rune.y - rune.x * (kind * 3.0 - 1.5)) * 0.6) - 0.08;
	mark = max(mark, max(abs(rune.x) - 0.28, abs(rune.y) - 0.55));
	float shape = min(min(star - 0.012, rings), mark);
	float fire = 1.0 - edge(shape);
	float hot = 1.0 - edge(shape + 0.008);
	float pulse = 0.85 + 0.15 * sin(age * 10.0 - r * 9.0);
	float ground = (1.0 - edge(r - 0.96)) * 0.62;
	vec3 col = mix(vec3(0.07, 0.01, 0.02), vec3(0.30, 0.03, 0.03), smoothstep(0.4, 1.0, r));
	col = mix(col, vec3(1.0, 0.22, 0.04) * pulse, fire);
	col = mix(col, vec3(1.0, 0.86, 0.40), hot);
	col += vec3(0.6, 0.10, 0.02) * exp(-max(shape, 0.0) * 22.0) * (1.0 - fire) * step(r, 1.0);
	ALBEDO = col;
	ALPHA = clamp(max(ground, fire), 0.0, 1.0) * clamp(power, 0.0, 1.0);
}
