shader_type canvas_item;
// Dithered night sky lit by the sun, in the game palette.

uniform vec2 area = vec2(500.0, 160.0);
uniform vec2 sun = vec2(250.0, 102.0);
uniform float glow = 0.0;
uniform float stars = 0.0;
uniform float time = 0.0;

const vec3 SKY[6] = {
	vec3(0.0235, 0.0275, 0.0471), vec3(0.0627, 0.0824, 0.1333), vec3(0.1294, 0.0941, 0.1804),
	vec3(0.2353, 0.1647, 0.3020), vec3(0.3804, 0.1490, 0.2471), vec3(0.5882, 0.2157, 0.3451)
};

float bayer2(vec2 p) {
	p = floor(p);
	return fract(p.x * 0.5 + p.y * p.y * 0.75);
}

float bayer8(vec2 p) {
	return (bayer2(p * 0.25) * 0.25 + bayer2(p * 0.5)) * 0.25 + bayer2(p);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(UV * area);
	float halo = 1.0 - (distance(px, sun) - 26.0) / 118.0;
	float haze = 0.42 * smoothstep(110.0, 0.0, area.y - px.y);
	float level = clamp(max(halo, haze) * glow, 0.0, 1.0) * 5.0;
	int tone = int(min(5.0, floor(level + bayer8(px))));
	COLOR = vec4(SKY[tone], 1.0);
	float seed = hash(px);
	if (seed > 0.9975 && tone < 2) {
		float twinkle = 0.6 + 0.4 * sin(time * 5.0 + seed * 40000.0);
		vec3 star = hash(px.yx) > 0.7 ? vec3(0.9529, 0.9216, 0.8667) : vec3(0.3647, 0.3843, 0.4275);
		COLOR.rgb = mix(COLOR.rgb, star, step(0.35, twinkle * stars));
	}
}
