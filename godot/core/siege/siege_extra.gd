## Modo asedio · la corriente, las trampas y el cuaderno: lo que hay en el edificio además de ventanas y armas. Lo guarda y lo
## mueve siege_game.gd en cada paso; app/siege lo dibuja.
extends RefCounted

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")

var power := false  # hay corriente
var traps := {}  # id → { t: lo que le queda encendida, cool: lo que falta para repetir }
var notes := {}  # número de hoja → true


static func door_of(id: String) -> Dictionary:
	for d: Dictionary in M.DOORS:
		if d.id == D.TRAPS[id].door:
			return d
	return {}


func running(id: String) -> bool:
	return traps.has(id) and float(traps[id].t) > 0.0


func start(id: String) -> void:
	traps[id] = { "t": float(D.TRAPS[id].s), "cool": float(D.TRAPS[id].s) + float(D.TRAPS[id].cool) }


## Si un punto (los pies) está en la boca de la trampa. La trampa funciona aunque la puerta siga cerrada: no hay quien pase.
static func inside(id: String, p: Vector3) -> bool:
	var d := door_of(id)
	var c: Vector3 = d.p
	var v := Vector2(p.x - c.x, p.z - c.z)
	if d.axis == "z":
		v = Vector2(v.y, v.x)
	return absf(p.y - c.y) < 1.0 and absf(v.x) < D.TRAP_ZONE.x and absf(v.y) < D.TRAP_ZONE.y


func step(dt: float, g: RefCounted) -> void:
	for id: String in traps.keys():
		var t: Dictionary = traps[id]
		var was := float(t.t) > 0.0
		t.t = maxf(float(t.t) - dt, 0.0)
		t.cool = float(t.cool) - dt
		if was:
			_bite(id, dt, g)
			if float(t.t) <= 0.0:
				g.tell("trampa_fin", { "id": id })
		if float(t.cool) <= 0.0:
			traps.erase(id)
	for i in D.NOTES.size():
		var at: Vector3 = D.NOTES[i].at
		if not notes.has(i) and at.distance_to(g.player_pos) < 1.35:
			notes[i] = true
			g.tell("nota", { "i": i, "n": notes.size(), "all": notes.size() == D.NOTES.size() })
			if notes.size() == D.NOTES.size():
				g.earn(D.NOTES_PRIZE)


func _bite(id: String, dt: float, g: RefCounted) -> void:
	var info: Dictionary = D.TRAPS[id]
	for e: RefCounted in g.enemies.duplicate():
		if e.phase == "caza" and inside(id, e.pos):
			g.burn(e, float(info.dps) * dt)
	if inside(id, g.player_pos):
		g.scorch(float(info.you) * dt)
