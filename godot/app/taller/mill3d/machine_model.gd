## Lo común de la fresadora y del taladro en 3D: monta en la escena los modelos hechos con Blender (tools/blender: sus
## guiones los rehacen) y pone los materiales de Godot por el nombre que lleva cada superficie; más la manguera articulada
## de la taladrina, que va del cabezal a la tobera y se rehace cuando la tobera cambia de sitio.
extends RefCounted

const Shapes = preload("res://app/taller/lathe3d/shapes.gd")

const HOSE_LINKS := 22


static func mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


## Los materiales de las dos máquinas (los nombres de las superficies de los .glb), con la pintura de cada una.
static func materials(paint: Color, paint_light: Color) -> Dictionary:
	var lamp := mat(Color("#fff4dc"), 0.0, 0.4)
	lamp.emission_enabled = true
	lamp.emission = Color("#ffe9c2")
	lamp.emission_energy_multiplier = 1.6
	var screen := mat(Color("#06120f"), 0.0, 0.18)
	screen.emission_enabled = true
	screen.emission = Color("#0a2a22")
	screen.emission_energy_multiplier = 0.6
	var coat := mat(paint, 0.0, 0.4)
	coat.clearcoat_enabled = true
	coat.clearcoat = 0.35
	coat.clearcoat_roughness = 0.3
	return {
		"paint": coat,
		"paint_light": mat(paint_light, 0.0, 0.42),
		"paint_dark": mat(Color("#2f3538"), 0.0, 0.5),
		"cast": mat(Color("#4a4e52"), 0.35, 0.55),
		"table": mat(Color("#8d9093"), 0.85, 0.4),
		"steel": mat(Color("#b9bcbe"), 1.0, 0.26),
		"steel_dark": mat(Color("#6d7175"), 1.0, 0.36),
		"chrome": mat(Color("#dcdfe2"), 1.0, 0.1),
		"copper": mat(Color("#b4714a"), 1.0, 0.3),
		"black": mat(Color("#0d0e0f"), 0.2, 0.55),
		"red": mat(Color("#b8161c"), 0.0, 0.32),
		"green": mat(Color("#1d8a4a"), 0.0, 0.35),
		"yellow": mat(Color("#e2b31a"), 0.0, 0.45),
		"label": mat(Color("#c9ccc8"), 0.1, 0.45),
		"slot": mat(Color("#1b1d1f"), 0.3, 0.7),
		"floor": mat(Color("#62625e"), 0.0, 0.9),
		"hose": mat(Color("#1f63b4"), 0.0, 0.42),
		"lamp": lamp,
		"screen": screen,
	}


## Cuelga cada grupo del modelo (sus nodos: «Fijo», «Consola», «Mesa»…) del nodo que le toca en parents y le pone los
## materiales. → { grupo: MeshInstance3D }
static func attach(scene: PackedScene, parents: Dictionary, mats: Dictionary) -> Dictionary:
	var out := {}
	var root := scene.instantiate()
	for part: String in parents:
		var mi := root.find_child(part, true, false) as MeshInstance3D
		if mi == null:
			push_error("El modelo no trae la parte «%s»" % part)
			continue
		mi.get_parent().remove_child(mi)
		mi.owner = null
		(parents[part] as Node3D).add_child(mi)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var key := src.resource_name if src != null else ""
			if mats.has(key):
				mi.set_surface_override_material(i, mats[key])
			else:
				push_error("Falta el material «%s» de «%s»" % [key, part])
		out[part] = mi
	root.free()
	return out


## Los eslabones de la manguera articulada: una MultiMesh de rótulas iguales.
static func hose(material: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Shapes.revolve(PackedVector2Array([Vector2(-0.5, 0.0), Vector2(-0.5, 0.62), Vector2(-0.3, 0.95), Vector2(0.0, 1.0), Vector2(0.3, 0.86),
		Vector2(0.42, 0.6), Vector2(0.5, 0.0)]), 14, true)
	mm.instance_count = HOSE_LINKS
	var mi := MultiMeshInstance3D.new()
	mi.name = "Manguera"
	mi.multimesh = mm
	mi.material_override = material
	return mi


## Lleva la manguera de a (sale hacia da) a b (llega en la dirección db): una curva de Bézier de radio r (m).
static func place_hose(mi: MultiMeshInstance3D, a: Vector3, da: Vector3, b: Vector3, db: Vector3, r: float) -> void:
	var n := HOSE_LINKS
	var pts := PackedVector3Array()
	for i in n + 1:
		pts.append(a.bezier_interpolate(a + da, b - db, b, float(i) / float(n)))
	for i in n:
		var d := pts[i + 1] - pts[i]
		var x := d.normalized()
		var up := Vector3.UP if absf(x.y) < 0.95 else Vector3.RIGHT
		var z := x.cross(up).normalized()
		var bs := Basis(x * d.length() * 1.25, z.cross(x) * r, z * r)
		mi.multimesh.set_instance_transform(i, Transform3D(bs, (pts[i] + pts[i + 1]) * 0.5))
