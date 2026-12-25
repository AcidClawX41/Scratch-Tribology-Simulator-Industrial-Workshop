## Modo asedio · el movimiento de los animales sobre el modelo 3D del laboratorio (sin tocar sus garras): la marcha con los
## pies plantados (la zancada sale del largo de la pata, sin patinar), el vuelo batido, cada ataque de core/siege (aviso, golpe
## y vuelta), el respingo y la caída. Todo son giros de huesos: nada de física aquí.
extends RefCounted

## La cadena de cada pata: raíz, codo o rodilla, tobillo y lo que cuelga (que mantiene su apoyo).
const LEGS := {
	"tigre": { "df": ["hombro", "codo", "muneca"], "dt": ["cadera", "rodilla", "corvejon", "pie"], "body": "tronco" },
	"oso": { "df": ["hombro", "codo", "muneca"], "dt": ["cadera", "rodilla", "tobillo", "pie"], "body": "tronco" },
	"casuario": { "dt": ["tibia", "tarso", "pie"], "body": "cuerpo" },
	"velociraptor": { "dt": ["muslo", "tibia", "tarso", "pie"], "body": "cuerpo" },
	"velociraptor_pelicula": { "dt": ["muslo", "tibia", "tarso", "pie"], "body": "cuerpo" },
}

var a: RefCounted  # Animal3D
var id := ""
var air := false
var phase := 0.0  # la zancada (vueltas)
var root_off := Vector3.ZERO  # lo que se mueve el cuerpo entero (m, en su marco: +x adelante)
var root_rot := Vector3.ZERO
var flap := 0.0

var _r := {}  # hueso → giro de este fotograma
var _piv := {}
var _side := 1.0
var _speed := 0.0
var _hurt := 0.0
var _hurt_side := 0.0  # de qué lado le han dado: −1…1
var limp := 0.0  # 0…1: cojea
var turn := 0.0  # rad/s que gira, para inclinarse
var roar := 0.0  # 0…1: se planta y ruge
var look := 0.0  # rad: hacia dónde gira la cabeza
var vault := -1.0  # 0…1: cruzando la ventana
var style := 0  # de qué manera cae


func _init(animal: RefCounted, flying: bool, seed_n: int) -> void:
	a = animal
	id = animal.id
	air = flying
	_side = 1.0 if seed_n % 2 == 0 else -1.0
	phase = fmod(float(seed_n) * 0.37, 1.0)
	style = seed_n % 3


func hit(side := 0.0) -> void:
	_hurt = 1.0
	_hurt_side = side


static func _ease(x: float) -> float:
	return smoothstep(0.0, 1.0, clampf(x, 0.0, 1.0))


func _add(b: String, r: Vector3) -> void:
	_r[b] = (_r.get(b, Vector3.ZERO) as Vector3) + r


func _s(b: String, near := true) -> String:
	return b + ("_n" if near == (_side > 0.0) else "_f")


## atk: el ataque (anim); k: su avance 0..3 (aviso, golpe, vuelta). dead: 0..1 la caída. speed: m/s. wing_hz: aleteo.
func apply(dt: float, t: float, speed: float, atk: String, k: float, dead: float, wing_hz: float) -> void:
	_r.clear()
	root_off = Vector3.ZERO
	root_rot = Vector3.ZERO
	_speed = lerpf(_speed, speed, 1.0 - exp(-dt * 8.0))
	_hurt = maxf(_hurt - dt * 3.2, 0.0)
	# cuánto hay de la postura del aviso (w) y de la del golpe (h)
	var w := _ease(k) if k < 1.0 else 1.0 - _ease((k - 1.0) * 1.6)
	var h := 0.0
	if k >= 1.0:
		var x := clampf(k - 1.0, 0.0, 1.0)
		h = 1.0 - pow(1.0 - x, 3.0) if k < 2.0 else 1.0 - _ease(k - 2.0)
	if atk == "":
		w = 0.0
		h = 0.0
	var pose := { "t": t, "live": true, "scared": maxf(0.35 * w, 0.8 * _hurt), "bristle": maxf(w, _hurt) * 0.8 }
	if air:
		_fly(dt, t, pose, atk, w, h, dead, wing_hz)
	else:
		a.pose(pose)
		_ground(dt, t, atk, w, h, dead)
	for b: String in _r:
		a.rot_add(b, _r[b])


# ════════ Las rapaces ════════

func _fly(dt: float, t: float, pose: Dictionary, atk: String, w: float, h: float, dead: float, hz: float) -> void:
	var fast := clampf(_speed / 3.5, 0.0, 1.0)
	var dive := w if atk == "picado" else 0.0
	var beat := hz * lerpf(1.25, 0.95, fast) * (1.0 + 0.35 * maxf(w, h) + _hurt)
	flap = fmod(flap + dt * beat, 1.0)
	# el batido baja más despacio de lo que sube; la mano va con retraso y se recoge al subir
	var p := TAU * flap
	var s := sin(p + 0.35 * sin(p))
	var amp := lerpf(0.95, 0.62, fast) * (1.0 - 0.85 * dive) * (1.0 - dead)
	var upstroke := maxf(cos(p), 0.0)
	pose["wing_open"] = 1.0
	a.pose(pose)
	# el cuerpo, del revés de posado: tumbado para volar, erguido para frenar y sacar las garras
	var lean := lerpf(0.72, 1.18, fast)
	var feet := 0.0  # 0 recogidas atrás, 1 por delante
	var grab := 0.0
	var spread := 0.35
	var drop := 0.0
	var slap := 0.0
	var lift_w := 0.0
	if vault >= 0.0:
		# por el hueco: alas recogidas y pies por delante
		var v := sin(PI * clampf(vault, 0.0, 1.0))
		drop = 0.8 * v
		feet = 0.8 * v
		amp *= 1.0 - 0.6 * v
	if roar > 0.0:
		lean -= 0.5 * roar
		feet = maxf(feet, 0.7 * roar)
		spread = 1.0
		root_off.y += 0.12 * roar
		_add("cabeza", Vector3(0.25 * sin(t * 19.0) * roar, 0, 0.3 * roar))
	match atk:
		"talon":
			# frena erguida, sube los pies y baja rasgando
			lean += -0.55 * w - 0.35 * h
			feet = 1.25 * w + 0.55 * h
			spread = lerpf(0.35, 1.0, maxf(w, h * 0.7))
			grab = 0.55 * h
			root_off += Vector3(-0.12 * w + 0.22 * h, 0.16 * w - 0.14 * h, 0)
		"agarre":
			lean += -0.4 * w - 0.75 * h
			feet = 0.55 * w + 1.15 * h
			spread = lerpf(0.35, 1.0, w)
			grab = h
			root_off += Vector3(-0.2 * w + 0.3 * h, 0.08 * w, 0)
		"picado":
			# alas pegadas y de cabeza; al llegar abre y clava los cuatro talones
			lean += 0.45 * w - 0.95 * h
			feet = 1.2 * h
			spread = lerpf(0.35, 1.0, h)
			grab = 0.8 * h
			root_off += Vector3(0.1 * h, 0.55 * w - 0.05 * h, 0)
			drop = w
		"aletazo":
			# se yergue, abre las alas arriba y las cierra de golpe por delante
			lean += -0.5 * w - 0.25 * h
			feet = 0.35 * w
			slap = h
			lift_w = w
			root_off += Vector3(-0.14 * w + 0.3 * h, 0.14 * w - 0.08 * h, 0)
		"pico":
			lean += -0.15 * w + 0.12 * h
			_add("cuello", Vector3(0, 0, 0.55 * w - 0.75 * h))
			_add("cabeza", Vector3(0, 0, 0.25 * w - 0.35 * h))
			root_off += Vector3(-0.08 * w + 0.16 * h, 0.03 * w - 0.05 * h, 0)
	lean += 0.12 * sin(p) * (1.0 - fast) + 0.35 * _hurt
	lean = lerpf(lean, 1.55, dead)
	_add("postura", Vector3(0, 0, -lean))
	# la cabeza, siempre al frente
	_add("cuello", Vector3(0, 0, lean * 0.42))
	_add("cabeza", Vector3(0.1 * sin(t * 1.7) + look * 0.5, 0, lean * 0.5))
	_add("cola", Vector3(0, 0, -0.35 * (1.0 - fast) - 0.35 * maxf(w, h) + 0.08 * s))
	for near in [true, false]:
		var sg := 1.0 if near else -1.0
		var sd := "_n" if near else "_f"
		var up := amp * s + 0.16 + 0.35 * maxf(w, h * 0.6) * (1.0 - dive) - 0.9 * dead
		_add("ala" + sd, Vector3(-0.22 * sg * (1.0 - fast * 0.6), -sg * up - sg * 0.0, 0.0))
		_add("ala" + sd, Vector3(1.15 * sg * drop, 0, 0))
		_add("ala" + sd, Vector3(-0.75 * sg * slap, -sg * (0.75 * lift_w - 0.55 * slap), 0))
		_add("mano" + sd, Vector3(sg * (0.38 * upstroke * (1.0 - dive) + 0.95 * drop + 0.5 * dead), -sg * amp * 0.45 * sin(p - 0.9), 0.0))
		_add("tibia" + sd, Vector3(-0.1 * sg * feet, 0, -0.35 * (1.0 - minf(feet, 1.0)) + 1.45 * feet))
		_add("tarso" + sd, Vector3(0, 0, -0.5 * (1.0 - minf(feet, 1.0)) + 0.28 * feet))
		for i in 4:
			var toe := 1.0 if i > 0 else -1.0
			var o := 0.3 * spread * feet - 1.0 * grab - 0.35 * (1.0 - minf(feet, 1.0))
			_add("dedo%d%s_0" % [i + 1, sd], Vector3(0, 0, toe * o * 0.6))
			_add("dedo%d%s_1" % [i + 1, sd], Vector3(0, 0, toe * o * 0.8))
	a.show_shadow(0.0)
	root_off.y += -0.05 * s * (1.0 - fast)
	# se ladea en los giros; herida, aletea desigual; y muere en barrena, a plomo o de espaldas
	var bank := clampf(turn * 0.22, -0.7, 0.7) * fast
	root_rot = Vector3(0.12 * sin(t * 1.3) * (1.0 - fast) - bank + 0.35 * _hurt * _hurt_side + 0.22 * limp * sin(t * 5.0), 0, 0)
	match style:
		0:
			root_rot.x += dead * 2.4 * _side
		1:
			root_rot += Vector3(dead * 1.1 * _side, dead * 3.6 * _side, 0)
		2:
			root_rot += Vector3(0, 0, -dead * 1.5)


# ════════ Los de tierra ════════

func _p2(b: String) -> Vector2:
	if not _piv.has(b):
		var v: Vector3 = a.bone_pivot(b)
		_piv[b] = Vector2(v.x, v.y)
	return _piv[b]


## La pata sd con el pie llevado a off (cm del modelo, desde su apoyo), el cuerpo cabeceado pitch y el pie girado foot.
func _leg(names: Array, sd: String, off: Vector2, pitch: float, foot: float, lift := Vector2.ZERO) -> void:
	var h := _p2(names[0] + sd)
	var kn := _p2(names[1] + sd)
	var an := _p2(names[2] + sd)
	var c := _p2(String(LEGS[id].body))
	var tgt := an + off - lift
	tgt = c + (tgt - c).rotated(-pitch)  # en el marco del cuerpo
	var l1 := h.distance_to(kn)
	var l2 := kn.distance_to(an)
	var d := clampf(h.distance_to(tgt), absf(l1 - l2) + 0.5, l1 + l2 - 0.4)
	var ang := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var side := signf((an - h).cross(kn - h))
	var dir := (tgt - h).angle() + side * ang
	var dh := wrapf(dir - (kn - h).angle(), -PI, PI)
	var k2 := h + Vector2.from_angle(dir) * l1
	var ds := wrapf((h + (tgt - h).normalized() * d - k2).angle() - (an - kn).angle(), -PI, PI)
	_turn_z(names[0] + sd, dh)
	_turn_z(names[1] + sd, ds - dh)
	_turn_z(names[2] + sd, foot - ds - pitch)


func _turn_z(b: String, z: float) -> void:
	var n: Node3D = a.bones.get(b)
	if n != null:
		n.quaternion = Quaternion(Vector3.BACK, z)


## El pie en su vuelta: apoyado (se queda atrás a la velocidad del suelo) o en el aire. Devuelve [dx, dy, giro].
func _step(ph: float, duty: float, stride: float, lift: float) -> Array:
	var x := fposmod(ph, 1.0)
	if x < duty:
		var u := x / duty
		return [lerpf(0.5, -0.5, u) * stride * duty, 0.0, -0.25 * smoothstep(0.75, 1.0, u)]
	var v := (x - duty) / (1.0 - duty)
	return [lerpf(-0.5, 0.5, _ease(v)) * stride * duty, sin(PI * v) * lift, -0.25 - 0.55 * sin(PI * v) + 0.25 * v]


func _ground(dt: float, t: float, atk: String, w: float, h: float, dead: float) -> void:
	var mpc: float = a.mpc
	var legs: Dictionary = LEGS[id]
	var quad := legs.has("df")
	var hip := _p2(String(legs.dt[0]) + "_n").y
	var run := clampf((_speed - 1.2) / 2.8, 0.0, 1.0)
	var go := clampf(_speed / 0.6, 0.0, 1.0)
	# la zancada, en caderas: del paso (1,3) a la carrera (3,2 los bípedos, 3,6 al galope)
	var stride := hip * lerpf(1.35, 3.6 if quad else 3.0, run)
	var duty := lerpf(0.62, 0.34, run)
	phase = fposmod(phase + dt * _speed / maxf(stride * mpc, 0.05), 1.0)
	var lift := hip * lerpf(0.12, 0.26, run) * go
	var pitch := 0.0
	var bob := 0.0
	var pt := TAU * phase
	var body: String = legs.body
	var arms := { "_n": [Vector2.ZERO, 0.0, 0.0], "_f": [Vector2.ZERO, 0.0, 0.0] }  # patas delanteras en ataque: hasta, peso, giro
	var kicks := { "_n": [Vector2.ZERO, 0.0, 0.0], "_f": [Vector2.ZERO, 0.0, 0.0] }
	var me := "_n" if _side > 0.0 else "_f"
	var other := "_f" if _side > 0.0 else "_n"
	var neck := 0.0
	var head := 0.0
	var jaw := 0.0
	var yaw := 0.0
	var roll := 0.0
	var rise := 0.0
	var fwd := 0.0
	var whip := 0.0
	if quad:
		pitch = 0.13 * sin(pt + 0.6) * run
		bob = hip * (0.02 * absf(sin(pt * 2.0)) + 0.07 * run * maxf(sin(pt + 2.2), 0.0)) * go
		neck = -0.8 * pitch
	else:
		bob = hip * (0.035 * absf(sin(pt)) + 0.04 * run * absf(sin(pt))) * go
		roll = 0.05 * sin(pt) * go
		pitch = -0.1 * run
		neck = 0.12 * run + 0.05 * sin(pt * 2.0 + 0.6) * go
	if quad:
		match atk:
			"zarpazo":
				# se alza sobre las patas de atrás, echa la garra arriba y atrás y la baja cruzada
				pitch += 0.55 * w + 0.32 * h
				arms[me] = [Vector2(-hip * 0.12, hip * 1.05) * w + Vector2(hip * 0.72, hip * 0.18) * h, maxf(w, h), 1.5 * w - 0.75 * h]
				arms[other] = [Vector2(hip * 0.1, hip * 0.35) * maxf(w, h), maxf(w, h) * 0.8, 0.4 * w]
				yaw = _side * (0.34 * w - 0.42 * h)
				neck = -0.45 * w - 0.2 * h
				jaw = 0.5 * maxf(w, h)
				fwd = -0.1 * w + 0.35 * h
			"doble":
				pitch += 0.85 * w + 0.38 * h
				for sd: String in ["_n", "_f"]:
					arms[sd] = [Vector2(hip * 0.05, hip * 1.2) * w + Vector2(hip * 0.78, hip * 0.05) * h, maxf(w, h), 1.6 * w - 0.8 * h]
				neck = -0.7 * w - 0.1 * h
				jaw = 0.65 * maxf(w, h)
				fwd = -0.1 * w + 0.4 * h
			"salto":
				# se agazapa y se estira con las garras por delante
				rise = -hip * 0.3 * w
				pitch += -0.1 * w + 0.3 * h
				for sd: String in ["_n", "_f"]:
					arms[sd] = [Vector2(-hip * 0.1, 0) * w + Vector2(hip * 0.85, hip * 0.5) * h, h, 0.9 * h]
					kicks[sd] = [Vector2(-hip * 0.75, hip * 0.3) * h, h, -0.9 * h]
				neck = 0.1 * w - 0.25 * h
				jaw = 0.7 * maxf(w * 0.4, h)
				fwd = 0.3 * h
				bob += hip * 0.75 * h
			"embestida":
				rise = -hip * 0.12 * w
				neck = 0.25 * w - 0.35 * h
				pitch += -0.12 * w + 0.25 * h
				arms["_n"] = [Vector2(hip * 0.55, hip * 0.35) * h, h, 0.6 * h]
				arms["_f"] = [Vector2(hip * 0.55, hip * 0.35) * h, h, 0.6 * h]
				jaw = 0.55 * maxf(w, h)
				fwd = -0.25 * w + 0.5 * h
			"coletazo", "cabezazo":
				neck = -0.3 * w - 0.45 * h
				fwd = -0.15 * w + 0.4 * h
			"mordisco":
				neck = 0.4 * w - 0.4 * h
				head = 0.3 * w - 0.1 * h
				jaw = 0.75 * w + 0.12 * h
				fwd = -0.15 * w + 0.32 * h
				roll = _side * 0.12 * h
	else:
		match atk:
			"hoz", "daga":
				# la garra grande de punta: rodilla arriba, y el pie sale recto
				kicks[me] = [Vector2(hip * 0.22, hip * 0.62) * w + Vector2(hip * 1.02, hip * 0.62) * h, maxf(w, h), 0.35 * w + 0.95 * h]
				pitch += 0.12 * w + 0.4 * h
				neck += -0.15 * w - 0.3 * h
				rise = -hip * 0.06 * w
				fwd = -0.08 * w + 0.22 * h
				jaw = 0.4 * maxf(w, h)
			"rasgar", "patada":
				# de arriba abajo: el pie sube y baja arañando
				kicks[me] = [Vector2(hip * 0.5, hip * 1.0) * w + Vector2(hip * 0.78, hip * 0.12) * h, maxf(w, h), 1.1 * w - 0.1 * h]
				pitch += 0.38 * w + 0.12 * h
				neck += -0.35 * w - 0.05 * h
				fwd = -0.1 * w + 0.25 * h
				jaw = 0.45 * maxf(w, h)
			"salto":
				rise = -hip * 0.32 * w
				bob += hip * 0.95 * h
				pitch += -0.2 * w + 0.5 * h
				for sd: String in ["_n", "_f"]:
					kicks[sd] = [Vector2(hip * 0.85, hip * 0.35) * h, h, 0.8 * h]
				neck += 0.15 * w - 0.45 * h
				jaw = 0.8 * maxf(w * 0.3, h)
				fwd = 0.25 * h
			"mordisco":
				neck += 0.55 * w - 0.75 * h
				head = 0.2 * w + 0.15 * h
				jaw = 0.9 * w + 0.1 * h
				pitch += 0.12 * w - 0.22 * h
				fwd = -0.1 * w + 0.3 * h
			"coletazo":
				# gira de costado y la cola llega como un látigo
				yaw = _side * (-0.7 * w + 1.9 * h)
				whip = _side * (0.55 * w - 1.0 * h)
				rise = -hip * 0.1 * w
				roll = -_side * 0.16 * h
				neck += 0.15 * w
				jaw = 0.4 * w
				fwd = 0.1 * w + 0.25 * h
			"cabezazo":
				# agacha el casco y embiste
				neck += 0.3 * w - 1.05 * h
				head = -0.25 * w - 0.75 * h
				pitch += 0.12 * w - 0.32 * h
				rise = -hip * 0.12 * w
				fwd = -0.25 * w + 0.55 * h
			"pico":
				neck += 0.35 * w - 0.95 * h
				head = 0.1 * w + 0.45 * h
				pitch += 0.1 * w - 0.2 * h
				fwd = -0.08 * w + 0.18 * h
	pitch += 0.12 * _hurt
	yaw += 0.3 * _hurt * _hurt_side
	roll += 0.12 * _hurt * _hurt_side
	# el alarde: se planta, echa el cuello atrás y ruge sacudiendo la cabeza
	if roar > 0.0:
		pitch += (0.16 if quad else 0.3) * roar
		neck += (0.45 if quad else 0.4) * roar
		head -= 0.25 * roar
		jaw = maxf(jaw, (0.95 + 0.06 * sin(t * 31.0)) * roar)
		yaw += 0.09 * sin(t * 13.0) * roar
		if quad:
			arms[me] = [Vector2(hip * 0.32, hip * 0.3) * roar, roar, 0.5 * roar]
	# herido de gravedad: cojea de una pata y lleva la cabeza baja
	if limp > 0.0:
		bob -= hip * 0.1 * limp * go * maxf(sin(pt + (0.0 if _side > 0.0 else PI)), 0.0)
		roll += 0.09 * limp * go * sin(pt) * _side
		neck -= 0.22 * limp
	# al cruzar la ventana: encoge las patas y pasa estirado
	if vault >= 0.0:
		var v := sin(PI * clampf(vault, 0.0, 1.0))
		bob += hip * 0.45 * v
		pitch += 0.35 * cos(PI * clampf(vault, 0.0, 1.0)) * v
		for sd: String in ["_n", "_f"]:
			kicks[sd] = [Vector2(-hip * 0.35, hip * 0.55) * v, v, -0.7 * v]
			arms[sd] = [Vector2(hip * 0.45, hip * 0.6) * v, v, 0.8 * v]
	roll -= clampf(turn * 0.05, -0.16, 0.16) * go
	# muerto: se vence de lado con las patas flojas
	var d := _ease(dead)
	rise -= hip * 0.3 * d * (1.0 - d)
	var up := bob + rise
	# de pie: la postura de reposo del laboratorio (agazapado en el coche) no cuenta para el cuerpo
	_r.erase(body)
	(a.bones[body] as Node3D).position = a.bone_pivot(body)
	_turn_z(body, pitch)
	if a.bones.has("postura"):
		(a.bones["postura"] as Node3D).quaternion = Quaternion.IDENTITY
		(a.bones["postura"] as Node3D).position = Vector3.ZERO
	for sd: String in ["_n", "_f"]:
		var ph := phase + (0.0 if sd == "_n" else (lerpf(0.5, 0.12, run) if quad else 0.5))
		var st := _step(ph, duty, stride, lift)
		_put_leg(legs.dt, sd, st, go * (1.0 - d), kicks[sd], pitch, up)
		if quad:
			var pf := phase + (0.25 if sd == "_n" else 0.75) if run < 0.35 else phase + (0.5 if sd == "_n" else 0.62)
			_put_leg(legs.df, sd, _step(pf, duty, stride, lift), go * (1.0 - d), arms[sd], pitch, up)
	_add("cuello", Vector3(0, -yaw * 0.6 + look * 0.5, neck - 0.3 * d))
	_add("cabeza", Vector3(0, -yaw * 0.4 + look * 0.5, head + 0.05 * sin(t * 1.4)))
	_add("mandibula", Vector3(0, 0, -maxf(jaw, 0.5 * _hurt)))
	var wag := 0.09 * sin(pt) * go + 0.04 * sin(t * 1.6)
	for i in 7:
		_add("cola%d" % i, Vector3(0, wag * (1.0 if quad else 0.7) + whip * 0.28 - clampf(turn * 0.05, -0.12, 0.12), (-0.10 * run if quad else 0.0) + 0.05 * maxf(w, h)))
	for near in [true, false]:
		var sd := "_n" if near else "_f"
		var sg := 1.0 if near else -1.0
		_add("brazo" + sd, Vector3(-0.2 * sg * maxf(w, h), 0, 0.12 * sin(pt + (0.0 if near else PI)) * go + 0.75 * maxf(w, h)))
		_add("antebrazo" + sd, Vector3(0, 0, -0.55 * w + 0.25 * h))
		_add("oreja" + sd, Vector3(0, 0, 0.8 * maxf(w, h)))
	a.show_shadow(clampf(1.0 - up / hip, 0.0, 1.0) * (1.0 - d))
	root_off = Vector3(fwd * hip * mpc * 1.2, up * mpc, 0)
	root_rot = Vector3(roll + d * 1.5 * _side, yaw, 0)
	match style:
		1:  # de bruces, con la inercia
			root_rot.x = roll + d * 1.35 * _side
			root_rot.z = -0.5 * sin(PI * d)
			root_off.x += d * hip * mpc * minf(_speed, 4.0) * 0.4
		2:  # medio giro antes de caer
			root_rot.y += d * 1.1 * _side
	root_off.y += d * hip * mpc * 0.16


func _put_leg(names: Array, sd: String, st: Array, go: float, act: Array, pitch: float, up: float) -> void:
	var k: float = act[1]
	var off := Vector2(st[0], st[1]) * go * (1.0 - k) + (act[0] as Vector2)
	_leg(names, sd, off, pitch, float(st[2]) * go * (1.0 - k) + float(act[2]), Vector2(0, up * (1.0 - k)))
