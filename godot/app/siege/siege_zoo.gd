## Vista de prueba de los movimientos (capturas): --sp=tigre --what=andar|ataques|nuevos. No sale en la app.
extends Node3D

const D = preload("res://core/siege/siege_data.gd")
const Herd = preload("res://app/siege/siege_herd.gd")
const Moves = preload("res://app/siege/siege_moves.gd")

var n := 0


func _ready() -> void:
	var sp := "tigre"
	var what := "ataques"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sp="):
			sp = a.trim_prefix("--sp=")
		if a.begins_with("--what="):
			what = a.trim_prefix("--what=")
	var size := Herd.size_of(sp)
	var gap := maxf(maxf(size.y, size.x) * 1.35, 1.0)
	if bool(D.SPECIES[sp].air):
		gap = size.z * 0.95
	var rows: Array = D.SPECIES[sp].attacks if what == "ataques" else (["coletazo" if sp.begins_with("veloci") else ("cabezazo" if sp == "casuario" else "aletazo"), "alarde", "ventana", "cojea", "cae"] if what == "nuevos" else ["0.8", "2.0", "4.5"])
	var cache := {}
	for r in rows.size():
		for c in 6:
			var a: RefCounted = Herd.make(sp, cache)
			var m := Moves.new(a, bool(D.SPECIES[sp].air), 2)
			a.set_claws(r % 2 == 0, "acero", Color.WHITE)
			var pivot := Node3D.new()
			add_child(pivot)
			pivot.add_child(a.root)
			if what == "nuevos":
				var k := float(c) / 5.0
				match r:
					0:
						m.apply(0.0, 1.0, 0.0, rows[0], [0.0, 0.55, 0.98, 1.3, 1.9, 2.6][c], 0.0, 3.0)
					1:
						m.roar = minf(k * 2.0, 1.0)
						m.apply(0.0, 1.0 + k, 0.0, "", 0.0, 0.0, 3.0)
					2:
						m.vault = k
						m.apply(0.0, 1.0, 2.0, "", 0.0, 0.0, 3.0)
					3:
						m.limp = 1.0
						for q in 40:
							m.apply(0.01, 1.0, 1.4, "", 0.0, 0.0, 3.0)
						m.phase = k
						m.apply(0.0, 1.0, 1.4, "", 0.0, 0.0, 3.0)
					4:
						m.style = c % 3
						m.apply(0.0, 1.0, 1.0, "", 0.0, 0.5 if c < 3 else 1.0, 3.0)
			elif what == "ataques":
				m.flap = 0.2
				m.apply(0.0, 1.0, 0.0, D.ATTACKS[rows[r]].anim, [0.0, 0.55, 0.98, 1.3, 1.9, 2.6][c], 0.0, 3.0)
			else:
				for q in 40:
					m.apply(0.01, 1.0, float(rows[r]), "", 0.0, 0.0, 3.0)
				m.phase = float(c) / 6.0
				m.flap = float(c) / 6.0
				m.apply(0.0, 1.0, float(rows[r]), "", 0.0, 0.0, 3.0)
			pivot.position = Vector3((float(c) - 2.5) * gap, -float(r) * gap * 0.85, 0)
			a.root.position = m.root_off
			a.root.rotation = m.root_rot
			pivot.rotation.y = -0.5 if bool(D.SPECIES[sp].air) else -0.25
			if not bool(D.SPECIES[sp].air):
				var fl := MeshInstance3D.new()
				var pm := PlaneMesh.new()
				pm.size = Vector2(gap * 0.95, gap * 0.4)
				fl.mesh = pm
				add_child(fl)
				fl.position = pivot.position
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(gap * 0.85 * float(rows.size()) + 0.2, gap * 6.0 / 1.6)
	cam.position = Vector3(0, -gap * 0.85 * float(rows.size() - 1) * 0.5 + size.x * 0.45 + 1.0, 20)
	cam.rotation.x = -0.05
	add_child(cam)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 0.5, 0)
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.55, 0.6, 0.66)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.6
	add_child(e)
