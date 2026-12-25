## Modo asedio · la partida: junta las reglas (core/siege), el edificio, los animales, el soldado, los efectos y los sonidos.
## La sección le da los mandos y escucha «said» para el marcador.
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Game = preload("res://core/siege/siege_game.gd")
const Waves = preload("res://core/siege/siege_waves.gd")
const World = preload("res://app/siege/siege_world.gd")
const Herd = preload("res://app/siege/siege_herd.gd")
const Player = preload("res://app/siege/siege_player.gd")
const Fx = preload("res://app/siege/siege_fx.gd")
const Audio = preload("res://app/siege/siege_audio.gd")
const Props = preload("res://app/siege/siege_props.gd")

signal said(ev: Dictionary)

const VOICE_DB := { "tigre": 0.0, "oso": 1.0, "velociraptor": -2.0, "casuario": -2.0, "aguila": -5.0, "halcon": -6.0, "lechuza": -8.0, "buho": -5.0, "buitre": -7.0 }

var game: Game
var world: World
var herd: Herd
var player: Player
var fx: Fx
var audio: Audio
var running := false
var quality := 2
var show_cam := Camera3D.new()  # la del menú: pasea por el edificio

var _t := 0.0
var _warm: Array = []
var _drops := {}
var _voice := 0.0


func build(q: int) -> void:
	quality = q
	world = World.new()
	add_child(world)
	world.build(q)
	herd = Herd.new()
	herd.quality = q
	add_child(herd)
	fx = Fx.new()
	add_child(fx)
	audio = Audio.new()
	add_child(audio)
	audio.loops(world.fire_pos)
	player = Player.new()
	player.herd = herd
	player.fx = fx
	player.audio = audio
	add_child(player)
	show_cam.fov = 62
	show_cam.far = 90.0
	add_child(show_cam)
	_warm = D.SPECIES.keys()
	new_game("asedio")
	show_menu(true)


func new_game(seed_text: String) -> void:
	game = Game.new(seed_text, [8, 10, 12][quality])
	player.game = game
	player.clear()
	herd.clear()
	for id: int in _drops:
		(_drops[id] as Node3D).queue_free()
	_drops.clear()
	world.reset_doors()
	for i in world.windows.size():
		world.windows[i].sync(game.windows[i], i)
	player.reset()


func show_menu(on: bool) -> void:
	running = not on
	player.visible = not on
	audio.quiet(on)
	if on:
		show_cam.make_current()
	else:
		player.cam.make_current()


func _process(dt: float) -> void:
	_t += dt
	# un modelo de animal por fotograma, para que el primero de cada especie no dé un tirón
	if not _warm.is_empty() and Engine.get_process_frames() % 4 == 0:
		herd.warm(_warm.pop_front())
	if show_cam.current:
		var a := _t * 0.035
		show_cam.position = Vector3(-7.6 + 2.6 * sin(a), 1.7, 5.6 + 1.6 * cos(a * 1.3))
		show_cam.look_at(Vector3(-13.5 + 2.0 * sin(a * 0.7), 1.25, 3.2))
	for id: int in _drops:
		var n: Node3D = _drops[id]
		n.rotation.y = _t * 1.6
		n.position.y = float(n.get_meta("y")) + 0.55 + 0.07 * sin(_t * 2.4)


func _physics_process(dt: float) -> void:
	if not running:
		return
	tick(minf(dt, 0.05))


func tick(dt: float) -> void:
	player.step(dt)
	game.step(dt, player.position)
	herd.sync(dt, _t, game.enemies)
	_voice = maxf(_voice - dt, 0.0)
	for ev: Dictionary in game.take_events():
		_on(ev)
		said.emit(ev)
	_sync_drops()


func _say(e: RefCounted, chance := 1.0, db := 0.0) -> void:
	if randf() > chance or _voice > 0.0:
		return
	_voice = 0.35
	var v := String(e.spec.voice)
	var pitch := 1.0
	if e.sp == "arpia":
		pitch = 0.82
	elif e.sp == "velociraptor_pelicula":
		pitch = 0.7
	audio.at(v, e.pos + Vector3(0, 0.8, 0), float(VOICE_DB.get(v, -4.0)) + db, pitch, 0.08)


func _on(ev: Dictionary) -> void:
	match String(ev.k):
		"ronda":
			audio.flat("compra", -10.0, 0.6)
		"aparece":
			_say(ev.e, 0.4)
		"zarpazo":
			_claw(ev)
		"tabla":
			var b: Dictionary = D.board(ev.mat)
			world.windows[ev.w].sync_board(ev.b, game.windows[ev.w][ev.b], ev.w)
			world.windows[ev.w].hit(ev.b, 0.5)
			audio.at("coloca_" + String(b.kind), _board(ev.w, ev.b), -3.0)
		"ventanas":
			for i in world.windows.size():
				world.windows[i].sync(game.windows[i], i)
		"herida":
			player.shake(0.5)
			audio.flat("carne", -5.0)
			_say(ev.e, 0.6)
		"falla":
			audio.at("cuchillo", (ev.e as RefCounted).pos + Vector3(0, 1, 0), -8.0, 0.8)
		"tocado":
			herd.hit(ev.e.id)
			audio.at("carne", ev.e.pos + Vector3(0, 0.8, 0), -9.0)
			player.hit_mark.emit(false, bool(ev.crit))
		"muerte":
			_say(ev.e, 0.9, 1.0)
			player.hit_mark.emit(true, bool(ev.crit))
			if herd.views.has(ev.e.id):
				fx.burst("pluma" if bool(ev.e.spec.air) or ev.e.sp == "casuario" else "pelo", herd.targets(ev.e.id)[2], Vector3.UP, 0.9)
		"puerta":
			world.open_door(ev.id)
			audio.flat("puerta", -2.0)
		"compra":
			if ev.o.kind != "puerta":
				audio.flat("compra", -4.0)
		"sin_puntos":
			audio.flat("seco", -4.0, 0.7)
		"premio_cogido":
			audio.flat("compra", -3.0, 1.35)
		"fin":
			player.shake(1.0)


func _board(w: int, b: int) -> Vector3:
	return world.windows[w].global_transform * (world.windows[w].board_pos(b) as Vector3)


## Un zarpazo en un tablón: la marca, el temblor, el sonido del material y lo que salta de él.
func _claw(ev: Dictionary) -> void:
	var win: Node3D = world.windows[ev.w]
	var b: Dictionary = D.board(ev.mat)
	var kind := String(b.kind)
	var mk: Dictionary = ev.mark
	win.sync_board(ev.b, game.windows[ev.w][ev.b], ev.w)
	win.hit(ev.b, 0.35 + minf(float(mk.part) * 3.0, 1.0))
	var p := _board(ev.w, ev.b)
	var out: Vector3 = M.WINDOWS[ev.w].out
	var along := Vector3(absf(out.z), 0, absf(out.x))
	p += along * float(mk.x) * 0.7
	var part := float(mk.part)
	if ev.broken:
		audio.at("rompe_" + kind, p, 1.0)
		for i in 3:
			fx.burst(b.id, p + along * (float(i) - 1.0) * 0.45, -out, 1.0)
	else:
		audio.at(("clava_" if mk.how != "aranazo" else "arana_") + kind, p, lerpf(-9.0, 0.0, clampf(part * 5.0, 0.0, 1.0)))
		if mk.mark != "nada":
			fx.burst(b.id, p, -out if mk.through else out, clampf(part * 4.0, 0.06, 0.8))
	if mk.through and not ev.broken:
		# la punta asoma por dentro
		fx.burst(b.id, p - out * 0.06, -out, 0.45)
	_say(ev.e, 0.22, -3.0)


func _sync_drops() -> void:
	var seen := {}
	for d: Dictionary in game.drops:
		seen[d.n] = true
		if not _drops.has(d.n):
			_drops[d.n] = _make_drop(d)
		(_drops[d.n] as Node3D).visible = float(d.t) < 19.0 or fmod(float(d.t), 0.5) < 0.3
	for id: int in _drops.keys():
		if not seen.has(id):
			(_drops[id] as Node3D).queue_free()
			_drops.erase(id)


func _make_drop(d: Dictionary) -> Node3D:
	var n := Node3D.new()
	var info: Dictionary = D.DROPS[d.id]
	var c := Color(String(info.col))
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.8
	m.metallic = 0.3
	m.roughness = 0.3
	match String(d.id):
		"municion":
			Props._put(n, Props.glb("caja_municion", 1.4), Vector3(0, -0.1, 0))
		"carpintero":
			Props._box(n, Vector3(0.05, 0.36, 0.05), Vector3(0, 0, 0), Props.Build.mat("pino", Color(0.8, 0.6, 0.4), 1.5))
			Props._box(n, Vector3(0.24, 0.09, 0.09), Vector3(0, 0.2, 0), m)
		_:
			var s := SphereMesh.new()
			s.radius = 0.16
			s.height = 0.4
			s.radial_segments = 6
			s.rings = 1
			s.material = m
			Props._put(n, s)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.4
	l.omni_range = 3.0
	n.add_child(l)
	var t := Label3D.new()
	t.text = info.name
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.font_size = 40
	t.pixel_size = 0.003
	t.outline_size = 10
	t.modulate = c
	t.position.y = 0.5
	n.add_child(t)
	n.set_meta("y", (d.pos as Vector3).y)
	add_child(n)
	n.position = d.pos
	return n


func _exit_tree() -> void:
	Props.Build.clear_cache()
	World.WindowView.clear_cache()
	World.GunModel.clear_cache()
