## Modo asedio · los animales en pantalla: su modelo (los del laboratorio, con caché y repuestos), el movimiento, la garra de
## su nivel y dónde se les da (cabeza o cuerpo).
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const Animal3D = preload("res://app/lab/animals/animal3d.gd")
const AnimalArt = preload("res://app/lab/animals/animal_art.gd")
const MovingCar = preload("res://core/lab/moving_car.gd")
const M = preload("res://core/siege/siege_map.gd")
const Moves = preload("res://app/siege/siege_moves.gd")

const FADE_FROM := 1.5  # s tras caer: el cuerpo se deshace
const FADE_S := 0.7
## Lo que se arrima cada uno a los tablones (m) y a qué altura le queda la garra al golpear: medido con el modelo.
const REACH := { "lechuza": [0.62, 0.69], "halcon": [0.62, 0.64], "buho": [0.5, 0.8], "buitre": [0.12, 0.9], "aguila": [0.54, 0.77],
	"arpia": [0.55, 0.72], "velociraptor": [0.34, 1.37], "casuario": [0.12, 0.69], "tigre": [0.62, 0.72], "oso": [0.45, 1.11],
	"velociraptor_pelicula": [0.0, 1.36] }
## Los ojos encendidos: de ámbar a blanco azulado según el nivel de sus garras.
const EYES := [Color(1.0, 0.5, 0.08), Color(1.0, 0.4, 0.06), Color(1.0, 0.26, 0.05), Color(1.0, 0.1, 0.06), Color(1.0, 0.1, 0.3), Color(0.75, 0.25, 1.0), Color(0.5, 0.8, 1.0)]
const ALPHA_K := 1.22  # el alfa, algo más grande que los suyos
const HEAD := { "ave": 0.13, "mamifero": 0.24, "corredora": 0.13, "teropodo": 0.17 }

var quality := 2
var eye := Vector3.ZERO  # dónde está el soldado: las fieras lo miran
var views := {}  # id → {a, m, pivot, sp, tier, dead}

var _cache := {}
var _spare := {}


## Alto, largo y envergadura reales (core/lab/moving_car.gd).
static func size_of(sp: String) -> Vector3:
	var b: Dictionary = MovingCar.BODIES[sp]
	var v := func(k: String) -> float:
		var x: Variant = b.get(k, 0.0)
		return float((x as Dictionary).value) if x is Dictionary else float(x)
	return Vector3(v.call("height_m"), v.call("length_m"), v.call("span_m"))


static func make(sp: String, cache: Dictionary, q := "movil") -> RefCounted:
	return Animal3D.build(sp, String(AnimalArt.postures_of(sp)[0]) if not bool(D.SPECIES[sp].air) else "abiertas", size_of(sp),
		{ "quality": q, "cache": cache, "claw_env": "taller" })


## Prepara los modelos antes de jugar: uno de cada especie de la lista.
func warm(sp: String) -> void:
	if not _spare.has(sp):
		_spare[sp] = []
	if (_spare[sp] as Array).is_empty() and not _cache.has("listo_" + sp):
		_cache["listo_" + sp] = true
		(_spare[sp] as Array).append(make(sp, _cache))


func _take(sp: String) -> RefCounted:
	var s: Array = _spare.get(sp, [])
	return s.pop_back() if not s.is_empty() else make(sp, _cache)


func sync(dt: float, t: float, enemies: Array) -> void:
	var seen := {}
	for e: RefCounted in enemies:
		seen[e.id] = true
		if not views.has(e.id):
			var a := _take(e.sp)
			var pivot := Node3D.new()
			add_child(pivot)
			pivot.add_child(a.root)
			var tier: Dictionary = D.tier(e.tier)
			a.set_claws(e.tier == 0, String(tier.inlay), Color(String(tier.col)))
			a.set_eye_glow(EYES[mini(int(e.tier), EYES.size() - 1)] * 2.6)
			views[e.id] = { "a": a, "m": Moves.new(a, bool(e.spec.air), e.id), "pivot": pivot, "sp": e.sp, "up": 0.0, "lift": 0.0, "yaw": e.yaw, "turn": 0.0, "roar": 0.0 }
			pivot.scale = Vector3.ONE * (ALPHA_K if e.alpha else 1.0)
		_pose(dt, t, e, views[e.id])
	for id: int in views.keys():
		if not seen.has(id):
			var v: Dictionary = views[id]
			(v.pivot as Node3D).remove_child(v.a.root)
			(v.pivot as Node3D).queue_free()
			if not _spare.has(v.sp):
				_spare[v.sp] = []
			(_spare[v.sp] as Array).append(v.a)
			views.erase(id)


func _pose(dt: float, t: float, e: RefCounted, v: Dictionary) -> void:
	var m: Moves = v.m
	var dead := clampf(e.t / 0.55, 0.0, 1.0) if e.phase == "cae" else 0.0
	# lo que el movimiento necesita saber: giro, cojera, alarde, hacia dónde mira y si está cruzando la ventana
	var rate := wrapf(e.yaw - float(v.yaw), -PI, PI) / maxf(dt, 0.001)
	v.yaw = e.yaw
	v.turn = lerpf(float(v.turn), clampf(rate, -5.0, 5.0), 1.0 - exp(-dt * 6.0))
	v.roar = move_toward(float(v.roar), 1.0 if e.taunt > 0.0 and e.alive() else 0.0, dt * 4.5)
	m.turn = v.turn
	m.roar = smoothstep(0.0, 1.0, float(v.roar))
	m.limp = smoothstep(0.35, 0.12, e.hp / e.hp_max) if e.alive() else 0.0
	m.vault = -1.0
	if e.phase == "entra":
		var w: Dictionary = M.WINDOWS[e.window]
		m.vault = clampf((0.75 - (e.pos - (w.p as Vector3)).dot(w.out)) / 1.7, 0.0, 1.0)
	var to := eye - (e.pos as Vector3)
	var want := clampf(wrapf(atan2(-to.z, to.x) - e.yaw, -PI, PI), -0.8, 0.8) if e.phase in ["caza", "entra"] and e.alive() else 0.0
	m.look = lerpf(m.look, want, 1.0 - exp(-dt * 5.0))
	var anim: String = D.ATTACKS[e.atk].anim if e.atk != "" else ""
	m.apply(dt, t + float(e.id) * 1.7, e.moving, anim, e.atk_k(), dead, float(e.spec.get("wing_hz", 0.0)))
	var pivot: Node3D = v.pivot
	pivot.position = e.pos + Vector3(0, e.alt, 0)
	pivot.rotation.y = e.yaw
	var root: Node3D = v.a.root
	root.position = m.root_off
	root.rotation = m.root_rot
	_climb(dt, e, v)
	if bool(e.spec.air):
		# la altura de vuelo es la del pecho
		root.position.y -= size_of(e.sp).x * 0.45 * (1.0 - dead)
	if e.phase == "cae":
		var f := clampf((e.t - FADE_FROM) / FADE_S, 0.0, 1.0)
		v.a.set_alpha(1.0 - f)


## En la ventana, el animal se arrima hasta que la garra toca el tablón al que apunta. Los mamíferos se alzan sobre las patas
## de atrás y los de dos patas bajas se encaraman al alféizar (por dentro no se les ven los pies).
func _climb(dt: float, e: RefCounted, v: Dictionary) -> void:
	v.up = move_toward(float(v.up), 1.0 if e.phase == "rompe" else 0.0, dt * 2.8)
	var up := smoothstep(0.0, 1.0, float(v.up))
	if up <= 0.0:
		return
	var s := size_of(e.sp)
	var root: Node3D = v.a.root
	var reach: Array = REACH[e.sp]
	if e.phase == "rompe" and e.aim_board >= 0:
		var y := M.WIN_SILL + (float(e.aim_board) + 0.5) * M.WIN_H / float(D.BOARDS_PER_WINDOW)
		v.lift = lerpf(float(v.lift), clampf(y - float(reach[1]), 0.0, 1.0 if bool(e.spec.air) else 0.35), 1.0 - exp(-dt * 7.0))
	if v.a.kind == "mamifero":
		var a := asin(clampf((1.5 - s.x) / (s.y * 0.8), 0.0, 0.8)) * up
		var hip := Vector3(-s.y * 0.3, 0, 0)
		var turn := Basis(Vector3(0, 0, 1), a)
		root.position = hip + turn * (root.position - hip)
		root.basis = turn * root.basis
	elif not bool(e.spec.air):
		root.position.y += maxf(1.4 - s.x, 0.0) * up
	root.position += Vector3(float(reach[0]), float(v.lift), 0) * up


func hit(id: int) -> void:
	if views.has(id):
		# de qué lado viene el tiro, para que el respingo vaya al contrario
		var p: Node3D = views[id].pivot
		(views[id].m as Moves).hit(clampf((eye - p.position).normalized().dot(p.basis.z.normalized()) * 1.6, -1.0, 1.0))


## Las dos esferas de blanco de un animal, en el mundo: [cabeza, su radio, tronco, su radio].
func targets(id: int) -> Array:
	var v: Dictionary = views[id]
	var root: Node3D = v.a.root
	var xf := root.global_transform
	var s := size_of(v.sp) * (v.pivot as Node3D).scale.x
	var kind: String = v.a.kind
	var head: Vector3 = xf * v.a.bone_point("cabeza")
	var fwd: Vector3 = (v.pivot as Node3D).global_basis.x.normalized()
	var hr: float = clampf(s.x * float(HEAD[kind]) * 0.9, 0.09, 0.3)
	head += fwd * hr * 0.5
	var b := "cuerpo"
	if kind == "mamifero":
		b = "hombro_n"
	var body: Vector3 = xf * v.a.bone_point(b)
	if kind == "mamifero":
		body += fwd * -s.y * 0.13
		body.y -= s.x * 0.05
	return [head, hr, body, clampf((s.y if kind == "mamifero" else s.x) * 0.24, 0.17, 0.55)]


## El primer animal que toca un rayo antes de max_d: {id, part, d, p} o {}.
func ray(from: Vector3, dir: Vector3, max_d: float, enemies: Array, skip := {}) -> Dictionary:
	var best := {}
	var bd := max_d
	for e: RefCounted in enemies:
		if e.phase == "cae" or skip.has(e.id) or not views.has(e.id):
			continue
		var g := targets(e.id)
		for i in 2:
			var c: Vector3 = g[i * 2]
			var r: float = g[i * 2 + 1]
			var along := (c - from).dot(dir)
			if along < 0.0:
				continue
			var off := (from + dir * along - c).length()
			if off > r:
				continue
			var d := along - sqrt(r * r - off * off)
			if d < bd:
				bd = d
				best = { "id": e.id, "e": e, "part": "cabeza" if i == 0 else "cuerpo", "d": d, "p": from + dir * d }
	return best


## Dónde está la garra que golpea (la más adelantada), en el mundo.
func claw_at(id: int) -> Vector3:
	var v: Dictionary = views[id]
	var best := Vector3.ZERO
	var x := -INF
	for p: Vector3 in v.a.claw_points():
		if p.x > x:
			x = p.x
			best = p
	return (v.a.root as Node3D).global_transform * best


func clear() -> void:
	for id: int in views:
		views[id].a.free_nodes()
		(views[id].pivot as Node3D).queue_free()
	views.clear()


func _exit_tree() -> void:
	for sp: String in _spare:
		for a: RefCounted in _spare[sp]:
			if is_instance_valid(a.root) and not a.root.is_inside_tree():
				a.root.free()
	_spare.clear()
