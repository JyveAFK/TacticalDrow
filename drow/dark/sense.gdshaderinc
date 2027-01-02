// What a sense shows (Senses): a glow over somebody or something, brightest at its edges, that fades out at the end of how far the sense reaches. Laid over the thing's own look.
uniform vec3 glow : source_color = vec3(1.0, 0.4, 0.6);
uniform float fill : hint_range(0.0, 1.0) = 0.25;
uniform float reach = 18.0;
// Beats a second, as a heart; 0: steady.
uniform float beat = 0.0;

float shown(vec3 at, vec3 normal, vec3 view) {
	float away = length(at);
	float rim = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 2.0);
	float phase = fract(TIME * beat);
	float pulse = beat > 0.0 ? 0.65 + 0.55 * (exp(-phase * 9.0) + 0.6 * exp(-abs(phase - 0.28) * 14.0)) : 1.0;
	return (fill + rim) * pulse * (1.0 - smoothstep(reach * 0.75, reach, away));
}
