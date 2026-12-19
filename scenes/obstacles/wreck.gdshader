shader_type canvas_item;

// The wreckage sheet is dark navy on a dark field. The hull is lifted toward steel and shaded from the
// top-left light, its lit edges carry hazard stripes, the dark seams smoulder like a gutted hull, and a
// pulsing red rim rings it: players read it as solid and dangerous at a glance.
uniform vec4 rim_color : source_color = vec4(0.937, 0.231, 0.231, 1.0);
uniform vec4 stripe_color : source_color = vec4(1.0, 0.616, 0.196, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, 0.36, 0.2, 1.0);
uniform vec4 steel : source_color = vec4(0.588, 0.647, 0.71, 1.0);
uniform vec4 shade : source_color = vec4(0.13, 0.12, 0.18, 1.0);
uniform vec4 stripe_dark : source_color = vec4(0.11, 0.1, 0.13, 1.0);
uniform float hull_lift = 0.4;
uniform float pulse_speed = 3.0;
instance uniform float phase = 0.0;

#define SOLID(uv) step(0.5, texture(TEXTURE, uv).a)

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(UV / px);
	float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed + phase);
	if (SOLID(UV) > 0.5) {
		vec3 source = texture(TEXTURE, UV).rgb;
		float value = dot(source, vec3(0.333));
		float lit = 1.0 - min(SOLID(UV + vec2(0.0, -px.y)), SOLID(UV + vec2(-px.x, 0.0)));
		float shadowed = 1.0 - min(SOLID(UV + vec2(0.0, px.y)), SOLID(UV + vec2(px.x, 0.0)));
		vec3 hull = mix(source, steel.rgb, hull_lift);
		// Two flat value steps instead of a gradient keep the shading pixel-art.
		hull *= value < 0.18 ? 0.8 : 1.0;
		if (shadowed > 0.5) {
			hull = mix(hull, shade.rgb, 0.7);
		}
		if (lit > 0.5) {
			hull = mod(cell.x + cell.y, 4.0) < 2.0 ? stripe_color.rgb : stripe_dark.rgb;
		} else if (value < 0.16 && hash(cell) > 0.7) {
			// Seams smoulder: each pixel flickers on its own beat so the glow never pulses in unison.
			float flicker = step(0.45, fract(TIME * (0.6 + hash(cell + 3.1)) + hash(cell + 7.7)));
			hull = mix(hull, ember_color.rgb, 0.85 * flicker);
		}
		COLOR = vec4(hull, 1.0);
	} else {
		float near = max(max(SOLID(UV + vec2(px.x, 0.0)), SOLID(UV - vec2(px.x, 0.0))), max(SOLID(UV + vec2(0.0, px.y)), SOLID(UV - vec2(0.0, px.y))));
		float far = max(max(SOLID(UV + vec2(2.0 * px.x, 0.0)), SOLID(UV - vec2(2.0 * px.x, 0.0))), max(SOLID(UV + vec2(0.0, 2.0 * px.y)), SOLID(UV - vec2(0.0, 2.0 * px.y))));
		COLOR = vec4(rim_color.rgb, near > 0.5 ? pulse : far * pulse * 0.35);
	}
}
