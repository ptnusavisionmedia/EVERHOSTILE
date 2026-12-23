shader_type spatial;
render_mode specular_disabled;
// Besi dan karakter: warna dari vertex atau tekstur, cahaya tepi agar terbaca di malam hari.
#include "arena.gdshaderinc"

uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float tile = 0.0;
uniform float shine = 0.3;
uniform float rim = 0.0;

varying vec3 lit;
varying vec3 at;
varying vec3 face;
varying vec3 tint;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lit = arena_at(mix(wpos.xz, MODEL_MATRIX[3].xz, step(0.001, rim)));
	lit.r *= clamp(1.2 - wpos.y * 0.2, 0.0, 1.0);
	at = VERTEX;
	face = abs(NORMAL);
	tint = tile > 0.0 ? vec3(1.0) : pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec2 uv = face.y > max(face.x, face.z) ? at.xz : (face.x > face.z ? at.zy : at.xy);
	vec3 col = tint * (tile > 0.0 ? texture(tex_c, uv * tile).rgb : vec3(1.0));
	col *= 0.80 + 0.4 * texture(detail_map, uv * 1.7).r;
	float keep = 1.0 - beyond(wpos);
	ALBEDO = col * keep;
	gloss = shine;
	moon = mix(lit.g, 1.0, 0.25 * step(0.001, rim));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = col * WARM * lit.r * 1.9 * keep + (vec3(0.16, 0.24, 0.42) * moon + WARM * lit.r * 0.5) * edge * rim + NIGHT * (1.0 - keep);
}
#include "arena_light.gdshaderinc"
