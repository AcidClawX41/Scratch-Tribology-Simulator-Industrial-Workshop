## Modo asedio · las armas: su modelo (app/siege/armas), los materiales de las que vienen sin textura y dónde tienen la boca,
## la mira y la mano izquierda. El cañón mira a −z y la empuñadura está en el origen.
extends RefCounted

const DIR := "res://app/siege/armas/%s.glb"

## muzzle: la boca. eye: por dónde se apunta (alto de las miras). left: la mano izquierda (en la empuñadura si es una pistola).
const INFO := {
	"colt": { "muzzle": Vector3(0, 0.079, -0.197), "eye": 0.098, "left": Vector3(-0.012, -0.022, -0.012), "two": true, "box": [-0.197, 0.042] },
	"revolver": { "muzzle": Vector3(0, 0.066, -0.163), "eye": 0.088, "left": Vector3(-0.012, -0.018, -0.008), "two": true, "box": [-0.163, 0.024] },
	"recortada": { "muzzle": Vector3(0, 0.055, -0.53), "eye": 0.089, "left": Vector3(0, 0.0, -0.27), "box": [-0.53, 0.082] },
	"cerrojo": { "muzzle": Vector3(0, 0.063, -0.941), "eye": 0.107, "left": Vector3(0, 0.0, -0.36), "box": [-0.941, 0.29] },
	"subfusil": { "muzzle": Vector3(0, 0.046, -0.557), "eye": 0.089, "left": Vector3(0, 0.012, -0.33), "box": [-0.557, 0.204] },
	"bombeo": { "muzzle": Vector3(0, 0.066, -0.804), "eye": 0.087, "left": Vector3(0, 0.022, -0.36), "box": [-0.804, 0.243] },
	"asalto": { "muzzle": Vector3(0, 0.075, -0.602), "eye": 0.137, "left": Vector3(0, 0.03, -0.31), "box": [-0.602, 0.272] },
}

## La madera de estos dos originales es casi blanca y casi naranja: barniz de nogal.
const TINT := { "recortada": Color(0.62, 0.46, 0.36), "asalto": Color(0.62, 0.52, 0.48) }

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
		m.albedo_color = Color(0.62, 0.4, 0.26)
		m.roughness = 0.5
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(5, 1.2, 5)
	else:
		m.albedo_color = Color(0.085, 0.088, 0.095)
		m.metallic = 0.75
		m.roughness = 0.42
	_mats[key] = m
	return m


## El modelo listo: los nodos «arma», «corredera», «cargador», «martillo», «gatillo» (los que tenga).
static func make(id: String) -> Node3D:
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


static func part(gun: Node3D, n: String) -> Node3D:
	return gun.find_child(n, true, false) as Node3D


static func clear_cache() -> void:
	_mats.clear()
