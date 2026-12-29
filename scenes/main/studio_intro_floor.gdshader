shader_type canvas_item;
// Neon grid of the Analog Sorcery banner: it scrolls, ripples by itself, and each chord sends a ring through it.

uniform vec2 area = vec2(500.0, 160.0);
uniform float time = 0.0;
// Radius reached by the ignition of the grid, and by the last two chord rings.
uniform float reveal = 0.0;
uniform vec2 rings = vec2(-1000.0);

const float DEPTH = 118.0;
const vec3 GROUND[7] = {
	vec3(0.5882, 0.2157, 0.3451), vec3(0.3804, 0.1490, 0.2471), vec3(0.2078, 0.0941, 0.1725), vec3(0.1294, 0.0941, 0.1804),
	vec3(0.1294, 0.0941, 0.1804), vec3(0.0627, 0.0824, 0.1333), vec3(0.0235, 0.0275, 0.0471)
};
const vec3 NEON[5] = {
	vec3(0.3804, 0.1490, 0.2471), vec3(0.5882, 0.2157, 0.3451), vec3(0.7882, 0.2784, 0.4824),
	vec3(0.9412, 0.3529, 0.6157), vec3(1.0, 0.6471, 0.7765)
};

float bayer2(vec2 p) {
	p = floor(p);
	return fract(p.x * 0.5 + p.y * p.y * 0.75);
}

float bayer4(vec2 p) {
	return bayer2(p * 0.5) * 0.25 + bayer2(p);
}

float reach(vec2 p) {
	return length(vec2(p.x, p.y / 0.36));
}

float ring_strength(float r) {
	vec2 d = abs(vec2(r) - rings) / (10.0 + r * 0.10);
	return max(0.0, 1.0 - min(d.x, d.y));
}

// Grid coordinates of a screen pixel: columns in x, rows in y. Lines sit on whole numbers.
vec2 to_grid(vec2 p) {
	float r = max(reach(p), 1.0);
	float swell = clamp((r - 40.0) / 90.0, 0.0, 1.0) * clamp(1.0 - (r - 300.0) / 300.0, 0.25, 1.0);
	float push = 0.03 * r * swell * sin(TAU * (log(r / 44.0) / log(1.62) - time * 0.9));
	push += 0.05 * r * ring_strength(r);
	p += p / r * push * vec2(1.0, 0.6);
	float q = max(p.y, 0.6) / DEPTH;
	return vec2(p.x / (64.0 * q), 2.2 / q + time * 2.1);
}

void fragment() {
	vec2 px = floor(UV * area);
	vec2 p = vec2(px.x + 0.5 - area.x * 0.5, px.y + 0.5);
	float q = p.y / DEPTH;
	float shade = min(0.99, pow(q, 0.62) * 1.05) * 6.0;
	vec3 color = GROUND[int(min(6.0, floor(shade + bayer4(px))))];
	float r = reach(p);
	if (r < reveal) {
		vec2 g = to_grid(p);
		vec2 gx = to_grid(p + vec2(1.0, 0.0)) - g;
		vec2 gy = to_grid(p + vec2(0.0, 1.0)) - g;
		vec2 slope = max(vec2(length(vec2(gx.x, gy.x)), length(vec2(gx.y, gy.y))), vec2(0.0001));
		vec2 away = abs(g - round(g)) / slope;
		// Lines closer than a few pixels would turn into noise near the horizon.
		vec2 clear = smoothstep(vec2(3.0), vec2(8.0), 1.0 / slope);
		float half_width = 0.5 + 0.5 * q;
		float boost = ring_strength(r) * 0.5 + smoothstep(60.0, 0.0, reveal - r) * 0.5;
		float light = 0.0;
		for (int i = 0; i < 2; i++) {
			if (away[i] <= half_width) {
				light = max(light, clear[i] * (0.55 + 0.6 * sqrt(q) + boost));
			} else if (away[i] <= half_width + 1.0 + 1.1 * q && mod(px.x + px.y, 2.0) < 1.0) {
				light = max(light, clear[i] * (0.30 + boost * 0.4));
			}
		}
		if (light > 1.22) color = NEON[4];
		else if (light > 0.62) color = NEON[3];
		else if (light > 0.40) color = NEON[2];
		else if (light > 0.26) color = NEON[1];
		else if (light > 0.08) color = NEON[0];
	}
	if (px.y < 1.0) color = NEON[3];
	COLOR = vec4(color, 1.0);
}
