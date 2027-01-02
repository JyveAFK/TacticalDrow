shader_type spatial;
// The Tower's floors, its lift and the gunship (SheetParts): each part with a colour and finish of its own, plain or painted from the city's texture sheet.
// The pictures are the ones the buildings use (SharedSheet), so they are in memory once. The city's own shader can only give a part one of its walls, metal,
// trim or roof; this one gives any part any area of the sheet, and has no windows or lights to work out.
//
// COLOR: the part's own colour, as on a screen. UV: metres along the face. UV2.x: the area's number, -1 for none.
// CUSTOM0: how rough, how metallic, and how much the own colour replaces the sheet's. Rough under 0: all as the sheet has it (the gunship).
#include "res://neon_shared/colour.gdshaderinc"

uniform sampler2DArray area_colour : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray area_finish : repeat_enable, filter_linear_mipmap_anisotropic;
// Repeats a metre, by area.
uniform vec2 area_repeats[16];
uniform float normal_strength : hint_range(0.0, 4.0) = 1.0;
// For parts without a finish of their own: how much their colour replaces the sheet's, and how much of its metal is left. Indoors there is little for
// metal to reflect: all of it would be nearly black.
uniform float tint_amount : hint_range(0.0, 1.0) = 0.7;
uniform float metal_share : hint_range(0.0, 1.0) = 0.5;
// The option: 0 nothing shines, 0.5 as the looks have it, 1 much more. Only for parts with a finish of their own.
uniform float indoor_shine : hint_range(0.0, 1.0) = 0.5;

// How much of the sheet's rougher and smoother spots shows round the finish a part has.
const float SPOTS = 0.6;

varying flat int area;
varying flat vec3 own;
varying flat vec3 want;

void vertex() {
	area = int(round(UV2.x));
	own = COLOR.rgb * (COLOR.rgb * (COLOR.rgb * 0.305306011 + 0.682171111) + 0.012522878);
	want = CUSTOM0.xyz;
}

void fragment() {
	bool has_own = want.x >= 0.0;
	vec3 colour = own;
	float rough = want.x;
	float metal = want.y;
	if (area >= 0) {
		vec3 at = vec3(UV * area_repeats[area], float(area));
		// The area's average is its smallest mipmap. Against that, the sheet adds detail and no darkness, and no shine.
		vec3 middle = vec3(0.5, 0.5, float(area));
		vec3 sheet = source_light(texture(area_colour, at).rgb);
		vec3 detail = sheet / max(source_light(textureLod(area_colour, middle, 20.0).rgb), vec3(0.02));
		vec4 finish = texture(area_finish, at);
		colour = mix(sheet, own * detail, has_own ? want.z : tint_amount);
		rough = has_own ? want.x + (finish.b - textureLod(area_finish, middle, 20.0).b) * SPOTS : finish.b;
		metal = finish.a * (has_own ? want.y : metal_share);
		NORMAL_MAP = vec3(finish.rg, 1.0);
		NORMAL_MAP_DEPTH = normal_strength;
	}
	rough = clamp(rough, 0.04, 1.0);
	if (has_own) {
		float shine = indoor_shine * 2.0;
		// Never so smooth that a lamp is only a dot in it.
		rough = max(pow(rough, shine * shine), min(rough, 0.2));
		metal = min(metal * shine, 1.0);
		SPECULAR = 0.5 * min(shine, 1.0);
	}
	ALBEDO = scene_colour(colour);
	METALLIC = metal;
	ROUGHNESS = max(rough, 0.04);
}
