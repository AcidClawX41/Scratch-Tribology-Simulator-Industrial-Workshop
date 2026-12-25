// Un tablón de barricada: su material, y encima cada zarpazo de la partida donde cayó. Los surcos salen de los datos de
// siege_game.gd (posición, ángulo, cuántas garras, profundidad): madera arrancada en fibras, metal con rebaba, piedra
// machacada con grietas. Un golpe que atraviesa abre un agujero de verdad (se ve la noche por él).
// kind: 0 pino, 1 roble, 2 aluminio, 3 inoxidable, 4 cuarzo, 5 zafiro, 6 diamante.
shader_type spatial;
render_mode cull_disabled;

const int MAX = 14;
uniform sampler2D tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind = 0;
uniform vec3 half_size = vec3(1.05, 0.12, 0.02);
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform int marks = 0;
uniform vec4 mark_a[14]; // x, y, ángulo, largo (m)
uniform vec4 mark_b[14]; // garras, separación (m), ancho del surco (m), tipo (0 surco, 1 agujero, 2 grieta) + fracción del grosor

varying vec3 lp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
	if (kind == 2 || kind == 3) {
		// la chapa se abolla con el castigo
		float d = noise(VERTEX.xy * vec2(4.0, 9.0) + seed) + 0.5 * noise(VERTEX.xy * vec2(11.0, 17.0) + seed * 2.0) - 0.75;
		VERTEX.z -= d * 0.07 * wear * (1.0 - smoothstep(0.8, 1.0, abs(VERTEX.x) / half_size.x));
	}
}

// Altura de la rotura (negativa: hundido, m) en p; en core, cuánto hueco atraviesa; en raw, cuánto material a la vista.
float claws(vec2 p, out float raw, out float hole, out float dust) {
	float h = 0.0;
	raw = 0.0;
	hole = 0.0;
	dust = 0.0;
	bool wood = kind < 2;
	bool stone = kind > 3;
	for (int i = 0; i < min(marks, MAX); i++) {
		vec4 a = mark_a[i];
		vec4 b = mark_b[i];
		vec2 d = p - a.xy;
		float reach = a.w + b.x * b.y + 0.12;
		if (dot(d, d) > reach * reach) {
			continue;
		}
		float s = sin(-a.z);
		float c = cos(-a.z);
		vec2 q = vec2(d.x * c - d.y * s, d.x * s + d.y * c);
		float type = floor(b.w);
		float deep = min(fract(b.w) * 1.02, 1.0);
		float k = clamp(round(q.y / max(b.y, 0.001) + (b.x - 1.0) * 0.5), 0.0, b.x - 1.0);
		float y = q.y - (k - (b.x - 1.0) * 0.5) * b.y;
		float jag = noise(vec2(q.x * 60.0 + k * 7.0, seed + float(i) * 3.1));
		if (type < 0.5) {
			// el surco: entra de golpe y se va cerrando; cada garra empieza y acaba en su sitio
			float off = (hash(vec2(k, float(i) + seed)) - 0.5) * 0.18 * a.w;
			float t = (q.x + off) / a.w + 0.5;
			y += sin(t * 3.0) * 0.012;
			float env = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.55, 1.0, t));
			float w = b.z * env * (wood ? 0.65 + 0.8 * jag : (stone ? 0.5 + 1.1 * jag : 0.85 + 0.2 * jag));
			float r = abs(y) / max(w, 0.0004);
			if (r < 1.0 && env > 0.0) {
				h = min(h, -(1.0 - r * r) * deep * half_size.z * 1.6);
				raw = max(raw, smoothstep(1.0, 0.6, r));
				// un desgarro muy hondo llega al otro lado
				hole = max(hole, step(0.97, deep * env * (1.0 - r * 0.6) * (0.8 + 0.4 * jag)));
			} else if (r < 1.9 && env > 0.0) {
				h = max(h, (stone ? 0.0 : 0.0016) * (1.9 - r) * env);
				dust = max(dust, (1.9 - r) * env * (stone ? 0.9 : 0.35));
			}
		} else {
			vec2 e = vec2(q.x + (hash(vec2(k, seed + float(i))) - 0.5) * 0.05, y);
			// el agujero de una garra es más alto que ancho
			float r = length(e * vec2(1.0, 0.72)) / max(b.z * (wood ? 0.8 + 0.5 * jag : 0.95 + 0.1 * jag), 0.0004);
			if (r < 1.0) {
				h = min(h, -(1.0 - r) * deep * half_size.z * 2.0);
				raw = max(raw, smoothstep(1.0, 0.8, r));
				hole = max(hole, step(0.98, deep) * step(r, 0.78));
				dust = max(dust, 1.0 - hole);
			} else if (r < 2.2) {
				h = max(h, (kind == 2 || kind == 3 ? 0.004 : 0.0012) * (2.2 - r));
				dust = max(dust, (2.2 - r) * 0.6);
			}
			if (type > 1.5) {
				// grietas en estrella
				float ang = atan(e.y, e.x);
				float ray = abs(fract(ang / 6.2832 * 7.0 + noise(vec2(length(e) * 22.0, float(i) + k)) * 0.55) - 0.5);
				float len = length(e) / (0.05 + 0.16 * deep);
				float cr = smoothstep(0.075, 0.0, ray * length(e) * 14.0) * (1.0 - smoothstep(0.6, 1.0, len));
				h = min(h, -cr * 0.002);
				dust = max(dust, cr * 0.9);
			}
		}
	}
	return h;
}

void fragment() {
	vec2 p = lp.xy;
	bool face = abs(lp.z) > half_size.z * 0.9;
	float raw;
	float hole;
	float dust;
	float h = claws(p, raw, hole, dust);
	// los bordes que se han ido comiendo a zarpazos
	float ex = half_size.x - abs(p.x);
	float ey = half_size.y - abs(p.y);
	float bite;
	if (kind < 2) {
		bite = noise(vec2(p.x * 9.0 + seed, floor(p.y * 90.0) * 0.37 + sign(p.y) * 5.0)) * noise(vec2(p.x * 3.0 + seed * 2.0, sign(p.y)));
		bite = ey - bite * wear * half_size.y * 1.1;
	} else if (kind < 4) {
		bite = ey - max(noise(vec2(p.x * 6.0 + seed, sign(p.y) * 3.0)) - 0.62, 0.0) * wear * half_size.y * 1.8;
	} else {
		vec2 v = p * vec2(14.0, 14.0) + seed;
		bite = min(ey, ex) - max(floor(noise(floor(v) + sign(p.y)) * 3.0) / 3.0 + 0.4 * noise(v * 2.0) - 0.55, 0.0) * wear * half_size.y * 1.3;
	}
	if (hole > 0.5 || bite < 0.0) {
		discard;
	}
	float edge = 1.0 - smoothstep(0.0, 0.012, bite);

	vec2 uv = kind < 2 ? vec2(p.y * 1.7 + seed * 0.37, p.x * 0.62 + seed * 0.19) : p * 2.1 + seed;
	vec3 tc = texture(tex_c, uv).rgb;
	vec3 tn = texture(tex_n, uv).rgb;
	vec3 col = tc;
	float rough = tn.b;
	float metal = 0.0;
	float spec = 0.5;
	vec3 emit = vec3(0.0);
	float alpha = 1.0;
	vec2 bump = face ? (tn.rg * 2.0 - 1.0) : vec2(0.0);
	float grain = noise(vec2(p.x * 14.0, p.y * 220.0) + seed);
	vec3 V = normalize(VIEW);
	if (kind == 0) {
		col = tc * vec3(1.25, 1.05, 0.8);
		vec3 fresh = vec3(0.86, 0.66, 0.4) * (0.7 + 0.5 * grain);
		col = mix(col, fresh, clamp(raw + edge * wear, 0.0, 1.0));
	} else if (kind == 1) {
		col = mix(vec3(dot(tc, vec3(0.4))), tc, 0.55) * vec3(0.66, 0.55, 0.45);
		rough *= 0.6; // la laca
		vec3 fresh = vec3(0.62, 0.4, 0.22) * (0.65 + 0.55 * grain);
		col = mix(col, fresh, clamp(raw + edge * wear, 0.0, 1.0));
		rough = mix(rough, 0.9, raw);
	} else if (kind == 2) {
		col = vec3(0.72, 0.74, 0.77) * (0.75 + 0.4 * tc.r);
		metal = 0.85;
		rough = 0.34 + 0.25 * tn.b;
		bump *= 1.3;
		col = mix(col, vec3(0.93, 0.95, 0.98), raw);
		rough = mix(rough, 0.22, raw);
	} else if (kind == 3) {
		float brush = noise(vec2(p.x * 3.0, p.y * 900.0)) * 0.6 + noise(vec2(p.x * 9.0, p.y * 380.0)) * 0.4;
		col = vec3(0.60, 0.61, 0.63) * (0.82 + 0.3 * brush);
		metal = 0.9;
		rough = 0.24 + 0.18 * brush;
		bump = vec2(0.0, (brush - 0.5) * 0.35);
		col = mix(col, vec3(0.86, 0.88, 0.92), raw);
		// los arañazos calientan el inoxidable: un velo pajizo y azul alrededor
		col = mix(col, mix(vec3(0.75, 0.6, 0.32), vec3(0.4, 0.45, 0.68), noise(p * 30.0)), clamp(dust, 0.0, 1.0) * 0.35);
	} else if (kind == 4) {
		// cuarzo: blanco lechoso con vetas y puntos de mica
		float v = noise(p * 5.0 + seed) + 0.5 * noise(p * 13.0 + seed);
		float vein = smoothstep(0.06, 0.0, abs(v - 0.8 + 0.2 * noise(p * 40.0)));
		col = mix(vec3(0.86, 0.83, 0.79), vec3(0.55, 0.47, 0.41), vein * 0.7) * (0.9 + 0.15 * noise(p * 170.0));
		emit = vec3(0.9, 0.85, 0.8) * step(0.985, hash(floor(p * 420.0))) * pow(max(dot(NORMAL, V), 0.0), 6.0) * 0.4;
		rough = 0.16;
		bump = vec2(0.0);
		alpha = 0.97;
	} else {
		// zafiro y diamante: tallados en facetas; el reflejo cambia con cada una
		float n = kind == 5 ? 9.0 : 16.0;
		vec2 g = p * n;
		vec2 cell = floor(g);
		vec2 f = fract(g) - 0.5;
		vec2 fd = abs(f.x) > abs(f.y) ? vec2(sign(f.x), 0.0) : vec2(0.0, sign(f.y));
		float table = step(max(abs(f.x), abs(f.y)), 0.26);
		bump = mix(fd * 0.75, vec2(0.0), table);
		float glint = 0.5 + 0.5 * sin(dot(V, vec3(fd * 21.0 + 7.0, 13.0)) * 6.0 + hash(cell) * 6.283);
		glint = pow(glint, 14.0);
		float line = smoothstep(0.05, 0.0, abs(abs(f.x) - abs(f.y))) + smoothstep(0.47, 0.5, max(abs(f.x), abs(f.y)));
		if (kind == 5) {
			col = mix(vec3(0.02, 0.09, 0.42), vec3(0.08, 0.28, 0.85), hash(cell + 3.0) * 0.6 + 0.4 * table);
			emit = vec3(0.05, 0.16, 0.5) * 0.35 + vec3(0.45, 0.7, 1.0) * glint * 0.8;
			alpha = 0.86;
		} else {
			// la dispersión: cada destello, de un color
			vec3 hue = 0.5 + 0.5 * cos(6.2832 * (hash(cell + 9.0) + vec3(0.0, 0.33, 0.67)) + dot(V, vec3(9.0, 7.0, 5.0)));
			col = vec3(0.75, 0.84, 0.92);
			emit = mix(vec3(1.0), hue, 0.65) * glint * 1.6 + vec3(0.10, 0.13, 0.16);
			alpha = 0.72;
		}
		col += line * 0.25;
		rough = 0.05;
		spec = 1.0;
	}
	if (kind > 3) {
		// la piedra rota es polvo blanco: mate y opaco
		float w = clamp(raw + dust + edge * wear, 0.0, 1.0);
		vec3 powder = kind == 5 ? vec3(0.72, 0.8, 0.95) : vec3(0.95);
		col = mix(col, powder, w * 0.85);
		rough = mix(rough, 0.95, w);
		emit *= 1.0 - w;
		alpha = mix(alpha, 1.0, w);
	} else if (kind < 2) {
		col *= 1.0 - 0.55 * clamp(-h / (half_size.z * 2.0), 0.0, 1.0);
	} else {
		col *= 1.0 - 0.35 * clamp(-h / (half_size.z * 2.0), 0.0, 1.0);
	}
	if (!face) {
		col *= 0.8;
	}
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = spec;
	EMISSION = emit;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.01;
	// el relieve: el del material y el de los surcos, por la pendiente en pantalla
	vec3 N = normalize(NORMAL);
	if (face) {
		vec3 T = normalize(dFdx(VERTEX));
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		float hx = clamp(dFdx(h), -0.02, 0.02);
		float hy = clamp(dFdy(h), -0.02, 0.02);
		vec3 r1 = cross(dy, N);
		vec3 r2 = cross(N, dx);
		float det = dot(dx, r1);
		vec3 grad = sign(det) * (hx * r1 + hy * r2);
		N = normalize(abs(det) * N - grad);
		vec3 up = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		vec3 right = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
		N = normalize(N + right * bump.x + up * bump.y);
	}
	NORMAL = N;
}
