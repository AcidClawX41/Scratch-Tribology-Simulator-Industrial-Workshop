## Modo asedio · el edificio en 3D, montado con los datos de core/siege/siege_map.gd: muros con sus huecos, forjados,
## escaleras, ventanas, puertas, compras en la pared, muebles, luces y lo de fuera.
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Build = preload("res://app/siege/siege_build.gd")
const Props = preload("res://app/siege/siege_props.gd")
const WindowView = preload("res://app/siege/siege_window.gd")
const GunModel = preload("res://app/siege/siege_gun.gd")

const ROOM_MAT := { "vestibulo": "yeso", "armeria": "ladrillo", "nave": "ladrillo", "oficinas": "yeso", "radio": "yeso", "galeria": "ladrillo",
	"calderas": "hormigon", "forja": "hormigon" }
const FLOOR_MAT := { "vestibulo": "suelo", "armeria": "suelo", "nave": "suelo", "oficinas": "tarima", "radio": "tarima", "galeria": "tarima",
	"calderas": "suelo", "forja": "suelo" }
const ROOM_TINT := { "vestibulo": Color(0.8, 0.84, 0.76), "armeria": Color(0.62, 0.6, 0.6), "nave": Color(0.72, 0.7, 0.68), "oficinas": Color(0.86, 0.8, 0.68),
	"radio": Color(0.64, 0.74, 0.76), "galeria": Color(0.68, 0.64, 0.62), "calderas": Color(0.6, 0.57, 0.53), "forja": Color(0.64, 0.56, 0.5) }
const FIRE := preload("res://app/siege/siege_fire.gdshader")

var windows: Array = []
var fires: Array = []  # OmniLight3D que parpadean
var fire_pos: Array = []
var sun: DirectionalLight3D
var env: Environment
var quality := 2  # 0 móvil, 1 medio, 2 alto

var _solid: StaticBody3D
var _doors := {}
var _t := 0.0


func build(q: int) -> void:
	quality = q
	_solid = StaticBody3D.new()
	_solid.collision_layer = 1
	add_child(_solid)
	var b := Build.new(_solid)
	_walls(b)
	_slabs(b)
	_stairs(b)
	_outside(b)
	b.flush(self)
	for i in M.WINDOWS.size():
		var w := WindowView.new()
		add_child(w)
		w.setup(i)
		windows.append(w)
		if M.WINDOWS[i].room != "calderas":
			_lamp_out(M.WINDOWS[i])
	_make_doors()
	_buys()
	_props()
	_lights()
	_environment()


func _room_at(f: int, x: float, z: float) -> String:
	for id: String in M.ROOMS:
		if int(M.ROOMS[id].f) == f and M.in_rect(M.ROOMS[id].r, x, z):
			return id
	return ""


func _wall_mat(room: String) -> Material:
	if room == "":
		return Build.mat("ladrillo", Color(0.42, 0.43, 0.47), 0.42)
	return Build.mat(ROOM_MAT[room], ROOM_TINT[room], 0.42)


## Un muro: se parte por sus huecos en piezas macizas (jambas, antepecho y dintel).
func _walls(b: Build) -> void:
	for w: Dictionary in M.walls():
		var f := int(w.f)
		var y0 := M.floor_y(f)
		var y1 := y0 + float(M.FLOOR_H[f])
		var cuts: Array = []
		for c: float in w.doors:
			cuts.append([c - M.DOOR_W * 0.5, c + M.DOOR_W * 0.5, y0, y0 + M.DOOR_H])
		for c: float in w.windows:
			cuts.append([c - M.WIN_W * 0.5, c + M.WIN_W * 0.5, y0 + M.WIN_SILL, y0 + M.WIN_SILL + M.WIN_H])
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var at := float(w.from) - M.WALL * 0.5
		var end := float(w.to) + M.WALL * 0.5
		for c: Array in cuts:
			_wall_piece(b, w, at, c[0], y0, y1)
			_wall_piece(b, w, c[0], c[1], y0, c[2])
			_wall_piece(b, w, c[0], c[1], c[3], y1)
			at = c[1]
		_wall_piece(b, w, at, end, y0, y1)


func _wall_piece(b: Build, w: Dictionary, u0: float, u1: float, y0: float, y1: float) -> void:
	var at := float(w.at)
	var h := M.WALL * 0.5
	var mid := (u0 + u1) * 0.5
	if w.axis == "x":
		var r0 := _room_at(int(w.f), at - 0.5, mid)
		var r1 := _room_at(int(w.f), at + 0.5, mid)
		b.box(Vector3(at - h, y0, u0), Vector3(at + h, y1, u1), { "-x": _wall_mat(r0), "+x": _wall_mat(r1), "*": _wall_mat(r0 if r0 != "" else r1) },
			{ "-x": r0, "+x": r1, "*": r0 if r0 != "" else r1 })
	else:
		var r0 := _room_at(int(w.f), mid, at - 0.5)
		var r1 := _room_at(int(w.f), mid, at + 0.5)
		b.box(Vector3(u0, y0, at - h), Vector3(u1, y1, at + h), { "-z": _wall_mat(r0), "+z": _wall_mat(r1), "*": _wall_mat(r0 if r0 != "" else r1) },
			{ "-z": r0, "+z": r1, "*": r0 if r0 != "" else r1 })


## Un forjado: el rectángulo menos los huecos, en piezas.
func _slab(b: Build, r: Array, holes: Array, y0: float, y1: float, faces: Dictionary, chunk: Variant) -> void:
	var xs: Array = [float(r[0]), float(r[1])]
	var zs: Array = [float(r[2]), float(r[3])]
	for h: Array in holes:
		for x: float in [h[0], h[1]]:
			if x > float(r[0]) and x < float(r[1]) and not xs.has(x):
				xs.append(x)
		for z: float in [h[2], h[3]]:
			if z > float(r[2]) and z < float(r[3]) and not zs.has(z):
				zs.append(z)
	xs.sort()
	zs.sort()
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var cx: float = (xs[i] + xs[i + 1]) * 0.5
			var cz: float = (zs[j] + zs[j + 1]) * 0.5
			if holes.any(func(h: Array) -> bool: return M.in_rect(h, cx, cz)):
				continue
			b.box(Vector3(xs[i], y0, zs[j]), Vector3(xs[i + 1], y1, zs[j + 1]), faces, chunk)


func _slabs(b: Build) -> void:
	var under := Build.mat("hormigon", Color(0.62, 0.62, 0.6), 0.4)
	for id: String in M.ROOMS:
		var f := int(M.ROOMS[id].f)
		var r: Array = M.ROOMS[id].r
		var y := M.floor_y(f)
		var top := Build.mat(FLOOR_MAT[id], Color(0.8, 0.78, 0.75), 0.5)
		var below := ""
		if f >= 0:
			below = _room_at(f - 1, (float(r[0]) + float(r[1])) * 0.5, (float(r[2]) + float(r[3])) * 0.5)
		var thick := 0.4 if f == 1 else (0.4 if f == 0 else 0.3)
		_slab(b, r, M.holes(f), y - thick, y, { "+y": top, "*": under }, { "+y": id, "*": below if below != "" else id })
	# el tejado: con un hueco roto sobre el patio, por donde entra la luna
	var sky := [4.4, 8.6, -2.2, 2.6]
	var ry := M.floor_y(1) + float(M.FLOOR_H[1])
	_slab(b, [-14.2, 14.2, -9.2, 9.2], [sky], ry, ry + 0.25, { "*": under }, "tejado")
	for k in 4:
		var x := lerpf(4.6, 8.4, float(k) / 3.0)
		b.box(Vector3(x - 0.06, ry - 0.02, -2.2), Vector3(x + 0.06, ry + 0.14, 2.6), { "*": Build.mat("oxido", Color(0.6, 0.55, 0.5), 0.8, 0.4) }, "tejado", false)
	# vigas y pilares de la nave
	var beam := Build.mat("oxido", Color(0.55, 0.5, 0.48), 0.7, 0.45)
	for z: float in [-3.5, 4.0]:
		b.box(Vector3(3.0, 3.1, z - 0.1), Vector3(10.0, 3.4, z + 0.1), { "*": beam }, "nave", false)


func _rail(b: Build, a: Vector3, c: Vector3, chunk: String) -> void:
	var m := Build.mat("oxido", Color(0.5, 0.48, 0.45), 0.9, 0.5)
	var d := (c - a).normalized()
	var side := Vector3(absf(d.z), 0, absf(d.x)) * 0.03
	for h in [1.02, 0.55]:
		var p := a + Vector3(0, h, 0) - side
		var q := c + Vector3(0, h + 0.05, 0) + side
		b.box(p, q, { "*": m }, chunk, false)
	var n := maxi(int(ceil(a.distance_to(c) / 1.4)), 1)
	for i in n + 1:
		var p := a.lerp(c, float(i) / float(n))
		b.box(p - Vector3(0.03, 0, 0.03), p + Vector3(0.03, 1.07, 0.03), { "*": m }, chunk, false)
	b.collide(Vector3(minf(a.x, c.x) - 0.04, a.y, minf(a.z, c.z) - 0.04), Vector3(maxf(a.x, c.x) + 0.04, a.y + 1.1, maxf(a.z, c.z) + 0.04))


func _stairs(b: Build) -> void:
	for s: Dictionary in M.STAIRS:
		var a: Vector3 = s.a
		var c: Vector3 = s.b
		var up := c - a
		var run := Vector3(up.x, 0, up.z)
		var dir := run.normalized()
		var side := Vector3(-dir.z, 0, dir.x) * float(s.w) * 0.5
		var n := 18
		var m := Build.mat("hormigon", Color(0.75, 0.73, 0.7), 0.6)
		for i in n:
			var p := a + run * (float(i) / float(n))
			var q := a + run * (float(i + 1) / float(n))
			var y := a.y + up.y * float(i + 1) / float(n)
			b.box(p - side + Vector3(0, maxf(y - a.y - 0.5, 0.0), 0), Vector3(q.x, y, q.z) + side, { "*": m }, s.from, false)
		# por debajo es rampa: se sube sin tropezar
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		var length := up.length()
		sh.size = Vector3(length + 0.3, 0.4, float(s.w))
		cs.shape = sh
		var x := up.normalized()
		var z := Vector3(-dir.z, 0, dir.x)
		var yb := z.cross(x)
		cs.basis = Basis(x, yb, z)
		cs.position = a + up * 0.5 - yb * 0.2 + yb * 0.02
		_solid.add_child(cs)
		# barandillas del hueco de arriba: todos los lados menos por donde se sale
		var r := M.stair_rect(s)
		var y1 := c.y
		var room: String = s.to
		for e in [[Vector3(r[0], y1, r[2]), Vector3(r[1], y1, r[2]), Vector3(0, 0, -1)], [Vector3(r[0], y1, r[3]), Vector3(r[1], y1, r[3]), Vector3(0, 0, 1)],
			[Vector3(r[0], y1, r[2]), Vector3(r[0], y1, r[3]), Vector3(-1, 0, 0)], [Vector3(r[1], y1, r[2]), Vector3(r[1], y1, r[3]), Vector3(1, 0, 0)]]:
			var out: Vector3 = e[2]
			var mid: Vector3 = ((e[0] as Vector3) + (e[1] as Vector3)) * 0.5
			var probe := mid + out * 0.4
			if out.dot(dir) > 0.9 or _room_at(M.floor_of(y1), probe.x, probe.z) != room:
				continue
			_rail(b, e[0], e[1], room)
	var h: Array = M.ATRIUM
	var y := M.floor_y(1)
	_rail(b, Vector3(h[0], y, h[2]), Vector3(h[1], y, h[2]), "galeria")
	_rail(b, Vector3(h[0], y, h[3]), Vector3(h[1], y, h[3]), "galeria")
	_rail(b, Vector3(h[0], y, h[2]), Vector3(h[0], y, h[3]), "galeria")
	_rail(b, Vector3(h[1], y, h[2]), Vector3(h[1], y, h[3]), "galeria")


## Lo de fuera: barro, andamios bajo las ventanas de arriba y túneles en el sótano.
func _outside(b: Build) -> void:
	var mud := Build.mat("barro", Color(0.5, 0.52, 0.55), 0.3)
	_slab(b, [-34.0, 34.0, -29.0, 29.0], [[-14.0, 14.0, -9.0, 9.0]], -0.15, -0.02, { "+y": mud }, "fuera")
	var plank := Build.mat("pino", Color(0.55, 0.5, 0.46), 0.7)
	var pole := Build.mat("oxido", Color(0.5, 0.48, 0.46), 0.9, 0.5)
	var rock := Build.mat("hormigon", Color(0.36, 0.33, 0.3), 0.35)
	for w: Dictionary in M.WINDOWS:
		var p: Vector3 = w.p
		var o: Vector3 = w.out
		var s := Vector3(absf(o.z), 0, absf(o.x))
		if p.y > 1.0:
			var a := p + o * 0.2 - s * 3.0
			b.box(a + Vector3(0, -0.12, 0), a + o * 4.2 + s * 6.0 + Vector3(0, -0.02, 0), { "*": plank }, "fuera", false)
			for k in 4:
				var q := a + o * (0.2 if k % 2 == 0 else 4.0) + s * (0.1 if k < 2 else 5.9)
				b.box(q - Vector3(0.04, p.y, 0.04), q + Vector3(0.04, 1.0, 0.04), { "*": pole }, "fuera", false)
		elif p.y < -1.0:
			var a := p + o * 0.1 - s * 1.7
			var e := p + o * 9.0 + s * 1.7
			b.box(a + Vector3(0, -0.2, 0), e, { "+y": mud }, "tunel", false)
			b.box(a + Vector3(0, 2.7, 0), e + Vector3(0, 2.9, 0), { "-y": rock }, "tunel", false)
			b.box(a - s * 0.2, a + o * 8.9 + Vector3(0, 2.8, 0), { "*": rock }, "tunel", false)
			b.box(e + s * 0.2, e - o * 8.9 + Vector3(0, 2.8, 0), { "*": rock }, "tunel", false)
	# siluetas: árboles secos y una valla, contra la niebla
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.035, 0.035, 0.045)
	bark.roughness = 1.0
	for i in 26:
		var ang := float(i) * 2.399
		var r := 21.0 + 9.0 * fposmod(float(i) * 0.37, 1.0)
		var t := Node3D.new()
		t.position = Vector3(cos(ang) * r * 1.15, 0, sin(ang) * r)
		t.rotation.y = ang * 3.0
		add_child(t)
		var tall := 6.0 + 4.0 * fposmod(float(i) * 0.71, 1.0)
		_branch(t, Vector3.ZERO, Vector3(0.1, 1, 0.05).normalized(), tall * 0.55, 0.22, bark, i, 0)


func _branch(t: Node3D, p: Vector3, d: Vector3, length: float, r: float, m: Material, sd: int, depth: int) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r * 0.6
	c.bottom_radius = r
	c.height = length
	c.radial_segments = 5
	c.rings = 1
	c.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side := d.cross(Vector3(0.3, 0.1, 1)).normalized()
	mi.basis = Basis(side, d, side.cross(d))
	mi.position = p + d * length * 0.5
	t.add_child(mi)
	if depth >= 2:
		return
	for k in 3:
		var a := float(sd * 5 + k * 3 + depth) * 1.7
		var nd := (d + Vector3(cos(a), 0.25, sin(a)) * 0.85).normalized()
		_branch(t, p + d * length * (0.72 + 0.12 * float(k)), nd, length * 0.55, r * 0.5, m, sd + k + 1, depth + 1)


func _make_doors() -> void:
	for d: Dictionary in M.DOORS:
		var n := Node3D.new()
		n.position = d.p
		n.rotation.y = PI * 0.5 if d.axis == "x" else 0.0
		add_child(n)
		var wood := Build.mat("pino", Color(0.55, 0.42, 0.32), 0.8)
		var iron := Build.mat("oxido", Color(0.7, 0.62, 0.58), 0.7, 0.4)
		# escombros: tablas cruzadas, chapa y cajas
		for k in 7:
			var mi := Props._box(n, Vector3(M.DOOR_W + 0.25, 0.2, 0.045), Vector3(sin(float(k) * 4.0) * 0.06, 0.2 + 0.31 * float(k), 0.05 * float(k % 2) + 0.02), wood)
			mi.rotation.z = sin(float(k) * 2.3 + d.p.x) * 0.16
		var plate := Props._box(n, Vector3(1.25, 1.1, 0.02), Vector3(-0.2, 0.75, -0.06), iron)
		plate.rotation.z = 0.12
		Props._put(n, Props.glb("caja_vieja", 1.1), Vector3(0.35, 0.0, -0.3), 15.0)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(M.DOOR_W + 0.2, M.DOOR_H + 0.9, 0.35)
		cs.shape = sh
		cs.position.y = 1.5
		body.add_child(cs)
		n.add_child(body)
		_doors[d.id] = n


## Partida nueva: los escombros, otra vez en su sitio.
func reset_doors() -> void:
	for id: String in _doors:
		(_doors[id] as Node3D).queue_free()
	_doors.clear()
	_make_doors()


func open_door(id: String, now := false) -> void:
	var n: Node3D = _doors.get(id)
	if n == null:
		return
	_doors.erase(id)
	for c in n.get_children():
		if c is StaticBody3D:
			c.queue_free()
	if now:
		n.queue_free()
		return
	var tw := create_tween().set_parallel(true)
	for c in n.get_children():
		if c is MeshInstance3D:
			var k := float(c.get_index())
			tw.tween_property(c, "position", (c as Node3D).position + Vector3(sin(k * 3.0) * 0.8, -2.6, cos(k * 2.0) * 0.7), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(k * 0.05)
			tw.tween_property(c, "rotation", (c as Node3D).rotation + Vector3(sin(k), k, cos(k)) * 0.8, 0.9)
	tw.chain().tween_callback(n.queue_free)


## Las compras: el arma colgada de su tablero, la muestra del material, el armario de cada mejora y el banco del armero.
func _buys() -> void:
	for i in M.BUYS.size():
		var b: Dictionary = M.BUYS[i]
		var n := Node3D.new()
		var out: Vector3 = b.n
		n.position = M.buy_pos(i) + out * (M.WALL * 0.5) + Vector3(0, 0, 0)
		n.basis = Basis(Vector3.UP.cross(out), Vector3.UP, out)
		add_child(n)
		var price := 0
		var title := ""
		match String(b.kind):
			"arma":
				price = int(D.WEAPONS[b.id].price)
				title = D.WEAPONS[b.id].name
				Props._box(n, Vector3(1.5, 0.62, 0.03), Vector3(0, 1.45, 0.015), Build.mat("pino", Color(0.5, 0.42, 0.36), 0.8))
				var g := GunModel.make(b.id)
				var len := GunModel.length(b.id)
				# de perfil, con el cañón hacia la izquierda
				g.rotation.y = PI * 0.5
				g.position = Vector3(GunModel.center_z(b.id), 1.43, 0.07)
				g.scale = Vector3.ONE * clampf(1.15 / len, 0.9, 1.9)
				n.add_child(g)
			"tabla":
				for k in D.BOARDS.size():
					if D.BOARDS[k].id == b.id:
						price = int(D.BOARDS[k].price)
						title = "Refuerzos de %s" % String(D.BOARDS[k].name).to_lower()
						Props._box(n, Vector3(1.5, 1.0, 0.05), Vector3(0, 1.35, 0.025), Build.mat("oxido", Color(0.4, 0.4, 0.42), 0.8, 0.5))
						for j in 3:
							var mi := MeshInstance3D.new()
							mi.mesh = WindowView.board_mesh(k)
							mi.material_override = WindowView.material(k, WindowView.thickness(k), float(k * 3 + j))
							mi.scale = Vector3(0.62, 1.0, 1.0)
							mi.position = Vector3(0, 1.05 + 0.3 * float(j), 0.09)
							mi.rotation.z = 0.05 * float(j - 1)
							n.add_child(mi)
			"mejora":
				price = int(D.PERKS[b.id].price)
				title = D.PERKS[b.id].name
				var col: Color = { "placas": Color("#e2574c"), "manos": Color("#4aa3df"), "botas": Color("#e2b33c"), "cafe": Color("#7ac46a") }[b.id]
				Props._box(n, Vector3(0.9, 1.75, 0.42), Vector3(0, 0.88, 0.22), Build.mat("oxido", Color(0.5, 0.5, 0.52), 0.9, 0.5))
				var lit := StandardMaterial3D.new()
				lit.albedo_color = col
				lit.emission_enabled = true
				lit.emission = col
				lit.emission_energy_multiplier = 1.3
				Props._box(n, Vector3(0.72, 0.2, 0.02), Vector3(0, 1.52, 0.44), lit)
				Props._box(n, Vector3(0.06, 0.06, 0.05), Vector3(0.3, 1.1, 0.45), lit)
				_omni(n, Vector3(0, 1.5, 0.9), col, 0.6, 2.6, false)
			"banco":
				price = int(D.FORGE.price)
				title = "Banco del armero"
				Props._put(n, Props.glb("mesa", 0.92), Vector3(0, 0, 0.5), 180.0)
				Props._put(n, Props.glb("tornillo", 0.9), Vector3(0.55, 0.73, 0.5), 180.0)
				Props._put(n, Props.glb("herramientas", 0.8), Vector3(-0.5, 0.73, 0.4), 180.0)
				_omni(n, Vector3(0, 1.7, 0.7), Color(1.0, 0.55, 0.25), 1.0, 3.2, false)
		var l := Label3D.new()
		l.text = "%s\n%s" % [title, _thousands(price)]
		l.font_size = 44
		l.pixel_size = 0.0021
		l.outline_size = 10
		l.modulate = Color("#ffe9b8")
		l.position = Vector3(0, 2.02, 0.06 if b.kind != "mejora" else 0.3)
		n.add_child(l)


static func _thousands(n: int) -> String:
	return "%d.%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)


func _props() -> void:
	for p: Dictionary in M.PROPS:
		var n := Props.make(p.m)
		n.position = p.p
		n.rotation.y = deg_to_rad(float(p.yaw))
		add_child(n)
		var bx: Vector2 = p.box
		if bx.x > 0.0:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			var tall: float = { "torno": 1.5, "fresadora": 2.0, "taladro": 1.8, "caldera": 2.6, "estanteria": 2.0, "forja": 1.0, "caja_militar": 0.55, "yunque": 0.8 }.get(p.m, 0.95)
			sh.size = Vector3(bx.x * 2.0, tall, bx.y * 2.0)
			cs.shape = sh
			cs.position = (p.p as Vector3) + Vector3(0, tall * 0.5, 0)
			cs.rotation.y = deg_to_rad(float(p.yaw))
			_solid.add_child(cs)
		if p.m == "bidon_fuego":
			_fire(p.p + Vector3(0, 0.88, 0), 1.0)
		elif p.m == "forja":
			_fire(p.p + Vector3(0, 0.82, 0), 0.75)


## El farol de fuera de cada ventana: para ver quién rasca los tablones. Un foco hacia fuera, que no atraviesa la pared.
func _lamp_out(w: Dictionary) -> void:
	var out: Vector3 = w.out
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.86, 0.66)
	l.light_energy = 0.9
	l.spot_range = 6.0
	l.spot_angle = 62.0
	l.spot_attenuation = 0.9
	l.shadow_enabled = false
	add_child(l)
	l.look_at_from_position((w.p as Vector3) + out * 0.35 + Vector3(0, 2.75, 0), (w.p as Vector3) + out * 1.7 + Vector3(0, 0.7, 0))


func _omni(parent: Node3D, p: Vector3, c: Color, e: float, r: float, shadow: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow and quality > 0
	l.shadow_blur = 1.4
	l.shadow_bias = 0.05
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID if OS.get_cmdline_user_args().has("--dp") else OmniLight3D.SHADOW_CUBE
	l.distance_fade_enabled = true
	l.distance_fade_begin = 22.0
	l.distance_fade_length = 6.0
	parent.add_child(l)
	return l


## Una hoguera: llamas en tres planos cruzados y su luz, que respira.
func _fire(p: Vector3, k: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = FIRE
	m.set_shader_parameter("seed", float(fires.size()) * 3.7)
	for j in 3:
		var q := QuadMesh.new()
		q.size = Vector2(0.75, 1.15) * k
		q.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.position = p + Vector3(0, 0.45 * k, 0)
		mi.rotation.y = PI * float(j) / 3.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var l := _omni(self, p + Vector3(0, 0.75, 0), Color(1.0, 0.56, 0.24), 2.6 * k, 8.5, true)
	fires.append(l)
	l.set_meta("e", l.light_energy)
	fire_pos.append(p)


func _lights() -> void:
	# bombillas: [sitio, color, energía, alcance, sombra]
	var warm := Color(1.0, 0.82, 0.58)
	var cold := Color(0.72, 0.85, 1.0)
	for l in [[Vector3(-8.0, 2.75, 6.2), warm, 2.0, 8.0, true], [Vector3(-8.6, 2.75, -5.2), cold, 1.8, 8.0, true], [Vector3(1.0, 2.75, 1.0), warm, 1.5, 8.0, false],
		[Vector3(12.0, 2.75, 2.5), warm, 1.7, 8.0, true], [Vector3(6.0, 2.75, -6.0), cold, 1.5, 8.0, false], [Vector3(5.5, 2.75, 7.0), warm, 1.5, 7.0, false],
		[Vector3(-7.0, 6.5, 4.4), warm, 1.9, 8.0, true], [Vector3(-9.0, 6.5, -4.6), cold, 1.6, 8.0, false], [Vector3(0.6, 6.5, -4.0), warm, 1.6, 8.5, false],
		[Vector3(12.0, 6.5, -2.0), cold, 1.6, 8.5, false], [Vector3(5.0, 6.5, 6.6), warm, 1.6, 8.0, false],
		[Vector3(-7.0, -0.95, 5.4), warm, 1.7, 8.0, true], [Vector3(-7.6, -0.95, -4.0), warm, 1.4, 7.0, false], [Vector3(8.2, -0.95, -1.8), warm, 1.5, 7.0, false],
		[Vector3(0.6, -0.95, -5.4), cold, 1.3, 7.0, false]]:
		var p: Vector3 = l[0]
		_omni(self, p, l[1], l[2], l[3], l[4])
		var bulb := SphereMesh.new()
		bulb.radius = 0.06
		bulb.height = 0.12
		bulb.radial_segments = 10
		bulb.rings = 5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = (l[1] as Color) * 1.5
		bulb.material = m
		Props._put(self, bulb, p + Vector3(0, 0.12, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.06, 0.08, 0.07)
		dark.roughness = 0.5
		var shade := CylinderMesh.new()
		shade.top_radius = 0.05
		shade.bottom_radius = 0.24
		shade.height = 0.13
		shade.radial_segments = 16
		shade.material = dark
		Props._put(self, shade, p + Vector3(0, 0.24, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Props._cyl(self, 0.008, 0.35, p + Vector3(0, 0.46, 0), dark)


func _environment() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-52.0), deg_to_rad(28.0), 0)
	sun.light_color = Color(0.55, 0.68, 1.0)
	sun.light_energy = 0.55
	sun.shadow_enabled = quality > 0
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.012, 0.02, 0.05)
	sm.sky_horizon_color = Color(0.07, 0.09, 0.15)
	sm.ground_horizon_color = Color(0.05, 0.06, 0.09)
	sm.ground_bottom_color = Color(0.02, 0.02, 0.025)
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.48, 0.62)
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.tonemap_white = 5.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.78
	env.adjustment_contrast = 1.06
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.13, 0.20)
	env.fog_density = 0.022
	env.fog_sky_affect = 0.4
	if quality > 0:
		env.glow_enabled = true
		env.glow_intensity = 0.55
		env.glow_bloom = 0.05
	if quality > 1:
		env.ssao_enabled = true
		env.ssao_radius = 0.8
		env.ssao_intensity = 1.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _process(dt: float) -> void:
	_t += dt
	for i in fires.size():
		var l: OmniLight3D = fires[i]
		var s := float(i) * 1.9
		l.light_energy = float(l.get_meta("e")) * (0.85 + 0.12 * sin(_t * 9.0 + s) + 0.09 * sin(_t * 23.0 + s * 2.0) + 0.05 * sin(_t * 41.0 + s))
