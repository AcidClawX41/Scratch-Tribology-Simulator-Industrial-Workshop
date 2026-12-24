## Taller industrial · la MR-13B paso a paso: lo que hay que hacer con la afiladora de brocas antes, durante y después de
## afilar, en el orden de su manual (pinza, montar la broca, mando WEB DIAMETER, alinear, ángulo, encender, afilar los dos
## labios, afinar el alma con el pasador, apagar y limpiar). Sin nodos y determinista: la interfaz manda las órdenes y
## pinta snapshot(); el amolado de la punta lo calcula sharpening_sim.gd, aquí solo está el procedimiento de la máquina.
##
## Uso: var m = Mr13b.new(); m.sync(tool) en cada cambio de herramienta; m.choose_collet(8); m.insert(); … ; m.step(dt).
## Cada orden devuelve "" si se ha hecho o la frase de por qué no.
extends RefCounted

const Js = preload("res://core/shared/js.gd")
const Machines = preload("res://core/taller/sharpening_machines.gd")

const MACHINE_ID := "mrcm_mr_13b"
const SRC := Machines.SRC_MR13B
## Pinzas ER20 de serie (diámetro mayor que agarran, mm).
const COLLETS := [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]
const D_MIN := 3.0
const D_MAX := 13.0
## Escala del ángulo de punta de la máquina (grados).
const ANGLE_MIN := 95.0
const ANGLE_MAX := 135.0
## Lo que asoma la broca de la pinza (mm) y lo que tarda la muela en estabilizarse (s): manual.
const PROTRUDE_MM := 35.0
const WARMUP_S := 10.0
## Posiciones del pasador para afinar el alma. El manual da el orden (4 y 5, la normal y la que menos quita; 1 y 2, la que
## más), no los grados.
const PINS := ["4-5", "3-4", "3", "1-2"]
const PIN_TEXT := {
	"4-5": "4 y 5: la normal, quita poco", "3-4": "3 y 4: quita algo más", "3": "solo 3: quita bastante", "1-2": "1 y 2: la que más quita",
}
## Lo que tarda cada lado del alma en dejar de sonar (s): juego, para que se vea. El manual solo dice «hasta que deje de sonar».
const SPLIT_S := 4.0
## Alma de una broca, en fracción del diámetro (la de edge_thermal.gd): solo para estimar cuánto se tuerce el labio.
const WEB := 0.15
## Margen del mando y del ángulo (mm y grados) para darlos por buenos.
const DIAL_TOL := 0.5
const ANGLE_TOL := 0.5

var collet := 0
var inserted := false
var dial := 3.0
var aligned := false
var angle := 100.0
var power := false
var warm_s := 0.0
var pin := "4-5"
var split := [0.0, 0.0]
var splitting := -1
var cleaned := false
var serial := 0

var _d := 8.0
var _sig := ""


## La herramienta del simulador: si es otra broca, la de antes sale de la pinza y se vuelve a empezar.
func sync(tool: Dictionary) -> void:
	var sig := "%s|%s|%s" % [str(tool.get("kind", "")), str(tool.get("steel_id", "")), str(tool.get("diameter_mm", 0.0))]
	if sig == _sig:
		return
	_sig = sig
	_d = float(tool.get("diameter_mm", 8.0))
	unload()


## Saca la broca y deja la máquina apagada (las pinzas, el mando y la escala se quedan como estaban).
func unload() -> void:
	inserted = false
	aligned = false
	power = false
	warm_s = 0.0
	fresh_tip()


## Punta sin afinar todavía (broca nueva u «Hoja nueva»).
func fresh_tip() -> void:
	split = [0.0, 0.0]
	splitting = -1
	cleaned = false
	serial += 1


static func fits(d: float) -> bool:
	return d >= D_MIN - 1e-6 and d <= D_MAX + 1e-6


## La pinza que toca: la primera en la que entra la broca (Ø8 → 8; Ø8,5 → 9).
static func collet_for(d: float) -> int:
	return clampi(int(ceil(d - 1e-6)), 3, 13)


# ─────────────────────────────── Órdenes ───────────────────────────────

func choose_collet(n: int) -> String:
	if inserted:
		return "Saca antes la broca: la pinza está puesta."
	collet = n if COLLETS.has(n) else 0
	serial += 1
	return ""


func insert() -> String:
	if not fits(_d):
		return "La MR-13B afila brocas de Ø3 a Ø13 mm: la de Ø%s no se puede montar." % _n(_d)
	if collet == 0:
		return "Elige primero la pinza."
	if collet < collet_for(_d):
		return "En la pinza de %d no entra una broca de Ø%s: coge la de %d." % [collet, _n(_d), collet_for(_d)]
	if collet > collet_for(_d):
		return "La pinza de %d no aprieta una broca de Ø%s: coge la de %d." % [collet, _n(_d), collet_for(_d)]
	inserted = true
	aligned = false
	cleaned = false
	serial += 1
	return ""


func set_dial(n: float) -> String:
	dial = clampf(n, D_MIN, D_MAX)
	aligned = false
	serial += 1
	return ""


func align() -> String:
	if not inserted:
		return "Mete antes la broca en la pinza."
	aligned = true
	serial += 1
	return ""


func set_angle(deg: float) -> String:
	angle = clampf(deg, ANGLE_MIN, ANGLE_MAX)
	serial += 1
	return ""


func set_power(on: bool) -> String:
	if on != power:
		power = on
		warm_s = 0.0
		splitting = -1
		serial += 1
	return ""


func set_pin(id: String) -> String:
	if PINS.has(id):
		pin = id
		serial += 1
	return ""


## Empieza a afinar el alma por un lado (0 o 1).
func start_split(side: int) -> String:
	var why := missing_text(missing(-1.0))
	if why != "":
		return why
	if splitting < 0:
		splitting = clampi(side, 0, 1)
		split[splitting] = 0.0
		serial += 1
	return ""


func clean() -> String:
	if power:
		return "Apágala primero: con la muela girando no se limpia."
	cleaned = true
	inserted = false
	aligned = false
	serial += 1
	return ""


## Lo prepara todo de golpe para la broca y el ángulo dados (uso libre, sin tutorial).
func prepare(point_deg: float) -> String:
	if not fits(_d):
		return insert()
	if not inserted or collet != collet_for(_d):
		inserted = false
		collet = collet_for(_d)
		insert()
	set_dial(_d)
	align()
	set_angle(point_deg)
	set_power(true)
	warm_s = WARMUP_S
	return ""


func step(dt: float) -> void:
	if power and warm_s < WARMUP_S:
		warm_s = minf(warm_s + maxf(dt, 0.0), WARMUP_S)
		serial += 1
	if splitting >= 0:
		split[splitting] = minf(float(split[splitting]) + maxf(dt, 0.0) / SPLIT_S, 1.0)
		if float(split[splitting]) >= 1.0:
			splitting = -1
		serial += 1


# ─────────────────────────────── Lecturas ───────────────────────────────

func ready() -> bool:
	return power and warm_s >= WARMUP_S


func split_done() -> bool:
	return float(split[0]) >= 1.0 and float(split[1]) >= 1.0


## Lo primero que falta para poder afilar con esa punta (−1: sin mirar el ángulo), o "" si está todo.
func missing(point_deg: float) -> String:
	if not fits(_d):
		return "medida"
	if not inserted:
		return "pinza" if collet != collet_for(_d) else "meter"
	if not aligned:
		return "mando" if absf(dial - _d) > DIAL_TOL else "alinear"
	if point_deg >= 0.0 and absf(angle - point_deg) > ANGLE_TOL:
		return "angulo"
	if not power:
		return "encender"
	return "" if ready() else "esperar"


func missing_text(id: String) -> String:
	match id:
		"medida":
			return "Esta máquina afila brocas de Ø3 a Ø13 mm: la de Ø%s, a mano en otra muela." % _n(_d)
		"pinza":
			return "Falta la pinza: coge la de %d para una broca de Ø%s." % [collet_for(_d), _n(_d)]
		"meter":
			return "Falta meter la broca en la pinza."
		"mando":
			return "Falta el mando WEB DIAMETER: ponlo en el %s." % _n(_d)
		"alinear":
			return "Falta alinear la broca."
		"angulo":
			return "La escala está a %s° y la punta que has pedido es otra: iguálalas." % _n(angle)
		"encender":
			return "Falta encender la máquina."
		"esperar":
			return "Espera a que la muela se estabilice (%s s de 10)." % Js.to_fixed(floorf(warm_s), 0)
	return ""


## Lo que se tuerce el labio si el mando no está en el número de la broca (grados, estimación con el alma): negativo, hacia
## abajo (el manual: sube el número); positivo, hacia arriba (bájalo).
func lip_tilt_deg() -> float:
	return rad_to_deg(asin(clampf(WEB * (dial - _d) / _d, -1.0, 1.0)))


func lip_text() -> String:
	if not aligned:
		return "sin alinear"
	if absf(dial - _d) <= DIAL_TOL:
		return "labio paralelo a la ranura: bien"
	var t := lip_tilt_deg()
	return "labio torcido hacia %s (≈%s°, estimación): %s el número" % ["abajo" if t < 0.0 else "arriba", _n(snappedf(absf(t), 0.1)), "sube" if t < 0.0 else "baja"]


## Dónde está la broca: «mesa», «alinear», «punta» (el puerto del ángulo) o «alma» (el de arriba).
func station(grinding: bool) -> String:
	if grinding:
		return "punta"
	if not inserted:
		return "mesa"
	if splitting >= 0 or float(split[0]) + float(split[1]) > 0.0:
		return "alma"
	if ready():
		return "punta"
	return "alinear" if aligned else "mesa"


## Lo que se añade al estado de la escena 3D (CONTRATOS.md → «Vista 3D de la afiladora»).
func view_state(grinding: bool) -> Dictionary:
	var out := { "station": station(grinding), "dial": dial, "pin": pin, "power": power or grinding, "collet_mm": collet, "bracket_deg": angle }
	if power and not grinding:
		out["rpm_actual"] = float(Machines.MACHINES[MACHINE_ID]["motor"]["rpm_no_load"]["value"])
	if splitting >= 0:
		out["contact"] = true
		out["force_n"] = 5.0
		out["contact_pos"] = 0.5 + 0.35 * sin(float(split[splitting]) * TAU * 3.0)
	return out


func snapshot() -> Dictionary:
	return { "serial": serial, "collet": collet, "inserted": inserted, "dial": dial, "aligned": aligned, "angle": angle, "power": power,
		"ready": ready(), "warm_s": warm_s, "pin": pin, "split": split.duplicate(), "splitting": splitting, "split_done": split_done(),
		"cleaned": cleaned, "lip": lip_text() }


static func _n(v: float) -> String:
	return Js.to_fixed(v, 0 if absf(v - roundf(v)) < 1e-6 else 1).replace(".", ",")
