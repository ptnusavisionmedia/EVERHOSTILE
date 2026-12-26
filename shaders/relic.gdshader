shader_type spatial;
render_mode unshaded;
// Senjata di lobby: warna kartun tiga tingkat, kilau tegas, tepi menyala. Garis tintanya relic_ink.gdshader.
#include "relic.gdshaderinc"
#include "relic_motion.gdshaderinc"

uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;

varying vec3 at;
varying vec3 face;

void vertex() {
	// Tekstur memakai letak diam supaya tidak meluncur di permukaan.
	at = VERTEX;
	face = abs(NORMAL);
	relic_move(VERTEX, NORMAL, CUSTOM0, CUSTOM1, CUSTOM2);
}

void fragment() {
	vec2 uv = box_uv(at, face);
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 d = texture(detail_map, uv * 2.4).rgb;
	vec3 col = relic_color(COLOR.rgb, UV.y, d) * mix(vec3(1.0), nacre(facing, d.g), max(0.0, UV.y - 0.5) * 2.0);
	float edge = smoothstep(0.60, 0.66, 1.0 - facing) * step(0.0, n.y + n.x);
	col = col * toon_fill(n) + vec3(1.0, 0.98, 0.92) * gleam(n, UV.x, UV.y) * 0.42 + vec3(0.20, 0.17, 0.32) * edge;
	float flow = texture(detail_map, uv * 1.6 + vec2(TIME * 0.05, TIME * 0.02)).g;
	ALBEDO = mix(col, relic_glow(COLOR.rgb, UV.y, facing, flow), COLOR.a);
}
