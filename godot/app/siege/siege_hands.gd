## Vista de prueba de los brazos y las armas (capturas): --guns=colt,asalto y --act=recarga:0.5. No sale en la app.
extends Node3D

const Arms = preload("res://app/siege/siege_arms.gd")

var n := 0
var arms: Arms
var guns: PackedStringArray = ["colt", "revolver", "recortada", "cerrojo", "subfusil", "bombeo", "asalto"]
var acts: PackedStringArray = ["", "ads"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--guns="):
			guns = a.trim_prefix("--guns=").split(",")
		if a.begins_with("--acts="):
			acts = a.trim_prefix("--acts=").split(",")
	var cam := Camera3D.new()
	cam.fov = 70
	cam.near = 0.02
	add_child(cam)
	arms = Arms.new()
	cam.add_child(arms)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.7, 0.6, 0)
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.3, 0.33, 0.36)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.5
	add_child(e)
	_show(0)


func _show(i: int) -> void:
	var g := i / acts.size()
	if g >= guns.size():
		return
	arms.set_gun(guns[g])
	var act := acts[i % acts.size()]
	arms.stop()
	arms.ads = 0.0
	if act == "ads":
		arms.ads = 1.0
	elif act != "":
		arms.act(act.get_slice(":", 0), 1.0)
		arms.busy_t = float(act.get_slice(":", 1))
	arms.update(0.0001, 0.0, Vector2.ZERO, act == "ads", false)


func _process(_dt: float) -> void:
	n += 1
	if n % 2 == 0:
		_show(n / 2)
