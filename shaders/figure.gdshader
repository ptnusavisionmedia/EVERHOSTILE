shader_type spatial;
render_mode unshaded;
// Besi dan karakter: warna dari vertex atau tekstur, cahaya tepi agar terbaca di malam hari.
#include "arena.gdshaderinc"

uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float tile = 0.0;
uniform float rim = 0.0;

varying vec3 light;
varying vec3 edge_lit;
varying vec3 at;
varying vec3 face;
varying vec3 tint;
varying float far;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float person = step(0.001, rim);
	vec3 lit = arena_at(mix(p.xz, MODEL_MATRIX[3].xz, person));
	lit.r *= clamp(1.2 - p.y * 0.2, 0.0, 1.0);
	float moon = mix(lit.g, 1.0, 0.25 * person);
	light = SHADE + MOON * moon * max(dot(n, MOON_DIR), 0.0) + WARM * lit.r * 1.9 + flash_at(p);
	edge_lit = (vec3(0.16, 0.24, 0.42) * moon + WARM * lit.r * 0.5) * rim;
	at = VERTEX;
	face = abs(NORMAL);
	tint = tile > 0.0 ? vec3(1.0) : pow(COLOR.rgb, vec3(2.2));
	far = beyond(p);
}

void fragment() {
	vec2 uv = face.y > max(face.x, face.z) ? at.xz : (face.x > face.z ? at.zy : at.xy);
	vec3 col = tint;
	if (tile > 0.0) {
		col *= texture(tex_c, uv * tile).rgb;
	}
	col *= 0.80 + 0.4 * texture(detail_map, uv * 1.7).r;
	float edge = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	ALBEDO = mix(col * light + edge_lit * edge * edge * sqrt(edge), NIGHT, far);
}
