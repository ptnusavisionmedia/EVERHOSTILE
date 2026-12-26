// Batu, bata, genteng, kayu bergaya kartun. Terang dan gelapnya sudah dilukis di tekstur,
// jadi di sini cukup satu pembacaan gambar dan cahaya bertingkat per muka.
// Dipakai stone.gdshader dan stone_ghost.gdshader.
#include "arena.gdshaderinc"

uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable;
uniform float tile = 0.6;
uniform float flat_uv = 0.0;

varying vec3 base_lit;  // semua cahaya selain bulan
varying vec4 spot;      // x arah bulan, y bulan terhalang, z gelap di kaki, w kabut
varying vec3 haze;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	UV = mix(UV, p.xz, flat_uv) * tile;
	if (p.x > 100.0) {
		// Dinding membaca cahaya sedikit di depannya, bukan di bawah bangunan.
		vec3 lit = arena_at(p.xz + n.xz * 0.55);
		lit.g = mix(lit.g, 1.0, smoothstep(0.4, 1.4, p.y));
		lit.r *= clamp(1.15 - p.y * 0.22, 0.0, 1.0) * (0.55 + 0.45 * length(n.xz));
		base_lit = SHADE * (0.92 + 0.30 * n.y) + WARM * lit.r * 1.0 + flash_at(p);
		spot = vec4(dot(n, MOON_DIR), lit.g, p.y / 0.35, beyond(p));
		haze = NIGHT;
	} else {
		// Lobby: bulan di depan, cahaya jingga dari belakang, tiga kolam cahaya di lantai.
		base_lit = SHADE * 1.05 + vec3(0.60, 0.26, 0.08) * smoothstep(0.35, 0.45, dot(n, vec3(-0.6345, 0.3429, -0.6927)));
		for (float x = -9.0; x < 10.0; x += 9.0) {
			vec2 d = p.xz - vec2(x, 0.2);
			base_lit += vec3(1.0, 0.72, 0.42) * 0.40 * exp(-dot(d, d) * 0.45) * max(n.y, 0.2);
		}
		spot = vec4(dot(n, vec3(0.351, 0.682, 0.642)), 1.0, 1.0, (distance(CAMERA_POSITION_WORLD, p) - 11.0) / 30.0);
		haze = vec3(0.40, 0.24, 0.62);
	}
}

vec3 stone_color(vec2 uv) {
	vec3 col = texture(tex_c, uv).rgb * mix(0.62, 1.0, smoothstep(0.55, 0.75, spot.z));
	return mix(col * (base_lit + MOON * steps3(spot.x) * spot.y), haze, clamp(spot.w, 0.0, 1.0));
}
