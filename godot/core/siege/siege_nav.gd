## Modo asedio · por dónde se anda: una rejilla de medio metro por planta y las escaleras, en un AStar3D del motor. Las
## puertas cerradas apagan sus puntos. Es determinista y no necesita pantalla: lo usan los animales y las pruebas.
extends RefCounted

const M = preload("res://core/siege/siege_map.gd")
const CELL := 0.5
const WALL_GAP := 0.45
const PROP_GAP := 0.32

var _a := AStar3D.new()
var _id := {}  # Vector3i(ix, planta, iz) → punto; las rampas llevan planta 10 + índice
var _door_pts := {}
var _nx := int((M.BOUNDS[1] - M.BOUNDS[0]) / CELL)


func _init() -> void:
	for f: int in M.FLOOR_Y:
		_floor(f)
	for i in M.STAIRS.size():
		_ramp(i)
	_link()


func _center(i: int) -> float:
	return -14.0 + (float(i) + 0.5) * CELL


func _floor(f: int) -> void:
	# lo que quita suelo: los huecos del forjado, las rampas que salen de esta planta y los muebles (una casilla por mueble)
	var no := M.holes(f)
	for s: Dictionary in M.STAIRS:
		if absf((s.a as Vector3).y - M.floor_y(f)) < 0.01:
			no.append(M.stair_rect(s))
	var taken := _prop_cells(f)
	for ix in _nx:
		var x := _center(ix)
		for iz in range(10, 46):
			var z := _center(iz)
			if taken.has(Vector2i(ix, iz)):
				continue
			var door := _in_door(f, x, z)
			if door == "" and not _in_room(f, x, z):
				continue
			var hole := false
			for h: Array in no:
				hole = hole or M.in_rect(h, x, z, 0.2)
			if hole:
				continue
			_add(Vector3i(ix, f, iz), Vector3(x, M.floor_y(f), z), door)


func _in_room(f: int, x: float, z: float) -> bool:
	for id: String in M.ROOMS:
		if int(M.ROOMS[id].f) == f and M.in_rect(M.ROOMS[id].r, x, z, -WALL_GAP):
			return true
	return false


func _in_door(f: int, x: float, z: float) -> String:
	for d: Dictionary in M.DOORS:
		var p: Vector3 = d.p
		if d.has("stairs") or M.floor_of(p.y) != f:
			continue
		var across := absf(x - p.x) if d.axis == "x" else absf(z - p.z)
		var along := absf(z - p.z) if d.axis == "x" else absf(x - p.x)
		if across < WALL_GAP + 0.1 and along < M.DOOR_W * 0.5 - 0.3:
			return d.id
	return ""


func _prop_cells(f: int) -> Dictionary:
	var out := {}
	for p: Dictionary in M.PROPS:
		var c: Vector3 = p.p
		if M.floor_of(c.y) != f:
			continue
		var b: Vector2 = p.box
		var r := int(ceil((b.length() + PROP_GAP * 1.5) / CELL)) + 1
		var yaw := deg_to_rad(float(p.yaw))
		var ix := int(floor((c.x + 14.0) / CELL))
		var iz := int(floor((c.z + 14.0) / CELL))
		for i in range(ix - r, ix + r + 1):
			for j in range(iz - r, iz + r + 1):
				var d := Vector2(_center(i) - c.x, _center(j) - c.z).rotated(yaw)
				if absf(d.x) < b.x + PROP_GAP and absf(d.y) < b.y + PROP_GAP:
					out[Vector2i(i, j)] = true
	return out


func _ramp(i: int) -> void:
	var s: Dictionary = M.STAIRS[i]
	var r := M.stair_rect(s)
	for ix in _nx:
		for iz in range(10, 46):
			var x := _center(ix)
			var z := _center(iz)
			var along_x := absf((s.a as Vector3).x - (s.b as Vector3).x) > 0.01
			var mid := (s.a as Vector3).z if along_x else (s.a as Vector3).x
			if not M.in_rect(r, x, z) or absf((z if along_x else x) - mid) > 0.55:
				continue
			_add(Vector3i(ix, 10 + i, iz), Vector3(x, M.stair_y(s, x, z), z), _stair_door(s.id))


func _stair_door(id: String) -> String:
	for d: Dictionary in M.DOORS:
		if d.get("stairs", "") == id:
			return d.id
	return ""


func _add(k: Vector3i, p: Vector3, door: String) -> void:
	var n := _id.size()
	_id[k] = n
	_a.add_point(n, p)
	if door != "":
		if not _door_pts.has(door):
			_door_pts[door] = []
		_door_pts[door].append(n)
		_a.set_point_disabled(n, true)


func _link() -> void:
	for k: Vector3i in _id:
		for d in [Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 0, -1)]:
			var q: Vector3i = k + d
			if not _id.has(q):
				continue
			# en diagonal, solo si no se roza una esquina
			if d.x != 0 and d.z != 0 and not (_id.has(k + Vector3i(d.x, 0, 0)) and _id.has(k + Vector3i(0, 0, d.z))):
				continue
			_a.connect_points(_id[k], _id[q])
	# los dos extremos de cada rampa, con el suelo de al lado
	for i in M.STAIRS.size():
		var s: Dictionary = M.STAIRS[i]
		for end: Vector3 in [s.a, s.b]:
			var f := M.floor_of(end.y)
			var off: Vector3 = (end - (s.b if end == s.a else s.a)).normalized()
			off.y = 0.0
			for k: Vector3i in _id:
				if k.y != 10 + i or absf((_a.get_point_position(_id[k]) as Vector3).y - end.y) > 0.35:
					continue
				for dx in range(-2, 3):
					for dz in range(-2, 3):
						var q := Vector3i(k.x + dx, f, k.z + dz)
						# solo de frente: por el costado de la rampa no se sube
						if _id.has(q) and (_a.get_point_position(_id[q]) - end).dot(off) > 0.0 and absf(Vector2(dx, dz).dot(Vector2(-off.z, off.x).normalized())) < 1.1:
							_a.connect_points(_id[k], _id[q])


func open_door(id: String) -> void:
	for n: int in _door_pts.get(id, []):
		_a.set_point_disabled(n, false)


## El punto de la rejilla más cercano. Casi siempre es la propia casilla: se mira antes de buscar en todas.
func closest(p: Vector3) -> Vector3:
	var f := M.floor_of(p.y)
	if absf(p.y - M.floor_y(f)) < 0.2:
		var k := Vector3i(int(floor((p.x + 14.0) / CELL)), f, int(floor((p.z + 14.0) / CELL)))
		if _id.has(k) and not _a.is_point_disabled(_id[k]):
			return _a.get_point_position(_id[k])
	return _a.get_point_position(_a.get_closest_point(p))


func reachable(a: Vector3, b: Vector3) -> bool:
	return not path(a, b).is_empty()


## El camino de a a b, ya estirado (solo las esquinas). Vacío si no se puede.
func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var ia := _a.get_closest_point(a)
	var ib := _a.get_closest_point(b)
	if ia < 0 or ib < 0:
		return PackedVector3Array()
	var raw := _a.get_point_path(ia, ib)
	if raw.is_empty():
		return raw
	var out := PackedVector3Array()
	var i := 0
	while i < raw.size() - 1:
		var j := mini(i + 14, raw.size() - 1)
		while j > i + 1 and not clear(raw[i], raw[j]):
			j -= 1
		out.append(raw[j])
		i = j
	if out.is_empty():
		out.append(raw[raw.size() - 1])
	return out


## Si se puede ir recto de a a b por la misma planta sin pisar fuera de la rejilla.
func clear(a: Vector3, b: Vector3) -> bool:
	if absf(a.y - b.y) > 0.05:
		return false
	var f := M.floor_of(a.y)
	var n := int(ceil(a.distance_to(b) / 0.2))
	for i in n + 1:
		var p := a.lerp(b, float(i) / float(maxi(n, 1)))
		var k := Vector3i(int(floor((p.x + 14.0) / CELL)), f, int(floor((p.z + 14.0) / CELL)))
		if not _id.has(k) or _a.is_point_disabled(_id[k]):
			return false
	return true


func size() -> int:
	return _id.size()
