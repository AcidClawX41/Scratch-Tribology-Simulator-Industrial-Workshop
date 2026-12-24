## Afiladora 3D · la MR-13B (VEVOR / SucceBuy), la afiladora de brocas amarilla de sobremesa, hecha a partir de las fotos
## del anuncio y del dibujo de piezas de su manual (sharpening_machines.gd → SRC_MR13B y SRC_LAYOUT_MR13B). Sin logotipos.
##
## De izquierda a derecha: torre con el interruptor y, delante, el ajuste del alma («WEB DIAMETER»: un anillo para la
## pinza y un botón con números del 3 al 13); el cuerpo con la tapa curva, el asa y las rejillas; y el cabezal negro de la
## muela, con el puerto del ángulo de punta delante (gira sobre una escala de 95° a 135°) y el de afinar el alma arriba
## (con el pasador en sus cinco agujeros numerados). Encima de la mesa, las 11 pinzas ER20.
##
## Medidas: 32 × 18 × 19 cm y muela de Ø78 × 10 mm (fichas). El resto de las cotas son de dibujo: ESTIMACIÓN.
## La muela tiene el eje horizontal (a lo largo de X) y trabaja con el canto. La broca llega horizontal por el puerto de
## delante: su eje forma con el canto la mitad del ángulo de punta, y así un labio queda apoyado a todo lo largo.
##
## Estado propio (además del de la escena): station («mesa», «alinear», «punta» o «alma»: dónde está la pinza), dial (el
## número del botón), pin (posición del pasador), power (interruptor) y collet_mm (la pinza puesta). Sin ellos, la
## broca va en el puerto del ángulo de punta, como en las demás máquinas.
extends RefCounted

const Parts = preload("res://app/taller/sharpen3d/parts.gd")
const Shapes = preload("res://app/taller/lathe3d/shapes.gd")
const FONT = preload("res://assets/fonts/space-mono-latin-400-normal.woff2")

const HOUSING_LAYER := 2  # capa de la carcasa: la vista «seccion» de las brocas no la dibuja
const MACHINE_ID := "mrcm_mr_13b"

const YELLOW := Color("#E2A31B")
const BLACK := Color("#1B1C1F")
## Sección del cuerpo (plano z, y): espalda recta, techo plano y frente curvo (elipse de semiejes ARCH_R).
const Y0 := 0.022
const Y_TOP := 0.15
const Z_BACK := -0.07
const ARCH_C := Vector2(-0.005, 0.085)
const ARCH_R := Vector2(0.08, 0.065)
const X_BODY := Vector2(-0.1, 0.052)
const X_LEFT := -0.158
const X_RIGHT := 0.156
## Centro de la muela y del anillo de alinear, y techo del cabezal.
const WHEEL_C := Vector3(0.1, 0.078, -0.012)
const ALIGN_C := Vector3(-0.129, 0.103, 0.065)
const HEAD_TOP := 0.141
const PORT_S := 0.036  # distancia de la punta de la broca al soporte del puerto (m)
const COLLETS := [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]
const PIN_HOLES := { "4-5": [4, 5], "3-4": [3, 4], "3": [3], "1-2": [1, 2] }
const BLEND_STEP := 0.045  # avance por fotograma del viaje de la pinza de un puerto a otro (dibujo)


static func build(parent: Node3D, view: Dictionary, mobile: bool) -> Dictionary:
	var root := Parts.node(parent, "AfiladoraMR13B")
	var paint := Parts.mat(YELLOW, 0.05, 0.38)
	var black := Parts.mat(BLACK, 0.25, 0.5)
	var rubber := Parts.mat(Color("#101113"), 0.0, 0.85)
	var chrome := Parts.mat(Color("#D9DDE2"), 1.0, 0.14)
	var steel := Parts.mat(Color("#B9BEC5"), 1.0, 0.3)
	var hole := Parts.mat(Color("#050506"), 0.0, 0.95)
	var m := { "paint": paint, "black": black, "rubber": rubber, "chrome": chrome, "steel": steel, "hole": hole }
	var housing := Parts.node(root, "Carcasa")
	_build_body(housing, m)
	var moving := _build_tower(housing, m)
	moving.merge(_build_head(housing, m))
	_set_layer(housing, 1 << (HOUSING_LAYER - 1))
	var wheel := _build_wheel(root, view, m)
	var bracket := _build_bracket(root, m)
	# La marca fija de la escala, en la placa: la dirección del eje con la punta de 118°
	var tip := WHEEL_C + Vector3(0.0, 0.0, Parts.num(wheel, "radius", 0.039)) + Vector3(cos(deg_to_rad(59.0)), 0.0, sin(deg_to_rad(59.0))) * 0.0615
	var mark := Parts.box(root, Vector3(-0.0007, 0.0, -0.0035), Vector3(0.0007, 0.0006, 0.0035), Parts.mat(Color("#E4392B"), 0.0, 0.5), 0.0, "MarcaAngulo")
	mark.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(31.0)), Vector3(tip.x, Y0 + 0.0004, tip.z))
	var chuck := _build_chuck(root, m)
	var collets := _build_collets(root, m, mobile)
	return {
		"kind": "afilabrocas", "model": MACHINE_ID, "root": root, "wheels": [wheel], "chuck": chuck, "bracket": bracket,
		"dial": moving["dial"], "rocker": moving["rocker"], "pins": moving["pins"], "holes": moving["holes"],
		"collets": collets, "station": "", "from": Transform3D.IDENTITY, "blend": 0.0, "last": Transform3D.IDENTITY,
		"cam": {
			"general": { "target": Vector3(0.0, 0.07, 0.05), "yaw": -24.0, "pitch": 26.0, "distance": 0.68 },
			"filo": { "yaw": -22.0, "pitch": 16.0, "distance": 0.1 },
			"alineador": { "target": ALIGN_C + Vector3(0.0, 0.0, 0.01), "yaw": -34.0, "pitch": 34.0, "distance": 0.24 },
			"angulo": { "target": Vector3(0.124, 0.028, 0.074), "yaw": 20.0, "pitch": 54.0, "distance": 0.15 },
			"alma": { "target": Vector3(0.1, 0.15, -0.012), "yaw": 18.0, "pitch": 46.0, "distance": 0.27 },
			"interruptor": { "target": Vector3(-0.129, 0.14, -0.03), "yaw": -20.0, "pitch": 48.0, "distance": 0.24 },
			"pinzas": { "target": Vector3(-0.03, 0.01, 0.16), "yaw": 0.0, "pitch": 48.0, "distance": 0.34 },
		},
	}


# ───────────────────────────── carcasa ─────────────────────────────


static func _build_body(housing: Node3D, m: Dictionary) -> void:
	var plate := Parts.box(housing, Vector3(-0.16, 0.014, -0.088), Vector3(0.16, Y0, 0.088), m["black"], 0.002, "Placa")
	plate.name = "Placa"
	for fx: float in [-0.135, 0.135]:
		for fz: float in [-0.066, 0.066]:
			var cone := CylinderMesh.new()
			cone.bottom_radius = 0.0125
			cone.top_radius = 0.017
			cone.height = 0.014
			cone.radial_segments = 24
			Parts.mesh_node(housing, cone, m["rubber"], Transform3D(Basis.IDENTITY, Vector3(fx, 0.007, fz)), "Pata")
	# Cuerpo del motor: la sección extruida, y encima la tapa curva (un poco más gruesa: se ve la junta)
	Parts.mesh_node(housing, _extrude(_body_section(0.0, Z_BACK, Y0), X_BODY.x, X_BODY.y), m["paint"], Transform3D.IDENTITY, "Cuerpo")
	Parts.mesh_node(housing, _extrude(_body_section(0.0014, -0.012, 0.07), X_BODY.x + 0.003, X_BODY.y - 0.001), m["paint"],
		Transform3D.IDENTITY, "TapaCurva")
	# Placa del nombre, pegada a la curva
	Parts.mesh_node(housing, _arch_patch(0.0021, 34.0, 62.0, -0.052, 0.012), m["black"], Transform3D.IDENTITY, "PlacaNombre")
	_arch_text(housing, "DRILL BIT GRINDER", 41.0, -0.02, 0.0052)
	Parts.mesh_node(housing, _arch_patch(0.0023, 49.5, 50.1, -0.047, 0.007), Parts.mat(Color("#D7D9DC"), 0.0, 0.6),
		Transform3D.IDENTITY, "Filete")
	# Asa cromada
	var path := PackedVector3Array()
	var z := -0.04
	path.append(Vector3(-0.076, Y_TOP - 0.002, z))
	for k in 9:
		var a := PI - PI * 0.5 * float(k) / 8.0
		path.append(Vector3(-0.064 + 0.012 * cos(a), 0.174 + 0.012 * sin(a), z))
	for k in 9:
		var a2 := PI * 0.5 - PI * 0.5 * float(k) / 8.0
		path.append(Vector3(0.02 + 0.012 * cos(a2), 0.174 + 0.012 * sin(a2), z))
	path.append(Vector3(0.032, Y_TOP - 0.002, z))
	Parts.mesh_node(housing, _tube(path, 0.0045, 18), m["chrome"], Transform3D.IDENTITY, "Asa")
	# Rejillas de atrás: tres filas de ranuras verticales
	var slots: Array = []
	for row in 3:
		for k in 17:
			slots.append(Rect2(-0.082 + 0.0074 * float(k), 0.062 + 0.026 * float(row), 0.0026, 0.02))
	Parts.mesh_node(housing, _back_slots(slots, Z_BACK - 0.0003), m["hole"], Transform3D.IDENTITY, "Rejillas")
	for sx: float in [-0.07, 0.024]:
		for side: float in [-1.0, 1.0]:
			var zz := Z_BACK if side < 0.0 else ARCH_C.x + ARCH_R.x
			Parts.rod(housing, Vector3(sx, 0.036, zz), Vector3(sx, 0.036, zz + side * 0.0022), 0.0042, m["black"], 20, "Tornillo")


## Torre de la izquierda: interruptor, señal de tensión, enchufe y el ajuste del alma en su escalón.
static func _build_tower(housing: Node3D, m: Dictionary) -> Dictionary:
	var x1 := X_BODY.x - 0.0006
	Parts.box(housing, Vector3(X_LEFT, Y0, Z_BACK), Vector3(x1, 0.148, 0.004), m["paint"], 0.003, "Torre")
	Parts.box(housing, Vector3(X_LEFT, Y0, -0.01), Vector3(x1, 0.072, ARCH_C.x + ARCH_R.x), m["paint"], 0.003, "Escalon")
	# Interruptor rojo basculante (0/1)
	Parts.box(housing, Vector3(-0.144, 0.147, -0.056), Vector3(-0.115, 0.1505, -0.034), m["black"], 0.001, "MarcoInterruptor")
	var rocker := Parts.node(housing, "Interruptor", Transform3D(Basis.IDENTITY, Vector3(-0.1295, 0.1515, -0.045)))
	var red := Parts.mat(Color("#C4161C"), 0.0, 0.3)
	red.emission = Color("#FF2A22")
	Parts.box(rocker, Vector3(-0.0115, -0.003, -0.008), Vector3(0.0115, 0.003, 0.008), red, 0.0012)
	_text(rocker, "I", Transform3D(_up_basis(), Vector3(-0.006, 0.0032, 0.0)), 0.006)
	_text(rocker, "0", Transform3D(_up_basis(), Vector3(0.006, 0.0032, 0.0)), 0.006)
	Parts.box(housing, Vector3(-0.151, 0.1475, -0.026), Vector3(-0.107, 0.1484, -0.012), m["black"], 0.0, "RotuloAlma")
	_text(housing, "WEB DIAMETER ▼", Transform3D(_up_basis(), Vector3(-0.129, 0.1487, -0.019)), 0.0042)
	# Señal de tensión en la cara del extremo
	_warning_sign(housing, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(X_LEFT - 0.0004, 0.098, -0.034)), 0.03, m)
	# Enchufe con fusible, atrás
	Parts.box(housing, Vector3(-0.146, 0.034, Z_BACK - 0.003), Vector3(-0.112, 0.082, Z_BACK + 0.001), m["black"], 0.0028, "Enchufe")
	Parts.box(housing, Vector3(-0.141, 0.054, Z_BACK - 0.0036), Vector3(-0.117, 0.076, Z_BACK - 0.002), m["hole"], 0.0, "Hueco")
	for px: float in [-0.135, -0.129, -0.123]:
		Parts.box(housing, Vector3(px - 0.001, 0.062, Z_BACK - 0.0046), Vector3(px + 0.001, 0.068, Z_BACK - 0.003), m["steel"], 0.0, "Patilla")
	# Ajuste del alma: base, taco, anillo de la pinza y botón con los números
	var c := ALIGN_C
	Parts.box(housing, Vector3(c.x - 0.022, 0.071, 0.006), Vector3(c.x + 0.022, 0.08, c.z + 0.009), m["black"], 0.0015, "BaseAlinear")
	Parts.box(housing, Vector3(c.x - 0.022, 0.078, 0.008), Vector3(c.x - 0.007, 0.112, 0.036), m["black"], 0.0015, "Taco")
	Parts.box(housing, Vector3(c.x - 0.008, 0.078, 0.008), Vector3(c.x + 0.02, 0.118, 0.032), m["black"], 0.0015, "Tope")
	Parts.mesh_node(housing, _plate_with_hole(0.022, c.y - 0.074, 0.0158, 0.018), m["black"],
		Transform3D(Basis.IDENTITY, Vector3(c.x, c.y, c.z)), "AnilloAlinear")
	var dial := Parts.node(housing, "BotonAlma", Transform3D(Basis.IDENTITY, Vector3(c.x + 0.005, 0.118, 0.021)))
	Parts.rod(dial, Vector3.ZERO, Vector3(0, 0.005, 0), 0.007, m["black"], 24)
	Parts.mesh_node(dial, Parts.knurled(0.004, 0.016, 0.0135, 0.0004), m["black"], Transform3D.IDENTITY, "Moleteado")
	for n: int in COLLETS:
		if n % 2 == 1:
			var b := Basis(Vector3.UP, -_dial_angle(float(n)))
			_text(dial, str(n), Transform3D(b * _up_basis(), b * Vector3(0.0, 0.0163, 0.0092)), 0.0042)
	Parts.box(housing, Vector3(c.x - 0.006, 0.1135, 0.028), Vector3(c.x + 0.016, 0.1185, 0.043), m["black"], 0.001, "Repisa")
	Parts.box(housing, Vector3(c.x + 0.0042, 0.1184, 0.0355), Vector3(c.x + 0.0058, 0.1192, 0.0425), Parts.mat(Color("#E4392B"), 0.0, 0.5), 0.0, "Indice")
	return { "dial": dial, "rocker": rocker }


## Cabezal de la muela (a la derecha): techo con el puerto de afinar el alma, sus agujeros numerados y las tapas.
static func _build_head(housing: Node3D, m: Dictionary) -> Dictionary:
	var x0 := X_BODY.y
	var c := WHEEL_C
	Parts.box(housing, Vector3(x0, Y0, Z_BACK), Vector3(x0 + 0.005, HEAD_TOP, 0.03), m["black"], 0.001, "Tabique")
	Parts.box(housing, Vector3(x0, 0.129, Z_BACK), Vector3(X_RIGHT, HEAD_TOP, 0.046), m["black"], 0.002, "Techo")
	Parts.box(housing, Vector3(x0 + 0.002, 0.118, 0.034), Vector3(X_RIGHT - 0.002, 0.131, 0.0465), m["black"], 0.0015, "Visera")
	_text(housing, "GRIND POINT ANGLE ▼", Transform3D(Basis.IDENTITY, Vector3(0.104, 0.1265, 0.0468)), 0.0046)
	# Tapa de la muela: detrás y en el extremo, con ranuras y su tornillo de mano (delante queda abierta, como en la real)
	Parts.box(housing, Vector3(x0 + 0.004, Y0, Z_BACK), Vector3(X_RIGHT, 0.13, Z_BACK + 0.004), m["black"], 0.001, "TapaTrasera")
	Parts.box(housing, Vector3(X_RIGHT - 0.004, Y0, Z_BACK), Vector3(X_RIGHT, 0.13, 0.004), m["black"], 0.001, "TapaExtremo")
	var slots: Array = []
	var gray := Parts.mat(Color("#5B6068"), 0.3, 0.7)
	for row in 3:
		for k in 8:
			slots.append(Rect2(0.068 + 0.0074 * float(k), 0.05 + 0.024 * float(row), 0.0026, 0.018))
	Parts.mesh_node(housing, _back_slots(slots, Z_BACK - 0.0003), gray, Transform3D.IDENTITY, "RanurasTapa")
	Parts.mesh_node(housing, Parts.knurled(0.0, 0.012, 0.009, 0.0005), m["black"],
		Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.14, 0.078, Z_BACK)), "TornilloTapa")
	# Puerto de afinar el alma: anillo moleteado con un escalón, y su ajuste de centrado
	var port := Parts.node(housing, "PuertoAlma", Transform3D(Basis.IDENTITY, Vector3(c.x, HEAD_TOP, c.z)))
	Parts.mesh_node(port, _ring(0.0, 0.012, 0.0158, 0.0205), m["black"], Transform3D.IDENTITY, "Anillo")
	_text(housing, "GRIND LIP RELIEF", Transform3D(_up_basis(), Vector3(0.104, HEAD_TOP + 0.0004, 0.036)), 0.0042)
	Parts.mesh_node(housing, Parts.knurled(0.0, 0.011, 0.0085, 0.0004), m["black"],
		Transform3D(Basis.IDENTITY, Vector3(0.07, HEAD_TOP, -0.045)), "AjusteCentro")
	_text(housing, "WEB THINNING", Transform3D(_up_basis(), Vector3(0.12, HEAD_TOP + 0.0004, -0.058)), 0.0036)
	_warning_sign(housing, Transform3D(_up_basis(), Vector3(0.144, HEAD_TOP + 0.0005, -0.036)), 0.011, m)
	# Los cinco agujeros del pasador, en arco junto al puerto, con su número; el pasador ocupa los de la posición elegida
	var holes := {}
	for n in range(1, 6):
		var a := deg_to_rad(-34.0 + 17.0 * float(n - 1))
		var p := Vector3(c.x + 0.0262 * cos(a), HEAD_TOP, c.z + 0.0262 * sin(a))
		holes[n] = p
		Parts.rod(housing, p, p + Vector3(0, 0.0003, 0), 0.0017, m["hole"], 14, "Agujero%d" % n)
		var q := Vector3(c.x + 0.0322 * cos(a), HEAD_TOP + 0.0005, c.z + 0.0322 * sin(a))
		_text(housing, str(n), Transform3D(_up_basis(), q), 0.0046)
	var pins: Array = []
	for k in 2:
		pins.append(Parts.rod(housing, Vector3.ZERO, Vector3(0, 0.009, 0), 0.0015, m["chrome"], 14, "Pasador%d" % (k + 1)))
	return { "pins": pins, "holes": holes }


# ───────────────────────────── muela, soporte y pinza ─────────────────────────────


static func _build_wheel(root: Node3D, view: Dictionary, m: Dictionary) -> Dictionary:
	var w: Dictionary = {}
	for x in view.get("wheels", []):
		if x is Dictionary:
			w = x
			if bool(x.get("selected", false)):
				break
	var r := Parts.num(w, "d_mm", 78.0) / 2000.0
	var width := Parts.num(w, "width_mm", 10.0) / 1000.0
	var hw := width * 0.5
	var bore := 0.00635
	var rim_in := r - 0.0035
	var pivot := Parts.node(root, "Muela_disco", Transform3D(Basis.IDENTITY, WHEEL_C))
	# Cuerpo de metal con el abrasivo en el canto y en el borde biselado de la cara
	var prof := PackedVector2Array([Vector2(-hw, bore), Vector2(-hw, r), Vector2(hw - 0.0008, r), Vector2(hw, r - 0.0014),
		Vector2(hw, rim_in - 0.004), Vector2(hw - 0.002, rim_in - 0.006), Vector2(hw - 0.002, bore), Vector2(-hw, bore)])
	var mat := Parts.wheel_material(w, 4, r, width, bore)
	mat.set_shader_parameter("rim_in_mm", rim_in * 1000.0)
	# El abrasivo se ve gris en las fotos (electrodepositado), no ámbar como el CBN de las demás muelas
	mat.set_shader_parameter("grain_color", Color("#8B8880"))
	mat.set_shader_parameter("grain_dark", Color("#4A4843"))
	var surf := Parts.mesh_node(pivot, Parts.revolve(prof, 96), mat, Transform3D.IDENTITY, "Superficie")
	Parts.rod(root, WHEEL_C + Vector3(-0.044, 0, 0), WHEEL_C + Vector3(hw + 0.004, 0, 0), 0.006, m["steel"], 24, "Eje")
	# Ventilador de chapa en la cara de fuera, con su tornillo; girando deprisa solo se ve un disco borroso
	var fan := Parts.node(pivot, "Ventilador", Transform3D(Basis.IDENTITY, Vector3(hw, 0, 0)))
	var tin := Parts.mat(Color("#C9CED4"), 0.85, 0.35, true)
	Parts.mesh_node(fan, _fan(9, 0.008, 0.029, 0.007), tin, Transform3D.IDENTITY, "Aspas")
	var fan_blur := Parts.mesh_node(pivot, Parts.revolve(PackedVector2Array([Vector2(hw + 0.004, 0.0), Vector2(hw + 0.004, 0.029)]), 48),
		Parts.glass(Color("#C9CED4"), 0.22, 0.5), Transform3D.IDENTITY, "VentiladorGirando")
	fan_blur.visible = false
	Parts.mesh_node(pivot, Parts.x_cylinder(hw, hw + 0.011, 0.0075, 24), m["black"], Transform3D.IDENTITY, "TornilloMuela")
	return {
		"position": "disco", "view": w, "pivot": pivot, "mesh": surf, "mat": mat, "radius": r, "width": width,
		"center": WHEEL_C, "axis": Vector3.RIGHT, "spin": 1.0, "angle": 0.0, "grind": "periferia",
		"rpm": Parts.num(w, "rpm", Parts.num(view, "rpm", 4400.0)), "wet": false, "honing": false, "shader": "muela",
		"selected": true, "handle_side": 1.0, "spinner": fan, "spinner_blur": fan_blur,
	}


## Soporte del puerto del ángulo de punta: gira alrededor de la vertical que pasa por el contacto. Su marco: origen en
## esa vertical (a la altura de la mesa) y +Z hacia fuera, a lo largo del eje de la broca.
static func _build_bracket(root: Node3D, m: Dictionary) -> Node3D:
	var b := Parts.node(root, "SoporteAngulo")
	var y := WHEEL_C.y
	var parts := Parts.node(b, "Carcasa")
	Parts.mesh_node(parts, _plate_with_hole(0.021, y - Y0 - 0.006, 0.0158, 0.012), m["black"],
		Transform3D(Basis.IDENTITY, Vector3(0.0, y, PORT_S)), "Anillo")
	# Los dos pasadores donde encaja la ranura de la tuerca
	for s: float in [-1.0, 1.0]:
		Parts.rod(parts, Vector3(s * 0.0178, y, PORT_S + 0.005), Vector3(s * 0.0178, y, PORT_S + 0.0085), 0.0014, m["chrome"], 12, "Tope")
	# Pie con la escala grabada (de 5 en 5°) y su tornillo de apriete
	var r0 := PORT_S - 0.008
	var r1 := 0.0565
	Parts.mesh_node(parts, _sector(r0, r1, deg_to_rad(-31.0), deg_to_rad(31.0), Y0 + 0.0002, Y0 + 0.0082), m["black"],
		Transform3D.IDENTITY, "Pie")
	var tick := Parts.mat(Color("#E8EAED"), 0.0, 0.6)
	for p in range(95, 141, 5):
		var a := deg_to_rad(float(p) * 0.5 - 59.0)
		var dir := Vector3(sin(a), 0.0, cos(a))
		var top := Y0 + 0.0083
		var long := 0.0042 if p % 10 == 0 else 0.0026
		Parts.rod(parts, dir * (r1 - 0.0004) + Vector3(0, top, 0), dir * (r1 - long) + Vector3(0, top, 0), 0.00018, tick, 6, "Marca%d" % p)
		if p % 20 == 0:
			_text(parts, str(p), Transform3D(Basis(Vector3.UP, a) * _up_basis(), dir * (r1 - 0.0062) + Vector3(0, top + 0.0002, 0)), 0.003)
	_set_layer(parts, 1 << (HOUSING_LAYER - 1))
	return b


## Portapinzas ER20 en el marco de la herramienta (la punta en el origen, el eje hacia +Y): la nariz de acero, la tuerca
## con su ranura y los dos anillos moleteados.
static func _build_chuck(root: Node3D, m: Dictionary) -> Node3D:
	var chuck := Parts.node(root, "Pinza")
	var y := PORT_S - 0.009
	Parts.mesh_node(chuck, _ring(y - 0.003, y, 0.0062, 0.0118), m["black"], Transform3D.IDENTITY, "Boca")
	Parts.mesh_node(chuck, _ring(y, y + 0.016, 0.0062, 0.0148), m["steel"], Transform3D.IDENTITY, "Nariz")
	Parts.mesh_node(chuck, _ring(y + 0.016, y + 0.02, 0.0062, 0.0195), m["black"], Transform3D.IDENTITY, "Tuerca")
	Parts.box(chuck, Vector3(-0.0197, y + 0.0159, -0.0016), Vector3(0.0197, y + 0.0178, 0.0016), m["hole"], 0.0, "Ranura")
	Parts.mesh_node(chuck, Parts.knurled(y + 0.02, y + 0.034, 0.0205, 0.00035), m["black"], Transform3D.IDENTITY, "Anillo1")
	Parts.mesh_node(chuck, _ring(y + 0.034, y + 0.037, 0.0, 0.0165), m["black"], Transform3D.IDENTITY, "Cuello")
	Parts.mesh_node(chuck, Parts.knurled(y + 0.037, y + 0.055, 0.0215, 0.00035), m["black"], Transform3D.IDENTITY, "Anillo2")
	Parts.mesh_node(chuck, _ring(y + 0.055, y + 0.0555, 0.0, 0.0095), m["hole"], Transform3D.IDENTITY, "Fondo")
	return chuck


## Las 11 pinzas ER20 en su soporte, delante de la máquina, con su número. { Ø (int): nodo }.
static func _build_collets(root: Node3D, m: Dictionary, mobile: bool) -> Dictionary:
	var tray := Parts.node(root, "SoportePinzas", Transform3D(Basis.IDENTITY, Vector3(-0.03, 0.0, 0.17)))
	Parts.box(tray, Vector3(-0.154, 0.0, -0.016), Vector3(0.154, 0.009, 0.03), Parts.mat(Color("#2B2E34"), 0.1, 0.6), 0.002, "Base")
	var out := {}
	var side := 16 if mobile else 28
	for i in COLLETS.size():
		var n: int = COLLETS[i]
		var x := -0.14 + 0.028 * float(i)
		var c := Parts.node(tray, "Pinza%d" % n, Transform3D(Basis.IDENTITY, Vector3(x, 0.009, 0.0)))
		var body := Parts.revolve(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 0.0072), Vector2(0.016, 0.0102), Vector2(0.018, 0.0102),
			Vector2(0.0195, 0.0088), Vector2(0.021, 0.0098), Vector2(0.0235, 0.0086), Vector2(0.0235, float(n) * 0.0005), Vector2(0.021, float(n) * 0.0005)]), side)
		Parts.mesh_node(c, body, m["steel"], Transform3D(Parts.basis_x(Vector3.UP), Vector3.ZERO), "Cuerpo")
		Parts.rod(c, Vector3(0, 0.0208, 0), Vector3(0, 0.0212, 0), float(n) * 0.0005, m["hole"], side, "Agujero")
		for k in 4:
			var a := PI * float(k) / 4.0
			var b := Basis(Vector3.UP, a)
			for sl: Array in [[0.0089, 0.0192, 0.0237], [0.0104, 0.0105, 0.0182]]:
				var mi := Parts.box(c, Vector3(-sl[0], sl[1], -0.0003), Vector3(sl[0], sl[2], 0.0003), m["hole"], 0.0, "Ranura")
				mi.transform = Transform3D(b, b * mi.position)
		_text(tray, str(n), Transform3D(_up_basis(), Vector3(x, 0.0095, 0.021)), 0.0085)
		out[n] = c
	return out


# ───────────────────────────── pose ─────────────────────────────


## Pose de la broca según el puerto en el que está la pinza. Las hojas y las fresas no van aquí: quedan en la mesa.
static func pose(rig: Dictionary, tool: Dictionary, st: Dictionary, retract: float) -> Dictionary:
	var wheel: Dictionary = rig["wheels"][0]
	var out := { "wheel": wheel, "blade": bool(tool.get("blade", false)) }
	var half := deg_to_rad(clampf(float(st.get("angle_deg", 118.0)), 80.0, 150.0) * 0.5)
	# (la escala puede estar todavía en otro ángulo que la punta de la broca)
	_pose_controls(rig, st, deg_to_rad(float(st["bracket_deg"]) * 0.5) if st.has("bracket_deg") else half)
	var fits := str(tool.get("kind", "")) == "broca"
	(rig["chuck"] as Node3D).visible = fits
	if not fits:
		out["idle"] = true
		return out
	var station := str(st.get("station", "punta"))
	var c: Vector3 = wheel["center"]
	var r: float = wheel["radius"]
	var gap := 0.00008
	var u := clampf(float(st.get("contact_pos", 0.5)), 0.0, 1.0)
	var psi := (u - 0.5) * deg_to_rad(30.0)
	var lip := float(tool.get("lip_theta", 0.0))
	var r_tool := float(tool.get("radius", 0.005))
	# Marco del puerto: `axis`, el eje de la broca; `ex`, hacia donde baja el labio; `apex`, donde queda la punta
	var axis := Vector3(cos(half), 0.0, sin(half))
	var ex := Vector3(sin(half), 0.0, -cos(half))
	var lip_len := r_tool / maxf(sin(half), 0.3)
	var apex := Vector3(c.x - lip_len * 0.5, c.y, c.z + r + gap)
	var normal := Vector3.BACK
	var along := Vector3.RIGHT
	match station:
		"alma":
			# Vertical por el puerto de arriba: el canto de la muela toca el talón, junto al centro de la punta
			axis = Vector3.UP
			ex = Vector3.RIGHT
			apex = c + Vector3(0.0, r + gap, 0.0)
			normal = Vector3.UP
		"alinear":
			axis = Vector3.BACK
			ex = Vector3.RIGHT
			apex = Vector3(ALIGN_C.x, ALIGN_C.y, ALIGN_C.z - PORT_S)
			psi = 0.0
			retract *= 0.0
		"mesa":
			axis = Vector3.RIGHT
			ex = Vector3.DOWN
			apex = Vector3(-0.06, 0.0216, 0.128)
			psi = 0.0
			retract *= 0.0
	var ez := ex.cross(axis)
	var basis := Basis(ex, axis, ez) * Basis(Vector3.UP, lip + psi)
	var xf := Transform3D(basis, apex + axis * retract)
	xf = _travel(rig, station, xf)
	out["tool_xf"] = xf
	(rig["chuck"] as Node3D).transform = xf
	if station in ["mesa", "alinear"]:
		out["idle"] = true
		return out
	var lip_mid := apex + along * lip_len * 0.75 if station == "punta" else apex
	out["beta"] = half
	# Sección: la punta vista desde arriba, con el labio en el canto de la muela y el eje a la mitad del ángulo de punta
	if station == "punta":
		out["apex"] = xf.origin
		out["arc_from"] = Vector3.RIGHT
		out["arc_to"] = axis
		out["view_dir"] = Vector3.UP
		out["sec_up"] = axis
	out["contact"] = lip_mid
	out["normal"] = normal
	out["tangent"] = Vector3.RIGHT.cross(normal).normalized()
	out["D"] = axis
	out["E"] = along
	out["axis"] = axis
	# Chispas cortas: se quedan dentro del cabezal
	out["spark_pose"] = { "center": Vector3(lip_mid.x, c.y, c.z), "axis": Vector3.RIGHT, "radius": r, "contact": lip_mid,
		"normal": normal, "spin": 1.0, "kerf": 0.003 }
	out["spark_max_mm"] = 60.0
	return out


## El soporte con su ángulo, el botón del alma, el interruptor, el pasador y las pinzas, según el estado.
static func _pose_controls(rig: Dictionary, st: Dictionary, half: float) -> void:
	var wheel: Dictionary = rig["wheels"][0]
	var c: Vector3 = wheel["center"]
	var h := clampf(half, deg_to_rad(47.5), deg_to_rad(70.0))
	(rig["bracket"] as Node3D).transform = Transform3D(Basis(Vector3.UP, PI * 0.5 - h), Vector3(c.x, 0.0, c.z + float(wheel["radius"])))
	(rig["dial"] as Node3D).rotation.y = _dial_angle(float(st.get("dial", 3.0)))
	(rig["rocker"] as Node3D).rotation.z = deg_to_rad(9.0 if bool(st.get("power", false)) else -9.0)
	var used: Array = PIN_HOLES.get(str(st.get("pin", "4-5")), [4, 5])
	var pins: Array = rig["pins"]
	for k in pins.size():
		var pin: MeshInstance3D = pins[k]
		pin.visible = k < used.size()
		if pin.visible:
			pin.position = (rig["holes"][used[k]] as Vector3) + Vector3(0.0, 0.0045, 0.0)
	var on := int(float(st.get("collet_mm", 0.0)))
	for n in rig["collets"]:
		(rig["collets"][n] as Node3D).visible = int(n) != on


## Giro del botón del alma para que su número n quede en el índice (delante; el 3 está a 0° y cada número, 27° más allá).
static func _dial_angle(n: float) -> float:
	return deg_to_rad((n - 3.0) * 27.0)


## Al cambiar de puerto, la pinza viaja del sitio en que estaba al nuevo, por encima de la máquina.
static func _travel(rig: Dictionary, station: String, xf: Transform3D) -> Transform3D:
	if str(rig["station"]) != station:
		if str(rig["station"]) != "":
			rig["from"] = rig["last"]
			rig["blend"] = 1.0
		rig["station"] = station
	var b := float(rig["blend"])
	var now := xf
	if b > 0.0:
		var s := b * b * (3.0 - 2.0 * b)
		var from: Transform3D = rig["from"]
		now = Transform3D(Basis(xf.basis.get_rotation_quaternion().slerp(from.basis.get_rotation_quaternion(), s)),
			xf.origin.lerp(from.origin, s) + Vector3.UP * 0.09 * sin(PI * s) + Vector3.BACK * 0.05 * sin(PI * s))
		rig["blend"] = maxf(b - BLEND_STEP, 0.0)
	rig["last"] = now
	return now


# ───────────────────────────── mallas ─────────────────────────────


## Contorno del cuerpo (z, y) engordado `off`, desde z_back hasta el frente y desde y_low hacia arriba.
static func _body_section(off: float, z_back: float, y_low: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(z_back, y_low), Vector2(z_back, Y_TOP + off)])
	for k in 25:
		var a := PI * 0.5 * (1.0 - float(k) / 24.0)
		out.append(ARCH_C + Vector2((ARCH_R.x + off) * cos(a), (ARCH_R.y + off) * sin(a)))
	out.append(Vector2(ARCH_C.x + ARCH_R.x + off, y_low))
	return out


## Prisma a lo largo de X con la sección convexa (z, y): las aristas suaves (menos de 25°) se sombrean continuas.
static func _extrude(section: PackedVector2Array, x0: float, x1: float) -> ArrayMesh:
	var b := Shapes.Builder.new()
	var n := section.size()
	var c := Vector2.ZERO
	for p in section:
		c += p
	c /= float(n)
	var normals := PackedVector2Array()
	for i in n:
		var e := section[(i + 1) % n] - section[i]
		var s := Vector2(e.y, -e.x).normalized()
		normals.append(-s if s.dot((section[i] + section[(i + 1) % n]) * 0.5 - c) < 0.0 else s)
	for i in n:
		var n0 := normals[i]
		var n1 := normals[i]
		var prev := normals[(i - 1 + n) % n]
		var next := normals[(i + 1) % n]
		if n0.dot(prev) > 0.9:
			n0 = (n0 + prev).normalized()
		if n1.dot(next) > 0.9:
			n1 = (n1 + next).normalized()
		var p0 := section[i]
		var p1 := section[(i + 1) % n]
		var v0 := Vector3(0.0, n0.y, n0.x)
		var v1 := Vector3(0.0, n1.y, n1.x)
		b.add_quad(b.add(Vector3(x0, p0.y, p0.x), v0), b.add(Vector3(x0, p1.y, p1.x), v1),
			b.add(Vector3(x1, p1.y, p1.x), v1), b.add(Vector3(x1, p0.y, p0.x), v0))
	for x: float in [x0, x1]:
		var nrm := Vector3.LEFT if x == x0 else Vector3.RIGHT
		var ci := b.add(Vector3(x, c.y, c.x), nrm)
		var first := b.v.size()
		for p in section:
			b.add(Vector3(x, p.y, p.x), nrm)
		for i in n:
			b.add_tri(ci, first + i, first + (i + 1) % n)
	return b.commit()


## Trozo de la curva del frente, separado `off` de ella, entre dos ángulos (°, desde el frente hacia arriba).
static func _arch_patch(off: float, a0: float, a1: float, x0: float, x1: float) -> ArrayMesh:
	var b := Shapes.Builder.new()
	var last := []
	for k in 13:
		var a := deg_to_rad(lerpf(a0, a1, float(k) / 12.0))
		var nrm := Vector3(0.0, sin(a) / ARCH_R.y, cos(a) / ARCH_R.x).normalized()
		var p := Vector3(0.0, ARCH_C.y + ARCH_R.y * sin(a), ARCH_C.x + ARCH_R.x * cos(a)) + nrm * off
		var row := [b.add(p + Vector3(x0, 0, 0), nrm), b.add(p + Vector3(x1, 0, 0), nrm)]
		if not last.is_empty():
			b.add_quad(last[0], last[1], row[1], row[0])
		last = row
	return b.commit()


static func _arch_text(parent: Node3D, text: String, a_deg: float, x: float, height: float) -> void:
	var a := deg_to_rad(a_deg)
	var nrm := Vector3(0.0, sin(a) / ARCH_R.y, cos(a) / ARCH_R.x).normalized()
	var p := Vector3(x, ARCH_C.y + ARCH_R.y * sin(a), ARCH_C.x + ARCH_R.x * cos(a)) + nrm * 0.0032
	_text(parent, text, Transform3D(Basis(Vector3.RIGHT, nrm.cross(Vector3.RIGHT), nrm), p), height)


## Tubo de radio r a lo largo de un camino contenido en un plano z = constante.
static func _tube(path: PackedVector3Array, r: float, sides: int) -> ArrayMesh:
	var b := Shapes.Builder.new()
	for i in path.size():
		var t := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := t.cross(Vector3.BACK).normalized()
		for j in sides + 1:
			var a := TAU * float(j) / float(sides)
			var n := side * cos(a) + Vector3.BACK * sin(a)
			b.add(path[i] + n * r, n)
	var cols := sides + 1
	for i in path.size() - 1:
		for j in sides:
			b.add_quad(i * cols + j, i * cols + j + 1, (i + 1) * cols + j + 1, (i + 1) * cols + j)
	return b.commit()


## Rectángulos (x, y) pintados sobre la cara de atrás, a la profundidad z: las ranuras de ventilación.
static func _back_slots(rects: Array, z: float) -> ArrayMesh:
	var b := Shapes.Builder.new()
	for rc: Rect2 in rects:
		b.add_quad(b.add(Vector3(rc.position.x, rc.position.y, z), Vector3.FORWARD), b.add(Vector3(rc.end.x, rc.position.y, z), Vector3.FORWARD),
			b.add(Vector3(rc.end.x, rc.end.y, z), Vector3.FORWARD), b.add(Vector3(rc.position.x, rc.end.y, z), Vector3.FORWARD))
	return b.commit()


## Placa de pie con un agujero de radio r_hole en el origen, eje Z y grosor t: arriba, un semicírculo de radio w; abajo,
## recta, de ancho 2·w y hasta h por debajo del centro.
static func _plate_with_hole(w: float, h: float, r_hole: float, t: float) -> ArrayMesh:
	var b := Shapes.Builder.new()
	var angles := PackedFloat64Array()
	for k in 65:
		angles.append(TAU * float(k) / 64.0)
	var corner := atan2(h, w)
	for a: float in [PI + corner, TAU - corner]:
		angles.append(a)
	angles.sort()
	for i in angles.size() - 1:
		var a0 := angles[i]
		var a1 := angles[i + 1]
		if a1 - a0 < 1e-6:
			continue
		var d0 := Vector3(cos(a0), sin(a0), 0.0)
		var d1 := Vector3(cos(a1), sin(a1), 0.0)
		var o0 := d0 * _arch_radius(a0, w, h)
		var o1 := d1 * _arch_radius(a1, w, h)
		for s: float in [-1.0, 1.0]:
			var n := Vector3(0, 0, s)
			var zz := n * t * 0.5
			b.add_quad(b.add(d0 * r_hole + zz, n), b.add(d1 * r_hole + zz, n), b.add(o1 + zz, n), b.add(o0 + zz, n))
		var half := Vector3(0, 0, t * 0.5)
		b.add_quad(b.add(d0 * r_hole - half, -d0), b.add(d1 * r_hole - half, -d1), b.add(d1 * r_hole + half, -d1), b.add(d0 * r_hole + half, -d0))
		var e := (o1 - o0).cross(Vector3.BACK).normalized()
		var round_top := (a0 + a1) * 0.5 < PI
		b.add_quad(b.add(o0 - half, d0 if round_top else e), b.add(o1 - half, d1 if round_top else e),
			b.add(o1 + half, d1 if round_top else e), b.add(o0 + half, d0 if round_top else e))
	return b.commit()


static func _arch_radius(a: float, w: float, h: float) -> float:
	if sin(a) >= 0.0:
		return w
	return minf(w / maxf(absf(cos(a)), 1e-6), h / maxf(absf(sin(a)), 1e-6))


## Anillo macizo alrededor de Y, de y0 a y1, entre los radios r0 y r1 (r0 = 0: cilindro).
static func _ring(y0: float, y1: float, r0: float, r1: float) -> ArrayMesh:
	var prof := PackedVector2Array([Vector2(y0, r0), Vector2(y0, r1), Vector2(y1, r1), Vector2(y1, r0)])
	if r0 > 0.0:
		prof.append(Vector2(y0, r0))
	return _to_y(Parts.revolve(prof, 48))


static func _to_y(mesh: ArrayMesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(mesh, 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
	return st.commit()


## Sector de corona horizontal: radios r0–r1, ángulos a0–a1 (desde +Z hacia +X), de y0 a y1.
static func _sector(r0: float, r1: float, a0: float, a1: float, y0: float, y1: float) -> ArrayMesh:
	var b := Shapes.Builder.new()
	var n := 20
	var up := Vector3.UP
	for k in n:
		var p0 := deg_to_rad(rad_to_deg(lerpf(a0, a1, float(k) / float(n))))
		var p1 := lerpf(a0, a1, float(k + 1) / float(n))
		var d0 := Vector3(sin(p0), 0, cos(p0))
		var d1 := Vector3(sin(p1), 0, cos(p1))
		b.add_quad(b.add(d0 * r0 + up * y1, up), b.add(d1 * r0 + up * y1, up), b.add(d1 * r1 + up * y1, up), b.add(d0 * r1 + up * y1, up))
		b.add_quad(b.add(d0 * r1 + up * y0, d0), b.add(d1 * r1 + up * y0, d1), b.add(d1 * r1 + up * y1, d1), b.add(d0 * r1 + up * y1, d0))
		b.add_quad(b.add(d0 * r0 + up * y0, -d0), b.add(d1 * r0 + up * y0, -d1), b.add(d1 * r0 + up * y1, -d1), b.add(d0 * r0 + up * y1, -d0))
	for a: float in [a0, a1]:
		var d := Vector3(sin(a), 0, cos(a))
		var nn := d.cross(up) * (1.0 if a == a0 else -1.0)
		b.add_quad(b.add(d * r0 + up * y0, nn), b.add(d * r1 + up * y0, nn), b.add(d * r1 + up * y1, nn), b.add(d * r0 + up * y1, nn))
	return b.commit()


## Aspas de chapa dobladas del ventilador, alrededor de X, levantadas `lift` por un lado.
static func _fan(blades: int, r0: float, r1: float, lift: float) -> ArrayMesh:
	var b := Shapes.Builder.new()
	for k in blades:
		var a0 := TAU * float(k) / float(blades)
		var a1 := a0 + TAU / float(blades) * 0.62
		var d0 := Vector3(0, cos(a0), sin(a0))
		var d1 := Vector3(0, cos(a1), sin(a1))
		var h := Vector3(lift, 0, 0)
		var n := (d1 * r1 - d0 * r1 - h).cross(d0).normalized()
		if n.x < 0.0:
			n = -n
		b.add_quad(b.add(d0 * r0 + h * 0.3, n), b.add(d0 * r1 + h, n), b.add(d1 * r1, n), b.add(d1 * r0, n))
	return b.commit()


## Triángulo de advertencia con el rayo (señal de tensión, ISO 7010 W012), en el plano XY del marco dado.
static func _warning_sign(parent: Node3D, xf: Transform3D, h: float, m: Dictionary) -> void:
	var n := Parts.node(parent, "SenalTension", xf)
	var flat := func(pts: PackedVector2Array, z: float) -> ArrayMesh:
		var b := Shapes.Builder.new()
		var ids: Array = []
		for p in pts:
			ids.append(b.add(Vector3(p.x, p.y, z) * h, Vector3.BACK))
		for i in range(1, ids.size() - 1):
			b.add_tri(ids[0], ids[i], ids[i + 1])
		return b.commit()
	var tri := func(s: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-0.577, -0.333) * s, Vector2(0.577, -0.333) * s, Vector2(0.0, 0.667) * s])
	Parts.mesh_node(n, flat.call(tri.call(1.0), 0.0), m["black"], Transform3D.IDENTITY, "Borde")
	Parts.mesh_node(n, flat.call(tri.call(0.78), 0.008), Parts.mat(Color("#F6D21E"), 0.0, 0.5), Transform3D.IDENTITY, "Fondo")
	for pts: Array in [[Vector2(0.06, 0.3), Vector2(-0.12, 0.0), Vector2(0.0, 0.0)], [Vector2(-0.03, 0.05), Vector2(0.12, 0.05), Vector2(-0.02, -0.22)]]:
		Parts.mesh_node(n, flat.call(PackedVector2Array(pts), 0.016), m["black"], Transform3D.IDENTITY, "Rayo")


## Base de un rótulo tumbado sobre una cara horizontal: se lee desde delante, mirando hacia abajo.
static func _up_basis() -> Basis:
	return Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)


static func _text(parent: Node3D, text: String, xf: Transform3D, height: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = FONT
	l.font_size = 48
	l.pixel_size = height / 48.0
	l.modulate = Color("#ECEEF1")
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.transform = xf
	parent.add_child(l)
	return l


static func _set_layer(n: Node, layers: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layers
	for c in n.get_children():
		_set_layer(c, layers)
