## El modo asedio sin gráficos (core/siege): el mapa se puede andar, las garras muerden cada material según la física, las
## rondas suben despacio, la economía cuadra y las partidas simuladas acaban en rondas razonables.
extends "res://tests/case.gd"

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Waves = preload("res://core/siege/siege_waves.gd")
const Bar = preload("res://core/siege/siege_barricade.gd")
const Game = preload("res://core/siege/siege_game.gd")
const Catalog = preload("res://core/lab/catalog.gd")
const Bot = preload("res://tests/siege/siege_bot.gd")


func _tier(id: String) -> int:
	for i in D.TIERS.size():
		if D.TIERS[i].id == id:
			return i
	return -1


func _board(id: String) -> int:
	for i in D.BOARDS.size():
		if D.BOARDS[i].id == id:
			return i
	return -1


func test_las_tablas_existen_en_el_catalogo() -> void:
	for id: String in D.SPECIES:
		assert_true(Catalog.find_by_id(Catalog.CLAWS, id) != null, "garra de %s" % id)
		for a: String in D.SPECIES[id].attacks:
			assert_true(D.ATTACKS.has(a), "%s tiene el ataque %s" % [id, a])
		assert_true((D.SPECIES[id].attacks as Array).size() >= 2, "%s tiene varios ataques" % id)
	for t: Dictionary in D.TIERS:
		assert_true(Catalog.find_by_id(Catalog.INLAYS, t.inlay) != null, "material de garra %s" % t.id)
	for b: Dictionary in D.BOARDS:
		assert_true(Catalog.find_by_id(Catalog.TARGETS, b.target) != null, "material de barricada %s" % b.id)


func test_cada_material_para_a_unas_garras_y_no_a_otras() -> void:
	var bite := func(sp: String, t: String, b: String, a: String) -> float: return Bar.bite(sp, _tier(t), _board(b), a).um
	# la queratina ara la madera y no marca el metal ni la piedra
	assert_true(bite.call("halcon", "queratina", "pino", "talon") > 500.0, "la queratina ara el pino")
	for b in ["aluminio", "inox", "cuarzo", "zafiro", "diamante"]:
		assert_true(bite.call("velociraptor", "queratina", b, "rasgar") < 1.0, "la queratina no marca %s" % b)
	assert_true(bite.call("halcon", "titanio", "aluminio", "talon") > 100.0, "el titanio sí marca el aluminio")
	assert_true(bite.call("tigre", "titanio", "inox", "zarpazo") < 1.0, "el titanio no marca el inoxidable")
	assert_true(bite.call("tigre", "tungsteno", "inox", "zarpazo") > 500.0, "el tungsteno sí")
	assert_true(bite.call("tigre", "acero", "cuarzo", "zarpazo") < 1.0, "el acero no marca el cuarzo")
	assert_true(bite.call("tigre", "diamante", "zafiro", "zarpazo") > bite.call("tigre", "tungsteno", "zafiro", "zarpazo") * 5.0, "al zafiro le puede el diamante")


func test_ninguna_barricada_es_eterna_ni_cae_de_un_golpe() -> void:
	for sp: String in D.SPECIES:
		for t in D.TIERS.size():
			for b in D.BOARDS.size():
				for a: String in D.SPECIES[sp].attacks:
					var n := Bar.hits_to_break(sp, t, b, a)
					assert_true(n >= 2 and n <= 90, "%s %s contra %s con %s: %d golpes" % [sp, D.TIERS[t].id, D.BOARDS[b].id, a, n])


func test_hay_penetraciones_de_lado_a_lado() -> void:
	assert_true(Bar.bite("velociraptor", 0, 0, "hoz").through, "la garra en hoz atraviesa el pino")
	assert_true(Bar.bite("casuario", 0, 0, "daga").through, "la daga del casuario atraviesa el pino")
	assert_false(Bar.bite("halcon", 0, 0, "picado").through, "el talón del halcón no")
	assert_eq(Bar.bite("tigre", 0, 0, "zarpazo").mark, "desgarro", "el tigre arranca madera")
	assert_eq(Bar.bite("tigre", _tier("tungsteno"), _board("cuarzo"), "salto").mark, "grieta", "la piedra se agrieta")


func test_mejorar_el_material_siempre_aguanta_mas_o_igual() -> void:
	for sp in ["halcon", "aguila", "velociraptor", "tigre", "oso"]:
		var a: String = D.SPECIES[sp].attacks[0]
		for t in D.TIERS.size():
			assert_true(Bar.hits_to_break(sp, t, 0, a) <= Bar.hits_to_break(sp, t, D.BOARDS.size() - 1, a), "%s, garra %d" % [sp, t])


func test_las_rondas_suben_despacio() -> void:
	assert_true(Waves.species_weights(1).keys().all(func(s: String) -> bool: return D.SPECIES[s].air), "la primera ronda es de rapaces")
	assert_eq(Waves.tier_weights(1)[0], 1.0, "y con garras de queratina")
	for r in range(1, 40):
		if not Waves.is_hunt(r) and not Waves.is_hunt(r + 1):
			var d := Waves.count(r + 1) - Waves.count(r)
			assert_true(d >= 0 and d <= 5, "ronda %d: %d animales más" % [r + 1, d])
		var k := Waves.hp_mult(r + 1) / Waves.hp_mult(r)
		assert_true(k >= 1.0 and k < 1.09, "ronda %d: vida ×%.2f" % [r + 1, k])
		var sum := 0.0
		for p: float in Waves.tier_weights(r):
			sum += p
		assert_true(absf(sum - 1.0) < 1e-9, "garras de la ronda %d" % r)
	# la garra media nunca baja
	var last := -1.0
	for r in range(1, 40):
		var m := 0.0
		var w := Waves.tier_weights(r)
		for i in w.size():
			m += float(w[i]) * float(i)
		assert_true(m >= last - 1e-9, "ronda %d: la garra media no baja" % r)
		last = m


func test_el_mapa_se_puede_andar() -> void:
	var g := Game.new("mapa")
	assert_false(g.nav.reachable(M.START, Vector3(6.0, 0.0, 7.0)), "la nave está cerrada al empezar")
	for d: Dictionary in M.DOORS:
		g._open(d.id)
	assert_eq(g.rooms.size(), M.ROOMS.size(), "todas las salas se abren")
	for i in M.WINDOWS.size():
		var w: Dictionary = M.WINDOWS[i]
		var p: Vector3 = (w.p as Vector3) - (w.out as Vector3) * 0.9
		assert_true(g.nav.closest(p).distance_to(p) < 0.6 and g.nav.reachable(M.START, p), "ventana %d" % i)
	for i in M.BUYS.size():
		var p := M.buy_pos(i) + (M.BUYS[i].n as Vector3) * 0.8
		var c: Vector3 = g.nav.closest(p)
		assert_true(c.distance_to(p) < 0.7 and g.nav.reachable(M.START, p), "compra %s" % M.BUYS[i].id)
		assert_eq(g.offer(c).get("id", ""), M.BUYS[i].id, "delante de %s se ofrece %s" % [M.BUYS[i].id, M.BUYS[i].id])
		# ni encima de una ventana ni de una puerta
		for w: Dictionary in M.WINDOWS:
			assert_true((w.p as Vector3).distance_to(M.buy_pos(i)) > 1.6, "%s no tapa una ventana" % M.BUYS[i].id)


func test_puntos_y_compras() -> void:
	var g := Game.new("compras")
	var o := g.offer(M.buy_pos(0) + Vector3(0, 0, -0.8))
	assert_eq(o.id, "cerrojo", "la primera compra")
	assert_false(g.buy(o), "con 500 puntos no llega")
	g.points = 2000
	assert_true(g.buy(o), "con 2.000 sí")
	assert_eq(g.points, 2000 - int(D.WEAPONS.cerrojo.price), "se cobra")
	assert_eq(g.weapon().id, "cerrojo", "y lo lleva en la mano")
	g.points = 99999
	g.buy(g._offer_buy(3))
	assert_eq(D.BOARDS[g.board_mat].id, "roble", "el material nuevo")
	assert_eq(g.repair_todo(0).why, "material", "las ventanas enteras se pueden reforzar con el nuevo")
	for _i in 60:
		g.repair(0, 0.5)
	assert_true(g.repair_todo(0).is_empty(), "hasta que está toda de roble")
	assert_true(int(g.stats.earned) <= D.BOARD_PTS_ROUND, "tapiar no es un negocio")


func test_un_animal_rompe_entra_y_ataca() -> void:
	var g := Game.new("uno")
	g.round_n = 1
	g.state = "ronda"
	g.to_spawn = 0
	var e := g.spawn("tigre", 0, 0)
	var seen := {}
	for _i in 1200:
		g.step(1.0 / 20.0, M.START)
		seen[e.phase] = true
		for ev: Dictionary in g.take_events():
			seen[ev.k] = true
		if g.state == "fin":
			break
	for k in ["llega", "rompe", "entra", "caza", "zarpazo", "herida", "fin"]:
		assert_true(seen.has(k), "pasa por «%s»" % k)


func test_misma_semilla_misma_partida() -> void:
	var a := Bot.new("igual", 0.5)
	var b := Bot.new("igual", 0.5)
	a.play(3)
	b.play(3)
	assert_eq(str(a.g.stats), str(b.g.stats), "las cuentas")
	assert_eq(a.g.points, b.g.points, "los puntos")


## La dificultad, medida: un soldado simulado que falla la mitad pasa las primeras rondas y no es inmortal.
func test_partidas_simuladas() -> void:
	for s in 3:
		var b := Bot.new("partida %d" % s, 0.5)
		var r := b.play(25, 2400.0)
		assert_true(r >= 5, "semilla %d: llega a la ronda %d" % [s, r])
		assert_eq(b.g.state, "fin", "semilla %d: acaba cayendo (ronda %d)" % [s, r])
		assert_true(b.log_rounds[0].hp > 90.0, "la primera ronda no hace daño")
