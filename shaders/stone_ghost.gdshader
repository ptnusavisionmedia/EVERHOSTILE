shader_type spatial;
render_mode unshaded, depth_prepass_alpha;
// Versi tembus pandang dari stone.gdshader.
#include "stone.gdshaderinc"

void fragment() {
	ALBEDO = stone_color(UV);
	ALPHA = 0.3;
}
