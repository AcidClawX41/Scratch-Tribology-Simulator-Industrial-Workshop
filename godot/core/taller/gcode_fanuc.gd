## Taller · dialecto Fanuc T (Series 0i-F, sistema «A» de códigos G): lector e intérprete → el mismo IR que gcode.gd.
##
## La sintaxis y los ciclos salen del manual del operador FANUC Series 0i-MODEL F para torno, B-64604EN-1/01 (páginas en
## gcode_dialects.gd y docs/taller/torno-interior-fanuc.md). Lo que cambia respecto al Fagor 8055 T:
## - Comentarios entre paréntesis; «%», «O1234» y «;» (fin de bloque) se admiten. Las palabras van en cualquier orden.
## - X y Z absolutas, U y W incrementales (no hay G90/G91). X y U en diámetro; R e I, en radio.
## - Una cota SIN punto decimal son milésimas: X50 = 0,050 mm. Se avisa: es el despiste más típico.
## - F en mm/rev (G99, al encender en este simulador) o mm/min (G98). G50 S es el tope de rpm.
## - T0101: herramienta 1 con el corrector 1. G04 X/U en segundos o P en milisegundos.
## - Ciclos: G90 (cilindrar), G94 (refrentar), G92 (roscar), G71 y G72 (desbaste) con G70 (acabado), G74 (taladrar con
##   pasos) y G76 (roscar en varias pasadas); G32 rosca bloque a bloque. Subprogramas M98 P / M99.
## Las trayectorias de los ciclos las calcula gcode_cycles.gd, el mismo motor del Fagor. Diferencia conocida: en G71 la
## retirada a 45° de cada pasada (R) va aquí en rápido y en el Fanuc, al avance de corte.
extends "res://core/taller/gcode.gd"

const PH2 := "no soportado en este simulador"
const ANGLES := [80, 60, 55, 30, 29, 0]  # ángulos de herramienta que admite G76 (p. 82)
const CHAMFER_PITCHES := 1.0  # salida de rosca de G92 en pasos (parámetro 5130; el valor es una estimación)
const F_GROUP := {
	0: "g1", 1: "g1", 2: "g1", 3: "g1", 32: "g1", 90: "g1", 92: "g1", 94: "g1", 4: "g0", 28: "g0", 50: "g0",
	70: "g0", 71: "g0", 72: "g0", 74: "g0", 76: "g0", 20: "unit", 21: "unit", 40: "comp", 41: "comp", 42: "comp",
	96: "css", 97: "css", 98: "feed", 99: "feed", 18: "plane", 54: "wcs", 80: "drill", 53: "g0",
}
const F_M := [0, 1, 2, 3, 4, 5, 8, 9, 30, 98, 99]
const F_LETTERS := "GXZUWIKRPQFSTMO"

var simple := 0  # ciclo modal activo del grupo 01: 0, 90, 92 o 94
var simple_p := {}  # cotas modales del ciclo: x, z, r
var g71 := { "d": 0.0, "e": 0.0 }  # Δd y retirada del primer bloque de G71/G72
var g74_e := 0.0
var g76 := { "m": 1, "r": 0, "a": 60, "dmin": 0.0, "fin": 0.0 }
var labels := {}  # número O → índice del bloque
var prev_motion := "G00"
var home := { "r": 0.0, "z": 0.0 }  # punto de referencia de G28: donde empieza la punta


## Lee un programa Fanuc. Mismo formato que parse_program() de gcode.gd; un bloque «O1234» lleva o = 1234.
static func parse_fanuc(text: String) -> Dictionary:
	var out := { "blocks": [], "errors": [], "warnings": [] }
	var lines := text.split("\n")
	for i in lines.size():
		if i >= MAX_LINES:
			out["errors"].append(_alarm(i + 1, -1, "program_too_long", "el programa pasa de %d líneas; el resto no se lee." % MAX_LINES))
			break
		var raw := lines[i].replace("\r", "")
		var code := ""
		var note := ""
		var depth := 0
		for k in raw.length():
			var c := raw[k]
			if c == "(":
				depth += 1
			elif c == ")" and depth > 0:
				depth -= 1
			elif depth > 0:
				note += c
			else:
				code += c
		if depth > 0:
			out["errors"].append(_alarm(i + 1, -1, "bad_comment", "falta el paréntesis de cierre del comentario."))
		code = code.strip_edges().trim_suffix(";").strip_edges()
		if code == "%" or (code == "" and note == ""):
			continue
		if code.begins_with("/"):
			code = code.substr(1)  # salto opcional de bloque: con el interruptor apagado, el bloque se ejecuta
		if code.contains("#") or code.contains("["):
			var blk := { "n": -1, "line": i + 1, "words": [], "comment": note, "text": raw, "empty": false, "ok": false }
			out["blocks"].append(blk)
			out["errors"].append(_alarm(i + 1, -1, "unsupported", "variables y expresiones de macro (#, [ ]): %s." % PH2))
			continue
		var res := _parse_line(code + ";" + note, i + 1)
		if res["block"] != null:
			res["block"]["text"] = raw
			out["blocks"].append(res["block"])
			for w in res["block"]["words"]:
				if w["letter"] == "O":
					res["block"]["o"] = int(w["value"])
		for e in res["errors"]:
			if e["code"] == "bad_char" and code.contains(","):
				e["message"] = "Línea %d: los chaflanes y redondeos automáticos (,C y ,R): %s; programa el tramo o el arco." % [i + 1, PH2]
				e["code"] = "unsupported"
			elif e["code"] == "unsupported":
				e["message"] = "Línea %d: «=» no es de este lenguaje: %s." % [i + 1, PH2]
			out["errors"].append(e)
	return out


func _run(text: String, options: Dictionary) -> Dictionary:
	_setup(options)
	motion = "G00"
	absolute = true
	diameter = true
	per_rev = true
	thread_code = "G32"
	home = { "r": pos_r, "z": pos_z }
	var parsed := parse_fanuc(text)
	blocks = parsed["blocks"]
	errors.append_array(parsed["errors"])
	for i in blocks.size():
		if blocks[i].has("o"):
			labels[int(blocks[i]["o"])] = i
			used_blocks[i] = true
	return _loop(options)


func _exec(b: Dictionary) -> void:
	var w := {}
	var gs := {}
	var ms: Array[int] = []
	for word in b["words"]:
		var letter: String = word["letter"]
		if letter == "O":
			continue
		if letter == "G":
			if word["dec_digits"] > 0 or not F_GROUP.has(int(word["value"])):
				_no_g(b, word)
				return
			var g := int(word["value"])
			var grp: String = F_GROUP[g]
			if gs.has(grp) and gs[grp] != g:
				_err(b, "incompatible_g", "G%02d y G%02d son del mismo grupo: en un bloque solo cuenta una." % [gs[grp], g])
				return
			gs[grp] = g
		elif letter == "M":
			if not F_M.has(int(word["value"])):
				_err(b, "unsupported", "M%02d: %s (la define el fabricante de la máquina)." % [int(word["value"]), PH2])
				return
			ms.append(int(word["value"]))
		elif not F_LETTERS.contains(letter):
			_err(b, "unsupported", "la letra %s: %s." % [letter, PH2])
			return
		elif w.has(letter):
			_err(b, "duplicate_word", "%s está repetida en el bloque." % letter)
			return
		else:
			w[letter] = word
	if b["words"].is_empty() or (b.has("o") and b["words"].size() == 1):
		return
	var special: int = gs.get("g0", -1)
	if special == 53:
		_err(b, "unsupported", "G53 (coordenadas de máquina): %s; para ir al punto de cambio usa G28 U0 W0 o un G00." % PH2)
		return
	inches = inches if not gs.has("unit") else gs["unit"] == 20
	if gs.has("feed"):
		per_rev = gs["feed"] == 99
	if ms.has(98):
		_call(b, w)
		return
	if ms.has(99):
		_return(b)
		return
	if special == 50:
		_g50(b, w)
		return
	if special == 4:
		_g04(b, w)
		return
	if special in [70, 71, 72, 74, 76]:
		_take_state(b, w, gs, ms)
		match special:
			70:
				_g70(b, w)
			71, 72:
				_g71(b, w, special)
			74:
				_g74(b, w)
			76:
				_g76(b, w)
		motion = motion if simple == 0 else "G00"
		_finish_m(b, ms)
		return
	if gs.has("g1"):
		var g: int = gs["g1"]
		simple = g if g in [90, 92, 94] else 0
		if simple == 0:
			motion = "G33" if g == 32 else "G%02d" % g
		else:
			simple_p = {}
	if special == 28:
		_take_state(b, w, gs, ms)
		_g28(b, w)
		_finish_m(b, ms)
		return
	if not _take_state(b, w, gs, ms):
		return
	if simple != 0:
		_simple_cycle(b, w)
	else:
		_move(b, w, gs)
	_finish_m(b, ms)


# ----- estado del bloque: F, S, T, cabezal y refrigerante -----


## Aplica F, S, T y las M del principio del bloque. En G71/G72, F, S y T son las del desbaste.
func _take_state(b: Dictionary, w: Dictionary, gs: Dictionary, ms: Array[int]) -> bool:
	if ms.has(3) and ms.has(4):
		_err(b, "incompatible_m", "M03 y M04 en el mismo bloque: el cabezal no puede girar en los dos sentidos.")
		return false
	if w.has("F"):
		feed = absf(w["F"]["value"]) * (INCH if inches else 1.0)
	if w.has("T"):
		_turret(b, w["T"])
	var old := [spindle, css, css_vc, rpm]
	if gs.has("css"):
		if gs["css"] == 97 and css and not w.has("S"):
			rpm = _css_rpm(pos_r, css_vc)
		css = gs["css"] == 96
	if w.has("S"):
		if css:
			css_vc = absf(w["S"]["value"]) * (FOOT_M if inches else 1.0)
		else:
			rpm = absf(w["S"]["value"])
			if rpm > _rpm_cap() + EPS:
				_warn(b, "rpm_clamped", "S%s pasa del tope de giro (%s rpm): el cabezal se queda en el tope." % [_num(rpm), _num(_rpm_cap())], true)
	elif css and css_vc < 0.0:
		_err(b, "g96_no_speed", "G96 sin S: programa la velocidad de corte (m/min) en el mismo bloque.")
		return false
	if ms.has(3):
		spindle = "cw"
	elif ms.has(4):
		spindle = "ccw"
	if spindle != "stop" and [spindle, css, css_vc, rpm] != old:
		if not css and rpm <= 0.0:
			_warn(b, "no_speed", "el cabezal arranca sin velocidad: falta S.", true)
		_add_spindle(b)
	for mc in ms:
		if (mc == 8 or mc == 9) and coolant != (mc == 8):
			coolant = mc == 8
			_event(b, "coolant", { "coolant": coolant })
		elif mc == 0 or mc == 1:
			_warn(b, "m00", "M%02d para el programa hasta que se pulsa MARCHA; el simulador sigue." % mc, false)
	return true


## M del final del bloque: M05, M02 y M30.
func _finish_m(b: Dictionary, ms: Array[int]) -> void:
	if ms.has(5) and spindle != "stop":
		spindle = "stop"
		_add_spindle(b)
	if ms.has(30) or ms.has(2):
		if comp_side != 0:
			_warn(b, "comp_cancelled", "el programa acaba con G41/G42 activa: anúlala con G40 al retirarte.", false)
			comp.stop()
			comp_side = 0
		if spindle != "stop":
			spindle = "stop"
			_add_spindle(b)
		_event(b, "end", {})
		ended = true


## T0101: las dos últimas cifras son el corrector y las de delante, la herramienta.
func _turret(b: Dictionary, word: Dictionary) -> void:
	var v := int(word["value"])
	if v < 100:
		_warn(b, "t_format", "T%d: en Fanuc la herramienta lleva su corrector detrás (T0101). Así solo se lee como corrector %d; se toma la herramienta %d." % [v, v, v], false)
		_select_tool(b, v, v)
		return
	var num := floori(v / 100.0)
	if v % 100 == 0:
		_warn(b, "t_no_offset", "T%04d: el corrector 00 anula las correcciones de la herramienta (radio de punta 0)." % v, false)
	if comp_side != 0:
		_err(b, "unsupported", "cambio de herramienta con G41/G42 activa: %s. Anúlala antes con G40." % PH2)
		return
	if "T%d" % num == tool_id and tool_offset == v % 100:
		return
	if "T%d" % num == tool_id and v % 100 == 0:
		tool_offset = 0  # anular el corrector al retirarse: la herramienta es la misma
		return
	_select_tool(b, num, v % 100)


func _g50(b: Dictionary, w: Dictionary) -> void:
	for k in ["X", "Z", "U", "W"]:
		if w.has(k):
			_err(b, "unsupported", "G50 con cotas (fijar el sistema de coordenadas): %s; el cero ya está en la cara acabada." % PH2)
			return
	if not w.has("S") or w["S"]["value"] <= 0.0:
		_err(b, "g92_no_s", "G50 sin S: el tope de giro se programa G50 S (rpm).")
		return
	rpm_limit = w["S"]["value"]
	if spindle != "stop":
		_add_spindle(b)


## G04 X o U en segundos, P en milisegundos y sin punto.
func _g04(b: Dictionary, w: Dictionary) -> void:
	var s := 0.0
	if w.has("P"):
		s = w["P"]["value"] / 1000.0
	elif w.has("X") or w.has("U"):
		var word: Dictionary = w["X"] if w.has("X") else w["U"]
		s = word["value"] if str(word["text"]).contains(".") else word["value"] / 1000.0
	else:
		_err(b, "g04_alone", "G04 sin tiempo: G04 X1.5 (o U1.5) son 1,5 s; G04 P1500, también (milisegundos).")
		return
	if s > 0.0:
		_event(b, "dwell", { "dwell_s": s })


## G28 U0 W0: vuelve al punto de referencia pasando por el punto intermedio. Aquí es donde empieza la punta.
func _g28(b: Dictionary, w: Dictionary) -> void:
	var t := _target(b, w)
	if comp_side != 0:
		_warn(b, "comp_cancelled", "G28 con G41/G42 activa: se anula la compensación. Prográmala con G40 antes.", false)
		comp.stop()
		comp_side = 0
	var has_x := w.has("X") or w.has("U")
	var has_z := w.has("Z") or w.has("W")
	if not has_x and not has_z:
		_err(b, "g28_axis", "G28 sin ejes: G28 U0 W0 lleva los dos al punto de referencia.")
		return
	comp.rapid(b["n"], b["line"], t.y, t.x)
	comp.rapid(b["n"], b["line"], home["z"] if has_z else t.y, home["r"] if has_x else t.x)
	pos_r = comp.tip_r
	pos_z = comp.tip_z


# ----- cotas -----


## Milímetros de una palabra: sin punto decimal son milésimas (IS-B: 0,001 mm o 0,0001 pulgadas).
func _mm(b: Dictionary, word: Dictionary) -> float:
	var v: float = word["value"]
	if str(word["text"]).contains(".") or v == 0.0:
		return v * (INCH if inches else 1.0)
	_warn(b, "no_point", "%s sin punto decimal: en Fanuc son %s mm (milésimas). Si querías %s mm, escribe %s." % [word["text"], _num(v / 1000.0), _num(v), str(word["text"]) + "."], false)
	return v / 1000.0 if not inches else v / 10000.0 * INCH


## Micras de una palabra que va siempre sin punto (P y Q de G74 y G76), en mm. NAN si lleva punto.
func _um(b: Dictionary, word: Dictionary, cycle: String) -> float:
	if str(word["text"]).contains("."):
		_err(b, "format", "%s en %s va sin punto decimal, en milésimas: %s." % [word["text"], cycle, "%s%d" % [word["letter"], int(roundf(float(word["value"]) * 1000.0))]])
		return NAN
	return absf(word["value"]) / 1000.0 if not inches else absf(word["value"]) / 10000.0 * INCH


## Punto final (r, z) del bloque: X y Z absolutas, U y W incrementales; lo que falta se queda como está.
func _target(b: Dictionary, w: Dictionary) -> Vector2:
	var r := pos_r
	var z := pos_z
	if w.has("X"):
		r = _mm(b, w["X"]) / 2.0
	elif w.has("U"):
		r = pos_r + _mm(b, w["U"]) / 2.0
	if w.has("Z"):
		z = _mm(b, w["Z"])
	elif w.has("W"):
		z = pos_z + _mm(b, w["W"])
	return Vector2(r, z)


func _axis_twice(b: Dictionary, w: Dictionary) -> bool:
	if (w.has("X") and w.has("U")) or (w.has("Z") and w.has("W")):
		_err(b, "axis_twice", "X con U, o Z con W: el mismo eje en absoluto y en incremental en un bloque.")
		return true
	return false


func _turning(b: Dictionary, what: String) -> bool:
	if spindle == "stop" or (css and css_vc <= 0.0) or (not css and rpm <= 0.0):
		_err(b, "feed_per_rev_spindle_stopped", "%s con el cabezal parado o sin velocidad: arráncalo con M03 y una S." % what)
		return false
	return true


# ----- G00, G01, G02, G03 y G32 -----


func _move(b: Dictionary, w: Dictionary, gs: Dictionary) -> void:
	if _axis_twice(b, w):
		return
	for k in ["P", "Q"]:
		if w.has(k):
			_err(b, "unsupported", "%s en este bloque: %s." % [k, PH2])
			return
	var t := _target(b, w)
	var moving := absf(t.x - pos_r) > EPS or absf(t.y - pos_z) > EPS
	var arc_words := w.has("I") or w.has("K") or w.has("R")
	var is_arc := motion == "G02" or motion == "G03"
	var center := {}
	if arc_words and not is_arc:
		_err(b, "arc_words", "I, K y R solo van con G02 o G03 (ahora está activa %s)." % ("G32" if motion == "G33" else motion))
		return
	if is_arc and (moving or arc_words):
		if not arc_words:
			_err(b, "arc_no_center", "arco sin centro: %s necesita R, o I y K." % motion)
			return
		if w.has("R") and w["R"]["value"] < 0.0:
			_err(b, "unsupported", "R negativa (arco de más de 180°): el torno no lo admite.")
			return
		if w.has("R") and (w.has("I") or w.has("K")):
			_warn(b, "arc_r_and_ik", "el arco lleva R y también I/K: en Fanuc manda R.", false)
		center = arc_center(pos_z, pos_r, t.y, t.x, motion == "G02", w.has("R"), _mm(b, w["R"]) if w.has("R") else 0.0,
			_mm(b, w["I"]) if w.has("I") else 0.0, _mm(b, w["K"]) if w.has("K") else 0.0, float(mach["cirinerr_mm"]))
		if not center["ok"]:
			_err(b, center["code"], str(center["text"]).replace("CIRINERR admite", "el control admite"))
			return
	if (moving or is_arc) and motion != "G00" and (per_rev or motion == "G33") and not _turning(b, "avance en mm/rev (G99)" if motion != "G33" else "G32"):
		return
	if motion == "G33" and moving and feed <= 0.0:
		_err(b, "g33_no_pitch", "G32 sin paso: F es el paso de la rosca en mm (p. 24).")
		return
	var act := false
	var deact := false
	if gs.has("comp"):
		var side: int = 0 if gs["comp"] == 40 else gs["comp"]
		if is_arc:
			_err(b, "comp_arc", "G%d se programa en un bloque de G00 o G01, no en un arco." % gs["comp"])
			return
		if side != 0 and comp_side != 0 and side != comp_side:
			_err(b, "unsupported", "cambio de G%d a G%d sin G40: %s." % [comp_side, side, PH2])
			return
		act = side != 0 and comp_side == 0
		deact = side == 0 and comp_side != 0
		if act:
			var off := _offset_data(tool_offset)
			if float(off["r"]) <= 0.0:
				_warn(b, "comp_r0", "G%d con radio 0 en el corrector %02d: la compensación no desplaza la trayectoria." % [side, tool_offset], true)
			comp.activate(side, float(off["r"]), int(off["f"]), int(mach["comptype"]), int(mach["compmode"]))
			comp_side = side
	if moving or not center.is_empty():
		_motion_move(b, t.x, t.y, center, act, deact, feed, 0.0, prev_motion)
	elif deact:
		comp.stop()
	if deact:
		comp_side = 0
	prev_motion = motion


# ----- ciclos simples G90, G92 y G94 (p. 35-46): modales, cada bloque nuevo repite el recorrido con otra cota -----


func _simple_cycle(b: Dictionary, w: Dictionary) -> void:
	if _axis_twice(b, w):
		return
	if not (w.has("X") or w.has("U") or w.has("Z") or w.has("W")):
		return
	if comp_side != 0:
		_err(b, "unsupported", "G%d con G41/G42 activa: %s. Anúlala con G40." % [simple, PH2])
		return
	if w.has("X") or w.has("U"):
		simple_p["x"] = _target(b, w).x
	if w.has("Z") or w.has("W"):
		simple_p["z"] = _target(b, w).y
	if w.has("R"):
		simple_p["r"] = _mm(b, w["R"])
	if not simple_p.has("x") or not simple_p.has("z"):
		_err(b, "cycle_param", "G%d necesita X (o U) y Z (o W) del punto final." % simple)
		return
	if not _turning(b, "G%d" % simple):
		return
	var r0 := pos_r
	var z0 := pos_z
	var x: float = simple_p["x"]
	var z: float = simple_p["z"]
	var k: float = simple_p.get("r", 0.0)
	var st := { "moves": [], "z": z0, "r": r0 }
	if simple == 94:
		var fd := { "feed": _feed_now(b, feed, per_rev) }
		Cycles._t_move(st, "rapid", z + k, r0, {})
		Cycles._t_move(st, "feed", z, x, fd)
		Cycles._t_move(st, "feed", z0, x, fd)
		Cycles._t_move(st, "rapid", z0, r0, {})
	elif simple == 90:
		var fd := { "feed": _feed_now(b, feed, per_rev) }
		Cycles._t_move(st, "rapid", z0, x + k, {})
		Cycles._t_move(st, "feed", z, x, fd)
		Cycles._t_move(st, "feed", z, r0, fd)
		Cycles._t_move(st, "rapid", z0, r0, {})
	else:
		if feed <= 0.0:
			_err(b, "g33_no_pitch", "G92 sin paso: F es el paso de la rosca en mm (p. 37).")
			return
		var out := minf(CHAMFER_PITCHES * feed, 0.5 * absf(z - z0))
		var info := { "pitch": feed, "start_deg": 0.0, "sync": true, "pass": 1, "passes": 1, "depth": 0.0, "total": 0.0, "kind": "G92", "infeed_deg": 0.0 }
		var zk := z + (out if z < z0 else -out)
		var t := absf(zk - z0) / maxf(absf(z - z0), EPS)
		Cycles._t_move(st, "rapid", z0, x + k, {})
		Cycles._t_thread(st, zk, x + k * (1.0 - t), feed, info)
		Cycles._t_thread(st, z, r0, feed, info)
		Cycles._t_move(st, "rapid", z0, r0, {})
	_append_cycle(b, st["moves"])


# ----- ciclos de varias pasadas -----


## Bloques del contorno ns–nf: sus índices, o (−1, −1) con el error ya dado.
func _figure(b: Dictionary, w: Dictionary, code: int) -> Vector2i:
	if not w.has("P") or not w.has("Q"):
		_err(b, "cycle_param", "G%d necesita P (primer bloque del contorno) y Q (último)." % code)
		return Vector2i(-1, -1)
	var ia := _label_index(int(w["P"]["value"]))
	var ie := _label_index(int(w["Q"]["value"]), maxi(ia, 0))
	if ia < 0 or ie < 0:
		_err(b, "label_missing", "G%d P%d Q%d: no hay ningún bloque N%d%s." % [code, int(w["P"]["value"]), int(w["Q"]["value"]),
			int(w["P"]["value"]) if ia < 0 else int(w["Q"]["value"]), "" if ia < 0 else " detrás de N%d" % int(w["P"]["value"])])
		return Vector2i(-1, -1)
	return Vector2i(ia, ie)


## G71 U(Δd) R(e) y G71 P Q U(Δu) W(Δw) F S T: desbaste a lo largo de Z (p. 52-57). G72 W(Δd) R(e): a lo largo de X.
func _g71(b: Dictionary, w: Dictionary, code: int) -> void:
	if not w.has("P") and not w.has("Q"):
		var letter := "U" if code == 71 else "W"
		if w.has(letter):
			g71["d"] = absf(_mm(b, w[letter]))
		if w.has("R"):
			g71["e"] = absf(_mm(b, w["R"]))
		return
	var fig := _figure(b, w, code)
	if fig.x < 0:
		return
	if fig.y >= pc:
		pc = fig.y + 1  # el desbaste ya ha usado el contorno: el programa sigue detrás de él (p. 53)
	if g71["d"] <= 0.0:
		_err(b, "cycle_param", "G%d: falta la profundidad de pasada; va en un primer bloque, G%d %s2. R0.5 (sin P ni Q)." % [code, code, "U" if code == 71 else "W"])
		return
	if comp_side != 0:
		_err(b, "unsupported", "G%d con G41/G42 activa: %s; la compensación va en el acabado G70." % [code, PH2])
		return
	if not _turning(b, "G%d" % code):
		return
	var du := _mm(b, w["U"]) / 2.0 if w.has("U") else 0.0
	var dw := _mm(b, w["W"]) if w.has("W") else 0.0
	var prof := _figure_elements(b, fig, code)
	if prof.is_empty():
		return
	var kind := "G68" if code == 71 else "G69"
	var p := { "x_r": prof[0]["r0"], "z": prof[0]["z0"], "c": g71["d"], "has_d": true, "d": g71["e"], "l": absf(du), "has_m": true,
		"m": absf(dw), "f": feed if feed > 0.0 else 0.0, "h": 0.0, "feed_mode": "mmrev" if per_rev else "mmmin" }
	var inner := Cycles.is_inner(kind, p, pos_r, prof)
	if (inner and du > EPS) or (not inner and du < -EPS):
		_err(b, "cycle_param", "G%d: la creces U%s va al revés: en un %s es %s; así el desbaste se comería la pieza." % [code, _num(2.0 * du), "interior" if inner else "exterior", "negativa (U-0.4)" if inner else "positiva (U0.4)"])
		return
	if dw < -EPS:
		_err(b, "unsupported", "G%d con W negativa: %s." % [code, PH2])
		return
	# el ciclo va primero del punto A al C, separado Δu/2 y Δw, y al acabar vuelve a A (p. 53)
	var start := Vector2(pos_r, pos_z)
	var cr := pos_r + du
	var cz := pos_z + dw
	var res := Cycles.expand(kind, p, cr, cz, prof, _feed_now(b, feed, per_rev))
	if not res["errors"].is_empty():
		for e in res["errors"]:
			errors.append(_alarm(int(e.get("line", b["line"])), int(e.get("n", b["n"])), str(e["code"]), str(e["text"]).replace(kind, "G%d" % code)))
		return
	var list: Array = []
	if absf(du) > EPS or absf(dw) > EPS:
		list.append({ "type": "rapid", "from": {}, "to": { "r": cr, "z": cz } })
	list.append_array(res["moves"])
	list.append({ "type": "rapid", "from": {}, "to": { "r": start.x, "z": start.y } })
	_append_cycle(b, list)


## Contorno de ns a nf como tramos. El primer bloque lleva la herramienta del punto de llamada al principio del contorno:
## solo X en G71 (tipo I) y solo Z en G72.
func _figure_elements(cb: Dictionary, fig: Vector2i, code: int) -> Array:
	var out: Array = []
	var cr := pos_r
	var cz := pos_z
	var mot := "G00"
	var first := true
	var save := [pos_r, pos_z]
	for i in range(fig.x, fig.y + 1):
		used_blocks[i] = true
		var b: Dictionary = blocks[i]
		if b["empty"]:
			continue
		if not b["ok"]:
			_err(cb, "cycle_profile", "el contorno incluye un bloque con errores (línea %d)." % b["line"])
			return []
		var w := {}
		for word in b["words"]:
			if word["letter"] == "G":
				var g := int(word["value"])
				if g in [0, 1, 2, 3]:
					mot = "G%02d" % g
				elif not g in [40, 41, 42, 96, 97, 98, 99]:
					_err(b, "unsupported", "G%02d dentro del contorno de G%d: solo admite G00, G01, G02 y G03." % [g, code])
					return []
			else:
				w[word["letter"]] = word
		pos_r = cr
		pos_z = cz
		var t := _target(b, w)
		pos_r = save[0]
		pos_z = save[1]
		if first:
			var other := w.has("Z") or w.has("W") if code == 71 else w.has("X") or w.has("U")
			if mot != "G00" and mot != "G01" or other:
				_err(b, "unsupported", "el primer bloque del contorno de G%d (N%d) debe ser G00 o G01 y mover solo %s (contorno de tipo I, p. 54)." % [code, b["n"], "X" if code == 71 else "Z"])
				return []
			first = false
			cr = t.x
			cz = t.y
			continue
		if absf(t.x - cr) < EPS and absf(t.y - cz) < EPS:
			continue
		if mot == "G02" or mot == "G03":
			var c := arc_center(cz, cr, t.y, t.x, mot == "G02", w.has("R"), _mm(b, w["R"]) if w.has("R") else 0.0,
				_mm(b, w["I"]) if w.has("I") else 0.0, _mm(b, w["K"]) if w.has("K") else 0.0, float(mach["cirinerr_mm"]))
			if not c["ok"]:
				_err(b, c["code"], c["text"])
				return []
			out.append({ "kind": "arc", "z0": cz, "r0": cr, "z1": t.y, "r1": t.x, "cz": c["cz"], "cr": c["cr"], "rad": c["rad"], "cw": mot == "G02", "n": b["n"], "line": b["line"] })
		else:
			out.append({ "kind": "line", "z0": cz, "r0": cr, "z1": t.y, "r1": t.x, "n": b["n"], "line": b["line"] })
		cr = t.x
		cz = t.y
	if out.is_empty():
		_err(cb, "cycle_profile", "G%d: el contorno entre P y Q no tiene ningún tramo." % code)
	return out


## G70 P Q: acabado siguiendo el contorno, con sus F, S y T; al final vuelve en rápido al punto de llamada (p. 74).
func _g70(b: Dictionary, w: Dictionary) -> void:
	var fig := _figure(b, w, 70)
	if fig.x < 0:
		return
	var r0 := pos_r
	var z0 := pos_z
	var here := pc
	simple = 0
	motion = "G00"
	for i in range(fig.x, fig.y + 1):
		used_blocks[i] = true
		var c: Dictionary = blocks[i]
		if c["empty"] or not c["ok"]:
			continue
		_exec(c)
		_comp_errors()
		if ended:
			return
	pc = here
	motion = "G00"
	comp.rapid(b["n"], b["line"], z0, r0)
	pos_r = r0
	pos_z = z0


## G74 R(e) y G74 X(U) Z(W) P(Δi) Q(Δk) F: aquí, taladrado con pasos en Z (p. 78).
func _g74(b: Dictionary, w: Dictionary) -> void:
	if not (w.has("Z") or w.has("W")):
		if w.has("R"):
			g74_e = absf(_mm(b, w["R"]))
		return
	if w.has("X") or w.has("U") or w.has("P"):
		_err(b, "unsupported", "G74 con X y P (ranurado frontal): %s; sin ellas taladra con pasos." % PH2)
		return
	var t := _target(b, w)
	var depth := pos_z - t.y
	if depth <= EPS:
		_err(b, "cycle_param", "G74: Z debe quedar más adentro que el punto de llamada.")
		return
	var q := depth
	if w.has("Q"):
		q = _um(b, w["Q"], "G74")
		if is_nan(q):
			return
	if q <= EPS:
		_err(b, "cycle_param", "G74: el paso Q debe ser mayor que 0.")
		return
	if not _turning(b, "G74"):
		return
	if css:
		_warn(b, "drill_css", "G74 con G96: en el eje el diámetro es 0 y el cabezal se iría al tope de rpm. Para taladrar, G97 S.", true)
	# en G74 cada paso retrocede solo e y sigue en avance desde ahí
	var st := { "moves": [], "z": pos_z, "r": pos_r }
	var fd := { "feed": _feed_now(b, feed, per_rev) }
	var done := 0.0
	while done < depth - EPS:
		if st["moves"].size() > 2 * Cycles.MAX_PASSES:
			_err(b, "too_many_passes", "G74: demasiados pasos; Q va en milésimas (Q5000 = 5 mm).")
			return
		done = minf(done + q, depth)
		Cycles._t_move(st, "feed", pos_z - done, pos_r, fd)
		if done < depth - EPS and g74_e > EPS:
			Cycles._t_move(st, "rapid", pos_z - done + minf(g74_e, done), pos_r, {})
	Cycles._t_move(st, "rapid", pos_z, pos_r, {})
	_append_cycle(b, st["moves"])


## G76 P(m)(r)(a) Q(Δdmin) R(d) y G76 X Z R(i) P(k) Q(Δd) F(paso): roscado en varias pasadas (p. 82-84).
func _g76(b: Dictionary, w: Dictionary) -> void:
	if not (w.has("X") or w.has("U") or w.has("Z") or w.has("W")):
		if w.has("P"):
			var v := int(w["P"]["value"])
			var a := v % 100
			if not ANGLES.has(a):
				_err(b, "cycle_param", "G76 P%06d: el ángulo de la herramienta (las dos últimas cifras) es 80, 60, 55, 30, 29 o 00." % v)
				return
			g76["m"] = maxi(floori(v / 10000.0), 1)
			g76["r"] = floori(v / 100.0) % 100
			g76["a"] = a
		if w.has("Q"):
			var dmin := _um(b, w["Q"], "G76")
			if is_nan(dmin):
				return
			g76["dmin"] = dmin
		if w.has("R"):
			g76["fin"] = absf(_mm(b, w["R"]))
		return
	for k in ["P", "Q", "F"]:
		if not w.has(k):
			_err(b, "cycle_param", "G76: falta %s (%s)." % [k, { "P": "altura del filete, en milésimas", "Q": "primera pasada, en milésimas", "F": "paso" }[k]])
			return
	if comp_side != 0:
		_err(b, "unsupported", "G76 con G41/G42 activa: %s. Anúlala con G40." % PH2)
		return
	if not _turning(b, "G76"):
		return
	var height := _um(b, w["P"], "G76")
	var first := _um(b, w["Q"], "G76")
	if is_nan(height) or is_nan(first):
		return
	if height <= EPS or first <= EPS:
		_err(b, "cycle_param", "G76: P (altura del filete) y Q (primera pasada) deben ser mayores que 0.")
		return
	if height > 20.0 or feed <= 0.0:
		_err(b, "cycle_param", "G76: revisa P y F: la altura va en milésimas (P1490 = 1,49 mm) y F es el paso en mm.")
		return
	var t := _target(b, w)
	var taper := _mm(b, w["R"]) if w.has("R") else 0.0  # diferencia de radio entre el principio y el final
	var inner := t.x > pos_r
	var sg := -1.0 if inner else 1.0
	var q_r := t.x + sg * height
	var p := { "x_r": q_r + taper, "z": pos_z, "q_r": q_r, "r_z": t.y, "i": sg * height, "b": first, "e": g76["dmin"],
		"d": absf(pos_r - q_r - taper), "l": minf(g76["fin"], 0.9 * height), "c": -feed, "j": g76["r"] * 0.1 * feed, "a_deg": 0.5 * g76["a"],
		"w_deg": 0.0, "kind": "G76", "finish_passes": g76["m"] }
	if sg * (pos_r - q_r - taper) < -EPS:
		_err(b, "cycle_position", "G76: el punto de llamada debe quedar %s de la rosca." % ("por dentro" if inner else "por encima"))
		return
	var res := Cycles.expand_thread(p, pos_r, pos_z)
	if not res["errors"].is_empty():
		for e in res["errors"]:
			errors.append(_alarm(b["line"], b["n"], str(e["code"]), str(e["text"]).replace("G86", "G76")))
		return
	_append_cycle(b, res["moves"])


# ----- subprogramas -----


func _call(b: Dictionary, w: Dictionary) -> void:
	if not w.has("P"):
		_err(b, "sub_missing", "M98 sin P: M98 P1000 llama al subprograma O1000; M98 P31000, tres veces.")
		return
	var v := int(w["P"]["value"])
	var num := v % 10000
	var times := maxi(floori(v / 10000.0), 1)
	if not labels.has(num):
		_err(b, "sub_missing", "M98 P%d: no hay ningún subprograma O%04d en el texto; escríbelo detrás del M30 y acábalo con M99." % [v, num])
		return
	if stack.size() >= MAX_NEST:
		_err(b, "nesting", "más de %d niveles de subprogramas." % MAX_NEST)
		return
	stack.append({ "kind": "call", "ret": pc, "start": int(labels[num]) + 1, "left": times })
	pc = int(labels[num]) + 1


func _return(b: Dictionary) -> void:
	if stack.is_empty():
		_warn(b, "m99_main", "M99 en el programa principal lo repite desde el principio sin fin; el simulador acaba aquí.", false)
		_finish_m(b, [30])
		return
	var f: Dictionary = stack.back()
	f["left"] = int(f["left"]) - 1
	if int(f["left"]) > 0:
		pc = f["start"]
		return
	stack.pop_back()
	pc = f["ret"]


func _collect_subs() -> void:
	pass  # las subrutinas de Fanuc son los programas O del texto (labels)


# ----- mensajes propios del Fanuc -----


func _no_g(b: Dictionary, word: Dictionary) -> void:
	var g := int(word["value"])
	var code := "G%02d" % g
	var fagor := Dialects.meaning("fagor8055t", code)
	var mean := Dialects.meaning("fanucT", code)
	var txt := "%s%s: %s." % [word["text"], " (%s)" % mean if mean != "" else "", PH2]
	if mean == "" and fagor != "":
		txt += " En el Fagor 8055 es «%s», pero este programa es Fanuc." % fagor.split(":")[0]
	if g == 91:
		txt = "G91: en el sistema A de Fanuc no hay G91; las cotas incrementales se escriben con U (X) y W (Z)."
	elif g == 95:
		txt = "G95: en el sistema A de Fanuc el avance por vuelta es G99 (y por minuto, G98)."
	elif g == 33:
		txt = "G33: en Fanuc T el roscado es G32 X Z F (F, paso), G92 o G76."
	_err(b, "unsupported", txt)


func _feed_now(b: Dictionary, f: float, pr: bool) -> Dictionary:
	if f <= 0.0:
		_warn(b, "f0_maxfeed", "avance sin F: el Fanuc para con alarma (avance cero); el simulador sigue a 0,1 mm/rev.", true)
		return { "mode": "mmrev", "value": 0.1 }
	if pr and f > 5.0:
		_warn(b, "feed_rev_big", "F%s en mm/rev (G99) es un disparate: ¿querías mm/min? Eso es G98." % _num(f), true)
	if not pr and f > float(mach["max_feed_mm_min"]) + EPS:
		_warn(b, "feed_clamped", "F%s pasa del avance máximo de la máquina (%s mm/min)." % [_num(f), _num(float(mach["max_feed_mm_min"]))], true)
	return { "mode": "mmrev" if pr else "mmmin", "value": f }


func _warn_no_comp(b: Dictionary) -> void:
	_warn(b, "profile_no_comp", "sin G41/G42 la punta teórica recorre el contorno y en los chaflanes, conos y arcos queda el error del radio de la punta. Actívala antes del G70 (G42 por fuera, G41 por dentro).", true)
