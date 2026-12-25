## Modo asedio · los animales en pantalla: su modelo (los del laboratorio, con caché y repuestos), el movimiento, la garra de
## su nivel y dónde se les da (cabeza o cuerpo).
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const Animal3D = preload("res://app/lab/animals/animal3d.gd")
const AnimalArt = preload("res://app/lab/animals/animal_art.gd")
const MovingCar = preload("res://core/lab/moving_car.gd")
const Moves = preload("res://app/siege/siege_moves.gd")

const FADE_FROM := 1.5  # s tras caer: el cuerpo se deshace
const FADE_S := 0.7
const HEAD := { "ave": 0.13, "mamifero": 0.24, "corredora": 0.13, "teropodo": 0.17 }

var quality := 2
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
			views[e.id] = { "a": a, "m": Moves.new(a, bool(e.spec.air), e.id), "pivot": pivot, "sp": e.sp, "off": Vector3.ZERO }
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
	var anim: String = D.ATTACKS[e.atk].anim if e.atk != "" else ""
	m.apply(dt, t + float(e.id) * 1.7, e.moving, anim, e.atk_k(), dead, float(e.spec.get("wing_hz", 0.0)))
	var pivot: Node3D = v.pivot
	pivot.position = e.pos + Vector3(0, e.alt, 0)
	pivot.rotation.y = e.yaw
	var root: Node3D = v.a.root
	root.position = m.root_off
	root.rotation = m.root_rot
	if bool(e.spec.air):
		# la altura de vuelo es la del pecho
		root.position.y -= size_of(e.sp).x * 0.45 * (1.0 - dead)
	if e.phase == "cae":
		var f := clampf((e.t - FADE_FROM) / FADE_S, 0.0, 1.0)
		v.a.set_alpha(1.0 - f)


func hit(id: int) -> void:
	if views.has(id):
		(views[id].m as Moves).hit()


## Las dos esferas de blanco de un animal, en el mundo: [cabeza, su radio, tronco, su radio].
func targets(id: int) -> Array:
	var v: Dictionary = views[id]
	var root: Node3D = v.a.root
	var xf := root.global_transform
	var s := size_of(v.sp)
	var kind: String = v.a.kind
	var head: Vector3 = xf * v.a.bone_point("cabeza")
	var fwd: Vector3 = (v.pivot as Node3D).global_basis.x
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
