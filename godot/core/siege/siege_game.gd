## Modo asedio · la partida entera sin gráficos: soldado, puntos, armas, ventanas, puertas, rondas, animales y premios. La
## pantalla (app/siege) mueve al soldado y dispara, llama aquí a step(), hurt(), buy()… y dibuja los avisos que salen
## (take_events). Con la misma semilla y las mismas órdenes, la misma partida.
extends RefCounted

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Waves = preload("res://core/siege/siege_waves.gd")
const Bar = preload("res://core/siege/siege_barricade.gd")
const Nav = preload("res://core/siege/siege_nav.gd")
const Enemy = preload("res://core/siege/siege_enemy.gd")
const Rng = preload("res://core/shared/rng.gd")

const REACH := 2.0
const MAX_ATTACKERS := 3
const MAX_MARKS := 14

var nav: RefCounted
var player_pos := M.START
var round_n := 0
var state := "descanso"  # descanso, ronda, fin
var clock := D.FIRST_BREAK_S
var time_s := 0.0
var points := D.START_POINTS
var hp := D.HEALTH
var since_hurt := 99.0
var weapons: Array = []  # { id, mag, reserve, forged }
var hand := 0
var grenades := 2
var perks := {}
var board_mat := 0  # el material que se pone ahora
var windows: Array = []  # una lista de 6 tablones: { hp, mat, marks }
var doors := {}  # id → abierta
var rooms := { "vestibulo": true }
var enemies: Array = []
var drops: Array = []  # { id, kind, pos, t }
var power := {}  # premio → segundos que le quedan
var stats := { "kills": 0, "by": {}, "shots": 0, "hits": 0, "crits": 0, "boards": 0, "lost": 0, "earned": 0, "tier": 0 }

var alive_cap := 10
var to_spawn := 0

var _rng: RefCounted
var _spawn_t := 0.0
var _next := 1
var _events: Array = []
var _board_pts := 0
var _repair := 0.0
var _drops_round := 0
var _since_drop := 0


func _init(seed_text := "asedio", cap := 10) -> void:
	nav = Nav.new()
	alive_cap = cap
	_rng = Rng.new(Rng.seed_of(seed_text))
	for _w in M.WINDOWS.size():
		var b: Array = []
		for _i in D.BOARDS_PER_WINDOW:
			b.append({ "hp": 1.0, "mat": 0, "marks": [] })
		windows.append(b)
	weapons.append(_new_weapon(D.START_WEAPON))


func rnd() -> float:
	return _rng.next()


func take_events() -> Array:
	var e := _events
	_events = []
	return e


func _say(k: String, more := {}) -> void:
	more["k"] = k
	_events.append(more)


## ---- El reloj ----

func step(dt: float, pos: Vector3) -> void:
	if state == "fin":
		return
	time_s += dt
	player_pos = pos
	since_hurt += dt
	if since_hurt > D.HEAL_WAIT_S and hp < hp_max():
		hp = minf(hp + D.HEAL_PER_S * dt, hp_max())
	for k: String in power.keys():
		power[k] = float(power[k]) - dt
		if float(power[k]) <= 0.0:
			power.erase(k)
			_say("premio_fin", { "id": k })
	if state == "descanso":
		clock -= dt
		if clock <= 0.0:
			_start_round()
	else:
		_spawn(dt)
	for e: Enemy in enemies:
		e.step(dt, self)
		if state == "fin":
			return
	_separate()
	var n := enemies.size()
	enemies = enemies.filter(func(e: Enemy) -> bool: return e.alive() or e.t < Enemy.FALL_S)
	if state == "ronda" and to_spawn <= 0 and (n == 0 or not enemies.any(func(e: Enemy) -> bool: return e.alive())):
		_end_round()
	_step_drops(dt)


func _start_round() -> void:
	round_n += 1
	state = "ronda"
	to_spawn = Waves.count(round_n)
	_spawn_t = 0.0
	_board_pts = 0
	_drops_round = 0
	_say("ronda", { "n": round_n, "news": Waves.news(round_n) })


func _end_round() -> void:
	state = "descanso"
	clock = D.BREAK_S
	grenades = mini(grenades + int(D.GRENADE.per_round), int(D.GRENADE.max))
	_say("ronda_fin", { "n": round_n })
	if Waves.is_hunt(round_n):
		_drop("municion", player_pos + Vector3(0.0, 0.0, 0.0))


func alive_n() -> int:
	var n := 0
	for e: Enemy in enemies:
		n += 1 if e.alive() else 0
	return n


func left() -> int:
	return to_spawn + alive_n()


func _spawn(dt: float) -> void:
	_spawn_t -= dt
	if to_spawn <= 0 or _spawn_t > 0.0 or alive_n() >= Waves.alive_max(round_n, alive_cap):
		return
	_spawn_t = Waves.gap_s(round_n) * lerpf(0.7, 1.3, rnd())
	to_spawn -= 1
	spawn(Waves.pick_species(round_n, rnd()), Waves.pick_tier(round_n, rnd()))


func spawn(species: String, tier: int, win := -1) -> Enemy:
	var e := Enemy.new()
	if win < 0:
		win = _pick_window(species)
	e.setup(_next, species, tier, Waves.hp_mult(maxi(round_n, 1)), Waves.speed_mult(maxi(round_n, 1)), win, rnd())
	_next += 1
	enemies.append(e)
	stats.tier = maxi(int(stats.tier), tier)
	_say("aparece", { "e": e })
	return e


## Una ventana de una sala abierta: más probable cuanto más cerca del soldado. Lo que no trepa ni vuela no va a la planta alta.
func _pick_window(species: String) -> int:
	var s: Dictionary = D.SPECIES[species]
	var opts: Array = []
	for i in M.WINDOWS.size():
		var w: Dictionary = M.WINDOWS[i]
		var p: Vector3 = w.p
		if not rooms.has(w.room) or (p.y > 1.0 and not bool(s.air) and not bool(s.get("climb", false))):
			continue
		var d := player_pos.distance_to(p) + absf(player_pos.y - p.y) * 2.5
		opts.append([i, 1.0 / (4.0 + d * d * 0.12)])
	var sum := 0.0
	for o: Array in opts:
		sum += float(o[1])
	var x := rnd() * sum
	for o: Array in opts:
		x -= float(o[1])
		if x < 0.0:
			return o[0]
	return opts[0][0]


func _separate() -> void:
	for i in enemies.size():
		var a: Enemy = enemies[i]
		if a.phase != "caza":
			continue
		for j in range(i + 1, enemies.size()):
			var b: Enemy = enemies[j]
			if b.phase != "caza" or absf(a.pos.y - b.pos.y) > 1.0:
				continue
			var d := Vector2(b.pos.x - a.pos.x, b.pos.z - a.pos.z)
			var min_d := (float(a.spec.r) + float(b.spec.r)) * 0.95
			if d.length() < min_d:
				var n := d.normalized() if d.length() > 0.01 else Vector2(1, 0).rotated(float(a.id))
				var push := n * (min_d - d.length()) * 0.5
				_push(a, -push)
				_push(b, push)


func _push(e: Enemy, d: Vector2) -> void:
	var to := e.pos + Vector3(d.x, 0, d.y)
	var c: Vector3 = nav.closest(to)
	if Vector2(c.x - to.x, c.z - to.z).length() < 0.4 and absf(c.y - e.pos.y) < 0.5:
		e.pos = Vector3(to.x, e.pos.y, to.z)


## Altura del suelo bajo un punto (los pies): la rampa si pisa una, o la planta.
func ground(p: Vector3) -> float:
	for s: Dictionary in M.STAIRS:
		if M.in_rect(M.stair_rect(s), p.x, p.z, 0.05):
			var y := M.stair_y(s, p.x, p.z)
			if absf(y - p.y) < 0.9:
				return y
	return M.floor_y(M.floor_of(p.y))


## ---- Garras contra tablones ----

func gaps(w: int) -> int:
	var n := 0
	for b: Dictionary in windows[w]:
		n += 1 if float(b.hp) <= 0.0 else 0
	return n


## El tablón que ataca: de los que quedan, casi siempre el más tocado.
func pick_board(w: int) -> int:
	var best := -1
	for i in D.BOARDS_PER_WINDOW:
		var b: Dictionary = windows[w][i]
		if float(b.hp) <= 0.0:
			continue
		if best < 0 or float(b.hp) < float(windows[w][best].hp) or (is_equal_approx(float(b.hp), float(windows[w][best].hp)) and rnd() < 0.4):
			best = i
	return best


func claw_board(e: Enemy) -> void:
	var i := e.aim_board
	if i < 0 or float(windows[e.window][i].hp) <= 0.0:
		i = pick_board(e.window)
	if i < 0:
		return
	var b: Dictionary = windows[e.window][i]
	var r := Bar.bite(e.sp, e.tier, int(b.mat), e.atk)
	b.hp = maxf(float(b.hp) - float(r.part), 0.0)
	var a: Dictionary = D.ATTACKS[e.atk]
	# el sitio del zarpazo en el tablón (−1…1 a lo largo y a lo ancho) y su inclinación
	var mark := { "x": lerpf(-0.75, 0.75, rnd()), "y": lerpf(-0.5, 0.5, rnd()), "ang": lerpf(-0.5, 0.5, rnd()) + (PI if rnd() < 0.5 else 0.0),
		"len": float(a.len), "n": int(a.claws), "gap": float(a.spread), "um": float(r.um), "how": String(a.how), "mark": r.mark,
		"through": bool(r.through), "part": float(r.part) }
	if r.mark != "nada":
		(b.marks as Array).append(mark)
		if (b.marks as Array).size() > MAX_MARKS:
			(b.marks as Array).pop_front()
	_say("zarpazo", { "e": e, "w": e.window, "b": i, "mat": b.mat, "mark": mark, "broken": float(b.hp) <= 0.0 })
	if bool(r.through):
		# la garra asoma por el otro lado: ojo con pegarse a la ventana
		var w: Dictionary = M.WINDOWS[e.window]
		var d := player_pos - (w.p as Vector3)
		if absf(d.y) < 1.0 and Vector2(d.x, d.z).length() < 0.95:
			_hurt_player(float(e.spec.dmg) * 0.4 * float(D.tier(e.tier).dmg), e)
	if float(b.hp) <= 0.0:
		stats.lost = int(stats.lost) + 1
		(b.marks as Array).clear()


## La ventana a la que se llega desde un punto, o −1.
func window_near(p: Vector3) -> int:
	var best := -1
	var bd := 1.7
	for i in M.WINDOWS.size():
		var q: Vector3 = M.WINDOWS[i].p
		if absf(q.y - p.y) > 1.0 or not rooms.has(M.WINDOWS[i].room):
			continue
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < bd:
			bd = d
			best = i
	return best


## Qué haría ahora el refuerzo en esa ventana: poner un tablón que falta, cambiar uno peor por el material nuevo o uno roído.
## { i, why } o {} si está perfecta.
func repair_todo(w: int) -> Dictionary:
	var worst := -1
	for i in D.BOARDS_PER_WINDOW:
		if float(windows[w][i].hp) <= 0.0:
			return { "i": i, "why": "falta" }
	for i in D.BOARDS_PER_WINDOW:
		if int(windows[w][i].mat) < board_mat:
			return { "i": i, "why": "material" }
	for i in D.BOARDS_PER_WINDOW:
		var h := float(windows[w][i].hp)
		if h < 0.95 and (worst < 0 or h < float(windows[w][worst].hp)):
			worst = i
	return {} if worst < 0 else { "i": worst, "why": "roído" }


func repair_s() -> float:
	return D.REPAIR_S * (0.5 if perks.has("cafe") else 1.0)


## Mantener pulsado «reforzar»: devuelve el avance (0..1) del tablón en curso.
func repair(w: int, dt: float) -> float:
	var todo := repair_todo(w)
	if todo.is_empty():
		_repair = 0.0
		return 0.0
	_repair += dt
	if _repair >= repair_s():
		_repair = 0.0
		_put(w, int(todo.i))
	return _repair / repair_s()


func stop_repair() -> void:
	_repair = 0.0


func _put(w: int, i: int) -> void:
	windows[w][i] = { "hp": 1.0, "mat": board_mat, "marks": [] }
	stats.boards = int(stats.boards) + 1
	if _board_pts < D.BOARD_PTS_ROUND:
		_board_pts += D.PTS_BOARD
		_earn(D.PTS_BOARD)
	_say("tabla", { "w": w, "b": i, "mat": board_mat })


## ---- El soldado ----

func hp_max() -> float:
	return D.HEALTH * (2.0 if perks.has("placas") else 1.0)


func may_attack() -> bool:
	var n := 0
	for e: Enemy in enemies:
		n += 1 if e.phase == "caza" and e.atk != "" else 0
	return n < MAX_ATTACKERS


func claw_player(e: Enemy, dist: float) -> void:
	var a: Dictionary = D.ATTACKS[e.atk]
	if dist > minf(float(a.far), 1.9) + float(e.spec.r) * 0.6:
		_say("falla", { "e": e })
		return
	_hurt_player(float(e.spec.dmg) * float(a.k) * float(D.tier(e.tier).dmg), e)


func _hurt_player(d: float, e: Enemy) -> void:
	hp -= d
	since_hurt = 0.0
	_say("herida", { "e": e, "dmg": d, "how": String(D.ATTACKS[e.atk].how) if e.atk != "" else "aranazo", "from": e.pos })
	if hp <= 0.0:
		hp = 0.0
		state = "fin"
		_say("fin", { "n": round_n })


func weapon() -> Dictionary:
	return weapons[hand]


func _new_weapon(id: String) -> Dictionary:
	var w: Dictionary = D.WEAPONS[id]
	return { "id": id, "mag": int(w.mag), "reserve": int(w.reserve), "forged": false }


func mag_size(w: Dictionary) -> int:
	return int(ceil(float(D.WEAPONS[w.id].mag) * (float(D.FORGE.mag) if w.forged else 1.0)))


func weapon_name(w: Dictionary) -> String:
	return String(D.WEAPONS[w.id].name) + (" · reforjada" if w.forged else "")


func reload_s() -> float:
	return float(D.WEAPONS[weapon().id].reload) * (0.5 if perks.has("manos") else 1.0)


## Gasta un cartucho. false: vacío.
func fire() -> bool:
	var w := weapon()
	if int(w.mag) <= 0:
		return false
	w.mag = int(w.mag) - 1
	stats.shots = int(stats.shots) + 1
	return true


func can_reload() -> bool:
	var w := weapon()
	return int(w.mag) < mag_size(w) and int(w.reserve) > 0


## Fin de una recarga (o de un cartucho si se cargan de uno en uno).
func reload() -> void:
	var w := weapon()
	var n := mini(mag_size(w) - int(w.mag), int(w.reserve))
	if bool(D.WEAPONS[w.id].get("shells", false)):
		n = mini(n, 1)
	w.mag = int(w.mag) + n
	w.reserve = int(w.reserve) - n


## Daño de una bala a esa distancia.
func bullet(dist: float) -> float:
	var w := weapon()
	var d: Dictionary = D.WEAPONS[w.id]
	var k := float(D.FORGE.dmg) if w.forged else 1.0
	if d.has("range"):
		k *= lerpf(1.0, 0.25, clampf((dist - float(d.range) * 0.5) / float(d.range), 0.0, 1.0))
	return float(d.dmg) * k


func hurt(e: Enemy, dmg: float, part: String, by := "bala") -> bool:
	if not e.alive():
		return false
	var crit := part == "cabeza"
	if power.has("letal"):
		dmg = e.hp
	elif crit and by == "bala":
		dmg *= float(D.WEAPONS[weapon().id].crit)
	e.hp -= dmg
	e.last_part = part
	if by == "bala":
		stats.hits = int(stats.hits) + 1
	if dmg > e.hp_max * 0.3 and e.phase != "entra":
		e.stagger = Enemy.STAGGER_S
		e.atk = ""
	if e.hp > 0.0:
		_earn(D.PTS_HIT)
		_say("tocado", { "e": e, "dmg": dmg, "crit": crit })
		return false
	var pts := D.PTS_KNIFE if by == "cuchillo" else (D.PTS_CRIT if crit else D.PTS_KILL)
	_earn(pts)
	stats.kills = int(stats.kills) + 1
	stats.crits = int(stats.crits) + (1 if crit else 0)
	stats.by[e.sp] = int(stats.by.get(e.sp, 0)) + 1
	e.phase = "cae"
	e.t = 0.0
	e.atk = ""
	_say("muerte", { "e": e, "crit": crit, "pts": pts * _mult(), "by": by })
	_maybe_drop(e.pos)
	return true


func explode(p: Vector3) -> void:
	for e: Enemy in enemies.duplicate():
		var d := p.distance_to(e.pos + Vector3(0, e.alt + 0.4, 0))
		if e.alive() and d < float(D.GRENADE.radius):
			hurt(e, float(D.GRENADE.dmg) * lerpf(1.0, 0.3, d / float(D.GRENADE.radius)) * lerpf(1.0, 3.0, clampf(float(round_n) / 30.0, 0.0, 1.0)), "", "granada")


func _mult() -> int:
	return 2 if power.has("dobles") else 1


func _earn(n: int) -> void:
	points += n * _mult()
	stats.earned = int(stats.earned) + n * _mult()


## ---- Compras ----

func pay(n: int) -> bool:
	if points < n:
		_say("sin_puntos", { "price": n })
		return false
	points -= n
	return true


func has_weapon(id: String) -> int:
	for i in weapons.size():
		if weapons[i].id == id:
			return i
	return -1


## Lo que se puede hacer desde un punto: { kind, i, text, price, ok } o {}.
func offer(p: Vector3) -> Dictionary:
	for d: Dictionary in M.DOORS:
		var q: Vector3 = d.p
		if not doors.get(d.id, false) and absf(q.y - p.y) < 1.0 and Vector2(q.x - p.x, q.z - p.z).length() < REACH:
			return { "kind": "puerta", "id": d.id, "text": "Abrir %s" % d.name, "price": int(d.price) }
	for i in M.BUYS.size():
		var q := M.buy_pos(i)
		# solo por su cara del muro
		if (p - q).dot(M.BUYS[i].n) > 0.0 and absf(q.y - p.y) < 1.0 and Vector2(q.x - p.x, q.z - p.z).length() < REACH * 0.85:
			return _offer_buy(i)
	return {}


func _offer_buy(i: int) -> Dictionary:
	var b: Dictionary = M.BUYS[i]
	var out := { "kind": b.kind, "id": b.id, "i": i, "price": 0, "text": "", "done": false }
	match String(b.kind):
		"arma":
			var w: Dictionary = D.WEAPONS[b.id]
			var own := has_weapon(b.id)
			out.price = int(w.ammo) if own >= 0 else int(w.price)
			out.text = "Munición de %s" % String(w.name).to_lower() if own >= 0 else String(w.name)
			out.note = w.note
			out.done = own >= 0 and int(weapons[own].reserve) >= int(w.reserve) and int(weapons[own].mag) >= mag_size(weapons[own])
		"tabla":
			for j in D.BOARDS.size():
				if D.BOARDS[j].id == b.id:
					out.board = j
					out.price = int(D.BOARDS[j].price)
					out.text = "Refuerzos de %s" % String(D.BOARDS[j].name).to_lower()
					out.note = D.BOARDS[j].note
					out.done = board_mat >= j
		"mejora":
			out.price = int(D.PERKS[b.id].price)
			out.text = D.PERKS[b.id].name
			out.note = D.PERKS[b.id].note
			out.done = perks.has(b.id)
		"banco":
			out.price = int(D.FORGE.price)
			out.text = "Reforjar %s" % String(D.WEAPONS[weapon().id].name).to_lower()
			out.note = "El doble de daño y medio cargador más."
			out.done = bool(weapon().forged)
	return out


func buy(o: Dictionary) -> bool:
	if o.is_empty() or bool(o.get("done", false)) or not pay(int(o.price)):
		return false
	match String(o.kind):
		"puerta":
			_open(o.id)
		"arma":
			var own := has_weapon(o.id)
			if own >= 0:
				weapons[own].reserve = int(D.WEAPONS[o.id].reserve)
				weapons[own].mag = mag_size(weapons[own])
			elif weapons.size() < D.WEAPON_SLOTS:
				weapons.append(_new_weapon(o.id))
				hand = weapons.size() - 1
			else:
				weapons[hand] = _new_weapon(o.id)
		"tabla":
			board_mat = int(o.board)
		"mejora":
			perks[o.id] = true
			if o.id == "placas":
				hp = hp_max()
		"banco":
			weapon().forged = true
			weapon().mag = mag_size(weapon())
	_say("compra", { "o": o })
	return true


func _open(id: String) -> void:
	doors[id] = true
	nav.open_door(id)
	_say("puerta", { "id": id })
	_flood()


## Las salas a las que se llega: solo por sus ventanas entran.
func _flood() -> void:
	var grew := true
	while grew:
		grew = false
		for d: Dictionary in M.DOORS:
			if doors.get(d.id, false):
				grew = _join(d.rooms[0], d.rooms[1]) or grew
		for s: Dictionary in M.STAIRS:
			var gate := M.DOORS.any(func(d: Dictionary) -> bool: return d.get("stairs", "") == s.id)
			if not gate:
				grew = _join(s.from, s.to) or grew


func _join(a: String, b: String) -> bool:
	if rooms.has(a) == rooms.has(b):
		return false
	rooms[a] = true
	rooms[b] = true
	return true


## ---- Premios ----

func _maybe_drop(p: Vector3) -> void:
	_since_drop += 1
	if _drops_round >= D.DROPS_PER_ROUND or rnd() > D.DROP_CHANCE * (1.0 + float(_since_drop) / 14.0) or not nav.reachable(player_pos, p):
		return
	_since_drop = 0
	_drops_round += 1
	var ids := D.DROPS.keys()
	_drop(ids[mini(int(rnd() * ids.size()), ids.size() - 1)], p)


func _drop(id: String, p: Vector3) -> void:
	var c: Vector3 = nav.closest(p)
	drops.append({ "id": id, "pos": c, "t": 0.0, "n": _next })
	_next += 1
	_say("premio", { "id": id, "pos": c })


func _step_drops(dt: float) -> void:
	for d: Dictionary in drops:
		d.t = float(d.t) + dt
		if (d.pos as Vector3).distance_to(player_pos) < 1.3:
			d.t = 999.0
			_take(d.id)
	drops = drops.filter(func(d: Dictionary) -> bool: return float(d.t) < 25.0)


func _take(id: String) -> void:
	_say("premio_cogido", { "id": id })
	if float(D.DROPS[id].s) > 0.0:
		power[id] = float(D.DROPS[id].s)
	match id:
		"municion":
			for w: Dictionary in weapons:
				w.reserve = int(D.WEAPONS[w.id].reserve)
				w.mag = mag_size(w)
			grenades = int(D.GRENADE.max)
		"carpintero":
			for w in windows.size():
				if rooms.has(M.WINDOWS[w].room):
					for i in D.BOARDS_PER_WINDOW:
						windows[w][i] = { "hp": 1.0, "mat": maxi(int(windows[w][i].mat), board_mat), "marks": [] }
			_earn(200)
			_say("ventanas")
		"silbato":
			for e: Enemy in enemies:
				if e.alive() and bool(e.spec.air):
					hurt(e, e.hp + 1.0, "", "silbato")
