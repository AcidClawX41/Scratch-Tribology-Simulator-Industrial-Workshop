## Modo asedio · las rondas: cuántos animales, de qué especies y con qué garras. Azar con semilla (core/shared/rng.gd): la
## misma semilla da la misma partida. La dificultad sube muy poco a poco y por separado: más animales, algo más de vida,
## especies nuevas cada una o dos rondas y, desde la quinta, garras mejores que entran primero de una en una.
extends RefCounted

const D = preload("res://core/siege/siege_data.gd")


static func is_hunt(r: int) -> bool:
	return r > 0 and r % D.HUNT_EVERY == 0


## La especie del alfa de la ronda, o «» si no toca: la más fuerte que ya haya salido, y por turnos.
static func alpha(r: int) -> String:
	if r < int(D.ALPHA.from) or r % int(D.ALPHA.every) != 0 or is_hunt(r):
		return ""
	var opts: Array = ["velociraptor", "casuario", "tigre", "oso", "velociraptor_pelicula"].filter(func(s: String) -> bool: return int(D.SPECIES[s].from) <= r)
	return opts[opts.size() - 1 - (r / int(D.ALPHA.every)) % mini(opts.size(), 2)]


## Animales de la ronda r (1, 2, …).
static func count(r: int) -> int:
	if is_hunt(r):
		return mini(8 + r, 30)
	return mini(5 + int(floor(1.6 * float(r - 1) + 0.035 * float((r - 1) * (r - 1)))), 60)


## Cuántos a la vez como mucho (cap: el tope del aparato).
static func alive_max(r: int, cap: int) -> int:
	return mini(3 + int(float(r) * 0.6), cap)


## Segundos entre dos que aparecen.
static func gap_s(r: int) -> float:
	return maxf(3.2 - 0.12 * float(r - 1), 0.9) * (0.7 if is_hunt(r) else 1.0)


## Lo que multiplica la vida: +7 % por ronda hasta la 10 y +5 % compuesto después.
static func hp_mult(r: int) -> float:
	var k := 1.0 + 0.07 * float(mini(r, 10) - 1)
	return k * pow(1.05, float(maxi(r - 10, 0)))


## Lo que multiplica la velocidad: del paso al trote en doce rondas.
static func speed_mult(r: int) -> float:
	return lerpf(0.72, 1.12, clampf(float(r - 1) / 14.0, 0.0, 1.0)) * (1.12 if is_hunt(r) else 1.0)


## Probabilidad de cada especie en la ronda (suma 1). Las primeras rapaces van dejando sitio, pero no desaparecen.
static func species_weights(r: int) -> Dictionary:
	var out := {}
	var sum := 0.0
	for id: String in D.SPECIES:
		var s: Dictionary = D.SPECIES[id]
		if int(s.from) > r or (is_hunt(r) and not bool(s.air)):
			continue
		var age := float(r - int(s.from))
		var w: float = float(s.w) * clampf(0.35 + 0.3 * age, 0.0, 1.0) * maxf(1.0 - 0.055 * maxf(age - 3.0, 0.0), 0.2)
		out[id] = w
		sum += w
	for id: String in out:
		out[id] = float(out[id]) / sum
	return out


## Probabilidad de cada nivel de garra en la ronda (suma 1): el nuevo entra poco a poco y se come a los de abajo.
static func tier_weights(r: int) -> Array:
	var out: Array = []
	var left := 1.0
	for i in range(D.TIERS.size() - 1, -1, -1):
		var p := clampf(float(r - int(D.TIERS[i].from) + 1) / D.TIER_BLEND, 0.0, 1.0) * 0.85 if i > 0 else 1.0
		out.push_front(left * p)
		left *= 1.0 - p
	return out


static func pick_species(r: int, x: float) -> String:
	var w := species_weights(r)
	var last := ""
	for id: String in w:
		last = id
		x -= float(w[id])
		if x < 0.0:
			return id
	return last


static func pick_tier(r: int, x: float) -> int:
	var w := tier_weights(r)
	for i in w.size():
		x -= float(w[i])
		if x < 0.0:
			return i
	return 0


## Lo nuevo de la ronda, para anunciarlo: { species: [ids], tier: índice o -1, hunt, alpha }.
static func news(r: int) -> Dictionary:
	var sp: Array = []
	for id: String in D.SPECIES:
		if int(D.SPECIES[id].from) == r:
			sp.append(id)
	var t := -1
	for i in D.TIERS.size():
		if i > 0 and int(D.TIERS[i].from) == r:
			t = i
	return { "species": sp, "tier": t, "hunt": is_hunt(r), "alpha": alpha(r) }
