## Modo asedio · la noche de fuera: lluvia en lo que está al aire libre y alguna tormenta lejana, con su trueno detrás.
extends Node3D

const RAIN := preload("res://app/siege/siege_rain.gdshader")
## Dónde llueve: [x0, x1, z0, z1, suelo].
const AREAS := [[14.2, 26.0, -9.0, 9.0, 0.0], [-3.0, 14.0, -9.0, 9.0, 7.6], [-18.0, 30.0, 9.3, 17.0, 0.0], [-18.0, 30.0, -17.0, -9.3, 0.0], [-21.0, -14.3, -9.0, 9.0, 0.0], [26.3, 33.0, -9.0, 9.0, 0.0]]

var thunder := Callable()  # (volumen en dB)
var flash := 0.0
var _next := 14.0
var _t := 0.0
var _boom := -1.0
var _far := 0.0


func build(quality: int) -> void:
	var total: int = [500, 1500, 2800][quality]
	var area := 0.0
	for a: Array in AREAS:
		area += (float(a[1]) - float(a[0])) * (float(a[3]) - float(a[2]))
	var m := ShaderMaterial.new()
	m.shader = RAIN
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.55)
	q.material = m
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for a: Array in AREAS:
		var size := Vector2(float(a[1]) - float(a[0]), float(a[3]) - float(a[2]))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = q
		mm.instance_count = maxi(int(float(total) * size.x * size.y / area), 40)
		var h := 9.0
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(float(a[0]) + size.x * rng.randf(), float(a[4]), float(a[2]) + size.y * rng.randf())))
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), h / 20.0, 1.0))
		mm.custom_aabb = AABB(Vector3(a[0], a[4], a[2]), Vector3(size.x, h + 1.0, size.y))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Cada 18-45 s, un relámpago suave (dos pulsos, nunca un parpadeo rápido) y el trueno según lo lejos que cae.
func _process(dt: float) -> void:
	_next -= dt
	_t += dt
	if _next <= 0.0:
		_next = randf_range(18.0, 45.0)
		_far = randf_range(0.4, 3.0)
		_t = 0.0
		_boom = _far
	flash = 0.0
	if _t < 0.9:
		flash = (exp(-_t * 7.0) + 0.6 * exp(-absf(_t - 0.34) * 9.0)) * lerpf(1.0, 0.35, _far / 3.0) * smoothstep(0.0, 0.05, _t)
	if _boom >= 0.0:
		_boom -= dt
		if _boom < 0.0 and thunder.is_valid():
			thunder.call(lerpf(-4.0, -14.0, _far / 3.0))
