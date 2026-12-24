## Taller industrial · tarjeta del tutorial de afilado: elegir la receta, la chuleta con sus valores, el paso de ahora
## explicado y los botones «Siguiente» y «Hazlo por mí». El paso va aparte, en `dock`: la página lo pone fijo abajo, para
## que se lea siempre aunque el panel baje hasta un mando. Se puede apagar entero, o dejar solo el texto sin el guiado con
## zoom. No calcula nada: el paso viene hecho de core/taller/sharpening_guide.gd y aquí solo se pinta.
extends "res://app/taller/ui/card.gd"

signal pick_recipe(id: String)
signal go
signal stop
signal run(op: String, args: Array)
signal guided_changed(on: bool)

const Recipes = preload("res://core/taller/sharpening_recipes.gd")
const Guide = preload("res://core/taller/sharpening_guide.gd")

var enabled := true
var guided := true
var group := "cero"
var recipe_id := "primera_broca"

var toggle: Button
var guided_toggle: Button
var content: VBoxContainer
var group_chips := {}
var recipe_opt: OptionButton
var cheat_grid: GridContainer
var why_label: Label
var go_button: Button
var dock: PanelContainer
var step_box: VBoxContainer
var step_count: Label
var step_bar: ProgressBar
var step_title: Label
var step_text: Label
var tool_button: Button
var next_button: Button
var do_button: Button
var again_button: Button

var _t: Dictionary = {}


func _init() -> void:
	super("Tutorial paso a paso", "para quien empieza de cero")
	var top := HFlowContainer.new()
	toggle = Style.button("Tutorial activado", "TallerFicha", true)
	toggle.set_pressed_no_signal(true)
	toggle.toggled.connect(set_enabled)
	top.add_child(toggle)
	guided_toggle = Style.button("Guiado con zoom", "TallerFicha", true)
	guided_toggle.set_pressed_no_signal(true)
	guided_toggle.tooltip_text = "La cámara se acerca, la pantalla baja hasta el botón que toca y lo rodea. Apagado, solo el texto del paso."
	guided_toggle.toggled.connect(_on_guided)
	top.add_child(guided_toggle)
	body.add_child(top)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	body.add_child(content)
	content.add_child(Style.label("¿Qué quieres afilar? Elige y pulsa «Empezar».", "TallerTenue", true))
	var gc := Style.chips(Recipes.GROUPS, set_group)
	group_chips = gc.buttons
	content.add_child(gc.box)
	recipe_opt = Style.options([], func(_id: String) -> void: pass)
	content.add_child(recipe_opt)
	why_label = Style.label("", "TallerTenue", true)
	content.add_child(why_label)
	cheat_grid = Style.grid()
	content.add_child(cheat_grid)
	go_button = Style.button("Empezar", "TallerAccion")
	go_button.pressed.connect(func() -> void: go.emit())
	content.add_child(go_button)
	dock = PanelContainer.new()
	dock.name = "PasoDelTutorial"
	dock.theme_type_variation = "TallerTarjetaPanel"
	step_box = VBoxContainer.new()
	step_box.add_theme_constant_override("separation", 4)
	dock.add_child(step_box)
	step_count = Style.label("", "TallerNota")
	step_box.add_child(step_count)
	step_bar = Style.bar()
	step_bar.custom_minimum_size.y = 6.0
	step_bar.show_percentage = false
	step_box.add_child(step_bar)
	step_title = Style.label("", "TallerTarjeta", true)
	step_box.add_child(step_title)
	step_text = Style.label("", "", true)
	step_box.add_child(step_text)
	var nav := HFlowContainer.new()
	tool_button = Style.button("Coger la herramienta", "TallerAccion")
	tool_button.pressed.connect(_run_target)
	nav.add_child(tool_button)
	next_button = Style.button("Siguiente", "TallerAccion")
	next_button.pressed.connect(_run_target)
	nav.add_child(next_button)
	do_button = Style.button("Hazlo por mí")
	do_button.tooltip_text = "Hace este paso y pasa al siguiente"
	do_button.pressed.connect(_run_target)
	nav.add_child(do_button)
	again_button = Style.button("Volver a empezar")
	again_button.pressed.connect(func() -> void: go.emit())
	nav.add_child(again_button)
	var leave := Style.button("Salir")
	leave.pressed.connect(func() -> void: stop.emit())
	nav.add_child(leave)
	step_box.add_child(nav)
	set_group("cero")
	paint({})


func set_enabled(on: bool) -> void:
	enabled = on
	toggle.set_pressed_no_signal(on)
	toggle.text = "Tutorial activado" if on else "Tutorial apagado"
	guided_toggle.visible = on
	content.visible = on
	if not on:
		stop.emit()


func _on_guided(on: bool) -> void:
	guided = on
	guided_changed.emit(on)


func set_group(id: String) -> void:
	group = id
	Style.pick_chip(group_chips, id)
	var rs := Recipes.in_group(id)
	recipe_opt.clear()
	for c in recipe_opt.item_selected.get_connections():
		recipe_opt.item_selected.disconnect(c["callable"])
	var ids: Array = []
	for r: Dictionary in rs:
		recipe_opt.add_item(str(r["name"]))
		ids.append(str(r["id"]))
	recipe_opt.set_meta("ids", ids)
	recipe_opt.item_selected.connect(func(i: int) -> void: select(ids[i]))
	select(ids[0])


## Elige una receta (sin empezarla): enseña por qué ese ángulo y su chuleta.
func select(id: String) -> void:
	var r := Recipes.by_id(id)
	if r.is_empty():
		return
	recipe_id = id
	if str(r["group"]) != group:
		set_group(str(r["group"]))
		recipe_id = id
	Style.pick_option(recipe_opt, id)
	why_label.text = str(r["why"])
	why_label.visible = why_label.text != ""
	Style.clear(cheat_grid)
	for row: Array in Guide.cheat(r):
		Style.grid_row(cheat_grid, str(row[0])).text = str(row[1])
	pick_recipe.emit(id)


func _run_target() -> void:
	if str(_t.get("op", "")) != "":
		run.emit(str(_t["op"]), _t["args"])


## El paso de ahora ({} o apagado: solo la elección).
func paint(t: Dictionary) -> void:
	_t = t
	var on := bool(t.get("on", false))
	dock.visible = on
	go_button.text = "Empezar este" if on else "Empezar"
	if not on:
		return
	var i := int(t["index"])
	var n := int(t["total"])
	var done := bool(t["done"])
	var lesson := str(t["op"]) == "next"
	var tool_step := str(t["id"]) == "herramienta"
	step_count.text = "Terminado" if done else "Paso %d de %d" % [i, n]
	step_bar.max_value = n
	step_bar.value = n if done else i - 1
	step_title.text = str(t["title"])
	step_text.text = str(t["text"])
	next_button.visible = lesson
	tool_button.visible = tool_step
	do_button.visible = not lesson and not tool_step and not done and not bool(t["wait"])


## El control de la tarjeta que señala el guiado (null si no es suyo).
func node_of(id: String) -> Control:
	match id:
		"siguiente":
			return next_button
		"herramienta":
			return tool_button
		"elegir":
			return recipe_opt
	return null
