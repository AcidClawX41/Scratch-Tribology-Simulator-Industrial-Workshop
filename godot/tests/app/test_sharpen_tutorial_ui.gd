## El tutorial de afilado en la página de la afiladora, sin ventana: se juega pulsando de verdad el control que señala el
## guiado (un botón, una ficha o un deslizador) y se llega al final con buena nota. Además: se apaga y se enciende, «Hazlo
## por mí», los mandos de la MR-13B en uso libre y su aviso cuando falta algo, y el estado que recibe la escena 3D.
extends "res://tests/case.gd"

const Page = preload("res://app/taller/ui/sharpener_page.gd")
const WorkshopState = preload("res://core/taller/workshop_state.gd")
const Recipes = preload("res://core/taller/sharpening_recipes.gd")
const FRAME := 1.0 / 30.0


func _page() -> Control:
	var p: Control = Page.new()
	p.call("build", WorkshopState.new())
	return p


## Usa el control señalado como lo haría una persona. Devuelve si había algo que usar.
func _use(p: Control, t: Dictionary) -> bool:
	var node: Control = p.call("guide_node", str(t["panel"]))
	assert_true(node != null, "%s: hay un control que señalar («%s»)" % [str(t["id"]), str(t["panel"])])
	if node == null:
		return false
	if node is Button:
		(node as Button).pressed.emit()
		return true
	var sliders := node.find_children("*", "HSlider", true, false)
	assert_eq(sliders.size(), 1, "%s: su deslizador" % str(t["id"]))
	var v: Variant = (t["args"] as Array)[-1]
	if v is Dictionary:
		v = ((v as Dictionary)["hand"] as Dictionary).values()[0]
	# (fuera del árbol, un Range no avisa al cambiar de valor: se avisa a mano)
	(sliders[0] as HSlider).set_value_no_signal(float(v))
	(sliders[0] as HSlider).value_changed.emit((sliders[0] as HSlider).value)
	return true


func _play(id: String) -> void:
	var p := _page()
	p.call("start_tutorial", id)
	var last := ""
	for i in 80:
		var t: Dictionary = p.get("_target")
		if bool(t["done"]):
			break
		assert_true(str(t["id"]) != last, "%s: «%s» no avanza" % [id, last])
		if str(t["id"]) == last:
			break
		last = str(t["id"])
		if bool(t["wait"]):
			var n := 0
			while str((p.get("_target") as Dictionary)["id"]) == last and n < 6000:
				p.call("tick", FRAME)
				n += 1
			continue
		if not _use(p, t):
			break
		if last == "herramienta" and str(p.call("latest")["kind"]) == "cuchillo":
			p.call("apply", { "tool": { "length_mm": 25.0, "sections": 1 } })
		p.call("tick", FRAME)
	assert_true(bool((p.get("_target") as Dictionary)["done"]), "%s: se termina el tutorial" % id)
	if not (Recipes.by_id(id)["tool"] as Dictionary).is_empty():
		assert_true(float(p.call("latest")["report"].get("grade", 0.0)) >= 9.0, "%s: nota %s" % [id, str(p.call("latest")["report"].get("grade_text"))])
	p.free()


func test_primera_broca_pulsando_lo_senalado() -> void:
	_play("primera_broca")


func test_aguja_y_leccion() -> void:
	_play("aguja_md")
	_play("cual_es")


func test_navaja_pulsando_lo_senalado() -> void:
	_play("k_bolsillo")


func test_se_apaga_y_se_enciende() -> void:
	var p := _page()
	var tut: Control = p.get("tutorial")
	assert_false((tut.get("dock") as Control).visible, "sin empezar, solo la elección")
	assert_false((p.get("overlay") as Control).visible, "y nada señalado")
	(tut.get("go_button") as Button).pressed.emit()
	assert_true((tut.get("dock") as Control).visible and (p.get("overlay") as Control).visible, "«Empezar» enseña el primer paso")
	(tut.get("next_button") as Button).pressed.emit()
	assert_eq(str((p.get("_target") as Dictionary)["id"]), "leccion:1", "«Siguiente» pasa de lección")
	(tut.get("guided_toggle") as Button).toggled.emit(false)
	assert_false((p.get("overlay") as Control).visible, "sin guiado con zoom, no señala")
	assert_true((tut.get("dock") as Control).visible, "pero el paso se sigue leyendo")
	(tut.get("toggle") as Button).toggled.emit(false)
	assert_false((tut.get("content") as Control).visible, "apagado, solo queda el interruptor")
	assert_false(bool((p.get("_target") as Dictionary)["on"]), "y nada que señalar")
	(tut.get("toggle") as Button).toggled.emit(true)
	assert_true((tut.get("go_button") as Button).visible, "encendido, se vuelve a elegir")
	p.free()


## Uso libre: sin preparar, «Afilar» dice qué falta; «Preparar todo» la deja lista.
func test_mr13b_en_uso_libre() -> void:
	var p := _page()
	p.call("_on_kind", "broca")
	p.call("_on_machine", "mrcm_mr_13b")
	p.call("tick", FRAME)
	var card: Control = p.get("mr_card")
	assert_true(card.visible, "sus mandos salen con la máquina")
	(p.get("btn_start") as Button).pressed.emit()
	assert_false(bool(p.call("latest")["running"]), "sin preparar no arranca")
	assert_true((card.get("notice") as Label).text.contains("pinza"), "y dice qué falta: %s" % (card.get("notice") as Label).text)
	(card.get("prepare_button") as Button).pressed.emit()
	(p.get("btn_start") as Button).pressed.emit()
	assert_true(bool(p.call("latest")["running"]), "preparada, arranca")
	assert_eq(str(p.call("_state3d")["station"]), "punta", "la escena: en el puerto del ángulo")
	assert_eq(float(p.call("_state3d")["angle_deg"]), 118.0, "la escena: el ángulo de punta entero, no la mitad")
	p.call("_on_start")
	assert_true(not (p.call("sound_input") as Dictionary).is_empty(), "encendida sin tocar, se sigue oyendo")
	p.call("mr_order", ["set_power", false])
	assert_true((p.call("sound_input") as Dictionary).is_empty(), "apagada, silencio")
	p.call("mr_order", ["set_angle", 135.0])
	assert_eq(float(p.call("latest")["setup"]["tool"]["point_deg"]), 135.0, "la punta sale con el ángulo de la escala")
	p.call("_on_machine", "einhell_tc_bg_150")
	p.call("tick", FRAME)
	assert_false(card.visible, "en otra máquina, no salen")
	p.free()
