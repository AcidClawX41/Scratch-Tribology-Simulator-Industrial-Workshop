## Modo asedio · una ventana tapiada: seis tablones de verdad (siege_board.gdshader), con sus clavos o pernos según el
## material. Lee el estado de siege_game.gd (windows[i]) y no decide nada.
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const M = preload("res://core/siege/siege_map.gd")
const Build = preload("res://app/siege/siege_build.gd")
const SHADER = preload("res://app/siege/siege_board.gdshader")
const KIND := { "pino": 0, "roble": 1, "aluminio": 2, "inox": 3, "cuarzo": 4, "zafiro": 5, "diamante": 6, "abs": 7, "chapa": 8, "cobre": 9, "vidrio": 10 }
const Fit = preload("res://app/siege/siege_fittings.gd")
const Props = preload("res://app/siege/siege_props.gd")
const TEX := { "pino": "pino", "roble": "roble" }
const LEN := 2.14
const H := 0.245

static var _mesh_cache := {}
static var _bolt: Mesh

var boards: Array = []  # MeshInstance3D
var _mats: Array = []
var _bolts: MultiMeshInstance3D
var _clamps: MultiMeshInstance3D  # el vidrio y la piedra no se clavan: van con mordazas de acero
var _frame: Node3D
var _level := 0
var _glow: OmniLight3D
var _coils: StandardMaterial3D
var _sag: PackedFloat32Array = []  # lo que cuelga cada tablón, animado
var _sag_to: PackedFloat32Array = []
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
		_sag.append(0.0)
		_sag_to.append(0.0)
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
	_clamps = MultiMeshInstance3D.new()
	var cm := MultiMesh.new()
	cm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.09, H * 0.62, 0.05)
	box.material = Build.mat("oxido", Color(0.55, 0.56, 0.6), 1.4, 0.4)
	cm.mesh = box
	cm.instance_count = D.BOARDS_PER_WINDOW * 2
	_clamps.multimesh = cm
	add_child(_clamps)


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
			var rest0: Transform3D = mi.get_meta("rest")
			mi.set_meta("rest", Transform3D(rest0.basis, Vector3(rest0.origin.x, rest0.origin.y, thickness(int(b.mat)) * 0.5)))
		_marks(_mats[k], b)
		# los anclajes flojos: primero cede un lado y el tablón se descuelga
		var loose := float(b.get("loose", 0.0))
		_sag_to[k] = smoothstep(0.3, 0.95, loose) * 0.2 * (1.0 if (k + seed_i) % 2 else -1.0)
		if absf(_sag[k] - _sag_to[k]) > 0.12:
			_sag[k] = _sag_to[k]
		_place(k)
	var t := thickness(int(b.mat))
	var clamped: bool = D.board(int(b.mat)).grit in ["vidrio", "piedra"]
	for j in 4:
		var x := (LEN * 0.5 - 0.06 - 0.05 * float(j % 2)) * (1.0 if j < 2 else -1.0)
		var y := H * (0.25 if j % 2 == 0 else -0.25)
		var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), (mi.get_meta("rest") as Transform3D) * Vector3(x, y, t * 0.5 + 0.005))
		var side_loose := (x > 0.0) == (_sag_to[k] < 0.0)
		if not there or (side_loose and absf(_sag_to[k]) > (0.05 if j % 2 == 0 else 0.13)):
			xf = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO)
		elif clamped:
			xf.origin.z += 0.035
		_bolts.multimesh.set_instance_transform(k * 4 + j, xf)
	for j in 2:
		var x := (LEN * 0.5 - 0.06) * (1.0 if j == 0 else -1.0)
		var on := there and clamped and not ((x > 0.0) == (_sag_to[k] < 0.0) and absf(_sag_to[k]) > 0.05)
		var at := Transform3D(Basis.IDENTITY, (mi.get_meta("rest") as Transform3D) * Vector3(x, 0, 0.018))
		_clamps.multimesh.set_instance_transform(k * 2 + j, at if on else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))


static func _marks(m: ShaderMaterial, b: Dictionary) -> void:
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


## El material de un tablón con los zarpazos que tenía: para sus trozos, cuando se rompe.
static func worn(b: Dictionary, seed_f: float) -> ShaderMaterial:
	var m := material(int(b.mat), thickness(int(b.mat)), seed_f)
	_marks(m, b)
	return m


## Un golpe: el tablón tiembla.
func hit(k: int, force: float) -> void:
	_shake[k] = clampf(force, 0.2, 1.0)


func _process(dt: float) -> void:
	for k in boards.size():
		if _shake[k] <= 0.0 and is_equal_approx(_sag[k], _sag_to[k]):
			continue
		_sag[k] = move_toward(_sag[k], _sag_to[k], dt * 0.7)
		_shake[k] = maxf(_shake[k] - dt * 3.2, 0.0)
		_place(k)


## El tablón en su sitio: descolgado por el extremo que aún sujeta y temblando si acaba de recibir.
func _place(k: int) -> void:
	var s := _shake[k] * _shake[k]
	var t := float(Time.get_ticks_msec()) * 0.001
	var turn := Basis(Vector3.BACK, _sag[k])
	var end := Vector3(-LEN * 0.5 * signf(_sag[k]), 0, 0)
	var hang := Transform3D(turn, end - turn * end + Vector3(0, 0, absf(_sag[k]) * 0.25))
	var shiver := Transform3D(Basis(Vector3.RIGHT, sin(t * 61.0) * 0.07 * s), Vector3(0, sin(t * 47.0) * 0.006, sin(t * 73.0) * 0.02) * s)
	(boards[k] as MeshInstance3D).transform = (boards[k].get_meta("rest") as Transform3D) * hang * shiver


## El marco según su nivel: acero, tirantes, rejilla y, al final, bobinas que chispean con la corriente.
func set_frame(lvl: int) -> void:
	if lvl == _level and _frame != null:
		return
	_level = lvl
	if _frame != null:
		_frame.queue_free()
	_glow = null
	_coils = null
	_frame = Node3D.new()
	add_child(_frame)
	if lvl == 0:
		return
	var steel := Build.mat("oxido", [Color.WHITE, Color(0.62, 0.62, 0.64), Color(0.7, 0.7, 0.74), Color(0.5, 0.53, 0.58), Color(0.42, 0.46, 0.55)][lvl], 1.4, 0.55, 0.3)
	var mid := M.WIN_SILL + M.WIN_H * 0.5
	var n := Node3D.new()
	for s: float in [-1.0, 1.0]:
		Props._box(n, Vector3(0.1, M.WIN_H + 0.22, 0.12), Vector3((LEN * 0.5 + 0.02) * s, mid, 0.03), steel)
		Props._box(n, Vector3(LEN + 0.14, 0.09, 0.12), Vector3(0, mid + (M.WIN_H * 0.5 + 0.08) * s, 0.03), steel)
		for y in 4:
			Props._cyl(n, 0.02, 0.03, Vector3((LEN * 0.5 + 0.02) * s, M.WIN_SILL + 0.1 + 0.36 * float(y), 0.1), Fit.paint(Color("#8d9298"), 0.9, 0.35), Vector3(PI * 0.5, 0, 0))
	if lvl >= 2:
		var diag := Vector2(LEN - 0.1, M.WIN_H).length()
		for s: float in [-1.0, 1.0]:
			Props._box(n, Vector3(diag, 0.05, 0.02), Vector3(0, mid, 0.085 + 0.01 * s), steel).rotation.z = atan2(M.WIN_H, LEN - 0.1) * s
	if lvl >= 3:
		for i in 9:
			Props._cyl(n, 0.007, M.WIN_H, Vector3(-LEN * 0.5 + LEN * float(i + 1) / 10.0, mid, -0.05), Fit.paint(Color("#a7adb4"), 0.9, 0.35))
		for i in 6:
			Props._cyl(n, 0.007, LEN, Vector3(0, M.WIN_SILL + M.WIN_H * float(i + 1) / 7.0, -0.055), Fit.paint(Color("#a7adb4"), 0.9, 0.35), Vector3(0, 0, PI * 0.5))
	if lvl >= 4:
		for s: float in [-1.0, 1.0]:
			for y in 5:
				Props._cyl(n, 0.035, 0.05, Vector3((LEN * 0.5 + 0.02) * s, M.WIN_SILL + 0.15 + 0.28 * float(y), 0.13), Fit.paint(Color("#b8693a"), 0.9, 0.35), Vector3(PI * 0.5, 0, 0))
	_frame.add_child(n)
	Build.merge(_frame)
	if lvl >= 4:
		_coils = StandardMaterial3D.new()
		_coils.albedo_color = Color(0.35, 0.55, 1.0)
		_coils.emission_enabled = true
		_coils.emission = Color(0.4, 0.62, 1.0)
		_coils.emission_energy_multiplier = 0.0
		for s: float in [-1.0, 1.0]:
			Props._cyl(_frame, 0.012, M.WIN_H, Vector3((LEN * 0.5 + 0.02) * s, mid, 0.16), _coils)
		_glow = OmniLight3D.new()
		_glow.light_color = Color(0.45, 0.62, 1.0)
		_glow.omni_range = 3.0
		_glow.light_energy = 0.0
		_glow.position = Vector3(0, mid, 0.4)
		_frame.add_child(_glow)


## La corriente del marco electrificado.
func set_live(on: bool, t: float) -> void:
	if _glow != null:
		var k := (0.75 + 0.25 * sin(t * 23.0 + position.x)) if on else 0.0
		_glow.light_energy = 0.7 * k
		_coils.emission_energy_multiplier = 3.0 * k


## El centro del tablón k, en el mundo.
func board_pos(k: int) -> Vector3:
	return to_global((boards[k].get_meta("rest") as Transform3D).origin)


static func clear_cache() -> void:
	_mesh_cache.clear()
	_bolt = null
