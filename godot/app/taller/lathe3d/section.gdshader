// Cara de corte de la pieza del torno: rayado a 45° de sección, como en un plano. profile: (radio, radio del agujero) en mm
// por anillo; el rectángulo va de z0 a z0 + n·dz y del eje al radio del bruto.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D profile : filter_nearest, repeat_disable;
uniform float z0 = 0.0;
uniform float dz = 0.02;
uniform int count = 1;
uniform vec3 metal = vec3(0.50, 0.52, 0.55);
uniform vec3 line_color = vec3(0.13, 0.15, 0.18);
varying vec2 p;

void vertex() {
	p = VERTEX.xy;
}

void fragment() {
	float u = (p.x - z0) / dz;
	int i = clamp(int(floor(u)), 0, count - 1);
	vec2 a = texelFetch(profile, ivec2(i, 0), 0).rg;
	vec2 b = texelFetch(profile, ivec2(min(i + 1, count - 1), 0), 0).rg;
	vec2 rr = mix(a, b, clamp(u - float(i), 0.0, 1.0));
	if (p.y > rr.x || p.y < rr.y) {
		discard;
	}
	float s = (p.x + p.y) / 2.2;
	float w = max(fwidth(s), 1e-4);
	float d = abs(fract(s) - 0.5);
	float hatch = 1.0 - smoothstep(0.06, 0.06 + w, d);
	ALBEDO = mix(metal, line_color, hatch * (1.0 - smoothstep(0.3, 0.8, w)));
	METALLIC = 0.35;
	ROUGHNESS = 0.55;
}
