## Capturas del modo asedio jugando solo: un soldado de prueba dispara, refuerza y compra. No sale en la app.
## --t=segundos que se adelantan sin dibujar  --round=n  --pose=x,y,z,yaw,pitch  --gun=asalto  --mat=n  --page=fieras  --touch  --power=2
extends Control

const Section = preload("res://app/siege/siege_section.gd")
const D = preload("res://core/siege/siege_data.gd")

var sec: Section
var n := 0
var arg := {}


func _ready() -> void:
	theme = preload("res://app/theme/app_theme.gd").get_theme()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	sec = Section.new()
	sec.use_3d = false
	sec.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sec)
	sec.opts.quality = int(arg.get("q", "2"))
	var t0 := Time.get_ticks_msec()
	sec.make_play()
	sec.port.scaling_3d_scale = float(arg.get("res", "0.6"))
	print("construir: ", Time.get_ticks_msec() - t0, " ms")
	if arg.has("page"):
		sec.menu.show_page(arg.page)
		return
	sec.start()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sec.playing = false  # los mandos los da esta escena
	sec.play.running = false
	sec.hud.touch = arg.has("touch")
	var g := sec.play.game
	for d: Dictionary in g.M.DOORS:
		if arg.has("open"):
			g.points = 99999
			g._open(d.id)
	if arg.has("round"):
		g.round_n = int(arg.round) - 1
		g.clock = 0.01
	if arg.has("gun"):
		g.weapons.append(g._new_weapon(arg.gun))
		g.hand = g.weapons.size() - 1
	if arg.has("mat"):
		g.board_mat = int(arg.mat)
		for w: Array in g.windows:
			for b: Dictionary in w:
				b.mat = g.board_mat
	for i in sec.play.world.windows.size():
		sec.play.world.windows[i].sync(g.windows[i], i)
	if arg.has("sp"):  # --sp=tigre,oso --win=0 --tier=3: solo esas fieras, en esa ventana y las de al lado
		g.state = "ronda"
		g.to_spawn = 0
		var i := 0
		for id: String in String(arg.sp).split(","):
			var e: RefCounted = g.spawn(id, int(arg.get("tier", "0")), int(arg.get("win", "0")) + i)
			if arg.has("alpha"):
				e.make_alpha()
			if arg.has("at"):  # --at=x,y,z: ya dentro, ahí
				var q := String(arg.at).split(",")
				e.pos = Vector3(float(q[0]) + i * 1.6, float(q[1]), float(q[2]))
				e.phase = "caza"
				e.yaw = PI
			i += 1
	g.points = int(arg.get("pts", "500"))
	if arg.has("power"):  # con corriente, y con --power=2 las trampas en marcha
		g.extra.power = true
		sec.play.world.set_power(true, true)
		if arg.power == "2":
			for id: String in D.TRAPS:
				g.extra.start(id)
	if arg.has("frame"):  # --frame=4: todas las ventanas con ese marco
		for i in g.shop.frames.size():
			g.shop.frames[i] = int(arg.frame)
			sec.play.world.windows[i].set_frame(int(arg.frame))
	if arg.has("forge"):
		g.weapon().forged = int(arg.forge)
		g.weapon().fx = "incendiaria"
	if arg.has("gum"):
		g.shop.gum = arg.gum
	if arg.has("perks"):
		for id: String in D.PERKS:
			g.give_perk(id)
	if arg.has("scars"):  # --scars=tigre,3: cada tablón, con varios zarpazos de esa garra
		_scars(String(arg.scars).split(","))
	if arg.has("smash"):  # --smash=0: revienta los tablones de arriba de esa ventana, cada uno a su manera
		var w := int(arg.smash)
		var e: RefCounted = g.spawn("oso", 0, w)
		var how := ["partido", "arrancado", "estallado"]
		for b in range(1, 6):
			var was: Dictionary = g.windows[w][b].duplicate(true)
			was.hp = 0.0
			g.windows[w][b].hp = 0.0
			sec.play._on({ "k": "zarpazo", "e": e, "w": w, "b": b, "mat": was.mat, "broken": true, "was": was, "fall": "estallado" if D.board(was.mat).grit in ["vidrio", "piedra"] else how[b % 2],
				"mark": { "x": 0.0, "part": 0.3, "through": false, "how": "aranazo", "mark": "surco" } })
	_pose()
	t0 = Time.get_ticks_msec()
	var steps := int(float(arg.get("t", "0")) * 30.0)
	for i in steps:
		_think()
		sec.play.tick(1.0 / 30.0)
	print("adelantar: ", Time.get_ticks_msec() - t0, " ms para ", steps, " pasos; ronda ", g.round_n, " fieras ", g.enemies.size(), " puntos ", g.points)


## Cada ventana, de un material, con zarpazos de verdad de una fiera.
func _scars(q: PackedStringArray) -> void:
	var g := sec.play.game
	for w in g.windows.size():
		var e: RefCounted = g.spawn(q[0], int(q[1]), w)
		for b in g.windows[w].size():
			g.windows[w][b].mat = int(arg.mats.split(",")[b]) if arg.has("mats") else (w + b) % D.BOARDS.size()
			for i in int(q[2]) if q.size() > 2 else 3:
				if float(g.windows[w][b].hp) > 0.3:
					e.aim_board = b
					e.atk = e.spec.attacks[i % (e.spec.attacks as Array).size()]
					g.claw_board(e)
		sec.play.world.windows[w].sync(g.windows[w], w)
	g.enemies.clear()
	g.take_events()


func _pose() -> void:
	if arg.has("pose"):
		var c := Array(String(arg.pose).split(",")).map(func(s: String) -> float: return float(s))
		sec.play.player.position = Vector3(c[0], c[1], c[2])
		sec.play.player.yaw = deg_to_rad(c[3])
		sec.play.player.pitch = deg_to_rad(c[4])


## Apunta a la fiera más cercana y dispara, salvo con --still.
func _think() -> void:
	var p := sec.play.player
	if arg.has("still"):
		return
	p.want.fire = false
	var best: RefCounted = null
	var bd := 14.0
	for e: RefCounted in sec.play.game.enemies:
		if e.alive() and sec.play.herd.views.has(e.id):
			var d: float = e.pos.distance_to(p.position)
			if d < bd and absf(e.pos.y - p.position.y) < 1.5:
				bd = d
				best = e
	if best == null:
		return
	var v: Vector3 = (sec.play.herd.targets(best.id)[2] as Vector3) - p.cam.global_position
	p.yaw = lerp_angle(p.yaw, atan2(-v.x, -v.z), 0.2)
	p.pitch = lerpf(p.pitch, asin(v.normalized().y), 0.2)
	p.want.ads = arg.has("ads")
	p.want.fire = p.forward().angle_to(v) < 0.08 and Engine.get_process_frames() % 2 == 0
	if int(sec.play.game.weapon().mag) == 0:
		p.reload()


func _process(dt: float) -> void:
	if arg.has("page"):
		return
	n += 1
	_think()
	if arg.has("act") and n == 2:
		sec.play.player.call(arg.act)
	sec.play.tick(minf(dt, 0.05))
