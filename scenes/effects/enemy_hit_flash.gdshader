shader_type canvas_item;

instance uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
// Elites trace their silhouette edge in pulsing Pale Violet, so the marker reads on any hull color.
instance uniform float elite_rim : hint_range(0.0, 1.0) = 0.0;
uniform float flash_strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 rim_color : source_color = vec3(0.847, 0.647, 0.863);
uniform float rim_pulse_speed = 4.0;

void fragment() {
	if (elite_rim > 0.0 && COLOR.a > 0.5) {
		vec2 texel = TEXTURE_PIXEL_SIZE;
		float inside = min(min(texture(TEXTURE, UV + vec2(texel.x, 0.0)).a, texture(TEXTURE, UV - vec2(texel.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, texel.y)).a, texture(TEXTURE, UV - vec2(0.0, texel.y)).a));
		float pulse = 0.55 + 0.45 * sin(TIME * rim_pulse_speed);
		COLOR.rgb = mix(COLOR.rgb, rim_color, step(inside, 0.5) * pulse * elite_rim);
	}
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), hit_flash * flash_strength);
}
