shader_type canvas_item;
render_mode blend_add;

// Additive pass over the carrier hull: only its red trench, ports and engines light up, breathing slowly,
// and flare while the hull cannons charge so the fan reads as the carrier's own attack.
instance uniform float charge = 0.0;
uniform vec4 heat : source_color = vec4(1.0, 0.353, 0.302, 1.0);
uniform float breathe_speed = 2.2;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	// Warm pixels are the authored emissive accents: red channel well above blue.
	float warm = step(0.12, base.r - base.b) * base.a;
	float breathe = 0.25 + 0.15 * sin(TIME * breathe_speed);
	COLOR = vec4(heat.rgb, warm * clamp(breathe + charge * 0.75, 0.0, 1.0));
}
