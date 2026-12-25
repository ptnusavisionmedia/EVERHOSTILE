shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Panah air dalam satu bidang: UV.x melintang, UV.y dari ekor (0) ke ujung (1).

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float along = UV.y;
	// Ujung meruncing, ekor menipis; riak kecil supaya tidak seperti laser lurus.
	float width = mix(0.3, 1.0, along) * (1.0 - smoothstep(0.88, 1.0, along) * 0.75);
	width *= 0.86 + 0.14 * sin(along * 34.0);
	float body = 1.0 - smoothstep(width * 0.55, width, across);
	float core = (1.0 - smoothstep(width * 0.1, width * 0.42, across)) * smoothstep(0.45, 0.8, along);
	ALBEDO = mix(COLOR.rgb, mix(COLOR.rgb, vec3(1.0), 0.87), core);
	ALPHA = COLOR.a * body * along * (0.55 + 0.45 * along);
}
