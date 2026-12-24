## Taller industrial · tutorial guiado de afilado, botón a botón. Sin nodos y determinista: con la receta elegida
## (sharpening_recipes.gd), la última instantánea de sharpening_sim.gd y el procedimiento de la MR-13B (mr13b.gd), dice qué
## hay que pulsar ahora y con qué valor. No guarda por dónde vas: compara lo que hay con lo que pide la receta y señala lo
## primero que no coincide, así que se puede tocar cualquier cosa por el camino y el tutorial se recoloca solo.
##
## Uso: var g = Guide.new(); g.begin("b8"); var t := g.target(ctx)   con ctx = { snap, mr (Mr13b), speed }
##   t es un objetivo de core/shared/guide_target.gd y además: title, text (la explicación del paso), index, total, wait
##   (no hay nada que pulsar: esperar) y done (tutorial terminado).
## Órdenes (op, args): next · configure [ajustes] · start · speed [n] · mr [método, args…]. Las mismas que mandan los
## controles de la página: un test juega cada receta pulsando solo lo que señala el tutorial.
extends RefCounted

const Target = preload("res://core/shared/guide_target.gd")
const Recipes = preload("res://core/taller/sharpening_recipes.gd")
const Mr13b = preload("res://core/taller/mr13b.gd")
const Machines = preload("res://core/taller/sharpening_machines.gd")
const Sharpening = preload("res://core/taller/sharpening.gd")
const Js = preload("res://core/shared/js.gd")

## Velocidad de simulación que se propone en los programas largos.
const FAST := 10.0
const WHEEL_TEXT := { "sg250": "la piedra", "df250": "la muela de diamante", "cbn": "CBN, la de serie", "sdc": "SDC, la de diamante", "la220": "el cuero" }
const HAND_KEYS := ["force_n", "hold_s", "passes", "rest_s", "sweep_mm_s"]
const HAND_NAME := { "force_n": "la fuerza", "hold_s": "lo que dura cada toque", "passes": "las pasadas", "rest_s": "el descanso entre pasadas", "sweep_mm_s": "la velocidad de la pasada" }
const HAND_WHY := {
	"force_n": "Apretar más no afila más deprisa: calienta y deja el filo peor.",
	"hold_s": "Es el tiempo que la herramienta toca la muela cada vez.",
	"passes": "Una pasada es un toque. Se van alternando los dos lados.",
	"rest_s": "Descansar deja que el metal se enfríe.",
	"sweep_mm_s": "Lo rápido que recorres el filo de punta a punta.",
}
const HAND_TOL := { "force_n": 0.26, "hold_s": 0.06, "passes": 0.5, "rest_s": 0.06, "sweep_mm_s": 0.6 }

var active := false
var recipe: Dictionary = {}
var page := 0


func begin(id: String) -> void:
	recipe = Recipes.by_id(id)
	page = 0
	active = not recipe.is_empty()


func stop() -> void:
	active = false


func next() -> void:
	page += 1


## La herramienta de la receta con todo lo que la define (con el ángulo del bisel o de la punta).
static func tool_of(r: Dictionary) -> Dictionary:
	var t: Dictionary = (r["tool"] as Dictionary).duplicate()
	if str(t.get("kind", "")) in ["cuchillo", "hacha"]:
		t["bevel_deg"] = angle_of(r)
	return t


## Ángulo de la receta: por lado en un filo, de punta en una broca, incidencia primaria en una fresa (sharpening.gd).
static func angle_of(r: Dictionary) -> float:
	var t: Dictionary = r["tool"]
	match str(t.get("kind", "")):
		"cuchillo", "hacha":
			var use := "hacha" if str(t["kind"]) == "hacha" else str(t.get("use", "cocina"))
			return float(Sharpening.knife_angles({ "style": t.get("style", "occidental"), "use": use })["per_side"]["value"])
		"cortacesped":
			return float(t["bevel_deg"])
		"broca", "punta":
			return float(t["point_deg"])
		"fresa":
			return float(Sharpening.mill_angles({ "work_material": "acero", "diameter_mm": t["diameter_mm"] })["primary_clearance"]["value"])
	return 0.0


## La mano de la receta: lo que se da por puesto al coger la herramienta (sin ello, el ángulo y el sentido de antes).
static func hand_of(r: Dictionary) -> Dictionary:
	var h: Dictionary = (r["hand"] as Dictionary).duplicate()
	if str(r["tool"].get("kind", "")) in ["cuchillo", "hacha", "cortacesped"]:
		h["angle_deg"] = angle_of(r)
	return h


## Chuleta de la receta: [[nombre, valor], …].
static func cheat(r: Dictionary) -> Array:
	if r.is_empty() or (r["tool"] as Dictionary).is_empty():
		return []
	var kind := str(r["tool"]["kind"])
	var a := angle_of(r)
	var out: Array = []
	match kind:
		"broca":
			out.append(["Ángulo", "%s° de punta (%s° por labio)" % [_n(a), _n(a / 2.0)]])
		"punta":
			out.append(["Ángulo", "%s° de punta (%s° por lado)" % [_n(a), _n(a / 2.0)]])
		"cuchillo", "hacha":
			out.append(["Ángulo", "%s° por lado (%s° en total)" % [_n(a), _n(a * 2.0)]])
		"cortacesped":
			out.append(["Ángulo", "%s° por un solo lado" % _n(a)])
		_:
			out.append(["Ángulo", "%s° pegado al filo" % _n(a)])
	out.append(["Máquina", str(Machines.MACHINES[r["machine"]]["name"]).get_slice(" (", 0)])
	var h: Dictionary = r["hand"]
	var kg := float(h["force_n"]) / 9.81
	out.append(["Fuerza", "%s N (como %s)" % [_n(float(h["force_n"])), ("%s kg" % _n(snappedf(kg, 0.1))) if kg >= 0.95 else ("%s g" % Js.to_fixed(roundf(kg * 100.0) * 10.0, 0))]])
	out.append(["Pasadas", "%d%s" % [int(h["passes"]), (" · %s s por toque" % _n(float(h["hold_s"]))) if h.has("hold_s") else ""]])
	if str(r["machine"]) == Recipes.MR:
		out.append(["Pinza y mando", "%d" % Mr13b.collet_for(float(r["tool"]["diameter_mm"]))])
	if int(r["leather"]) > 0:
		out.append(["Cuero", "%d pasadas" % int(r["leather"])])
	return out


## El objetivo de ahora.
func target(ctx: Dictionary) -> Dictionary:
	if not active:
		return _off()
	var steps := _steps(ctx)
	for i in steps.size():
		var s: Dictionary = steps[i]
		if not bool(s["ok"]):
			return _finish(s, i, steps.size())
	return _finish(steps[steps.size() - 1], steps.size() - 1, steps.size())


func _off() -> Dictionary:
	var t := Target.off()
	t.merge({ "title": "", "text": "", "index": 0, "total": 0, "wait": false, "done": false })
	return t


func _finish(s: Dictionary, i: int, n: int) -> Dictionary:
	var t := Target.make(str(s["id"]), str(s.get("where", "panel")), str(s.get("view", "")), str(s["label"]), str(s["hint"]), str(s.get("value", "")),
		"", str(s.get("panel", s["id"])), str(s.get("op", "")), s.get("args", []), str(s["id"]))
	t.merge({ "title": s["title"], "text": s["text"], "index": i + 1, "total": n, "wait": bool(s.get("wait", false)), "done": bool(s.get("fin", false)) })
	return t


## Todos los pasos de la receta, en orden, con ok = ya está hecho.
func _steps(ctx: Dictionary) -> Array:
	var snap: Dictionary = ctx.get("snap", {})
	var out: Array = []
	var pages: Array = recipe["pages"]
	for i in pages.size():
		out.append({ "id": "leccion:%d" % i, "ok": page > i, "panel": "siguiente", "title": pages[i][0], "text": pages[i][1],
			"label": "Léelo y pulsa «Siguiente»", "hint": str(pages[i][0]), "op": "next" })
	if (recipe["tool"] as Dictionary).is_empty():
		out.append({ "id": "fin", "ok": false, "fin": true, "panel": "elegir", "title": "¡Ya sabes distinguirlas!",
			"text": "Elige ahora el tutorial de la tuya en la lista de arriba.", "label": "Elige tu broca", "hint": "Elige ahora el tutorial de tu broca." })
		return out
	var setup: Dictionary = snap.get("setup", {})
	var tool: Dictionary = setup.get("tool", {})
	var hand: Dictionary = setup.get("hand", {})
	var bevel: Dictionary = snap.get("bevel", {})
	var running := bool(snap.get("running", false))
	var honing := bool(snap.get("honing", false))
	var ran := bool((snap.get("report", {}) as Dictionary).get("ran", false))
	var fresa := str(recipe["tool"]["kind"]) == "fresa"
	var same_tool := _same_tool(tool)
	var reached := float(bevel.get("reached", 0.0)) >= 1.0 - 1e-9 or (fresa and ran and bool(snap.get("finished", false)))
	# el filo (o la punta) ya está hecho: los ajustes de antes no se vuelven a pedir
	var ground := same_tool and reached and (not running or honing)
	var busy := running and not honing and same_tool
	_step_tool(out, same_tool)
	_steps_machine(out, setup, ground, busy)
	if str(recipe["machine"]) == Recipes.MR:
		_steps_mr(out, ctx["mr"], ground, busy)
	_steps_hand(out, hand, ground, busy, recipe["hand"])
	_steps_grind(out, snap, ctx, ground, busy, ran)
	if int(recipe["leather"]) > 0:
		_steps_leather(out, snap, setup, hand, ctx, ground)
	if str(recipe["machine"]) == Recipes.MR:
		_steps_mr_after(out, ctx["mr"])
	var rep: Dictionary = snap.get("report", {})
	out.append({ "id": "fin", "ok": false, "fin": true, "panel": "elegir", "title": "¡Hecho! Nota: %s" % str(rep.get("grade_text", "—")),
		"text": "%s %s\nOjo: %s" % [str(rep.get("verdict", "")), str(recipe["trick"]), str(recipe["bad"])], "label": "Elige otro tutorial", "hint": "¡Hecho! Nota: %s. Mira el informe y elige otro." % str(rep.get("grade_text", "—")) })
	return out


func _same_tool(tool: Dictionary) -> bool:
	var want := tool_of(recipe)
	want.erase("length_mm")  # el largo del filo no cambia cómo se afila
	for k: String in want:
		var a: Variant = tool.get(k)
		var b: Variant = want[k]
		if (a is float or a is int) and (b is float or b is int):
			if absf(float(a) - float(b)) > 1e-6:
				return false
		elif str(a) != str(b):
			return false
	return true


func _step_tool(out: Array, same: bool) -> void:
	out.append({ "id": "herramienta", "ok": same, "panel": "herramienta", "title": "Coge la herramienta", "text": "%s\nPulsa el botón y la tendrás en la mano, gastada, lista para afilar." % str(recipe["why"]),
		"label": "Pulsa aquí", "hint": "Coge la herramienta: %s" % str(recipe["name"]).trim_suffix(" (desde cero)"), "op": "configure", "args": [{ "tool": tool_of(recipe) }], "view": "general" })


func _steps_machine(out: Array, setup: Dictionary, ground: bool, busy: bool) -> void:
	var mid := str(recipe["machine"])
	var m: Dictionary = Machines.MACHINES[mid]
	var name := str(m["name"]).get_slice(" (", 0)
	out.append({ "id": "maquina:" + mid, "ok": ground or busy or str(setup.get("machine_id", "")) == mid, "title": "Elige la máquina", "text": "Vamos a la %s. %s" % [name, str((m["for_tools"] as Dictionary).get(str(recipe["tool"]["kind"]), {}).get("why", ""))],
		"label": "Pulsa aquí: %s" % name, "hint": "Elige la %s" % name, "op": "configure", "args": [{ "machine_id": mid, "hand": { "direction": "contra" } }], "view": "general" })
	var w := str(recipe["wheel"])
	if w == "":
		return
	var wn := str(WHEEL_TEXT.get(w, w))
	out.append({ "id": "muela:" + w, "ok": ground or busy or str(setup.get("wheel", "")) == w, "title": "Pon la muela", "text": "La que toca es %s. Cada material pide la suya: acero, piedra o CBN; metal duro, diamante." % wn,
		"label": "Pulsa aquí: %s" % w, "hint": "Pon %s" % wn, "op": "configure", "args": [{ "wheel": w }], "view": "general" })


func _steps_mr(out: Array, mr: Mr13b, ground: bool, busy: bool) -> void:
	var d := float(recipe["tool"]["diameter_mm"])
	var done := ground or busy
	var n := Mr13b.collet_for(d)
	var mounted := done or mr.inserted
	out.append({ "id": "mr:pinza:%d" % n, "ok": mounted or mr.collet == n, "title": "Coge la pinza", "text": "La pinza es la boquilla que abraza la broca. Broca de Ø%s, pinza de %d. Está en la bandeja de delante." % [_n(d), n],
		"label": "Pulsa aquí: %d" % n, "hint": "Coge la pinza de %d" % n, "value": str(n), "op": "mr", "args": ["choose_collet", n], "view": "pinzas" })
	out.append({ "id": "mr:meter", "ok": mounted, "title": "Mete la broca", "text": "Que asome unos 35 mm, el ancho de dos dedos. Aprieta la tuerca solo un poco: aún hay que poder girar la broca con los dedos.",
		"label": "Pulsa aquí", "hint": "Mete la broca: que asomen 35 mm", "value": "35 mm", "op": "mr", "args": ["insert"], "view": "pinzas" })
	out.append({ "id": "mr:mando", "ok": done or mr.aligned or absf(mr.dial - d) <= Mr13b.DIAL_TOL, "title": "Gira el mando WEB DIAMETER", "text": "Es la rueda negra de la izquierda. Pon el mismo número que la broca: %s. Así la máquina sabe lo gordo que es el centro." % _n(d),
		"label": "Ponlo en %s" % _n(d), "hint": "Mando WEB DIAMETER: al %s" % _n(d), "value": _n(d), "op": "mr", "args": ["set_dial", d], "view": "alineador" })
	out.append({ "id": "mr:alinear", "ok": done or mr.aligned, "title": "Alinea la broca", "text": "Mete la pinza en el agujero de debajo del mando. Empuja la broca hasta el tope, gírala hasta que ya no se mueva y aprieta la tuerca del todo. El labio tiene que quedar paralelo a la ranura.",
		"label": "Pulsa aquí", "hint": "Empuja, gira hasta el tope y aprieta", "op": "mr", "args": ["align"], "view": "alineador" })
	var a := angle_of(recipe)
	out.append({ "id": "mr:angulo", "ok": done or absf(mr.angle - a) <= Mr13b.ANGLE_TOL, "title": "Pon el ángulo", "text": "%s Afloja el tornillo del soporte, gíralo hasta que la raya roja marque %s y vuelve a apretarlo." % [str(recipe["why"]), _n(a)],
		"label": "Ponlo en %s°" % _n(a), "hint": "Escala del soporte: a %s°" % _n(a), "value": "%s°" % _n(a), "op": "mr", "args": ["set_angle", a], "view": "angulo" })
	out.append({ "id": "mr:encender", "ok": done or mr.power, "title": "Enciende", "text": "¿Gafas puestas? ¿Nada suelto cerca? Interruptor rojo.",
		"label": "Pulsa aquí", "hint": "Enciende con el interruptor rojo", "op": "mr", "args": ["set_power", true], "view": "interruptor" })
	out.append({ "id": "mr:calentar", "ok": done or mr.ready(), "wait": true, "where": "scene", "panel": "mr:encender", "title": "Espera 10 segundos", "text": "La muela tiene que coger su velocidad. No la acerques todavía.",
		"label": "Espera", "hint": "Espera: %s de 10 s" % Js.to_fixed(floorf(mr.warm_s), 0), "view": "general" })


func _steps_hand(out: Array, hand: Dictionary, ground: bool, busy: bool, want: Dictionary) -> void:
	var done := ground or busy
	var kind := str(recipe["tool"]["kind"])
	if kind in ["cuchillo", "hacha", "cortacesped"]:
		var a := angle_of(recipe)
		out.append({ "id": "mano:angle_mode:plantilla", "ok": done or str(hand.get("angle_mode", "")) == "plantilla", "title": "Usa la plantilla", "text": "La plantilla sujeta la hoja siempre con la misma inclinación. A pulso, la mano baila y el filo sale redondo.",
			"label": "Pulsa aquí", "hint": "Pon «Con plantilla»", "op": "configure", "args": [{ "hand": { "angle_mode": "plantilla" } }], "view": "filo" })
		out.append({ "id": "mano:angle_deg", "ok": done or absf(float(hand.get("angle_deg", 0.0)) - a) <= 0.26, "title": "Pon el ángulo", "text": "%s° por lado. %s" % [_n(a), str(recipe["why"])],
			"label": "Llévalo a %s°" % _n(a), "hint": "Ángulo de afilado: %s° por lado" % _n(a), "value": "%s°" % _n(a), "op": "configure", "args": [{ "hand": { "angle_deg": a } }], "view": "seccion" })
	if want.has("mode"):
		out.append({ "id": "mano:mode:" + str(want["mode"]), "ok": done or str(hand.get("mode", "")) == str(want["mode"]), "title": "Con la parte de delante", "text": "Se afila con la cara redonda de la muela, no con el costado: de lado, la muela se puede romper.",
			"label": "Pulsa aquí", "hint": "Usa la periferia de la muela", "op": "configure", "args": [{ "hand": { "mode": want["mode"] } }], "view": "general" })
	for k: String in HAND_KEYS:
		if not want.has(k):
			continue
		var v := float(want[k])
		var vt := _hand_value(k, v)
		out.append({ "id": "mano:" + k, "ok": done or absf(float(hand.get(k, -1.0)) - v) <= float(HAND_TOL[k]), "title": "Ajusta %s" % str(HAND_NAME[k]), "text": "Pon %s en %s. %s" % [str(HAND_NAME[k]), vt, str(HAND_WHY[k])],
			"label": "Llévalo a %s" % vt, "hint": "Pon %s en %s" % [str(HAND_NAME[k]), vt], "value": vt, "op": "configure", "args": [{ "hand": { k: want[k] } }], "view": "filo" })


func _steps_grind(out: Array, snap: Dictionary, ctx: Dictionary, ground: bool, busy: bool, ran: bool) -> void:
	var edge := str(recipe["tool"]["kind"]) in ["cuchillo", "hacha", "cortacesped"]
	var again := ran and not ground and not busy and _same_tool((snap.get("setup", {}) as Dictionary).get("tool", {}))
	out.append({ "id": "afilar", "ok": ground or busy, "title": "Una tanda más" if again else "¡A afilar!", "text": ("Todavía queda metal gastado. Otra tanda igual y listo." if again else ("Cada pasada recorre todo el filo, una cara y luego la otra." if edge else "Un toque por lado, siempre en pares. Mueve despacio hasta que casi deje de sonar: ahí ya no hay más que quitar.")),
		"label": "Pulsa «Afilar»", "hint": "Pulsa «Afilar»", "op": "start", "view": "filo" })
	_wait_steps(out, snap, ctx, ground, busy, "la punta" if not edge else "el filo")


## Esperar a que acabe el programa: si es largo, antes se propone acelerar la simulación.
func _wait_steps(out: Array, snap: Dictionary, ctx: Dictionary, done: bool, busy: bool, what: String) -> void:
	var fast := bool(recipe["fast"])
	if fast:
		out.append({ "id": "vel", "ok": done or float(ctx.get("speed", 1.0)) >= FAST - 1e-6 or not busy, "title": "Acelera el reloj", "text": "De verdad esto son varios minutos. En el simulador puedes ir a cámara rápida.",
			"label": "Pulsa ×10", "hint": "Pulsa ×10 para no esperar", "op": "speed", "args": [FAST], "view": "filo" })
	out.append({ "id": "espera", "ok": done, "wait": true, "where": "scene", "panel": "afilar", "title": "Mira cómo trabaja", "text": "Fíjate en la temperatura: si se dispara, el acero se ablanda. Aquí la fuerza y el tiempo ya están elegidos para que no pase.",
		"label": "Trabajando", "hint": "Afilando %s: pasada %d de %d" % [what, int(snap.get("pass", 0)), int(snap.get("passes", 0))], "view": "filo" })


func _steps_leather(out: Array, snap: Dictionary, setup: Dictionary, hand: Dictionary, ctx: Dictionary, ground: bool) -> void:
	var bevel: Dictionary = snap.get("bevel", {})
	var clean := ground and float(bevel.get("burr", 0.0)) <= 0.0 and float(bevel.get("burr_removed", 0.0)) > 0.0
	var honing := bool(snap.get("honing", false))
	var busy := ground and bool(snap.get("running", false)) and honing
	var ok := clean or busy
	var leather := _leather_id(str(recipe["machine"]))
	out.append({ "id": "muela:" + leather, "ok": ok or honing, "title": "Ahora, el cuero", "text": "Pasa la uña de canto desde el lomo hacia el filo, sin tocar el corte: se engancha en un hilillo. Es la rebaba, la señal de que el filo está hecho. El cuero con pasta la quita y lo deja fino.",
		"label": "Pulsa aquí: %s" % leather, "hint": "Cambia a la rueda de cuero", "op": "configure", "args": [{ "wheel": leather }], "view": "general" })
	out.append({ "id": "mano:direction:a_favor", "ok": ok or str(hand.get("direction", "")) == "a_favor", "title": "Al revés que en la piedra", "text": "En el cuero, la rueda tiene que girar alejándose del filo. Si no, el filo se clava y corta el cuero.",
		"label": "Pulsa aquí", "hint": "Pon «Muela alejándose del filo»", "op": "configure", "args": [{ "hand": { "direction": "a_favor" } }], "view": "filo" })
	var n := int(recipe["leather"])
	out.append({ "id": "mano:passes", "ok": ok or int(hand.get("passes", 0)) == n, "title": "Pasadas por el cuero", "text": "Con %d basta: unas pocas por cada cara, sin apretar." % n,
		"label": "Llévalo a %d" % n, "hint": "Pon las pasadas en %d" % n, "value": str(n), "op": "configure", "args": [{ "hand": { "passes": n } }], "view": "filo" })
	out.append({ "id": "afilar", "ok": ok, "title": "Asienta el filo", "text": "Lo mismo que antes, pero en el cuero.",
		"label": "Pulsa «Afilar»", "hint": "Pulsa «Afilar» otra vez, ahora en el cuero", "op": "start", "view": "filo" })
	_wait_steps(out, snap, ctx, clean, busy, "el filo en el cuero")
	if setup.is_empty():
		return


func _steps_mr_after(out: Array, mr: Mr13b) -> void:
	var done := mr.split_done()
	out.append({ "id": "mr:pasador:4-5", "ok": done or (mr.pin == "4-5" and mr.splitting < 0 or mr.splitting >= 0), "title": "Pon el pasador", "text": "Para afinar el centro, el pasador va en 4 y 5: es la posición normal.",
		"label": "Pulsa aquí: 4-5", "hint": "Pasador en 4 y 5", "op": "mr", "args": ["set_pin", "4-5"], "view": "alma" })
	for side in 2:
		var s_done: bool = done or float(mr.split[side]) >= 1.0
		var on := mr.splitting == side
		out.append({ "id": "mr:lado:%d" % side, "ok": s_done or on, "title": "Afina el centro, lado %d" % (side + 1), "text": "Mete la pinza de pie en el agujero de arriba, con la ranura en el pasador. Quita un poco del puente del centro: la broca entrará sola, sin patinar.%s" % ("" if side == 0 else " Media vuelta y lo mismo."),
			"label": "Pulsa aquí", "hint": "Agujero de arriba, lado %d" % (side + 1), "op": "mr", "args": ["start_split", side], "view": "alma" })
		out.append({ "id": "mr:sonar:%d" % side, "ok": s_done, "wait": true, "where": "scene", "panel": "mr:lado:%d" % side, "title": "Hasta que deje de sonar", "text": "Muévela despacio, a un lado y al otro. Cuando ya no suena, no queda nada que quitar.",
			"label": "Trabajando", "hint": "Lado %d: %d %%" % [side + 1, int(float(mr.split[side]) * 100.0)], "view": "alma" })
	out.append({ "id": "mr:apagar", "ok": done and not mr.power, "panel": "mr:encender", "title": "Apaga", "text": "Y espera a que se pare sola. Nunca la frenes con la mano.",
		"label": "Pulsa aquí", "hint": "Apaga la máquina", "op": "mr", "args": ["set_power", false], "view": "interruptor" })
	out.append({ "id": "mr:limpiar", "ok": mr.cleaned, "title": "Saca la broca y limpia", "text": "Sopla el polvo de la muela y de los agujeros. Si se acumula, la siguiente broca se alinea mal.",
		"label": "Pulsa aquí", "hint": "Saca la broca y limpia el polvo", "op": "mr", "args": ["clean"], "view": "general" })


static func _leather_id(machine: String) -> String:
	for w: Dictionary in Machines.MACHINES[machine]["wheels"]:
		if bool(w["honing"]):
			return str(w["id"])
	return ""


static func _hand_value(k: String, v: float) -> String:
	match k:
		"force_n":
			return "%s N" % _n(v)
		"passes":
			return _n(v)
		"sweep_mm_s":
			return "%s mm/s" % _n(v)
	return "%s s" % _n(v)


static func _n(v: float) -> String:
	return Js.to_fixed(v, 0 if absf(v - roundf(v)) < 1e-6 else 1).replace(".", ",")
