## Modo asedio · lo que una garra le hace a un tablón. La profundidad es la de core/lab/physics.gd (modelo 2.0) para esa
## especie, esa garra y ese material: un arañazo a toda su fuerza o un golpe de punta con la energía de su ataque.
##
## Las reglas de juego que hay encima:
##   - Cada zarpazo cae en un sitio nuevo y resta su profundidad al grosor del tablón (en la física, repetir el mismo surco
##     no ahonda tanto). SCRATCH_K: varias garras a la vez que arrancan la madera entre dos surcos; PUNCH_K: un agujero
##     afloja menos que un surco.
##   - Aunque la garra no marque el material, el golpe afloja los clavos: fix_part, con la energía del golpe. Por eso ninguna
##     barricada es eterna, ni la de diamante contra queratina.
## Los resultados se guardan: son pocas combinaciones y se calculan una vez.
extends RefCounted

const D = preload("res://core/siege/siege_data.gd")
const Physics = preload("res://core/lab/physics.gd")
const Catalog = preload("res://core/lab/catalog.gd")

const SCRATCH_K := 1.9
const PUNCH_K := 0.5
const MAX_PART := 0.55  # ni el golpe más bestia se lleva un tablón de una vez
const FIX_MIN := 0.018
const FIX_PER_J := 1.0 / 3600.0
## En un picado de verdad el halcón golpea a 40 m/s; dentro de un edificio nadie pasa de esto (juego).
const INDOOR_MS := 14.0

static var _cache := {}


## { um: profundidad (µm), through: la atraviesa, part: fracción del tablón que se lleva, mark: «nada», «marca», «surco»,
## «desgarro», «agujero» o «grieta» } de un ataque.
static func bite(species: String, tier_i: int, board_i: int, attack: String) -> Dictionary:
	var a: Dictionary = D.ATTACKS[attack]
	var how := String(a.how)
	var key := "%s|%d|%d|%s" % [species, tier_i, board_i, how]
	if not _cache.has(key):
		_cache[key] = _compute(species, tier_i, board_i, how)
	var b: Dictionary = _cache[key]
	var out := b.duplicate()
	var shove := 3.0 if attack == "embestida" else 1.0
	out.part = minf(maxf(float(b.cut) * float(a.k), float(b.fix) * shove * float(a.k)), MAX_PART)
	return out


static func _compute(species: String, tier_i: int, board_i: int, how: String) -> Dictionary:
	var claw: Dictionary = Catalog.find_by_id(Catalog.CLAWS, species)
	var bd := D.board(board_i)
	var target: Dictionary = (Catalog.find_by_id(Catalog.TARGETS, bd.target) as Dictionary).duplicate()
	# el tablón o la placa tiene su grosor, no el de la puerta o la chapa del catálogo
	if target.has("thickness"):
		target.thickness = float(bd.mm)
	var st: Dictionary = claw.strike
	var v := minf(float(st.v), INDOOR_MS)
	var joules := 0.5 * float(st.m) * v * v
	var um := 0.0
	if how != "golpe":
		var c := claw.duplicate()
		c.strike = { "v": v, "m": st.m }
		var r := Physics.compute({ "claw": c, "target": target, "force": float(claw.force), "type": Catalog.find_by_id(Catalog.TYPES, "aranazo"),
			"method": how, "strike": how == "puncion", "tear": how == "aranazo", "length": 60.0, "passes": 1,
			"inlay": Catalog.find_by_id(Catalog.INLAYS, D.tier(tier_i).inlay) })
		um = maxf(float(r.get("depthUm", 0.0)) if r.get("depthUm") != null else 0.0, 0.0)
	var frac := um / (float(bd.mm) * 1000.0)
	var k := PUNCH_K if how == "puncion" else SCRATCH_K
	if how == "puncion" and bool(bd.get("brittle", false)):
		k *= 2.6  # frágil: alrededor del agujero saltan grietas
	return { "um": um, "through": frac >= 1.0, "cut": frac * k, "fix": FIX_MIN + joules * FIX_PER_J, "joules": joules,
		"mark": _mark(how, um, frac, bool(bd.get("brittle", false))) }


static func _mark(how: String, um: float, frac: float, brittle: bool) -> String:
	if um < 1.0:
		return "nada"
	if how == "puncion":
		return "grieta" if brittle else "agujero"
	if um < 60.0:
		return "marca"
	return "desgarro" if frac > 0.12 else "surco"


## Golpes de ese ataque para tirar un tablón entero.
static func hits_to_break(species: String, tier_i: int, board_i: int, attack: String) -> int:
	return int(ceil(1.0 / float(bite(species, tier_i, board_i, attack).part) - 1.0e-6))


## El ataque de esa especie que antes tira el tablón: { attack, hits, through (si alguno lo atraviesa) }.
static func best(species: String, tier_i: int, board_i: int) -> Dictionary:
	var out := { "attack": "", "hits": 9999, "through": false }
	for a: String in D.SPECIES[species].attacks:
		var n := hits_to_break(species, tier_i, board_i, a)
		if n < int(out.hits):
			out.hits = n
			out.attack = a
		out.through = bool(out.through) or bool(bite(species, tier_i, board_i, a).through)
	return out


static func clear_cache() -> void:
	_cache.clear()
