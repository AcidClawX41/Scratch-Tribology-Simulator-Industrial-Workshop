## Modo asedio · los brazos del soldado y su arma en primera persona: dos huesos por brazo hasta la empuñadura y el
## guardamanos, dedos cerrados, retroceso, balanceo, apuntar, recargar, cuchillo y granada. Cuelga de la cámara (−z adelante).
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const Shop = preload("res://core/siege/siege_shop.gd")
const Gun = preload("res://app/siege/siege_gun.gd")
const ARMS := preload("res://app/siege/armas/brazos.glb")

## Dónde se lleva cada arma (cadera) desde el ojo, y cuánto se acerca al apuntar.
const HOLD := {
	"colt": [Vector3(0.105, -0.155, -0.36), -0.33], "revolver": [Vector3(0.105, -0.15, -0.35), -0.33], "recortada": [Vector3(0.13, -0.17, -0.27), -0.22],
	"cerrojo": [Vector3(0.13, -0.17, -0.25), -0.2], "subfusil": [Vector3(0.125, -0.165, -0.26), -0.2], "bombeo": [Vector3(0.13, -0.17, -0.25), -0.21],
	"lanzadiscos": [Vector3(0.14, -0.2, -0.3), -0.24],
	"asalto": [Vector3(0.135, -0.195, -0.3), -0.22] }
const SHOULDER := Vector3(0.19, -0.24, 0.06)

var gun: Node3D
var gun_id := ""
var muzzle := Vector3.ZERO  # en el mundo
var ads := 0.0
var busy := ""  # recarga, cuchillo, granada, cambio, tabla
var busy_t := 0.0
var busy_s := 1.0

var _model: Node3D
var _sk: Skeleton3D
var _hold := Node3D.new()
var _kick := 0.0
var _kick_v := 0.0
var _slide := 0.0
var _pump := 0.0
var _pump_s := 0.0
var _bob := 0.0
var _lvl := 0
var _idle := 0.0
var _gum: MeshInstance3D
var _sway := Vector2.ZERO
var _parts := {}
var _rest := {}
var _b := {}
var _knife: Node3D
var _hammer: Node3D
var _nade: MeshInstance3D


func _init() -> void:
	_model = ARMS.instantiate()
	add_child(_model)
	_sk = _model.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
		_near(mi)
	for i in _sk.get_bone_count():
		_b[_sk.get_bone_name(i).trim_prefix("Bip01 ")] = i
	# el soldado mira a +x y tiene la derecha en +z: aquí mira a −z
	_place(_model)
	add_child(_hold)
	_knife = _make_knife()
	_hammer = _make_hammer()
	_nade = MeshInstance3D.new()
	_nade.mesh = (preload("res://app/siege/siege_props.gd")).glb("granada", 1.0)
	_gum = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.014
	ball.height = 0.028
	_gum.mesh = ball
	_gum.material_override = Gun.Fit.paint(Color("#ff6f91"), 0.0, 0.25, 0.4)
	for n: Node3D in [_knife, _hammer, _nade, _gum]:
		n.visible = false
		add_child(n)


## La raíz del esqueleto, en metros y girada; se anulan los giros con los que lo exportó Blender.
func _place(root: Node3D) -> void:
	var n: Node3D = _sk
	while n != null and n != root:
		n.transform = Transform3D.IDENTITY
		n = n.get_parent() as Node3D
	root.transform = Transform3D(Basis(Vector3(0, 0, -0.01), Vector3(0, 0.01, 0), Vector3(0.01, 0, 0)), Vector3.ZERO)


## Lo que se lleva en la mano no se corta con las paredes: se dibuja con la profundidad encogida.
static func _near(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var m := mi.get_active_material(s) if mi.is_inside_tree() else (mi.get_surface_override_material(s) if mi.get_surface_override_material(s) != null else mi.mesh.surface_get_material(s))
		if m is BaseMaterial3D:
			var c: BaseMaterial3D = m.duplicate()
			c.use_z_clip_scale = true
			c.z_clip_scale = 0.35
			mi.set_surface_override_material(s, c)


func _make_knife() -> Node3D:
	var n := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.72, 0.75, 0.78)
	steel.metallic = 0.55
	steel.roughness = 0.3
	var grip := StandardMaterial3D.new()
	grip.albedo_color = Color(0.09, 0.08, 0.07)
	var b := PrismMesh.new()
	b.size = Vector3(0.03, 0.15, 0.005)
	b.left_to_right = 0.2
	b.material = steel
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.position.y = 0.135
	mi.rotation.y = PI * 0.5
	n.add_child(mi)
	var h := CylinderMesh.new()
	h.top_radius = 0.013
	h.bottom_radius = 0.015
	h.height = 0.12
	h.material = grip
	var hi := MeshInstance3D.new()
	hi.mesh = h
	n.add_child(hi)
	return n


func _make_hammer() -> Node3D:
	var n := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.5, 0.32, 0.18)
	var h := CylinderMesh.new()
	h.top_radius = 0.011
	h.bottom_radius = 0.015
	h.height = 0.3
	h.material = wood
	var hi := MeshInstance3D.new()
	hi.mesh = h
	hi.position.y = 0.09
	n.add_child(hi)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.35, 0.36, 0.38)
	iron.metallic = 0.9
	iron.roughness = 0.4
	var b := BoxMesh.new()
	b.size = Vector3(0.03, 0.032, 0.11)
	b.material = iron
	var bi := MeshInstance3D.new()
	bi.mesh = b
	bi.position.y = 0.24
	n.add_child(bi)
	return n


func set_gun(id: String) -> void:
	if id == gun_id:
		return
	if gun != null:
		gun.queue_free()
	gun_id = id
	_lvl = 0
	gun = Gun.make(id)
	for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		_near(mi)
	_hold.add_child(gun)
	_parts.clear()
	_rest.clear()
	for p: String in ["corredera", "cargador", "gatillo", "martillo"]:
		var n := Gun.part(gun, p)
		if n != null:
			_parts[p] = n
			_rest[p] = n.transform
	_pump = 0.0
	_slide = 0.0


## Lo reforjada que está: el metal toma el tono de su material.
func set_level(lvl: int) -> void:
	if lvl == _lvl:
		return
	_lvl = lvl
	var glow := StandardMaterial3D.new()
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(Color(String(Shop.FORGE[lvl].get("col", "#000000"))), 0.3 + 0.08 * float(lvl))
	glow.metallic = 1.0
	glow.roughness = 0.18
	glow.use_z_clip_scale = true
	glow.z_clip_scale = 0.35
	for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = glow if lvl > 0 else null


func shot(kick: float) -> void:
	_kick_v += 5.5 + kick * 1.7
	_slide = 1.0
	if gun_id == "bombeo" or gun_id == "cerrojo":
		_pump_s = 0.62 if gun_id == "bombeo" else 0.95
		_pump = _pump_s


## Empieza un gesto: recarga, cuchillo, granada, cambio o tabla.
func act(what: String, s: float) -> void:
	busy = what
	busy_t = 0.0
	busy_s = maxf(s, 0.05)


func stop() -> void:
	busy = ""


static func _bump(x: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))


## speed: m/s del soldado; look: lo que gira (rad/s); want_ads: apunta; sprint: corre.
func update(dt: float, speed: float, look: Vector2, want_ads: bool, sprint: bool) -> void:
	ads = move_toward(ads, 1.0 if want_ads and busy == "" else 0.0, dt * 6.5)
	var a := smoothstep(0.0, 1.0, ads)
	_kick_v += (-_kick * 190.0 - _kick_v * 21.0) * dt
	_kick = maxf(_kick + _kick_v * dt, -0.05)
	_slide = maxf(_slide - dt * 13.0, 0.0)
	_pump = maxf(_pump - dt, 0.0)
	_bob += dt * speed * 1.9
	_sway = _sway.lerp(look.clampf(-4.0, 4.0), 1.0 - exp(-dt * 9.0))
	var k := 0.0
	if busy != "":
		busy_t += dt
		k = clampf(busy_t / busy_s, 0.0, 1.0)
		if busy_t >= busy_s:
			busy = ""
	var h: Array = HOLD[gun_id]
	var info: Dictionary = Gun.INFO[gun_id]
	var p: Vector3 = (h[0] as Vector3).lerp(Vector3(0, -float(info.eye), h[1]), a)
	var move := clampf(speed / 3.6, 0.0, 1.5) * (1.0 - 0.85 * a)
	p += Vector3(sin(_bob) * 0.011, -absf(cos(_bob)) * 0.012, 0) * move
	# en reposo respira, y al andar de lado el arma se vence un poco
	_idle += dt
	p += Vector3(sin(_idle * 0.9) * 0.0022, sin(_idle * 1.7) * 0.0032, 0) * (1.0 - 0.8 * a)
	p += Vector3(-_sway.x, _sway.y, 0) * 0.006 * (1.0 - 0.7 * a)
	p.z += _kick * 0.05
	p.y += _kick * 0.008
	var r := Vector3(_kick * lerpf(0.11, 0.05, a), _sway.x * 0.02, _sway.x * -0.03 * (1.0 - a))
	r.x += 0.03 * (1.0 - a)
	r.y += 0.05 * (1.0 - a)
	if sprint and busy == "" and not want_ads:
		p += Vector3(-0.03, -0.05, 0.03)
		r += Vector3(-0.3, 0.55, 0.12)
	var left_g: Transform3D = _left_grip(info)
	var left_extra := Vector3.ZERO
	var left_k := 0.0  # 1: la izquierda suelta el arma y va a left_to
	var left_to := Transform3D(_hand_basis(false, Vector3(0.2, 0.1, -1), Vector3(0.6, 0.6, 0)), Vector3(-0.16, -0.5, -0.1))
	var right_free := 0.0
	var right_to := Transform3D.IDENTITY
	for n: String in _parts:
		(_parts[n] as Node3D).transform = _rest[n]
		(_parts[n] as Node3D).visible = true
	_knife.visible = false
	_hammer.visible = false
	_nade.visible = false
	_gum.visible = false
	match busy:
		"cambio":
			var d := _bump(k, 0.0, 0.35, 0.45, 1.0)
			p += Vector3(0.02, -0.32, 0.05) * d
			r.x -= 0.9 * d
		"recarga":
			var d := _bump(k, 0.0, 0.16, 0.86, 1.0)
			p += Vector3(-0.03, 0.02, 0.03) * d
			r += Vector3(0.28, 0.12, -0.42) * d
			if gun_id in ["colt", "asalto", "subfusil", "lanzadiscos"]:
				# la izquierda saca el cargador, baja a por otro y lo mete
				var out := smoothstep(0.18, 0.3, k) * (1.0 - smoothstep(0.55, 0.7, k))
				var dir := Vector3(-0.5, 0, 0) if gun_id == "subfusil" else Vector3(0, -1, 0.12)
				if _parts.has("cargador"):
					var c: Node3D = _parts["cargador"]
					c.position += dir * out * 0.32
					c.visible = not (k > 0.32 and k < 0.44)
				left_k = _bump(k, 0.06, 0.17, 0.72, 0.84)
				var mag := Vector3(-0.21, 0.045, -0.31) if gun_id == "subfusil" else (Vector3(0.0, -0.075, 0.01) if gun_id == "colt" else Vector3(0, -0.1, -0.17))
				var up := Vector3(1, 0.1, 0) if gun_id == "subfusil" else Vector3(0.25, 1, 0)
				left_to = _hold_xf(p, r) * Transform3D(_hand_basis(false, Vector3(0.45, 0.35, -1), up), mag + dir * (out * 0.32 + 0.045) + Vector3(-0.035, 0, 0.075))
				if _parts.has("corredera"):
					(_parts["corredera"] as Node3D).position.z += 0.035 * _bump(k, 0.78, 0.84, 0.88, 0.92)
			elif gun_id == "cerrojo":
				_bolt(1.0 - _bump(k, 0.1, 0.2, 0.8, 0.95), p, r)
				left_k = 0.0
				right_free = _bump(k, 0.02, 0.12, 0.88, 0.99)
				right_to = _hold_xf(p, r) * Transform3D(_hand_basis(true, Vector3(-0.35, -0.55, -1), Vector3(-0.6, -0.8, 0)), Vector3(0.05, 0.15 + 0.03 * sin(k * TAU * 4.0), -0.03))
			else:
				# revólver, recortada y bombeo: cartuchos a mano
				r += Vector3(0.25, 0.0, 0.25) * d if gun_id != "bombeo" else Vector3(0.12, 0.1, 0.5) * d
				left_k = _bump(k, 0.05, 0.2, 0.75, 0.92)
				var at := Vector3(-0.02, 0.0, -0.17) if gun_id == "bombeo" else (Vector3(-0.03, 0.06, -0.11) if gun_id == "revolver" else Vector3(-0.02, 0.085, -0.09))
				var dip := 0.5 + 0.5 * cos(k * TAU * (1.0 if gun_id == "bombeo" else 2.0))
				left_to = _hold_xf(p, r) * Transform3D(_hand_basis(false, Vector3(0.5, 0.1, -1), Vector3(0.6, 0.9, 0)), at + Vector3(-0.05, -0.05, 0.08) + Vector3(-0.05, -0.13, 0.05) * dip)
		"cuchillo":
			_knife.visible = true
			var d := _bump(k, 0.0, 0.12, 0.7, 1.0)
			p += Vector3(0.07, -0.1, 0.06) * d
			r += Vector3(-0.25, -0.35, 0.2) * d
			left_k = d
			var s := smoothstep(0.12, 0.42, k)
			left_to = Transform3D(_hand_basis(false, Vector3(0.75, 0.15, -0.7).lerp(Vector3(0.9, -0.1, -0.25), s), Vector3(0.4, -0.9, 0.2)),
				Vector3(-0.34, -0.02, -0.28).lerp(Vector3(0.1, -0.14, -0.42), s))
		"granada":
			var d := _bump(k, 0.0, 0.2, 0.75, 1.0)
			p += Vector3(0.06, -0.12, 0.05) * d
			r.x -= 0.3 * d
			left_k = d
			var s := smoothstep(0.35, 0.6, k)
			_nade.visible = k < 0.55
			left_to = Transform3D(_hand_basis(false, Vector3(0.1, 0.8 - 1.2 * s, -0.8), Vector3(0.5, -0.2 - 0.6 * s, -0.8)), Vector3(-0.22, 0.02, -0.12).lerp(Vector3(-0.1, 0.0, -0.5), s))
		"boton":
			# la izquierda va al frente y pulsa
			var d := _bump(k, 0.0, 0.3, 0.6, 1.0)
			p += Vector3(0.05, -0.08, 0.05) * d
			r.x -= 0.25 * d
			left_k = d
			left_to = Transform3D(_hand_basis(false, Vector3(0.12, 0.25, -1), Vector3(0.2, -1, 0)), Vector3(-0.14, -0.1, -0.34 - 0.1 * _bump(k, 0.25, 0.45, 0.5, 0.7)))
		"chicle":
			# del bolsillo a la boca
			var d := _bump(k, 0.0, 0.25, 0.75, 1.0)
			p += Vector3(0.05, -0.1, 0.05) * d
			r.x -= 0.3 * d
			left_k = d
			var s := smoothstep(0.2, 0.6, k)
			_gum.visible = k < 0.66
			left_to = Transform3D(_hand_basis(false, Vector3(0.5, 0.75 * s, -0.8 + 0.9 * s), Vector3(0.5, -0.4, 0.6)), Vector3(-0.24, -0.24, -0.26).lerp(Vector3(-0.06, -0.09, -0.15), s))
		"tabla":
			# clavar: el martillo en la izquierda, tres golpes por tabla
			_hammer.visible = true
			p += Vector3(0.09, -0.16, 0.09)
			r += Vector3(-0.5, -0.4, 0.25)
			left_k = 1.0
			var s := absf(sin(k * PI * 3.0))
			left_to = Transform3D(_hand_basis(false, Vector3(0.25, 0.75 - 0.95 * s, -0.75), Vector3(0.9, 0.1, 0.1)), Vector3(-0.2, -0.05, -0.3).lerp(Vector3(-0.12, -0.1, -0.42), s))
	if _pump > 0.0:
		var q := 1.0 - _pump / _pump_s
		if gun_id == "bombeo":
			left_extra.z = 0.085 * _bump(q, 0.3, 0.48, 0.58, 0.82)
			r += Vector3(0.05, 0, -0.06) * _bump(q, 0.2, 0.4, 0.7, 1.0)
		elif gun_id == "cerrojo":
			var d := _bump(q, 0.18, 0.3, 0.8, 0.98)
			r += Vector3(0.06, 0.03, 0.16) * d
			p += Vector3(-0.01, -0.03, 0.02) * d
			_bolt(1.0 - _bump(q, 0.36, 0.5, 0.58, 0.72), p, r)
			right_free = d
			right_to = _hold_xf(p, r) * Transform3D(_hand_basis(true, Vector3(-0.3, 0.1, -1), Vector3(-0.8, -0.5, 0)),
				Vector3(0.065, 0.055, -0.0) + Vector3(0, 0, 0.075) * _bump(q, 0.36, 0.5, 0.58, 0.72))
	if gun_id == "colt" and _parts.has("corredera") and busy != "recarga":
		(_parts["corredera"] as Node3D).position.z += 0.034 * _slide
	if gun_id == "asalto" and _parts.has("corredera"):
		(_parts["corredera"] as Node3D).position.z += 0.05 * _slide
	if _parts.has("gatillo"):
		(_parts["gatillo"] as Node3D).position.z += 0.003 * _slide
	_hold.transform = _hold_xf(p, r)
	muzzle = _hold.global_transform * (info.muzzle as Vector3)
	var rt := _hold.transform * Transform3D(_hand_basis(true, Vector3(-0.06, -0.3, -1), Vector3(-1, 0, 0)), Vector3(0.027, -0.012, 0.082))
	if right_free > 0.0:
		rt = rt.interpolate_with(right_to, right_free)
	left_g.origin += left_extra
	var lt := (_hold.transform * left_g).interpolate_with(left_to, left_k)
	_arm("R", SHOULDER, rt, 1.0)
	_arm("L", SHOULDER * Vector3(-1, 1, 1), lt, -1.0)
	_fingers("R", 1.0, 0.5 if right_free < 0.5 else 0.9)
	_fingers("L", 0.85 if left_k < 0.5 and not bool(info.get("two", false)) else 1.0, 1.0)
	var palm := lt * Transform3D(Basis.IDENTITY, Vector3(0.085, 0.03, 0.0))
	for n: Node3D in [_knife, _hammer, _nade, _gum]:
		# el mango cruza la palma: su eje, el del pulgar (−z de la mano izquierda)
		n.transform = palm * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3.ZERO)


func _bolt(shut: float, _p: Vector3, _r: Vector3) -> void:
	if _parts.has("corredera"):
		var c: Node3D = _parts["corredera"]
		var axis := Vector3(0, 0.07, 0)  # gira sobre su propio eje, no sobre el del arma
		var turn := Transform3D(Basis(Vector3.BACK, 0.9 * minf((1.0 - shut) * 3.0, 1.0)), Vector3.ZERO)
		c.transform = Transform3D(Basis.IDENTITY, axis + Vector3(0, 0, 0.075 * (1.0 - shut))) * turn * Transform3D(Basis.IDENTITY, -axis) * (_rest["corredera"] as Transform3D)


static func _hold_xf(p: Vector3, r: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(r), p)


## La base de una mano: x hacia los nudillos, y la palma, z lo que salga (el pulgar de la derecha, +z; el de la izquierda, −z).
static func _hand_basis(_right: bool, fingers: Vector3, palm: Vector3) -> Basis:
	var x := fingers.normalized()
	var y := (palm - x * palm.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _left_grip(info: Dictionary) -> Transform3D:
	var at: Vector3 = info.left
	if bool(info.get("two", false)):
		return Transform3D(_hand_basis(false, Vector3(0.38, -0.32, -1), Vector3(1, 0.15, 0.35)), at + Vector3(-0.04, -0.03, 0.062))
	return Transform3D(_hand_basis(false, Vector3(0.42, 0.12, -0.9), Vector3(0.25, 1, 0.1)), at + Vector3(-0.05, -0.045, 0.075))


## Un brazo: hombro, codo (hacia abajo y afuera) y muñeca, con la mano en to (espacio de la cámara).
func _arm(s: String, shoulder: Vector3, to: Transform3D, side: float) -> void:
	var inv := _model.transform.affine_inverse()
	var up: int = _b[s + " UpperArm"]
	var fo: int = _b[s + " Forearm"]
	var ha: int = _b[s + " Hand"]
	var r0 := _sk.get_bone_global_rest(up)
	var r1 := _sk.get_bone_global_rest(fo)
	var r2 := _sk.get_bone_global_rest(ha)
	var a := inv * shoulder
	var c := inv * to.origin
	var l1 := r0.origin.distance_to(r1.origin)
	var l2 := r1.origin.distance_to(r2.origin)
	var d := c - a
	var reach := l1 + l2 - 0.6
	if d.length() > reach:
		a = c - d.normalized() * reach  # el hombro acompaña
		d = c - a
	var dn := d.normalized()
	var pole := (inv.basis * Vector3(side * 0.75, -1.0, 0.15)).normalized()
	pole = (pole - dn * pole.dot(dn)).normalized()
	var ca := (l1 * l1 + d.length_squared() - l2 * l2) / (2.0 * l1 * d.length())
	var el := a + dn * l1 * ca + pole * l1 * sqrt(maxf(1.0 - ca * ca, 0.0))
	var hb := (inv.basis.orthonormalized() * to.basis).orthonormalized()
	var q0 := _arc((r1.origin - r0.origin).normalized(), (el - a).normalized())
	var b0 := Basis(q0) * r0.basis.orthonormalized()
	var b1 := _aim(r1.basis.orthonormalized(), (r2.origin - r1.origin).normalized(), (c - el).normalized())
	# el antebrazo acompaña el giro de la mano
	var ax := (c - el).normalized()
	var hz := hb.z - ax * hb.z.dot(ax)
	var fz := (b1 * r1.basis.orthonormalized().inverse() * r2.basis.orthonormalized()).z
	fz -= ax * fz.dot(ax)
	if hz.length() > 0.1 and fz.length() > 0.1:
		b1 = Basis(ax, clampf(fz.signed_angle_to(hz, ax), -2.4, 2.4) * 0.65) * b1
	_sk.set_bone_global_pose(up, Transform3D(b0, a))
	_sk.set_bone_global_pose(fo, Transform3D(b1, el))
	_sk.set_bone_global_pose(ha, Transform3D(hb, c))


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	return Quaternion(from, to) if from.dot(to) > -0.999 else Quaternion(Vector3.UP, PI)


static func _aim(rest: Basis, from: Vector3, to: Vector3) -> Basis:
	return Basis(_arc(from, to)) * rest


func _fingers(s: String, close: float, index: float) -> void:
	for f in 5:
		for j in 3:
			var n := "%s Finger%d%s" % [s, f, "" if j == 0 else str(j)]
			if not _b.has(n):
				continue
			var i: int = _b[n]
			var ang: float = [0.75, 1.25, 0.85][j]
			if f == 0:
				ang = [0.15, 0.35, 0.5][j]
			elif f == 1:
				ang *= index
			_sk.set_bone_pose_rotation(i, _sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, ang * close))
