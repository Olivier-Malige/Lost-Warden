shader_type canvas_item;
render_mode blend_add;

// Full diameter of the effect in screen pixels, and how far the ring has expanded (0 to 1).
instance uniform float size_px = 64.0;
instance uniform float progress = 0.0;
uniform float block_px = 2.0;
uniform float thickness_px = 3.0;

float bayer2(vec2 cell) {
	cell = floor(cell);
	return fract(cell.x * 0.5 + cell.y * cell.y * 0.75);
}

float bayer4(vec2 cell) {
	return bayer2(cell * 0.5) * 0.25 + bayer2(cell);
}

void fragment() {
	vec2 cell = floor((UV - 0.5) * size_px / block_px);
	float radius = length((cell + 0.5) * block_px);
	float ring_radius = progress * size_px * 0.5;
	float fade = 1.0 - progress;
	// A solid pixel ring whose texels thin out with an ordered dither as it fades.
	float ring = step(abs(radius - ring_radius), thickness_px) * step(bayer4(cell), fade + 0.15);
	// A sparse dithered fill behind the front sells the shockwave without hiding enemies.
	float fill = step(radius, ring_radius) * float(bayer4(cell) < 0.2 * fade);
	COLOR.a *= max(ring, fill);
}
