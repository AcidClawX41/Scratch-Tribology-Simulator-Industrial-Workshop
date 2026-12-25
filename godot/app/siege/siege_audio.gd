## Modo asedio · los sonidos: tomas libres de app/siege/snd con variantes, en su sitio del mapa, con un tope de voces.
extends Node3D

const DIR := "res://app/siege/snd/"
const VOICES := 20

var _p: Array = []
var _flat: Array = []
var _next := 0
var _next_flat := 0
var _streams := {}
var _loops: Array = []
var _last := {}


func _ready() -> void:
	for i in VOICES:
		var a := AudioStreamPlayer3D.new()
		a.unit_size = 6.0
		a.max_distance = 48.0
		a.attenuation_filter_cutoff_hz = 7000.0
		add_child(a)
		_p.append(a)
	for i in 6:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_flat.append(a)


## La toma n; si no existe tal cual, una de sus variantes (n_1, n_2, n_3) sin repetir la última.
func stream(n: String) -> AudioStream:
	if not _streams.has(n):
		var v: Array = []
		if ResourceLoader.exists(DIR + n + ".ogg"):
			v.append(load(DIR + n + ".ogg"))
		for i in range(1, 4):
			if ResourceLoader.exists("%s%s_%d.ogg" % [DIR, n, i]):
				v.append(load("%s%s_%d.ogg" % [DIR, n, i]))
		_streams[n] = v
	var v: Array = _streams[n]
	if v.is_empty():
		return null
	var i := randi() % v.size()
	if v.size() > 1 and i == int(_last.get(n, -1)):
		i = (i + 1) % v.size()
	_last[n] = i
	return v[i]


func at(n: String, p: Vector3, db := 0.0, pitch := 1.0, wobble := 0.06) -> void:
	var s := stream(n)
	if s == null:
		return
	var a: AudioStreamPlayer3D = _p[_next]
	for i in VOICES:
		if not (_p[(_next + i) % VOICES] as AudioStreamPlayer3D).playing:
			a = _p[(_next + i) % VOICES]
			_next = (_next + i) % VOICES
			break
	_next = (_next + 1) % VOICES
	a.stream = s
	a.position = p
	a.volume_db = db
	a.pitch_scale = maxf(pitch * randf_range(1.0 - wobble, 1.0 + wobble), 0.2)
	a.play()


func flat(n: String, db := 0.0, pitch := 1.0, wobble := 0.03) -> void:
	var s := stream(n)
	if s == null:
		return
	var a: AudioStreamPlayer = _flat[_next_flat]
	_next_flat = (_next_flat + 1) % _flat.size()
	a.stream = s
	a.volume_db = db
	a.pitch_scale = pitch * randf_range(1.0 - wobble, 1.0 + wobble)
	a.play()


## Lo que suena siempre: el viento de fondo y las hogueras.
func loops(fires: Array) -> void:
	var w := AudioStreamPlayer.new()
	w.stream = stream("ambiente")
	w.volume_db = -20.0
	add_child(w)
	_loops.append(w)
	for f: Vector3 in fires:
		var a := AudioStreamPlayer3D.new()
		a.stream = stream("fuego")
		a.position = f
		a.volume_db = -8.0
		a.unit_size = 2.5
		a.max_distance = 14.0
		add_child(a)
		_loops.append(a)
	for l in _loops:
		l.play(randf() * 2.0)


func quiet(on: bool) -> void:
	for l in _loops:
		l.stream_paused = on
