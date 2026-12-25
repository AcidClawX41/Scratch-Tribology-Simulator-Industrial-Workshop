## Modo asedio · el menú propio: jugar, cómo se juega, bestiario, materiales, récords y ajustes, sobre el edificio de noche.
## Los textos y los números salen de core/siege (los de física, calculados con las garras de verdad).
extends Control

const D = preload("res://core/siege/siege_data.gd")
const Shop = preload("res://core/siege/siege_shop.gd")
const Bar = preload("res://core/siege/siege_barricade.gd")
const Hud = preload("res://app/siege/siege_hud.gd")
const Ui = preload("res://app/common/ui.gd")
const Pill = preload("res://app/common/pill.gd")
const ValueSlider = preload("res://app/common/value_slider.gd")
const AppTheme = preload("res://app/theme/app_theme.gd")
const Palette = preload("res://app/theme/palette.gd")

signal play
signal resume
signal quit_game
signal setting(key: String, v: Variant)

const PAGES := [["ayuda", "Cómo se juega"], ["fieras", "Bestiario"], ["materiales", "Materiales"], ["subidas", "Mejoras"], ["cuaderno", "Cuaderno"], ["records", "Récords"], ["ajustes", "Ajustes"]]
const NARROW := 760.0
const QUALITY := ["Baja", "Media", "Alta"]

var opts := {}  # los ajustes de la sección
var records: Array = []
var notes: Array = []
var mode := "inicio"  # inicio, pausa, fin
var loading := true

var play_button: Button
var menu_button: Button
var tabs := {}
var title: Label
var sub: Label
var body: VBoxContainer
var _box: BoxContainer
var _left: VBoxContainer
var _sheet: PanelContainer
var _scroll: ScrollContainer
var _page := "ayuda"
var _shade: ColorRect


func _init() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.02, 0.02, 0.035, 0.45)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	var m := Ui.margin(20, 16, 20, 16)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(m)
	_box = BoxContainer.new()
	_box.add_theme_constant_override("separation", 20)
	m.add_child(_box)
	_left = Ui.vbox(8)
	_left.custom_minimum_size.x = 250.0
	_box.add_child(_left)
	title = Ui.label("ASEDIO", "H1")
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color("#E2574C"))
	_left.add_child(title)
	sub = Ui.para("Eres el último soldado del taller. Ellos tienen garras, y cada ronda se las cambian por otras mejores.", "Body", "text")
	_left.add_child(sub)
	_left.add_child(Ui.gap(6))
	play_button = Pill.new("Jugar", "PillGold", false)
	play_button.custom_minimum_size.y = 52.0
	play_button.add_theme_font_size_override("font_size", 19)
	play_button.pressed.connect(func() -> void: (resume if mode == "pausa" else play).emit())
	_left.add_child(play_button)
	menu_button = Pill.new("Terminar la partida", "Pill", false)
	menu_button.custom_minimum_size.y = 44.0
	menu_button.pressed.connect(func() -> void: quit_game.emit())
	_left.add_child(menu_button)
	var row := Ui.flow(6, 6)
	for p: Array in PAGES:
		var b := Pill.new(p[1])
		b.custom_minimum_size.y = 44.0
		b.pressed.connect(show_page.bind(p[0]))
		tabs[p[0]] = b
		row.add_child(b)
	_left.add_child(row)
	_sheet = PanelContainer.new()
	var st := AppTheme.box(Color(Palette.color("panel"), 0.88), 18, Palette.color("line"), 1, 18.0, 16.0)
	_sheet.add_theme_stylebox_override("panel", st)
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(_sheet)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_sheet.add_child(_scroll)
	body = Ui.vbox(12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(body)
	resized.connect(_layout)


func _layout() -> void:
	var narrow := size.x < NARROW
	_box.vertical = narrow
	_left.custom_minimum_size.x = 0.0 if narrow else 250.0
	title.add_theme_font_size_override("font_size", 34 if narrow or size.y < 520.0 else 52)
	sub.visible = size.y > 460.0


func show_mode(m: String) -> void:
	mode = m
	title.text = { "inicio": "ASEDIO", "pausa": "PAUSA", "fin": "HAS CAÍDO" }[m]
	menu_button.visible = m == "pausa"
	refresh()
	show_page(_page if m != "fin" else "records")


func refresh() -> void:
	play_button.disabled = loading
	play_button.text = "Preparando el edificio…" if loading else { "inicio": "Jugar", "pausa": "Seguir", "fin": "Otra partida" }[mode]


func show_page(id: String) -> void:
	_page = id
	for k: String in tabs:
		(tabs[k] as Pill).set_on(k == id)
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	match id:
		"ayuda":
			_help()
		"fieras":
			_beasts()
		"materiales":
			_materials()
		"subidas":
			_upgrades()
		"cuaderno":
			_notebook()
		"records":
			_records()
		"ajustes":
			_settings()


func _card(head: String, text: String, col := "") -> void:
	var v := Ui.vbox(4)
	var h := Ui.para(head, "CardTitle")
	if col != "":
		h.add_theme_color_override("font_color", Palette.color(col))
	v.add_child(h)
	v.add_child(Ui.para(text, "Body", "text"))
	body.add_child(v)


func _help() -> void:
	if mode == "pausa":
		_keys()
	_card("Aguanta", "Las fieras rompen los tablones de las ventanas y entran. Mantén «Usar» junto a una ventana para reforzarla: dan puntos. Aciertos y muertes también, y a la cabeza más.")
	_card("Gasta bien", "En las paredes hay armas, munición y mejoras; pégate y pulsa «Usar». Las puertas con escombros abren salas nuevas, con más ventanas que vigilar y mejor material dentro.")
	_card("Cambia de tablas", "Empiezas con pino. Hay once materiales, del ABS y la puerta de coche al zafiro y el diamante. Cada uno se raya, se dobla o estalla a su manera, y para cada uno hay una garra que puede con él.")
	_card("Ojo con las ventanas", "Una garra que atraviesa la tabla de lado a lado también te alcanza a ti si estás pegado.")
	_card("Todo sube de nivel", "Con la ventana entera, «Usar» mejora su marco. El banco del armero reforja el arma, las mejoras del soldado tienen tres niveles y la prensa da munición especial. Cada compra encarece la siguiente.")
	_card("Da la luz", "El cuadro eléctrico está en las calderas. Con corriente funcionan las trampas, el banco, la prensa y los marcos electrificados.")
	_card("Las garras mejoran", "Primero queratina. Después titanio, acero, hematites, tungsteno, moissanita y diamante. Cada seis rondas, una bandada de rapaces; al acabarla, munición.")
	if mode != "pausa":
		_keys()


func _keys() -> void:
	body.add_child(Ui.label("Mandos", "CardTitle"))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 5)
	for r in [["W A S D · ratón", "Andar y mirar"], ["Clic izq. · clic der.", "Disparar · apuntar"], ["Mayús", "Correr"], ["E", "Usar: comprar, abrir y, mantenido, reforzar"], ["R", "Recargar"],
		["Q o rueda", "Cambiar de arma"], ["V", "Cuchillo"], ["G", "Granada"], ["F", "Mascar el chicle"], ["Esc", "Pausa"], ["Mando", "Palancas, RT, LT, A usar, X recargar, Y arma, B cuchillo, LB granada, RB chicle"],
		["Táctil", "Mitad izquierda, andar; derecha, mirar; botones en pantalla"]]:
		g.add_child(Ui.label(r[0], "StatVal"))
		var p := Ui.para(r[1], "Body", "text")
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(p)
	body.add_child(g)


func _beasts() -> void:
	body.add_child(Ui.para("Los animales del laboratorio, con sus garras de verdad. La vida y el daño son números del juego.", "Note"))
	for id: String in D.SPECIES:
		var s: Dictionary = D.SPECIES[id]
		var names := (s.attacks as Array).map(func(a: String) -> String: return String(D.ATTACKS[a].name).to_lower())
		var how := "Vuela" if bool(s.air) else "Va por tierra"
		_card("%s · desde la ronda %d" % [s.name, s.from], "%s y se cuela por %d tablones rotos. Ataca con: %s." % [how, s.gap, ", ".join(names)])


## Lo que aguanta cada tablón, según la garra: los golpes del mejor ataque del tigre, el animal que las lleva todas.
func _materials() -> void:
	body.add_child(Ui.para("Golpes de tigre que aguanta un tablón entero, según el material de la garra. Sale de la física del laboratorio: dureza de la garra y del tablón, grosor y fuerza del animal. En rosa, dura dos golpes o menos; «↦», alguna garra lo atraviesa de lado a lado.", "Note"))
	for j in D.BOARDS.size():
		var b: Dictionary = D.BOARDS[j]
		var v := Ui.vbox(4)
		v.add_child(Ui.para("%s · %d mm%s" % [b.name, int(b.mm), "" if int(b.price) == 0 else " · %s puntos" % Hud.money(int(b.price))], "CardTitle"))
		v.add_child(Ui.para(b.note, "Body", "text"))
		var row := Ui.flow(14, 4)
		for i in D.TIERS.size():
			var r := Bar.best("tigre", i, j)
			var n := int(r.hits)
			row.add_child(Ui.label("%s %d%s" % [D.TIERS[i].name, n, " ↦" if r.through else ""], "PillMono", "rose" if n <= 2 else ("text" if n < 10 else "mint")))
		v.add_child(row)
		body.add_child(v)


func _upgrades() -> void:
	body.add_child(Ui.para("Los precios son los de la primera compra: todos crecen después. Son números del juego.", "Note"))
	var rows := []
	for f: Dictionary in Shop.FRAMES.slice(1):
		rows.append("%s · %s. %s" % [f.name, Hud.money(int(f.price)), f.note])
	_card("Marco de cada ventana", "\n".join(rows))
	rows = []
	for f: Dictionary in Shop.FORGE.slice(1):
		rows.append("Con %s · %s. Daño ×%s y cargador ×%s." % [f.tag, Hud.money(int(f.price)), str(f.dmg).trim_suffix(".0").replace(".", ","), str(f.mag).trim_suffix(".0").replace(".", ",")])
	_card("Banco del armero", "\n".join(rows))
	rows = []
	for id: String in D.PERKS:
		rows.append("%s · %s. %s" % [D.PERKS[id].name, Hud.money(Shop.perk_price(id, {})), D.PERKS[id].note])
	_card("Mejoras del soldado, de tres niveles", "\n".join(rows))
	rows = []
	for id: String in Shop.ROUNDS:
		rows.append("%s. %s" % [Shop.ROUNDS[id].name, Shop.ROUNDS[id].note])
	_card("Prensa de munición · %s" % Hud.money(Shop.ROUNDS_PRICE), "\n".join(rows))
	rows = []
	for id: String in Shop.GUMS:
		rows.append("%s. %s" % [Shop.GUMS[id].name, Shop.GUMS[id].note])
	_card("Chicles · %s" % Hud.money(Shop.GUM_PRICE), "\n".join(rows))


## Las hojas encontradas, en cualquier partida.
func _notebook() -> void:
	body.add_child(Ui.para("Hay %d hojas repartidas por el edificio. Llevas %d. Encontrarlas todas en una partida da %s puntos." % [D.NOTES.size(), notes.size(), Hud.money(D.NOTES_PRIZE)], "Note"))
	for i in D.NOTES.size():
		if notes.has(i):
			_card(D.NOTES[i].title, D.NOTES[i].text, "gold")
		else:
			_card("Hoja %d" % (i + 1), "Sin encontrar.")


func _records() -> void:
	if mode == "fin" and not records.is_empty():
		var last: Dictionary = opts.get("last", {})
		if not last.is_empty():
			var st: Dictionary = last
			_card("Llegaste a la ronda %d" % int(st.round), "%d fieras, %d a la cabeza, %d %% de acierto, %d tablones puestos y %d perdidos." % [st.kills, st.crits, st.aim, st.boards, st.lost], "gold")
	body.add_child(Ui.label("Mejores partidas", "CardTitle"))
	if records.is_empty():
		body.add_child(Ui.para("Todavía ninguna. La primera es tuya.", "Body", "text"))
	for i in records.size():
		var r: Dictionary = records[i]
		body.add_child(Ui.para("%d.  Ronda %d · %d fieras · %s" % [i + 1, r.round, r.kills, r.day], "StatVal" if i == 0 else "Body"))


func _settings() -> void:
	var s := ValueSlider.new("Sensibilidad", "", 0.2, 3.0, 0.05)
	s.set_value(float(opts.sens), "%.2f" % float(opts.sens))
	s.value_changed.connect(func(v: float) -> void:
		s.set_value(v, "%.2f" % v)
		setting.emit("sens", v))
	body.add_child(s)
	var f := ValueSlider.new("Campo de visión", "", 60.0, 100.0, 1.0)
	f.set_value(float(opts.fov), "%d°" % int(opts.fov))
	f.value_changed.connect(func(v: float) -> void:
		f.set_value(v, "%d°" % int(v))
		setting.emit("fov", v))
	body.add_child(f)
	var inv := Pill.new("Invertir la vista vertical")
	inv.custom_minimum_size.y = 44.0
	inv.set_on(bool(opts.invert))
	inv.toggled.connect(func(on: bool) -> void: setting.emit("invert", on))
	body.add_child(inv)
	body.add_child(Ui.label("Calidad", "CardTitle"))
	var row := Ui.flow(6, 6)
	for i in 3:
		var b := Pill.new(QUALITY[i])
		b.custom_minimum_size.y = 44.0
		b.set_on(int(opts.quality) == i)
		b.pressed.connect(func() -> void:
			setting.emit("quality", i)
			show_page("ajustes"))
		row.add_child(b)
	body.add_child(row)
	body.add_child(Ui.para("Baja quita las sombras y dibuja a menos resolución. Cambiarla termina la partida en curso.", "Note"))
