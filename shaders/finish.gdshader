shader_type canvas_item;
// Sentuhan akhir gambar 3D: tepi dihaluskan (FXAA), detail dipertajam, lalu warna diperkaya.
// MSAA bawaan jauh lebih berat di GPU lama: 1080p 52 -> 34 FPS.
uniform float dark = 0.0;      // gelap di sudut layar
uniform float sharp = 0.35;
uniform float smooth_edges : hint_range(0.0, 1.0) = 1.0;
uniform float punch = 0.3;     // kontras dan kepekatan warna

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 mid = texture(TEXTURE, UV).rgb;
	vec3 nw = texture(TEXTURE, UV + vec2(-0.75, -0.75) * px).rgb;
	vec3 ne = texture(TEXTURE, UV + vec2(0.75, -0.75) * px).rgb;
	vec3 sw = texture(TEXTURE, UV + vec2(-0.75, 0.75) * px).rgb;
	vec3 se = texture(TEXTURE, UV + vec2(0.75, 0.75) * px).rgb;
	float m = dot(mid, LUMA), a = dot(nw, LUMA), b = dot(ne, LUMA), c = dot(sw, LUMA), d = dot(se, LUMA);
	float low = min(m, min(min(a, b), min(c, d)));
	float high = max(m, max(max(a, b), max(c, d)));
	float range = high - low;
	vec3 col = mid;
	float edge = smoothstep(max(0.035, high * 0.12), max(0.07, high * 0.28), range) * smooth_edges;
	if (edge > 0.0) {
		vec2 dir = vec2((c + d) - (a + b), (a + c) - (b + d));
		float rcp = 1.0 / (min(abs(dir.x), abs(dir.y)) + max((a + b + c + d) * 0.03125, 0.0078));
		dir = clamp(dir * rcp, vec2(-6.0), vec2(6.0)) * px;
		vec3 near = 0.5 * (texture(TEXTURE, UV - dir * 0.1667).rgb + texture(TEXTURE, UV + dir * 0.1667).rgb);
		vec3 wide = near * 0.5 + 0.25 * (texture(TEXTURE, UV - dir * 0.5).rgb + texture(TEXTURE, UV + dir * 0.5).rgb);
		float w = dot(wide, LUMA);
		col = mix(mid, (w < low || w > high) ? near : wide, edge);
	}
	// Penajaman hanya di dalam permukaan, bukan di garis tepi yang baru dihaluskan.
	vec3 around = (nw + ne + sw + se) * 0.25;
	col = max(col + (mid - around) * sharp * (1.0 - edge), vec3(0.0));
	// Kurva S lembut, warna sedikit lebih pekat, bayangan kebiruan dan terang hangat.
	vec3 graded = mix(col, col * col * (3.0 - 2.0 * col), 0.22);
	float l = dot(graded, LUMA);
	graded = mix(vec3(l), graded, 1.12) * mix(vec3(0.95, 0.99, 1.07), vec3(1.05, 1.01, 0.95), smoothstep(0.05, 0.6, l));
	col = mix(col, graded, punch);
	vec2 v = UV * 2.0 - 1.0;
	COLOR = vec4(col * (1.0 - dark * smoothstep(0.65, 2.1, dot(v, v))), COLOR.a);
}
