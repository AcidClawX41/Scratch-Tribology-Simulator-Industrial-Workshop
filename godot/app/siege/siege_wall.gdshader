// Muros, suelos y techos del asedio: textura libre proyectada por los tres ejes del mundo, así ningún muro necesita UV.
// tex_n lleva la normal en rojo y verde y la rugosidad en azul.
shader_type spatial;

uniform sampler2D tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.45;
uniform vec3 tint : source_color = vec3(1.0);
uniform float metal = 0.0;
uniform float grime = 0.5;
uniform float wet = 0.0; // a la intemperie: charcos y gotas en lo que mira arriba

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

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
	vec3 a = abs(wn);
	vec2 uv;
	vec3 t;
	vec3 b;
	// el eje que manda: los muros van a escuadra, no hace falta mezclar
	if (a.y > a.x && a.y > a.z) {
		uv = wp.xz;
		t = vec3(1.0, 0.0, 0.0);
		b = vec3(0.0, 0.0, -1.0);
	} else if (a.x > a.z) {
		uv = vec2(wp.z * -sign(wn.x), -wp.y);
		t = vec3(0.0, 0.0, -sign(wn.x));
		b = vec3(0.0, 1.0, 0.0);
	} else {
		uv = vec2(wp.x * sign(wn.z), -wp.y);
		t = vec3(sign(wn.z), 0.0, 0.0);
		b = vec3(0.0, 1.0, 0.0);
	}
	vec3 c = texture(tex_c, uv * scale).rgb;
	vec3 n = texture(tex_n, uv * scale).rgb;
	float g = noise(uv * 0.7) * 0.6 + noise(uv * 2.3) * 0.4;
	ALBEDO = c * tint * mix(1.0, 0.45 + 0.75 * g, grime);
	ROUGHNESS = clamp(n.b * mix(1.0, 0.8 + 0.35 * g, grime), 0.05, 1.0);
	METALLIC = metal;
	vec2 q = (n.rg * 2.0 - 1.0) * 1.1;
	if (wet > 0.0) {
		float pool = smoothstep(0.52, 0.66, noise(uv * 0.55 + 3.7)) * step(0.7, wn.y) * wet;
		ALBEDO *= mix(1.0, 0.62, wet) * mix(1.0, 0.45, pool);
		ROUGHNESS = mix(mix(ROUGHNESS, 0.45, wet * 0.7), 0.06, pool);
		q *= 1.0 - pool;
		// una gota por celda: el aro que se abre
		vec2 id = floor(uv * 3.0);
		vec2 f = fract(uv * 3.0) - 0.5 - (vec2(hash(id), hash(id + 7.0)) - 0.5) * 0.5;
		float age = fract(TIME * 1.3 + hash(id + 3.0));
		float d = length(f);
		q += f / max(d, 0.01) * sin((d - age * 0.45) * 70.0) * smoothstep(0.07, 0.0, abs(d - age * 0.45)) * (1.0 - age) * 0.5 * step(0.7, wn.y) * wet;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn + t * q.x + b * q.y), 0.0)).xyz);
}
