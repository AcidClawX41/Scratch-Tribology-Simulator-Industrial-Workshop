## Modo asedio · el soldado: anda, corre, mira, dispara, recarga, da cuchilladas, tira granadas y refuerza ventanas. Los
## mandos (teclado y ratón, mando o táctil) llegan ya leídos en «want»; las reglas las pone core/siege/siege_game.gd.
extends CharacterBody3D

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Game = preload("res://core/siege/siege_game.gd")
const Arms = preload("res://app/siege/siege_arms.gd")
const Herd = preload("res://app/siege/siege_herd.gd")
const Fx = preload("res://app/siege/siege_fx.gd")
const Audio = preload("res://app/siege/siege_audio.gd")

signal hit_mark(kill: bool, crit: bool)

const EYE := 1.62
const WALK := 3.5
const RUN := 5.4
const STAMINA_S := 5.0
const ASSIST_RAD := 0.09

var game: Game
var herd: Herd
var fx: Fx
var audio: Audio
var cam := Camera3D.new()
var arms := Arms.new()
var fov := 74.0
var assist := false  # imán suave al disparar: mando y táctil
var want := { "move": Vector2.ZERO, "fire": false, "ads": false, "run": false, "use": false }
var yaw := 0.0
var pitch := 0.0
var spread_now := 0.0
var stamina := 1.0
var repairing := 0.0  # avance de la tabla
var window := -1

var _cool := 0.0
var _fire_was := false
var _use_was := false
var _used := false
var _look := Vector2.ZERO
var _rec := 0.0
var _bloom := 0.0
var _shake := 0.0
var _tired := false
var _step := 0.0
var _cue := {}  # sonidos de la recarga por dar
var _reload := false
var _nades: Array = []
var _hammer_n := 0


func _init() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.3
	sh.height = 1.72
	cs.shape = sh
	cs.position.y = 0.86
	add_child(cs)
	cam.position.y = EYE
	cam.near = 0.04
	cam.far = 90.0
	add_child(cam)
	cam.add_child(arms)


func reset() -> void:
	position = M.START + Vector3(0, 0.05, 0)
	velocity = Vector3.ZERO
	yaw = PI * 0.75
	pitch = 0.0
	stamina = 1.0
	_reload = false
	arms.stop()
	arms.set_gun(game.weapon().id)
	arms.act("cambio", 0.5)


## Gira la vista (rad).
func look(d: Vector2) -> void:
	yaw = wrapf(yaw - d.x, -PI, PI)
	pitch = clampf(pitch - d.y, -1.45, 1.45)
	_look += d


func forward() -> Vector3:
	return -cam.global_basis.z


func step(dt: float) -> void:
	_move(dt)
	_guns(dt)
	_use(dt)
	_fly(dt)
	var vel := Vector2(velocity.x, velocity.z).length()
	_rec = lerpf(_rec, 0.0, 1.0 - exp(-dt * 7.0))
	_bloom = maxf(_bloom - dt * 4.0, 0.0)
	_shake = maxf(_shake - dt * 1.8, 0.0)
	var w: Dictionary = D.WEAPONS[game.weapon().id]
	arms.update(dt, vel, _look / maxf(dt, 0.001), want.ads, _running())
	_look = Vector2.ZERO
	rotation.y = yaw
	cam.rotation = Vector3(pitch + _rec + sin(Time.get_ticks_msec() * 0.05) * _shake * 0.02, 0, sin(Time.get_ticks_msec() * 0.043) * _shake * 0.03)
	cam.fov = lerpf(fov + (5.0 if _running() else 0.0), minf(float(w.fov), fov), smoothstep(0.0, 1.0, arms.ads))
	var s := lerpf(float(w.spread), float(w.ads), arms.ads)
	spread_now = s * (1.0 + 0.45 * clampf(vel / WALK, 0.0, 1.5) * (1.0 - 0.7 * arms.ads)) + _bloom


func _running() -> bool:
	return want.run and not _tired and not want.ads and not want.fire and arms.busy in ["", "recarga"] and (want.move as Vector2).y < -0.4 and velocity.length() > 2.5


func _move(dt: float) -> void:
	var m: Vector2 = (want.move as Vector2).limit_length(1.0)
	var run: bool = bool(want.run) and m.y < -0.4 and not want.ads and not want.fire and not _tired and repairing <= 0.0
	var boots: bool = game.perks.has("botas")
	if run and m.length() > 0.3:
		stamina -= dt / (STAMINA_S * (2.0 if boots else 1.0))
		if stamina <= 0.0:
			stamina = 0.0
			_tired = true
	else:
		stamina = minf(stamina + dt / 3.5, 1.0)
		if stamina > 0.35:
			_tired = false
	var s := (RUN if run else WALK) * (1.12 if boots else 1.0) * (0.6 if want.ads else 1.0) * (0.35 if repairing > 0.0 else 1.0)
	var dir := Basis(Vector3.UP, yaw) * Vector3(m.x, 0, m.y)
	var tgt := dir * s
	var k := 1.0 - exp(-dt * 11.0)
	velocity.x = lerpf(velocity.x, tgt.x, k)
	velocity.z = lerpf(velocity.z, tgt.z, k)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 14.0 * dt
	move_and_slide()
	if position.y < M.floor_y(-1) - 3.0:
		position = M.START  # por si acaso
	_step += Vector2(velocity.x, velocity.z).length() * dt
	if _step > (2.1 if run else 1.55):
		_step = 0.0
		audio.at("paso", global_position, -13.0 if run else -18.0, 1.0, 0.12)


# ════════ Armas ════════

func _guns(dt: float) -> void:
	_cool -= dt
	var w := game.weapon()
	var d: Dictionary = D.WEAPONS[w.id]
	if arms.gun_id != w.id:
		_reload = false
		arms.set_gun(w.id)
		arms.act("cambio", 0.45)
	if _reload:
		var k := arms.busy_t / arms.busy_s if arms.busy == "recarga" else 1.0
		for c: float in _cue.keys():
			if k >= c:
				audio.flat(_cue[c], -6.0)
				_cue.erase(c)
		if arms.busy != "recarga":
			_reload = false
			game.reload()
			# de uno en uno: sigue hasta llenar o hasta que se dispare
			if bool(d.get("shells", false)) and game.can_reload() and not want.fire:
				reload()
	var press: bool = want.fire and (not _fire_was or bool(d.get("auto", false)))
	if want.fire and _cool <= 0.0 and press:
		if _reload and bool(d.get("shells", false)) and int(w.mag) > 0:
			_reload = false
			arms.stop()
		if arms.busy == "":
			_shoot(w, d)
			_fire_was = true
	if not want.fire:
		_fire_was = false


func _shoot(w: Dictionary, d: Dictionary) -> void:
	if not game.fire():
		audio.flat("seco", -4.0)
		_cool = 0.25
		if game.can_reload():
			reload()
		return
	_cool = 60.0 / float(d.rpm)
	if assist:
		_magnet()
	var from := cam.global_position
	var n := int(d.get("pellets", 1))
	var totals := {}
	var far := Vector3.ZERO
	for i in n:
		far = _pellet(from, _dir(), int(d.pierce), totals, i < 4)
	fx.shot(arms.muzzle, far)
	audio.flat(w.id, -5.0 if n == 1 else -3.0, 1.0 if not w.forged else 0.9)
	for id: int in totals:
		var t: Array = totals[id]
		game.hurt(t[0], t[1], "cabeza" if t[2] * 2 > t[3] else "cuerpo")
	arms.shot(float(d.kick))
	_rec += deg_to_rad(float(d.kick)) * lerpf(0.75, 0.55, arms.ads)
	pitch = clampf(pitch + deg_to_rad(float(d.kick)) * 0.16, -1.45, 1.45)
	yaw += deg_to_rad(float(d.kick)) * randf_range(-0.14, 0.14)
	_bloom = minf(_bloom + float(d.kick) * 0.32, 3.5)
	if w.id == "cerrojo":
		get_tree().create_timer(0.38).timeout.connect(func() -> void: audio.flat("cerrojo_mano", -9.0))
	elif w.id == "bombeo":
		get_tree().create_timer(0.26).timeout.connect(func() -> void: audio.flat("corredera", -8.0, 0.8))


func _dir() -> Vector3:
	var a := randf() * TAU
	var r := deg_to_rad(spread_now) * sqrt(randf())
	var b := cam.global_basis
	return (-b.z + b.x * cos(a) * r + b.y * sin(a) * r).normalized()


## Una bala: atraviesa hasta pierce animales y acaba en la pared. Devuelve dónde.
func _pellet(from: Vector3, dir: Vector3, pierce: int, totals: Dictionary, marks: bool) -> Vector3:
	var end := from + dir * 60.0
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, end, 1))
	var max_d := 60.0
	if not wall.is_empty():
		end = wall.position
		max_d = from.distance_to(end)
	var skip := {}
	var k := 1.0
	for i in pierce:
		var h := herd.ray(from, dir, max_d, game.enemies, skip)
		if h.is_empty():
			break
		skip[h.id] = true
		if not totals.has(h.id):
			totals[h.id] = [h.e, 0.0, 0, 0]
		var t: Array = totals[h.id]
		t[1] += game.bullet(h.d) * k
		t[2] += 1 if h.part == "cabeza" else 0
		t[3] += 1
		k *= 0.75
		if marks:
			fx.burst("pluma" if bool(h.e.spec.air) or h.e.sp == "casuario" else "pelo", h.p, -dir, 0.3)
			fx.burst("sangre", h.p, dir, 0.15)
		if i == pierce - 1:
			return h.p
	if not wall.is_empty() and marks:
		fx.hole(end, wall.normal)
		fx.burst("pared", end, wall.normal, 0.15)
	return end


func _magnet() -> void:
	var best := ASSIST_RAD
	var aim := Vector3.ZERO
	for e: RefCounted in game.enemies:
		if e.phase == "cae" or not herd.views.has(e.id):
			continue
		var p: Vector3 = herd.targets(e.id)[2]
		var a := forward().angle_to(p - cam.global_position)
		if a < best:
			best = a
			aim = p
	if aim != Vector3.ZERO:
		var d := (aim - cam.global_position).normalized()
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 0.6)
		pitch = lerpf(pitch, asin(d.y), 0.6)
		rotation.y = yaw
		cam.rotation.x = pitch


func reload() -> void:
	if arms.busy != "" or _reload or not game.can_reload():
		return
	_reload = true
	var s := game.reload_s()
	arms.act("recarga", s)
	match String(game.weapon().id):
		"colt":
			_cue = { 0.16: "cargador_fuera", 0.58: "cargador_dentro", 0.82: "corredera" }
		"subfusil", "asalto":
			_cue = { 0.16: "cargador_fuera", 0.6: "cargador_dentro", 0.8: "corredera" }
		"cerrojo":
			_cue = { 0.08: "cerrojo_mano", 0.35: "cartucho", 0.55: "cartucho", 0.88: "cerrojo_mano" }
		"bombeo":
			_cue = { 0.45: "cartucho" }
		_:
			_cue = { 0.12: "cargador_fuera", 0.4: "cartucho", 0.65: "cartucho", 0.9: "cargador_dentro" }


func swap(to := -1) -> void:
	if game.weapons.size() < 2 or arms.busy in ["cuchillo", "granada"]:
		return
	var n := (game.hand + 1) % game.weapons.size() if to < 0 else to
	if n == game.hand or n >= game.weapons.size():
		return
	game.hand = n
	arms.stop()


func knife() -> void:
	if arms.busy in ["cuchillo", "granada", "cambio"]:
		return
	_reload = false
	var s := 60.0 / float(D.KNIFE.rpm)
	arms.act("cuchillo", s)
	audio.flat("cuchillo", -8.0)
	get_tree().create_timer(s * 0.3).timeout.connect(_stab)


func _stab() -> void:
	if game.state == "fin":
		return
	var best: RefCounted = null
	var bd := float(D.KNIFE.reach)
	for e: RefCounted in game.enemies:
		if e.phase == "cae" or not herd.views.has(e.id):
			continue
		var p: Vector3 = herd.targets(e.id)[2]
		var v := p - cam.global_position
		var d := v.length() - float(e.spec.r) * 0.6
		if d < bd and forward().angle_to(v) < 0.75:
			bd = d
			best = e
	if best != null:
		var p: Vector3 = herd.targets(best.id)[2]
		audio.at("carne", p, -4.0)
		fx.burst("pluma" if bool(best.spec.air) else "pelo", p, -forward(), 0.6)
		game.hurt(best, float(D.KNIFE.dmg), "", "cuchillo")


func grenade() -> void:
	if game.grenades <= 0 or arms.busy in ["cuchillo", "granada", "cambio"]:
		return
	_reload = false
	game.grenades -= 1
	arms.act("granada", 0.75)
	get_tree().create_timer(0.4).timeout.connect(_throw)


func _throw() -> void:
	var m := MeshInstance3D.new()
	m.mesh = (preload("res://app/siege/siege_props.gd")).glb("granada", 1.0)
	get_parent().add_child(m)
	m.global_position = cam.global_position + forward() * 0.45
	_nades.append({ "n": m, "v": forward() * 11.0 + Vector3(0, 3.0, 0) + velocity * 0.5, "t": float(D.GRENADE.fuse) })


func _fly(dt: float) -> void:
	for g: Dictionary in _nades:
		var n: MeshInstance3D = g.n
		g.t = float(g.t) - dt
		g.v = (g.v as Vector3) + Vector3(0, -12.0, 0) * dt
		var to: Vector3 = n.global_position + (g.v as Vector3) * dt
		var q := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(n.global_position, to + (g.v as Vector3).normalized() * 0.06, 1))
		if q.is_empty():
			n.global_position = to
		else:
			g.v = (g.v as Vector3).bounce(q.normal) * 0.38
			n.global_position = (q.position as Vector3) + (q.normal as Vector3) * 0.07
			if (g.v as Vector3).length() > 1.2:
				audio.at("corredera", n.global_position, -14.0, 1.7)
		n.rotate_x(dt * minf((g.v as Vector3).length(), 9.0))
		if float(g.t) <= 0.0:
			var p := n.global_position
			fx.boom(p)
			audio.at("explosion", p, 4.0)
			shake(clampf(1.4 - p.distance_to(global_position) / 9.0, 0.0, 1.0))
			game.explode(p)
			n.queue_free()
	_nades = _nades.filter(func(g: Dictionary) -> bool: return float(g.t) > 0.0)


func shake(k: float) -> void:
	_shake = maxf(_shake, k)


# ════════ Usar ════════

## Pulsar: comprar o abrir. Mantener junto a una ventana: reforzar.
func _use(dt: float) -> void:
	window = game.window_near(global_position)
	var o := game.offer(global_position)
	if want.use and not _use_was:
		_used = false
		if not o.is_empty() and not bool(o.get("done", false)):
			_used = true
			if game.buy(o):
				arms.act("cambio", 0.5)
	_use_was = want.use
	var fix: bool = want.use and not _used and window >= 0 and not game.repair_todo(window).is_empty() and arms.busy in ["", "tabla"]
	if fix:
		_reload = false
		repairing = game.repair(window, dt)
		if arms.busy == "":
			arms.act("tabla", game.repair_s())
			_hammer_n = 0
		var k := arms.busy_t / arms.busy_s
		if int(k * 3.0 + 0.5) > _hammer_n and _hammer_n < 3:
			_hammer_n += 1
			audio.flat("martillo", -9.0)
	else:
		if repairing > 0.0:
			game.stop_repair()
			if arms.busy == "tabla":
				arms.stop()
		repairing = 0.0


func clear() -> void:
	for g: Dictionary in _nades:
		(g.n as Node3D).queue_free()
	_nades.clear()
