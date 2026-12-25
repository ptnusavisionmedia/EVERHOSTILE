// Senjata laut: satu bahan untuk semua bagian, jadi satu senjata = satu perintah gambar.
// COLOR.rgb = warna, COLOR.a = nyala kristal, UV.x = kasar,
// UV.y = jenis: 0 kulit/kayu/tulang, 0.5 logam tua, 1 mutiara,
// -0.5 logam bersih, -1 nyala dengan warnanya sendiri.
vec2 box_uv(vec3 at, vec3 face) {
	return face.y > max(face.x, face.z) ? at.xz : (face.x > face.z ? at.zy : at.xy);
}

// Logam tua berkarat hijau di sela-selanya; bahan lain bernoda halus.
vec3 relic_color(vec3 base, float kind, vec3 d) {
	if (kind < -0.1) {
		// Logam terawat: hanya goresan halus.
		return base * (0.90 + d.r * 0.20) * (1.0 - 0.12 * d.b);
	}
	float metal = 1.0 - abs(kind - 0.5) * 2.0;
	float patina = smoothstep(0.46, 0.66, d.g) * metal;
	vec3 col = base * (0.80 + d.r * 0.42) * (1.0 - 0.22 * d.b);
	return mix(col, vec3(0.040, 0.200, 0.165) * (0.55 + d.r), patina * 0.6);
}

// Air di dalam kristal: biru tua di tepi, terang di tengah, dengan urat cahaya yang mengalir.
vec3 water_glow(float facing, float flow) {
	float vein = smoothstep(0.42, 0.62, flow);
	return mix(vec3(0.010, 0.10, 0.24), vec3(0.03, 0.46, 0.66), facing * facing) + vec3(0.22, 0.52, 0.50) * vein * (0.35 + facing * 0.65);
}

// Nyala kristal; kind < -0.75 memakai warna bagian itu sendiri.
vec3 relic_glow(vec3 base, float kind, float facing, float flow) {
	if (kind > -0.75) {
		return water_glow(facing, flow);
	}
	float vein = smoothstep(0.40, 0.62, flow);
	return base * (0.35 + 0.75 * facing * facing) + mix(base, vec3(1.0), 0.45) * vein * (0.12 + facing * 0.5);
}

// Lampu studio yang terpantul di permukaan licin: panel besar di atas, dua panel tegak, dan lantai redup.
// `r` arah pantul di ruang kamera. Lebih murah dan lebih rapi daripada peta pantulan.
vec3 studio(vec3 r, float rough) {
	float blur = 0.04 + rough * 0.55;
	float top = smoothstep(0.42 - blur, 0.42 + blur, r.y) * (1.0 - 0.45 * smoothstep(0.80 - blur, 0.80 + blur, r.y));
	float left = smoothstep(blur, 0.0, abs(r.x + 0.72) - 0.10) * smoothstep(-0.75, -0.2, r.y);
	float right = smoothstep(blur, 0.0, abs(r.x - 0.80) - 0.05) * smoothstep(-0.75, -0.2, r.y);
	float sky = 0.16 + 0.12 * r.y;
	return vec3(1.0, 0.97, 0.93) * top * 1.25 + vec3(0.72, 0.86, 1.0) * left * 0.85 + vec3(1.0, 0.80, 0.60) * right * 0.75 + vec3(0.55, 0.65, 0.8) * sky;
}

// Kilau pelangi kulit kerang, bergeser menurut arah pandang.
vec3 nacre(float facing, float d) {
	return 0.80 + 0.20 * cos(6.2832 * (vec3(0.0, 0.30, 0.62) + facing * 1.1 + d * 0.5));
}
