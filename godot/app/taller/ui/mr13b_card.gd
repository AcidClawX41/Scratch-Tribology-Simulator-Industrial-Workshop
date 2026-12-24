## Taller industrial · los mandos de la MR-13B en el orden de su manual: pinza, broca, WEB DIAMETER, alinear, ángulo,
## interruptor, pasador y los dos lados del alma. Manda órdenes a core/taller/mr13b.gd y pinta lo que responde.
extends "res://app/taller/ui/card.gd"

## Una orden para la máquina: [método, args…].
signal order(call: Array)

const Mr13b = preload("res://core/taller/mr13b.gd")
const Fmt = preload("res://app/taller/ui/fmt.gd")

var collet_chips := {}
var insert_button: Button
var dial: Dictionary
var align_button: Button
var lip_label: Label
var angle: Dictionary
var power_button: Button
var pin_chips := {}
var split_buttons: Array[Button] = []
var clean_button: Button
var prepare_button: Button
var notice: Label

var _serial := -1


func _init() -> void:
	super("MR-13B · puesta a punto", "según su manual")
	notice = Style.label("", "TallerAviso", true)
	notice.visible = false
	body.add_child(notice)
	prepare_button = Style.button("Preparar todo de golpe")
	prepare_button.tooltip_text = "Pinza, broca, mando, alineado, ángulo y encendido"
	prepare_button.pressed.connect(func() -> void: order.emit(["prepare"]))
	body.add_child(prepare_button)
	body.add_child(Style.label("1 · Pinza ER20", "TallerTenue"))
	var cc := Style.chips(Mr13b.COLLETS.map(func(n: int) -> Array: return [n, str(n)]), func(n: int) -> void: order.emit(["choose_collet", n]))
	collet_chips = cc.buttons
	body.add_child(cc.box)
	insert_button = _button("2 · Meter la broca (asoma 35 mm)", ["insert"])
	dial = Style.slider("3 · Mando WEB DIAMETER", 3.0, 13.0, 0.5, func(v: float) -> void: order.emit(["set_dial", v]))
	body.add_child(dial.row)
	align_button = _button("4 · Alinear y apretar", ["align"])
	lip_label = Style.label("", "TallerNota", true)
	body.add_child(lip_label)
	angle = Style.slider("5 · Escala del ángulo de punta", Mr13b.ANGLE_MIN, Mr13b.ANGLE_MAX, 1.0, func(v: float) -> void: order.emit(["set_angle", v]))
	body.add_child(angle.row)
	power_button = Style.button("6 · Encender", "TallerAccion")
	power_button.pressed.connect(func() -> void: order.emit(["set_power", null]))
	body.add_child(power_button)
	body.add_child(Style.label("7 · Afila la punta con «Afilar». Después, afina el centro:", "TallerTenue", true))
	var pc := Style.chips(Mr13b.PINS.map(func(id: String) -> Array: return [id, id]), func(id: String) -> void: order.emit(["set_pin", id]))
	pin_chips = pc.buttons
	for id: String in pin_chips:
		(pin_chips[id] as Button).tooltip_text = "Pasador en %s" % str(Mr13b.PIN_TEXT[id])
	body.add_child(pc.box)
	var row := HFlowContainer.new()
	for side in 2:
		var b := Style.button("")
		b.pressed.connect(func() -> void: order.emit(["start_split", side]))
		split_buttons.append(b)
		row.add_child(b)
	body.add_child(row)
	clean_button = _button("8 · Sacar la broca y limpiar", ["clean"])


func _button(text: String, call: Array) -> Button:
	var b := Style.button(text)
	b.pressed.connect(func() -> void: order.emit(call))
	body.add_child(b)
	return b


## Pinta el estado (solo si ha cambiado o hay un aviso nuevo).
func paint(m: Mr13b, message: String) -> void:
	if notice.text != message:
		notice.text = message
		notice.visible = message != ""
	if m.serial == _serial:
		return
	_serial = m.serial
	Style.pick_chip(collet_chips, m.collet)
	insert_button.disabled = m.inserted
	(dial.slider as HSlider).set_value_no_signal(m.dial)
	(dial.value as Label).text = Fmt.num(m.dial, 0 if is_equal_approx(m.dial, roundf(m.dial)) else 1)
	lip_label.text = m.lip_text()
	(angle.slider as HSlider).set_value_no_signal(m.angle)
	(angle.value as Label).text = Fmt.unit(m.angle, 0, "°")
	power_button.text = "Apagar" if m.power else "6 · Encender"
	if m.power and not m.ready():
		power_button.text = "Apagar · cogiendo velocidad: %s de 10 s" % Fmt.num(floorf(m.warm_s), 0)
	Style.pick_chip(pin_chips, m.pin)
	for side in 2:
		var p := float(m.split[side])
		split_buttons[side].text = "Lado %d%s" % [side + 1, " · hecho" if p >= 1.0 else (" · %s %%" % Fmt.num(p * 100.0, 0) if m.splitting == side else "")]


## El control que señala el guiado: «pinza:8», «meter», «mando», «alinear», «angulo», «encender», «pasador:4-5», «lado:0»,
## «limpiar».
func node_of(id: String, arg: String) -> Control:
	match id:
		"pinza":
			return collet_chips.get(int(arg))
		"meter":
			return insert_button
		"mando":
			return dial.row
		"alinear":
			return align_button
		"angulo":
			return angle.row
		"encender":
			return power_button
		"pasador":
			return pin_chips.get(arg)
		"lado":
			return split_buttons[int(arg)]
		"limpiar":
			return clean_button
	return null
