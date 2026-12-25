## Modo asedio · los muebles dibujados aquí con cajas y cilindros (los demás están en siege_props.gd): taquillas, jaulas,
## tanques, depósito, coche… Cada uno queda en una sola malla, con una superficie por material.
extends RefCounted

const Build = preload("res://app/siege/siege_build.gd")
const Props = preload("res://app/siege/siege_props.gd")
const D = preload("res://core/siege/siege_data.gd")
const CarModel = preload("res://app/lab/car3d/car_model.gd")
const Mr13b = preload("res://app/taller/sharpen3d/machine_mr13b.gd")

## Alto de lo que estorba (m), para la colisión.
const TALL := { "mostrador": 1.1, "taquillas": 1.9, "sacos": 0.75, "afiladoras": 1.05, "lingotes": 0.8, "archivador": 1.35, "escritorio": 0.8, "camilla": 0.95,
	"tanques": 2.1, "consola": 1.3, "jaula": 1.6, "vitrina": 1.5, "perchas": 1.3, "nido": 0.35, "deposito": 3.4, "chimenea": 2.8, "climatizador": 1.15,
	"antena": 3.0, "coche": 1.35, "contenedor": 2.6, "palets": 0.95 }

static var _mats := {}


## Un material liso. glow: lo que brilla.
static func paint(c: Color, metal := 0.0, rough := 0.6, glow := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [c.to_html(), metal, rough, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = metal
		m.roughness = rough
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]


static func has(m: String) -> bool:
	return TALL.has(m)


static func make(m: String, quality: int) -> Node3D:
	var n := Node3D.new()
	n.name = m
	if m == "coche":
		_car(n, quality)
		return n
	Props._put(n, Build.bake("hecho_" + m, func() -> Node3D:
		var r := Node3D.new()
		Callable(preload("res://app/siege/siege_fittings.gd"), "_" + m).call(r)
		return r, 1.0, false))
	return n


static func clear_cache() -> void:
	_mats.clear()


static func _b(n: Node3D, size: Vector3, p: Vector3, m: Material, rot := Vector3.ZERO) -> void:
	Props._box(n, size, p, m).rotation = rot


static func _c(n: Node3D, r: float, h: float, p: Vector3, m: Material, tip := Vector3.ZERO) -> void:
	Props._cyl(n, r, h, p, m, tip)


static func _ball(n: Node3D, r: Vector3, p: Vector3, m: Material, yaw := 0.0) -> void:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 14
	s.rings = 7
	s.material = m
	var mi := Props._put(n, s, p)
	mi.rotation.y = yaw
	mi.scale = r * 2.0


static func _mostrador(n: Node3D) -> void:
	var wood := Build.mat("roble", Color(0.62, 0.5, 0.42), 0.8)
	_b(n, Vector3(2.2, 0.98, 0.6), Vector3(0, 0.49, 0), wood)
	_b(n, Vector3(2.32, 0.06, 0.74), Vector3(0, 1.01, 0.0), Build.mat("roble", Color(0.42, 0.33, 0.28), 0.8))
	for i in 4:
		_b(n, Vector3(0.42, 0.66, 0.03), Vector3(-0.81 + 0.54 * float(i), 0.5, 0.31), Build.mat("roble", Color(0.5, 0.4, 0.34), 1.2))
	# timbre, libro de visitas y bandeja
	_ball(n, Vector3(0.05, 0.035, 0.05), Vector3(0.55, 1.05, 0.1), paint(Color("#c9a44a"), 0.9, 0.25))
	_b(n, Vector3(0.42, 0.03, 0.3), Vector3(-0.35, 1.055, 0.05), paint(Color("#d8d0bc")), Vector3(0, 0.2, 0))
	_b(n, Vector3(0.44, 0.015, 0.32), Vector3(-0.35, 1.045, 0.05), paint(Color("#5c2a24")), Vector3(0, 0.2, 0))


static func _taquillas(n: Node3D) -> void:
	var g := Build.mat("oxido", Color(0.46, 0.58, 0.55), 0.8, 0.35)
	var dark := paint(Color("#11151a"), 0.2, 0.8)
	for i in 3:
		var x := -0.5 + 0.5 * float(i)
		var open := i == 1
		_b(n, Vector3(0.48, 1.85, 0.03), Vector3(x, 0.925, -0.22), g)
		for s in [-1.0, 1.0]:
			_b(n, Vector3(0.02, 1.85, 0.48), Vector3(x + 0.235 * s, 0.925, 0.0), g)
		_b(n, Vector3(0.48, 0.03, 0.48), Vector3(x, 1.84, 0), g)
		_b(n, Vector3(0.48, 0.08, 0.48), Vector3(x, 0.04, 0), g)
		if open:
			_b(n, Vector3(0.44, 0.02, 0.42), Vector3(x, 1.45, 0), g)
			_b(n, Vector3(0.02, 1.72, 0.45), Vector3(x + 0.25, 0.95, 0.42), g, Vector3(0, 0.35, 0))
			_b(n, Vector3(0.24, 0.75, 0.05), Vector3(x, 0.98, -0.06), Build.mat("yeso", Color(0.24, 0.3, 0.42), 2.0))
			_ball(n, Vector3(0.13, 0.09, 0.15), Vector3(x, 1.53, 0), paint(Color("#d8a21c"), 0.0, 0.35))
		else:
			_b(n, Vector3(0.44, 1.72, 0.02), Vector3(x, 0.95, 0.235), g)
			_b(n, Vector3(0.02, 0.14, 0.03), Vector3(x + 0.16, 0.95, 0.26), paint(Color("#a9adb2"), 0.9, 0.3))
			for k in 4:
				_b(n, Vector3(0.2, 0.012, 0.005), Vector3(x, 1.58 + 0.04 * float(k), 0.247), dark)


static func _sacos(n: Node3D) -> void:
	var m := Build.mat("yeso", Color(0.55, 0.47, 0.32), 2.4)
	for row in 3:
		for i in 4 - row % 2:
			var x := -0.68 + 0.45 * float(i) + (0.22 if row % 2 == 1 else 0.0)
			_ball(n, Vector3(0.27, 0.135, 0.19), Vector3(x, 0.11 + 0.21 * float(row), 0.03 * sin(float(i * 3 + row))), m, 0.12 * sin(float(i * 5 + row * 2)))


static func _afiladoras(n: Node3D) -> void:
	Props._put(n, Props.glb("mesa", 0.92))
	# la afilabrocas del laboratorio de afilado, sin pinzas de recambio
	var r := Node3D.new()
	r.position = Vector3(-0.42, 0.73, 0.05)
	r.scale = Vector3.ONE * 1.15
	n.add_child(r)
	var m13 := { "paint": paint(Mr13b.YELLOW, 0.05, 0.4), "black": paint(Mr13b.BLACK, 0.25, 0.5), "rubber": paint(Color("#101113"), 0.0, 0.85),
		"chrome": paint(Color("#D9DDE2"), 1.0, 0.18), "steel": paint(Color("#B9BEC5"), 1.0, 0.3), "hole": paint(Color("#050506"), 0.0, 0.95) }
	Mr13b._build_body(r, m13)
	Mr13b._build_tower(r, m13)
	Mr13b._build_head(r, m13)
	for l in r.find_children("*", "Label3D", true, false):
		l.free()
	# esmeriladora de dos muelas
	var iron := paint(Color("#2c4a3e"), 0.3, 0.45)
	var c := Vector3(0.42, 0.98, 0.0)
	_c(n, 0.09, 0.26, c, iron, Vector3(0, 0, PI * 0.5))
	_b(n, Vector3(0.16, 0.18, 0.2), Vector3(c.x, 0.82, 0), iron)
	for s in [-1.0, 1.0]:
		_c(n, 0.1, 0.03, c + Vector3(0.2 * s, 0, 0), Build.mat("hormigon", Color(0.62, 0.62, 0.66) if s < 0.0 else Color(0.45, 0.66, 0.5), 3.0), Vector3(0, 0, PI * 0.5))
		_c(n, 0.016, 0.06, c + Vector3(0.215 * s, 0, 0), paint(Color("#b9bec5"), 1.0, 0.3), Vector3(0, 0, PI * 0.5))
		_b(n, Vector3(0.05, 0.012, 0.06), c + Vector3(0.2 * s, -0.01, 0.13), paint(Color("#b9bec5"), 1.0, 0.3))
		_b(n, Vector3(0.06, 0.09, 0.004), c + Vector3(0.2 * s, 0.13, 0.12), paint(Color(0.8, 0.9, 1.0, 0.3), 0.0, 0.05), Vector3(-0.5, 0, 0))


static func _palets(n: Node3D) -> void:
	for k in 5:
		_pallet(n, Vector3(0.03 * sin(float(k) * 2.0), 0.15 * float(k), 0), 0.08 * sin(float(k) * 3.0))
	Props._put(n, Props.glb("caja_vieja", 1.1), Vector3(0.1, 0.75, 0.05), 25.0)


static func _pallet(n: Node3D, p: Vector3, yaw: float) -> void:
	var m := Build.mat("pino", Color(0.62, 0.52, 0.42), 1.0)
	var r := Node3D.new()
	r.position = p
	r.rotation.y = yaw
	n.add_child(r)
	for i in 6:
		_b(r, Vector3(1.2, 0.02, 0.13), Vector3(0, 0.135, -0.42 + 0.168 * float(i)), m)
	for i in 3:
		_b(r, Vector3(0.09, 0.1, 0.96), Vector3(-0.5 + 0.5 * float(i), 0.075, 0), m)
		_b(r, Vector3(1.2, 0.02, 0.1), Vector3(0, 0.012, -0.42 + 0.42 * float(i)), m)


## Lingotes de los materiales de las garras, apilados por colores.
static func _lingotes(n: Node3D) -> void:
	_pallet(n, Vector3.ZERO, 0.0)
	for t in range(1, 6):
		var c := Color(String(D.TIERS[t].col)).darkened(0.25)
		var m := paint(c, 0.85, 0.35)
		for k in 6:
			var x := -0.46 + 0.23 * float(t - 1)
			_b(n, Vector3(0.09, 0.075, 0.38), Vector3(x + (0.048 if k % 2 else -0.048), 0.185 + 0.08 * float(k / 2), 0.02 * sin(float(k + t))), m, Vector3(0, 0.03 * sin(float(k * 7 + t)), 0))
	_b(n, Vector3(1.0, 0.012, 0.03), Vector3(0, 0.4, 0.1), paint(Color("#1f2226"), 0.3, 0.6))


static func _archivador(n: Node3D) -> void:
	for i in 2:
		var x := -0.26 + 0.52 * float(i)
		var m := Build.mat("oxido", Color(0.5, 0.52, 0.46) if i == 0 else Color(0.42, 0.44, 0.48), 1.0, 0.3)
		_b(n, Vector3(0.5, 1.32, 0.56), Vector3(x, 0.66, 0), m)
		for k in 4:
			var out := 0.2 if i == 0 and k == 2 else 0.0
			_b(n, Vector3(0.45, 0.29, 0.03 + out), Vector3(x, 0.18 + 0.32 * float(k), 0.29 + out * 0.5), m)
			_b(n, Vector3(0.14, 0.02, 0.03), Vector3(x, 0.24 + 0.32 * float(k), 0.32 + out), paint(Color("#a9adb2"), 0.9, 0.3))
			if out > 0.0:
				_b(n, Vector3(0.4, 0.1, 0.16), Vector3(x, 0.32 + 0.32 * float(k), 0.38), paint(Color("#cfc6ae")))


static func _escritorio(n: Node3D) -> void:
	var wood := Build.mat("roble", Color(0.55, 0.44, 0.36), 0.9)
	_b(n, Vector3(1.9, 0.05, 0.9), Vector3(0, 0.75, 0), wood)
	for s in [-1.0, 1.0]:
		_b(n, Vector3(0.45, 0.72, 0.8), Vector3(0.7 * s, 0.36, 0), wood)
		for k in 3:
			_b(n, Vector3(0.38, 0.19, 0.02), Vector3(0.7 * s, 0.14 + 0.23 * float(k), 0.41), Build.mat("roble", Color(0.42, 0.33, 0.27), 1.4))
	_b(n, Vector3(0.95, 0.5, 0.03), Vector3(0, 0.48, -0.38), wood)
	# flexo encendido, papeles, máquina de escribir y silla
	var brass := paint(Color("#a98b45"), 0.8, 0.35)
	_c(n, 0.08, 0.02, Vector3(0.6, 0.785, -0.2), brass)
	_c(n, 0.01, 0.34, Vector3(0.6, 0.94, -0.2), brass)
	_c(n, 0.075, 0.24, Vector3(0.6, 1.12, -0.14), paint(Color("#1d5b3c"), 0.0, 0.2, 0.35), Vector3(0, 0, PI * 0.5))
	for i in 5:
		_b(n, Vector3(0.21, 0.004, 0.3), Vector3(-0.5 + 0.06 * float(i), 0.778 + 0.004 * float(i), 0.12 + 0.03 * sin(float(i) * 5.0)), paint(Color("#cfc6ae")), Vector3(0, float(i) * 0.7, 0))
	var black := paint(Color("#17181b"), 0.4, 0.4)
	_b(n, Vector3(0.36, 0.1, 0.3), Vector3(0.05, 0.83, 0.05), black)
	_c(n, 0.03, 0.4, Vector3(0.05, 0.92, -0.05), black, Vector3(0, 0, PI * 0.5))
	_b(n, Vector3(0.21, 0.2, 0.003), Vector3(0.05, 1.0, -0.06), paint(Color("#d9d2bf")), Vector3(-0.2, 0, 0))
	Props._put(n, Props.glb("silla"), Vector3(-0.1, 0.0, 0.86), 165.0)


static func _camilla(n: Node3D) -> void:
	var steel := paint(Color("#b3b9bf"), 0.85, 0.32)
	_b(n, Vector3(2.0, 0.05, 0.75), Vector3(0, 0.88, 0), steel)
	_b(n, Vector3(1.9, 0.05, 0.65), Vector3(0, 0.93, 0), Build.mat("yeso", Color(0.38, 0.5, 0.46), 1.2))
	_c(n, 0.12, 0.85, Vector3(0, 0.44, 0), steel)
	_b(n, Vector3(1.1, 0.05, 0.6), Vector3(0, 0.025, 0), steel)
	for x in [-0.6, 0.0, 0.6]:  # correas
		_b(n, Vector3(0.07, 0.02, 0.8), Vector3(x, 0.965, 0), paint(Color("#4a2d1c"), 0.0, 0.8))
		_b(n, Vector3(0.09, 0.03, 0.06), Vector3(x, 0.975, 0.18), paint(Color("#c9a44a"), 0.9, 0.3))
	# lámpara de quirófano
	_c(n, 0.02, 1.2, Vector3(0.2, 2.6, 0), steel)
	_c(n, 0.36, 0.09, Vector3(0.2, 1.98, 0), steel)
	for k in 6:
		var a := TAU * float(k) / 6.0
		_c(n, 0.07, 0.02, Vector3(0.2 + cos(a) * 0.22, 1.93, sin(a) * 0.22), paint(Color("#f4f7ff"), 0.0, 0.3, 2.4))
	# bandeja con fundas de garra a medio hacer: lingote, molde y lima
	_c(n, 0.015, 0.9, Vector3(1.25, 0.45, 0.35), steel)
	_b(n, Vector3(0.45, 0.02, 0.3), Vector3(1.25, 0.91, 0.35), steel)
	_b(n, Vector3(0.12, 0.05, 0.05), Vector3(1.16, 0.945, 0.33), paint(Color("#c7cdd6"), 0.9, 0.3), Vector3(0, 0.4, 0))
	_b(n, Vector3(0.24, 0.012, 0.025), Vector3(1.3, 0.93, 0.42), paint(Color("#6a6e74"), 0.7, 0.5), Vector3(0, -0.3, 0))


static func _tanques(n: Node3D) -> void:
	var base := Build.mat("oxido", Color(0.5, 0.52, 0.55), 1.0, 0.5)
	for i in 3:
		var x := -0.88 + 0.88 * float(i)
		var c: Color = [Color("#58e0b5"), Color("#b98bff"), Color("#8fd0ff")][i]
		_c(n, 0.37, 0.4, Vector3(x, 0.2, 0), base)
		_c(n, 0.37, 0.18, Vector3(x, 1.95, 0), base)
		_c(n, 0.3, 1.45, Vector3(x, 1.12, 0), paint(Color(c, 0.35), 0.0, 0.1, 0.7))
		_c(n, 0.33, 1.47, Vector3(x, 1.12, 0), paint(Color(0.8, 0.95, 1.0, 0.13), 0.0, 0.04))
		for k in 7:  # burbujas
			_ball(n, Vector3.ONE * (0.012 + 0.008 * float(k % 3)), Vector3(x + 0.16 * sin(float(k * 5 + i)), 0.55 + 0.17 * float(k), 0.16 * cos(float(k * 3))), paint(c.lightened(0.6), 0.0, 0.1, 1.5))
		_c(n, 0.03, 0.75, Vector3(x, 2.4, 0), base)


static func _consola(n: Node3D) -> void:
	var g := Build.mat("oxido", Color(0.42, 0.47, 0.5), 1.2, 0.4)
	_b(n, Vector3(2.4, 0.78, 0.6), Vector3(0, 0.39, -0.05), g)
	_b(n, Vector3(2.4, 0.04, 0.5), Vector3(0, 0.83, 0.08), g, Vector3(0.28, 0, 0))
	_b(n, Vector3(2.4, 0.62, 0.16), Vector3(0, 1.1, -0.26), g)
	for i in 3:
		var x := -0.78 + 0.78 * float(i)
		var c: Color = [Color("#58e0b5"), Color("#ffb84a"), Color("#58e0b5")][i]
		_b(n, Vector3(0.62, 0.42, 0.02), Vector3(x, 1.12, -0.175), paint(Color("#04100c"), 0.0, 0.15))
		# la curva de dureza de la pantalla
		var last := Vector3(x - 0.27, 0.98, -0.16)
		for k in range(1, 13):
			var u := float(k) / 12.0
			var y := 0.98 + 0.27 * (u * u if i == 0 else (absf(sin(u * 9.0)) * 0.7 if i == 1 else 1.0 - exp(-u * 4.0)))
			var p := Vector3(x - 0.27 + 0.54 * u, y, -0.16)
			_b(n, Vector3(last.distance_to(p) + 0.006, 0.01, 0.003), (last + p) * 0.5, paint(c, 0.0, 0.5, 2.2), Vector3(0, 0, atan2(p.y - last.y, p.x - last.x)))
			last = p
	for i in 16:
		var on := (i * 7) % 5 < 2
		_c(n, 0.016, 0.025, Vector3(-1.05 + 0.14 * float(i), 0.862 - 0.02 * float(i % 2), 0.05 + 0.07 * float(i % 2)), paint([Color("#e2574c"), Color("#58e0b5"), Color("#e2b33c")][i % 3], 0.0, 0.4, 1.6 if on else 0.0))


static func _jaula(n: Node3D) -> void:
	var m := Build.mat("oxido", Color(0.55, 0.52, 0.5), 1.4, 0.6)
	_b(n, Vector3(1.9, 0.08, 1.5), Vector3(0, 0.04, 0), m)
	_b(n, Vector3(1.9, 0.06, 1.5), Vector3(0, 1.57, 0), m)
	for i in 13:
		var x := -0.92 + 1.84 * float(i) / 12.0
		_c(n, 0.013, 1.5, Vector3(x, 0.8, -0.72), m)
		# por delante, tres barrotes doblados hacia fuera: por ahí se fue
		if i < 5 or i > 7:
			_c(n, 0.013, 1.5, Vector3(x, 0.8, 0.72), m)
		else:
			_c(n, 0.013, 0.62, Vector3(x, 0.37, 0.8 + 0.03 * float(i - 5)), m, Vector3(0.28 + 0.1 * float(i - 5), 0, 0.12 * float(i - 6)))
			_c(n, 0.013, 0.5, Vector3(x, 1.33, 0.78), m, Vector3(-0.3, 0, 0.18 * float(i - 6)))
	for i in range(1, 9):
		var z := -0.72 + 1.44 * float(i) / 9.0
		for s in [-1.0, 1.0]:
			_c(n, 0.013, 1.5, Vector3(0.92 * s, 0.8, z), m)
	_b(n, Vector3(1.6, 0.02, 1.2), Vector3(0, 0.09, 0), Build.mat("pino", Color(0.75, 0.62, 0.32), 3.0))
	_c(n, 0.13, 0.07, Vector3(-0.6, 0.12, 0.4), paint(Color("#8a8f95"), 0.8, 0.4))


## Las siete garras no: los siete materiales, en su peana.
static func _vitrina(n: Node3D) -> void:
	var wood := Build.mat("roble", Color(0.4, 0.32, 0.28), 1.0)
	_b(n, Vector3(1.8, 0.8, 0.6), Vector3(0, 0.4, 0), wood)
	for i in D.TIERS.size():
		var x := -0.72 + 0.24 * float(i)
		var c := Color(String(D.TIERS[i].col))
		_b(n, Vector3(0.15, 0.05, 0.15), Vector3(x, 0.83, 0), paint(Color("#22252a"), 0.0, 0.7))
		var gem := i >= 5
		_b(n, Vector3.ONE * 0.09, Vector3(x, 0.93, 0), paint(c, 0.0 if gem or i == 0 else 0.85, 0.06 if gem else 0.35, 0.5 if gem else 0.0), Vector3(0.6 if gem else 0.0, 0.5, 0.5 if gem else 0.0))
	_b(n, Vector3(1.78, 0.62, 0.58), Vector3(0, 1.11, 0), paint(Color(0.75, 0.9, 1.0, 0.1), 0.0, 0.03))
	for x in [-0.89, 0.89]:
		for z in [-0.29, 0.29]:
			_b(n, Vector3(0.025, 0.64, 0.025), Vector3(x, 1.12, z), paint(Color("#8f7a45"), 0.8, 0.35))
	_b(n, Vector3(1.82, 0.03, 0.62), Vector3(0, 1.43, 0), wood)


static func _perchas(n: Node3D) -> void:
	var wood := Build.mat("pino", Color(0.55, 0.42, 0.3), 1.4)
	for x in [-1.15, 1.15]:
		_b(n, Vector3(0.09, 1.2, 0.09), Vector3(x, 0.6, 0), wood)
		_b(n, Vector3(0.09, 0.07, 0.5), Vector3(x, 0.035, 0), wood)
	_c(n, 0.045, 2.5, Vector3(0, 1.22, 0), wood, Vector3(0, 0, PI * 0.5))
	for i in 5:  # forro de cuero, con las pihuelas colgando
		var x := -0.88 + 0.44 * float(i)
		_c(n, 0.055, 0.24, Vector3(x, 1.22, 0), paint(Color("#6b4426"), 0.0, 0.9), Vector3(0, 0, PI * 0.5))
		_b(n, Vector3(0.012, 0.34, 0.004), Vector3(x + 0.05, 1.02, 0.056), paint(Color("#4a2d1c"), 0.0, 0.9), Vector3(0, 0, 0.12 * sin(float(i) * 4.0)))
		_b(n, Vector3(0.12, 0.004, 0.1), Vector3(x, 0.012, 0.12 * sin(float(i) * 3.0)), paint(Color("#cfcabd"), 0.0, 1.0), Vector3(0, float(i), 0))


static func _nido(n: Node3D) -> void:
	for i in 70:
		var a := float(i) * 2.399
		var r := 0.42 + 0.1 * sin(float(i) * 5.0)
		_c(n, 0.011, 0.5, Vector3(cos(a) * r, 0.06 + 0.0033 * float(i), sin(a) * r), Build.mat("pino", Color(0.62, 0.5, 0.3).darkened(0.25 * float(i % 3)), 3.0), Vector3(PI * 0.5 + 0.2 * sin(float(i)), 0, a))
	for i in 3:
		_ball(n, Vector3(0.05, 0.065, 0.05), Vector3(0.1 * cos(float(i) * 2.1), 0.13, 0.1 * sin(float(i) * 2.1)), paint(Color("#c9a183"), 0.0, 0.6))


static func _deposito(n: Node3D) -> void:
	var iron := Build.mat("oxido", Color(0.6, 0.6, 0.62), 0.9, 0.5)
	for x in [-0.75, 0.75]:
		for z in [-0.75, 0.75]:
			_b(n, Vector3(0.1, 1.1, 0.1), Vector3(x, 0.55, z), iron)
	_b(n, Vector3(1.9, 0.1, 1.9), Vector3(0, 1.12, 0), iron)
	_c(n, 1.05, 2.0, Vector3(0, 2.17, 0), Build.mat("pino", Color(0.42, 0.34, 0.3), 1.0))
	for y in [1.4, 1.9, 2.4, 2.9]:
		_c(n, 1.07, 0.05, Vector3(0, y, 0), iron)
	var roof := CylinderMesh.new()
	roof.top_radius = 0.05
	roof.bottom_radius = 1.2
	roof.height = 0.55
	roof.radial_segments = 18
	roof.material = iron
	Props._put(n, roof, Vector3(0, 3.42, 0))
	_c(n, 0.05, 1.1, Vector3(0.4, 0.55, 0.2), iron)


static func _chimenea(n: Node3D) -> void:
	var br := Build.mat("ladrillo", Color(0.5, 0.42, 0.4), 0.6, 0.0, 0.7)
	_b(n, Vector3(1.05, 2.6, 1.05), Vector3(0, 1.3, 0), br)
	_b(n, Vector3(1.25, 0.16, 1.25), Vector3(0, 2.6, 0), Build.mat("hormigon", Color(0.5, 0.48, 0.46), 0.8))
	for x in [-0.25, 0.25]:
		_c(n, 0.17, 0.5, Vector3(x, 2.9, 0), Build.mat("ladrillo", Color(0.6, 0.4, 0.32), 1.6))


static func _climatizador(n: Node3D) -> void:
	var g := Build.mat("oxido", Color(0.66, 0.7, 0.72), 0.9, 0.35, 0.5, 0.6)
	_b(n, Vector3(1.8, 1.0, 1.2), Vector3(0, 0.56, 0), g)
	for i in 12:
		_b(n, Vector3(1.6, 0.03, 0.03), Vector3(0, 0.2 + 0.065 * float(i), 0.61), paint(Color("#1a1d21"), 0.3, 0.6), Vector3(0.5, 0, 0))
	_c(n, 0.46, 0.1, Vector3(0, 1.1, 0), g)
	_c(n, 0.42, 0.012, Vector3(0, 1.155, 0), paint(Color("#0b0d0f"), 0.0, 0.9))


static func _antena(n: Node3D) -> void:
	var m := Build.mat("oxido", Color(0.6, 0.35, 0.3), 1.4, 0.5)
	for k in 3:
		var a := TAU * float(k) / 3.0
		_c(n, 0.022, 4.6, Vector3(cos(a) * 0.17, 2.3, sin(a) * 0.17), m)
		for j in 11:
			var b := a + TAU / 3.0
			var p := Vector3(cos(a) * 0.17, 0.2 + 0.4 * float(j), sin(a) * 0.17)
			var q := Vector3(cos(b) * 0.17, 0.4 + 0.4 * float(j), sin(b) * 0.17)
			var mi := Props._cyl(n, 0.009, p.distance_to(q), (p + q) * 0.5, m)
			mi.quaternion = Quaternion(Vector3.UP, (q - p).normalized())
	_b(n, Vector3(0.6, 0.08, 0.6), Vector3(0, 0.04, 0), m)
	for j in 4:
		_c(n, 0.012, 0.9 - 0.15 * float(j), Vector3(0, 3.3 + 0.3 * float(j), 0), m, Vector3(0, 0, PI * 0.5))


static func _contenedor(n: Node3D) -> void:
	var m := Build.mat("oxido", Color(0.36, 0.5, 0.66), 0.7, 0.4, 0.8, 0.5)
	_b(n, Vector3(2.4, 2.5, 3.1), Vector3(0, 1.3, 0), m)
	for i in 13:
		var z := -1.44 + 2.88 * float(i) / 12.0
		for s in [-1.0, 1.0]:
			_b(n, Vector3(0.05, 2.3, 0.11), Vector3(1.22 * s, 1.3, z), m)
	for s in [-1.0, 1.0]:
		_b(n, Vector3(0.12, 2.6, 0.12), Vector3(1.2 * s, 1.3, 1.53), m)
		_b(n, Vector3(0.12, 2.6, 0.12), Vector3(1.2 * s, 1.3, -1.53), m)
		for x in [0.25, 0.75]:
			_c(n, 0.022, 2.35, Vector3(x * s, 1.3, 1.6), paint(Color("#9aa0a6"), 0.8, 0.4))
			_b(n, Vector3(0.2, 0.03, 0.03), Vector3((x + 0.08) * s, 1.15, 1.63), paint(Color("#9aa0a6"), 0.8, 0.4))
	_b(n, Vector3(0.02, 2.4, 0.02), Vector3(0, 1.3, 1.56), paint(Color("#0c0e10")))


## El turismo del laboratorio, aparcado bajo la lluvia y sin ruedas de repuesto.
static func _car(n: Node3D, quality: int) -> void:
	var c := CarModel.new()
	c.build(n, Color("#5a2430"), quality < 2)
	n.set_meta("modelo", c)
	for i in 2:
		_c(n, 0.31, 0.2, Vector3(-2.6, 0.1 + 0.2 * float(i), 0.7), paint(Color("#131416"), 0.0, 0.9))


## La máquina de chicles: pie de hierro, cuerpo rojo y el globo lleno de bolas.
static func gums(n: Node3D, seed_i: int) -> void:
	var red := paint(Color("#c22a2e"), 0.25, 0.25)
	var iron := paint(Color("#34363c"), 0.8, 0.45)
	var chrome := paint(Color("#cfd4da"), 0.95, 0.2)
	Props._cyl(n, 0.23, 0.05, Vector3(0, 0.03, 0.35), iron)
	Props._cyl(n, 0.04, 0.8, Vector3(0, 0.42, 0.35), iron)
	Props._box(n, Vector3(0.36, 0.36, 0.32), Vector3(0, 0.98, 0.35), red)
	Props._cyl(n, 0.2, 0.05, Vector3(0, 1.18, 0.35), chrome)
	Props._cyl(n, 0.055, 0.03, Vector3(0, 1.03, 0.52), chrome, Vector3(PI * 0.5, 0, 0))
	Props._box(n, Vector3(0.085, 0.02, 0.03), Vector3(0, 1.03, 0.545), chrome)
	Props._box(n, Vector3(0.13, 0.09, 0.02), Vector3(0, 0.87, 0.515), iron)
	Props._cyl(n, 0.15, 0.06, Vector3(0, 1.64, 0.35), red)
	Props._cyl(n, 0.03, 0.05, Vector3(0, 1.69, 0.35), chrome)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed_i
	var cols := ["#e84855", "#ffb627", "#58c4a3", "#4f86e8", "#f2f0e6", "#c46bd6", "#ff8a3c"]
	for i in 90:
		var y := rng.randf_range(-0.19, 0.09)
		var r := sqrt(maxf(0.205 * 0.205 - y * y, 0.0)) * sqrt(rng.randf())
		var a := rng.randf() * TAU
		var s := SphereMesh.new()
		s.radius = 0.029
		s.height = 0.058
		s.radial_segments = 8
		s.rings = 4
		s.material = paint(Color(String(cols[i % cols.size()])), 0.0, 0.25, 0.25)
		Props._put(n, s, Vector3(cos(a) * r, 1.42 + y, 0.35 + sin(a) * r))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.92, 1.0, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	glass.metallic_specular = 0.9
	var g := SphereMesh.new()
	g.radius = 0.24
	g.height = 0.48
	g.radial_segments = 24
	g.rings = 12
	g.material = glass
	Props._put(n, g, Vector3(0, 1.41, 0.35))


## La prensa de recargar: banco, columna, volante, plato de vainas y cuatro botes con lo que lleva cada bala.
static func press(n: Node3D) -> void:
	var iron := paint(Color("#3a4a3f"), 0.6, 0.45)
	var steel := paint(Color("#aab0b7"), 0.95, 0.28)
	var brass := paint(Color("#c9a050"), 0.95, 0.25)
	Props._put(n, Props.glb("mesa", 0.8), Vector3(0, 0, 0.45), 180.0)
	Props._box(n, Vector3(0.34, 0.06, 0.3), Vector3(-0.1, 0.68, 0.42), iron)
	for s: float in [-1.0, 1.0]:
		Props._cyl(n, 0.018, 0.52, Vector3(-0.1 + 0.12 * s, 0.95, 0.42), steel)
	Props._box(n, Vector3(0.32, 0.09, 0.16), Vector3(-0.1, 1.24, 0.42), iron)
	Props._cyl(n, 0.026, 0.26, Vector3(-0.1, 1.08, 0.42), steel)
	Props._cyl(n, 0.09, 0.02, Vector3(-0.1, 0.72, 0.42), steel)
	Props._cyl(n, 0.012, 0.34, Vector3(0.14, 1.32, 0.46), steel, Vector3(0, 0, -0.9))
	Props._cyl(n, 0.026, 0.09, Vector3(0.29, 1.43, 0.46), paint(Color("#16171a"), 0.0, 0.5))
	for i in 6:
		var a := TAU * float(i) / 6.0
		Props._cyl(n, 0.012, 0.06, Vector3(-0.1 + cos(a) * 0.06, 0.76, 0.42 + sin(a) * 0.06), brass)
	var cols := ["#ff8a3c", "#8fe3ff", "#9bb4ff", "#ffd166"]
	for i in 4:
		Props._cyl(n, 0.045, 0.13, Vector3(0.22 + 0.1 * float(i % 2), 0.72, 0.28 + 0.13 * float(i / 2)), paint(Color(String(cols[i])), 0.0, 0.3, 0.9))
