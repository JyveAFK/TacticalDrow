shader_type spatial;
// Only what nothing solid hides, but through smoke and gas: heat goggles.
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
#include "sense.gdshaderinc"

void fragment() {
	float warm = shown(VERTEX, NORMAL, VIEW);
	ALBEDO = glow * (0.6 + 0.6 * warm);
	ALPHA = clamp(warm, 0.0, 0.92);
}
