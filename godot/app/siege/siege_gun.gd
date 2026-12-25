## Modo asedio · las armas: su modelo (app/siege/armas), los materiales de las que vienen sin textura y dónde tienen la boca,
## la mira y la mano izquierda. El cañón mira a −z y la empuñadura está en el origen.
extends RefCounted

const Fit = preload("res://app/siege/siege_fittings.gd")
const Props = preload("res://app/siege/siege_props.gd")
const DIR := "res://app/siege/armas/%s.glb"

## muzzle: la boca. eye: por dónde se apunta (alto de las miras). left: la mano izquierda (en la empuñadura si es una pistola).
const INFO := {
	"colt": { "muzzle": Vector3(0, 0.079, -0.197), "eye": 0.098, "left": Vector3(-0.012, -0.022, -0.012), "two": true, "box": [-0.197, 0.042] },
	"revolver": { "muzzle": Vector3(0, 0.066, -0.163), "eye": 0.088, "left": Vector3(-0.012, -0.018, -0.008), "two": true, "box": [-0.163, 0.024] },
	"recortada": { "muzzle": Vector3(0, 0.055, -0.53), "eye": 0.089, "left": Vector3(0, 0.0, -0.27), "box": [-0.53, 0.082] },
	"cerrojo": { "muzzle": Vector3(0, 0.063, -0.941), "eye": 0.107, "left": Vector3(0, 0.0, -0.36), "box": [-0.941, 0.29] },
	"subfusil": { "muzzle": Vector3(0, 0.046, -0.557), "eye": 0.089, "left": Vector3(0, 0.012, -0.33), "box": [-0.557, 0.204] },
	"bombeo": { "muzzle": Vector3(0, 0.066, -0.804), "eye": 0.087, "left": Vector3(0, 0.022, -0.36), "box": [-0.804, 0.243] },
	"lanzadiscos": { "muzzle": Vector3(0, 0.055, -0.46), "eye": 0.135, "left": Vector3(0, 0.0, -0.27), "box": [-0.46, 0.2] },
	"asalto": { "muzzle": Vector3(0, 0.075, -0.602), "eye": 0.137, "left": Vector3(0, 0.03, -0.31), "box": [-0.602, 0.272] },
}

## La madera de estos dos originales es casi blanca y casi naranja: barniz de nogal.
const TINT := { "recortada": Color(0.62, 0.46, 0.36), "asalto": Color(0.52, 0.52, 0.56) }

static var _mats := {}


static func length(id: String) -> float:
	var b: Array = INFO[id].box
	return float(b[1]) - float(b[0])


static func center_z(id: String) -> float:
	var b: Array = INFO[id].box
	return -(float(b[1]) + float(b[0])) * 0.5


static func _plain(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	if key == "madera":
		m.albedo_texture = load("res://app/siege/tex/roble_c.jpg")
		m.albedo_color = Color(0.46, 0.42, 0.42)
		m.roughness = 0.5
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(5, 1.2, 5)
	else:
		m.albedo_color = Color(0.2, 0.205, 0.22)
		m.metallic = 0.45
		m.roughness = 0.42
	_mats[key] = m
	return m


## El modelo listo: los nodos «arma», «corredera», «cargador», «martillo», «gatillo» (los que tenga).
static func make(id: String) -> Node3D:
	if id == "lanzadiscos":
		return _disc_gun()
	var n: Node3D = (load(DIR % id) as PackedScene).instantiate()
	n.name = id
	if id == "subfusil":
		# el cargador del modelo viene suelto, a un palmo: a su sitio
		part(n, "cargador").position.x += 0.1
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s)
			var tex := src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null
			if TINT.has(id) and tex:
				var c: BaseMaterial3D = src.duplicate()
				c.albedo_color = TINT[id]
				m.set_surface_override_material(s, c)
			if not tex:
				m.set_surface_override_material(s, _plain("madera" if src != null and src.resource_name.strip_edges().begins_with("Wood") else "metal"))
	return n


## El lanzadiscos: una radial destripada. Motor atrás, tambor de discos debajo, dos carriles y el disco listo entre ellos.
static func _disc_gun() -> Node3D:
	var n := Node3D.new()
	n.name = "lanzadiscos"
	var body := Node3D.new()
	body.name = "arma"
	n.add_child(body)
	var green := Fit.paint(Color("#1c5f55"), 0.1, 0.5)
	var iron := Fit.paint(Color("#232529"), 0.15, 0.62)
	var steel := Fit.paint(Color("#8f969e"), 0.6, 0.42)
	var yellow := Fit.paint(Color("#c9971a"), 0.05, 0.55)
	# empuñadura, carcasa de radial y motor con sus aletas
	Props._box(body, Vector3(0.032, 0.11, 0.046), Vector3(0, -0.05, 0.02), iron).rotation.x = -0.25
	Props._cyl(body, 0.034, 0.2, Vector3(0, 0.042, 0.01), green, Vector3(PI * 0.5, 0, 0))
	Props._box(body, Vector3(0.05, 0.05, 0.13), Vector3(0, 0.03, -0.02), green)
	Props._cyl(body, 0.039, 0.05, Vector3(0, 0.046, 0.125), green, Vector3(PI * 0.5, 0, 0))
	Props._cyl(body, 0.034, 0.05, Vector3(0, 0.046, 0.165), iron, Vector3(PI * 0.5, 0, 0))
	for i in 10:
		var a := TAU * float(i) / 10.0
		Props._box(body, Vector3(0.004, 0.01, 0.045), Vector3(cos(a) * 0.036, 0.046 + sin(a) * 0.036, 0.165), iron).rotation.z = a - PI * 0.5
	Props._cyl(body, 0.012, 0.02, Vector3(0.03, 0.075, 0.06), Fit.paint(Color("#c8322a"), 0.0, 0.4, 0.4))
	Props._box(body, Vector3(0.052, 0.012, 0.07), Vector3(0, 0.077, -0.03), iron)
	# carriles con su refuerzo y la mira
	for x: float in [-1.0, 1.0]:
		Props._box(body, Vector3(0.007, 0.02, 0.36), Vector3(0.066 * x, 0.058, -0.27), steel)
		Props._box(body, Vector3(0.03, 0.014, 0.05), Vector3(0.05 * x, 0.03, -0.12), iron)
	Props._box(body, Vector3(0.15, 0.012, 0.02), Vector3(0, 0.034, -0.43), yellow)
	Props._box(body, Vector3(0.15, 0.012, 0.02), Vector3(0, 0.034, -0.3), yellow)
	Props._box(body, Vector3(0.05, 0.03, 0.12), Vector3(0, 0.0, -0.25), iron)
	Props._box(body, Vector3(0.006, 0.022, 0.006), Vector3(0, 0.128, -0.43), yellow)
	Props._box(body, Vector3(0.004, 0.07, 0.004), Vector3(0, 0.085, -0.43), iron)
	for x: float in [-1.0, 1.0]:
		Props._box(body, Vector3(0.006, 0.024, 0.008), Vector3(0.011 * x, 0.124, 0.03), iron)
	Props._box(body, Vector3(0.028, 0.03, 0.02), Vector3(0, 0.098, 0.03), iron)
	# el tambor
	var mag := Node3D.new()
	mag.name = "cargador"
	n.add_child(mag)
	Props._cyl(mag, 0.066, 0.05, Vector3(0, -0.025, -0.115), iron)
	Props._cyl(mag, 0.068, 0.006, Vector3(0, -0.02, -0.115), yellow)
	# el disco en los carriles
	var disc := Node3D.new()
	disc.name = "corredera"
	n.add_child(disc)
	Props._put(disc, disc_mesh(), Vector3(0, 0.058, -0.2))
	var trig := Node3D.new()
	trig.name = "gatillo"
	n.add_child(trig)
	Props._box(trig, Vector3(0.007, 0.028, 0.008), Vector3(0, -0.008, -0.022), steel)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Un disco de corte: abrasivo marrón, etiqueta y agujero de acero.
static func disc_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in [[0.0, 0.011, Color("#c8ccd2")], [0.011, 0.034, Color("#c23b2e")], [0.034, 0.058, Color("#5b3f30")]]:
		for i in 28:
			var a := TAU * float(i) / 28.0
			var b := TAU * float(i + 1) / 28.0
			var p := [Vector3(cos(a), 0, sin(a)) * float(ring[0]), Vector3(cos(b), 0, sin(b)) * float(ring[0]), Vector3(cos(b), 0, sin(b)) * float(ring[1]), Vector3(cos(a), 0, sin(a)) * float(ring[1])]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color((ring[2] as Color).srgb_to_linear())
				st.set_normal(Vector3.UP)
				st.add_vertex(p[k])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	st.set_material(m)
	return st.commit()


static func part(gun: Node3D, n: String) -> Node3D:
	return gun.find_child(n, true, false) as Node3D


static func clear_cache() -> void:
	_mats.clear()
