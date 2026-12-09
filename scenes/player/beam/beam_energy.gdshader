shader_type canvas_item;
// Normal blending, not additive: overlapping layers keep the team color instead of washing out to white.
render_mode unshaded;

uniform vec4 body_color : source_color = vec4(0.784, 0.141, 0.212, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.239, 0.271, 1.0);
// Segment size in pixels, set by the script, so the effect is snapped to the game's pixel grid.
uniform float length_px = 400.0;
uniform float width_px = 18.0;
// 0 for an ordinary beam, 1 for overdrive.
uniform float energy : hint_range(0.0, 1.0) = 0.0;
uniform float flow_speed = 220.0;
uniform float band_length = 14.0;

void fragment() {
	// Line2D in stretch mode: UV.x runs from the muzzle to the segment end, UV.y across the width.
	float along = floor(UV.x * length_px);
	float across = abs(floor(UV.y * width_px) + 0.5 - width_px * 0.5) / (width_px * 0.5);

	// The outer edge breathes along the beam so its silhouette never looks static.
	float wave = 0.5 + 0.5 * sin(along * 0.12 - TIME * 16.0);
	float edge = mix(0.6, 1.0, wave);
	float body = 1.0 - step(edge, across);

	// Darker and lighter bands travel away from the ship.
	float bands = step(0.5, fract((along - TIME * flow_speed) / band_length));
	float core = 1.0 - step(mix(0.35, 0.5, energy), across);

	vec3 color = mix(body_color.rgb * mix(0.75, 1.0, bands), core_color.rgb, core);
	// The fringe is only partly opaque so the authored beam sprite stays readable on top.
	float alpha = body * mix(mix(0.55, 0.75, bands), 1.0, core) * mix(0.85, 1.0, energy);
	COLOR = vec4(color, alpha);
}
