## Modo asedio · la obra: cajas con textura por los ejes del mundo, juntas por sala y material para gastar pocas llamadas de
## dibujo, con su colisión. También junta un mueble entero (cualquier escena) en una sola malla.
extends RefCounted

const SHADER = preload("res://app/siege/siege_wall.gdshader")

static var _mats := {}
static var _baked := {}

var _st := {}  # «trozo|material» → SurfaceTool
var _n := {}
var body: StaticBody3D


func _init(solid: StaticBody3D) -> void:
	body = solid


## Un material de obra. id: textura; tint y scale a gusto.
static func mat(id: String, tint := Color.WHITE, scale := 0.45, metal := 0.0, grime := 0.5, wet := 0.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s|%s" % [id, tint.to_html(), scale, metal, wet]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("tex_c", load("res://app/siege/tex/%s_c.jpg" % id))
		m.set_shader_parameter("tex_n", load("res://app/siege/tex/%s_n.jpg" % id))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("scale", scale)
		m.set_shader_parameter("metal", metal)
		m.set_shader_parameter("grime", grime)
		m.set_shader_parameter("wet", wet)
		_mats[key] = m
	return _mats[key]


## Una caja de a a b. faces: material por cara («+x», «-x», «+y», «-y», «+z», «-z») o uno para todas («*»); las que falten no
## se dibujan. chunk: el trozo (la sala) al que se junta cada cara; puede ser un diccionario por cara.
func box(a: Vector3, b: Vector3, faces: Dictionary, chunk: Variant, solid := true) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	if (hi - lo).x < 0.001 or (hi - lo).y < 0.001 or (hi - lo).z < 0.001:
		return
	var q := {
		"+x": [Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3.RIGHT],
		"-x": [Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3.LEFT],
		"+y": [Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3.UP],
		"-y": [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3.DOWN],
		"+z": [Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.BACK],
		"-z": [Vector3(hi.x, lo.y, lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3.FORWARD],
	}
	for f: String in q:
		var m: Variant = faces.get(f, faces.get("*"))
		if m == null:
			continue
		var c: String = chunk if chunk is String else String((chunk as Dictionary).get(f, (chunk as Dictionary).get("*", "")))
		quad(q[f], m, c)
	if solid:
		collide(lo, hi)


func _tool(m: Material, chunk: String) -> SurfaceTool:
	var key := "%s|%d" % [chunk, m.get_instance_id()]
	if not _st.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(m)
		_st[key] = st
	return _st[key]


## Un tubo de a a b, sin tapas.
func pipe(a: Vector3, b: Vector3, r: float, m: Material, chunk: String, sides := 8) -> void:
	var s := _tool(m, chunk)
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for i in sides:
		var n0 := u * cos(TAU * float(i) / float(sides)) + v * sin(TAU * float(i) / float(sides))
		var n1 := u * cos(TAU * float(i + 1) / float(sides)) + v * sin(TAU * float(i + 1) / float(sides))
		for q in [[a, n0], [b, n1], [b, n0], [a, n0], [a, n1], [b, n1]]:
			s.set_normal(q[1])
			s.add_vertex((q[0] as Vector3) + (q[1] as Vector3) * r)


## Un tubo por una lista de puntos, con un codo en cada esquina.
func run(pts: Array, r: float, m: Material, chunk: String) -> void:
	for i in pts.size() - 1:
		pipe(pts[i], pts[i + 1], r, m, chunk)
		if i > 0:
			var c: Vector3 = pts[i]
			box(c - Vector3.ONE * r * 1.35, c + Vector3.ONE * r * 1.35, { "*": m }, chunk, false)


## Un cable que cuelga de a a b.
func cable(a: Vector3, b: Vector3, sag: float, m: Material, chunk: String) -> void:
	var last := a
	for i in range(1, 9):
		var t := float(i) / 8.0
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		pipe(last, p, 0.011, m, chunk, 4)
		last = p


func quad(q: Array, m: Material, chunk: String) -> void:
	var s := _tool(m, chunk)
	for i in [0, 2, 1, 0, 3, 2]:
		s.set_normal(q[4])
		s.add_vertex(q[i])


func collide(lo: Vector3, hi: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = hi - lo
	cs.shape = sh
	cs.position = (lo + hi) * 0.5
	body.add_child(cs)
	return cs


## Cuelga las mallas juntas: una por trozo, con una superficie por material. where: trozo → de quién cuelga.
func flush(where: Callable) -> void:
	var by := {}
	for key: String in _st:
		var chunk := key.get_slice("|", 0)
		if not by.has(chunk):
			by[chunk] = ArrayMesh.new()
		var st: SurfaceTool = _st[key]
		st.index()
		st.commit(by[chunk])
	for chunk: String in by:
		var mi := MeshInstance3D.new()
		mi.name = "Obra_" + chunk
		mi.mesh = by[chunk]
		(where.call(chunk) as Node3D).add_child(mi)
	_st.clear()


## Un mueble en una sola malla (una superficie por material), con los pies en el suelo y centrado. key: para no repetirlo.
static func bake(key: String, make: Callable, scale := 1.0, ground := true) -> Mesh:
	if _baked.has(key):
		return _baked[key]
	var root: Node3D = make.call()
	var sts := {}
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in _meshes(root):
		var x := Transform3D(Basis.from_scale(Vector3.ONE * scale)) * _to(mi, root)
		var b := x * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) if mi.is_inside_tree() else _material(mi, s)
			var id := m.get_instance_id() if m != null else 0
			if not sts.has(id):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.set_material(m)
				sts[id] = st
			(sts[id] as SurfaceTool).append_from(mi.mesh, s, x)
	var off := Vector3(box.get_center().x, box.position.y if ground else 0.0, box.get_center().z)
	var out := ArrayMesh.new()
	for id: int in sts:
		var tmp := (sts[id] as SurfaceTool).commit()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(tmp.surface_get_material(0))
		st.append_from(tmp, 0, Transform3D(Basis.IDENTITY, -off))
		st.commit(out)
	root.free()
	_baked[key] = out
	return out


## Junta en una sola malla todo lo que cuelga de root y ya no se va a mover (menos lo de keep).
static func merge(root: Node3D, keep: Array = []) -> void:
	var sts := {}
	var old: Array = []
	for mi: MeshInstance3D in _meshes(root):
		if keep.any(func(k: Node) -> bool: return k == mi or k.is_ancestor_of(mi)):
			continue
		old.append(mi)
		for i in mi.mesh.get_surface_count():
			var m := _material(mi, i)
			var id := m.get_instance_id() if m != null else 0
			if not sts.has(id):
				sts[id] = SurfaceTool.new()
				(sts[id] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
				(sts[id] as SurfaceTool).set_material(m)
			(sts[id] as SurfaceTool).append_from(mi.mesh, i, _to(mi, root))
	var out := ArrayMesh.new()
	for id: int in sts:
		(sts[id] as SurfaceTool).commit(out)
	for mi: MeshInstance3D in old:
		mi.mesh = null
		if mi.get_child_count() == 0:
			mi.free()
	if out.get_surface_count() > 0:
		var one := MeshInstance3D.new()
		one.mesh = out
		root.add_child(one)


static func _material(mi: MeshInstance3D, s: int) -> Material:
	if mi.material_override != null:
		return mi.material_override
	var o := mi.get_surface_override_material(s)
	return o if o != null else mi.mesh.surface_get_material(s)


static func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
		out.append(n)
	for c in n.get_children():
		if not (c is Node3D) or (c as Node3D).visible:
			out.append_array(_meshes(c))
	return out


static func _to(n: Node3D, root: Node) -> Transform3D:
	var x := n.transform
	var p := n.get_parent()
	while p != null and p != root and p is Node3D:
		x = (p as Node3D).transform * x
		p = p.get_parent()
	return x


static func clear_cache() -> void:
	_mats.clear()
	_baked.clear()
