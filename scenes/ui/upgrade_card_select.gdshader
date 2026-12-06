shader_type canvas_item;
render_mode unshaded;

// Drawn on a ColorRect slightly larger than the card: its color is the team color, its size is set per card.
instance uniform vec2 size_px = vec2(194.0, 202.0);
uniform float inset_px = 1.0;
uniform float thickness_px = 2.0;
uniform float corner_px = 4.0;
uniform float run_speed = 260.0;
uniform float run_length = 30.0;
uniform float pulse_period = 0.9;
uniform vec4 runner_color : source_color = vec4(1.0, 0.973, 0.91, 1.0);

void fragment() {
	// Whole pixels, so the outline and the runners stay on the pixel grid.
	vec2 p = floor(UV * size_px);
	vec2 ring_size = size_px - 2.0 * inset_px;
	vec2 q = p - inset_px;
	float dx = min(q.x, ring_size.x - 1.0 - q.x);
	float dy = min(q.y, ring_size.y - 1.0 - q.y);
	// Signed distance to a rounded rectangle, measured from pixel centers: negative inside, so the
	// ring keeps the pixels within thickness_px of the edge and the corners come out as pixel arcs.
	vec2 half_size = ring_size * 0.5;
	vec2 corner = abs(q + 0.5 - half_size) - (half_size - corner_px);
	float edge = length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0) - corner_px;
	float on_ring = step(-thickness_px, edge) * step(edge, 0.0);

	// Distance travelled clockwise along the outline from the top-left corner.
	float t;
	if (dy <= dx) {
		t = q.y < ring_size.y * 0.5 ? q.x : 2.0 * ring_size.x + ring_size.y - q.x;
	} else {
		t = q.x < ring_size.x * 0.5 ? 2.0 * (ring_size.x + ring_size.y) - q.y : ring_size.x + q.y;
	}
	float perimeter = 2.0 * (ring_size.x + ring_size.y);
	float head = mod(TIME * run_speed, perimeter);
	// Two bright runners chase each other around the card; their tails fade in 6 px steps.
	float runner = 0.0;
	for (int k = 0; k < 2; k++) {
		float behind = mod(head + float(k) * perimeter * 0.5 - t, perimeter);
		float tail = 1.0 - floor(behind / 6.0) * 6.0 / run_length;
		runner = max(runner, step(behind, run_length) * clamp(tail, 0.0, 1.0));
	}

	float pulse = 0.5 + 0.5 * sin(TIME * TAU / pulse_period);
	vec3 color = mix(COLOR.rgb, runner_color.rgb, runner);
	COLOR = vec4(color, on_ring * max(mix(0.45, 0.85, pulse), runner));
}
