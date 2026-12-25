## Modo asedio · lo que cae de una barricada, con el motor de físicas: cada trozo es un cuerpo rígido con el peso de su
## material (densidad × volumen), su rebote y su rozamiento. Un tablón cortado se parte por donde más hondo lo han abierto; uno
## con los anclajes flojos se desprende entero; lo frágil estalla en esquirlas alrededor de las perforaciones. Los trozos
## llevan el mismo sombreador que el tablón, así que conservan sus zarpazos.
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const LIFE := [5.0, 9.0, 16.0]
const MOST := [12, 26, 48]
const SHARDS := [6, 11, 17]
## Rebote y rozamiento de cada familia (juego, sobre valores típicos).
const FEEL := { "madera": [0.18, 0.7], "plastico": [0.42, 0.45], "metal": [0.25, 0.4], "vidrio": [0.12, 0.35], "piedra": [0.15, 0.55] }

var quality := 2
var clack := Callable()  # (id del material, punto, fuerza): el ruido al caer
var _live: Array = []  # [cuerpo, segundos]
var _bits := {}
var _feel := {}


## Recorta un polígono convexo por la recta que pasa por o con normal n (se queda con el lado de atrás).
static func _clip(poly: PackedVector2Array, o: Vector2, n: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := (a - o).dot(n)
		var db := (b - o).dot(n)
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


## Esquirlas: celdas de Voronoi con las semillas apretadas alrededor de los golpes.
static func shatter(half: Vector2, hits: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var seeds: PackedVector2Array = []
	for i in n:
		var p := Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
		if not hits.is_empty() and i % 3 != 0:
			var h: Vector2 = hits[i % hits.size()]
			p = h + Vector2.from_angle(rng.randf() * TAU) * absf(rng.randfn(0.0, 0.16))
			p = p.clamp(-half * 0.98, half * 0.98)
		seeds.append(p)
	var out: Array = []
	for i in n:
		var poly := PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
		for j in n:
			if j != i and seeds[i] != seeds[j]:
				poly = _clip(poly, (seeds[i] + seeds[j]) * 0.5, seeds[j] - seeds[i])
		if poly.size() >= 3 and area(poly) > 1.5e-4:
			out.append(poly)
	return out


## Parte el tablón a lo ancho por cada x de cuts, con el borde dentado: tooth, lo que sobresalen los dientes (m).
static func snap(half: Vector2, cuts: Array, tooth: float, rng: RandomNumberGenerator) -> Array:
	cuts.sort()
	var lines: Array = []
	for x: float in cuts:
		var l: PackedVector2Array = []
		for i in 10:
			var y := lerpf(-half.y, half.y, float(i) / 9.0)
			l.append(Vector2(clampf(x + rng.randf_range(-tooth, tooth) * (1.0 if i % 2 else 0.45), -half.x * 0.97, half.x * 0.97), y))
		lines.append(l)
	var out: Array = []
	for i in lines.size() + 1:
		var poly: PackedVector2Array = []
		if i == 0:
			poly.append_array([Vector2(-half.x, half.y), Vector2(-half.x, -half.y)])
		else:
			var l: PackedVector2Array = lines[i - 1].duplicate()
			l.reverse()
			poly.append_array(l)
		if i == lines.size():
			poly.append_array([Vector2(half.x, -half.y), Vector2(half.x, half.y)])
		else:
			poly.append_array(lines[i])
		out.append(poly)
	return out


static func area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) * 0.5


static func center(p: PackedVector2Array) -> Vector2:
	var s := 0.0
	var c := Vector2.ZERO
	for i in p.size():
		var q := p[(i + 1) % p.size()]
		var k := p[i].cross(q)
		s += k
		c += (p[i] + q) * k
	return c / (3.0 * s) if absf(s) > 1e-9 else p[0]


## La malla de un trozo: el polígono con su grosor. Las caras de la rotura van con COLOR negro, para el sombreador.
static func slab(p: PackedVector2Array, half: Vector3) -> ArrayMesh:
	var tri := Geometry2D.triangulate_polygon(p)
	if tri.is_empty():
		return null
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var c: PackedColorArray = []
	for side in [1.0, -1.0]:
		for i in range(0, tri.size(), 3):
			var t := [p[tri[i]], p[tri[i + 1]], p[tri[i + 2]]]
			# hacia fuera en las dos caras
			if ((t[1] as Vector2) - t[0]).cross((t[2] as Vector2) - t[0]) * side > 0.0:
				t.reverse()
			for q: Vector2 in t:
				v.append(Vector3(q.x, q.y, half.z * side))
				n.append(Vector3(0, 0, side))
				c.append(Color.WHITE)
	var mid := center(p)
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var out := (b - a).orthogonal().normalized()
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		var rim := (absf(absf(a.x) - half.x) < 1e-3 and absf(a.x - b.x) < 1e-3) or (absf(absf(a.y) - half.y) < 1e-3 and absf(a.y - b.y) < 1e-3)
		for q: Vector3 in [Vector3(a.x, a.y, half.z), Vector3(b.x, b.y, half.z), Vector3(b.x, b.y, -half.z), Vector3(a.x, a.y, half.z), Vector3(b.x, b.y, -half.z), Vector3(a.x, a.y, -half.z)]:
			v.append(q)
			n.append(Vector3(out.x, out.y, 0))
			c.append(Color.WHITE if rim else Color.BLACK)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Un tablón que cae. at: dónde estaba (global); half: medio tamaño; was: su estado (mat, marks); how: «partido»,
## «arrancado» o «estallado»; to: hacia dónde lo empuja el golpe; punch: con cuánta fuerza (m/s).
func drop(at: Transform3D, half: Vector3, was: Dictionary, how: String, mat: ShaderMaterial, to: Vector3, punch: float) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(at.origin.x * 731.0 + at.origin.y * 97.0 + at.origin.z * 13.0)) + int(was.mat) * 7 + 1
	var bd := D.board(int(was.mat))
	var flat := Vector2(half.x, half.y)
	var hits: Array = []
	var marks: Array = (was.get("marks", []) as Array).duplicate()
	marks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.um) > float(b.um))
	for m: Dictionary in marks.slice(0, 5):
		hits.append(Vector2(float(m.x) * half.x * 0.84, float(m.y) * half.y * 1.4))
	var polys: Array = []
	match how:
		"estallado":
			polys = shatter(flat, hits, int(SHARDS[quality]) if bd.grit == "vidrio" else int(SHARDS[quality]) * 2 / 3, rng)
		"partido":
			var cuts: Array = []
			for h: Vector2 in hits:
				if cuts.size() < 2 and not cuts.any(func(x: float) -> bool: return absf(x - h.x) < 0.35):
					cuts.append(h.x)
			if cuts.is_empty():
				cuts.append(rng.randf_range(-0.4, 0.4))
			polys = snap(flat, cuts, { "madera": 0.085, "plastico": 0.03 }.get(bd.grit, 0.016), rng)
		_:
			polys = snap(flat, [], 0.0, rng)
	var own: ShaderMaterial = mat.duplicate()
	own.set_shader_parameter("piece", true)
	for p: PackedVector2Array in polys:
		var mesh := slab(p, half)
		if mesh == null:
			continue
		var c := center(p)
		var body := _body(bd, area(p) * half.z * 2.0)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = own
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		var pts: PackedVector3Array = []
		for q: Vector2 in Geometry2D.convex_hull(p):
			pts.append(Vector3(q.x, q.y, half.z))
			pts.append(Vector3(q.x, q.y, -half.z))
		hull.points = pts
		cs.shape = hull
		body.add_child(cs)
		body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		body.center_of_mass = Vector3(c.x, c.y, 0)
		add_child(body)
		body.global_transform = at
		var away := (at.basis * Vector3(c.x, c.y, 0)).normalized()
		var wild := 1.0 if how == "estallado" else 0.35
		body.linear_velocity = to * punch * rng.randf_range(0.6, 1.2) + away * wild * rng.randf_range(0.3, 1.4) + Vector3.UP * rng.randf_range(0.2, 1.2)
		body.angular_velocity = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * (6.0 if how == "estallado" else 2.2)
	return polys.size()


## Una astilla, viruta, esquirla o clavo que salta de un golpe hondo.
func chip(id: String, p: Vector3, v: Vector3) -> void:
	if quality == 0:
		return
	var bd: Dictionary = {}
	for b: Dictionary in D.BOARDS:
		if b.id == id:
			bd = b
	if id == "clavo":
		bd = { "id": "clavo", "grit": "metal", "dens": 7850.0 }
	var body := _body(bd, 2.0e-5)
	var mi := MeshInstance3D.new()
	mi.mesh = _bit(bd)
	mi.scale = Vector3.ONE * randf_range(0.7, 1.4)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.08, 0.02, 0.02) if bd.grit != "vidrio" else Vector3(0.05, 0.03, 0.02)
	cs.shape = box
	body.add_child(cs)
	add_child(body)
	body.global_position = p
	body.rotation = Vector3(randf(), randf(), randf()) * TAU
	body.linear_velocity = v
	body.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 14.0


## La forma del trocito según cómo se corta cada material: astilla, viruta rizada, copo o esquirla.
func _bit(bd: Dictionary) -> Mesh:
	if _bits.has(bd.id):
		return _bits[bd.id]
	var m := StandardMaterial3D.new()
	m.albedo_color = { "pino": Color("#dcb67e"), "roble": Color("#9a6c41"), "abs": Color("#c9d3da"), "chapa": Color("#b9c0c8"), "cobre": Color("#f0a07c"), "aluminio": Color("#e3e8ee"),
		"inox": Color("#c4cad2"), "vidrio": Color(0.75, 0.95, 0.9, 0.6), "cuarzo": Color("#eee6da"), "zafiro": Color("#4f7ff0"), "diamante": Color("#f2f8ff"), "clavo": Color("#6a6660") }[bd.id]
	m.metallic = 0.9 if bd.grit == "metal" else 0.0
	m.roughness = 0.25 if bd.grit in ["metal", "vidrio", "piedra"] else 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if m.albedo_color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var out: Mesh
	if bd.id == "clavo":
		var c := CylinderMesh.new()
		c.top_radius = 0.007
		c.bottom_radius = 0.002
		c.height = 0.07
		c.radial_segments = 6
		out = c
	elif bd.grit == "metal":
		# viruta: una cinta enrollada en espiral
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 25:
			var a := float(i) * 0.75
			var r := 0.006 + 0.0006 * float(i)
			for s in [0.0, 0.006]:
				st.set_normal(Vector3(0, cos(a), sin(a)))
				st.add_vertex(Vector3(0.0036 * float(i) - 0.045 + float(s), cos(a) * r, sin(a) * r))
		out = st.commit()
	else:
		var pr := PrismMesh.new()
		pr.size = { "madera": Vector3(0.012, 0.13, 0.006), "plastico": Vector3(0.03, 0.045, 0.003) }.get(bd.grit, Vector3(0.028, 0.035, 0.012))
		out = pr
	out.surface_set_material(0, m)
	_bits[bd.id] = out
	return out


func _body(bd: Dictionary, volume: float) -> RigidBody3D:
	while _live.size() >= int(MOST[quality]):
		(_live.pop_front()[0] as Node).queue_free()
	var b := RigidBody3D.new()
	b.collision_layer = 8  # nadie choca con los trozos: ni las balas ni el soldado
	b.collision_mask = 1
	b.mass = clampf(float(bd.dens) * volume, 0.05, 80.0)
	if not _feel.has(bd.grit):
		var pm := PhysicsMaterial.new()
		pm.bounce = FEEL[bd.grit][0]
		pm.friction = FEEL[bd.grit][1]
		_feel[bd.grit] = pm
	b.physics_material_override = _feel[bd.grit]
	b.angular_damp = 0.6
	if clack.is_valid():
		b.contact_monitor = true
		b.max_contacts_reported = 1
		b.body_entered.connect(_hit.bind(b, String(bd.id)))
	_live.append([b, float(LIFE[quality]) * randf_range(0.8, 1.2)])
	return b


func _hit(_other: Node, b: RigidBody3D, id: String) -> void:
	var v := b.linear_velocity.length()
	if v > 0.9 and b.get_meta("clacks", 0) < 2:
		b.set_meta("clacks", int(b.get_meta("clacks", 0)) + 1)
		clack.call(id, b.global_position, clampf(v / 5.0, 0.1, 1.0) * clampf(b.mass / 3.0, 0.15, 1.0))


func _physics_process(dt: float) -> void:
	for i in range(_live.size() - 1, -1, -1):
		var q: Array = _live[i]
		q[1] = float(q[1]) - dt
		if float(q[1]) < 0.0:
			(q[0] as Node).queue_free()
			_live.remove_at(i)
		elif float(q[1]) < 0.6:
			# se va haciendo pequeño: sin desaparecer de golpe
			var b: RigidBody3D = q[0]
			b.freeze = true
			for c in b.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).scale = Vector3.ONE * maxf(float(q[1]) / 0.6, 0.01)


func count() -> int:
	return _live.size()


func clear() -> void:
	for q: Array in _live:
		(q[0] as Node).queue_free()
	_live.clear()
