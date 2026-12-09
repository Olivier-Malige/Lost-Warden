shader_type canvas_item;
render_mode blend_add;

// Diameter in screen pixels, and a per-orb offset so a cloud of orbs never pulses in lockstep.
instance uniform float size_px = 28.0;
instance uniform float phase = 0.0;
uniform vec4 outer_color : source_color = vec4(1.0, 0.616, 0.196, 1.0);
uniform vec4 inner_color : source_color = vec4(1.0, 0.827, 0.353, 1.0);
uniform float block_px = 2.0;
uniform float steps = 3.0;
uniform float pulse_period = 1.2;

float bayer2(vec2 cell) {
	cell = floor(cell);
	return fract(cell.x * 0.5 + cell.y * cell.y * 0.75);
}

float bayer4(vec2 cell) {
	return bayer2(cell * 0.5) * 0.25 + bayer2(cell);
}

void fragment() {
	vec2 cell = floor((UV - 0.5) * size_px / block_px);
	// The halo breathes: its radius swells and shrinks by a few pixels instead of only fading.
	float pulse = 0.5 + 0.5 * sin(TIME * TAU / pulse_period + phase);
	float radius = size_px * 0.5 * mix(0.78, 1.0, pulse);
	float level = clamp(1.0 - length((cell + 0.5) * block_px) / radius, 0.0, 1.0) * steps;
	float band = floor(level) + float(bayer4(cell) < fract(level));
	// Outer steps stay amber and the inner step turns gold, so the halo reads as XP, never as violet plasma.
	vec3 color = mix(outer_color.rgb, inner_color.rgb, step(steps - 0.5, band));
	// The outer steps fade fast so the 8 px orb stays the brightest thing in its halo.
	COLOR = vec4(color, pow(band / steps, 1.5) * mix(0.45, 0.7, pulse));
}
