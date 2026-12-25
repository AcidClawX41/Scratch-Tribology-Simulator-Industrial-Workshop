// Llamas: ruido que sube, más estrecho cuanto más alto. Sin texturas.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 1.9 + seed;
	p.x += (noise(vec2(p.y * 3.0 - t * 1.6, seed)) - 0.5) * 0.55 * p.y;
	float n = noise(vec2(p.x * 3.2 + seed, p.y * 3.0 - t * 2.2)) * 0.6 + noise(vec2(p.x * 7.0, p.y * 6.5 - t * 3.7)) * 0.4;
	float body = 1.0 - smoothstep(0.1, 0.62 * (1.0 - p.y * 0.8), abs(p.x) + 0.02);
	float f = clamp(body * (n * 1.7 + 0.35 - p.y * 1.15), 0.0, 1.0);
	f *= smoothstep(0.0, 0.08, p.y);
	vec3 c = mix(vec3(0.9, 0.12, 0.01), vec3(1.0, 0.72, 0.22), smoothstep(0.15, 0.7, f));
	ALBEDO = c * f * 1.7;
	ALPHA = smoothstep(0.02, 0.35, f);
}
