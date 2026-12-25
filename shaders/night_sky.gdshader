shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// Langit malam untuk first person: bulan searah cahaya peta, bintang, dan awan tipis.
#include "arena.gdshaderinc"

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
	// Cakrawala menyatu dengan tanah di luar tembok, yang memudar ke warna NIGHT.
	vec3 col = mix(NIGHT, vec3(0.018, 0.030, 0.072), smoothstep(0.0, 0.25, high)) + vec3(0.022, 0.034, 0.068) * smoothstep(0.02, 0.12, high) * (1.0 - high);
	vec2 dome = d.xz / (0.35 + high);
	vec2 grid = dome * 26.0;
	vec2 cell = floor(grid);
	float luck = hash(cell);
	vec2 spot = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.7 + 0.15;
	float star = smoothstep(0.11, 0.0, length(fract(grid) - spot)) * step(0.72, luck) * (0.25 + 0.75 * hash(cell + 1.3));
	float cloud = textureLod(detail_map, dome * 0.16 + vec2(TIME * 0.0007, 0.0), 2.0).r * 0.65 + textureLod(detail_map, dome * 0.41, 1.0).r * 0.35;
	cloud = smoothstep(0.42, 0.72, cloud) * smoothstep(0.02, 0.2, high);
	float near = dot(d, normalize(MOON_DIR));
	float disc = smoothstep(0.99905, 0.99925, near);
	float spots = textureLod(detail_map, dome * 3.0, 0.0).r;
	col += vec3(0.75, 0.84, 1.0) * star * smoothstep(0.03, 0.2, high) * (1.0 - cloud);
	col += vec3(0.05, 0.07, 0.12) * pow(max(near, 0.0), 40.0) + vec3(0.20, 0.25, 0.36) * pow(max(near, 0.0), 700.0);
	col = mix(col, vec3(0.86, 0.90, 0.98) * (0.55 + 0.45 * spots), disc);
	col += vec3(0.036, 0.050, 0.085) * cloud * (0.35 + 1.8 * pow(max(near, 0.0), 6.0)) * (1.0 - disc * 0.6);
	ALBEDO = col;
}
