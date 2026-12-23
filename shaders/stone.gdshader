shader_type spatial;
render_mode unshaded;
#include "stone.gdshaderinc"

void fragment() {
	ALBEDO = stone_color(UV);
}
