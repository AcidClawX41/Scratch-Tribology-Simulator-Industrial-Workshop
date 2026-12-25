## Modo asedio · una partida de verdad (edificio, animales y soldado) con un tirador de prueba, y los mandos táctiles.
extends "res://tests/case.gd"

const Section = preload("res://app/siege/siege_section.gd")

const CFG := "user://test_asedio_partida.cfg"


func _section(w := 1240.0, h := 800.0) -> Section:
	var s := Section.new()
	s.settings_path = CFG
	s.use_3d = false
	add_to_tree(s)
	s.size = Vector2(w, h)
	return s


func before_each() -> void:
	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(CFG)


func _aim(s: Section) -> void:
	var p := s.play.player
	p.want.fire = false
	var best: RefCounted = null
	var bd := 16.0
	for e: RefCounted in s.play.game.enemies:
		if e.alive() and s.play.herd.views.has(e.id) and e.pos.distance_to(p.position) < bd:
			bd = e.pos.distance_to(p.position)
			best = e
	if best == null:
		return
	var v: Vector3 = (s.play.herd.targets(best.id)[2] as Vector3) - p.cam.global_position
	p.yaw = atan2(-v.x, -v.z)
	p.pitch = asin(v.normalized().y)
	p.want.fire = s.play.game.enemies.size() > 0 and Engine.get_process_frames() % 2 == 0
	if int(s.play.game.weapon().mag) == 0:
		p.reload()


func test_una_partida_de_verdad() -> void:
	var s := _section()
	s.opts.quality = 0
	s.make_play()
	s.start()
	assert_true(s.playing and s.hud.visible and not s.menu.visible)
	s.playing = false  # el test lleva los mandos
	s.play.running = false
	var seen := {}
	s.play.said.connect(func(ev: Dictionary) -> void: seen[ev.k] = int(seen.get(ev.k, 0)) + 1)
	var g := s.play.game
	var p := s.play.player
	assert_eq(String(g.weapon().id), "colt", "se empieza con la Colt")
	var pos := p.position
	p.want.move = Vector2(0, -1)
	for i in 15:
		s.play.tick(1.0 / 30.0)
	assert_true(p.position.distance_to(pos) > 0.5, "anda")
	p.want.move = Vector2.ZERO
	for i in 2700:
		_aim(s)
		s.play.tick(1.0 / 30.0)
		if i % 60 == 0:
			await wait_frames(1)
		if g.state == "fin":
			break
	for k: String in ["ronda", "aparece", "zarpazo", "tocado", "muerte"]:
		assert_true(int(seen.get(k, 0)) > 0, "ha pasado: %s (%s)" % [k, seen])
	assert_true(int(g.stats.earned) > 0 and int(g.stats.kills) > 0)
	assert_true(p.position.y > -4.0 and p.position.y < 8.0, "el soldado sigue dentro del edificio")
	# reforzar la ventana de delante manteniendo «Usar»
	g.state = "descanso"
	g.clock = 99.0
	g.hp = 100.0
	g.enemies.clear()
	for b: Dictionary in g.windows[0]:
		b.hp = 0.0
	var win := s.play.world.windows[0] as Node3D
	p.position = Vector3(win.global_position.x, 0.05, win.global_position.z) - (g.M.WINDOWS[0].out as Vector3) * 0.9
	p.want.use = true
	for i in 40:
		s.play.tick(1.0 / 30.0)
	assert_true(float(g.windows[0][0].hp) > 0.0, "un tablón puesto")
	assert_true(win.boards[0].visible, "y se ve")
	s.finish()
	assert_true(s.menu.visible and s.menu.mode == "fin")
	assert_eq(s.records.size(), 1)


func test_los_mandos_tactiles() -> void:
	var s := _section(844, 390)
	s.opts.quality = 0
	s.make_play()
	s.start()
	await wait_frames(1)
	s.hud.layout_pads()
	var fire: Vector2 = s.hud.pads.fire[0]
	s._finger(0, Vector2(120, 280), true)
	s._drag(0, Vector2(120, 222), Vector2(0, -58))
	s._finger(1, fire, true)
	s._read(0.016)
	assert_true(s.hud.touch and s.play.player.want.fire)
	assert_true((s.play.player.want.move as Vector2).y < -0.9, "adelante")
	s._finger(1, fire, false)
	s._finger(0, Vector2(120, 222), false)
	s._read(0.016)
	assert_false(s.play.player.want.fire)
	assert_eq(s.play.player.want.move, Vector2.ZERO)
	for id: String in s.hud.pads:
		var c: Vector2 = s.hud.pads[id][0]
		assert_eq(s.hud.pad_at(c), id, "ningún botón tapa a otro")
	assert_true(s.go_back(), "Atrás: pausa")
	assert_eq(s.menu.mode, "pausa")
	assert_false(s.go_back())
