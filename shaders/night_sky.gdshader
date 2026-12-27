shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// Langit senja kartun: pita warna dari merah muda ke ungu tua, bulan raksasa, bintang bersudut,
// dan awan bertepi tegas. Dipakai di arena (first person) dan di Beranda.
#include "arena.gdshaderinc"

uniform vec3 moon_way = vec3(0.6496, 0.6428, -0.4059);
uniform float hell = 0.0;      // 1 = langit Neraka: bara, asap, dan matahari gerhana

varying vec3 way;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	way = VERTEX;
}

void fragment() {
	vec3 d = normalize(way);
	float high = clamp(d.y, 0.0, 1.0);
	vec3 aim = normalize(moon_way);
	float near = dot(d, aim);
	// Cakrawala menyatu dengan tanah di luar tembok.
	vec3 col = mix(night_tone, mix(vec3(0.93, 0.42, 0.58), vec3(1.0, 0.36, 0.05), hell), smoothstep(0.00, 0.10, high));
	col = mix(col, mix(vec3(0.55, 0.26, 0.70), vec3(0.62, 0.07, 0.06), hell), smoothstep(0.08, 0.26, high));
	col = mix(col, mix(vec3(0.20, 0.14, 0.50), vec3(0.11, 0.01, 0.05), hell), smoothstep(0.24, 0.62, high));
	// Lingkaran cahaya bertingkat di sekitar bulan.
	col += mix(vec3(0.10, 0.10, 0.22), vec3(0.30, 0.10, 0.02), hell) * (smoothstep(0.930, 0.934, near) + smoothstep(0.965, 0.968, near) + smoothstep(0.984, 0.986, near)) * 0.55;
	vec2 dome = d.xz / (0.35 + high);
	vec2 grid = dome * 15.0;
	vec2 cell = floor(grid);
	vec2 q = abs(fract(grid) - vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.6 - 0.2);
	float luck = hash(cell);
	float blink = 0.75 + 0.25 * sin(TIME * 1.6 + luck * 40.0);
	float star = smoothstep(0.30, 0.20, sqrt(q.x) + sqrt(q.y)) * step(0.60, luck) * blink;
	vec3 star_tone = luck > 0.86 ? vec3(1.0, 0.72, 0.85) : (luck > 0.73 ? vec3(1.0, 0.92, 0.60) : vec3(0.75, 0.92, 1.0));
	// Awan bergumpal dua lapis dengan tepi terang.
	float fog = textureLod(detail_map, dome * vec2(0.13, 0.19) + vec2(TIME * 0.0009, 0.0), 1.0).g + (textureLod(detail_map, dome * 0.52, 0.0).g - 0.5) * 0.30;
	float open = smoothstep(0.03, 0.14, high);
	float cloud = smoothstep(0.56, 0.575, fog) * open;
	float heart = smoothstep(0.625, 0.64, fog) * open;
	star_tone = mix(star_tone, vec3(1.0, 0.55, 0.12), hell);
	col = mix(col, star_tone, star * smoothstep(0.05, 0.25, high) * (1.0 - cloud));
	float disc = smoothstep(0.9905, 0.9909, near);
	vec3 side = normalize(cross(aim, vec3(0.0, 1.0, 0.0)));
	vec2 face = vec2(dot(d, side), dot(d, cross(side, aim))) / 0.137;
	float crater = smoothstep(0.03, 0.0, length(face - vec2(-0.35, 0.28)) - 0.20) + smoothstep(0.03, 0.0, length(face - vec2(0.30, -0.12)) - 0.27)
		+ smoothstep(0.03, 0.0, length(face - vec2(-0.20, -0.48)) - 0.13) + smoothstep(0.03, 0.0, length(face - vec2(0.42, 0.50)) - 0.11);
	vec3 moon = mix(vec3(1.0, 0.95, 0.74), vec3(0.92, 0.76, 0.60), min(crater, 1.0));
	moon = mix(moon, moon * vec3(0.86, 0.72, 0.90), smoothstep(0.80, 0.83, length(face - vec2(-0.18, 0.18))));
	// Gerhana: piringan hitam dikelilingi korona api.
	vec3 sun = mix(vec3(0.05, 0.0, 0.02), vec3(1.0, 0.75, 0.20), smoothstep(0.86, 0.93, length(face) * 0.93));
	col = mix(col, mix(moon, sun, hell), disc);
	col += vec3(0.55, 0.20, 0.02) * hell * smoothstep(0.975, 0.9905, near) * (1.0 - disc);
	vec3 cloud_tone = mix(vec3(1.0, 0.62, 0.66), vec3(0.60, 0.36, 0.80), smoothstep(0.10, 0.42, high));
	cloud_tone = mix(cloud_tone, mix(vec3(0.55, 0.14, 0.06), vec3(0.16, 0.03, 0.05), smoothstep(0.10, 0.42, high)), hell);
	col = mix(col, cloud_tone, cloud * 0.80);
	col = mix(col, cloud_tone * vec3(0.80, 0.76, 0.94), heart * 0.85);
	ALBEDO = col;
}
