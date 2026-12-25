shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Pusaran air di tanah. INSTANCE_CUSTOM: x = kekuatan (0..1), y = umur (detik).
varying float power;
varying float age;

void vertex() {
	power = INSTANCE_CUSTOM.x;
	age = INSTANCE_CUSTOM.y;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// Bagian dalam berputar lebih cepat, seperti pusaran sungguhan.
	float turn = age * (1.6 + 1.5 / (r + 0.35));
	float c = cos(turn);
	float s = sin(turn);
	vec2 q = vec2(p.x * c - p.y * s, p.x * s + p.y * c);
	float n = noise(q * 6.0 + 7.0) * 0.6 + noise(q * 15.0) * 0.4;
	float a = atan(p.y, p.x);
	// Dua lapis lengan pusaran; garis buihnya tipis dan terputus-putus.
	float arms = 0.5 + 0.5 * sin(a * 5.0 + r * 13.0 + age * 7.0 + n * 3.4);
	float fine = 0.5 + 0.5 * sin(a * 11.0 + r * 24.0 + age * 9.0 + n * 5.0);
	float rim = 1.0 - smoothstep(0.74, 0.97, r + (n - 0.5) * 0.30);
	vec3 deep = mix(vec3(0.003, 0.018, 0.042), vec3(0.008, 0.085, 0.16), smoothstep(0.04, 0.7, r));
	vec3 col = mix(deep, vec3(0.02, 0.24, 0.36), arms * arms * smoothstep(0.08, 0.6, r) * 0.7);
	float foam = smoothstep(0.80, 1.05, arms * 0.55 + n * 0.62) * smoothstep(0.15, 0.5, r) * 0.7;
	foam = max(foam, smoothstep(0.90, 1.12, fine * 0.5 + n * 0.75) * smoothstep(0.3, 0.7, r) * 0.55);
	foam = max(foam, smoothstep(0.70, 0.84, r) * smoothstep(0.42, 0.72, n) * 0.7);
	ALBEDO = mix(col, vec3(0.50, 0.76, 0.86), foam);
	ALPHA = rim * power * mix(0.80, 0.95, max(foam, 1.0 - r));
}
