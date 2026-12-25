## Modo asedio · lo que se sube de nivel y su precio, que crece con cada compra: cada ventana (marco), cada arma (banco del
## armero), cada mejora del soldado, la munición especial y los chicles. Aquí están las tablas y las cuentas; siege_game.gd
## cobra y pregunta. Todos los números son de juego.
extends RefCounted

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")

## El marco de una ventana, de 1 a 5. k: lo que deja pasar de cada zarpazo. zap: con corriente, le devuelve esa parte de su
## vida al que la toca.
const FRAMES := [
	{ "name": "Marco de madera", "price": 0, "k": 1.0 },
	{ "name": "Marco de acero", "price": 1000, "k": 0.75, "note": "Los anclajes aguantan un tercio más." },
	{ "name": "Doble anclaje", "price": 2500, "k": 0.56, "note": "Tirantes cruzados por detrás de los tablones." },
	{ "name": "Rejilla de acero", "price": 6000, "k": 0.42, "note": "Una malla delante: las garras llegan a medias." },
	{ "name": "Marco electrificado", "price": 14000, "k": 0.34, "zap": 0.16, "note": "Con corriente, quien la toca se lleva una descarga." },
]
## El banco del armero: niveles del arma. dmg: por cuánto; mag: cargador; reserve: munición.
const FORGE := [
	{ "price": 0, "dmg": 1.0, "mag": 1.0, "reserve": 1.0, "tag": "" },
	{ "price": 5000, "dmg": 2.0, "mag": 1.5, "reserve": 1.25, "tag": "titanio", "col": "#8FB6C9" },
	{ "price": 12000, "dmg": 3.6, "mag": 1.5, "reserve": 1.5, "tag": "tungsteno", "col": "#7D8894" },
	{ "price": 25000, "dmg": 6.0, "mag": 2.0, "reserve": 1.75, "tag": "zafiro", "col": "#4F86E8" },
	{ "price": 45000, "dmg": 10.0, "mag": 2.0, "reserve": 2.0, "tag": "diamante", "col": "#DDF1FF" },
]
## Lo que cuesta cada nivel de una mejora, por su precio.
const PERK_STEP := [1.0, 2.5, 5.0]
## Munición especial, de la prensa: cada una salta de vez en cuando con las balas de esa arma.
const ROUNDS := {
	"incendiaria": { "name": "Munición incendiaria", "col": "#FF8A3C", "note": "Prende al animal unos segundos." },
	"helada": { "name": "Munición helada", "col": "#8FE3FF", "note": "Lo deja casi quieto." },
	"electrica": { "name": "Munición eléctrica", "col": "#9BB4FF", "note": "El arco salta a los de al lado." },
	"explosiva": { "name": "Munición explosiva", "col": "#FFD166", "note": "Revienta en grupo." },
}
const ROUNDS_PRICE := 3000
const ROUNDS_GROW := 1.5
const ROUNDS_COOL_S := 1.6
## La máquina de chicles: sale uno al azar y se guarda en el bolsillo hasta que lo usas. s: lo que dura; w: cuánto sale.
const GUMS := {
	"menta": { "name": "Menta polar", "s": 9.0, "w": 2.0, "col": "#8FE3D0", "note": "Congela a todas las fieras un rato." },
	"canela": { "name": "Canela", "s": 30.0, "w": 2.0, "col": "#D9773A", "note": "Disparas sin gastar munición." },
	"anis": { "name": "Anís estrellado", "s": 14.0, "w": 1.6, "col": "#C6B8F2", "note": "No te huelen: nadie te ataca." },
	"eucalipto": { "name": "Eucalipto", "s": 60.0, "w": 2.2, "col": "#79C27A", "note": "Recargas en un suspiro." },
	"fresa": { "name": "Fresa ácida", "s": 0.0, "w": 2.2, "col": "#F0527A", "note": "Te cura entero y te sube la vida un rato." },
	"clavo": { "name": "Clavo", "s": 0.0, "w": 1.8, "col": "#A9713F", "note": "Todas las ventanas, como nuevas." },
	"miel": { "name": "Miel", "s": 45.0, "w": 1.8, "col": "#F2C14E", "note": "Puntos dobles.", "as": "dobles" },
	"pimienta": { "name": "Pimienta negra", "s": 20.0, "w": 1.2, "col": "#FF6B6B", "note": "Golpe letal.", "as": "letal" },
	"regaliz": { "name": "Regaliz", "s": 0.0, "w": 1.4, "col": "#B9B2C9", "note": "Si caes, te levantas con media vida. Se usa solo." },
	"cola": { "name": "Cola", "s": 0.0, "w": 1.6, "col": "#B5633C", "note": "La próxima compra, a mitad de precio." },
	"limon": { "name": "Limón", "s": 0.0, "w": 1.6, "col": "#E8E05A", "note": "Munición al máximo en todo." },
	"oro": { "name": "Chicle de oro", "s": 0.0, "w": 0.35, "col": "#FFD54A", "note": "Una mejora del soldado, gratis." },
}
const GUM_PRICE := 500
const FRESA_S := 40.0

var frames: PackedInt32Array = []  # nivel del marco de cada ventana, desde 0
var bought := { "marco": 0, "chicle": 0, "municion": 0, "cajon": 0 }
var gum := ""  # el del bolsillo
var half := false  # la próxima compra, a mitad de precio
var _cool := 0.0


func _init() -> void:
	frames.resize(M.WINDOWS.size())


## Los precios van de 50 en 50.
static func tidy(x: float) -> int:
	return int(round(x / 50.0)) * 50


## Nombre, color y aviso de lo que está en marcha (un premio o un chicle).
static func info(id: String) -> Dictionary:
	return D.DROPS[id] if D.DROPS.has(id) else GUMS[id]


func frame_price(w: int) -> int:
	return tidy(float(FRAMES[frames[w] + 1].price) * (1.0 + 0.06 * float(bought.marco))) if frames[w] + 1 < FRAMES.size() else 0


static func forge_price(w: Dictionary) -> int:
	return int(FORGE[int(w.forged) + 1].price) if int(w.forged) + 1 < FORGE.size() else 0


## La munición de la pared cuesta más cuanto mejor es el arma.
static func ammo_price(w: Dictionary) -> int:
	return tidy(float(D.WEAPONS[w.id].ammo) * (1.0 + 1.5 * float(w.forged)))


static func perk_price(id: String, perks: Dictionary) -> int:
	var lvl := int(perks.get(id, 0))
	if lvl >= PERK_STEP.size():
		return 0
	var others := perks.size() - (1 if perks.has(id) else 0)
	return tidy(float(D.PERKS[id].price) * float(PERK_STEP[lvl]) + 250.0 * float(others))


func rounds_price() -> int:
	return tidy(ROUNDS_PRICE * pow(ROUNDS_GROW, float(bought.municion)))


func gum_price() -> int:
	return tidy(GUM_PRICE * (1.0 + 0.4 * float(bought.chicle)))


func crate_price() -> int:
	return tidy(float(D.CRATE.price) + 150.0 * float(bought.cajon))


## Uno al azar por su peso. x: 0..1.
static func pick(table: Dictionary, x: float, skip := "") -> String:
	var sum := 0.0
	for id: String in table:
		sum += 0.0 if id == skip else float(table[id].get("w", 1.0))
	x *= sum
	for id: String in table:
		if id == skip:
			continue
		x -= float(table[id].get("w", 1.0))
		if x < 0.0:
			return id
	return table.keys()[0]


## Un golpe a una ventana: lo que pasa del marco, y la descarga si la tiene.
func at_frame(e: RefCounted, g: RefCounted) -> float:
	var f: Dictionary = FRAMES[frames[e.window]]
	if f.has("zap") and g.extra.power:
		g.tell("efecto", { "fx": "electrica", "e": e, "to": [] })
		g.burn(e, e.hp_max * float(f.zap), "marco")
	return float(f.k)


func step(dt: float, g: RefCounted) -> void:
	_cool = maxf(_cool - dt, 0.0)
	for e: RefCounted in g.enemies.duplicate():
		if e.fire > 0.0 and e.alive():
			e.fire -= dt
			g.burn(e, e.hp_max * 0.14 * dt, "fuego", D.PTS_KILL)


## Una bala ha dado: a veces salta el efecto de su munición.
func on_bullet(e: RefCounted, dmg: float, g: RefCounted) -> void:
	var w: Dictionary = g.weapon()
	var fx := String(w.get("fx", ""))
	if fx == "" or _cool > 0.0 or g.rnd() > 0.34:
		return
	_cool = ROUNDS_COOL_S
	var to: Array = []
	var near: Array = g.enemies.filter(func(o: RefCounted) -> bool: return o != e and o.alive() and o.phase != "llega" and o.pos.distance_to(e.pos) < 4.2)
	match fx:
		"incendiaria":
			e.fire = 5.0
		"helada":
			e.slow = 4.5
		"electrica":
			near.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.pos.distance_to(e.pos) < b.pos.distance_to(e.pos))
			for o: RefCounted in near.slice(0, 4):
				to.append(o)
				o.stagger = maxf(o.stagger, 0.35)
				g.burn(o, dmg * 2.0, fx, D.PTS_KILL)
		"explosiva":
			for o: RefCounted in near + [e]:
				if o.pos.distance_to(e.pos) < 2.6:
					g.burn(o, dmg * 2.2, fx, D.PTS_KILL)
	g.tell("efecto", { "fx": fx, "e": e, "to": to })


## Masca el chicle del bolsillo. false: no hay, o es de los que se usan solos.
func chew(g: RefCounted) -> bool:
	if gum == "" or gum == "regaliz":
		return false
	var id := gum
	var info_d: Dictionary = GUMS[id]
	gum = ""
	if float(info_d.s) > 0.0:
		g.power[info_d.get("as", id)] = float(info_d.s)
	match id:
		"menta":
			for e: RefCounted in g.enemies:
				e.slow = float(info_d.s)
		"fresa":
			g.power["fresa"] = FRESA_S
			g.hp = g.hp_max()
		"clavo":
			g.mend_all()
		"cola":
			half = true
		"limon":
			g.refill()
		"oro":
			var left: Array = D.PERKS.keys().filter(func(p: String) -> bool: return int(g.perks.get(p, 0)) < PERK_STEP.size())
			if not left.is_empty():
				g.give_perk(left[mini(int(g.rnd() * left.size()), left.size() - 1)])
	g.tell("chicle", { "id": id })
	return true


## Al caer: el regaliz te levanta.
func save(g: RefCounted) -> bool:
	if gum != "regaliz":
		return false
	gum = ""
	g.hp = g.hp_max() * 0.5
	g.since_hurt = 0.0
	g.power["anis"] = 4.0
	g.tell("chicle", { "id": "regaliz" })
	return true
