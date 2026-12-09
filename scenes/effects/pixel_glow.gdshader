shader_type canvas_item;
render_mode blend_add;

// Displayed diameter in screen pixels, set per node by script as the glow grows.
instance uniform float size_px = 32.0;
// Size of one glow "pixel"; 2 makes the halo visibly chunkier than the sprites.
uniform float block_px = 2.0;
uniform float steps = 4.0;

// Array-free ordered dither threshold, valid under GL Compatibility.
float bayer2(vec2 cell) {
	cell = floor(cell);
	return fract(cell.x * 0.5 + cell.y * cell.y * 0.75);
}

float bayer4(vec2 cell) {
	return bayer2(cell * 0.5) * 0.25 + bayer2(cell);
}

void fragment() {
	// Work on a grid of blocks so the halo is made of square pixels, not a smooth gradient.
	vec2 cell = floor((UV - 0.5) * size_px / block_px);
	float distance_ratio = length((cell + 0.5) * block_px) / (size_px * 0.5);
	float level = clamp(1.0 - distance_ratio, 0.0, 1.0) * steps;
	// Each ring is a flat brightness step; the dither mixes neighbouring steps at the ring edge.
	float band = floor(level) + float(bayer4(cell) < fract(level));
	COLOR.a *= band / steps;
}
