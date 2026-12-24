## Tutorial guiado de afilado (core/taller/sharpening_guide.gd, sharpening_recipes.gd y mr13b.gd): cada receta se juega
## entera pulsando solo lo que señala el tutorial y tiene que acabar bien afilada; los ángulos son los de sharpening.gd; el
## procedimiento de la MR-13B sigue su manual y dice por qué no deja hacer algo.
extends "res://tests/case.gd"

const Guide = preload("res://core/taller/sharpening_guide.gd")
const Recipes = preload("res://core/taller/sharpening_recipes.gd")
const Mr13b = preload("res://core/taller/mr13b.gd")
const Sim = preload("res://core/taller/sharpening_sim.gd")
const Machines = preload("res://core/taller/sharpening_machines.gd")
const Sharpening = preload("res://core/taller/sharpening.gd")
const Target = preload("res://core/shared/guide_target.gd")

const MAX_STEPS := 90
## Un filo corto con una sola sección: cada punto pasa bajo la muela el mismo tiempo, así que el resultado es el mismo y la
## prueba tarda la décima parte.
const SHORT := { "sections": 1, "length_mm": 25.0 }


## Juega una receta con lo que dice el tutorial. Devuelve { grade, steps (ids), snap }.
func _play(id: String) -> Dictionary:
	var g := Guide.new()
	var mr := Mr13b.new()
	var sim := Sim.new({ "tool": { "kind": "fresa" } })
	var speed := 1.0
	var ids: Array = []
	g.begin(id)
	var snap := sim.snapshot()
	for i in MAX_STEPS:
		mr.sync(snap["setup"]["tool"])
		var t := g.target({ "snap": snap, "mr": mr, "speed": speed })
		assert_true(Target.is_valid(t), "%s: objetivo válido (%s)" % [id, str(t["id"])])
		assert_true(str(t["title"]) != "" and str(t["text"]).length() > 20, "%s · %s: título y explicación" % [id, str(t["id"])])
		assert_false(ids.size() > 0 and ids[ids.size() - 1] == t["id"], "%s: el paso «%s» no avanza" % [id, str(t["id"])])
		if ids.size() > 0 and ids[ids.size() - 1] == t["id"]:
			break
		ids.append(t["id"])
		if bool(t["done"]):
			break
		if bool(t["wait"]):
			if bool(snap["running"]):
				while not sim.is_finished():
					sim.advance(1.0)
			else:
				mr.step(20.0)
		else:
			var args: Array = t["args"]
			match str(t["op"]):
				"next":
					g.next()
				"configure":
					var p: Dictionary = (args[0] as Dictionary).duplicate(true)
					if p.has("tool") and str(p["tool"]["kind"]) in ["cuchillo", "hacha", "cortacesped"]:
						(p["tool"] as Dictionary).merge(SHORT, true)
					sim.configure(p)
				"start":
					if str(g.recipe["machine"]) == Recipes.MR:
						assert_eq(mr.missing(float(snap["setup"]["tool"]["point_deg"])), "", "%s: la máquina está lista al afilar" % id)
					sim.start()
				"speed":
					speed = float(args[0])
				"mr":
					assert_eq(str(mr.callv(args[0], args.slice(1))), "", "%s: %s sin pegas" % [id, str(args[0])])
				_:
					assert_true(false, "%s: orden desconocida «%s»" % [id, str(t["op"])])
		snap = sim.snapshot()
	return { "ids": ids, "snap": snap, "grade": snap["report"].get("grade"), "mr": mr }


func _check(group: String, from := 0, to := 99) -> void:
	var rs := Recipes.in_group(group)
	for i in rs.size():
		if i < from or i >= to:
			continue
		var r: Dictionary = rs[i]
		var o := _play(str(r["id"]))
		assert_eq((o["ids"] as Array)[-1], "fin", "%s: se llega al final" % str(r["id"]))
		if (r["tool"] as Dictionary).is_empty():
			continue
		var g: Variant = o["grade"]
		var why: Array = (o["snap"]["report"]["criteria"] as Array).map(func(c: Dictionary) -> String: return str(c["text"]))
		assert_true(g != null and float(g) >= 9.0, "%s: nota %s (%s)" % [str(r["id"]), str(g), " · ".join(why)])
		assert_false(bool(o["snap"]["burned"]), "%s: sin quemar" % str(r["id"]))


func test_empieza_aqui() -> void:
	_check("cero")


func test_brocas_gruesas() -> void:
	_check("brocas", 0, 6)


func test_brocas_finas_y_agujas() -> void:
	_check("brocas", 6)


func test_cuchillos_primeros() -> void:
	_check("cuchillos", 0, 5)


func test_cuchillos_ultimos() -> void:
	_check("cuchillos", 5)


func test_hacha_cesped_y_fresa() -> void:
	_check("otros")


## De la más gruesa a la más fina, con ids únicos, máquinas y muelas que existen y sirven.
func test_recetas() -> void:
	var seen := {}
	var last := 1e9
	for r: Dictionary in Recipes.RECIPES:
		assert_false(seen.has(r["id"]), "id único: %s" % r["id"])
		seen[r["id"]] = true
		if (r["tool"] as Dictionary).is_empty():
			continue
		var kind := str(r["tool"]["kind"])
		var fit := str(Machines.suitability(str(r["machine"]), kind)["fit"])
		assert_true(fit != "no" and fit != "", "%s: la máquina sirve (%s)" % [r["id"], fit])
		if str(r["wheel"]) != "":
			assert_false(Machines.wheel(str(r["machine"]), str(r["wheel"])).is_empty(), "%s: la muela existe" % r["id"])
			assert_true(Machines.abrasive_suits(str(Machines.wheel(str(r["machine"]), str(r["wheel"]))["abrasive_id"]), str(r["tool"].get("steel_id", "acero"))), "%s: abrasivo para su material" % r["id"])
		if str(r["group"]) == "brocas" and kind == "broca":
			assert_true(float(r["tool"]["diameter_mm"]) <= last, "%s: de gruesa a fina" % r["id"])
			last = float(r["tool"]["diameter_mm"])
			var pt: Dictionary = Sharpening.drill_angles(r["tool"])["point"]
			assert_true(absf(float(r["tool"]["point_deg"]) - float(pt["value"])) <= 5.0, "%s: punta de sharpening.gd" % r["id"])
			assert_eq(str(r["machine"]) == Recipes.MR, Mr13b.fits(float(r["tool"]["diameter_mm"])), "%s: en la MR-13B si cabe" % r["id"])
		# el nombre dice el mismo ángulo que se usa
		if kind == "cuchillo" and str(r["group"]) == "cuchillos":
			assert_true(str(r["name"]).contains(Guide._n(Guide.angle_of(r)) + "°"), "%s: el ángulo del nombre es el de sharpening.gd" % r["id"])
		assert_true(Guide.cheat(r).size() >= 4, "%s: chuleta" % r["id"])


## La MR-13B: cada cosa a su tiempo, y con la frase de por qué no.
func test_mr13b_procedimiento() -> void:
	var m := Mr13b.new()
	m.sync({ "kind": "broca", "diameter_mm": 8.0, "steel_id": "m2" })
	assert_eq(m.missing(118.0), "pinza", "primero la pinza")
	assert_true(m.align() != "", "sin broca no se alinea")
	m.choose_collet(6)
	assert_true(m.insert().contains("de 8"), "en la de 6 no entra")
	m.choose_collet(10)
	assert_true(m.insert().contains("no aprieta"), "la de 10 no aprieta")
	m.choose_collet(8)
	assert_eq(m.insert(), "", "en la de 8, sí")
	assert_eq(m.station(false), "mesa", "en la mesa")
	assert_eq(m.missing(118.0), "mando", "mando en 3 para una de 8")
	m.set_dial(5.0)
	m.align()
	assert_true(m.lip_tilt_deg() < 0.0 and m.lip_text().contains("sube"), "manual: labio hacia abajo, subir el número: %s" % m.lip_text())
	m.set_dial(11.0)
	m.align()
	assert_true(m.lip_text().contains("baja el"), "labio hacia arriba, bajar el número: %s" % m.lip_text())
	m.set_dial(8.0)
	m.align()
	assert_true(m.lip_text().contains("bien"), "en su número, bien")
	assert_eq(m.missing(118.0), "angulo", "la escala, sin poner")
	m.set_angle(118.0)
	assert_eq(m.missing(118.0), "encender", "falta encender")
	assert_true(m.start_split(0) != "", "apagada no afina")
	m.set_power(true)
	m.step(5.0)
	assert_eq(m.missing(118.0), "esperar", "10 s para estabilizarse")
	m.step(5.0)
	assert_eq(m.missing(118.0), "", "lista")
	assert_eq(m.station(false), "punta", "en el puerto del ángulo")
	assert_eq(m.start_split(0), "", "lado 1")
	assert_true(bool(m.view_state(false)["contact"]) and m.station(false) == "alma", "tocando en el puerto de arriba")
	m.step(Mr13b.SPLIT_S)
	m.start_split(1)
	m.step(Mr13b.SPLIT_S)
	assert_true(m.split_done(), "los dos lados")
	assert_true(m.clean() != "", "encendida no se limpia")
	m.set_power(false)
	assert_eq(m.clean(), "", "limpia")
	# otra broca: se empieza de nuevo; fuera de medida, no se monta
	m.sync({ "kind": "broca", "diameter_mm": 2.0, "steel_id": "m2" })
	assert_eq(m.missing(118.0), "medida", "Ø2 no cabe")
	assert_true(m.prepare(118.0) != "", "ni preparándola")
	m.sync({ "kind": "broca", "diameter_mm": 8.5, "steel_id": "m2" })
	assert_eq(Mr13b.collet_for(8.5), 9, "Ø8,5 en la de 9")
	assert_eq(m.prepare(135.0), "", "preparar todo")
	assert_eq(m.missing(135.0), "", "y queda lista")


## Tocar algo por el camino no rompe el tutorial: vuelve a pedir lo que falta.
func test_se_recoloca() -> void:
	var g := Guide.new()
	var mr := Mr13b.new()
	var sim := Sim.new({ "tool": { "kind": "cuchillo" } })
	g.begin("b8")
	var ctx := { "snap": sim.snapshot(), "mr": mr, "speed": 1.0 }
	assert_eq(g.target(ctx)["id"], "herramienta", "empieza por la herramienta")
	sim.configure({ "tool": Guide.tool_of(g.recipe), "machine_id": Recipes.MR })
	ctx["snap"] = sim.snapshot()
	mr.sync(ctx["snap"]["setup"]["tool"])
	assert_eq(g.target(ctx)["id"], "mr:pinza:8", "la pinza")
	mr.prepare(118.0)
	assert_eq(g.target(ctx)["id"], "mano:passes", "con todo preparado, la mano")
	mr.set_dial(4.0)
	assert_eq(g.target(ctx)["id"], "mr:mando", "mando movido: lo vuelve a pedir")
	sim.configure({ "tool": { "diameter_mm": 5.0 } })
	ctx["snap"] = sim.snapshot()
	assert_eq(g.target(ctx)["id"], "herramienta", "otra broca: vuelve a la de la receta")
	g.stop()
	assert_false(bool(g.target(ctx)["on"]), "apagado, nada que señalar")
