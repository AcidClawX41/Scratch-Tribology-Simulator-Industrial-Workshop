## Dialecto Fanuc T, sistema A (core/taller/gcode_fanuc.gd): lectura, cotas sin punto, ciclos G90/G92/G94, G71/G70, G74 y
## G76, subprogramas, mensajes para quien viene del Fagor y las piezas A y D de principio a fin.
extends "res://tests/case.gd"

const Gcode = preload("res://core/taller/gcode.gd")
const Programs = preload("res://core/taller/gcode_programs.gd")
const Drawing = preload("res://core/taller/drawing.gd")
const Inspection = preload("res://core/taller/inspection.gd")
const Lathe = preload("res://core/taller/lathe.gd")
const Cutting = preload("res://core/taller/cutting.gd")

const HEAD := "%\nO0001 (PRUEBA)\nN1 G21 G99 G97 S500 M03\n"


func _run(body: String) -> Dictionary:
	return Gcode.interpret_program(HEAD + body, { "dialect": "fanucT" })


## [tipo, X, Z] de los movimientos de la línea n del cuerpo (la primera es la 1).
func _path(res: Dictionary, n: int) -> Array:
	var out: Array = []
	for m in res["moves"]:
		if int(m["line"]) == n + 3 and str(m["type"]) in ["rapid", "feed", "arc", "thread", "dwell"]:
			out.append([m["type"], snappedf(2.0 * float(m["to"]["r"]), 1e-6), snappedf(m["to"]["z"], 1e-6)])
	return out


func _codes(list: Array) -> Array:
	return list.map(func(e: Dictionary) -> String: return e["code"])


func test_cotas_con_punto_sin_punto_e_incrementales() -> void:
	var res := _run("G00 X50. Z2.\nX40\nG01 U-2. W-3.5 F0.2\nM30\n%\n")
	assert_eq(res["errors"], [])
	assert_eq(_path(res, 1), [["rapid", 50.0, 2.0]])
	assert_eq(_path(res, 2), [["rapid", 0.04, 2.0]], "X40 sin punto son 40 milésimas")
	assert_true(_codes(res["warnings"]).has("no_point"))
	assert_eq(_path(res, 3), [["feed", -1.96, -1.5]], "U y W, incrementales")


func test_modales_propios() -> void:
	var res := _run("G50 S1000\nG96 S200\nG00 X20. Z5.\nG04 X1.5\nG04 P500\nG98 G01 Z0. F100.\nT0203\nM30\n")
	assert_eq(res["errors"], [])
	var dw: Array = res["moves"].filter(func(m: Dictionary) -> bool: return m["type"] == "dwell").map(func(m: Dictionary) -> float: return m["dwell_s"])
	assert_eq(dw, [1.5, 0.5])
	for m in res["moves"]:
		match str(m["type"]):
			"feed":
				assert_eq(m["feed"], { "mode": "mmmin", "value": 100.0 })
			"tool":
				assert_eq(m["tool"], { "id": "T2", "offset": 3 })
			"spindle":
				if m["spindle"]["css"] != null:
					assert_eq(m["spindle"]["css"]["rpm_max"], 1000.0, "G50 S")


func test_g90_g94_y_g92_modales() -> void:
	var res := _run("G00 X50. Z2.\nG90 X46. Z-20. F0.2\nX42.\nG00 X50. Z2.\nG94 X10. Z-1. F0.1\nG00 X24. Z4.\nG92 X19. Z-20. F1.5\nX18.5\nM30\n")
	assert_eq(res["errors"], [])
	assert_eq(_path(res, 2), [["rapid", 46.0, 2.0], ["feed", 46.0, -20.0], ["feed", 50.0, -20.0], ["rapid", 50.0, 2.0]])
	assert_eq(_path(res, 3), [["rapid", 42.0, 2.0], ["feed", 42.0, -20.0], ["feed", 50.0, -20.0], ["rapid", 50.0, 2.0]], "la segunda pasada solo cambia X")
	assert_eq(_path(res, 5), [["rapid", 50.0, -1.0], ["feed", 10.0, -1.0], ["feed", 10.0, 2.0], ["rapid", 50.0, 2.0]])
	assert_eq(_path(res, 7), [["rapid", 19.0, 4.0], ["thread", 19.0, -18.5], ["thread", 24.0, -20.0], ["rapid", 24.0, 4.0]])
	assert_eq(_path(res, 8).size(), 4)


func test_g71_y_g70() -> void:
	var body := "G00 X40. Z2.\nG71 U2. R0.5\nG71 P100 Q130 U0.4 W0.1 F0.3\nN100 G00 X20.\nN110 G01 Z-10. F0.1\nN120 G02 X24. Z-12. R2.\nN130 G01 X40.\nG70 P100 Q130\nM30\n"
	var res := _run(body)
	assert_eq(res["errors"], [])
	var rough := _path(res, 3)
	assert_eq(rough[-1], ["rapid", 40.0, 2.0], "vuelve al punto de llamada")
	var deepest := INF
	for m in res["moves"]:
		if int(m["line"]) == 6 and m["type"] == "feed":
			assert_eq(m["feed"]["value"], 0.3, "en G71 mandan las F del ciclo")
			deepest = minf(deepest, m["to"]["r"])
	assert_near(deepest, 10.2, 1e-9, 0.0, "deja 0,4 en diámetro")
	assert_eq(_path(res, 4), [["rapid", 20.0, 2.0]], "el acabado recorre los bloques del contorno")
	assert_eq(_path(res, 6), [["arc", 24.0, -12.0]])
	assert_eq(_path(res, 8), [["rapid", 40.0, 2.0]])


func test_g71_mal_programado() -> void:
	var fig := "N100 G00 X20.\nN110 G01 Z-10.\nN130 X40.\nM30\n"
	assert_eq(_codes(_run("G00 X40. Z2.\nG71 P100 Q130 U0.4 F0.3\n" + fig)["errors"]), ["cycle_param"], "falta el primer bloque")
	var res := _run("G00 X40. Z2.\nG71 U2. R0.5\nG71 P100 Q130 U-0.4 F0.3\n" + fig)
	assert_eq(_codes(res["errors"]), ["cycle_param"])
	assert_true(str(res["errors"][0]["message"]).contains("se comería la pieza"))
	assert_eq(_codes(_run("G00 X40. Z2.\nG71 U2. R0.5\nG71 P100 Q999 U0.4 F0.3\n" + fig)["errors"]), ["label_missing"])
	res = _run("G00 X40. Z2.\nG71 U2. R0.5\nG71 P100 Q130 U0.4 F0.3\nN100 G00 X20. Z1.\nN110 G01 Z-10.\nN130 X40.\nM30\n")
	assert_true(_codes(res["errors"]).has("unsupported"), "tipo II: el primer bloque mueve X y Z")


func test_g74_en_milesimas() -> void:
	var res := _run("G00 X0. Z2.\nG74 R1.\nG74 Z-18. Q8000 F0.2\nM30\n")
	assert_eq(res["errors"], [])
	assert_eq(_path(res, 3), [["feed", 0.0, -6.0], ["rapid", 0.0, -5.0], ["feed", 0.0, -14.0], ["rapid", 0.0, -13.0], ["feed", 0.0, -18.0], ["rapid", 0.0, 2.0]])
	assert_eq(_codes(_run("G00 X0. Z2.\nG74 Z-18. Q8. F0.2\nM30\n")["errors"]), ["format"], "Q con punto")


func test_g76_pasadas() -> void:
	# P02 10 60: 2 de acabado, salida de 1 paso, herramienta de 60°
	var res := _run("G00 X24. Z5.\nG76 P021060 Q50 R0.05\nG76 X17. Z-20. P1500 Q400 F2.5\nM30\n")
	assert_eq(res["errors"], [])
	var by_pass := {}
	for m in res["moves"]:
		if m["type"] == "thread" and not by_pass.has(m["thread"]["pass"]):
			by_pass[m["thread"]["pass"]] = m
	var first: Dictionary = by_pass[1]
	assert_near(first["thread"]["depth"], 0.4, 1e-9, 0.0)
	assert_near(by_pass[2]["thread"]["depth"], 0.4 * sqrt(2.0), 1e-9, 0.0, "Δd·√n")
	var n := by_pass.size()
	for k in [n, n - 1]:
		assert_near(by_pass[k]["to"]["r"], 8.5, 1e-9, 0.0, "las dos últimas, a la medida")
	assert_near(by_pass[n - 2]["thread"]["depth"], 1.45, 1e-9, 0.0, "deja R0.05 de acabado")
	assert_eq(first["thread"]["kind"], "G76")
	assert_near(first["thread"]["infeed_deg"], 30.0, 1e-9, 0.0)


func test_g76_por_dentro() -> void:
	var res := _run("G00 X26. Z5.\nG76 P010060 Q50 R0.03\nG76 X30.1 Z-19. P800 Q200 F1.5\nM30\n")
	assert_eq(res["errors"], [])
	var top := 0.0
	for m in res["moves"]:
		if m["type"] == "thread":
			top = maxf(top, m["to"]["r"])
	assert_near(top, 15.05, 0.0, 1e-6)


func test_subprogramas() -> void:
	var res := _run("G00 X10. Z0.\nM98 P20100\nM30\nO0100\nG01 W-1. F0.1\nM99\n%\n")
	assert_eq(res["errors"], [])
	assert_eq(_path(res, 5), [["feed", 10.0, -1.0], ["feed", 10.0, -2.0]], "P20100: dos veces O0100")
	assert_eq(_codes(_run("M98 P300\nM30\n")["errors"]), ["sub_missing"])


func test_pistas_para_quien_viene_del_fagor() -> void:
	for c in [["G91 G01 X1.", "U (X) y W (Z)"], ["G95", "G99"], ["G33 Z-10. L2.", "G32"], ["G83 X0. Z-10.", "Fagor"]]:
		var res := _run(c[0] + "\nM30\n")
		assert_eq(_codes(res["errors"]), ["unsupported"], c[0])
		assert_true(str(res["errors"][0]["message"]).contains(c[1]), res["errors"][0]["message"])
	assert_eq(_codes(_run("#1=5\nM30\n")["errors"]), ["unsupported"], "macros")
	assert_eq(_codes(_run("G00 X5. (SIN CERRAR\nM30\n")["errors"]), ["bad_comment"])


func test_programas_de_fagor_y_ejemplos() -> void:
	assert_eq(Programs.dialect("pieza_a"), "fagor8055t")
	for id in ["fanuc_a", "fanuc_d"]:
		var ex: Dictionary = Programs.EXAMPLE_PROGRAMS[id]
		var res := Gcode.interpret_program(ex["text"], Programs.options(id))
		assert_eq(res["errors"], [], id)
		assert_eq(res["warnings"], [], id)
		var piece := "A" if id == "fanuc_a" else "D"
		var l: RefCounted = Lathe.new(Lathe.STOCKS[piece], "cnc", Cutting.model_callable())
		l.set_tool_table(ex["turret"])
		l.load_moves(res["moves"])
		l.run_to_end()
		assert_false(l.is_halted(), id)
		var rep := Inspection.inspect_part(l.profile(), Drawing.get_drawing(piece))
		assert_true(rep["passed"], id + ": a cota")
		assert_eq(rep["score"], 10.0, id)
