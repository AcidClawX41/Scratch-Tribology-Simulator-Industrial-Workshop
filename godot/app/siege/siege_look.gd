## Vista de prueba del edificio (capturas): --cam=x,y,z,mx,my,mz[;…] y --marks para ver tablones arañados. No sale en la app.
extends Node3D

const World = preload("res://app/siege/siege_world.gd")
const Game = preload("res://core/siege/siege_game.gd")

var cams: Array = []
var cam := Camera3D.new()
var n := 0


func _ready() -> void:
	var w := World.new()
	add_child(w)
	var t0 := Time.get_ticks_msec()
	w.build(2)
	print("mundo ms ", Time.get_ticks_msec() - t0)
	var g := Game.new("mira")
	var open := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cam="):
			for c in a.trim_prefix("--cam=").split(";"):
				cams.append(Array(c.split(",")).map(func(s: String) -> float: return float(s)))
		if a == "--open":
			open = true
		if a.begins_with("--marks"):
			_scratch(g)
	if open:
		for d: Dictionary in Game.M.DOORS:
			w.open_door(d.id, true)
	for i in w.windows.size():
		w.windows[i].sync(g.windows[i], i)
	for l: OmniLight3D in w.find_children("*", "OmniLight3D", true, false):
		if OS.get_cmdline_user_args().has("--nosh"):
			l.shadow_enabled = false
		if OS.get_cmdline_user_args().has("--nodf"):
			l.distance_fade_enabled = false
		if OS.get_cmdline_user_args().has("--one"):
			l.visible = l.global_position.distance_to(Vector3(-8.0, 2.75, 6.2)) < 0.1
	add_child(cam)
	cam.fov = 72
	_aim(0)


func _scratch(g: Game) -> void:
	var sp := [["halcon", 0, "talon"], ["tigre", 1, "zarpazo"], ["velociraptor", 0, "hoz"], ["oso", 4, "zarpazo"], ["casuario", 4, "daga"], ["tigre", 6, "zarpazo"]]
	for w in g.windows.size():
		for b in 6:
			g.windows[w][b].mat = w % 7
			var e := g.spawn(sp[b][0], sp[b][1], w)
			e.atk = sp[b][2]
			e.aim_board = b
			for k in 6:
				if float(g.windows[w][b].hp) > 0.35:
					g.claw_board(e)


func _aim(i: int) -> void:
	var c: Array = cams[mini(i, cams.size() - 1)]
	cam.position = Vector3(c[0], c[1], c[2])
	cam.look_at(Vector3(c[3], c[4], c[5]))


func _process(_dt: float) -> void:
	n += 1
	_aim(n / 3)
	if n % 3 == 2:
		var r := RenderingServer
		print("cam ", n / 3, " draws ", r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
