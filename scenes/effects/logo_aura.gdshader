shader_type canvas_item;
// Living red energy around the game logo. The texture is a map, not a picture:
// red = distance to the logo (16 px at full value), green = the logo's red rim,
// blue = direction from the logo (1 above it, 0 below).

const vec3 EMBER = vec3(0.384, 0.082, 0.129);
const vec3 DEEP = vec3(0.612, 0.125, 0.125);
const vec3 RED = vec3(0.784, 0.141, 0.212);
const vec3 BRIGHT = vec3(1.0, 0.239, 0.271);
const vec3 HOT = vec3(1.0, 0.408, 0.259);

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec4 map = texture(TEXTURE, UV);
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	// Whole steps of time keep the motion as crisp as hand-drawn frames.
	float t = floor(TIME * 15.0) / 15.0;
	float dither = (mod(px.x + px.y, 2.0) - 0.5) * 0.12;
	vec4 color = vec4(0.0);
	if (map.g > 0.5) {
		// Bright currents run along the rim, from left to right.
		float flow = noise(vec2(px.x * 0.035 - t * 1.6, px.y * 0.05)) + dither;
		color = vec4(flow > 0.78 ? HOT : (flow > 0.6 ? BRIGHT : RED), 1.0);
	} else if (map.r > 0.0) {
		float flame = noise(vec2(px.x * 0.11, px.y * 0.09 + t * 2.2)) * 0.65
				+ noise(vec2(px.x * 0.25 + 40.0, px.y * 0.2 + t * 4.0)) * 0.35;
		float breath = 0.9 + 0.1 * sin(t * 2.4);
		// Flames rise: they reach further above the letters than below.
		float heat = flame * breath * 1.25 - map.r * mix(2.6, 1.1, map.b) + dither;
		if (heat > 0.8) {
			color = vec4(RED, 1.0);
		} else if (heat > 0.56) {
			color = vec4(DEEP, 1.0);
		} else if (heat > 0.34) {
			color = vec4(EMBER, 1.0);
		}
	}
	color.a *= COLOR.a;
	COLOR = color;
}
