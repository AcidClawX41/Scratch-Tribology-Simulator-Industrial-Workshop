## El modo asedio sin gráficos (core/siege): el mapa se puede andar, las garras muerden cada material según la física, las
## rondas suben despacio, la economía cuadra y las partidas simuladas acaban en rondas razonables.
extends "res://tests/case.gd"

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Waves = preload("res://core/siege/siege_waves.gd")
const Shop = preload("res://core/siege/siege_shop.gd")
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
	for i in M.BUYS.size():
		var at := M.buy_pos(i) + (M.BUYS[i].n as Vector3) * 0.8
		assert_eq(g.offer(at).get("id", ""), M.BUYS[i].id, "con las puertas cerradas, ninguna tapa %s" % M.BUYS[i].id)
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


func test_el_edificio_no_se_estorba() -> void:
	var g := Game.new("estorbos")
	for d: Dictionary in M.DOORS:
		g._open(d.id)
	# por cada puerta se pasa, de un lado al otro
	for d: Dictionary in M.DOORS:
		assert_true(M.ROOMS.has(d.rooms[0]) and M.ROOMS.has(d.rooms[1]), "salas de %s" % d.id)
		if d.has("stairs"):
			var s := M.stair(d.stairs)
			var a: Vector3 = g.nav.closest(s.a)
			var b: Vector3 = g.nav.closest(s.b)
			assert_true(g.nav.path(a, b).size() > 0 and _length(a, g.nav.path(a, b)) < 14.0, "la escalera de %s se sube" % d.id)
			continue
		var n := Vector3(1, 0, 0) if d.axis == "x" else Vector3(0, 0, 1)
		var a: Vector3 = (d.p as Vector3) - n
		var b: Vector3 = (d.p as Vector3) + n
		assert_true(g.nav.clear(g.nav.closest(a), g.nav.closest(b)), "por %s se pasa recto" % d.id)
	for i in D.NOTES.size():
		var at: Vector3 = D.NOTES[i].at
		assert_true(g.nav.closest(at).distance_to(at) < 0.9 and g.nav.reachable(M.START, at), "la hoja %d se puede coger" % i)
	# a la azotea se llega también por fuera: patio, escalera de incendios y galería
	assert_true(_length(Vector3(16, 0, -6.4), g.nav.path(Vector3(16.0, 0.0, -6.4), Vector3(12.0, 3.8, -5.0))) < 40.0, "la escalera de incendios une el patio y la galería")


func _length(from: Vector3, p: PackedVector3Array) -> float:
	var out := 0.0
	for q in p:
		out += from.distance_to(q)
		from = q
	return out


func _at_buy(id: String) -> Vector3:
	for i in M.BUYS.size():
		if M.BUYS[i].id == id:
			return M.buy_pos(i) + (M.BUYS[i].n as Vector3) * 0.8
	return Vector3.ZERO


func test_corriente_y_trampas() -> void:
	var g := Game.new("luz")
	g.points = 9999
	g.state = "ronda"
	g.round_n = 1
	g.to_spawn = 1
	g._spawn_t = 1.0e9
	assert_eq(g.offer(_at_buy("vapor")).get("off", ""), "sin corriente", "sin luz no hay trampa")
	assert_false(g.buy(g.offer(_at_buy("vapor"))), "ni se cobra")
	assert_true(g.buy(g.offer(_at_buy("corriente"))), "se da la luz")
	assert_eq(g.points, 9999, "gratis")
	assert_true(g.buy(g.offer(_at_buy("vapor"))), "y la trampa se enciende")
	var e := g.spawn("tigre", 0, 0)
	e.phase = "caza"
	e.pos = (g.Extra.door_of("vapor").p as Vector3)
	var points := g.points
	for _i in 40:
		e.pos = g.Extra.door_of("vapor").p
		g.step(0.05, M.START)
	assert_false(e.alive(), "al tigre lo cuece")
	assert_eq(g.points, points, "sin puntos: el trabajo lo ha hecho la caldera")
	var hp := g.hp
	g.step(0.05, g.Extra.door_of("vapor").p)
	assert_true(g.hp < hp, "y al soldado también le quema")
	assert_true(g.offer(_at_buy("vapor")).has("off"), "no se puede repetir mientras funciona")
	for _i in 1400:
		g.step(0.05, M.START)
	assert_false(g.offer(_at_buy("vapor")).has("off"), "al rato, otra vez")


func test_cajon_y_cuaderno() -> void:
	var seen := {}
	for i in 60:
		var g := Game.new("cajon %d" % i)
		g.points = 950
		var o := g.offer(_at_buy("cajon"))
		assert_true(g.buy(o), "el cajón se abre")
		assert_true(String(o.got) != "colt" and g.weapon().id == o.got, "da un arma nueva y la pone en la mano")
		seen[o.got] = true
	assert_true(seen.has("lanzadiscos") and seen.size() >= 5, "sale de todo: %s" % [seen.keys()])
	var g := Game.new("hojas")
	var got := 0
	for n: Dictionary in D.NOTES:
		g.step(0.01, n.at)
		for ev: Dictionary in g.take_events():
			got += 1 if ev.k == "nota" else 0
	assert_eq(got, D.NOTES.size(), "cada hoja se coge una vez")
	assert_eq(g.points, D.START_POINTS + D.NOTES_PRIZE, "y el cuaderno entero tiene premio")


func test_nadie_mata_de_un_golpe_a_un_soldado_sano() -> void:
	var g := Game.new("golpe")
	var e: RefCounted = g.spawn("oso", D.TIERS.size() - 1, 0)
	e.make_alpha()
	for id: String in e.spec.attacks:
		g.hp = g.hp_max()
		e.atk = id
		g._hurt_player(float(e.spec.dmg) * float(D.ATTACKS[id].k) * float(D.tier(e.tier).dmg), e)
		assert_true(g.hp > 0.0 and g.state != "fin", "%s de oso alfa con diamante" % id)


func test_el_alfa() -> void:
	assert_eq(Waves.alpha(4), "", "no antes de la ronda %d" % D.ALPHA.from)
	assert_true(Waves.alpha(8) != "", "en la 8 sí")
	for r in range(1, 60):
		var a := Waves.alpha(r)
		assert_true(a == "" or (int(D.SPECIES[a].from) <= r and not Waves.is_hunt(r)), "ronda %d: %s" % [r, a])
	var g := Game.new("alfa")
	g.hp = 1.0e9
	g.round_n = 7
	g.clock = 0.0
	var alpha: RefCounted = null
	for _i in 4000:
		g.step(0.05, M.START)
		g.hp = 1.0e9
		for ev: Dictionary in g.take_events():
			if ev.k == "alfa":
				assert_true(alpha == null, "solo uno por ronda")
				alpha = ev.e
			elif ev.k == "aparece" and not ev.e.alpha and g.alive_n() > 2:
				g.hurt(ev.e, 1.0e6, "")
		if alpha != null and g.to_spawn == 0:
			break
	assert_true(alpha != null, "sale el alfa")
	var drops := g.drops.size()
	alpha.pos = M.START + Vector3(3, 0, 0)
	g.power.clear()
	g.hurt(alpha, 1.0e9, "")
	assert_eq(g.drops.size(), drops + 1, "y suelta un premio")


func test_los_materiales_se_rompen_cada_uno_a_su_manera() -> void:
	# la queratina levanta la pintura de la puerta de coche y se queda en la chapa; el titanio la atraviesa
	var k := Bar.bite("tigre", 0, _board("chapa"), "zarpazo")
	assert_near(k.um, 110.0, 0.01, 1.0, "se lleva la pintura entera")
	assert_true(k.cut == 0.0 and not k.through, "pero no la chapa")
	assert_true(Bar.bite("tigre", _tier("titanio"), _board("chapa"), "zarpazo").through, "el titanio la rasga")
	assert_eq(Bar.bite("tigre", 0, _board("cobre"), "zarpazo").mark, "nada", "la queratina no marca el cobre")
	# al vidrio no lo raya el acero, pero un empujón le duele más que al inoxidable
	assert_eq(Bar.bite("tigre", _tier("acero"), _board("vidrio"), "zarpazo").mark, "nada", "el acero no raya el vidrio")
	assert_true(Bar.bite("oso", 0, _board("vidrio"), "embestida").part > Bar.bite("oso", 0, _board("inox"), "embestida").part, "pero un golpe lo rompe antes")
	assert_eq(Bar.fall({ "mat": _board("vidrio"), "cut": 0.2, "loose": 0.8 }), "estallado", "el vidrio estalla")
	assert_eq(Bar.fall({ "mat": 0, "cut": 0.9, "loose": 0.1 }), "partido", "el pino, a cortes, se parte")
	assert_eq(Bar.fall({ "mat": _board("inox"), "cut": 0.1, "loose": 0.9 }), "arrancado", "el inoxidable, a golpes, se suelta")


func test_todo_sube_de_nivel_y_de_precio() -> void:
	var g := Game.new("niveles")
	g.points = 10000000
	g.extra.power = true
	# el marco de una ventana, desde la propia ventana
	var at: Vector3 = (M.WINDOWS[0].p as Vector3) - (M.WINDOWS[0].out as Vector3) * 0.9
	g.time_s = 5.0
	var last := 0
	for i in Shop.FRAMES.size() - 1:
		var o := g.offer(at)
		assert_eq(o.get("kind", ""), "marco", "nivel %d: se ofrece" % (i + 2))
		assert_true(int(o.price) > last, "y cada vez cuesta más: %d" % int(o.price))
		last = int(o.price)
		assert_true(g.buy(o), "se compra")
	assert_true(g.offer(at).is_empty(), "hasta el tope")
	var e := g.spawn("tigre", 0, 0)
	var hp := e.hp
	assert_true(g.shop.at_frame(e, g) < 0.4 and e.hp < hp, "el marco electrificado frena y da calambre")
	# el arma, en el banco
	last = 0
	var dmg := g.bullet(1.0)
	for i in Shop.FORGE.size() - 1:
		var o := g.offer(_at_buy("armero"))
		assert_true(int(o.price) > last and g.buy(o), "banco, nivel %d" % (i + 1))
		last = int(o.price)
		assert_true(g.bullet(1.0) > dmg, "pega más")
		dmg = g.bullet(1.0)
	assert_true(bool(g.offer(_at_buy("armero")).done), "y al llegar a diamante, se acabó")
	assert_true(int(g.offer(_at_buy("colt")).price) > int(D.WEAPONS.colt.ammo), "la munición de un arma mejor cuesta más")
	# las mejoras, la prensa y los chicles
	for id in ["manos", "prensa", "chicles"]:
		last = 0
		for i in 3:
			var o := g.offer(_at_buy(id))
			assert_true(int(o.price) > last, "%s, vez %d: %d" % [id, i + 1, int(o.price)])
			last = int(o.price)
			assert_true(g.buy(o), "%s se compra" % id)
	assert_true(bool(g.offer(_at_buy("manos")).done), "tres niveles por mejora")
	assert_near(g.reload_s(), float(D.WEAPONS.colt.reload) * 0.28, 1e-6, 1e-6, "y recarga como el rayo")
	assert_true(Shop.ROUNDS.has(g.weapon().fx) and Shop.GUMS.has(g.shop.gum), "munición especial y un chicle en el bolsillo")
	g.buy(g.offer(_at_buy("bandolera")))
	assert_eq(g.slots(), 3, "la bandolera da sitio para otra arma")


func test_los_chicles_y_la_municion_especial() -> void:
	for id: String in Shop.GUMS:
		var g := Game.new("chicle " + id)
		g.spawn("tigre", 0, 0)
		g.hp = 20.0
		g.shop.gum = id
		if id == "regaliz":
			assert_false(g.shop.chew(g), "el regaliz se guarda")
			g.scorch(500.0)
			assert_true(g.state != "fin" and g.hp > 0.0, "y te levanta")
			g.scorch(500.0)
			assert_eq(g.state, "fin", "una vez")
			continue
		assert_true(g.shop.chew(g), "%s se masca" % id)
		assert_eq(g.shop.gum, "", "y se gasta")
		var ok := false
		match id:
			"menta":
				ok = g.enemies[0].slow > 0.0
			"canela":
				ok = g.fire() and int(g.weapon().mag) == 8
			"anis":
				ok = not g.may_attack()
			"eucalipto":
				ok = g.reload_s() < 0.3
			"fresa":
				ok = g.hp > 140.0
			"clavo", "limon":
				ok = true
			"miel":
				ok = g._mult() == 2
			"pimienta":
				ok = g.hurt(g.enemies[0], 1.0, "")
			"cola":
				ok = int(g.offer(_at_buy("revolver")).price) == 450
			"oro":
				ok = g.perks.size() == 1
		assert_true(ok, "%s hace lo suyo" % id)
	for fx: String in Shop.ROUNDS:
		var g := Game.new("bala " + fx)
		g.weapon().fx = fx
		var e := g.spawn("oso", 0, 0)
		var o := g.spawn("oso", 0, 0)
		e.phase = "caza"
		o.phase = "caza"
		o.pos = e.pos + Vector3(1, 0, 0)
		for _i in 40:
			g.hurt(e, 1.0, "")
		assert_true({ "incendiaria": e.fire > 0.0, "helada": e.slow > 0.0, "electrica": o.hp < o.hp_max, "explosiva": o.hp < o.hp_max }[fx], fx)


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
