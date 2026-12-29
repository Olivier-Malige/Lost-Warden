shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float brightness = 1.0;
uniform float contrast = 1.0;
// The game is mostly near-black, so a mid-grey pivot would crush the scenery as soon as contrast goes up.
const float CONTRAST_PIVOT = 0.2;

void fragment() {
	// A gamma curve lifts the barely visible darks without washing out shots and highlights.
	vec3 color = pow(texture(screen, SCREEN_UV).rgb, vec3(1.0 / brightness));
	COLOR = vec4(clamp((color - CONTRAST_PIVOT) * contrast + CONTRAST_PIVOT, 0.0, 1.0), 1.0);
}
