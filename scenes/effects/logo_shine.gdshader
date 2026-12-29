shader_type canvas_item;
// Shows only a slanted band of the texture; moving `sweep` from 0 to 1 runs it across a logo.

uniform float sweep = 0.0;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = floor(UV * size);
	float along = px.x + px.y * 0.6 - mix(-30.0, size.x + size.y * 0.6 + 30.0, sweep);
	float core = step(abs(along), 7.0);
	float edge = step(abs(along), 12.0) * step(mod(px.x + px.y, 2.0), 0.5);
	COLOR = texture(TEXTURE, UV);
	COLOR.a *= max(core, edge);
}
