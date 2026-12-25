shader_type spatial;
render_mode unshaded;
// Ruang lobby (gudang senjata, lorong latihan, aula). Semua lampu dijumlahkan per titik
// sudut; per piksel hanya relief, kilap, dan pantulan jendela di lantai.

const int MAX_LAMPS = 8;

uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;
uniform float tile = 1.0;
uniform bool plain = false;      // warna dari vertex, tanpa tekstur
uniform float metal = 0.0;
uniform int lamps = 0;
uniform vec4 lamp_at[MAX_LAMPS];     // xyz letak, w jangkauan
uniform vec4 lamp_color[MAX_LAMPS];  // rgb terang, a getar api
uniform vec3 ambient = vec3(0.1);
uniform vec3 sky = vec3(0.3);        // warna pantulan logam dari atas
uniform vec3 haze = vec3(0.0);
uniform vec2 haze_range = vec2(8.0, 20.0);
uniform vec4 bounds = vec4(5.0, 4.0, -6.0, 6.0); // setengah lebar, tinggi, z belakang, z depan
uniform float base_y = -0.14;
uniform float caustic = 0.0;         // riak cahaya air
uniform vec3 caustic_color = vec3(0.1, 0.5, 0.6);
uniform bool mirror = false;         // lantai memantulkan jendela di dinding belakang
uniform sampler2D mirror_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 mirror_rect;            // x tengah, y tengah, setengah lebar, setengah tinggi
uniform vec3 mirror_color = vec3(1.0);

varying vec3 at;
varying vec3 lit;
varying vec3 toward;
varying vec3 tint;
varying vec3 wn;
varying vec3 wt;
varying vec3 wb;

// Sudut ruang lebih gelap; dinding tidak menggelapkan dirinya sendiri.
float corner(float d, float along) {
	return mix(mix(0.42, 1.0, smoothstep(-0.05, 0.95, d)), 1.0, smoothstep(0.4, 0.8, along));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat3 turn = mat3(MODEL_MATRIX);
	wn = normalize(turn * NORMAL);
	if (plain) {
		tint = pow(COLOR.rgb, vec3(2.2));
		wt = vec3(0.0);
		wb = vec3(0.0);
	} else {
		tint = vec3(1.0);
		wt = normalize(turn * TANGENT);
		wb = normalize(turn * BINORMAL);
		UV *= tile;
	}
	lit = vec3(0.0);
	toward = wn * 0.02;
	for (int i = 0; i < lamps; i++) {
		vec3 d = lamp_at[i].xyz - at;
		float r2 = dot(d, d);
		float r = sqrt(r2);
		float fall = clamp(1.0 - r2 / (lamp_at[i].w * lamp_at[i].w), 0.0, 1.0);
		float power = fall * fall / (0.6 + r2 * 0.35) * (0.12 + 0.88 * max(dot(wn, d / max(r, 0.01)), 0.0));
		float t = TIME * 7.0 + float(i) * 2.1;
		power *= 1.0 + lamp_color[i].a * (sin(t) * 0.5 + sin(t * 2.3) * 0.3 + sin(t * 4.1) * 0.2);
		vec3 add = lamp_color[i].rgb * power;
		lit += add;
		toward += d / max(r, 0.01) * dot(add, vec3(0.33));
	}
	float ao = corner(at.y - base_y, abs(wn.y))
		* corner(bounds.x - abs(at.x), abs(wn.x))
		* corner(at.z - bounds.z, abs(wn.z))
		* corner(bounds.y - at.y, abs(wn.y));
	lit *= mix(ao, 1.0, 0.35);
	tint *= mix(ao, 1.0, 0.25);
}

void fragment() {
	vec3 col = tint;
	vec3 n = normalize(wn);
	float gloss = 0.35;
	if (!plain) {
		vec3 bump = texture(tex_n, UV).xyz;
		gloss = bump.z;
		bump.xy = bump.xy * 2.0 - 1.0;
		n = normalize(wt * bump.x + wb * bump.y + wn * sqrt(max(0.05, 1.0 - dot(bump.xy, bump.xy))));
		col *= texture(tex_c, UV).rgb;
	}
	vec3 stain = texture(detail_map, at.xz * 0.11 + at.y * vec2(0.13, 0.09)).rgb;
	col *= 0.72 + stain.g * 0.56;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 dir = normalize(toward);
	float relief = clamp(max(dot(n, dir), 0.0) / max(dot(normalize(wn), dir), 0.3), 0.0, 1.7);
	vec3 light = ambient * (0.75 + 0.25 * n.y) + lit * relief;
	if (caustic > 0.0) {
		vec2 c = at.xz * 0.21 + at.y * vec2(0.17, 0.23);
		float a = texture(detail_map, c + TIME * vec2(0.011, 0.007)).g;
		float b = texture(detail_map, c * 1.3 - TIME * vec2(0.009, 0.012)).g;
		float web = 1.0 - smoothstep(0.0, 0.085, abs(a - b));
		light += caustic_color * web * caustic * (0.35 + 0.65 * max(n.y, 0.0));
	}
	vec3 bounce = reflect(-view, n);
	float glint = pow(max(dot(bounce, dir), 0.0), mix(10.0, 48.0, gloss)) * gloss;
	vec3 shine = lit * glint * mix(0.8, 1.6, gloss);
	if (metal > 0.0) {
		// Logam: pantulan ruang disederhanakan jadi langit-langit terang dan lantai gelap.
		float up = smoothstep(-0.35, 0.75, bounce.y + stain.r * 0.16 - 0.08);
		vec3 room_light = mix(ambient * 0.5 + lit * 0.25, sky + lit * 0.75, up);
		float hot = pow(max(dot(bounce, dir), 0.0), 14.0);
		col = col * (room_light * 1.25 + light * 0.35 + lit * hot * 2.6);
	} else {
		float edge = 1.0 - clamp(dot(n, view), 0.0, 1.0);
		col = col * light + shine * (0.12 + 0.6 * edge * edge * edge);
	}
	if (mirror) {
		vec3 b = reflect(-view, normalize(mix(wn, n, 0.35)));
		float t = (bounds.z - at.z) / min(b.z, -0.02);
		vec2 hit = (at + b * t).xy;
		vec2 uv = (hit - mirror_rect.xy) / mirror_rect.zw * 0.5 + 0.5;
		vec2 inside = smoothstep(vec2(-0.03), vec2(0.03), uv) * smoothstep(vec2(1.03), vec2(0.97), uv);
		float fres = 0.10 + 0.90 * pow(1.0 - clamp(view.y, 0.0, 1.0), 3.0);
		col += textureLod(mirror_tex, vec2(uv.x, 1.0 - uv.y), 2.5).rgb * mirror_color * inside.x * inside.y * fres * gloss * step(0.5, wn.y);
	}
	float far = clamp((distance(CAMERA_POSITION_WORLD, at) - haze_range.x) / (haze_range.y - haze_range.x), 0.0, 1.0);
	ALBEDO = mix(col, haze, far);
}
