## Modo asedio · los efectos: fogonazo, trazadoras, astillas, chispas y polvo según el material, plumas y pelo, impactos en la
## pared, explosiones y los trozos que las garras arrancan. Todo con repuestos: nada se crea en mitad del tiroteo.
extends Node3D

const POOL := 26
const HOLES := 48
const TRACERS := 12
const ARCS := 8
const SHELLS := 14
const DISCS := 8
const Gun = preload("res://app/siege/siege_gun.gd")

## Lo que salta de cada material: color, forma (astilla larga o esquirla), si brilla y cuánto pesa.
const DEBRIS := {
	"abs": { "col": "#C9D3DA", "chip": true }, "chapa": { "col": "#FFC98A", "spark": 0.7 }, "cobre": { "col": "#F0A07C", "spark": 0.2 },
	"vidrio": { "col": "#BFEFE6", "glass": true }, "incendiaria": { "col": "#FF7A2A", "spark": 1.4 }, "helada": { "col": "#A8E8FF", "glass": true },
	"electrica": { "col": "#8FB0FF", "spark": 1.6 }, "explosiva": { "col": "#FFD166", "spark": 1.2 }, "humo": { "col": "#8A8782", "dust": true },
	"pino": { "col": "#D9B07A", "long": true }, "roble": { "col": "#9A6C41", "long": true }, "aluminio": { "col": "#D6DCE2", "spark": 0.3 },
	"inox": { "col": "#FFD08A", "spark": 1.0 }, "cuarzo": { "col": "#E9F4F6", "glass": true }, "zafiro": { "col": "#5F8FFF", "glass": true },
	"diamante": { "col": "#F4FAFF", "glass": true }, "pared": { "col": "#A79C8E", "dust": true }, "pluma": { "col": "#7B6248", "soft": true },
	"pelo": { "col": "#5B4636", "soft": true }, "sangre": { "col": "#2E0707", "dust": true } }

var _pool: Array = []
var _next := 0
var _holes: Array = []
var _hole_n := 0
var _tr: Array = []
var _tr_n := 0
var tink := Callable()  # (punto): el casquillo al tocar el suelo
var _arcs: Array = []
var _arc_n := 0
var _shells: Array = []
var _shell_n := 0
var _discs: Array = []
var _disc_n := 0
var _flash: OmniLight3D
var _flash_q: MeshInstance3D
var _flash_t := 0.0
var _boom: OmniLight3D
var _boom_q: MeshInstance3D
var _boom_t := 0.0
var _mats := {}
var _meshes := {}


func _ready() -> void:
	for i in POOL:
		var c := CPUParticles3D.new()
		c.one_shot = true
		c.emitting = false
		c.explosiveness = 0.95
		c.local_coords = false
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		_pool.append(c)
	var hole := StandardMaterial3D.new()
	hole.albedo_texture = _dot(Color(0.03, 0.025, 0.02, 1), 0.35)
	hole.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hole.roughness = 1.0
	for i in HOLES:
		var q := QuadMesh.new()
		q.size = Vector2(0.055, 0.055)
		q.material = hole
		var m := MeshInstance3D.new()
		m.mesh = q
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_holes.append(m)
	for i in TRACERS:
		var b := BoxMesh.new()
		b.size = Vector3(0.012, 0.012, 1.0)
		var m := MeshInstance3D.new()
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mt.albedo_color = Color(1.0, 0.8, 0.45)
		b.material = mt
		m.mesh = b
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_tr.append([m, 0.0, mt])
	for i in ARCS:
		var m := MeshInstance3D.new()
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = mt
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_arcs.append([m, 0.0])
	for i in DISCS:
		var m := MeshInstance3D.new()
		m.mesh = Gun.disc_mesh()
		m.visible = false
		add_child(m)
		_discs.append({ "n": m, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 0.0, "s": 1.0 })
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#d0a24c")
	brass.metallic = 0.9
	brass.roughness = 0.28
	var case_m := CylinderMesh.new()
	case_m.top_radius = 0.0045
	case_m.bottom_radius = 0.005
	case_m.height = 0.026
	case_m.radial_segments = 8
	case_m.rings = 1
	case_m.material = brass
	for i in SHELLS:
		var m := MeshInstance3D.new()
		m.mesh = case_m
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_shells.append({ "n": m, "p": Vector3.ZERO, "v": Vector3.ZERO, "t": 0.0, "floor": 0.0, "hits": 0 })
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.75, 0.42)
	_flash.omni_range = 7.0
	_flash.light_energy = 0.0
	add_child(_flash)
	_flash_q = _glow(0.34, Color(1.0, 0.8, 0.5))
	_boom = OmniLight3D.new()
	_boom.light_color = Color(1.0, 0.62, 0.3)
	_boom.omni_range = 14.0
	_boom.light_energy = 0.0
	add_child(_boom)
	_boom_q = _glow(4.2, Color(1.0, 0.6, 0.25))


func _dot(c: Color, hard: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, hard, 1.0])
	g.colors = PackedColorArray([c, Color(c, c.a * 0.8), Color(c, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func _glow(size: float, c: Color) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = _dot(c, 0.16)
	m.no_depth_test = false
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _mat(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var d: Dictionary = DEBRIS[kind]
	var c := Color(String(d.col))
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if d.has("spark"):
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 3.0 * float(d.spark)
		m.metallic = 0.4
	if d.has("glass"):
		m.roughness = 0.08
		m.metallic = 0.3
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.25
	if d.has("dust"):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		m.albedo_texture = _dot(Color(1, 1, 1, 0.34), 0.08)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
	_mats[kind] = m
	return m


func _mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var d: Dictionary = DEBRIS[kind]
	var out: Mesh
	if d.has("dust"):
		var q := QuadMesh.new()
		q.size = Vector2(0.3, 0.3)
		out = q
	elif d.has("long"):
		var b := PrismMesh.new()
		b.size = Vector3(0.009, 0.05, 0.005)
		out = b
	elif d.has("soft"):
		var b := PrismMesh.new()
		b.size = Vector3(0.02, 0.06, 0.002)
		out = b
	elif d.has("spark"):
		var b := BoxMesh.new()
		b.size = Vector3(0.005, 0.045, 0.005)
		out = b
	else:
		var b := PrismMesh.new()
		b.size = Vector3(0.022, 0.026, 0.01)
		out = b
	out.surface_set_material(0, _mat(kind))
	_meshes[kind] = out
	return out


## Una salpicadura de kind en p hacia n. k: cantidad y fuerza (0-1).
func burst(kind: String, p: Vector3, n: Vector3, k := 0.5) -> void:
	var d: Dictionary = DEBRIS[kind]
	var c: CPUParticles3D = _pool[_next]
	_next = (_next + 1) % POOL
	c.emitting = false
	c.mesh = _mesh(kind)
	c.position = p
	c.direction = n
	c.amount = maxi(int(lerpf(4.0, 26.0, k)), 2)
	var soft := d.has("soft")
	var dust := d.has("dust")
	c.spread = 75.0 if soft else (55.0 if not dust else 40.0)
	c.lifetime = 1.3 if soft else (0.6 if dust else (0.35 if d.has("spark") else 0.95))
	c.initial_velocity_min = (0.5 if soft or dust else 1.2) * (0.6 + k)
	c.initial_velocity_max = (1.8 if soft or dust else 4.6) * (0.6 + k)
	c.gravity = Vector3(0, -1.1 if soft else (-0.4 if dust else -9.8), 0)
	c.damping_min = 1.5 if soft or dust else 0.0
	c.damping_max = 2.5 if soft or dust else 0.2
	c.angle_min = -180.0
	c.angle_max = 180.0
	c.angular_velocity_min = -500.0 if not dust else -40.0
	c.angular_velocity_max = 500.0 if not dust else 40.0
	c.particle_flag_rotate_y = not dust
	c.scale_amount_min = 0.6
	c.scale_amount_max = lerpf(1.0, 1.5, k)
	c.color = Color(1, 1, 1, 0.5) if dust else Color.WHITE
	c.restart()
	c.emitting = true


func shot(muzzle: Vector3, to: Vector3) -> void:
	_flash_t = 0.055
	_flash.position = muzzle
	_flash_q.position = muzzle
	_flash_q.scale = Vector3.ONE * randf_range(0.7, 1.25)
	tracer(muzzle, to)


func tracer(from: Vector3, to: Vector3) -> void:
	var d := to - from
	if d.length() < 2.0:
		return
	var t: Array = _tr[_tr_n]
	_tr_n = (_tr_n + 1) % TRACERS
	var m: MeshInstance3D = t[0]
	var len := minf(d.length() * 0.6, 6.0)
	m.position = from + d * randf_range(0.35, 0.6)
	m.basis = Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, len))
	m.visible = true
	t[1] = 0.05


## Un arco eléctrico: una línea quebrada que dura un parpadeo.
func arc(from: Vector3, to: Vector3, c := Color(0.6, 0.75, 1.0)) -> void:
	var m: MeshInstance3D = _arcs[_arc_n][0]
	_arcs[_arc_n][1] = 0.16
	_arc_n = (_arc_n + 1) % ARCS
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := (to - from).cross(Vector3.UP).normalized()
	var a := from
	for i in range(1, 8):
		var b := from.lerp(to, float(i) / 7.0) + (Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.14 if i < 7 else Vector3.ZERO)
		for w: Vector3 in [side * 0.012, Vector3.UP * 0.012]:
			for q: Vector3 in [a - w, a + w, b + w, a - w, b + w, b - w]:
				im.surface_add_vertex(q)
		a = b
	im.surface_end()
	m.mesh = im
	(m.material_override as StandardMaterial3D).albedo_color = c
	m.visible = true


## Un disco de corte que cruza el aire y se queda clavado.
func disc(from: Vector3, to: Vector3) -> void:
	var q: Dictionary = _discs[_disc_n]
	_disc_n = (_disc_n + 1) % DISCS
	q.from = from
	q.to = to
	q.t = 0.0
	q.s = maxf(from.distance_to(to) / 55.0, 0.03)
	var n: MeshInstance3D = q.n
	n.visible = true
	n.position = from


func _discs_step(dt: float) -> void:
	for q: Dictionary in _discs:
		var n: MeshInstance3D = q.n
		if not n.visible:
			continue
		q.t = float(q.t) + dt
		var k := minf(float(q.t) / float(q.s), 1.0)
		n.position = (q.from as Vector3).lerp(q.to, k)
		if k < 1.0:
			n.rotate_y(dt * 70.0)
		n.visible = float(q.t) < 5.0


## Un casquillo que sale por la ventana del arma y rebota.
func shell(p: Vector3, v: Vector3, big := false) -> void:
	var q: Dictionary = _shells[_shell_n]
	_shell_n = (_shell_n + 1) % SHELLS
	q.p = p
	q.v = v
	q.t = 2.4
	q.floor = p.y - 1.45
	q.hits = 0
	(q.n as MeshInstance3D).scale = Vector3.ONE * (1.7 if big else 1.0)
	(q.n as MeshInstance3D).visible = true


func _shells_step(dt: float) -> void:
	for q: Dictionary in _shells:
		if float(q.t) <= 0.0:
			continue
		q.t = float(q.t) - dt
		var n: MeshInstance3D = q.n
		if int(q.hits) < 3:
			q.v = (q.v as Vector3) + Vector3(0, -9.8, 0) * dt
			q.p = (q.p as Vector3) + (q.v as Vector3) * dt
			n.rotate_x(dt * 19.0)
			n.rotate_z(dt * 11.0)
			if (q.p as Vector3).y < float(q.floor) + 0.01:
				q.p = Vector3(q.p.x, float(q.floor) + 0.01, q.p.z)
				q.v = Vector3(q.v.x * 0.45, absf(q.v.y) * 0.32, q.v.z * 0.45)
				q.hits = int(q.hits) + 1
				if int(q.hits) == 1 and tink.is_valid():
					tink.call(q.p)
		n.position = q.p
		if float(q.t) <= 0.0:
			n.visible = false


func hole(p: Vector3, n: Vector3) -> void:
	var m: MeshInstance3D = _holes[_hole_n]
	_hole_n = (_hole_n + 1) % HOLES
	m.position = p + n * 0.004
	m.basis = Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT)
	m.visible = true


func boom(p: Vector3) -> void:
	_boom_t = 0.4
	_boom.position = p + Vector3(0, 0.5, 0)
	_boom_q.position = p + Vector3(0, 0.4, 0)
	burst("inox", p + Vector3(0, 0.2, 0), Vector3.UP, 1.0)
	burst("pared", p + Vector3(0, 0.2, 0), Vector3.UP, 1.0)
	burst("pared", p + Vector3(0, 0.4, 0), Vector3(0.4, 0.8, 0.2).normalized(), 1.0)


func _process(dt: float) -> void:
	_flash_t = maxf(_flash_t - dt, 0.0)
	_flash.light_energy = 3.2 * _flash_t / 0.055
	_flash_q.visible = _flash_t > 0.0
	_boom_t = maxf(_boom_t - dt, 0.0)
	_boom.light_energy = 9.0 * _boom_t / 0.4
	_boom_q.visible = _boom_t > 0.0
	_boom_q.scale = Vector3.ONE * (0.3 + 1.0 * (1.0 - _boom_t / 0.4)) if _boom_t > 0.0 else Vector3.ONE * 0.01
	_shells_step(dt)
	_discs_step(dt)
	for q: Array in _arcs:
		if float(q[1]) > 0.0:
			q[1] = float(q[1]) - dt
			(q[0] as MeshInstance3D).visible = float(q[1]) > 0.0
	for t: Array in _tr:
		if float(t[1]) > 0.0:
			t[1] = float(t[1]) - dt
			(t[2] as StandardMaterial3D).albedo_color.a = 1.0
			if float(t[1]) <= 0.0:
				(t[0] as MeshInstance3D).visible = false
