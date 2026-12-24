## Taller · interior de la pieza del torno (taladrado, mandrinado y roscado interior).
##
## Vista desde la pared, un agujero es una pieza exterior con el radio al revés. Este módulo ES el torno de lathe.gd con
## el perfil en la coordenada espejo ρ = R0 − r (R0, el radio del bruto): ρ = R0 donde no hay agujero, ρ = R0 − ri donde lo
## hay y ρ = 0 donde ya no queda material. Una barra que agranda el agujero (r crece) baja ρ, igual que una de cilindrar
## baja r por fuera. Así el estampado por vuelta, las crestas de avance, la rugosidad y la V de la rosca son exactamente
## los mismos del exterior, con la geometría «mirror» de lathe_tools.gd.
## Aquí solo está lo que el espejo cambia: el volumen de cada anillo (π·(r1² − r0²) en radios de verdad), los anillos que
## se quedan sin pared, la rugosidad de la pared taladrada y los choques de la barra, que tiene material a los dos lados.
##
## No se usa solo: lo crea lathe.gd (host) la primera vez que monta una herramienta de interior y es él quien mueve la
## máquina; el cabezal, la cola y las alarmas de esta copia no se tocan.
extends "res://core/taller/lathe.gd"

## Agujero que atraviesa el cuerpo del plato detrás de las garras (Ø52: estimación, el paso de barra habitual de un
## plato Ø200)
const CHUCK_HOLE_R := 26.0

var host: Object  # el torno (lathe.gd) dueño de la pieza; solo durante attach y cut_at (si no, se retendrían en círculo)
var _host_ref: WeakRef
var _shapes: Array[PackedFloat64Array] = []  # plaquita o broca, barra y bloque, en el espejo y relativos a la punta
var _shapes_opp: Array[PackedFloat64Array] = []  # los mismos vistos desde la pared de enfrente (dr real)
var _nose_in := true  # false en las brocas, que no tienen radio de punta
var _wall_ra := {}  # geometría → Ra fijo de la pared (brocas)
var _ri := PackedFloat64Array()  # radio interior por anillo, para profile()


## Prepara el interior de la pieza del torno h (con su misma rejilla).
func attach(h: Object) -> void:
	_host_ref = weakref(h)
	host = h
	_ri.resize(_n)
	_ri.fill(0.0)
	_raw_ra = 0.0
	_ra.fill(0.0)
	for i in _n:
		if host._r[i] <= 0.0:
			drop_ring(i)
	host = null


## Monta la herramienta de interior t (la ficha del catálogo, con su «mirror»).
func mount(t: Dictionary) -> void:
	var m: Dictionary = t["mirror"]
	set_tool(m)
	_nose_in = not t.get("drill", false)
	if not _nose_in:
		_wall_ra[_gi] = LatheTools.DRILL_WALL_RA_UM
	_shapes.clear()
	_shapes_opp.clear()
	for key in ["insert_poly", "holder_poly", "block_poly"]:
		var p: PackedFloat64Array = m[key]
		if p.size() < 6:
			continue
		_shapes.append(p)
		var q := p.duplicate()
		for k in range(1, q.size(), 2):
			q[k] = -q[k]
		_shapes_opp.append(q)


## Estampa la herramienta con la punta teórica real en (r, z) y avance (dr, dz). Devuelve el volumen arrancado (mm³).
func cut_at(r: float, z: float, dr: float, dzv: float, f_rev: float, thread: bool) -> float:
	_p_thread = thread
	host = _host_ref.get_ref()
	var dv := _stamp(_r_stock - r + _c_dr, z + _c_dz, -dr, dzv, f_rev)
	for i in range(_st_lo, _st_hi + 1 if _st_lo >= 0 else -1):
		_ri[i] = minf(_r_stock - _r[i], _r_stock)
		if _ri[i] >= host._r[i] - 1e-9 and host._r[i] > 0.0:
			host.drop_wall(i)  # la barra ha atravesado la pared: ese anillo ya no existe
			drop_ring(i)
	host = null
	return dv


## Marca con el tipo de pasada los anillos del último estampado en (r, z).
func mark_pass(r: float, z: float, kind: int) -> void:
	var cr := _r_stock - r + _c_dr
	for i in range(_st_lo, _st_hi + 1):
		if _src_g[i] == _gi and _src_cr[i] == cr and _src_cz[i] == z + _c_dz:
			_pass[i] = kind


## El anillo i se ha quedado sin material.
func drop_ring(i: int) -> void:
	_r[i] = 0.0
	_ri[i] = 0.0
	_ra[i] = 0.0
	_pass[i] = PASS_RAW
	_src_g[i] = -1
	_mark_changed(i, i, 0.0)


## Radio del agujero en el anillo i (0: macizo).
func ri(i: int) -> float:
	return _ri[i]


## Añade a p (el perfil del torno) el interior: ri, ri_ra y ri_pass, y junta los anillos cambiados.
func add_to_profile(p: Dictionary) -> void:
	var own := profile()
	p["ri"] = _ri
	p["ri_ra"] = _ra
	p["ri_pass"] = _pass
	var a: Vector2i = p["dirty"]
	var b: Vector2i = own["dirty"]
	if b.x >= 0:
		p["dirty"] = b if a.x < 0 else Vector2i(mini(a.x, b.x), maxi(a.y, b.y))


func _is_bore() -> bool:
	return true


## Volumen que se quita al anillo i al pasar de ρ = old a ρ = e, en r² y sin contar lo que ya no era pared.
func _ring_term(i: int, old: float, e: float) -> float:
	var ro: float = host._r[i]
	var r0 := minf(_r_stock - old, ro)
	var r1 := minf(_r_stock - e, ro)
	return r1 * r1 - r0 * r0


## En la pared que deja una broca no hay crestas que medir: Ra típico del taladrado.
func _ra_window(c: int) -> float:
	if _wall_ra.has(_src_g[c]):
		return _wall_ra[_src_g[c]]
	return super(c)


# ─── choques ───


## Cuánto se mete ya la herramienta en el material y en los amarres (r, z: punta real).
func depth_at(r: float, z: float) -> PackedFloat64Array:
	var dm := 0.0
	var df := 0.0
	if _outside(r, z, r, z):
		return PackedFloat64Array([0.0, 0.0])
	for k in _shapes.size():
		for side in 2:
			var ch := _lower_hull(_shapes[k] if side == 0 else _shapes_opp[k])
			var orr := _r_stock - r if side == 0 else _r_stock + r
			dm = maxf(dm, _chain_depth(ch, z, orr))
			df = maxf(df, _jaw_depth(ch, z, orr))
	return PackedFloat64Array([dm, df])


## Qué toca la herramienta barrida entre dos posiciones reales de la punta: «material», «chuck», «tailstock» o «».
func sweep_at(ra: float, za: float, rb: float, zb: float, tol_mat: float, tol_fix: float) -> String:
	if _outside(ra, za, rb, zb):
		return ""
	for side in 2:
		var s := -1.0 if side == 0 else 1.0
		var chains: Array[PackedFloat64Array] = []
		if side == 0 and _nose_in:
			chains.append(_capsule_chain(za + _c_dz, _r_stock - ra + _c_dr, zb + _c_dz, _r_stock - rb + _c_dr, _re))
		for p in (_shapes if side == 0 else _shapes_opp):
			chains.append(_swept_chain(p, za, _r_stock + s * ra, zb, _r_stock + s * rb))
		for ch in chains:
			if _chain_hits_material(ch, 0.0, 0.0, tol_mat):
				return "material"
			if _jaw_depth(ch, 0.0, 0.0) > tol_fix:
				return "chuck"
	if _tailstock and minf(za, zb) + _z_reach() > _z_face:
		return "tailstock"
	return ""


## ¿El cuerpo (la barra y el bloque; la broca, solo el bloque) toca la pieza con la punta en (r, z)?
func body_hits(r: float, z: float) -> bool:
	for k in range(1, _shapes.size()):
		if _chain_hits_material(_lower_hull(_shapes[k]), z, _r_stock - r):
			return true
		if _chain_hits_material(_lower_hull(_shapes_opp[k]), z, _r_stock + r):
			return true
	return false


## ¿Toca el plato (sus garras o el borde del agujero del cuerpo) o el contrapunto?
func fixture_at(r: float, z: float) -> String:
	if _tailstock and z + _z_reach() > _z_face:
		return "tailstock"
	if z > _z_jaw or _outside(r, z, r, z):
		return ""
	for k in _shapes.size():
		if _jaw_depth(_lower_hull(_shapes[k]), z, _r_stock - r) > TOL or _jaw_depth(_lower_hull(_shapes_opp[k]), z, _r_stock + r) > TOL:
			return "chuck"
	return ""


## Hasta dónde llega la herramienta detrás de la punta.
func _z_reach() -> float:
	var m := 0.0
	for p in _shapes:
		for k in range(0, p.size(), 2):
			m = maxf(m, p[k])
	return m


## ¿La herramienta barrida pasa toda por fuera de la pieza y de las garras (delante de la cara o por encima)?
func _outside(ra: float, za: float, rb: float, zb: float) -> bool:
	var low := INF
	var zmin := INF
	for p in _shapes_opp:  # dr real
		for k in range(0, p.size(), 2):
			low = minf(low, p[k + 1])
			zmin = minf(zmin, p[k])
	if minf(za, zb) + zmin > _z_face + 0.5 * _dz:
		return true
	var top := _r_stock if minf(za, zb) + zmin > _z_jaw else 0.5 * float(_m["chuck_d"])
	return minf(ra, rb) + low > top


## Penetración de la cadena (en el espejo) en las garras, que dejan libre el radio del bruto, y en el cuerpo del plato,
## que tiene un agujero de CHUCK_HOLE_R.
func _jaw_depth(ch: PackedFloat64Array, oz: float, orr: float) -> float:
	var z0 := ch[0] + oz
	var d := 0.0
	var z_body := _z_jaw - float(_m["jaw_len"])
	for lim in [[_z_jaw, _r_stock], [z_body, CHUCK_HOLE_R]]:
		var z_end: float = lim[0]
		if z0 >= z_end:
			continue
		var low := INF
		for k in range(0, ch.size(), 2):
			if ch[k] + oz <= z_end:
				low = minf(low, ch[k + 1] + orr)
		if ch[ch.size() - 2] + oz > z_end:
			low = minf(low, _poly_eval(ch, z_end - oz, false) + orr)
		d = maxf(d, (_r_stock - low) - float(lim[1]))
	return maxf(d, 0.0)
