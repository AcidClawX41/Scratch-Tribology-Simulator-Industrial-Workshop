## Pieza del torno: la malla de revolución dinámica (core/taller/lathe_mesh.gd) con el material de acabado.
##
## La malla está en milímetros y en coordenadas del torno (x local = z del torno, radio en el plano yz); el nodo
## padre la escala a metros y la hace girar. Cada fotograma se lee el perfil de la fuente y, si hay anillos
## sucios, solo se reescriben esos bytes en la GPU (surface_update_vertex_region / surface_update_attribute_region).
extends MeshInstance3D

const LatheMesh = preload("res://core/taller/lathe_mesh.gd")
const FINISH_SHADER = preload("res://app/taller/acabado.gdshader")
const SECTION_SHADER = preload("res://app/taller/lathe3d/section.gdshader")

var lathe_mesh: LatheMesh
var plan := {}  ## banda de tolerancia del plano ({z0, dz, r_min, r_max}); vacía: sin plano
var finish: ShaderMaterial
var last_update_usec := 0  ## coste (CPU) de la última actualización por rangos, en µs
var last_rebuild_usec := 0  ## coste (CPU) de la última reconstrucción completa, en µs
var rebuilds := 0

var section_on := false  ## corte en cuarto con las caras rayadas
var section_root: Node3D  ## las dos caras del corte (no giran: las coloca la escena, a escala de mm)

var _mesh: ArrayMesh
var _nt_offset := 0
var _profile := {}
var _bore: Dictionary = {}  # pared del agujero: { mi, mesh, lm, nt_offset } mientras lo hay
var _bore_finish: ShaderMaterial
var _sec_mat: ShaderMaterial
var _sec_data := PackedFloat32Array()  # (r, ri) por anillo
var _sec_tex: ImageTexture
var _sec_key := Vector3.ZERO


func _init() -> void:
	name = "Workpiece"
	finish = ShaderMaterial.new()
	finish.shader = FINISH_SHADER
	material_override = finish
	_bore_finish = ShaderMaterial.new()
	var inside := Shader.new()  # el mismo acabado visto por dentro
	inside.code = FINISH_SHADER.code.replace("cull_back", "cull_front")
	_bore_finish.shader = inside
	_bore_finish.set_shader_parameter("inner_side", true)
	_sec_mat = ShaderMaterial.new()
	_sec_mat.shader = SECTION_SHADER
	section_root = Node3D.new()
	section_root.name = "Corte"
	section_root.visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Nivel de detalle: lados por anillo y tope de anillos (64 y 2000 en escritorio; 32 y 800 en móvil).
func configure_lod(sides: int, max_rings: int) -> void:
	lathe_mesh = LatheMesh.new(sides, max_rings)
	_drop_bore()
	if not _profile.is_empty():
		rebuild(_profile)


## Reconstruye la malla entera (pieza nueva, otra rejilla u otro plano).
func rebuild(profile: Dictionary) -> void:
	if lathe_mesh == null:
		lathe_mesh = LatheMesh.new(64, 2000)
	_profile = profile
	var rr: PackedFloat64Array = profile.get("r", PackedFloat64Array())
	if rr.size() < 2:
		mesh = null
		return
	var b := lathe_mesh.build(profile, plan)
	_mesh = ArrayMesh.new()
	_nt_offset = _add_surface(_mesh, b, lathe_mesh.vertex_count)
	mesh = _mesh
	custom_aabb = b["aabb"]
	rebuilds += 1
	_drop_bore()
	_update_bore(profile, Vector2i(0, rr.size() - 1))
	_update_section(profile, Vector2i(0, rr.size() - 1))


## Añade la superficie a la malla y comprueba que Godot la guarda como espera la actualización por rangos. Devuelve dónde
## empiezan las normales.
static func _add_surface(am: ArrayMesh, b: Dictionary, vc: int) -> int:
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b["arrays"], [], {}, LatheMesh.CUSTOM_FORMAT)
	var fmt := am.surface_get_format(0)
	var nt_offset := RenderingServer.mesh_surface_get_format_offset(fmt, vc, Mesh.ARRAY_NORMAL)
	var ok := RenderingServer.mesh_surface_get_format_vertex_stride(fmt, vc) == LatheMesh.POS_STRIDE \
		and RenderingServer.mesh_surface_get_format_normal_tangent_stride(fmt, vc) == LatheMesh.NT_STRIDE \
		and RenderingServer.mesh_surface_get_format_attribute_stride(fmt, vc) == LatheMesh.ATTR_STRIDE \
		and nt_offset == vc * LatheMesh.POS_STRIDE
	if not ok:
		push_error("Formato de vértices inesperado: la malla de la pieza no se podrá actualizar por rangos.")
	return nt_offset


## Lee el perfil de la fuente y aplica los anillos sucios. Devuelve true si ha cambiado algo.
func apply_profile(profile: Dictionary) -> bool:
	var t0 := Time.get_ticks_usec()
	if lathe_mesh == null or _mesh == null or not lathe_mesh.matches(profile):
		rebuild(profile)
		last_rebuild_usec = Time.get_ticks_usec() - t0
		return true
	_profile = profile
	var d: Vector2i = profile.get("dirty", Vector2i(-1, -1))
	if d.x < 0 or d.y < d.x:
		return false
	_update_bore(profile, d)
	_update_section(profile, d)
	var upd := lathe_mesh.update(profile, plan, d.x, d.y)
	if upd.is_empty():
		return false
	_write(_mesh, _nt_offset, upd)
	last_update_usec = Time.get_ticks_usec() - t0
	return true


static func _write(am: ArrayMesh, nt_offset: int, upd: Dictionary) -> void:
	am.surface_update_vertex_region(0, upd["pos_offset"], upd["pos"])
	am.surface_update_vertex_region(0, nt_offset + int(upd["first_vertex"]) * LatheMesh.NT_STRIDE, upd["nt"])
	am.surface_update_attribute_region(0, upd["attr_offset"], upd["attr"])


# ─── agujero ───


func _drop_bore() -> void:
	if not _bore.is_empty():
		(_bore["mi"] as Node).queue_free()
	_bore = {}
	finish.set_shader_parameter("mouth", Vector2(-1.0, 1.0e6))


## La pared del agujero es otra malla de revolución, con ri por radio, vista por dentro. Se crea con el primer taladro.
func _update_bore(profile: Dictionary, d: Vector2i) -> void:
	if not profile.has("ri"):
		if not _bore.is_empty():
			_drop_bore()
		return
	var own := { "z0": profile["z0"], "dz": profile["dz"], "r": profile["ri"], "ring_ra": profile["ri_ra"], "ring_pass": profile["ri_pass"] }
	var band: Dictionary = plan.get("bore", {})
	if _bore.is_empty():
		var lm := LatheMesh.new(lathe_mesh.sides, lathe_mesh.max_rings)
		var am := ArrayMesh.new()
		var b := lm.build(own, band)
		var nt := _add_surface(am, b, lm.vertex_count)
		var mi := MeshInstance3D.new()
		mi.name = "Agujero"
		mi.mesh = am
		mi.material_override = _bore_finish
		mi.custom_aabb = custom_aabb
		add_child(mi)
		_bore = { "mi": mi, "mesh": am, "lm": lm, "nt": nt }
	else:
		var upd: Dictionary = (_bore["lm"] as LatheMesh).update(own, band, d.x, d.y)
		if not upd.is_empty():
			_write(_bore["mesh"], _bore["nt"], upd)
	var m := _mouth(profile)
	finish.set_shader_parameter("mouth", m)
	_bore_finish.set_shader_parameter("mouth", m)


## Boca del agujero: (radio, z) en el primer anillo con pared, desde el contrapunto. Radio −1 si está tapado.
static func _mouth(profile: Dictionary) -> Vector2:
	var r: PackedFloat64Array = profile["r"]
	var ri: PackedFloat64Array = profile["ri"]
	for i in range(r.size() - 1, -1, -1):
		if r[i] > ri[i] + 1e-6:
			return Vector2(ri[i] if ri[i] > 0.0 else -1.0, float(profile["z0"]) + i * float(profile["dz"]))
	return Vector2(-1.0, 1.0e6)


# ─── corte ───


## Corte en cuarto: quita el cuadrante de arriba y del operario para ver el agujero y la herramienta por dentro.
func set_section(on: bool) -> void:
	section_on = on
	section_root.visible = on
	set_finish_params({ "section": on })
	if on and not _profile.is_empty():
		_update_section(_profile, Vector2i(0, (_profile["r"] as PackedFloat64Array).size() - 1))


func _update_section(profile: Dictionary, d: Vector2i) -> void:
	if not section_on:
		return
	var r: PackedFloat64Array = profile["r"]
	var ri: PackedFloat64Array = profile.get("ri", PackedFloat64Array())
	var n := r.size()
	var key := Vector3(n, float(profile["z0"]), float(profile["dz"]))
	if key != _sec_key:
		_sec_key = key
		_sec_data.resize(2 * n)
		_sec_data.fill(0.0)
		_sec_tex = null
		d = Vector2i(0, n - 1)
		_build_section(profile, custom_aabb.size.y * 0.5)
	var hole := ri.size() == n
	for i in range(maxi(d.x, 0), mini(d.y, n - 1) + 1):
		_sec_data[2 * i] = r[i]
		_sec_data[2 * i + 1] = ri[i] if hole else 0.0
	var img := Image.create_from_data(n, 1, false, Image.FORMAT_RGF, _sec_data.to_byte_array())
	if _sec_tex == null:
		_sec_tex = ImageTexture.create_from_image(img)
		_sec_mat.set_shader_parameter("profile", _sec_tex)
	else:
		_sec_tex.update(img)


## Las dos caras: la vertical, que mira al operario, y la horizontal, que mira hacia arriba.
func _build_section(profile: Dictionary, r_max: float) -> void:
	for c in section_root.get_children():
		section_root.remove_child(c)
		c.queue_free()
	var n := (profile["r"] as PackedFloat64Array).size()
	var z0 := float(profile["z0"])
	var len_mm := float(n - 1) * float(profile["dz"])
	_sec_mat.set_shader_parameter("z0", z0)
	_sec_mat.set_shader_parameter("dz", float(profile["dz"]))
	_sec_mat.set_shader_parameter("count", n)
	var quad := QuadMesh.new()
	quad.size = Vector2(len_mm, r_max)
	quad.center_offset = Vector3(z0 + 0.5 * len_mm, 0.5 * r_max, 0.0)
	for basis: Basis in [Basis.IDENTITY, Basis(Vector3.RIGHT, PI * 0.5)]:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.basis = basis
		mi.material_override = _sec_mat
		section_root.add_child(mi)


## Nuevo plano (banda de tolerancia): se reconstruye porque cambian las desviaciones de todos los anillos.
func set_plan(band: Dictionary) -> void:
	plan = band
	if not _profile.is_empty():
		rebuild(_profile)


## Uniformes del material de acabado (ver acabado.gdshader).
func set_finish_params(params: Dictionary) -> void:
	for k in params:
		finish.set_shader_parameter(k, params[k])
		_bore_finish.set_shader_parameter(k, params[k])
