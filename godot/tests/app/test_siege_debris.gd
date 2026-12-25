## Modo asedio · los trozos de un tablón roto: que las formas llenen el tablón, que pesen lo que su material y que caigan.
extends "res://tests/case.gd"

const Debris = preload("res://app/siege/siege_debris.gd")
const Win = preload("res://app/siege/siege_window.gd")
const D = preload("res://core/siege/siege_data.gd")

const HALF := Vector2(1.07, 0.1225)


func test_los_trozos_llenan_el_tablon() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 12:
		rng.seed = i
		for polys: Array in [Debris.shatter(HALF, [Vector2(0.3, 0.02), Vector2(-0.6, 0)], 17, rng), Debris.snap(HALF, [0.4, -0.3], 0.085, rng), Debris.snap(HALF, [], 0.0, rng)]:
			var sum := 0.0
			for p: PackedVector2Array in polys:
				sum += Debris.area(p)
				assert_true(Debris.slab(p, Vector3(HALF.x, HALF.y, 0.01)) != null, "cada trozo tiene malla")
			assert_near(sum, HALF.x * HALF.y * 4.0, 0.01, 0.0, "semilla %d: entre todos suman el tablón" % i)


func test_cada_material_cae_con_su_peso() -> void:
	var d: Debris = add_to_tree(Debris.new())
	for mat in D.BOARDS.size():
		d.clear()
		var b := D.board(mat)
		var half := Vector3(Win.LEN, Win.H, Win.thickness(mat)) * 0.5
		var was := { "mat": mat, "hp": 0.0, "marks": [{ "x": 0.2, "y": 0.0, "ang": 0.0, "len": 0.2, "n": 3, "gap": 0.03, "um": 900.0, "how": "aranazo", "mark": "surco", "through": false }] }
		for how: String in ["partido", "arrancado", "estallado"]:
			d.clear()
			var n := d.drop(Transform3D(Basis.IDENTITY, Vector3(0, 3, 0)), half, was, how, Win.worn(was, 1.0), Vector3.BACK, 1.5)
			assert_true(n >= 1 and d.count() > 0, "%s %s: hay trozos" % [b.id, how])
			var kg := 0.0
			for q: Array in d._live:
				kg += (q[0] as RigidBody3D).mass
			var real := float(b.dens) * 8.0 * half.x * half.y * half.z
			assert_near(kg, real, 0.12, 0.6, "%s %s pesa %.1f kg" % [b.id, how, real])
	for q: Array in d._live:
		q.append((q[0] as Node3D).global_position.y)
	await wait_frames(20)
	assert_true(d._live.any(func(q: Array) -> bool: return (q[0] as Node3D).global_position.y < float(q[2]) - 0.02), "y el motor de físicas los tira")
	for id: String in ["pino", "abs", "cobre", "vidrio", "diamante", "clavo"]:
		d.chip(id, Vector3.ZERO, Vector3.UP)
	assert_true(d.count() <= Debris.MOST[2], "sin pasar del tope")
