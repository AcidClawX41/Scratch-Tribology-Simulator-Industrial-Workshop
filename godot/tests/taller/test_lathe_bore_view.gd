## Vista 3D del agujero del torno (app/taller/lathe3d/workpiece.gd): segunda malla con la pared, boca en la cara, corte en
## cuarto y herramientas de interior (inner_tool.gd). Sin ventana: se leen mallas, nodos y parámetros.
extends "res://tests/case.gd"

const Workpiece = preload("res://app/taller/lathe3d/workpiece.gd")
const InnerTool = preload("res://app/taller/lathe3d/inner_tool.gd")
const Drawing = preload("res://core/taller/drawing.gd")
const LatheTools = preload("res://core/taller/lathe_tools.gd")
const N := 400
const DZ := 0.1


## Barra Ø50 con la cara en z = 0 (el último anillo) y, si hole, un agujero Ø20 de 15 mm.
func _profile(hole: bool) -> Dictionary:
	var r := PackedFloat64Array()
	r.resize(N)
	r.fill(25.0)
	var ra := PackedFloat32Array()
	ra.resize(N)
	ra.fill(3.2)
	var ps := PackedByteArray()
	ps.resize(N)
	var p := { "z0": -(N - 1) * DZ, "dz": DZ, "r": r, "ring_ra": ra, "ring_pass": ps, "dirty": Vector2i(0, N - 1) }
	if hole:
		var ri := PackedFloat64Array()
		ri.resize(N)
		for i in N:
			if float(p["z0"]) + i * DZ > -15.0:
				ri[i] = 10.0
		p["ri"] = ri
		p["ri_ra"] = ra.duplicate()
		p["ri_pass"] = ps.duplicate()
	return p


func test_el_agujero_aparece_y_desaparece() -> void:
	var w := Workpiece.new()
	add_to_tree(w)
	w.rebuild(_profile(false))
	assert_true(w.get_node_or_null("Agujero") == null, "barra maciza")
	assert_true((w.finish.get_shader_parameter("mouth") as Vector2).x < 0.0)
	w.apply_profile(_profile(true))
	var hole := w.get_node_or_null("Agujero") as MeshInstance3D
	assert_true(hole != null and hole.mesh.get_surface_count() == 1, "pared del agujero")
	var mouth: Vector2 = w.finish.get_shader_parameter("mouth")
	assert_near(mouth.x, 10.0, 1e-6)
	assert_near(mouth.y, 0.0, 0.0, 1e-4)
	w.rebuild(_profile(false))
	await wait_frames(2)
	assert_true(w.get_node_or_null("Agujero") == null, "pieza nueva, sin agujero")


func test_boca_con_la_cara_refrentada() -> void:
	var p := _profile(true)
	var r: PackedFloat64Array = p["r"]
	for i in range(N - 20, N):
		r[i] = 0.0  # refrentados los últimos 2 mm: ahí solo queda aire
	p["r"] = r
	assert_near(Workpiece._mouth(p).y, float(p["z0"]) + (N - 21) * DZ, 0.0, 1e-4)


func test_corte_en_cuarto() -> void:
	var w := Workpiece.new()
	add_to_tree(w)
	w.rebuild(_profile(true))
	assert_false(w.section_root.visible, "apagado de entrada")
	w.set_section(true)
	assert_true(w.section_root.visible)
	assert_true(w.finish.get_shader_parameter("section"))
	assert_eq(w.section_root.get_child_count(), 2, "una cara vertical y otra horizontal")
	assert_near(w._sec_data[2 * (N - 1)], 25.0, 1e-6)
	assert_near(w._sec_data[2 * (N - 1) + 1], 10.0, 1e-6)
	assert_eq(w._sec_data[1], 0.0, "macizo en el fondo")
	w.set_section(false)
	assert_false(w.finish.get_shader_parameter("section"))
	w.section_root.free()


func test_herramientas_de_interior_en_la_torreta() -> void:
	var mats := {}
	for k in ["oxide", "steel", "steel_dark"]:
		mats[k] = StandardMaterial3D.new()
	for id in LatheTools.inner_ids():
		var t := LatheTools.tool(id)
		var root := Node3D.new()
		InnerTool.build(root, t, mats)
		var box := AABB()
		for c: MeshInstance3D in root.get_children():
			var b := c.transform * c.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		assert_true(box.end.x >= float(t["overhang_mm"]) * 0.001, "%s llega a la torreta" % id)
		var half := float(t["d_mm"] if t.get("drill", false) else t["bar_d_mm"]) * 0.0005
		var axis := -InnerTool.axis_offset(t)
		if t.get("drill", false):
			assert_near(box.position.x, 0.0, 0.0, 2e-4, "la punta de la broca, en el origen")
			assert_eq(axis, 0.0, "centrada")
		else:
			assert_near(box.position.z, axis - half, 0.0, 1e-4, "%s: caña a wf de la punta" % id)
		assert_near(InnerTool.slide_offset(t).z, axis - InnerTool.TOOLPOST_Z, 0.0, 1e-7)
		root.free()


func test_banda_del_agujero_en_la_misma_rejilla() -> void:
	var d := Drawing.get_drawing("D")
	var b := Drawing.bore_band(d, -70.0, 0.02, 3501)
	assert_eq((b["r_min"] as PackedFloat64Array).size(), 3501)
