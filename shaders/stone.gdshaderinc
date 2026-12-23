// Batu, bata, genteng, kayu: memakai UV yang dibuat saat mesh dipanggang.
// Dipakai stone.gdshader dan stone_ghost.gdshader.
#include "arena.gdshaderinc"

uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap, repeat_enable;
uniform float tile = 0.6;
uniform float flat_uv = 0.0;

varying vec3 aim;       // arah bulan dalam ruang tekstur
varying vec3 base_lit;  // semua cahaya selain bulan
varying vec3 moon_lit;
varying vec4 spot;      // xy: letak noda besar, z: gelap di kaki, w: kabut
varying vec3 haze;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat3 turn = mat3(MODEL_MATRIX);
	vec3 n = normalize(turn * NORMAL);
	vec3 t = normalize(turn * TANGENT);
	vec3 b = normalize(turn * BINORMAL);
	UV = mix(UV, p.xz, flat_uv) * tile;
	vec3 to_moon = MOON_DIR;
	if (p.x > 100.0) {
		// Dinding membaca cahaya sedikit di depannya, bukan di bawah bangunan.
		vec3 lit = arena_at(p.xz + n.xz * 0.55);
		lit.g = mix(lit.g, 1.0, smoothstep(0.4, 1.4, p.y));
		lit.r *= clamp(1.15 - p.y * 0.22, 0.0, 1.0) * (0.55 + 0.45 * length(n.xz));
		moon_lit = MOON * lit.g;
		base_lit = vec3(0.23, 0.27, 0.40) + WARM * lit.r * 2.3 + flash_at(p);
		spot = vec4(p.xz * 0.06 + p.y * 0.09, p.y / 0.45, beyond(p));
		haze = NIGHT;
	} else {
		// Lobby: bulan di depan, cahaya jingga dari belakang, tiga kolam cahaya di lantai.
		to_moon = vec3(0.351, 0.682, 0.642);
		moon_lit = vec3(0.61, 0.687, 1.0);
		base_lit = vec3(0.127, 0.175, 0.331) + vec3(1.1, 0.355, 0.065) * max(dot(n, vec3(-0.6345, 0.3429, -0.6927)), 0.0);
		for (float x = -9.0; x < 10.0; x += 9.0) {
			vec2 d = p.xz - vec2(x, 0.2);
			base_lit += vec3(1.0, 0.80, 0.55) * 1.3 * exp(-dot(d, d) * 0.55) * max(n.y, 0.2);
		}
		spot = vec4(p.xz * 0.06, 1.0, (distance(CAMERA_POSITION_WORLD, p) - 9.0) / 25.0);
		haze = vec3(0.0116, 0.0203, 0.0648);
	}
	aim = vec3(dot(t, to_moon), dot(b, to_moon), dot(n, to_moon));
}

vec3 stone_color(vec2 uv) {
	vec3 col = texture(tex_c, uv).rgb;
	vec3 bump = vec3(texture(tex_n, uv).xy * 2.0 - 1.0, 0.0);
	bump.z = sqrt(max(0.05, 1.0 - dot(bump.xy, bump.xy)));
	col *= (0.68 + texture(detail_map, spot.xy).g * 0.62) * mix(0.7, 1.0, clamp(spot.z, 0.0, 1.0));
	col *= base_lit * (0.55 + 0.45 * bump.z) + moon_lit * max(dot(bump, aim), 0.0);
	return mix(col, haze, clamp(spot.w, 0.0, 1.0));
}
