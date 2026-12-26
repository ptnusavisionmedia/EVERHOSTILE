// Senjata laut: satu bahan untuk semua bagian, jadi satu senjata = satu perintah gambar.
// COLOR.rgb = warna, COLOR.a = nyala kristal, UV.x = kasar,
// UV.y = jenis: 0 kulit/kayu/tulang, 0.5 logam tua, 1 mutiara,
// -0.5 logam bersih, -1 nyala dengan warnanya sendiri.
vec2 box_uv(vec3 at, vec3 face) {
	return face.y > max(face.x, face.z) ? at.xz : (face.x > face.z ? at.zy : at.xy);
}

// Warna dasar kartun: rata, dengan bercak besar dua nada. Logam tua mendapat karat hijau bertepi tegas.
vec3 relic_color(vec3 base, float kind, vec3 d) {
	base = pow(base, vec3(1.22)) * 1.12;
	float metal = kind < -0.1 ? 0.0 : 1.0 - min(1.0, abs(kind - 0.5) * 2.0);
	base *= mix(0.90, 1.0, smoothstep(0.47, 0.50, d.g));
	return mix(base, vec3(0.16, 0.62, 0.54), smoothstep(0.585, 0.605, d.g) * metal * 0.75);
}

// Kilau kartun: satu bercak terang tegas dan satu garis tipis, hanya di logam, mutiara, dan benda licin.
float gleam(vec3 n, float rough, float kind) {
	float metal = 1.0 - min(1.0, abs(abs(kind) - 0.5) * 2.0);
	float slick = max(metal, 1.0 - rough);
	float x = dot(n, normalize(vec3(-0.45, 0.72, 0.53)));
	return (smoothstep(0.930, 0.945, x) + 0.45 * smoothstep(0.02, 0.0, abs(x - 0.82) - 0.03)) * smoothstep(0.35, 0.75, slick);
}

// Cahaya tiga tingkat dari kiri atas kamera, jadi bentuk selalu terbaca walau di tempat gelap.
vec3 toon_fill(vec3 n) {
	float x = n.y * 0.62 + n.z * 0.42 - n.x * 0.34;
	return vec3(0.60, 0.54, 0.74) + vec3(0.24, 0.27, 0.18) * smoothstep(0.10, 0.15, x) + vec3(0.22, 0.24, 0.16) * smoothstep(0.55, 0.60, x);
}

// Garis tinta tanpa selubung: permukaan yang hampir menyamping terhadap mata menjadi tinta.
float ink_edge(float facing) {
	return smoothstep(0.30, 0.22, facing);
}

// Air di dalam kristal: biru di tepi, toska terang di tengah, dengan urat cahaya yang mengalir.
vec3 water_glow(float facing, float flow) {
	vec3 col = mix(vec3(0.10, 0.36, 0.86), vec3(0.16, 0.78, 0.96), smoothstep(0.45, 0.52, facing));
	return mix(col, vec3(0.78, 1.0, 1.0), smoothstep(0.52, 0.55, flow) * smoothstep(0.3, 0.6, facing));
}

// Nyala kristal; kind < -0.75 memakai warna bagian itu sendiri.
vec3 relic_glow(vec3 base, float kind, float facing, float flow) {
	if (kind > -0.75) {
		return water_glow(facing, flow);
	}
	vec3 col = base * mix(0.74, 1.05, smoothstep(0.45, 0.52, facing));
	return mix(col, mix(base, vec3(1.0), 0.65), smoothstep(0.52, 0.55, flow) * smoothstep(0.3, 0.6, facing));
}

// Kilau pelangi kulit kerang, bergeser menurut arah pandang.
vec3 nacre(float facing, float d) {
	return 0.88 + 0.16 * cos(6.2832 * (vec3(0.0, 0.30, 0.62) + floor(facing * 5.0) / 5.0 * 1.1 + d * 0.3));
}
