shader_type canvas_item;

// Runs on the low-resolution glow capture, so a wide kernel stays cheap.
uniform sampler2D source : filter_linear;
uniform float intensity = 0.8;
uniform float spread = 0.85;
// Share of the unblurred source removed from the glow: at 1 the glow stays off the bodies of
// beams, which keep their own colors, and only spreads around the edges of every source.
uniform float core_cut = 1.0;

void fragment() {
	vec2 texel = spread / vec2(textureSize(source, 0));
	vec3 sum = vec3(0.0);
	float total = 0.0;
	for (int y = -3; y <= 3; y++) {
		for (int x = -3; x <= 3; x++) {
			float weight = exp(-float(x * x + y * y) / 6.0);
			sum += texture(source, UV + vec2(float(x), float(y)) * texel).rgb * weight;
			total += weight;
		}
	}
	vec3 blurred = sum / total;
	const vec3 LUMA = vec3(0.299, 0.587, 0.114);
	// Measured on brightness rather than per channel, so the cut never shifts the glow's hue.
	float cut = core_cut * dot(texture(source, UV).rgb, LUMA) / max(dot(blurred, LUMA), 0.001);
	vec3 glow = blurred * clamp(1.0 - cut, 0.0, 1.0) * intensity;
	// Soft knee instead of a hard clamp, so overlapping sources saturate gently.
	COLOR = vec4(vec3(1.0) - exp(-glow), 1.0);
}
