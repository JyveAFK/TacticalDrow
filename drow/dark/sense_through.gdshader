shader_type spatial;
// Through walls: sensing life and electronics.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
#include "sense.gdshaderinc"

void fragment() {
	ALBEDO = glow * shown(VERTEX, NORMAL, VIEW);
}
