## Modo asedio · un animal: qué hace en cada momento, sin gráficos. Fases: «llega» (fuera, hasta su ventana), «rompe» (ataca
## los tablones), «entra» (se cuela por el hueco), «caza» (sigue y ataca al soldado) y «cae» (muerto). app/siege/enemies lee
## la posición, la fase y el ataque en curso y le pone el movimiento.
extends RefCounted

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")

const OUT_FAR := 8.0
const OUT_NEAR := 0.75
const IN_NEAR := 0.95
const REPATH_S := 0.45
const STAGGER_S := 0.45
const SLOW_K := 0.18
const FALL_S := 2.6
const TAUNT_S := 1.1
const TAUNT_P := 0.3

var id := 0
var sp := ""
var spec: Dictionary
var tier := 0
var hp := 1.0
var hp_max := 1.0
var speed := 1.0
var pos := Vector3.ZERO
var yaw := 0.0  # hacia dónde mira: 0 = +x
var alt := 0.0  # altura de vuelo sobre el suelo
var phase := "llega"
var t := 0.0
var window := 0
var moving := 0.0  # velocidad de verdad (m/s), para el paso
var atk := ""  # ataque en curso
var atk_t := 0.0
var atk_hit := false
var cool := 0.0
var stagger := 0.0
var aim_board := -1
var last_part := ""  # dónde le dieron la última vez
var alpha := false
var taunt := 0.0  # lo que le queda de alarde: se planta y enseña las garras

var _path := PackedVector3Array()
var _path_t := 0.0
var _side := 1.0


func setup(n: int, species: String, tier_i: int, hp_k: float, speed_k: float, win: int, x: float) -> void:
	id = n
	sp = species
	spec = D.SPECIES[species]
	tier = tier_i
	hp_max = float(spec.hp) * hp_k
	hp = hp_max
	speed = float(spec.speed) * speed_k * lerpf(0.92, 1.08, x)
	window = win
	_side = 1.0 if x > 0.5 else -1.0
	var w: Dictionary = M.WINDOWS[win]
	var out: Vector3 = w.out
	pos = (w.p as Vector3) + out * OUT_FAR + Vector3(out.z, 0, out.x) * (x - 0.5) * 5.0
	if not bool(spec.air) and M.floor_of((w.p as Vector3).y) != 0:
		pos = (w.p as Vector3) + out * 4.0  # el andamio o el túnel no dan para más
	alt = 2.2 if bool(spec.air) else 0.0
	yaw = atan2(out.z, -out.x)
	cool = 0.3 + x * 0.6


var slow := 0.0  # s que le quedan medio helado
var fire := 0.0  # s que le quedan ardiendo


func make_alpha() -> void:
	alpha = true
	hp_max *= float(D.ALPHA.hp)
	hp = hp_max
	speed *= 0.92


func alive() -> bool:
	return phase != "cae"


## Avance del ataque: 0..1 el aviso, 1..2 el golpe, 2..3 la vuelta.
func atk_k() -> float:
	if atk == "":
		return 0.0
	var a: Dictionary = D.ATTACKS[atk]
	if atk_t < float(a.wind):
		return atk_t / float(a.wind)
	if atk_t < float(a.wind) + float(a.hit):
		return 1.0 + (atk_t - float(a.wind)) / float(a.hit)
	return 2.0 + minf((atk_t - float(a.wind) - float(a.hit)) / float(a.back), 1.0)


## Un paso. g: siege_game.gd.
func step(dt: float, g: RefCounted) -> void:
	t += dt
	moving = 0.0
	if phase == "cae":
		alt = maxf(alt - dt * 5.0, 0.0)
		return
	if slow > 0.0:
		slow -= dt
		dt *= SLOW_K if not alpha else 0.5
	if stagger > 0.0:
		stagger -= dt
		return
	cool = maxf(cool - dt, 0.0)
	if taunt > 0.0:
		taunt -= dt
		_turn(g.player_pos - pos, dt)
		return
	match phase:
		"llega":
			_arrive(dt)
		"rompe":
			_break(dt, g)
		"entra":
			_enter(dt, g)
		"caza":
			_hunt(dt, g)


func _go(to: Vector3, dt: float, k := 1.0) -> bool:
	var d := to - pos
	d.y = 0.0
	var len := d.length()
	var s := speed * k * dt
	if len > 0.02:
		_turn(d, dt)
	if len <= s:
		pos = Vector3(to.x, pos.y, to.z)
		return true
	pos += d / len * s
	moving = speed * k
	return false


func _turn(d: Vector3, dt: float) -> void:
	yaw = rotate_toward(yaw, atan2(-d.z, d.x), dt * 9.0)


func _phase(p: String) -> void:
	phase = p
	t = 0.0
	atk = ""


func _arrive(dt: float) -> void:
	var w: Dictionary = M.WINDOWS[window]
	var goal: Vector3 = (w.p as Vector3) + (w.out as Vector3) * (OUT_NEAR + float(spec.r))
	if bool(spec.air):
		alt = lerpf(alt, 1.0, 1.0 - exp(-dt * 1.2))
	if _go(goal, dt):
		_phase("rompe")


func _break(dt: float, g: RefCounted) -> void:
	var w: Dictionary = M.WINDOWS[window]
	_turn(-(w.out as Vector3), dt)
	if bool(spec.air):
		alt = lerpf(alt, 0.95, 1.0 - exp(-dt * 3.0))
	if atk == "":
		if g.gaps(window) >= int(spec.gap):
			_phase("entra")
		elif cool <= 0.0:
			_begin(_pick(g, 0.0, true))
			aim_board = g.pick_board(window)
		return
	_run_attack(dt, func() -> void: g.claw_board(self))


func _enter(dt: float, g: RefCounted) -> void:
	var w: Dictionary = M.WINDOWS[window]
	var goal: Vector3 = (w.p as Vector3) - (w.out as Vector3) * (IN_NEAR + float(spec.r) * 0.5)
	if _go(goal, dt, 0.8):
		_phase("caza")
		# algunos se plantan al entrar, si no tienen al soldado encima
		if pos.distance_to(g.player_pos) > 3.0 and (alpha or g.rnd() < TAUNT_P):
			taunt = TAUNT_S
			g.tell("alarde", { "e": self })


func _hunt(dt: float, g: RefCounted) -> void:
	var target: Vector3 = g.player_pos
	var to := target - pos
	var same := absf(to.y) < 1.2
	to.y = 0.0
	var dist := to.length()
	if bool(spec.air):
		alt = lerpf(alt, 1.0 if atk != "" else 1.35, 1.0 - exp(-dt * 3.0))
	if atk != "":
		_turn(to, dt)
		var a: Dictionary = D.ATTACKS[atk]
		var k := atk_k()
		if k >= 1.0 and k < 2.0 and float(a.far) > 2.5 and dist > float(spec.r) + 0.55:
			# salto, picado y embestida: se lanza
			_go(pos + to, dt, minf(float(a.far) / float(a.hit) / speed, 5.0))
		_run_attack(dt, func() -> void: g.claw_player(self, dist if same else 99.0))
		return
	if same and dist < 5.2 and cool <= 0.0 and g.may_attack():
		var pick := _pick(g, dist, false)
		if pick != "" and g.nav.clear(g.nav.closest(pos), g.nav.closest(target)):
			_begin(pick)
			return
	var keep := float(spec.r) + 0.7
	if same and cool > 0.0 and dist < keep + 1.4 and bool(spec.air):
		# entre picado y picado la rapaz se aparta girando
		var away := (-to.normalized() + Vector3(-to.z, 0, to.x).normalized() * _side).normalized()
		_slide(away, dt, 0.7, g)
		return
	if same and dist < keep:
		_turn(to, dt)
		return
	_path_t -= dt
	if _path.is_empty() or _path_t <= 0.0:
		_path = g.nav.path(pos, target)
		_path_t = REPATH_S * lerpf(0.8, 1.3, fmod(float(id) * 0.37, 1.0))
	if _path.is_empty():
		return
	var next := _path[0]
	if _go(next, dt):
		_path.remove_at(0)
	pos.y = g.ground(pos)


func _slide(dir: Vector3, dt: float, k: float, g: RefCounted) -> void:
	var to: Vector3 = pos + dir * speed * k * dt
	var c: Vector3 = g.nav.closest(to)
	if Vector2(c.x - to.x, c.z - to.z).length() < 0.4 and absf(c.y - pos.y) < 0.5:
		pos = Vector3(to.x, pos.y, to.z)
		moving = speed * k
	_turn(g.player_pos - pos, dt)


## El ataque que toca: a la ventana, cualquiera que use la garra a pie quieto; al soldado, uno al que llegue.
func _pick(g: RefCounted, dist: float, at_board: bool) -> String:
	var opts: Array = []
	var sum := 0.0
	for a: String in spec.attacks:
		var far := float(D.ATTACKS[a].far)
		if at_board:
			if a == "picado" or bool(D.ATTACKS[a].get("indoor", false)):
				continue
		elif dist > far + float(spec.r) or (far > 2.5 and dist < 1.6):
			continue
		opts.append(a)
		sum += float(D.ATTACKS[a].w)
	var x: float = g.rnd() * sum
	for a: String in opts:
		x -= float(D.ATTACKS[a].w)
		if x < 0.0:
			return a
	return "" if opts.is_empty() else String(opts[0])


func _begin(a: String) -> void:
	atk = a
	atk_t = 0.0
	atk_hit = false


func _run_attack(dt: float, hit: Callable) -> void:
	var a: Dictionary = D.ATTACKS[atk]
	atk_t += dt
	if not atk_hit and atk_t >= float(a.wind) + float(a.hit) * 0.6:
		atk_hit = true
		hit.call()
	if atk_t >= float(a.wind) + float(a.hit) + float(a.back):
		atk = ""
		cool = lerpf(1.1, 0.35, clampf(speed / 6.0, 0.0, 1.0)) + 0.4 * fmod(float(id) * 0.61, 1.0)
