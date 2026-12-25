## Modo asedio · el detalle del edificio: tuberías, cables, rótulos, carteles, zarpazos en las paredes, papeles y manchas en el
## suelo, el puente grúa, la red de la azotea y del patio, y la ciudad al fondo. Nada de esto estorba ni lo mira la partida.
extends RefCounted

const M = preload("res://core/siege/siege_map.gd")
const Build = preload("res://app/siege/siege_build.gd")
const Props = preload("res://app/siege/siege_props.gd")
const Fit = preload("res://app/siege/siege_fittings.gd")
const NET := preload("res://app/siege/siege_net.gdshader")

## Tuberías: [sala, radio, puntos…]. Pegadas al techo o a la pared.
const PIPES := [
	["calderas", 0.09, Vector3(-9.4, -1.2, -6.8), Vector3(-9.4, -0.72, -6.8), Vector3(-9.4, -0.72, 8.6), Vector3(-3.4, -0.72, 8.6)],
	["calderas", 0.09, Vector3(-6.0, -0.72, -6.8), Vector3(-6.0, -0.72, -0.4), Vector3(-3.2, -0.72, -0.4)],
	["calderas", 0.05, Vector3(-9.1, -0.66, -6.6), Vector3(-9.1, -0.66, 8.75), Vector3(-9.1, -3.4, 8.75)],
	["calderas", 0.05, Vector3(-3.24, -3.5, 3.4), Vector3(-3.24, -0.9, 3.4), Vector3(-3.24, -0.9, 0.4)],
	["forja", 0.09, Vector3(-2.8, -0.72, -0.4), Vector3(4.4, -0.72, -0.4), Vector3(4.4, -0.72, -2.6)],
	["forja", 0.05, Vector3(10.7, -3.5, 0.4), Vector3(10.7, -0.8, 0.4), Vector3(-2.7, -0.8, 0.4)],
	["laboratorio", 0.07, Vector3(-2.7, -0.8, 1.5), Vector3(10.6, -0.8, 1.5), Vector3(10.6, -0.8, 8.6), Vector3(5.6, -0.8, 8.6)],
	["laboratorio", 0.035, Vector3(-2.7, -0.7, 1.75), Vector3(10.4, -0.7, 1.75), Vector3(10.4, -3.5, 1.75)],
	["nave", 0.07, Vector3(-2.7, 3.1, 8.6), Vector3(13.6, 3.1, 8.6), Vector3(13.6, 3.1, -5.0), Vector3(13.6, 0.1, -5.0)],
	["nave", 0.04, Vector3(-2.72, 0.1, -8.6), Vector3(-2.72, 3.0, -8.6), Vector3(-2.72, 3.0, 8.4)],
	["galeria", 0.12, Vector3(-2.6, 6.9, -6.2), Vector3(4.8, 6.9, -6.2), Vector3(4.8, 6.9, -4.4), Vector3(13.4, 6.9, -4.4)],
	["galeria", 0.12, Vector3(11.4, 6.9, -4.4), Vector3(11.4, 6.9, 8.4)],
	["armeria", 0.045, Vector3(-13.7, 3.1, -8.6), Vector3(-3.4, 3.1, -8.6), Vector3(-3.4, 3.1, -1.4)],
	["patio", 0.06, Vector3(14.3, 0.05, 8.5), Vector3(14.3, 7.0, 8.5)],
	["patio", 0.06, Vector3(14.3, 0.05, -8.6), Vector3(14.3, 7.0, -8.6)],
	["azotea", 0.06, Vector3(3.0, 7.75, 1.0), Vector3(3.9, 7.75, 1.0), Vector3(3.9, 7.75, -3.4), Vector3(10.9, 7.75, -3.4)],
]
## Cables: [sala, de, a, lo que cuelgan].
const CABLES := [
	["nave", Vector3(1.0, 3.35, 1.0), Vector3(2.9, 3.2, 4.0), 0.12], ["nave", Vector3(10.1, 3.2, 4.0), Vector3(12.0, 3.35, 2.5), 0.15],
	["nave", Vector3(3.0, 3.0, -3.5), Vector3(10.0, 3.0, -3.5), 0.4], ["vestibulo", Vector3(-13.8, 3.2, 8.7), Vector3(-3.3, 3.2, 8.7), 0.3],
	["armeria", Vector3(-13.6, 3.2, -1.4), Vector3(-3.4, 3.2, -1.4), 0.25], ["oficinas", Vector3(-13.6, 7.0, 8.7), Vector3(-3.4, 7.0, 8.7), 0.3],
	["radio", Vector3(-10.4, 5.0, -1.5), Vector3(-13.7, 6.9, -1.5), 0.25], ["radio", Vector3(-10.0, 5.0, -1.4), Vector3(-3.4, 6.8, -1.4), 0.5],
	["laboratorio", Vector3(8.0, -2.4, 1.5), Vector3(7.4, -1.0, 8.2), 0.25], ["laboratorio", Vector3(9.0, -2.4, 1.5), Vector3(1.8, -0.7, 4.6), 0.3],
	["laboratorio", Vector3(6.6, -1.0, 8.3), Vector3(1.8, -0.7, 4.6), 0.35], ["azotea", Vector3(12.6, 11.4, 7.8), Vector3(5.0, 8.75, 8.9), 0.5],
	["azotea", Vector3(12.6, 11.4, 7.8), Vector3(13.9, 8.7, -8.8), 0.8], ["patio", Vector3(14.2, 6.6, 3.0), Vector3(25.9, 4.6, 0.0), 0.8],
	["forja", Vector3(8.2, -0.6, -1.8), Vector3(0.6, -0.6, -5.4), 0.25], ["calderas", Vector3(-7.0, -0.6, 5.4), Vector3(-7.6, -0.6, -4.0), 0.3],
]
## Carteles: [cuál (0-5), punto de la pared, hacia dentro].
const POSTERS := [
	[2, Vector3(-11.6, 1.6, 9.0), Vector3(0, 0, -1)], [3, Vector3(-3.0, 1.6, 1.35), Vector3(-1, 0, 0)], [0, Vector3(-10.9, 1.6, -9.0), Vector3(0, 0, 1)],
	[4, Vector3(-3.0, 1.6, 4.0), Vector3(1, 0, 0)], [5, Vector3(-3.0, 1.6, 3.2), Vector3(1, 0, 0)], [0, Vector3(-3.0, 1.6, -6.2), Vector3(1, 0, 0)],
	[1, Vector3(14.0, 1.6, 2.6), Vector3(-1, 0, 0)], [3, Vector3(6.0, 1.6, -9.0), Vector3(0, 0, 1)], [2, Vector3(-9.0, 5.4, -1.0), Vector3(0, 0, -1)],
	[1, Vector3(-14.0, 5.4, 3.0), Vector3(1, 0, 0)], [4, Vector3(-11.2, 5.4, 9.0), Vector3(0, 0, -1)], [5, Vector3(-3.0, 5.4, -3.0), Vector3(1, 0, 0)],
	[1, Vector3(-3.0, -2.0, 3.6), Vector3(1, 0, 0)], [0, Vector3(1.4, -2.0, 1.0), Vector3(0, 0, 1)], [2, Vector3(-3.0, 9.2, 2.0), Vector3(-1, 0, 0)],
	[5, Vector3(-3.0, -2.0, -6.0), Vector3(1, 0, 0)],
]
## Señales de la hoja de calcas: [celda, punto, hacia fuera de la pared, tamaño].
const SIGNS := [
	[12, Vector3(-14.0, -1.45, 7.4), Vector3(1, 0, 0), 0.4], [12, Vector3(0.6, 2.0, 9.0), Vector3(0, 0, -1), 0.4], [13, Vector3(-7.4, 2.85, 9.0), Vector3(0, 0, -1), 0.6],
	[13, Vector3(14.0, 2.75, -6.4), Vector3(-1, 0, 0), 0.6], [15, Vector3(-9.6, 1.5, -9.0), Vector3(0, 0, 1), 0.7], [15, Vector3(-6.75, 1.5, -9.0), Vector3(0, 0, 1), 0.7],
	[14, Vector3(3.6, -1.15, 1.0), Vector3(0, 0, -1), 0.9], [14, Vector3(-3.0, -1.15, 7.0), Vector3(-1, 0, 0), 0.9], [12, Vector3(9.8, -1.6, 1.0), Vector3(0, 0, 1), 0.35],
	[13, Vector3(-3.0, 10.05, 4.0), Vector3(-1, 0, 0), 0.5],
]

var world: Node3D
var spin: Array = []  # lo que gira siempre: [nodo, eje, rad/s]
var sway: Array = []  # lo que se mece: [nodo, amplitud, fase]
var blink: OmniLight3D
var _q := {}  # sala → [vértices, normales, uv] de las calcas


func build(w: Node3D, b: Build) -> void:
	world = w
	var pipe := Build.mat("oxido", Color(0.62, 0.55, 0.5), 1.2, 0.5)
	var rubber := Fit.paint(Color(0.04, 0.04, 0.045), 0.0, 0.7)
	for p: Array in PIPES:
		b.run(p.slice(2), p[1], pipe, p[0])
		# abrazaderas
		for i in range(2, p.size() - 1):
			var a: Vector3 = p[i]
			var c: Vector3 = p[i + 1]
			for k in int(a.distance_to(c) / 2.2):
				var q := a.lerp(c, (float(k) + 0.5) * 2.2 / a.distance_to(c))
				b.box(q - Vector3.ONE * float(p[1]) * 1.2 , q + Vector3.ONE * float(p[1]) * 1.2, { "*": rubber }, p[0], false)
	for c: Array in CABLES:
		b.cable(c[1], c[2], c[3], rubber, c[0])
	_trim(b)
	_crane(b)
	_yard(b)
	_nets(b)
	_city()
	_signs()
	_wear()
	_moving()


## Rodapiés, marcos de puerta y vigas del techo: lo que hace que una sala no parezca una caja.
func _trim(b: Build) -> void:
	var skirt := Build.mat("roble", Color(0.3, 0.25, 0.22), 1.2)
	var beam := Build.mat("hormigon", Color(0.5, 0.5, 0.48), 0.6)
	var wood := Build.mat("pino", Color(0.36, 0.28, 0.22), 1.0)
	for id: String in M.ROOMS:
		if M.ROOMS[id].has("open"):
			continue
		var r: Array = M.ROOMS[id].r
		var f := int(M.ROOMS[id].f)
		var y := M.floor_y(f)
		var top := y + float(M.FLOOR_H[f])
		var plaster: bool = id in ["vestibulo", "oficinas", "radio"]
		if plaster:
			# zócalo de madera, con el hueco de cada puerta
			for s: Array in [["x", r[0], r[2], r[3], 1.0], ["x", r[1], r[2], r[3], -1.0], ["z", r[2], r[0], r[1], 1.0], ["z", r[3], r[0], r[1], -1.0]]:
				_skirt(b, id, f, s, skirt)
		var n := int((float(r[3]) - float(r[2])) / 2.6)
		for i in range(1, n + 1):
			var z := lerpf(float(r[2]), float(r[3]), float(i) / float(n + 1))
			var spans: Array = [[float(r[0]) + 0.15, float(r[1]) - 0.15]]
			for h: Array in (M.holes(f + 1) if f < 2 else []):
				if z > float(h[2]) - 0.15 and z < float(h[3]) + 0.15:
					var cut: Array = []
					for sp: Array in spans:
						if float(h[0]) > float(sp[0]):
							cut.append([sp[0], minf(float(h[0]) - 0.1, float(sp[1]))])
						if float(h[1]) < float(sp[1]):
							cut.append([maxf(float(h[1]) + 0.1, float(sp[0])), sp[1]])
					spans = cut
			for sp: Array in spans:
				b.box(Vector3(sp[0], top - 0.2, z - 0.09), Vector3(sp[1], top, z + 0.09), { "*": wood if f == 2 or plaster else beam }, id, false)
	for d: Dictionary in M.DOORS:
		if d.has("stairs"):
			continue
		var p: Vector3 = d.p
		var h := M.DOOR_W * 0.5
		var t := M.WALL * 0.5 + 0.04
		for s in [-1.0, 1.0]:
			_frame(b, d, p + _along(d, h * s), Vector3(0.09, M.DOOR_H * 0.5, t), p.y + M.DOOR_H * 0.5, wood)
		_frame(b, d, p, Vector3(h + 0.09, 0.06, t), p.y + M.DOOR_H, wood)


static func _along(d: Dictionary, k: float) -> Vector3:
	return Vector3(0, 0, k) if d.axis == "x" else Vector3(k, 0, 0)


func _frame(b: Build, d: Dictionary, p: Vector3, half: Vector3, y: float, m: Material) -> void:
	var s := Vector3(half.z, half.y, half.x) if d.axis == "x" else half
	var c := Vector3(p.x, y, p.z)
	b.box(c - s, c + s, { "*": m }, d.rooms[0], false)


func _skirt(b: Build, id: String, f: int, s: Array, m: Material) -> void:
	var cuts: Array = []
	for d: Dictionary in M.DOORS:
		var p: Vector3 = d.p
		if d.has("stairs") or d.axis != s[0] or M.floor_of(p.y) != f or absf((p.x if s[0] == "x" else p.z) - float(s[1])) > 0.05:
			continue
		var c := p.z if s[0] == "x" else p.x
		if c > float(s[2]) and c < float(s[3]):
			cuts.append(c)
	cuts.sort()
	var y := M.floor_y(f)
	var a := float(s[1]) + M.WALL * 0.5 * float(s[4])
	var e := a + 0.025 * float(s[4])
	var from := float(s[2]) + 0.15
	for c: float in cuts + [float(s[3]) - 0.15 + M.DOOR_W * 0.5 + 0.1]:
		var to := c - M.DOOR_W * 0.5 - 0.1
		if to > from:
			for h in [[0.0, 0.16], [0.92, 0.99]]:
				if s[0] == "x":
					b.box(Vector3(a, y + float(h[0]), from), Vector3(e, y + float(h[1]), to), { "*": m }, id, false)
				else:
					b.box(Vector3(from, y + float(h[0]), a), Vector3(to, y + float(h[1]), e), { "*": m }, id, false)
		from = c + M.DOOR_W * 0.5 + 0.1


## El puente grúa de la nave, por encima del hueco de la galería.
func _crane(b: Build) -> void:
	var yel := Build.mat("oxido", Color(0.95, 0.68, 0.16), 0.9, 0.3)
	for z: float in [-3.7, 4.2]:
		b.box(Vector3(2.4, 6.55, z - 0.12), Vector3(10.6, 6.8, z + 0.12), { "*": yel }, "galeria", false)
	for x: float in [6.0, 6.7]:
		b.box(Vector3(x - 0.1, 6.8, -3.9), Vector3(x + 0.1, 7.08, 4.4), { "*": yel }, "galeria", false)
	b.box(Vector3(5.85, 6.5, -0.4), Vector3(6.85, 6.85, 0.5), { "*": Build.mat("oxido", Color(0.4, 0.42, 0.45), 1.0, 0.5) }, "galeria", false)
	var hook := Node3D.new()
	hook.position = Vector3(6.35, 6.5, 0.05)
	world.fl(1).add_child(hook)
	var steel := Fit.paint(Color(0.35, 0.36, 0.38), 0.8, 0.4)
	Props._put(hook, Build.bake("gancho", func() -> Node3D:
		var n := Node3D.new()
		for i in 22:
			Props._box(n, Vector3(0.035, 0.1, 0.012), Vector3(0, -0.06 - 0.085 * float(i), 0), steel).rotation.y = PI * 0.5 * float(i % 2)
		Props._box(n, Vector3(0.22, 0.26, 0.14), Vector3(0, -2.0, 0), yel)
		for i in 9:
			var a := -0.4 + 3.6 * float(i) / 8.0
			Props._cyl(n, 0.024, 0.075, Vector3(0.1 * cos(a), -2.27 - 0.1 * sin(a), 0), steel, Vector3(0, 0, a))
		return n, 1.0, false)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sway.append([hook, 0.035, 0.0])


## El patio: la puerta grande cerrada, el muelle de carga y las farolas.
func _yard(b: Build) -> void:
	var iron := Build.mat("oxido", Color(0.5, 0.5, 0.52), 0.8, 0.5, 0.6, 0.5)
	var con := Build.mat("hormigon", Color(0.6, 0.6, 0.58), 0.5, 0.0, 0.6, 0.6)
	# pasarela: pies, y el techo del paso a la nave
	for p: Vector2 in [Vector2(16.8, -8.8), Vector2(16.8, -4.6), Vector2(16.8, -0.2)]:
		b.box(Vector3(p.x - 0.07, 0, p.y - 0.07), Vector3(p.x + 0.07, 3.6, p.y + 0.07), { "*": iron }, "patio")
	# coronación de los muros, con pilastras
	for z in [-9.0, 9.0]:
		b.box(Vector3(14.2, 3.0, z - 0.22), Vector3(26.22, 3.12, z + 0.22), { "*": con }, "patio", false)
	b.box(Vector3(25.78, 3.0, -9.2), Vector3(26.22, 3.12, 9.2), { "*": con }, "patio", false)
	for z: float in [-7.2, -1.4, 1.4, 7.2]:
		b.box(Vector3(25.72, 0, z - 0.16), Vector3(26.0, 3.0, z + 0.16), { "*": con }, "patio", false)
	for p: Vector3 in [Vector3(17.6, 0, 6.8), Vector3(23.0, 0, -5.4)]:
		b.pipe(p, p + Vector3(0, 4.2, 0), 0.055, iron, "patio")
		b.pipe(p + Vector3(0, 4.2, 0), p + Vector3(0.0, 4.35, -0.7 * signf(p.z)), 0.04, iron, "patio")
	# raya de aparcar y sumidero
	var white := Build.mat("yeso", Color(0.75, 0.75, 0.7), 0.6, 0.0, 0.9)
	for z: float in [-0.9, 6.6]:
		b.box(Vector3(17.9, 0.0, z), Vector3(22.8, 0.006, z + 0.11), { "+y": white }, "patio", false)
	for i in 7:
		b.box(Vector3(19.6 + 0.09 * float(i), 0.0, -5.9), Vector3(19.65 + 0.09 * float(i), 0.012, -5.2), { "*": iron }, "patio", false)
	# el borde de la azotea
	for z in [-9.0, 9.0]:
		b.box(Vector3(-3.0, 8.75, z - 0.2), Vector3(14.2, 8.82, z + 0.2), { "*": con }, "azotea", false)


## La red de halconera sobre el patio y la azotea: por eso las rapaces también entran por los huecos.
func _nets(b: Build) -> void:
	var iron := Build.mat("oxido", Color(0.5, 0.5, 0.52), 0.8, 0.5, 0.6, 0.5)
	var y0 := M.floor_y(2)
	var roof := y0 + 3.2
	for x: float in [-2.8, 2.6, 8.2, 13.8]:
		for z: float in [-8.8, 8.8]:
			b.pipe(Vector3(x, y0, z), Vector3(x, roof, z), 0.035, iron, "azotea", 6)
		b.pipe(Vector3(x, roof, -8.8), Vector3(x, roof, 8.8), 0.02, iron, "azotea", 5)
	for z: float in [-8.8, 0.0, 8.8]:
		b.pipe(Vector3(-2.8, roof, z), Vector3(13.8, roof, z), 0.02, iron, "azotea", 5)
	for x: float in [18.0, 22.0, 25.9]:
		for z: float in [-8.9, 8.9]:
			b.pipe(Vector3(x, 3.0, z), Vector3(x, lerpf(6.9, 4.5, (x - 14.0) / 12.0), z), 0.03, iron, "patio", 6)
		b.pipe(Vector3(x, lerpf(6.9, 4.5, (x - 14.0) / 12.0), -8.9), Vector3(x, lerpf(6.9, 4.5, (x - 14.0) / 12.0), 8.9), 0.02, iron, "patio", 5)
	var m := ShaderMaterial.new()
	m.shader = NET
	var top := y0 + M.PARAPET
	_net(2, m, [Vector3(-3, roof, -9.0), Vector3(14.0, roof, -9.0), Vector3(14.0, roof, 9.0), Vector3(-3, roof, 9.0)], Vector2(16.8, 17.6))
	for z: float in [-9.0, 9.0]:
		_net(2, m, [Vector3(-3, top, z), Vector3(14.0, top, z), Vector3(14.0, roof, z), Vector3(-3, roof, z)], Vector2(16.8, 2.0))
	_net(2, m, [Vector3(14.0, top, -9.0), Vector3(14.0, top, 9.0), Vector3(14.0, roof, 9.0), Vector3(14.0, roof, -9.0)], Vector2(17.6, 2.0))
	_net(2, m, [Vector3(-2.9, top, -8.8), Vector3(-2.9, top, -1.1), Vector3(-2.9, roof, -1.1), Vector3(-2.9, roof, -8.8)], Vector2(7.7, 2.0))
	_net(0, m, [Vector3(14.2, 6.9, -8.9), Vector3(25.9, 4.5, -8.9), Vector3(25.9, 4.5, 8.9), Vector3(14.2, 6.9, 8.9)], Vector2(12.0, 17.8))
	for z: float in [-8.9, 8.9]:
		_net(0, m, [Vector3(14.2, 3.1, z), Vector3(25.9, 3.1, z), Vector3(25.9, 4.5, z), Vector3(14.2, 6.9, z)], Vector2(12.0, 2.4))
	_net(0, m, [Vector3(25.9, 3.1, -8.9), Vector3(25.9, 3.1, 8.9), Vector3(25.9, 4.5, 8.9), Vector3(25.9, 4.5, -8.9)], Vector2(17.8, 1.4))


func _net(f: int, m: Material, q: Array, size: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	var uv := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	st.set_normal(((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).normalized())
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[i])
		st.add_vertex(q[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.fl(f).add_child(mi)


## Bloques lejanos con alguna ventana encendida, y la luna.
func _city() -> void:
	var b := Build.new(null)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.035, 0.05)
	dark.roughness = 1.0
	var lit := Fit.paint(Color(1.0, 0.78, 0.42), 0.0, 1.0, 1.1)
	for i in 34:
		var a := TAU * (float(i) + 0.4 * sin(float(i) * 7.0)) / 34.0
		var r := 52.0 + 14.0 * fposmod(float(i) * 0.618, 1.0)
		var c := Vector3(6.0 + cos(a) * r, 0, sin(a) * r)
		var h := 7.0 + 13.0 * fposmod(float(i) * 0.377, 1.0)
		var w := 3.0 + 3.5 * fposmod(float(i) * 0.71, 1.0)
		b.box(c - Vector3(w, 0, w), c + Vector3(w, h, w), { "*": dark }, "ciudad", false)
		if i % 3 == 0:
			b.box(c + Vector3(-0.4, h, -0.4), c + Vector3(0.4, h + 3.0, 0.4), { "*": dark }, "ciudad", false)
		for k in 5:
			if (i * 5 + k * 3) % 4 == 0:
				var to := -Vector3(cos(a), 0, sin(a))
				var side := Vector3(-to.z, 0, to.x)
				var p := c + to * w * 1.45 + side * (float(k) - 2.0) * w * 0.35 + Vector3(0, h * (0.35 + 0.13 * float(k)), 0)
				b.box(p - Vector3(0.28, 0.4, 0.28), p + Vector3(0.28, 0.4, 0.28), { "*": lit }, "ciudad", false)
	b.flush(func(_c: String) -> Node3D: return world.fl(0))
	var moon := QuadMesh.new()
	moon.size = Vector2(7, 7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_fog = true
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.36, 0.4, 1.0])
	g.colors = PackedColorArray([Color(0.92, 0.95, 1.0, 1.0), Color(0.78, 0.84, 0.95, 1.0), Color(0.5, 0.62, 0.9, 0.22), Color(0.4, 0.5, 0.9, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = t
	moon.material = m
	var mi := Props._put(world, moon, Vector3(-33.0, 58.0, 40.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## El nombre de cada sala, pintado sobre la puerta que lleva a ella.
func _signs() -> void:
	for d: Dictionary in M.DOORS:
		if d.has("stairs"):
			continue
		var n := Vector3(1, 0, 0) if d.axis == "x" else Vector3(0, 0, 1)
		var p: Vector3 = (d.p as Vector3) + Vector3(0, M.DOOR_H + 0.3, 0)
		for s in [-1.0, 1.0]:
			var probe: Vector3 = d.p + n * 0.6 * s
			var here := ""
			for id: String in d.rooms:
				if M.in_rect(M.ROOMS[id].r, probe.x, probe.z):
					here = id
			var to: String = d.rooms[0] if here == d.rooms[1] else d.rooms[1]
			var l := Label3D.new()
			l.text = String(M.ROOMS[to].name).to_upper()
			l.font_size = 56
			l.pixel_size = 0.0028
			l.outline_size = 0
			l.modulate = Color(0.85, 0.8, 0.66, 0.85)
			l.shaded = true
			l.double_sided = false
			l.position = p + n * (M.WALL * 0.5 + 0.012) * s
			l.basis = Basis(Vector3.UP.cross(n * s), Vector3.UP, n * s)
			l.visibility_range_end = 16.0
			world.fl(M.floor_of((d.p as Vector3).y)).add_child(l)


# ════════ Calcas ════════

func _decal(room: String, cell: int, p: Vector3, n: Vector3, size: float, turn := 0.0, cols := 4, key := "") -> void:
	var k := room + key
	if not _q.has(k):
		_q[k] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
	var u := (Vector3.UP.cross(n) if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	u = u.rotated(n, turn)
	v = v.rotated(n, turn)
	var tall := 1.0 if cols == 4 else 1.5
	var rows := float(cols) if cols == 4 else 2.0
	var c0 := Vector2(float(cell % cols) / float(cols), float(cell / cols) / rows)
	var cs := Vector2(1.0 / float(cols), 1.0 / rows)
	for q in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
		_q[k][0].append(p + u * (q.x - 0.5) * size - v * (q.y - 0.5) * size * tall)
		_q[k][1].append(n)
		_q[k][2].append(c0 + Vector2(q.x, q.y) * cs)


## Carteles, señales, zarpazos junto a las ventanas y lo que hay tirado por el suelo.
func _wear() -> void:
	var off := M.WALL * 0.5 + 0.007
	for p: Array in POSTERS:
		var at: Vector3 = p[1]
		var n: Vector3 = p[2]
		_decal(_room(at + n * 0.5), p[0], at + n * (off + 0.004), n, 0.52, 0.03 * sin(at.x * 3.0 + at.z), 3, "|cartel")
	for s: Array in SIGNS:
		_decal(_room((s[1] as Vector3) + (s[2] as Vector3) * 0.5), s[0], (s[1] as Vector3) + (s[2] as Vector3) * (off + 0.004), s[2], s[3])
	for i in M.WINDOWS.size():
		var w: Dictionary = M.WINDOWS[i]
		var n: Vector3 = -(w.out as Vector3)
		var along := Vector3(absf(n.z), 0, absf(n.x))
		var p: Vector3 = (w.p as Vector3) + n * off
		_decal(w.room, i % 4, p + along * (1.35 if i % 2 == 0 else -1.35) + Vector3(0, 0.6 if M.ROOMS[w.room].has("low") else 1.0 + 0.6 * _r(i), 0), n, 0.55 + 0.4 * _r(i + 7), 0.5 * _r(i + 3))
		_decal(w.room, 7, (w.p as Vector3) + n * 0.9 + Vector3(0, 0.008, 0), Vector3.UP, 0.8, TAU * _r(i + 11))
	var k := 0
	for id: String in M.ROOMS:
		if M.ROOMS[id].has("rail"):
			continue
		var r: Array = M.ROOMS[id].r
		var f := int(M.ROOMS[id].f)
		var area := (float(r[1]) - float(r[0])) * (float(r[3]) - float(r[2]))
		var kinds: Array = { "palomar": [11, 10, 10, 11, 11], "azotea": [10, 6, 4, 6], "patio": [4, 4, 9, 6], "oficinas": [8, 9, 8, 8, 6], "radio": [8, 9, 6], "laboratorio": [9, 8, 7, 6],
			"nave": [4, 4, 6, 9], "forja": [5, 5, 4], "calderas": [5, 4, 6] }.get(id, [8, 4, 6, 7])
		for j in int(area / 9.0):
			k += 1
			var x := lerpf(float(r[0]) + 0.7, float(r[1]) - 0.7, _r(k * 3))
			var z := lerpf(float(r[2]) + 0.7, float(r[3]) - 0.7, _r(k * 3 + 1))
			if M.holes(f).any(func(h: Array) -> bool: return M.in_rect(h, x, z, 0.6)):
				continue
			var c: int = kinds[j % kinds.size()]
			var size: float = { 8: 0.36, 9: 0.36, 10: 0.24, 11: 1.0, 6: 1.5, 4: 1.3, 5: 1.6, 7: 0.9 }.get(c, 1.0)
			_decal(id, c, Vector3(x, M.floor_y(f) + 0.004 + 0.0006 * float(j % 9), z), Vector3.UP, size, TAU * _r(k * 3 + 2))
		# zarpazos y grietas sueltos por las paredes
		if not M.ROOMS[id].has("low"):
			for j in 5:
				k += 1
				var side := j % 4
				var at := Vector3.ZERO
				var n := Vector3.ZERO
				var u := lerpf(0.12, 0.88, _r(k * 5))
				match side:
					0:
						at = Vector3(float(r[0]) + off, 0, lerpf(r[2], r[3], u))
						n = Vector3.RIGHT
					1:
						at = Vector3(float(r[1]) - off, 0, lerpf(r[2], r[3], u))
						n = Vector3.LEFT
					2:
						at = Vector3(lerpf(r[0], r[1], u), 0, float(r[2]) + off)
						n = Vector3.BACK
					_:
						at = Vector3(lerpf(r[0], r[1], u), 0, float(r[3]) - off)
						n = Vector3.FORWARD
				at.y = M.floor_y(f) + lerpf(0.7, 1.7, _r(k * 5 + 1))
				if _free(at):
					_decal(id, [0, 6, 1, 2, 6][j], at, n, lerpf(0.6, 1.2, _r(k * 5 + 2)), 0.7 * _r(k * 5 + 3) - 0.3)
	for key: String in _q:
		_flush(key)
	_q.clear()


static func _r(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)


## Una pared sin puerta, ventana ni compra cerca.
func _free(p: Vector3) -> bool:
	for l: Array in [M.DOORS, M.WINDOWS]:
		for o: Dictionary in l:
			var q: Vector3 = o.p
			if absf(q.y - p.y) < 2.5 and Vector2(q.x - p.x, q.z - p.z).length() < 1.8:
				return false
	for i in M.BUYS.size():
		var q := M.buy_pos(i)
		if absf(q.y - p.y) < 2.5 and Vector2(q.x - p.x, q.z - p.z).length() < 1.5:
			return false
	return true


func _room(p: Vector3) -> String:
	for id: String in M.ROOMS:
		if int(M.ROOMS[id].f) == M.floor_of(p.y - 1.0) and M.in_rect(M.ROOMS[id].r, p.x, p.z):
			return id
	return "nave"


func _flush(key: String) -> void:
	var room := key.get_slice("|", 0)
	var poster := key.ends_with("cartel")
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _q[key][0]
	arr[Mesh.ARRAY_NORMAL] = _q[key][1]
	arr[Mesh.ARRAY_TEX_UV] = _q[key][2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, _sheet(poster))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.fl(int(M.ROOMS[room].f)).add_child(mi)


var _sheets := {}


func _sheet(poster: bool) -> StandardMaterial3D:
	if not _sheets.has(poster):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://app/siege/tex/carteles.jpg" if poster else "res://app/siege/tex/calcas.png")
		m.albedo_color = Color(0.82, 0.8, 0.76)
		m.roughness = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if not poster:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sheets[poster] = m
	return _sheets[poster]


# ════════ Lo que se mueve ════════

func _moving() -> void:
	var dark := Fit.paint(Color(0.1, 0.11, 0.12), 0.4, 0.6)
	# ventiladores de techo en las oficinas y en la galería, el del climatizador y el extractor de la forja
	for f: Array in [[Vector3(-7.0, 6.75, 2.0), 0.62, 2.2, 1], [Vector3(-8.0, 6.75, -5.6), 0.62, 1.7, 1], [Vector3(2.0, 8.77, 1.0), 0.38, 9.0, 2]]:
		var n := Node3D.new()
		n.position = f[0]
		world.fl(f[3]).add_child(n)
		var r: float = f[1]
		Props._put(n, Build.bake("aspas_%s" % r, func() -> Node3D:
			var q := Node3D.new()
			Props._cyl(q, 0.07, 0.08, Vector3.ZERO, dark)
			for i in 4:
				var a := TAU * float(i) / 4.0
				var mi := Props._box(q, Vector3(r, 0.012, 0.13), Vector3(cos(a), 0, sin(a)) * r * 0.55, dark)
				mi.rotation = Vector3(0.22, -a, 0)
			return q, 1.0, false)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if r > 0.5:
			Props._cyl(world.fl(f[3]), 0.015, 0.45, (f[0] as Vector3) + Vector3(0, 0.24, 0), dark)
		spin.append([n, Vector3.UP, f[2]])
	blink = OmniLight3D.new()
	blink.position = Vector3(12.6, 12.3, 7.8)
	blink.light_color = Color(1.0, 0.12, 0.08)
	blink.omni_range = 7.0
	world.fl(2).add_child(blink)
	var s := SphereMesh.new()
	s.radius = 0.08
	s.height = 0.16
	s.radial_segments = 10
	s.rings = 5
	s.material = Fit.paint(Color(1.0, 0.15, 0.1), 0.0, 0.4, 2.5)
	Props._put(blink, s)


func process(dt: float, t: float) -> void:
	for s: Array in spin:
		(s[0] as Node3D).rotate(s[1], float(s[2]) * dt)
	for s: Array in sway:
		(s[0] as Node3D).rotation = Vector3(sin(t * 0.9 + float(s[2])), 0, cos(t * 0.7 + float(s[2]))) * float(s[1])
	blink.visible = fposmod(t, 1.6) < 0.35
