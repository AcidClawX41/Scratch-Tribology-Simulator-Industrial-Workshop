## Herramientas de interior del torno 3D: barra de mandrinar o de roscar (cilíndrica, rebajada a la mitad en la punta para
## que se vea la plaquita) y broca helicoidal con su casquillo Morse. Van a lo largo de X (el eje z del torno), con la
## punta teórica en el origen, metidas en la torreta. Medidas del catálogo (core/taller/lathe_tools.gd); la forma del
## rebaje y del casquillo es del dibujo.
extends RefCounted

const Shapes = preload("res://app/taller/lathe3d/shapes.gd")
const LatheTools = preload("res://core/taller/lathe_tools.gd")
const SharpenTools = preload("res://app/taller/sharpen3d/tools.gd")

const TOOLPOST_Z := 0.0775  # centro de la torreta respecto al carro transversal (machine.gd)
const NECK_MM := 16.0  # largo de la punta rebajada


## Construye la herramienta t dentro de parent. mats: los materiales de machine.gd.
static func build(parent: Node3D, t: Dictionary, mats: Dictionary) -> void:
	if t.get("drill", false):
		_drill(parent, t, mats)
	else:
		_bar(parent, t, mats)


## Lo que se corre el carro (x) y el transversal (z) para que la torreta sujete la herramienta por detrás (m).
static func slide_offset(t: Dictionary) -> Vector3:
	return Vector3(float(t["overhang_mm"]) * 0.001, 0.0, -(axis_offset(t) + TOOLPOST_Z))


## Del eje de la barra a la punta (m); 0 en las brocas, que van centradas.
static func axis_offset(t: Dictionary) -> float:
	if t.get("drill", false):
		return 0.0
	return float(LatheTools.INNER_HOLDERS[t["holder"]]["wf"]) * 0.001


static func _bar(parent: Node3D, t: Dictionary, mats: Dictionary) -> void:
	var r := float(t["bar_d_mm"]) * 0.0005
	var out := float(t["overhang_mm"]) * 0.001
	var front := maxf(float(LatheTools.INNER_HOLDERS[t["holder"]]["front"]), 0.6) * 0.001
	var neck := front + NECK_MM * 0.001
	var z := -axis_offset(t)
	var half := PackedVector2Array()  # (z, y): media caña de abajo
	for k in 13:
		var a := PI + PI * float(k) / 12.0
		half.append(Vector2(cos(a) * r, sin(a) * r - 0.0002))
	_mi(parent, Shapes.extrude_x(half, front, neck), mats["oxide"], Vector3(0.0, 0.0, z))
	_mi(parent, Shapes.revolve(PackedVector2Array([Vector2(neck, 0.0), Vector2(neck, r), Vector2(out + 0.06, r), Vector2(out + 0.06, 0.0)]), 40), mats["oxide"], Vector3(0.0, 0.0, z))
	# tornillo de la plaquita en el centro de su contorno
	var c := Vector2.ZERO
	var poly: PackedFloat64Array = t["insert_poly"]
	for i in range(0, poly.size(), 2):
		c += Vector2(poly[i], poly[i + 1]) * 0.002 / float(poly.size())
	var screw := CylinderMesh.new()
	screw.top_radius = 0.0016
	screw.bottom_radius = 0.0016
	screw.height = 0.0012
	_mi(parent, screw, mats["steel_dark"], Vector3(c.x, 0.0003, c.y))


static func _drill(parent: Node3D, t: Dictionary, mats: Dictionary) -> void:
	var d := float(t["d_mm"])
	var out := float(t["overhang_mm"]) * 0.001
	var geo := SharpenTools.rotary_geometry({ "diameter_mm": d, "length_mm": float(t["overhang_mm"]) + 10.0 }, "broca", float(t["point_deg"]))
	var mesh: Mesh = geo["mesh"]
	# la broca de la afiladora va a lo largo de su Y, con la punta en el origen: se tumba sobre X
	_mi(parent, mesh, mats["steel"], Vector3.ZERO, Basis(Vector3.BACK, -PI * 0.5))
	var r := d * 0.0005
	_mi(parent, Shapes.x_cylinder(out - 0.012, out + 0.05, r + 0.006, 36), mats["steel_dark"], Vector3.ZERO)


static func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, basis := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(basis, pos)
	parent.add_child(mi)
	return mi
