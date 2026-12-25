// Lluvia: cada instancia es una raya que cae en bucle. INSTANCE_CUSTOM: x fase, y velocidad, z alto de la caída.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

varying float a;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float h = INSTANCE_CUSTOM.z * 20.0;
	at.y += h - mod(INSTANCE_CUSTOM.x * h + TIME * (8.0 + 4.0 * INSTANCE_CUSTOM.y), h);
	vec3 to = CAMERA_POSITION_WORLD - at;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x));
	vec3 p = at + side * VERTEX.x + vec3(0.05, 1.0, 0.02) * VERTEX.y;
	a = smoothstep(0.5, 2.0, length(to));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float e = (1.0 - abs(UV.x * 2.0 - 1.0)) * sin(UV.y * 3.14159);
	ALBEDO = vec3(0.42, 0.5, 0.62) * e * a * 0.42;
	ALPHA = e * a * 0.42;
}
