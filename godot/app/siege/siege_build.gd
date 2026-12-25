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
static func mat(id: String, tint := Color.WHITE, scale := 0.45, metal := 0.0, grime := 0.5) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [id, tint.to_html(), scale, metal]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("tex_c", load("res://app/siege/tex/%s_c.jpg" % id))
		m.set_shader_parameter("tex_n", load("res://app/siege/tex/%s_n.jpg" % id))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("scale", scale)
		m.set_shader_parameter("metal", metal)
		m.set_shader_parameter("grime", grime)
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


func quad(q: Array, m: Material, chunk: String) -> void:
	var key := "%s|%d" % [chunk, m.get_instance_id()]
	if not _st.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(m)
		_st[key] = st
	var s: SurfaceTool = _st[key]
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


## Cuelga las mallas juntas de parent: una por trozo, con una superficie por material.
func flush(parent: Node3D) -> void:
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
		parent.add_child(mi)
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
