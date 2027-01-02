shader_type canvas_item;
// Over the whole picture while you look with night sight, goggles or a sense (SightView): a tint, darker towards the edges, lines across for the goggles, and a dazzle.
uniform vec3 tint : source_color = vec3(0.2, 0.3, 0.6);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float lines : hint_range(0.0, 1.0) = 0.0;
uniform float dazzle : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 off = (UV - 0.5) * 2.0;
	float edge = smoothstep(0.55, 1.45, length(off));
	float line = lines * 0.10 * step(0.5, fract(FRAGCOORD.y * 0.25));
	vec3 colour = mix(tint, tint * 0.08, edge);
	float cover = amount * (0.07 + line + 0.85 * edge);
	COLOR = vec4(mix(colour, vec3(0.9, 0.94, 1.0), dazzle), mix(cover, 1.0, dazzle * 0.92));
}
