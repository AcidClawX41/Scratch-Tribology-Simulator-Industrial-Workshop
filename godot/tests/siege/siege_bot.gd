## Un soldado simulado para probar el asedio: dispara a lo que tiene a la vista, refuerza ventanas, recarga y compra. No es
## un jugador bueno ni malo a propósito: aim es la fracción de balas que da.
extends RefCounted

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Game = preload("res://core/siege/siege_game.gd")

const SPEED := 4.2

var g: Game
var pos := M.START
var aim := 0.6
var _cd := 0.0
var _rel := 0.0
var _x := 0
var log_rounds: Array = []


func _init(seed_text: String, accuracy: float) -> void:
	g = Game.new(seed_text, 10)
	aim = accuracy


func _r() -> float:
	_x = (_x * 1103515245 + 12345) & 0x7FFFFFFF
	return float(_x) / 2147483647.0


func play(max_round: int, max_s := 3600.0) -> int:
	var dt := 0.1
	while g.state != "fin" and g.round_n <= max_round and g.time_s < max_s:
		_think(dt)
		g.step(dt, pos)
		for e: Dictionary in g.take_events():
			if e.k == "ronda_fin":
				log_rounds.append({ "n": e.n, "t": g.time_s, "pts": g.points, "hp": g.hp, "arma": g.weapon().id, "lost": g.stats.lost })
	return g.round_n


func _target() -> RefCounted:
	var best: RefCounted = null
	var bd := 14.0
	for e: RefCounted in g.enemies:
		if not e.alive() or absf(e.pos.y - pos.y) > 1.5:
			continue
		var d: float = e.pos.distance_to(pos)
		var seen: bool = (e.phase != "caza" and d < 9.0) or e.phase == "caza" and (d < 3.0 or g.nav.clear(g.nav.closest(pos), g.nav.closest(e.pos)))
		if seen and d < bd:
			bd = d
			best = e
	return best


func _think(dt: float) -> void:
	_cd -= dt
	if _rel > 0.0:
		_rel -= dt
		if _rel <= 0.0:
			g.reload()
	var e := _target()
	if e != null:
		_shoot(e)
		var d: Vector3 = pos - e.pos
		if e.phase == "caza" and d.length() < 3.5:
			_walk(g.nav.closest(pos + d.normalized() * 2.0), dt)
		return
	if g.can_reload() and _rel <= 0.0:
		_rel = g.reload_s()
	if _shop(dt):
		return
	# la ventana más rota de las cercanas
	var goal := -1
	var worst := 0.5
	for i in M.WINDOWS.size():
		var w: Dictionary = M.WINDOWS[i]
		if not g.rooms.has(w.room) or absf((w.p as Vector3).y - pos.y) > 1.0:
			continue
		var bad := float(g.gaps(i)) - pos.distance_to(w.p) * 0.12
		if not g.repair_todo(i).is_empty() and bad > worst - 1.4:
			worst = bad + 1.4
			goal = i
	if goal < 0:
		var up := g.offer(pos)
		if up.get("kind", "") == "marco" and g.points > int(up.price) * 3:
			g.buy(up)
	if goal >= 0:
		var q: Vector3 = (M.WINDOWS[goal].p as Vector3) - (M.WINDOWS[goal].out as Vector3) * 1.2
		if pos.distance_to(q) < 0.5 or g.window_near(pos) == goal:
			g.repair(goal, dt)
		else:
			_walk(q, dt)


func _walk(to: Vector3, dt: float) -> void:
	var p: PackedVector3Array = g.nav.path(pos, to)
	if p.is_empty():
		return
	var d: Vector3 = p[0] - pos
	pos = p[0] if d.length() < SPEED * dt else pos + d.normalized() * SPEED * dt


func _shoot(e: RefCounted) -> void:
	if _rel > 0.0 or _cd > 0.0:
		return
	if not g.fire():
		if g.can_reload():
			_rel = g.reload_s()
		elif g.weapons.size() > 1:
			g.hand = (g.hand + 1) % g.weapons.size()
		else:
			# sin balas: a cuchillo
			if e.pos.distance_to(pos) < D.KNIFE.reach:
				g.hurt(e, float(D.KNIFE.dmg), "", "cuchillo")
			_cd = 0.8
		return
	var w: Dictionary = D.WEAPONS[g.weapon().id]
	_cd = maxf(60.0 / float(w.rpm), 0.16)
	for _i in int(w.get("pellets", 1)):
		if _r() < aim:
			g.hurt(e, g.bullet(pos.distance_to(e.pos)), "cabeza" if _r() < 0.15 else "")


const PLAN := ["subfusil", "bombeo", "asalto"]


func _shop(dt: float) -> bool:
	# puertas en orden y lo que haga falta, si sobra dinero
	var want := ""
	var goal := Vector3.ZERO
	var w := g.weapon()
	for i in M.BUYS.size():
		var b: Dictionary = M.BUYS[i]
		if not g.rooms.has(b.room):
			continue
		var o := g._offer_buy(i)
		if bool(o.done) or o.has("off") or g.points < int(o.price) + 200:
			continue
		var useful: bool = b.kind in ["tabla", "mejora", "banco", "luz", "prensa"] or (b.kind == "arma" and (b.id == w.id and int(w.reserve) < int(D.WEAPONS[w.id].reserve) / 3
			or (g.has_weapon(b.id) < 0 and D.WEAPONS[b.id].price > 1000 and D.WEAPONS[b.id].price > D.WEAPONS[w.id].price)))
		if useful:
			want = b.id
			goal = M.buy_pos(i) + (b.n as Vector3) * 0.9
	if want == "":
		for d: Dictionary in M.DOORS:
			if g.doors.get(d.id, false) or g.points < int(d.price) + 500 or not (g.rooms.has(d.rooms[0]) or g.rooms.has(d.rooms[1])):
				continue
			want = d.id
			goal = d.p
			break
	if want == "":
		return false
	var o := g.offer(pos)
	if not o.is_empty() and o.id == want:
		g.buy(o)
		return true
	_walk(g.nav.closest(goal), dt)
	return true
