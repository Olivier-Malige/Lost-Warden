shader_type canvas_item;
render_mode unshaded;

// Five steps of the palette's pink energy ramp, from the dark fringe to the hot core.
uniform vec4 fringe_color : source_color = vec4(0.380, 0.149, 0.247, 1.0);
uniform vec4 mid_color : source_color = vec4(0.588, 0.216, 0.345, 1.0);
uniform vec4 rose_color : source_color = vec4(0.788, 0.278, 0.482, 1.0);
uniform vec4 bright_color : source_color = vec4(0.941, 0.353, 0.616, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.647, 0.776, 1.0);
// Lane size in pixels, set by the script, so every block lands on the game's pixel grid.
uniform float length_px = 300.0;
uniform float width_px = 48.0;
uniform float block_px = 2.0;
uniform float flow_speed = 180.0;
uniform float pulse_spacing = 32.0;
uniform float crackle_rate = 20.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bayer2(vec2 cell) {
	cell = floor(cell);
	return fract(cell.x * 0.5 + cell.y * cell.y * 0.75);
}

float bayer4(vec2 cell) {
	return bayer2(cell * 0.5) * 0.25 + bayer2(cell);
}

void fragment() {
	// Line2D in stretch mode: UV.x runs from the cannon down the lane, UV.y across it.
	vec2 cell = floor(vec2(UV.x * length_px, UV.y * width_px) / block_px);
	float along = cell.x * block_px;
	float across = abs((cell.y + 0.5) * block_px - width_px * 0.5) / (width_px * 0.5);

	// Each 6 px slice gets its own random width, redrawn many times a second: an unstable, crackling edge.
	float tick = floor(TIME * crackle_rate);
	float edge = mix(0.7, 0.95, hash(vec2(floor(along / 6.0), tick)));
	// The beam flares wider right under the cannon.
	edge = min(edge + 0.35 * (1.0 - clamp(along / 20.0, 0.0, 1.0)), 1.0);
	float inside = 1.0 - step(edge, across);

	// Chevrons pointing down travel away from the boss, pushing the ramp one step brighter.
	float chevron = fract((along - across * width_px * 0.4 - TIME * flow_speed) / pulse_spacing);
	float pulse = 1.0 - step(0.3, chevron);

	// Stepped ramp from fringe (0) to core (4), dithered between steps like 8-bit shading.
	float level = clamp((1.0 - across / edge) * 3.6 + pulse * 1.5, 0.0, 4.0);
	float shade = min(floor(level) + float(bayer4(cell) < fract(level)), 4.0);

	vec3 color = fringe_color.rgb;
	color = mix(color, mid_color.rgb, step(1.0, shade));
	color = mix(color, rose_color.rgb, step(2.0, shade));
	color = mix(color, bright_color.rgb, step(3.0, shade));
	color = mix(color, core_color.rgb, step(4.0, shade));
	// The fringe stays see-through so the beam reads as energy, not a solid wall.
	float alpha = inside * mix(0.55, 1.0, step(1.0, shade));
	COLOR = vec4(color, alpha);
}
