## Modo asedio · una ventana tapiada: seis tablones de verdad (siege_board.gdshader), con sus clavos o pernos según el
## material. Lee el estado de siege_game.gd (windows[i]) y no decide nada.
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const SHADER = preload("res://app/siege/siege_board.gdshader")
const KIND := { "pino": 0, "roble": 1, "aluminio": 2, "inox": 3, "cuarzo": 4, "zafiro": 5, "diamante": 6 }
const TEX := { "pino": "pino", "roble": "roble" }
const LEN := 2.14
const H := 0.245

static var _mesh_cache := {}
static var _bolt: Mesh

var boards: Array = []  # MeshInstance3D
var _mats: Array = []
var _bolts: MultiMeshInstance3D
var _shake: PackedFloat32Array = []
var _state: Array = []


static func tex(n: String) -> Texture2D:
	return load("res://app/siege/tex/%s.jpg" % n)


static func material(mat: int, thick: float, seed_f: float) -> ShaderMaterial:
	var b := D.board(mat)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var t := String(TEX.get(b.id, "damero"))
	m.set_shader_parameter("tex_c", tex(t + "_c"))
	m.set_shader_parameter("tex_n", tex(t + "_n"))
	m.set_shader_parameter("kind", KIND[b.id])
	m.set_shader_parameter("half_size", Vector3(LEN * 0.5, H * 0.5, thick * 0.5))
	m.set_shader_parameter("seed", seed_f)
	return m


static func thickness(mat: int) -> float:
	return maxf(float(D.board(mat).mm) / 1000.0, 0.012)


static func board_mesh(mat: int) -> Mesh:
	var t := thickness(mat)
	var key := snappedf(t, 0.001)
	if not _mesh_cache.has(key):
		var m := BoxMesh.new()
		m.size = Vector3(LEN, H, t)
		m.subdivide_width = 20
		m.subdivide_height = 3
		_mesh_cache[key] = m
	return _mesh_cache[key]


func setup(i: int) -> void:
	var w: Dictionary = M.WINDOWS[i]
	position = (w.p as Vector3) - (w.out as Vector3) * (M.WALL * 0.5 + 0.025)
	# +z local mira hacia dentro de la sala
	var n: Vector3 = -(w.out as Vector3)
	basis = Basis(Vector3.UP.cross(n), Vector3.UP, n)
	for k in D.BOARDS_PER_WINDOW:
		var mi := MeshInstance3D.new()
		var tilt := sin(float(i * 7 + k * 13)) * 0.045
		mi.position = Vector3(sin(float(k * 5 + i)) * 0.03, M.WIN_SILL + 0.13 + (M.WIN_H - 0.26) * float(k) / float(D.BOARDS_PER_WINDOW - 1), 0.0)
		mi.rotation.z = tilt
		mi.set_meta("rest", mi.transform)
		add_child(mi)
		boards.append(mi)
		_mats.append(null)
		_state.append(-1)
		_shake.append(0.0)
	_bolts = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if _bolt == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.011
		c.bottom_radius = 0.014
		c.height = 0.012
		c.radial_segments = 6
		c.rings = 1
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.42, 0.40, 0.38)
		sm.metallic = 0.8
		sm.roughness = 0.45
		c.material = sm
		_bolt = c
	mm.mesh = _bolt
	mm.instance_count = D.BOARDS_PER_WINDOW * 4
	_bolts.multimesh = mm
	add_child(_bolts)


## Pone los tablones como están en la partida.
func sync(st: Array, seed_i: int) -> void:
	for k in st.size():
		sync_board(k, st[k], seed_i)


func sync_board(k: int, b: Dictionary, seed_i: int) -> void:
	var mi: MeshInstance3D = boards[k]
	var there := float(b.hp) > 0.0
	mi.visible = there
	if there:
		if _state[k] != int(b.mat):
			_state[k] = int(b.mat)
			_mats[k] = material(int(b.mat), thickness(int(b.mat)), float(seed_i * 6 + k) * 1.37)
			mi.mesh = board_mesh(int(b.mat))
			mi.material_override = _mats[k]
			mi.position.z = thickness(int(b.mat)) * 0.5
			mi.set_meta("rest", mi.transform)
		_marks(_mats[k], b)
	var t := thickness(int(b.mat))
	for j in 4:
		var x := (LEN * 0.5 - 0.06 - 0.05 * float(j % 2)) * (1.0 if j < 2 else -1.0)
		var y := H * (0.25 if j % 2 == 0 else -0.25)
		var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), (mi.get_meta("rest") as Transform3D) * Vector3(x, y, t * 0.5 + 0.005))
		if not there:
			xf = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO)
		_bolts.multimesh.set_instance_transform(k * 4 + j, xf)


func _marks(m: ShaderMaterial, b: Dictionary) -> void:
	var a: Array = []
	var c: Array = []
	var bd := D.board(int(b.mat))
	for mk: Dictionary in b.marks:
		var frac := clampf(float(mk.um) / (float(bd.mm) * 1000.0), 0.0, 1.0)
		var punch := String(mk.how) == "puncion"
		# la profundidad que se ve: comprimida, para que un arañazo de décimas también se note
		var deep := 0.995 if bool(mk.through) else clampf(pow(frac, 0.45), 0.06, 0.93)
		var width := (0.010 + 0.016 * deep) if punch else (0.0025 + 0.011 * deep)
		a.append(Vector4(float(mk.x) * LEN * 0.42, float(mk.y) * H * 0.7, float(mk.ang) * (0.6 if punch else 1.0), float(mk.len)))
		c.append(Vector4(float(mk.n), maxf(float(mk.gap), 0.001), width, (2.0 if mk.mark == "grieta" else (1.0 if punch else 0.0)) + minf(deep, 0.999)))
	m.set_shader_parameter("marks", a.size())
	while a.size() < 14:
		a.append(Vector4())
		c.append(Vector4())
	m.set_shader_parameter("mark_a", a)
	m.set_shader_parameter("mark_b", c)
	m.set_shader_parameter("wear", 1.0 - float(b.hp))


## Un golpe: el tablón tiembla.
func hit(k: int, force: float) -> void:
	_shake[k] = clampf(force, 0.2, 1.0)


func _process(dt: float) -> void:
	for k in boards.size():
		if _shake[k] <= 0.0:
			continue
		_shake[k] = maxf(_shake[k] - dt * 3.2, 0.0)
		var mi: MeshInstance3D = boards[k]
		var rest: Transform3D = mi.get_meta("rest")
		var s := _shake[k] * _shake[k]
		mi.transform = rest * Transform3D(Basis(Vector3(0, 1, 0), sin(_shake[k] * 40.0) * 0.03 * s), Vector3(0, 0, sin(_shake[k] * 31.0 + 1.0) * 0.022 * s))


## El centro del tablón k, en el mundo.
func board_pos(k: int) -> Vector3:
	return to_global((boards[k].get_meta("rest") as Transform3D).origin)


static func clear_cache() -> void:
	_mesh_cache.clear()
	_bolt = null
