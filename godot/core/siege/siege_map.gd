## Modo asedio · el edificio: un cuartel con taller abandonado, de tres plantas, original de este proyecto. Todo son datos
## (salas, muros, huecos, escaleras, puertas, ventanas, compras y muebles): app/siege los dibuja y siege_nav.gd anda por
## ellos. Metros; x a la derecha, z hacia la entrada (la fachada está en z = 9), y arriba.
extends RefCounted

const FLOOR_Y := { -1: -3.6, 0: 0.0, 1: 3.8 }
const FLOOR_H := { -1: 3.2, 0: 3.4, 1: 3.4 }
const WALL := 0.3
const START := Vector3(-7.0, 0.0, 4.5)

## Ventana: ancho, alto, antepecho.
const WIN_W := 1.8
const WIN_H := 1.6
const WIN_SILL := 0.75
const DOOR_W := 1.8
const DOOR_H := 2.3

## Salas: [x0, x1, z0, z1, planta].
const ROOMS := {
	"vestibulo": { "name": "Vestíbulo", "r": [-14.0, -3.0, -1.0, 9.0], "f": 0 },
	"armeria": { "name": "Armería", "r": [-14.0, -3.0, -9.0, -1.0], "f": 0 },
	"nave": { "name": "Nave de máquinas", "r": [-3.0, 14.0, -9.0, 9.0], "f": 0 },
	"oficinas": { "name": "Oficinas", "r": [-14.0, -3.0, -1.0, 9.0], "f": 1 },
	"radio": { "name": "Sala de radio", "r": [-14.0, -3.0, -9.0, -1.0], "f": 1 },
	"galeria": { "name": "Galería", "r": [-3.0, 14.0, -9.0, 9.0], "f": 1 },
	"calderas": { "name": "Calderas", "r": [-14.0, -3.0, -9.0, 9.0], "f": -1 },
	"forja": { "name": "Forja", "r": [-3.0, 11.0, -9.0, 1.0], "f": -1 },
}

## Escaleras: a (abajo) y b (arriba) en el eje, ancho, y las salas que unen. Son rampas con peldaños dibujados.
const STAIRS := [
	{ "id": "s1", "a": Vector3(-2.0, 0.0, 7.5), "b": Vector3(-2.0, 3.8, 1.5), "w": 2.0, "from": "nave", "to": "galeria" },
	{ "id": "s2", "a": Vector3(-13.0, 0.0, 1.0), "b": Vector3(-13.0, 3.8, 7.0), "w": 2.0, "from": "vestibulo", "to": "oficinas" },
	{ "id": "s3", "a": Vector3(-13.0, -3.6, -1.5), "b": Vector3(-13.0, 0.0, -7.5), "w": 2.0, "from": "calderas", "to": "armeria" },
	{ "id": "s4", "a": Vector3(4.0, -3.6, -8.0), "b": Vector3(10.0, 0.0, -8.0), "w": 2.0, "from": "forja", "to": "nave" },
]
## El hueco de la galería sobre la nave.
const ATRIUM := [3.0, 10.0, -3.5, 4.0]

## Puertas y escombros que se abren pagando. axis: el muro es de x constante («x») o de z constante («z»).
const DOORS := [
	{ "id": "d1", "name": "la nave de máquinas", "p": Vector3(-3.0, 0.0, 0.2), "axis": "x", "price": 750, "rooms": ["vestibulo", "nave"] },
	{ "id": "d2", "name": "la armería", "p": Vector3(-7.0, 0.0, -1.0), "axis": "z", "price": 750, "rooms": ["vestibulo", "armeria"] },
	{ "id": "d3", "name": "las oficinas", "p": Vector3(-13.0, 0.0, 0.9), "axis": "z", "price": 1000, "rooms": ["vestibulo", "oficinas"], "stairs": "s2" },
	{ "id": "d4", "name": "el paso de la armería a la nave", "p": Vector3(-3.0, 0.0, -4.0), "axis": "x", "price": 1000, "rooms": ["armeria", "nave"] },
	{ "id": "d5", "name": "las calderas", "p": Vector3(-13.0, 0.0, -7.6), "axis": "z", "price": 1000, "rooms": ["armeria", "calderas"], "stairs": "s3" },
	{ "id": "d6", "name": "la forja", "p": Vector3(-3.0, -3.6, -2.0), "axis": "x", "price": 1250, "rooms": ["calderas", "forja"] },
	{ "id": "d7", "name": "la sala de radio", "p": Vector3(-6.0, 3.8, -1.0), "axis": "z", "price": 1000, "rooms": ["oficinas", "radio"] },
	{ "id": "d8", "name": "la galería", "p": Vector3(-3.0, 3.8, 0.2), "axis": "x", "price": 1250, "rooms": ["oficinas", "galeria"] },
	{ "id": "d9", "name": "el paso de la radio a la galería", "p": Vector3(-3.0, 3.8, -5.0), "axis": "x", "price": 1000, "rooms": ["radio", "galeria"] },
	{ "id": "d10", "name": "la galería", "p": Vector3(-2.0, 0.0, 7.6), "axis": "z", "price": 1250, "rooms": ["nave", "galeria"], "stairs": "s1" },
	{ "id": "d11", "name": "la forja", "p": Vector3(10.1, 0.0, -8.0), "axis": "x", "price": 1250, "rooms": ["nave", "forja"], "stairs": "s4" },
]

## Ventanas (y bocas de túnel en el sótano): p en el eje del muro a ras de suelo; out: hacia fuera.
const WINDOWS := [
	{ "p": Vector3(-9.5, 0.0, 9.0), "out": Vector3(0, 0, 1), "room": "vestibulo" },
	{ "p": Vector3(-5.5, 0.0, 9.0), "out": Vector3(0, 0, 1), "room": "vestibulo" },
	{ "p": Vector3(-14.0, 0.0, 8.0), "out": Vector3(-1, 0, 0), "room": "vestibulo" },
	{ "p": Vector3(-8.5, 0.0, -9.0), "out": Vector3(0, 0, -1), "room": "armeria" },
	{ "p": Vector3(-5.0, 0.0, -9.0), "out": Vector3(0, 0, -1), "room": "armeria" },
	{ "p": Vector3(3.0, 0.0, 9.0), "out": Vector3(0, 0, 1), "room": "nave" },
	{ "p": Vector3(10.0, 0.0, 9.0), "out": Vector3(0, 0, 1), "room": "nave" },
	{ "p": Vector3(14.0, 0.0, 0.0), "out": Vector3(1, 0, 0), "room": "nave" },
	{ "p": Vector3(1.0, 0.0, -9.0), "out": Vector3(0, 0, -1), "room": "nave" },
	{ "p": Vector3(-8.0, 3.8, 9.0), "out": Vector3(0, 0, 1), "room": "oficinas" },
	{ "p": Vector3(-14.0, 3.8, -5.0), "out": Vector3(-1, 0, 0), "room": "radio" },
	{ "p": Vector3(-7.0, 3.8, -9.0), "out": Vector3(0, 0, -1), "room": "radio" },
	{ "p": Vector3(6.0, 3.8, 9.0), "out": Vector3(0, 0, 1), "room": "galeria" },
	{ "p": Vector3(14.0, 3.8, 1.0), "out": Vector3(1, 0, 0), "room": "galeria" },
	{ "p": Vector3(4.0, 3.8, -9.0), "out": Vector3(0, 0, -1), "room": "galeria" },
	{ "p": Vector3(-14.0, -3.6, 4.0), "out": Vector3(-1, 0, 0), "room": "calderas" },
	{ "p": Vector3(-8.0, -3.6, 9.0), "out": Vector3(0, 0, 1), "room": "calderas" },
	{ "p": Vector3(11.0, -3.6, -3.0), "out": Vector3(1, 0, 0), "room": "forja" },
	{ "p": Vector3(1.0, -3.6, 1.0), "out": Vector3(0, 0, 1), "room": "forja" },
]

## Compras en la pared: p en la cara del muro (y = altura del suelo de la planta), n: hacia dentro de la sala.
const BUYS := [
	{ "kind": "arma", "id": "cerrojo", "p": Vector3(-7.4, 0.0, 9.0), "n": Vector3(0, 0, -1), "room": "vestibulo" },
	{ "kind": "arma", "id": "revolver", "p": Vector3(-3.0, 0.0, 4.2), "n": Vector3(-1, 0, 0), "room": "vestibulo" },
	{ "kind": "arma", "id": "colt", "p": Vector3(-9.6, 0.0, -1.0), "n": Vector3(0, 0, 1), "room": "vestibulo" },
	{ "kind": "tabla", "id": "roble", "p": Vector3(-3.0, 0.0, 6.6), "n": Vector3(-1, 0, 0), "room": "vestibulo" },
	{ "kind": "arma", "id": "recortada", "p": Vector3(-14.0, 0.0, -1.0), "n": Vector3(0, 0, -1), "room": "armeria", "at": -10.4 },
	{ "kind": "arma", "id": "bombeo", "p": Vector3(-3.0, 0.0, -6.6), "n": Vector3(-1, 0, 0), "room": "armeria" },
	{ "kind": "mejora", "id": "cafe", "p": Vector3(-4.6, 0.0, -1.0), "n": Vector3(0, 0, -1), "room": "armeria" },
	{ "kind": "arma", "id": "subfusil", "p": Vector3(6.5, 0.0, 9.0), "n": Vector3(0, 0, -1), "room": "nave" },
	{ "kind": "tabla", "id": "aluminio", "p": Vector3(14.0, 0.0, 4.6), "n": Vector3(-1, 0, 0), "room": "nave" },
	{ "kind": "mejora", "id": "manos", "p": Vector3(14.0, 0.0, -4.2), "n": Vector3(-1, 0, 0), "room": "nave" },
	{ "kind": "mejora", "id": "botas", "p": Vector3(-5.0, 3.8, 9.0), "n": Vector3(0, 0, -1), "room": "oficinas" },
	{ "kind": "tabla", "id": "inox", "p": Vector3(-9.4, 3.8, -1.0), "n": Vector3(0, 0, 1), "room": "oficinas" },
	{ "kind": "arma", "id": "asalto", "p": Vector3(10.5, 3.8, 9.0), "n": Vector3(0, 0, -1), "room": "galeria" },
	{ "kind": "tabla", "id": "zafiro", "p": Vector3(-10.4, 3.8, -9.0), "n": Vector3(0, 0, 1), "room": "radio" },
	{ "kind": "tabla", "id": "cuarzo", "p": Vector3(-3.0, -3.6, 5.0), "n": Vector3(-1, 0, 0), "room": "calderas" },
	{ "kind": "mejora", "id": "placas", "p": Vector3(0.6, -3.6, -9.0), "n": Vector3(0, 0, 1), "room": "forja" },
	{ "kind": "banco", "id": "armero", "p": Vector3(7.0, -3.6, 1.0), "n": Vector3(0, 0, -1), "room": "forja" },
	{ "kind": "tabla", "id": "diamante", "p": Vector3(11.0, -3.6, -5.6), "n": Vector3(-1, 0, 0), "room": "forja" },
]

## Muebles: model (app/siege/siege_props.gd), p, yaw (grados), box: medio tamaño en planta que estorba (0 = no estorba).
const PROPS := [
	{ "m": "cajas", "p": Vector3(-4.2, 0.0, 2.6), "yaw": 12.0, "box": Vector2(0.55, 0.55) },
	{ "m": "bidon_fuego", "p": Vector3(-9.0, 0.0, 3.4), "yaw": 0.0, "box": Vector2(0.35, 0.35) },
	{ "m": "caja_militar", "p": Vector3(-10.9, 0.0, 6.2), "yaw": 80.0, "box": Vector2(0.45, 0.6) },
	{ "m": "estanteria", "p": Vector3(-7.0, 0.0, -8.6), "yaw": 0.0, "box": Vector2(0.6, 0.35) },
	{ "m": "mesa", "p": Vector3(-8.0, 0.0, -4.6), "yaw": 90.0, "box": Vector2(0.45, 0.95) },
	{ "m": "cajas", "p": Vector3(-3.9, 0.0, -8.1), "yaw": 40.0, "box": Vector2(0.55, 0.55) },
	{ "m": "torno", "p": Vector3(6.6, 0.0, 0.6), "yaw": 0.0, "box": Vector2(1.7, 0.75) },
	{ "m": "fresadora", "p": Vector3(1.4, 0.0, -3.4), "yaw": 90.0, "box": Vector2(0.9, 0.9) },
	{ "m": "taladro", "p": Vector3(11.8, 0.0, 7.0), "yaw": 200.0, "box": Vector2(0.55, 0.55) },
	{ "m": "bidon_fuego", "p": Vector3(6.6, 0.0, 4.4), "yaw": 0.0, "box": Vector2(0.35, 0.35) },
	{ "m": "bidones", "p": Vector3(12.9, 0.0, -8.2), "yaw": 10.0, "box": Vector2(0.6, 0.45) },
	{ "m": "generador", "p": Vector3(0.6, 0.0, 6.4), "yaw": -20.0, "box": Vector2(0.6, 0.5) },
	{ "m": "mesa", "p": Vector3(-7.0, 3.8, 3.4), "yaw": 0.0, "box": Vector2(0.95, 0.45) },
	{ "m": "estanteria", "p": Vector3(-3.5, 3.8, 5.0), "yaw": 90.0, "box": Vector2(0.35, 0.6) },
	{ "m": "cajas", "p": Vector3(-10.6, 3.8, 1.0), "yaw": 25.0, "box": Vector2(0.55, 0.55) },
	{ "m": "radio", "p": Vector3(-10.4, 3.8, -2.0), "yaw": 180.0, "box": Vector2(0.95, 0.5) },
	{ "m": "bidon_fuego", "p": Vector3(-5.0, 3.8, -6.4), "yaw": 0.0, "box": Vector2(0.35, 0.35) },
	{ "m": "bidones", "p": Vector3(13.0, 3.8, -7.8), "yaw": 0.0, "box": Vector2(0.6, 0.45) },
	{ "m": "cajas", "p": Vector3(0.8, 3.8, -7.6), "yaw": 5.0, "box": Vector2(0.55, 0.55) },
	{ "m": "caja_militar", "p": Vector3(12.6, 3.8, 6.2), "yaw": 30.0, "box": Vector2(0.45, 0.6) },
	{ "m": "caldera", "p": Vector3(-6.0, -3.6, -6.8), "yaw": 0.0, "box": Vector2(1.0, 0.9) },
	{ "m": "caldera", "p": Vector3(-9.4, -3.6, -6.8), "yaw": 0.0, "box": Vector2(1.0, 0.9) },
	{ "m": "bidones", "p": Vector3(-4.0, -3.6, 8.0), "yaw": 60.0, "box": Vector2(0.6, 0.5) },
	{ "m": "bidon_fuego", "p": Vector3(-9.0, -3.6, 1.6), "yaw": 0.0, "box": Vector2(0.35, 0.35) },
	{ "m": "forja", "p": Vector3(4.6, -3.6, -3.4), "yaw": 0.0, "box": Vector2(0.9, 0.8) },
	{ "m": "yunque", "p": Vector3(2.4, -3.6, -3.6), "yaw": 30.0, "box": Vector2(0.4, 0.4) },
	{ "m": "cajas", "p": Vector3(-1.6, -3.6, -8.0), "yaw": -10.0, "box": Vector2(0.55, 0.55) },
]


static func floor_y(f: int) -> float:
	return float(FLOOR_Y[f])


## La planta en la que está una altura (la de los pies).
static func floor_of(y: float) -> int:
	if y < -1.8:
		return -1
	return 1 if y > 1.9 else 0


static func buy_pos(i: int) -> Vector3:
	var b: Dictionary = BUYS[i]
	var p: Vector3 = b.p
	return Vector3(float(b.at), p.y, p.z) if b.has("at") else p


static func stair(id: String) -> Dictionary:
	for s: Dictionary in STAIRS:
		if s.id == id:
			return s
	return {}


## La planta (rectángulo x0, x1, z0, z1) que ocupa una escalera.
static func stair_rect(s: Dictionary) -> Array:
	var a: Vector3 = s.a
	var b: Vector3 = s.b
	var h := float(s.w) * 0.5
	if absf(a.x - b.x) < 0.01:
		return [a.x - h, a.x + h, minf(a.z, b.z), maxf(a.z, b.z)]
	return [minf(a.x, b.x), maxf(a.x, b.x), a.z - h, a.z + h]


static func in_rect(r: Array, x: float, z: float, m := 0.0) -> bool:
	return x > float(r[0]) - m and x < float(r[1]) + m and z > float(r[2]) - m and z < float(r[3]) + m


## Altura del suelo en un punto de una escalera.
static func stair_y(s: Dictionary, x: float, z: float) -> float:
	var a: Vector3 = s.a
	var b: Vector3 = s.b
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var t := clampf(Vector2(x - a.x, z - a.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return lerpf(a.y, b.y, t)


## Los huecos del forjado de una planta (escaleras que suben hasta ella y el patio de la galería).
static func holes(f: int) -> Array:
	var out: Array = []
	for s: Dictionary in STAIRS:
		if absf((s.b as Vector3).y - floor_y(f)) < 0.01:
			out.append(stair_rect(s))
	if f == 1:
		out.append(ATRIUM)
	return out


## Los muros: [{ axis, at, from, to, f, doors: [centros], windows: [centros] }]. Los salen de las salas: cada lado, una vez.
static func walls() -> Array:
	var out: Array = []
	var seen := {}
	for id: String in ROOMS:
		var r: Array = ROOMS[id].r
		var f := int(ROOMS[id].f)
		for side in [["x", r[0], r[2], r[3]], ["x", r[1], r[2], r[3]], ["z", r[2], r[0], r[1]], ["z", r[3], r[0], r[1]]]:
			var key := "%s|%s|%d" % [side[0], side[1], f]
			var spans: Array = seen.get(key, [])
			var from := float(side[2])
			var to := float(side[3])
			# lo que ya cubre otro muro del mismo plano no se repite
			for sp: Array in spans:
				if from >= float(sp[0]) and from < float(sp[1]):
					from = float(sp[1])
				if to > float(sp[0]) and to <= float(sp[1]):
					to = float(sp[0])
			if to - from < 0.05:
				continue
			spans.append([from, to])
			seen[key] = spans
			var w := { "axis": side[0], "at": float(side[1]), "from": from, "to": to, "f": f, "doors": [], "windows": [] }
			for d: Dictionary in DOORS:
				if d.has("stairs") or d.axis != side[0] or floor_of((d.p as Vector3).y) != f:
					continue
				_opening(w, d.p, w.doors)
			for n: Dictionary in WINDOWS:
				if floor_of((n.p as Vector3).y) == f and (absf((n.out as Vector3).x) > 0.5) == (side[0] == "x"):
					_opening(w, n.p, w.windows)
			out.append(w)
	return out


static func _opening(w: Dictionary, p: Vector3, into: Array) -> void:
	var at := p.x if w.axis == "x" else p.z
	var along := p.z if w.axis == "x" else p.x
	if absf(at - float(w.at)) < 0.01 and along > float(w.from) and along < float(w.to):
		into.append(along)
