shader_type canvas_item;
render_mode blend_add;

// Full diameter of the effect in screen pixels, and how far the ring has expanded (0 to 1).
instance uniform float size_px = 64.0;
instance uniform float progress = 0.0;
// Above zero, the area behind the front is a flat see-through tint of this strength instead of a dither.
instance uniform float soft_fill = 0.0;
instance uniform float block_px = 2.0;
instance uniform float thickness_px = 3.0;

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
	// A solid pixel ring that fades out, smoothly in soft mode, otherwise thinning with an ordered dither.
	float ring_alpha = soft_fill > 0.0 ? clamp(fade * 2.0 + 0.3, 0.0, 1.0) : step(bayer4(cell), fade + 0.15);
	float ring = step(abs(radius - ring_radius), thickness_px) * ring_alpha;
	// A faint fill behind the front (sparse dither, or a flat tint in soft mode) sells the wave without hiding enemies.
	float inside = step(radius, ring_radius);
	float fill = soft_fill > 0.0 ? inside * soft_fill * fade : inside * float(bayer4(cell) < 0.2 * fade);
	COLOR.a *= max(ring, fill);
}
