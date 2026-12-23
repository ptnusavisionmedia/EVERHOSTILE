shader_type spatial;
render_mode specular_disabled, depth_prepass_alpha;
// Versi tembus pandang dari stone.gdshader.
#include "arena.gdshaderinc"

uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap, repeat_enable;
uniform float tile = 0.6;
uniform float flat_uv = 0.0;

varying vec3 lit;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	UV = mix(UV, wpos.xz, flat_uv) * tile;
	// Dinding membaca cahaya sedikit di depannya, bukan di bawah bangunan.
	lit = arena_at(wpos.xz + n.xz * 0.55);
	lit.g = mix(lit.g, 1.0, smoothstep(0.4, 1.4, wpos.y));
	lit.r *= clamp(1.15 - wpos.y * 0.22, 0.0, 1.0) * (0.55 + 0.45 * length(n.xz));
}

void fragment() {
	vec4 c = texture(tex_c, UV);
	vec3 t = texture(tex_n, UV).xyz;
	NORMAL_MAP = vec3(t.xy, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	float big = in_arena() ? texture(detail_map, wpos.xz * 0.06 + wpos.y * 0.09).g : 0.5;
	float foot = mix(0.7, 1.0, smoothstep(0.0, 0.45, in_arena() ? wpos.y : 1.0));
	float keep = 1.0 - beyond(wpos);
	vec3 col = c.rgb * (0.68 + big * 0.62) * foot * keep;
	ALBEDO = col;
	gloss = t.z * 0.6;
	moon = lit.g;
	EMISSION = col * WARM * lit.r * 2.3 + NIGHT * (1.0 - keep);
	ALPHA = 0.3;
}
#include "arena_light.gdshaderinc"
