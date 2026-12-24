## Interiores en el Fagor 8055 T: G83, los ciclos G81/G68 por dentro, G86 con I negativa, el plano D y su inspección, y el
## programa de la pieza D de principio a fin.
extends "res://tests/case.gd"

const Gcode = preload("res://core/taller/gcode.gd")
const Programs = preload("res://core/taller/gcode_programs.gd")
const Drawing = preload("res://core/taller/drawing.gd")
const Inspection = preload("res://core/taller/inspection.gd")
const Lathe = preload("res://core/taller/lathe.gd")
const Cutting = preload("res://core/taller/cutting.gd")

const HEAD := "N10 G90 G71 G95 G151\nN20 G97 S500 M3\nN30 G00 X%s Z%s F0.2\n"


func _run(x: float, z: float, body: String) -> Dictionary:
	return Gcode.interpret_program((HEAD % [x, z]) + body + "N900 M30\n", {})


func _path(res: Dictionary, line: int) -> Array:
	var out: Array = []
	for m in res["moves"]:
		if int(m["line"]) == line and str(m["type"]) in ["rapid", "feed", "arc", "thread", "dwell"]:
			out.append([m["type"], snappedf(2.0 * float(m["to"]["r"]), 1e-6), snappedf(m["to"]["z"], 1e-6)])
	return out


func _codes(list: Array) -> Array:
	return list.map(func(e: Dictionary) -> String: return e["code"])


func test_g83_pasos_y_retrocesos() -> void:
	# §9.6: G00 a D; G01 al primer paso; atrás al punto de aproximación; G00 hasta C del paso anterior…
	var res := _run(0.0, 10.0, "N40 G83 X0 Z0 I25 B10 D3 K50 C2\n")
	assert_eq(res["errors"], [])
	assert_eq(_path(res, 4), [["rapid", 0.0, 3.0], ["feed", 0.0, -10.0], ["rapid", 0.0, 3.0], ["rapid", 0.0, -8.0],
		["feed", 0.0, -20.0], ["rapid", 0.0, 3.0], ["rapid", 0.0, -18.0], ["feed", 0.0, -25.0], ["dwell", 0.0, -25.0], ["rapid", 0.0, 3.0]])
	for m in res["moves"]:
		if m["type"] == "dwell":
			assert_near(m["dwell_s"], 0.5, 1e-9, 0.0, "K en centésimas")


func test_g83_factor_y_retroceso_corto() -> void:
	var res := _run(0.0, 10.0, "N40 G83 X0 Z0 I30 B16 H2 L6 R0.5\n")
	var feeds := _path(res, 4).filter(func(p: Array) -> bool: return p[0] == "feed").map(func(p: Array) -> float: return p[2])
	assert_eq(feeds, [-16.0, -24.0, -30.0], "16, 16·0,5 = 8 y el mínimo L = 6")
	assert_true(_path(res, 4).has(["rapid", 0.0, -14.0]), "H2: retrocede 2 mm, no hasta fuera")


func test_g83_errores() -> void:
	for c in [["N40 G83 X0 Z0 I0 B5\n", "cycle_param"], ["N40 G83 X0 Z0 B5\n", "cycle_param"], ["N40 G83 X0 Z0 I20 B0\n", "unsupported"],
			["N40 G83 X0 Z0 I20 B5 R0.01\n", "cycle_param"], ["N40 G83 X0 Z0 I20 B0.01\n", "too_many_passes"], ["N40 G83 X0 Z0 B5 I20\n", "word_order"]]:
		assert_eq(_codes(_run(0.0, 5.0, c[0])["errors"]), [c[1]], c[0])
	assert_eq(_codes(_run(0.0, 5.0, "N35 G96 S50\nN40 G83 X0 Z0 I20 B5\n")["warnings"]).has("drill_css"), true, "taladrar con G96")


func test_g81_por_dentro_es_el_espejo() -> void:
	var inner := _run(20.0, 2.0, "N40 G81 X26 Z0 Q26 R-20 C1 D0.5 L0.2 M0.1\n")
	assert_eq(inner["errors"], [])
	# el mismo hueco por fuera: X → 60 − X
	var outer := _run(40.0, 2.0, "N40 G81 X34 Z0 Q34 R-20 C1 D0.5 L0.2 M0.1\n")
	var a := _path(inner, 4)
	var b := _path(outer, 4).map(func(p: Array) -> Array: return [p[0], snappedf(60.0 - float(p[1]), 1e-6), p[2]])
	assert_true(a.size() > 6, "varias pasadas")
	assert_eq(a, b)
	assert_eq(a[-1], ["rapid", 20.0, 2.0], "acaba en el punto de llamada")


func test_g68_por_dentro_con_arco() -> void:
	var res := _run(18.0, 2.0, "N40 G68 X30 Z0 C1 D0.5 L0.2 M0.1 H0.1 S500 E530\nN50 G00 X18 Z50\nN60 M30\n" \
		+ "N500 G01 Z-10\nN510 G03 X26 Z-12 R2\nN520 G01 X20\nN530 Z-20\n")
	assert_eq(res["errors"], [])
	var arcs: Array = res["moves"].filter(func(m: Dictionary) -> bool: return m["type"] == "arc")
	assert_true(not arcs.is_empty(), "el acabado lleva el arco")
	var arc: Dictionary = arcs[-1]
	assert_false(arc["arc"]["cw"], "G03 sigue siendo G03 después del espejo")
	assert_near(arc["arc"]["center"]["r"], 13.0, 1e-9, 0.0)
	assert_near(arc["arc"]["center"]["z"], -10.0, 1e-9, 0.0)
	for m in res["moves"]:
		if m["type"] in ["feed", "arc"]:
			assert_true(float(m["to"]["r"]) <= 15.0 + 1e-9, "ninguna pasada se sale del perfil")


func test_ciclo_interior_mal_colocado() -> void:
	var res := _run(27.0, 2.0, "N40 G81 X26 Z0 Q22 R-20 C1\n")
	assert_eq(_codes(res["errors"]), ["cycle_position"])
	assert_true(str(res["errors"][0]["message"]).contains("dentro del agujero"))


func test_g86_interior() -> void:
	var res := _run(26.0, 8.0, "N40 G86 X28.5 Z4 Q28.5 R-19 I-0.8 B0.2 E0.05 D1 L0.03 C1.5 J1.5 A29\n")
	assert_eq(res["errors"], [])
	var deep := 0.0
	for m in res["moves"]:
		if m["type"] == "thread":
			deep = maxf(deep, m["to"]["r"])
	assert_near(deep, 14.25 + 0.8, 1e-9, 0.0, "la profundidad va hacia fuera")
	assert_eq(_path(res, 4)[-1], ["rapid", 26.5, 4.0], "acaba a D de la rosca, hacia el eje")


func test_tolerancia_h8_y_banda_del_agujero() -> void:
	assert_eq(Drawing.shaft_tolerance("H8", 25.0)["upper_um"], 33.0)
	assert_eq(Drawing.shaft_tolerance("H8", 25.0)["lower_um"], 0.0)
	var d := Drawing.get_drawing("D")
	assert_near(Drawing.bore_radius(d, -30.0), 12.5, 1e-12, 0.0)
	assert_near(Drawing.bore_radius(d, -43.3), 5.5, 1e-9, 0.0, "a media punta de broca")
	assert_eq(Drawing.bore_radius(d, -50.0), 0.0, "macizo detrás del fondo")
	var b := Drawing.bore_band(d, -69.0, 0.02, 3501)
	var i := roundi((-30.0 + 69.0) / 0.02)
	assert_near(2.0 * b["r_min"][i], 25.0, 1e-9, 0.0)
	assert_near(2.0 * b["r_max"][i], 25.033, 1e-9, 0.0)
	assert_eq(Drawing.bore_band(Drawing.get_drawing("A"), 0.0, 1.0, 1), {})


func test_inspeccion_del_agujero_nominal_y_pasado() -> void:
	var d := Drawing.get_drawing("D")
	var p := Drawing.make_profile(d, 0.02, 0.8)
	var rep := Inspection.inspect_part(p, d)
	var by := {}
	for f in rep["features"]:
		by[f["id"]] = f
	assert_near(by["D-B25"]["measured"], 25.0, 1e-9, 0.0)
	assert_true(by["D-B25"]["ok"] and by["D-L22"]["ok"] and by["D-L36"]["ok"], "agujero a cota")
	# 0,1 mm de más en el Ø25: fuera de tolerancia, con signo + y «pasado» en el mapa
	var ri: PackedFloat64Array = p["ri"]
	for i in ri.size():
		if absf(ri[i] - 12.5) < 1e-9:
			ri[i] += 0.05
	p["ri"] = ri
	rep = Inspection.inspect_part(p, d)
	for f in rep["features"]:
		if f["id"] == "D-B25":
			assert_false(f["ok"])
			assert_near(f["measured"], 25.1, 1e-9, 0.0)
			assert_near(f["deviation_um"], 100.0, 1e-6, 0.0)
			assert_true(f["lower"] < f["upper"])
	assert_eq(rep["bore_state"][roundi((-30.0 - float(p["z0"])) / 0.02)], 2, "pasado de medida")
	assert_eq(rep["ring_state"][roundi((-30.0 - float(p["z0"])) / 0.02)], 0, "por fuera sigue bien")


func test_pieza_d_de_principio_a_fin() -> void:
	var res := Gcode.interpret_program(Programs.EXAMPLE_PROGRAMS["pieza_d"]["text"], Programs.options("pieza_d"))
	assert_eq(res["errors"], [])
	assert_eq(res["warnings"], [])
	var l: RefCounted = Lathe.new(Lathe.STOCKS["D"], "cnc", Cutting.model_callable())
	l.set_tool_table(Programs.EXAMPLE_PROGRAMS["pieza_d"]["turret"])
	l.load_moves(res["moves"])
	l.run_to_end()
	assert_eq(l.alarms(), [])
	var rep := Inspection.inspect_part(l.profile(), Drawing.get_drawing("D"))
	for f in rep["features"]:
		assert_true(f["ok"], "%s: %s" % [f["id"], f["measured"]])
	for z in rep["ra"]:
		assert_true(z["ok"], "%s: Ra %s" % [z["zone"], z["measured"]])
	assert_eq(rep["score"], 10.0)
	assert_true(rep["thread"]["inner"])
