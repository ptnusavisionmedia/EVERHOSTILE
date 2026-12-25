shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
// Panah air di halaman Latihan: sumbu Y mesh dari laras (0) ke sasaran (1).

uniform vec3 tint = vec3(0.05, 0.45, 0.75);

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float along = 1.0 - UV.y;
	float body = smoothstep(0.0, 0.7, across) * smoothstep(0.0, 0.5, along);
	ALBEDO = mix(tint, mix(tint, vec3(1.0), 0.8), smoothstep(0.6, 1.0, across)) * body;
}
