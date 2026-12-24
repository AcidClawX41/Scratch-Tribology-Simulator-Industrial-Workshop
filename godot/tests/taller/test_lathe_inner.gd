## Interior del torno (core/taller/lathe_bore.gd y las herramientas de interior de lathe_tools.gd): taladrado, mandrinado
## y roscado por dentro, volumen, rugosidad y choques. Modelo de corte: el Kienzle de los tests del torno.
extends "res://tests/case.gd"

const Lathe = preload("res://core/taller/lathe.gd")
const LatheTools = preload("res://core/taller/lathe_tools.gd")
const TL = preload("res://tests/taller/test_lathe.gd")

const DRILL := "DIN345-HSS/D20"
const BORE := "A16R-SCLCR09/CCMT09T304-PF"
const BORE_08 := "A16R-SCLCR09/CCMT09T308-PM"
const TAP := "266RKF-16-16-R/266RL-16MM01A150M"

var kienzle := Lathe.kienzle_model(1700.0, 0.25)


func close(got: float, want: float, tol: float, msg := "") -> void:
	assert_near(got, want, 0.0, tol, msg)


func lathe(tool_id: String, extra := {}) -> RefCounted:
	var st := { "d": 50.0, "length": 70.0, "clamp": 25.0, "face_z": 0.0 }
	st.merge(extra, true)
	var l: RefCounted = Lathe.new(st, "cnc", kienzle)
	l.set_tool(tool_id)
	return l


func codes(l: RefCounted) -> Array:
	return l.alarms().map(func(a: Dictionary) -> String: return a["code"])


## Broca Ø20 hasta Z−40 y fuera.
func drilled(depth := 40.0) -> RefCounted:
	var l := lathe(DRILL)
	l.load_moves([TL.sp(1, 480.0), TL.g0(2, 0.0, 3.0), TL.g1(3, 0.0, -depth, 0.2), TL.g0(4, 0.0, 5.0), TL.g0(5, 0.0, 100.0)])
	l.run_to_end()
	return l


func thread(n: int, x0: float, z0: float, z1: float, start := true, x1 := NAN) -> Dictionary:
	return { "n": n, "type": "thread", "from": { "r": x0 / 2.0, "z": z0 }, "to": { "r": (x0 if is_nan(x1) else x1) / 2.0, "z": z1 },
		"feed": { "mode": "mmrev", "value": 1.5 }, "thread": { "pitch": 1.5, "start_deg": 0.0, "sync": start } }


func test_catalogo_de_interior() -> void:
	for id in LatheTools.inner_ids():
		var t := LatheTools.tool(id)
		assert_true(not t.is_empty(), id)
		assert_true(t["inner"], id)
		assert_true(str(t["source"]) != "" and str(t["quality"]) != "", id + " lleva fuente")
	assert_true(not LatheTools.ids().any(func(id: String) -> bool: return LatheTools.inner_ids().has(id)), "listas separadas")
	assert_eq(LatheTools.tool(BORE)["location"], 5)
	assert_eq(LatheTools.tool(TAP)["location"], 66)


func test_taladrar_quita_el_cono_y_la_cana() -> void:
	var l := drilled()
	assert_eq(l.alarms(), [])
	var lc := 10.0 / tan(deg_to_rad(59.0))
	var v := PI * 100.0 * (40.0 - lc) + PI * 100.0 * lc / 3.0
	close(l.removed_mm3(), v, v * 2e-3, "volumen de la broca")
	close(l.initial_volume_mm3() - l.volume_mm3(), l.removed_mm3(), 1e-3)
	close(l.bore_radius_at(-20.0), 10.0, 1e-6)
	close(l.bore_radius_at(-41.0), 0.0, 1e-9)
	close(l.radius_at(-20.0), 25.0, 1e-12, "por fuera no cambia nada")
	var p: Dictionary = l.profile()
	assert_eq(p["ri"].size(), p["r"].size())
	close(p["ri_ra"][roundi((-20.0 - p["z0"]) / p["dz"])], LatheTools.DRILL_WALL_RA_UM, 1e-5)


func test_potencia_de_taladrado() -> void:
	# Pc = kc·d·f·vc/(240·10³): la fórmula de Sandvik con el kc de h = f/2·sen 59° y Ksp = 1,2
	var l := lathe(DRILL)
	l.load_moves([TL.sp(1, 480.0), TL.g0(2, 0.0, 3.0), TL.g1(3, 0.0, -40.0, 0.2)])
	while l._tip_z > -25.0 and not l.is_halted():
		l.step(0.01)
	var h := 0.1 * sin(deg_to_rad(59.0))
	var kc := 1.2 * 1700.0 * pow(h, -0.25)
	var vc := PI * 20.0 * 480.0 / 1000.0
	close(l.state()["vc_m_min"], vc, 1e-6)
	close(l.state()["kc"], kc, kc * 1e-6)
	close(l.state()["pc_kw"], kc * 20.0 * 0.2 * vc / 240000.0, 0.01)


func test_broca_fuera_del_eje() -> void:
	var l := lathe(DRILL)
	l.load_moves([TL.sp(1, 480.0), TL.g0(2, 4.0, 3.0), TL.g1(3, 4.0, -10.0, 0.2)])
	l.run_to_end()
	assert_true(codes(l).has("DRILL_OFF_AXIS"))
	assert_true(l.is_halted())


func test_mandrinar_mide_y_deja_crestas() -> void:
	var l := drilled()
	l.set_tool(BORE)
	l.load_moves([TL.sp(1, 1200.0), TL.g0(2, 22.0, 2.0), TL.g1(3, 22.0, -30.0, 0.1), TL.g0(4, 20.0, -29.0), TL.g0(5, 20.0, 5.0)])
	l.run_to_end()
	assert_eq(l.alarms(), [])
	close(l.bore_radius_at(-15.0), 11.0, 0.004)
	close(l.initial_volume_mm3() - l.volume_mm3(), l.removed_mm3(), 1e-3)
	var m: Dictionary = l.measure_bore_roughness(-20.0, -10.0)
	close(m["rt_um"], 1000.0 * 0.01 / (8.0 * 0.4), 0.25, "Rt = f²/(8·rε)")
	close(m["d_mm"], 22.0, 0.01)
	var p: Dictionary = l.profile()
	assert_eq(p["ri_pass"][roundi((-15.0 - p["z0"]) / p["dz"])], Lathe.PASS_FINISH)


func test_igual_que_por_fuera() -> void:
	# el interior es el mismo modelo en espejo: la misma pasada con la misma plaquita deja la misma Ra que un cilindrado
	var l := drilled()
	l.set_tool(BORE)
	l.load_moves([TL.sp(1, 1200.0), TL.g0(2, 21.0, 2.0), TL.g1(3, 21.0, -30.0, 0.15)])
	l.run_to_end()
	var o: RefCounted = Lathe.new({ "d": 50.0, "length": 70.0, "clamp": 25.0, "face_z": 0.0 }, "cnc", kienzle)
	var m := LatheTools.tool(BORE)["mirror"].duplicate(true) as Dictionary
	m.merge({ "fn_mm": [0.1, 0.1, 0.3], "ap_max_mm": 3.0, "copy_angle_max_deg": 90.0, "insert": "x" })
	o.set_tool(m)
	o.load_moves([TL.sp(1, 1200.0), TL.g0(2, 52.0, 2.0), TL.g1(3, 49.0, 2.0, 0.15), TL.g1(4, 49.0, -30.0, 0.15)])
	o.run_to_end()
	close(l.measure_bore_roughness(-20.0, -10.0)["ra_um"], o.measure_roughness(-20.0, -10.0)["ra_um"], 0.02)


func test_choques_de_la_barra() -> void:
	# en macizo: el rápido choca
	var l := lathe(BORE)
	l.load_moves([TL.sp(1, 1200.0), TL.g0(2, 22.0, 2.0), TL.g0(3, 22.0, -5.0)])
	l.run_to_end()
	assert_eq(codes(l), ["RAPID_IN_MATERIAL"])
	# en un agujero de Ø10 la barra Ø16 no cabe
	l = lathe("DIN345-HSS/D10")
	l.load_moves([TL.sp(1, 900.0), TL.g0(2, 0.0, 3.0), TL.g1(3, 0.0, -30.0, 0.1), TL.g0(4, 0.0, 100.0)])
	l.run_to_end()
	l.set_tool(BORE)
	l.load_moves([TL.sp(1, 1200.0), TL.g0(2, 11.0, 2.0), TL.g1(3, 11.0, -20.0, 0.1)])
	l.run_to_end()
	assert_eq(codes(l), ["HOLDER_COLLISION"])
	# por debajo del eje
	l = drilled()
	l.set_tool(BORE)
	l.load_moves([TL.sp(1, 1200.0), TL.g0(2, -4.0, 2.0)])
	l.run_to_end()
	assert_eq(codes(l), ["X_NEGATIVE"])
	# salir en X dentro del agujero: contra la pared
	l = drilled()
	l.set_tool(BORE)
	l.load_moves([TL.sp(1, 1200.0), TL.g0(2, 19.0, 2.0), TL.g0(3, 19.0, -10.0), TL.g0(4, 30.0, -10.0)])
	l.run_to_end()
	assert_eq(codes(l), ["RAPID_IN_MATERIAL"])


func test_rosca_interior() -> void:
	var l := lathe(DRILL)
	l._tool_table = { "1": BORE, "2": TAP }
	l.load_moves([TL.sp(1, 480.0), TL.g0(2, 0.0, 3.0), TL.g1(3, 0.0, -40.0, 0.2), TL.g0(4, 0.0, 100.0),
		TL.tool(5, "1"), TL.sp(6, 1200.0), TL.g0(7, 22.0, 2.0), TL.g1(8, 22.0, -30.0, 0.15), TL.g0(9, 20.0, -30.0), TL.g0(10, 20.0, 100.0),
		TL.tool(11, "2"), TL.sp(12, 600.0), TL.g0(13, 21.0, 5.0),
		TL.g0(14, 22.6, 5.0), thread(15, 22.6, 5.0, -20.0), thread(15, 22.6, -20.0, -21.5, false, 21.0), TL.g0(16, 21.0, -21.0), TL.g0(17, 21.0, 5.0),
		TL.g0(18, 23.2, 5.0), thread(19, 23.2, 5.0, -20.0), thread(19, 23.2, -20.0, -21.5, false, 21.0), TL.g0(20, 21.0, -21.0), TL.g0(21, 21.0, 5.0)])
	l.run_to_end()
	assert_eq(l.alarms(), [])
	var p: Dictionary = l.profile()
	var top := 0.0
	var low := INF
	for i in range(roundi((-15.0 - p["z0"]) / p["dz"]), roundi((-5.0 - p["z0"]) / p["dz"])):
		top = maxf(top, p["ri"][i])
		low = minf(low, p["ri"][i])
	close(top, 11.6, 0.003, "fondo de la rosca")
	close(low, 11.0, 0.01, "cresta")
	assert_eq(p["ri_pass"][roundi((-10.0 - p["z0"]) / p["dz"])], Lathe.PASS_THREAD)


func test_pared_atravesada_y_cara_refrentada() -> void:
	# torneando por fuera hasta el agujero, el anillo desaparece y el volumen cuadra
	var l := drilled()
	l.set_tool(LatheTools.ROUGH)
	l._power = 100.0
	var moves := [TL.sp(1, 800.0)]
	var n := 2
	for x in [44.0, 38.0, 32.0, 26.0, 20.0, 18.0]:
		moves.append_array([TL.g0(n, x, 2.0), TL.g1(n + 1, x, -10.0, 0.3), TL.g1(n + 2, 52.0, -10.0, 0.3), TL.g0(n + 3, 52.0, 2.0)])
		n += 4
	l.load_moves(moves)
	l.run_to_end()
	assert_eq(l.is_halted(), false, str(l.alarms()))
	close(l.radius_at(-5.0), 0.0, 1e-9)
	close(l.bore_radius_at(-5.0), 0.0, 1e-9)
	close(l.initial_volume_mm3() - l.volume_mm3(), l.removed_mm3(), 1e-3)


func test_vibracion_de_la_barra() -> void:
	var l := drilled()
	l.set_tool(BORE)
	var c: Dictionary = l.chatter_now()
	close(c["ld"], 4.0, 1e-9)
	assert_true(c["mode_hz"] > 1000.0, str(c["mode_hz"]))
	assert_true(str(c["explanation"]).contains("barra"))


func test_rapidez() -> void:
	var l := drilled()
	var t0 := Time.get_ticks_usec()
	l.set_tool(BORE)
	l.load_moves([TL.sp(1, 1200.0), TL.g0(2, 22.0, 2.0), TL.g1(3, 22.0, -30.0, 0.1)])
	var r: Dictionary = l.run_to_end()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	assert_true(ms < 1000.0 * r["t_s"] * 0.5, "más rápido que el tiempo real: %.0f ms para %.1f s" % [ms, r["t_s"]])
