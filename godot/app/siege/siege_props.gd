## Modo asedio · los muebles: los libres de app/siege/muebles y las máquinas del propio taller, cada uno en una malla.
extends RefCounted

const Build = preload("res://app/siege/siege_build.gd")
const MachineModel = preload("res://app/taller/mill3d/machine_model.gd")
const LatheMachine = preload("res://app/taller/lathe3d/machine.gd")
const DIR := "res://app/siege/muebles/%s.glb"


static func glb(n: String, scale := 1.0) -> Mesh:
	return Build.bake("%s@%s" % [n, scale], func() -> Node3D: return (load(DIR % n) as PackedScene).instantiate(), scale)


static func _put(parent: Node3D, m: Mesh, p := Vector3.ZERO, yaw := 0.0, tip := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = p
	mi.rotation = Vector3(tip.x, deg_to_rad(yaw), tip.z)
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, size: Vector3, p: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	b.material = m
	return _put(parent, b, p)


static func _cyl(parent: Node3D, r: float, h: float, p: Vector3, m: Material, tip := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 18
	c.rings = 1
	c.material = m
	return _put(parent, c, p, 0.0, tip)


static func _machine(file: String, parts: Array, paint: Color) -> Mesh:
	return Build.bake(file, func() -> Node3D:
		var root: Node3D = (load("res://app/taller/mill3d/%s.glb" % file) as PackedScene).instantiate()
		var mats := MachineModel.materials(paint, paint.lightened(0.5))
		for mi: MeshInstance3D in Build._meshes(root):
			for i in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(i)
				if src != null and mats.has(src.resource_name):
					mi.set_surface_override_material(i, mats[src.resource_name])
			if String(mi.name) in parts:
				mi.visible = false
		return root)


static func _lathe() -> Mesh:
	return Build.bake("torno", func() -> Node3D:
		var root := Node3D.new()
		LatheMachine.new().build(root)
		# sin el suelo pintado del taller, que aquí hay otro
		for mi: MeshInstance3D in Build._meshes(root):
			if mi.get_aabb().size.y < 0.02 and Build._to(mi, root).origin.y < 0.02:
				mi.visible = false
		return root)


## Construye el mueble m, centrado y con los pies en y = 0.
static func make(m: String) -> Node3D:
	var n := Node3D.new()
	n.name = m
	var rust := Build.mat("oxido", Color(0.8, 0.75, 0.7), 0.6, 0.4)
	match m:
		"cajas":
			_put(n, glb("caja_vieja", 1.25), Vector3(0, 0, 0.0), 8.0)
			_put(n, glb("caja_militar", 0.85), Vector3(0.0, 0.33, 0.0), -14.0)
			_put(n, glb("caja_municion"), Vector3(0.28, 0.73, 0.05), 60.0)
		"caja_militar":
			_put(n, glb("caja_militar", 1.0), Vector3.ZERO, 90.0)
			_put(n, glb("caja_municion", 1.2), Vector3(0.05, 0.47, 0.2), 25.0)
			_put(n, glb("granada", 0.95), Vector3(-0.05, 0.47, -0.25), 0.0, Vector3(0, 0, 0))
		"bidones":
			_put(n, glb("bidon"), Vector3(-0.3, 0, 0.06), 20.0)
			_put(n, glb("bidon"), Vector3(0.3, 0, -0.08), 140.0)
			_put(n, glb("neumatico"), Vector3(-0.28, 0.88, 0.06), 10.0)
		"bidon_fuego":
			_put(n, glb("bidon"), Vector3.ZERO)
		"estanteria":
			_put(n, glb("estanteria", 0.095))
			_put(n, glb("caja_municion", 1.2), Vector3(-0.25, 1.02, 0), 85.0)
			_put(n, glb("caja_municion", 1.2), Vector3(0.05, 1.02, 0.02), 95.0)
		"mesa":
			_put(n, glb("mesa", 0.92))
			_put(n, glb("tornillo", 0.8), Vector3(0.7, 0.73, 0.1), 0.0)
			_put(n, glb("herramientas", 0.7), Vector3(-0.45, 0.73, 0.0), 12.0)
		"radio":
			_put(n, glb("mesa", 0.92))
			_put(n, glb("radio", 1.5), Vector3(0.1, 0.73, 0.05), 180.0)
			_put(n, glb("silla"), Vector3(0.0, 0.0, 0.72), 160.0)
		"generador":
			_put(n, glb("generador", 1.15))
		"torno":
			_put(n, _lathe())
		"fresadora":
			_put(n, _machine("fresadora", [], Color("#3c5a4c")))
		"taladro":
			_put(n, _machine("taladro", [], Color("#33506e")))
		"caldera":
			_cyl(n, 0.78, 1.7, Vector3(0, 1.05, 0), rust)
			_cyl(n, 0.84, 0.07, Vector3(0, 0.25, 0), rust)
			_cyl(n, 0.84, 0.07, Vector3(0, 1.8, 0), rust)
			_cyl(n, 0.16, 1.5, Vector3(0.2, 2.5, -0.2), rust)
			_cyl(n, 0.26, 0.12, Vector3(0, 0.85, 0.77), rust, Vector3(PI * 0.5, 0, 0))
			_box(n, Vector3(1.5, 0.2, 1.3), Vector3(0, 0.1, 0), Build.mat("ladrillo", Color(0.7, 0.65, 0.6)))
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(0.1, 0.02, 0.0)
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.32, 0.06)
			glow.emission_energy_multiplier = 2.2
			_box(n, Vector3(0.24, 0.04, 0.02), Vector3(0, 0.86, 0.84), glow)
		"forja":
			var br := Build.mat("ladrillo", Color(0.62, 0.52, 0.48), 0.8)
			_box(n, Vector3(1.6, 0.75, 1.3), Vector3(0, 0.375, 0), br)
			_box(n, Vector3(1.6, 0.18, 0.15), Vector3(0, 0.84, -0.57), br)
			_box(n, Vector3(0.15, 0.18, 1.0), Vector3(-0.72, 0.84, 0.0), br)
			_box(n, Vector3(0.15, 0.18, 1.0), Vector3(0.72, 0.84, 0.0), br)
			_box(n, Vector3(1.5, 0.5, 1.1), Vector3(0, 2.05, -0.05), rust)
			_cyl(n, 0.22, 1.1, Vector3(0, 2.75, -0.05), rust)
			var coal := StandardMaterial3D.new()
			coal.albedo_color = Color(0.05, 0.03, 0.03)
			coal.emission_enabled = true
			coal.emission = Color.BLACK
			coal.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			coal.emission_texture = _embers()
			coal.emission_energy_multiplier = 1.5
			coal.uv1_triplanar = true
			coal.uv1_scale = Vector3(1.4, 1.4, 1.4)
			_box(n, Vector3(1.25, 0.06, 0.95), Vector3(0, 0.79, 0.02), coal)
		"yunque":
			var iron := StandardMaterial3D.new()
			iron.albedo_color = Color(0.2, 0.2, 0.22)
			iron.metallic = 0.9
			iron.roughness = 0.38
			_cyl(n, 0.27, 0.5, Vector3(0, 0.25, 0), Build.mat("pino", Color(0.55, 0.45, 0.38), 1.2))
			_box(n, Vector3(0.36, 0.08, 0.24), Vector3(0, 0.54, 0), iron)
			_box(n, Vector3(0.2, 0.12, 0.13), Vector3(0, 0.63, 0), iron)
			_box(n, Vector3(0.46, 0.11, 0.17), Vector3(0, 0.74, 0), iron)
			_cyl(n, 0.055, 0.24, Vector3(0.33, 0.75, 0), iron, Vector3(0, 0, PI * 0.5))
	return n


## Las brasas: carbones negros con las juntas al rojo.
static func _embers() -> NoiseTexture2D:
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_CELLULAR
	f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	f.frequency = 0.055
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.16, 0.4, 0.75])
	g.colors = PackedColorArray([Color(1.0, 0.72, 0.25), Color(1.0, 0.3, 0.04), Color(0.28, 0.04, 0.01), Color(0.02, 0.005, 0.0)])
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = f
	t.color_ramp = g
	return t
