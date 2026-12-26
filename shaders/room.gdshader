shader_type spatial;
render_mode unshaded;
// Ruang lobby (lorong latihan, aula) bergaya kartun. Semua lampu dijumlahkan per titik sudut,
// lalu per piksel dipotong menjadi tiga tingkat terang yang tegas.

const int MAX_LAMPS = 8;

uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;
uniform float tile = 1.0;
uniform bool plain = false;      // warna dari vertex, tanpa tekstur
uniform float metal = 0.0;
uniform int lamps = 0;
uniform vec4 lamp_at[MAX_LAMPS];     // xyz letak, w jangkauan
uniform vec4 lamp_color[MAX_LAMPS];  // rgb terang, a getar api
uniform vec3 ambient = vec3(0.5, 0.45, 0.7);
uniform vec3 haze = vec3(0.0);
uniform vec2 haze_range = vec2(8.0, 20.0);
uniform vec4 bounds = vec4(5.0, 4.0, -6.0, 6.0); // setengah lebar, tinggi, z belakang, z depan
uniform float base_y = -0.14;
uniform bool mirror = false;         // lantai memantulkan jendela di dinding belakang
uniform sampler2D mirror_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 mirror_rect;            // x tengah, y tengah, setengah lebar, setengah tinggi
uniform vec3 mirror_color = vec3(1.0);

varying vec3 at;
varying vec3 lit;
varying vec3 tint;
varying vec3 wn;

// Sudut ruang lebih gelap; dinding tidak menggelapkan dirinya sendiri.
float corner(float d, float along) {
	return mix(mix(0.55, 1.0, smoothstep(-0.05, 0.95, d)), 1.0, smoothstep(0.4, 0.8, along));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	tint = plain ? COLOR.rgb : vec3(1.0);
	UV *= plain ? 1.0 : tile;
	lit = vec3(0.0);
	for (int i = 0; i < lamps; i++) {
		vec3 d = lamp_at[i].xyz - at;
		float r2 = dot(d, d);
		float fall = clamp(1.0 - r2 / (lamp_at[i].w * lamp_at[i].w), 0.0, 1.0);
		float power = fall * fall / (0.9 + r2 * 0.30) * (0.30 + 0.70 * max(dot(wn, d / max(sqrt(r2), 0.01)), 0.0));
		float t = TIME * 7.0 + float(i) * 2.1;
		power *= 1.0 + lamp_color[i].a * (sin(t) * 0.5 + sin(t * 2.3) * 0.3 + sin(t * 4.1) * 0.2);
		lit += lamp_color[i].rgb * power;
	}
	lit *= corner(at.y - base_y, abs(wn.y)) * corner(bounds.x - abs(at.x), abs(wn.x))
		* corner(at.z - bounds.z, abs(wn.z)) * corner(bounds.y - at.y, abs(wn.y));
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 col = tint;
	if (!plain) {
		col *= texture(tex_c, UV).rgb;
	}
	// Warna lampu tetap, terangnya bertingkat.
	float power = max(lit.r, max(lit.g, lit.b));
	float band = 0.30 * smoothstep(0.16, 0.19, power) + 0.32 * smoothstep(0.42, 0.46, power) + 0.30 * smoothstep(0.95, 1.02, power);
	float shape = 0.86 + 0.14 * smoothstep(0.05, 0.10, n.y * 0.6 + n.z * 0.5 - n.x * 0.3);
	col *= (ambient + lit / max(power, 0.01) * band) * shape;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	if (metal > 0.0) {
		// Kilau logam kartun: pita terang tegas di sisi atas.
		float up = reflect(-view, n).y;
		col = col * (0.82 + 0.36 * smoothstep(0.10, 0.16, up)) + vec3(0.55, 0.52, 0.42) * smoothstep(0.70, 0.74, up) * smoothstep(0.92, 0.88, up);
	}
	if (mirror) {
		vec3 b = reflect(-view, n);
		float t = (bounds.z - at.z) / min(b.z, -0.02);
		vec2 uv = ((at + b * t).xy - mirror_rect.xy) / mirror_rect.zw * 0.5 + 0.5;
		vec2 inside = smoothstep(vec2(-0.03), vec2(0.03), uv) * smoothstep(vec2(1.03), vec2(0.97), uv);
		col += textureLod(mirror_tex, vec2(uv.x, 1.0 - uv.y), 2.0).rgb * mirror_color * inside.x * inside.y * 0.35 * step(0.5, wn.y);
	}
	float far = clamp((distance(CAMERA_POSITION_WORLD, at) - haze_range.x) / (haze_range.y - haze_range.x), 0.0, 1.0);
	ALBEDO = mix(col, haze, far);
}
