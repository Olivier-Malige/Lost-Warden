shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 bolt_color : source_color = vec4(1.0, 0.353, 0.302, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.973, 0.91, 1.0);
// Link size in pixels, set by the script.
uniform float length_px = 64.0;
uniform float width_px = 16.0;
// 1 at birth, 0 when the chain disappears.
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
// How often the zigzag is redrawn per second; low values look like stop-motion pixel art.
uniform float redraw_rate = 30.0;
uniform float kink_px = 6.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Offset of a jagged bolt across the strip: random kinks every kink_px, tapered to zero at both ends.
float bolt_offset(float along, float frame, float salt, float amplitude) {
	float kink = floor(along / kink_px);
	float a = hash(vec2(kink + salt, frame)) * 2.0 - 1.0;
	float b = hash(vec2(kink + 1.0 + salt, frame)) * 2.0 - 1.0;
	float taper = sin(clamp(along / length_px, 0.0, 1.0) * PI);
	return mix(a, b, fract(along / kink_px)) * amplitude * taper;
}

void fragment() {
	float along = floor(UV.x * length_px);
	float across = floor(UV.y * width_px) + 0.5 - width_px * 0.5;
	float frame = floor(TIME * redraw_rate) + seed;
	float amplitude = width_px * 0.35;

	float main_distance = abs(across - floor(bolt_offset(along, frame, 0.0, amplitude) + 0.5));
	// A thinner secondary bolt crackles around the main one.
	float side_distance = abs(across - floor(bolt_offset(along, frame, 37.0, amplitude * 1.3) + 0.5));

	float core = step(main_distance, 0.5);
	float body = step(main_distance, 1.5) + step(side_distance, 0.5) * 0.6;
	vec3 color = mix(bolt_color.rgb, core_color.rgb, core);
	float alpha = clamp(core + body, 0.0, 1.0) * fade;
	COLOR = vec4(color * alpha, alpha);
}
