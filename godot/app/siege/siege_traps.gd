## Modo asedio · las tres trampas, dibujadas en su puerta: los discos que salen del suelo, los arcos y el vapor. Lee
## siege_extra.gd y no decide nada.
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Extra = preload("res://core/siege/siege_extra.gd")
const Build = preload("res://app/siege/siege_build.gd")
const Props = preload("res://app/siege/siege_props.gd")
const Fit = preload("res://app/siege/siege_fittings.gd")

var _t := {}  # id → { n, up, light, snd, … }
var _clock := 0.0
var _arc_t := 0.0


## where: id → el nodo de su planta; stream: nombre → AudioStream.
func build(where: Callable, stream: Callable) -> void:
	for id: String in D.TRAPS:
		var d := Extra.door_of(id)
		var n := Node3D.new()
		n.position = d.p
		n.rotation.y = PI * 0.5 if d.axis == "x" else 0.0  # x local, a lo ancho de la puerta
		(where.call(M.floor_of((d.p as Vector3).y)) as Node3D).add_child(n)
		var v := { "n": n, "up": 0.0 }
		match id:
			"discos":
				_discs(n, v)
			"descarga":
				_arcs(n, v)
			"vapor":
				_steam(n, v)
		var l := OmniLight3D.new()
		l.position = Vector3(0, 0.9 if id != "descarga" else 1.2, 0)
		l.light_color = { "discos": Color(1.0, 0.7, 0.35), "descarga": Color(0.55, 0.7, 1.0), "vapor": Color(1.0, 0.9, 0.8) }[id]
		l.omni_range = 5.0
		l.light_energy = 0.0
		n.add_child(l)
		v.light = l
		var a := AudioStreamPlayer3D.new()
		a.stream = stream.call(id)
		a.unit_size = 4.0
		a.max_distance = 26.0
		n.add_child(a)
		v.snd = a
		_t[id] = v


func _discs(n: Node3D, v: Dictionary) -> void:
	var iron := Build.mat("oxido", Color(0.5, 0.5, 0.52), 1.0, 0.5)
	Props._box(n, Vector3(M.DOOR_W, 0.012, 0.42), Vector3(0, 0.006, 0), iron)
	var shaft := Node3D.new()
	n.add_child(shaft)
	Props._put(shaft, Build.bake("eje_discos", func() -> Node3D:
		var r := Node3D.new()
		var steel := Fit.paint(Color("#b9bec5"), 0.9, 0.3)
		Props._cyl(r, 0.022, M.DOOR_W - 0.06, Vector3.ZERO, steel, Vector3(0, 0, PI * 0.5))
		for i in 6:
			var x := -0.7 + 0.28 * float(i)
			Props._cyl(r, 0.23, 0.006, Vector3(x, 0, 0), Fit.paint(Color("#3a3632"), 0.1, 0.85), Vector3(0, 0, PI * 0.5))
			Props._cyl(r, 0.075, 0.009, Vector3(x, 0, 0), Fit.paint(Color("#b5482f"), 0.0, 0.6), Vector3(0, 0, PI * 0.5))
			Props._cyl(r, 0.034, 0.03, Vector3(x, 0, 0), steel, Vector3(0, 0, PI * 0.5))
			for k in 6:  # dientes, para que se vea girar
				var a := TAU * float(k) / 6.0
				Props._box(r, Vector3(0.012, 0.05, 0.02), Vector3(x, cos(a) * 0.23, sin(a) * 0.23), steel).rotation.x = a
		return r, 1.0, false)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.shaft = shaft
	shaft.position.y = -0.2
	shaft.visible = false
	v.fx = _spray(n, Color(1.0, 0.72, 0.3), 24, Vector2(0.006, 0.05), 5.0, -7.0, 0.35, 2.5)


func _arcs(n: Node3D, v: Dictionary) -> void:
	var cu := Fit.paint(Color("#b8693a"), 0.9, 0.35)
	for s in [-1.0, 1.0]:
		Props._box(n, Vector3(0.1, 2.0, 0.14), Vector3(0.82 * s, 1.0, 0.24), Build.mat("oxido", Color(0.4, 0.42, 0.46), 1.0, 0.5))
		for k in 5:
			Props._cyl(n, 0.05, 0.11, Vector3(0.76 * s, 0.3 + 0.4 * float(k), 0.24), cu, Vector3(0, 0, PI * 0.5))
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	mi.material_override = Fit.paint(Color(0.7, 0.82, 1.0), 0.0, 1.0, 4.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	v.arc = mi


func _steam(n: Node3D, v: Dictionary) -> void:
	var iron := Build.mat("oxido", Color(0.62, 0.5, 0.44), 1.2, 0.5)
	for s in [-1.0, 1.0]:
		for y in [0.35, 1.1]:
			Props._cyl(n, 0.05, 0.22, Vector3(0.8 * s, y, 0.0), iron, Vector3(0, 0, PI * 0.5 + 0.3 * s))
			Props._cyl(n, 0.075, 0.05, Vector3(0.7 * s, y + 0.03, 0.0), iron, Vector3(0, 0, PI * 0.5 + 0.3 * s))
	var c := _spray(n, Color(0.85, 0.88, 0.9, 0.2), 46, Vector2(0.75, 0.75), 1.6, 0.9, 0.9, 0.0)
	var m := (c.mesh as QuadMesh).material as StandardMaterial3D
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = tx
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	v.fx = c


## Un chorro continuo: chispas o vapor.
func _spray(n: Node3D, col: Color, amount: int, size: Vector2, speed: float, gravity: float, life: float, glow: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	q.material = m
	c.mesh = q
	c.amount = amount
	c.lifetime = life
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(0.75, 0.25, 0.05)
	c.direction = Vector3(0, 1, 0)
	c.spread = 60.0
	c.initial_velocity_min = speed * 0.4
	c.initial_velocity_max = speed
	c.gravity = Vector3(0, gravity, 0)
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.5
	c.position.y = 0.35
	c.emitting = false
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(c)
	return c


func sync(dt: float, extra: Extra) -> void:
	_clock += dt
	_arc_t -= dt
	for id: String in _t:
		var v: Dictionary = _t[id]
		var on := extra.running(id)
		v.up = move_toward(float(v.up), 1.0 if on else 0.0, dt * 2.5)
		var up: float = v.up
		var snd: AudioStreamPlayer3D = v.snd
		if on and not snd.playing:
			snd.play()
		elif not on and up <= 0.0 and snd.playing:
			snd.stop()
		snd.volume_db = lerpf(-30.0, -3.0, up)
		snd.pitch_scale = lerpf(0.55, 1.0, up)
		var l: OmniLight3D = v.light
		l.light_energy = up * (0.9 + 0.3 * sin(_clock * 37.0)) * (1.0 if id != "vapor" else 0.35)
		if v.has("fx"):
			(v.fx as CPUParticles3D).emitting = on
		if id == "discos":
			var s: Node3D = v.shaft
			s.visible = up > 0.0
			s.position.y = lerpf(-0.24, 0.12, smoothstep(0.0, 1.0, up))
			s.rotation.x += dt * 55.0 * up
		elif id == "descarga" and (_arc_t <= 0.0 or not on):
			_zap((v.arc as MeshInstance3D).mesh, on)
	if _arc_t <= 0.0:
		_arc_t = 0.05


## Tres arcos quebrados de jamba a jamba, distintos cada vez.
func _zap(m: ImmediateMesh, on: bool) -> void:
	m.clear_surfaces()
	if not on:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var y0 := 0.3 + 0.4 * float(randi() % 5)
		var y1 := 0.3 + 0.4 * float(randi() % 5)
		var last := Vector3(-0.72, y0, 0.24)
		for k in range(1, 11):
			var u := float(k) / 10.0
			var j := sin(PI * u) * 0.13
			var p := Vector3(lerpf(-0.72, 0.72, u), lerpf(y0, y1, u) + randf_range(-j, j), 0.24 + randf_range(-j, j))
			var w := Vector3(0, 0.009, 0.009)
			for q: Vector3 in [last - w, p + w, p - w, last - w, last + w, p + w]:
				m.surface_set_normal(Vector3.BACK)
				m.surface_add_vertex(q)
			last = p
	m.surface_end()


func stop() -> void:
	for id: String in _t:
		(_t[id].snd as AudioStreamPlayer3D).stop()
