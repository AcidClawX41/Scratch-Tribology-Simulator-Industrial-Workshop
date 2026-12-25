## Modo asedio · lo que se ve encima de la partida: ronda, puntos, munición, vida, punto de mira, avisos, zarpazos en la
## pantalla y los mandos táctiles. Solo dibuja: los datos los lee de la partida.
extends Control

const D = preload("res://core/siege/siege_data.gd")
const Game = preload("res://core/siege/siege_game.gd")
const Player = preload("res://app/siege/siege_player.gd")
const Shop = preload("res://core/siege/siege_shop.gd")
const Palette = preload("res://app/theme/palette.gd")

const RED := Color("#E2574C")
const CREAM := Color("#FFE9B8")
const MINT := Color("#58E0B5")

var game: Game
var player: Player
var touch := false
var keys := true  # con teclado: las teclas en los avisos
var insets := Vector4.ZERO
var pads := {}  # mando táctil → [centro, radio]
var stick := Vector2.ZERO  # el palo, −1…1
var stick_at := Vector2.INF

var _pts: Array = []  # +10 que suben
var _shown := 0.0
var _mark_t := 0.0
var _mark := [false, false]
var _slashes: Array = []
var _banner := ["", "", 0.0]
var _toast := ["", 0.0, CREAM]
var _note: Array = [{}, 0.0]  # la hoja del cuaderno que se lee
var _round_t := 0.0
var _last_points := 0
var _font: Font
var _fps := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()


func bind(g: Game, p: Player) -> void:
	game = g
	player = p
	_last_points = g.points
	_shown = float(g.points)
	_slashes.clear()
	_pts.clear()
	_banner = ["", "", 0.0]
	_toast = ["", 0.0, CREAM]
	_note = [{}, 0.0]


func mark(kill: bool, crit: bool) -> void:
	_mark_t = 0.25 if kill else 0.14
	_mark = [kill, crit]


func on(ev: Dictionary) -> void:
	match String(ev.k):
		"ronda":
			_round_t = 2.6
			var news: Dictionary = ev.news
			var sub := ""
			if news.get("hunt", false):
				sub = "Bandada: solo rapaces, y con prisa"
			elif not (news.get("species", []) as Array).is_empty():
				sub = "Llega: " + ", ".join((news.species as Array).map(func(s: String) -> String: return String(D.SPECIES[s].name).to_lower()))
			if int(news.get("tier", -1)) > 0:
				sub += (" · " if sub != "" else "") + "garras de " + String(D.tier(news.tier).name).to_lower()
			if String(news.get("alpha", "")) != "":
				sub += (" · " if sub != "" else "") + "ronda de alfa"
			_banner = ["Ronda %d" % int(ev.n), sub, 4.2]
		"ronda_fin":
			_banner = ["Ronda superada", "Repara, compra y respira", 3.0]
		"herida":
			_slash(ev)
		"compra":
			_bought(ev.o)
		"alfa":
			_banner = ["%s alfa" % ev.e.spec.name, "Más grande, más dura y con mejores garras. Suelta premio.", 4.0]
		"nota":
			_note = [D.NOTES[ev.i], 11.0]
			say("Cuaderno completo: +%s" % money(D.NOTES_PRIZE) if bool(ev.all) else "Hoja %d de %d" % [int(ev.n), D.NOTES.size()], CREAM)
		"chicle":
			var g: Dictionary = Shop.GUMS[ev.id]
			say("%s: %s" % [g.name, String(g.note).trim_suffix(".").to_lower()], Color(String(g.col)))
		"trampa_fin":
			say("%s: se para" % D.TRAPS[ev.id].name, CREAM)
		"quema":
			say("¡Sal de la trampa!", RED)
		"sin_puntos":
			say("Te faltan %s puntos" % money(int(ev.price) - game.points), RED)
		"premio_cogido":
			say(String(D.DROPS[ev.id].name), Color(String(D.DROPS[ev.id].col)))


func _bought(o: Dictionary) -> void:
	match String(o.kind):
		"puerta":
			pass
		"tabla":
			say("Ahora refuerzas con %s" % String(D.BOARDS[o.board].name).to_lower(), MINT)
		"luz":
			_banner = ["Hay corriente", "Trampas, banco del armero y prensa, en marcha", 3.5]
		"marco":
			say("%s, nivel %d" % [Shop.FRAMES[o.level].name, int(o.level) + 1], MINT)
		"banco":
			say(game.weapon_name(game.weapon()), MINT)
		"prensa":
			say(Shop.ROUNDS[o.got].name, Color(String(Shop.ROUNDS[o.got].col)))
		"chicles":
			var g: Dictionary = Shop.GUMS[o.got]
			say("%s. %s" % [g.name, g.note], Color(String(g.col)))
		"sorpresa":
			say(String(D.WEAPONS[o.got].name), MINT)
		_:
			say(String(o.text), MINT)


func say(t: String, c := CREAM) -> void:
	_toast = [t, 2.4, c]


static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## El zarpazo que te llevas, en la pantalla: tantos surcos como garras, o agujeros si es una punción.
func _slash(ev: Dictionary) -> void:
	var a: Dictionary = {}
	for k: String in D.ATTACKS:
		if D.ATTACKS[k].how == ev.how and k in (ev.e.spec.attacks as Array):
			a = D.ATTACKS[k]
			break
	var n := clampi(int(a.get("claws", 3)), 1, 5)
	_slashes.append({ "t": 1.6, "how": ev.how, "n": n, "p": Vector2(randf_range(0.28, 0.72), randf_range(0.25, 0.6)), "a": randf_range(0.7, 1.25) * (1.0 if randf() < 0.5 else -1.0),
		"l": randf_range(0.34, 0.5), "from": ev.from })
	if _slashes.size() > 5:
		_slashes.pop_front()


func _process(dt: float) -> void:
	if not visible or game == null:
		return
	_mark_t = maxf(_mark_t - dt, 0.0)
	_round_t = maxf(_round_t - dt, 0.0)
	_banner[2] = maxf(float(_banner[2]) - dt, 0.0)
	_note[1] = maxf(float(_note[1]) - dt, 0.0)
	_toast[1] = maxf(float(_toast[1]) - dt, 0.0)
	if game.points != _last_points:
		_pts.append([game.points - _last_points, 1.0])
		_last_points = game.points
		if _pts.size() > 6:
			_pts.pop_front()
	_shown = lerpf(_shown, float(game.points), 1.0 - exp(-dt * 12.0))
	for p: Array in _pts:
		p[1] = float(p[1]) - dt * 1.1
	_pts = _pts.filter(func(p: Array) -> bool: return float(p[1]) > 0.0)
	for s: Dictionary in _slashes:
		s.t = float(s.t) - dt
	_slashes = _slashes.filter(func(s: Dictionary) -> bool: return float(s.t) > 0.0)
	_fps = lerpf(_fps, 1.0 / maxf(dt, 0.001), 0.05)
	queue_redraw()


func _text(p: Vector2, t: String, px: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		p.x -= w
	draw_string_outline(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(px / 6, 3), Color(0, 0, 0, 0.65 * c.a))
	draw_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _draw() -> void:
	if game == null:
		return
	var s := size
	var k := clampf(minf(s.x / 1100.0, s.y / 620.0), 0.62, 1.5)
	var pad := 22.0 * k
	var lft := insets.x + pad
	var rgt := s.x - insets.z - pad
	var top := insets.y + pad
	var bot := s.y - insets.w - pad
	_draw_hurt(s)
	_draw_aim(s * 0.5, k)
	# la ronda, en números grandes abajo a la izquierda (arriba en el táctil, que abajo van los mandos)
	var rc := RED.lerp(Color.WHITE, 0.5 + 0.5 * sin(_round_t * 9.0)) if _round_t > 0.0 else RED
	var ry := bot if not touch else top + 44.0 * k
	_text(Vector2(lft, ry), str(maxi(game.round_n, 1)), int(58 * k), rc)
	var rest := game.left()
	var sub := "quedan %d" % rest if game.state == "ronda" else ("empieza en %d s" % int(ceil(game.clock)) if game.state == "descanso" else "")
	_text(Vector2(lft, ry - 54.0 * k if not touch else ry + 22.0 * k), sub, int(16 * k), CREAM)
	# puntos y munición, a la derecha
	var py := bot - 92.0 * k if not touch else top + 26.0 * k
	_text(Vector2(rgt, py), money(int(round(_shown))), int(30 * k), CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in _pts.size():
		var p: Array = _pts[i]
		var gain: bool = int(p[0]) > 0
		_text(Vector2(rgt - 118.0 * k - (1.0 - float(p[1])) * 46.0 * k, py - float(i % 3) * 18.0 * k), ("+" if gain else "") + money(int(p[0])), int(18 * k),
			Color(MINT if gain else RED, float(p[1])), HORIZONTAL_ALIGNMENT_RIGHT)
	var w := game.weapon()
	var ay := bot if not touch else py + 58.0 * k
	var low := int(w.mag) <= maxi(game.mag_size(w) / 4, 1)
	var rw := _font.get_string_size("/ %d" % int(w.reserve), HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k)).x
	_text(Vector2(rgt, ay), "/ %d" % int(w.reserve), int(20 * k), Color(CREAM, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(rgt - rw - 8.0 * k, ay), str(int(w.mag)), int(40 * k), RED if low else Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(rgt, ay - 42.0 * k), game.weapon_name(w), int(15 * k), Color(MINT if w.forged else CREAM, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)
	for i in game.grenades:
		draw_circle(Vector2(rgt - 150.0 * k - float(i) * 17.0 * k, ay - 8.0 * k), 5.5 * k, Color(MINT, 0.85))
	if String(w.get("fx", "")) != "":
		_text(Vector2(rgt, ay + 17.0 * k), Shop.ROUNDS[w.fx].name, int(13 * k), Color(String(Shop.ROUNDS[w.fx].col)), HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_gum(rgt, ay - 66.0 * k if not touch else ay + 42.0 * k, k)
	_draw_alpha(s, k)
	_draw_life(lft, bot if not touch else top + 92.0 * k, k)
	_draw_perks(lft, (bot - 100.0 * k) if not touch else top + 122.0 * k, k)
	_draw_prompt(s, k)
	if float(_banner[2]) > 0.0:
		var a := clampf(float(_banner[2]), 0.0, 1.0)
		_text(Vector2(s.x * 0.5, s.y * 0.23), _banner[0], int(46 * k), Color(RED, a), HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(s.x * 0.5, s.y * 0.23 + 32.0 * k), _banner[1], int(19 * k), Color(CREAM, a), HORIZONTAL_ALIGNMENT_CENTER)
	if float(_toast[1]) > 0.0:
		_text(Vector2(s.x * 0.5, s.y * 0.34), _toast[0], int(20 * k), Color(_toast[2] as Color, clampf(float(_toast[1]) * 2.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER)
	_draw_note(s, k)
	if touch:
		_draw_pads()


## El chicle del bolsillo.
func _draw_gum(x: float, y: float, k: float) -> void:
	if game.shop.gum == "" and not game.shop.half:
		return
	if game.shop.half:
		_text(Vector2(x, y - (24.0 * k if game.shop.gum != "" else 0.0)), "Próxima compra, a mitad", int(14 * k), CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	if game.shop.gum == "":
		return
	var g: Dictionary = Shop.GUMS[game.shop.gum]
	var c := Color(String(g.col))
	draw_circle(Vector2(x - 9.0 * k, y - 5.0 * k), 9.0 * k, Color(0, 0, 0, 0.5))
	draw_circle(Vector2(x - 9.0 * k, y - 5.0 * k), 7.5 * k, c)
	draw_circle(Vector2(x - 11.5 * k, y - 7.5 * k), 2.0 * k, Color(1, 1, 1, 0.7))
	var hint := "" if touch or game.shop.gum == "regaliz" else ("[F] " if keys else "[RB] ")
	_text(Vector2(x - 24.0 * k, y), hint + String(g.name), int(15 * k), c, HORIZONTAL_ALIGNMENT_RIGHT)


## La vida del alfa, mientras viva.
func _draw_alpha(s: Vector2, k: float) -> void:
	for e: RefCounted in game.enemies:
		if e.alpha and e.alive():
			var w := minf(420.0 * k, s.x * 0.5)
			var at := Vector2(s.x * 0.5 - w * 0.5, insets.y + 92.0 * k)
			_text(Vector2(s.x * 0.5, at.y - 6.0 * k), "%s alfa · garras de %s" % [e.spec.name, String(D.tier(e.tier).name).to_lower()], int(15 * k), CREAM, HORIZONTAL_ALIGNMENT_CENTER)
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(w + 4, 8.0 * k + 4)), Color(0, 0, 0, 0.55))
			draw_rect(Rect2(at, Vector2(w * clampf(e.hp / e.hp_max, 0.0, 1.0), 8.0 * k)), RED)
			return


## Una hoja del cuaderno, a un lado y sin parar la partida.
func _draw_note(s: Vector2, k: float) -> void:
	if float(_note[1]) <= 0.0:
		return
	var a := clampf(float(_note[1]) * 1.5, 0.0, 1.0) * clampf((11.0 - float(_note[1])) * 4.0, 0.0, 1.0)
	var n: Dictionary = _note[0]
	var w := minf(330.0 * k, s.x * 0.42)
	var px := int(15 * k)
	var h := _font.get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, w - 32.0 * k, px).y
	var at := Vector2(insets.x + 22.0 * k, s.y * (0.24 if not touch else 0.36))
	draw_rect(Rect2(at + Vector2(4, 5) * k, Vector2(w, h + 58.0 * k)), Color(0, 0, 0, 0.35 * a))
	draw_rect(Rect2(at, Vector2(w, h + 58.0 * k)), Color(0.93, 0.89, 0.77, 0.96 * a))
	draw_rect(Rect2(at + Vector2(0, 0), Vector2(5.0 * k, h + 58.0 * k)), Color(0.72, 0.22, 0.18, 0.8 * a))
	var ink := Color(0.16, 0.12, 0.09, a)
	draw_string(_font, at + Vector2(18.0 * k, 26.0 * k), n.title, HORIZONTAL_ALIGNMENT_LEFT, w - 30.0 * k, int(17 * k), Color(0.55, 0.13, 0.1, a))
	draw_multiline_string(_font, at + Vector2(18.0 * k, 48.0 * k), n.text, HORIZONTAL_ALIGNMENT_LEFT, w - 32.0 * k, px, -1, ink)


func _draw_life(x: float, y: float, k: float) -> void:
	var w := 170.0 * k
	var f := clampf(game.hp / game.hp_max(), 0.0, 1.0)
	var at := Vector2(x + (74.0 * k if not touch else 0.0), y - 12.0 * k)
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(w + 4, 9.0 * k + 4)), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(at, Vector2(w * f, 9.0 * k)), RED.lerp(MINT, f))
	draw_rect(Rect2(at + Vector2(0, 12.0 * k), Vector2(w * player.stamina, 3.0 * k)), Color(CREAM, 0.55))


func _draw_perks(x: float, y: float, k: float) -> void:
	var i := 0
	for id: String in game.perks:
		var c := Vector2(x + 13.0 * k + float(i) * 32.0 * k, y - 8.0 * k)
		draw_circle(c, 13.0 * k, Color(0, 0, 0, 0.55))
		draw_circle(c, 11.0 * k, Color(String(D.PERKS[id].col)))
		_text(c + Vector2(0, 5.5 * k), String(D.PERKS[id].name).left(1), int(15 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		for n in int(game.perks[id]):
			draw_circle(c + Vector2(-6.0 + 6.0 * float(n), 15.5) * k, 2.2 * k, CREAM)
		i += 1
	# el material con el que se refuerza
	var b: Dictionary = D.board(game.board_mat)
	_text(Vector2(x + float(i) * 32.0 * k, y - 3.0 * k), "Tablas: %s" % String(b.name).to_lower(), int(15 * k), Color(CREAM, 0.95))
	var j := 0
	for id: String in game.power:
		_text(Vector2(size.x * 0.5, insets.y + 30.0 * k + float(j) * 22.0 * k), "%s · %d s" % [Shop.info(id).name, int(ceil(float(game.power[id])))], int(17 * k),
			Color(String(Shop.info(id).col)), HORIZONTAL_ALIGNMENT_CENTER)
		j += 1


func _draw_aim(c: Vector2, k: float) -> void:
	var a := 1.0 - smoothstep(0.35, 0.8, player.arms.ads)
	if a > 0.02 and player.arms.busy != "cuchillo":
		var fov := deg_to_rad(player.cam.fov)
		var r := maxf(tan(deg_to_rad(player.spread_now)) / tan(fov * 0.5) * size.y * 0.5, 4.0 * k)
		for i in 4:
			var d := Vector2.from_angle(float(i) * PI * 0.5)
			draw_line(c + d * r, c + d * (r + 9.0 * k), Color(0, 0, 0, 0.5 * a), 3.6 * k)
			draw_line(c + d * r, c + d * (r + 9.0 * k), Color(1, 1, 1, 0.85 * a), 1.7 * k)
	if _mark_t > 0.0:
		var col := RED if _mark[0] else (CREAM if _mark[1] else Color.WHITE)
		for i in 4:
			var d := Vector2.from_angle(PI * 0.25 + float(i) * PI * 0.5)
			draw_line(c + d * 7.0 * k, c + d * (17.0 if _mark[0] else 13.0) * k, col, 2.4 * k)


## Los avisos del centro: comprar, abrir, reforzar, recargar.
func _draw_prompt(s: Vector2, k: float) -> void:
	var y := s.y * 0.66
	var use := "Usar" if touch else ("E" if keys else "A")
	var o := game.offer(player.global_position)
	if not o.is_empty():
		if String(o.get("off", "")) != "":
			_text(Vector2(s.x * 0.5, y), "%s: %s" % [o.text, o.off], int(18 * k), Color(CREAM, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
		elif bool(o.get("done", false)):
			_text(Vector2(s.x * 0.5, y), "%s: %s" % [o.text, "ya no se puede subir más" if o.kind in ["banco", "mejora"] else "ya lo tienes"], int(18 * k), Color(CREAM, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
		else:
			var ok: bool = game.points >= int(o.price)
			if o.kind == "marco" and not ok:
				# se pasa mucho junto a las ventanas: sin puntos para el marco, solo una línea discreta
				_text(Vector2(s.x * 0.5, y), "%s · %s" % [o.text, money(int(o.price))], int(14 * k), Color(CREAM, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
				return
			_text(Vector2(s.x * 0.5, y), "[%s]  %s%s" % [use, o.text, " · " + money(int(o.price)) if int(o.price) > 0 else ""], int(21 * k), MINT if ok else RED, HORIZONTAL_ALIGNMENT_CENTER)
			if String(o.get("note", "")) != "":
				_text(Vector2(s.x * 0.5, y + 24.0 * k), o.note, int(15 * k), Color(CREAM, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
		return
	if player.window >= 0:
		var t := game.repair_todo(player.window)
		if not t.is_empty():
			var name := String(D.board(game.board_mat).name).to_lower()
			_text(Vector2(s.x * 0.5, y), "Mantén [%s]: reforzar con %s" % [use, name], int(19 * k), CREAM, HORIZONTAL_ALIGNMENT_CENTER)
			var w := 190.0 * k
			var at := Vector2(s.x * 0.5 - w * 0.5, y + 12.0 * k)
			draw_rect(Rect2(at, Vector2(w, 6.0 * k)), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(at, Vector2(w * player.repairing, 6.0 * k)), MINT)
			return
	var g := game.weapon()
	if int(g.mag) == 0 and player.arms.busy == "":
		_text(Vector2(s.x * 0.5, y), ("[%s]  Recargar" % ("R" if keys else "X") if not touch else "Recarga") if int(g.reserve) > 0 else "Sin munición", int(19 * k), RED, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_hurt(s: Vector2) -> void:
	var f := 1.0 - clampf(game.hp / game.hp_max(), 0.0, 1.0)
	if f > 0.02:
		var c := Color(0.42, 0.02, 0.02, f * 0.62)
		var z := Color(c, 0.0)
		var m := minf(s.x, s.y) * 0.42
		for q in [[Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, m), Vector2(0, m)], [Vector2(0, s.y), s, Vector2(s.x, s.y - m), Vector2(0, s.y - m)],
			[Vector2.ZERO, Vector2(0, s.y), Vector2(m, s.y), Vector2(m, 0)], [Vector2(s.x, 0), s, Vector2(s.x - m, s.y), Vector2(s.x - m, 0)]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([c, c, z, z]))
	for h: Dictionary in _slashes:
		var a := clampf(float(h.t) / 0.9, 0.0, 1.0)
		var at := Vector2(h.p) * s
		var d := Vector2.from_angle(float(h.a))
		var side := d.orthogonal()
		for i in int(h.n):
			var o := (float(i) - float(int(h.n) - 1) * 0.5)
			var c0 := at + side * o * s.y * 0.06
			if String(h.how) == "aranazo":
				var l: float = float(h.l) * s.y * (1.0 - absf(o) * 0.1)
				var pts := PackedVector2Array()
				var back := PackedVector2Array()
				for j in 9:
					var u := float(j) / 8.0
					var wd := sin(PI * pow(u, 0.7)) * s.y * 0.011 + 0.6
					var q := c0 + d * (u - 0.5) * l + side * sin(u * 5.0 + o) * s.y * 0.006
					pts.append(q + side * wd)
					back.append(q - side * wd * 0.7)
				back.reverse()
				pts.append_array(back)
				draw_colored_polygon(pts, Color(0.38, 0.01, 0.01, 0.8 * a))
			else:
				var q := c0 + d * sin(o * 2.0) * s.y * 0.05
				draw_circle(q, s.y * 0.02, Color(0.42, 0.02, 0.02, 0.6 * a))
				draw_circle(q, s.y * 0.012, Color(0.08, 0.0, 0.0, 0.9 * a))
		# de dónde vino
		var v: Vector3 = (h.from as Vector3) - player.global_position
		var ang := player.yaw - atan2(-v.x, -v.z)
		var c1 := s * 0.5
		var dir := Vector2(sin(ang), -cos(ang))
		draw_arc(c1, s.y * 0.17, dir.angle() - 0.3, dir.angle() + 0.3, 12, Color(RED, 0.8 * a), 5.0)


# ════════ Táctil ════════

## Dónde van los mandos táctiles (en píxeles de este Control).
func layout_pads() -> void:
	var k := clampf(minf(size.x / 900.0, size.y / 480.0), 0.8, 1.6)
	var r := size.x - insets.z
	var b := size.y - insets.w
	pads = {
		"fire": [Vector2(r - 88 * k, b - 118 * k), 44 * k, "Fuego"], "ads": [Vector2(r - 192 * k, b - 74 * k), 32 * k, "Mira"],
		"reload": [Vector2(r - 48 * k, b - 208 * k), 28 * k, "Cargar"], "swap": [Vector2(r - 122 * k, b - 226 * k), 28 * k, "Arma"],
		"use": [Vector2(r - 202 * k, b - 160 * k), 34 * k, "Usar"], "knife": [Vector2(r - 282 * k, b - 60 * k), 27 * k, "Filo"],
		"nade": [Vector2(r - 282 * k, b - 130 * k), 27 * k, "Granada"],
		"gum": [Vector2(r - 282 * k, b - 200 * k), 27 * k, "Chicle"], "pause": [Vector2(size.x * 0.5, insets.y + 26 * k), 20 * k, "II"] }


func pad_at(p: Vector2) -> String:
	for id: String in pads:
		if p.distance_to(pads[id][0]) < float(pads[id][1]) * 1.2:
			return id
	return ""


func _draw_pads() -> void:
	layout_pads()
	for id: String in pads:
		if id == "gum" and game.shop.gum in ["", "regaliz"]:
			continue
		var c: Vector2 = pads[id][0]
		var r: float = pads[id][1]
		draw_circle(c, r, Color(0, 0, 0, 0.32))
		draw_arc(c, r, 0, TAU, 28, Color(CREAM, 0.6), 2.0)
		_text(c + Vector2(0, 5), pads[id][2], int(clampf(r * 0.42, 11.0, 18.0)), Color(CREAM, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	var base := stick_at if stick_at != Vector2.INF else Vector2(insets.x + 110, size.y - insets.w - 110)
	draw_circle(base, 58, Color(0, 0, 0, 0.25))
	draw_arc(base, 58, 0, TAU, 32, Color(CREAM, 0.45), 2.0)
	draw_circle(base + stick * 46.0, 25, Color(CREAM, 0.5))
