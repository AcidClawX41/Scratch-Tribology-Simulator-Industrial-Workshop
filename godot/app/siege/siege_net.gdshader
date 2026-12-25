// La red de halconera: cuerda en rombos, sin textura. Lejos se funde en un velo, para que no haga aguas.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 5.5;
	vec2 q = abs(fract(vec2(p.x + p.y, p.x - p.y)) - 0.5);
	float d = min(q.x, q.y);
	float w = fwidth(p.x + p.y) * 0.8;
	float line = 1.0 - smoothstep(0.018, 0.022 + w, d);
	ALBEDO = vec3(0.30, 0.31, 0.29);
	ROUGHNESS = 0.95;
	ALPHA = mix(line, 0.11, clamp(w * 2.2, 0.0, 1.0)) * 0.8;
}
