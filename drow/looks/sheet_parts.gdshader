shader_type spatial;
// The Tower's floors, its lift and the gunship, painted from the city's texture sheet (SheetParts). The pictures are the ones the buildings
// use (SharedSheet), so they are in memory once. The city's own shader can only give a part one of its walls, metal, trim or roof;
// this one gives any part any area of the sheet, and has no windows or lights to work out.
//
// COLOR: the part's own colour, as on a screen. UV: metres along the face. UV2.x: the area's number.
#include "res://neon_shared/colour.gdshaderinc"

uniform sampler2DArray area_colour : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray area_finish : repeat_enable, filter_linear_mipmap_anisotropic;
// Repeats a metre, by area.
uniform vec2 area_repeats[16];
uniform float normal_strength : hint_range(0.0, 4.0) = 1.0;
// How much the part's own colour replaces the sheet's.
uniform float tint_amount : hint_range(0.0, 1.0) = 0.7;
// Indoors there is little for metal to reflect: all of it would be nearly black.
uniform float metal_share : hint_range(0.0, 1.0) = 0.5;

varying flat int area;
varying flat vec3 own;

void vertex() {
	area = int(UV2.x + 0.5);
	own = COLOR.rgb * (COLOR.rgb * (COLOR.rgb * 0.305306011 + 0.682171111) + 0.012522878);
}

void fragment() {
	vec3 at = vec3(UV * area_repeats[area], float(area));
	vec3 sheet = source_light(texture(area_colour, at).rgb);
	// Against its own average (its smallest mipmap), so it adds detail and no darkness.
	vec3 detail = sheet / max(source_light(textureLod(area_colour, vec3(0.5, 0.5, float(area)), 20.0).rgb), vec3(0.02));
	vec4 finish = texture(area_finish, at);
	ALBEDO = scene_colour(mix(sheet, own * detail, tint_amount));
	METALLIC = finish.a * metal_share;
	ROUGHNESS = max(finish.b, 0.04);
	NORMAL_MAP = vec3(finish.rg, 1.0);
	NORMAL_MAP_DEPTH = normal_strength;
}
