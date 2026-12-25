// Un tablón de barricada: su material, y encima cada zarpazo de la partida donde cayó. Las marcas salen de los datos de
// siege_game.gd (posición, ángulo, cuántas garras, profundidad de la física) y se ven según el material:
//   madera: la fibra aplastada brilla, luego se abre en astillas, y al final se raja a lo largo de la veta;
//   plástico: se pone blanco alrededor antes de abrirse, con el borde levantado;
//   metal: rayas finas y brillantes, luego surco con rebaba y vibraciones; al perforar, pétalos doblados y un velo de calor;
//   chapa pintada: barniz blanquecino, color, imprimación gris y acero, según lo hondo que llega;
//   vidrio y piedra: escamas a los lados del surco, conos, grietas en estrella y en anillo que crecen con el castigo.
// Un golpe que atraviesa abre un agujero de verdad (se ve la noche por él).
// kind: 0 pino, 1 roble, 2 aluminio, 3 inoxidable, 4 cuarzo, 5 zafiro, 6 diamante, 7 ABS, 8 chapa pintada, 9 cobre, 10 vidrio.
// Los trozos de un tablón roto (siege_debris.gd) usan este mismo material: COLOR.r = 0 en las caras de la rotura.
shader_type spatial;
render_mode cull_disabled;

const int MAX = 14;
uniform sampler2D tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind = 0;
uniform vec3 half_size = vec3(1.05, 0.12, 0.02);
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform bool piece = false; // un trozo suelto: sin mordiscos en el borde
uniform int marks = 0;
uniform vec4 mark_a[14]; // x, y, ángulo, largo (m)
uniform vec4 mark_b[14]; // garras, separación (m), ancho del surco (m), tipo (0 surco, 1 agujero, 2 grieta) + fracción del grosor

varying vec3 lp;
varying float broken;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		s += a * noise(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.1 + 3.7;
		a *= 0.5;
	}
	return s;
}

// Celdas de Voronoi: x, lo que falta para el borde; y, un número propio de la celda.
vec2 cells(vec2 g) {
	vec2 id = floor(g);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 who = vec2(0.0);
	for (int x = -1; x < 2; x++) {
		for (int y = -1; y < 2; y++) {
			vec2 o = id + vec2(float(x), float(y));
			float d = length(g - o - vec2(hash(o), hash(o + 7.7)));
			if (d < d1) {
				d2 = d1;
				d1 = d;
				who = o;
			} else {
				d2 = min(d2, d);
			}
		}
	}
	return vec2(d2 - d1, hash(who + 3.3));
}

bool is_wood() {
	return kind < 2;
}

bool is_metal() {
	return kind == 2 || kind == 3 || kind == 8 || kind == 9;
}

bool is_stone() {
	return (kind > 3 && kind < 7) || kind == 10;
}

void vertex() {
	lp = VERTEX;
	broken = 1.0 - COLOR.r;
	if (is_metal() || kind == 7) {
		// la chapa se abolla con el castigo; el plástico, menos y más redondo
		float d = noise(VERTEX.xy * vec2(4.0, 9.0) + seed) + 0.5 * noise(VERTEX.xy * vec2(11.0, 17.0) + seed * 2.0) - 0.75;
		VERTEX.z -= d * (kind == 7 ? 0.05 : (kind == 8 ? 0.1 : 0.07)) * wear * (1.0 - smoothstep(0.8, 1.0, abs(VERTEX.x) / half_size.x));
	}
}

// Altura de la rotura (negativa: hundido, m) en p. raw: material a la vista; hole: hueco que atraviesa; dust: lo que hay
// alrededor (polvo, blanqueo, velo de calor); depth: lo hondo del surco (0..1) en ese punto, para las capas de la pintura.
float claws(vec2 p, out float raw, out float hole, out float dust, out float depth) {
	float h = 0.0;
	raw = 0.0;
	hole = 0.0;
	dust = 0.0;
	depth = 0.0;
	bool wood = is_wood();
	bool stone = is_stone();
	bool metal = is_metal();
	for (int i = 0; i < min(marks, MAX); i++) {
		vec4 a = mark_a[i];
		vec4 b = mark_b[i];
		vec2 d = p - a.xy;
		float reach = a.w + b.x * b.y + 0.2;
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
			if (env <= 0.0) {
				continue;
			}
			if (r < 1.0) {
				float cut = (1.0 - r * r) * deep;
				// vibraciones: el metal y el plástico se cortan a saltos, con escalones a través del surco
				float chat = metal || kind == 7 ? (metal ? 0.84 : 0.94) + (metal ? 0.16 : 0.06) * sin(q.x * mix(1400.0, 520.0, deep) * (0.85 + 0.3 * noise(vec2(q.x * 30.0, k))) + k) : 1.0;
				// hilos: dentro del surco, las rayas de las imperfecciones de la garra
				float thread = 0.86 + 0.14 * sin(y / max(w, 0.0004) * 11.0 + k * 2.0);
				h = min(h, -cut * chat * thread * half_size.z * 1.6);
				raw = max(raw, smoothstep(1.0, 0.6, r) * (wood ? smoothstep(0.02, 0.3, deep) : 1.0));
				depth = max(depth, deep * env * (1.0 - 0.75 * r * r));
				// un desgarro muy hondo llega al otro lado
				hole = max(hole, step(0.97, deep * env * (1.0 - r * 0.6) * (0.8 + 0.4 * jag)));
			} else if (r < (stone ? 3.4 : 2.0)) {
				if (stone) {
					// escamas: medias lunas que saltan a los lados del surco
					float flake = step(0.45, noise(vec2(q.x * 34.0 + k * 3.0, sign(y) * 4.0 + float(i))));
					float out_r = 1.0 + 2.2 * flake * noise(vec2(q.x * 70.0, k + seed));
					float in_flake = step(r, out_r);
					h = min(h, -in_flake * deep * half_size.z * 0.5 * (1.0 - (r - 1.0) / 2.4));
					dust = max(dust, in_flake * 0.75 * env);
				} else {
					// rebaba en el metal, labio en el plástico, fibra levantada en la madera
					float lip = (2.0 - r) * env;
					h = max(h, (wood ? 0.0011 + 0.003 * step(0.6, jag) * deep : (kind == 7 ? 0.0026 : 0.0019)) * lip * (0.5 + deep));
					dust = max(dust, lip * (kind == 7 ? 0.9 : 0.35));
				}
			}
			if (kind == 7) {
				// el ABS se blanquea por tensión mucho más allá del surco
				dust = max(dust, env * deep * smoothstep(5.0, 1.0, r) * 0.7);
			}
			if (wood && deep > 0.55) {
				// y la madera se raja siguiendo la veta
				float line = abs(p.y - a.y - (hash(vec2(float(i), k)) - 0.5) * 0.08 + (noise(vec2(p.x * 7.0, seed + float(i))) - 0.5) * 0.02);
				float far = smoothstep(a.w * 1.5, a.w * 0.4, abs(d.x));
				h = min(h, -smoothstep(0.0022, 0.0004, line) * far * half_size.z);
			}
		} else {
			vec2 e = vec2(q.x + (hash(vec2(k, seed + float(i))) - 0.5) * 0.05, y);
			float ang = atan(e.y, e.x);
			// el agujero de una garra es más alto que ancho; el del metal, además, se abre en pétalos
			float petal = metal ? 1.0 + 0.32 * abs(sin(ang * 2.5 + float(i))) * deep : 1.0;
			float r = length(e * vec2(1.0, 0.72)) / max(b.z * petal * (wood ? 0.8 + 0.5 * jag : 0.95 + 0.1 * jag), 0.0004);
			if (r < 1.0) {
				h = min(h, -(1.0 - r) * deep * half_size.z * 2.0);
				raw = max(raw, smoothstep(1.0, 0.8, r));
				depth = max(depth, deep * (1.0 - 0.5 * r));
				hole = max(hole, step(0.98, deep) * step(r, 0.78));
				dust = max(dust, metal ? 0.0 : 1.0 - hole);
			} else if (r < 2.4) {
				float lobes = metal ? 0.45 + 0.55 * abs(cos(ang * 2.5 + float(i))) : 1.0;
				h = max(h, (metal ? 0.0055 : 0.0012) * (2.4 - r) * lobes);
				dust = max(dust, (2.4 - r) * (metal ? 0.75 : 0.5));
			}
			if (kind == 7) {
				dust = max(dust, smoothstep(6.0, 1.0, r) * 0.85);
			}
			if (metal && r < 7.0) {
				// el hundimiento de alrededor
				h -= 0.004 * deep * smoothstep(7.0, 1.0, r);
			}
			if (wood) {
				// la punta separa la fibra: una raja a cada lado del agujero
				h = min(h, -smoothstep(0.0026, 0.0005, abs(e.y + (noise(vec2(p.x * 9.0, seed)) - 0.5) * 0.01)) * smoothstep(0.05 + 0.2 * deep, 0.0, abs(e.x)) * half_size.z);
			}
			if (type > 1.5) {
				// frágil: grietas en estrella y, en el vidrio, también en anillo
				float len = length(e) / (0.06 + 0.2 * deep + 0.18 * wear);
				float ray = abs(fract(ang / 6.2832 * (kind == 10 ? 11.0 : 7.0) + noise(vec2(length(e) * 22.0, float(i) + k)) * 0.55) - 0.5);
				float cr = smoothstep(0.075, 0.0, ray * length(e) * 14.0) * (1.0 - smoothstep(0.6, 1.0, len));
				if (kind == 10) {
					float ring = abs(fract(length(e) * 26.0 + noise(vec2(ang * 3.0, float(i))) * 0.8) - 0.5);
					cr = max(cr, smoothstep(0.07, 0.0, ring) * step(0.35, noise(vec2(ang * 5.0, floor(length(e) * 26.0)))) * (1.0 - smoothstep(0.4, 0.8, len)));
				}
				h = min(h, -cr * 0.002);
				dust = max(dust, cr * 0.9);
			}
		}
	}
	return h;
}

// Lo que el castigo deja aunque ninguna garra marque: rajas en la madera, grietas largas en el vidrio y la piedra.
float tired(vec2 p) {
	if (wear < 0.25) {
		return 0.0;
	}
	float n = (wear - 0.25) / 0.75;
	if (is_wood()) {
		float row = floor((p.y / half_size.y * 0.5 + 0.5) * 3.0);
		float y = (row + 0.5) / 3.0 * 2.0 - 1.0 + (hash(vec2(row, seed)) - 0.5) * 0.4;
		float line = abs(p.y - y * half_size.y + (noise(vec2(p.x * 5.0 + seed, row)) - 0.5) * 0.03);
		float from = sign(hash(vec2(seed, row)) - 0.5) * half_size.x;
		return smoothstep(0.0028, 0.0005, line) * step(abs(p.x - from), 2.0 * half_size.x * n * (0.4 + 0.5 * hash(vec2(row + 3.0, seed))));
	}
	if (is_stone()) {
		return smoothstep(0.045, 0.0, cells(p * (kind == 10 ? 9.0 : 6.0) + seed).x) * step(noise(p * 3.0 + seed * 2.0), n * 0.95);
	}
	return 0.0;
}

void fragment() {
	vec2 p = lp.xy;
	bool face = abs(lp.z) > half_size.z * 0.9 && broken < 0.5;
	float raw;
	float hole;
	float dust;
	float depth;
	float h = claws(p, raw, hole, dust, depth);
	float crack = tired(p);
	h = min(h, -crack * 0.0025);
	if (is_stone()) {
		dust = max(dust, crack * 0.8);
	}
	bool wood = is_wood();
	bool stone = is_stone();
	// los bordes que se han ido comiendo a zarpazos
	float ex = half_size.x - abs(p.x);
	float ey = half_size.y - abs(p.y);
	float bite = 1.0;
	if (!piece) {
		if (wood) {
			bite = noise(vec2(p.x * 9.0 + seed, floor(p.y * 90.0) * 0.37 + sign(p.y) * 5.0)) * noise(vec2(p.x * 3.0 + seed * 2.0, sign(p.y)));
			bite = ey - bite * wear * half_size.y * 1.1;
		} else if (stone) {
			// salta en lascas: celdas enteras, cuanto más cerca del borde antes
			vec2 v = cells(p * 13.0 + seed);
			float near = min(ey, ex) / half_size.y;
			bite = v.y > wear * (1.15 - near * 1.9) ? max(v.x * 0.05, 0.0) + 0.004 : -1.0;
			bite = min(bite + step(wear, 0.02), max(min(ey, ex), 0.0) + 0.02);
		} else {
			bite = ey - max(noise(vec2(p.x * 6.0 + seed, sign(p.y) * 3.0)) - 0.72, 0.0) * wear * half_size.y * (kind == 7 ? 2.4 : 1.5) * (0.75 + 0.5 * noise(p * 150.0));
		}
	}
	if (hole > 0.5 || bite < 0.0) {
		discard;
	}
	float edge = 1.0 - smoothstep(0.0, 0.012, bite);
	float bare = clamp(raw + edge * wear + broken, 0.0, 1.0);

	vec2 uv = wood ? vec2(p.y * 1.7 + seed * 0.37, p.x * 0.62 + seed * 0.19) : p * 2.1 + seed;
	vec3 tc = texture(tex_c, uv).rgb;
	vec3 tn = texture(tex_n, uv).rgb;
	vec3 col = tc;
	float rough = tn.b;
	float metal = 0.0;
	float spec = 0.5;
	float coat = 0.0;
	vec3 emit = vec3(0.0);
	float alpha = 1.0;
	vec2 bump = face ? (tn.rg * 2.0 - 1.0) : vec2(0.0);
	float grain = noise(vec2(p.x * 14.0, p.y * 220.0) + seed);
	vec3 V = normalize(VIEW);
	if (kind == 0) {
		col = tc * vec3(1.25, 1.05, 0.8);
		vec3 fresh = vec3(0.86, 0.66, 0.4) * (0.7 + 0.5 * grain);
		col = mix(col, fresh, bare);
		// un arañazo flojo solo aplasta la fibra: más oscuro y con brillo
		rough = mix(rough, 0.35, clamp(depth * 6.0, 0.0, 1.0) * (1.0 - raw));
		// resina en las rajas hondas
		col = mix(col, vec3(0.45, 0.22, 0.06), smoothstep(0.75, 1.0, depth) * 0.35);
	} else if (kind == 1) {
		col = mix(vec3(dot(tc, vec3(0.4))), tc, 0.55) * vec3(0.66, 0.55, 0.45);
		rough *= 0.6; // la laca
		coat = 0.6 * (1.0 - bare);
		// la laca salta en escamas claras alrededor del surco
		col = mix(col, vec3(0.75, 0.68, 0.55), clamp(dust, 0.0, 1.0) * step(0.55, noise(p * 160.0)) * 0.7);
		vec3 fresh = vec3(0.62, 0.4, 0.22) * (0.65 + 0.55 * grain);
		col = mix(col, fresh, bare);
		rough = mix(rough, 0.9, bare);
	} else if (kind == 2) {
		col = vec3(0.72, 0.74, 0.77) * (0.75 + 0.4 * tc.r);
		metal = 0.85;
		rough = 0.34 + 0.25 * tn.b;
		bump *= 1.3;
		col = mix(col, vec3(0.93, 0.95, 0.98), bare);
		rough = mix(rough, 0.22, bare);
	} else if (kind == 3) {
		float brush = noise(vec2(p.x * 3.0, p.y * 900.0)) * 0.6 + noise(vec2(p.x * 9.0, p.y * 380.0)) * 0.4;
		col = vec3(0.60, 0.61, 0.63) * (0.82 + 0.3 * brush);
		metal = 0.9;
		rough = 0.24 + 0.18 * brush;
		bump = vec2(0.0, (brush - 0.5) * 0.35);
		col = mix(col, vec3(0.86, 0.88, 0.92), bare);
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
	} else if (kind == 7) {
		// ABS: panel gris azulado, granulado fino y con nervios
		float rib = smoothstep(0.012, 0.0, abs(abs(p.y) - half_size.y * 0.55));
		col = vec3(0.30, 0.37, 0.44) * (0.9 + 0.2 * noise(p * 260.0));
		rough = 0.52 - 0.1 * noise(p * 260.0);
		bump = vec2(0.0, rib * sign(p.y) * 0.5) + (vec2(noise(p * 300.0), noise(p * 300.0 + 9.0)) - 0.5) * 0.12;
		col = mix(col, vec3(0.80, 0.84, 0.87), clamp(dust * 0.75 + wear * 0.18 * noise(p * 6.0 + seed), 0.0, 1.0));
		col = mix(col, vec3(0.42, 0.50, 0.58), bare * 0.6);
		rough = mix(rough, 0.8, bare);
	} else if (kind == 8) {
		// puerta de coche: barniz, color, imprimación y acero, según lo hondo que ha llegado la garra
		float crease = smoothstep(0.004, 0.0, abs(p.y - half_size.y * 0.35 + p.x * 0.01));
		vec3 paint = mix(vec3(0.36, 0.03, 0.05), vec3(0.03, 0.14, 0.33), step(0.5, hash(vec2(floor(seed), 3.0))));
		float flake = step(0.86, hash(floor(p * 900.0)));
		col = paint * (0.9 + 0.7 * flake * pow(max(dot(NORMAL, V), 0.0), 3.0));
		metal = 0.35;
		rough = 0.28;
		coat = 1.0;
		bump = vec2(0.0, crease * 0.6);
		float d = max(depth, max(edge * wear, broken));
		float n = noise(p * 210.0) * 0.05;
		col = mix(col, vec3(0.72, 0.70, 0.72), smoothstep(0.02, 0.05, d + n * 0.4) * 0.5); // barniz rayado
		col = mix(col, vec3(0.46, 0.47, 0.46), smoothstep(0.24, 0.28, d + n)); // imprimación
		float steel = smoothstep(0.40, 0.45, d + n);
		col = mix(col, vec3(0.78, 0.80, 0.83), steel);
		metal = mix(metal, 0.92, steel);
		rough = mix(mix(rough, 0.7, smoothstep(0.02, 0.05, d)), 0.26, steel);
		coat *= 1.0 - smoothstep(0.02, 0.05, d);
		// el borde de la pintura levantada
		col = mix(col, vec3(0.8), clamp(dust, 0.0, 1.0) * step(0.62, noise(p * 140.0)) * 0.6 * (1.0 - steel));
	} else if (kind == 9) {
		// cobre: pátina parda y verde; cada surco, rosado y brillante
		float pat = fbm(p * 5.0 + seed) + 0.12 * smoothstep(0.02, 0.0, min(ey, ex));
		bump = vec2(fbm(p * 24.0 + seed) - 0.5, fbm(p * 24.0 + seed + 5.0) - 0.5) * 0.35; // batido a martillo
		col = mix(vec3(0.50, 0.26, 0.15), vec3(0.22, 0.42, 0.36), smoothstep(0.52, 0.66, pat));
		metal = mix(0.85, 0.35, smoothstep(0.52, 0.66, pat));
		rough = mix(0.34, 0.75, smoothstep(0.5, 0.66, pat)) + 0.1 * tn.b;
		float b2 = max(bare, clamp(dust, 0.0, 1.0) * 0.45);
		col = mix(col, vec3(0.98, 0.60, 0.44), b2);
		metal = mix(metal, 0.95, b2);
		rough = mix(rough, 0.2, b2);
	} else if (kind == 10) {
		// vidrio: casi no está, salvo el canto verde y lo que se ha roto
		col = vec3(0.10, 0.17, 0.16);
		rough = 0.04;
		spec = 0.8;
		bump = vec2(0.0);
		float fres = pow(1.0 - abs(dot(normalize(NORMAL), V)), 3.0);
		alpha = 0.16 + 0.5 * fres + 0.12 * smoothstep(0.012, 0.0, min(ey, ex));
		// reflejos en franjas, como los de una luna de escaparate
		float band = smoothstep(0.46, 0.5, fract(p.x * 0.8 - p.y * 1.7 + seed)) * smoothstep(0.62, 0.58, fract(p.x * 0.8 - p.y * 1.7 + seed));
		alpha += band * 0.09;
		col += band * 0.25;
		emit = vec3(0.05, 0.09, 0.10) * fres;
		if (!face || broken > 0.5) {
			col = vec3(0.16, 0.42, 0.36);
			alpha = 0.85;
		}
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
	if (stone) {
		// la piedra rota es polvo blanco: mate y opaco
		float w = clamp(raw + dust + edge * wear, 0.0, 1.0);
		vec3 powder = kind == 5 ? vec3(0.72, 0.8, 0.95) : (kind == 10 ? vec3(0.80, 0.92, 0.90) : vec3(0.95));
		col = mix(col, powder, w * 0.85);
		rough = mix(rough, 0.95, w);
		emit *= 1.0 - w;
		alpha = mix(alpha, 1.0, w);
	} else if (wood || kind == 7) {
		col *= 1.0 - 0.55 * clamp(-h / (half_size.z * 2.0), 0.0, 1.0);
		col *= 1.0 - 0.7 * crack;
	} else {
		col *= 1.0 - 0.35 * clamp(-h / (half_size.z * 2.0), 0.0, 1.0);
	}
	if (!face) {
		col *= broken > 0.5 ? 0.92 : 0.8;
	}
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = spec;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.08;
	EMISSION = emit;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.01;
	// el relieve: el del material y el de los surcos, por la pendiente en pantalla
	vec3 N = normalize(NORMAL);
	if (face) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		float hx = clamp(dFdx(h), -1.6 * length(dx), 1.6 * length(dx));
		float hy = clamp(dFdy(h), -1.6 * length(dy), 1.6 * length(dy));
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
