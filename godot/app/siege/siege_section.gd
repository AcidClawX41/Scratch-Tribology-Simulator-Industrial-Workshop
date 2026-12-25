## Modo asedio · raíz de la sección. app/main.gd la carga como las otras dos: headline(), go_back() y settings_path. Aquí
## van el menú, los mandos (teclado y ratón, mando y táctil), la pausa y los récords; la partida está en siege_play.gd.
## Sin ventana (tests) no crea la escena 3D.
extends Control

const Menu = preload("res://app/siege/siege_menu.gd")
const Hud = preload("res://app/siege/siege_hud.gd")
const Play = preload("res://app/siege/siege_play.gd")
const SettingsFile = preload("res://app/common/settings_file.gd")
const Device = preload("res://app/common/device.gd")

signal immersive(on: bool)

const FILE_SECTION := "asedio"
const MOUSE := 0.0022
const PAD_LOOK := 2.9
const TOUCH_LOOK := 0.0052
const TOP := 5

var settings_path := ""
var opts := { "sens": 1.0, "fov": 74.0, "invert": false, "quality": 2 }
var records: Array = []
var notes: Array = []  # las hojas del cuaderno encontradas en cualquier partida
var menu: Menu
var hud: Hud
var play: Play
var view: SubViewportContainer
var port: SubViewport
var playing := false
var use_3d := true

var _built := false
var _over_t := -1.0
var _stick_id := -1
var _look_id := -1
var _pads := {}  # dedo → botón
var _touch := { "fire": false, "ads": false, "use": false }
var _wait := 0


func _ready() -> void:
	build()
	visibility_changed.connect(_on_shown)
	_on_shown()


func build() -> void:
	if _built:
		return
	_built = true
	opts.quality = 0 if OS.has_feature("mobile") else 2
	_load()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.022, 0.035)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	view = SubViewportContainer.new()
	view.stretch = true
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	port = SubViewport.new()
	port.own_world_3d = true
	port.audio_listener_enable_3d = true
	port.handle_input_locally = false
	port.gui_disable_input = true
	view.add_child(port)
	hud = Hud.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.visible = false
	add_child(hud)
	menu = Menu.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.opts = opts
	menu.records = records
	menu.notes = notes
	menu.play.connect(start)
	menu.resume.connect(resume)
	menu.quit_game.connect(finish)
	menu.setting.connect(_on_setting)
	add_child(menu)
	menu.show_mode("inicio")


func headline() -> String:
	return "Asedio al taller"


func headlines() -> Array:
	return [headline()]


## Atrás (Android) y Esc: de la partida a la pausa.
func go_back() -> bool:
	if playing:
		pause()
		return true
	return false


func _on_shown() -> void:
	if not is_visible_in_tree():
		if playing:
			pause()
		return
	if play == null and use_3d and DisplayServer.get_name() != "headless":
		_wait = 3  # deja que el menú se pinte antes de construir el edificio


func make_play() -> void:
	if play != null:
		play.queue_free()
		port.remove_child(play)
	_quality()
	play = Play.new()
	port.add_child(play)
	play.build(int(opts.quality))
	play.said.connect(_on_said)
	play.player.hit_mark.connect(hud.mark)
	play.player.fov = float(opts.fov)
	menu.loading = false
	menu.refresh()


func _quality() -> void:
	var q := int(opts.quality)
	view.stretch_shrink = 1
	port.scaling_3d_scale = [0.7, 0.9, 1.0][q]
	port.msaa_3d = Viewport.MSAA_DISABLED if q == 0 else Viewport.MSAA_2X
	port.positional_shadow_atlas_size = [0, 1024, 4096][q]


# ════════ Partida ════════

func start() -> void:
	if play == null:
		return
	play.new_game("asedio-%d" % int(Time.get_unix_time_from_system()))
	hud.bind(play.game, play.player)
	_over_t = -1.0
	resume()


func resume() -> void:
	playing = true
	_touch = { "fire": false, "ads": false, "use": false }
	_pads.clear()
	_stick_id = -1
	_look_id = -1
	hud.stick = Vector2.ZERO
	hud.touch = OS.has_feature("mobile") or hud.touch
	menu.visible = false
	hud.visible = true
	play.show_menu(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if hud.touch else Input.MOUSE_MODE_CAPTURED
	_landscape(true)
	immersive.emit(true)


func pause() -> void:
	if not playing:
		return
	playing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	play.running = false
	play.audio.quiet(true)
	hud.visible = false
	menu.visible = true
	menu.show_mode("pausa")
	menu.play_button.grab_focus()
	_landscape(false)
	immersive.emit(false)


## Fin: por caer o por dejarlo. Guarda la marca.
func finish() -> void:
	var g := play.game
	var st := g.stats
	var last := { "round": maxi(g.round_n, 1), "kills": int(st.kills), "crits": int(st.crits), "boards": int(st.boards), "lost": int(st.lost),
		"aim": int(round(100.0 * float(st.hits) / maxf(float(st.shots), 1.0))), "day": Time.get_date_string_from_system() }
	opts["last"] = last
	if int(st.kills) > 0:
		add_record(last)
	playing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	menu.visible = true
	menu.show_mode("fin")
	menu.play_button.grab_focus()
	play.show_menu(true)
	_landscape(false)
	immersive.emit(false)


## En el teléfono la partida va apaisada; al volver al menú, como estaba.
func _landscape(on: bool) -> void:
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE if on else DisplayServer.SCREEN_SENSOR)


func add_record(r: Dictionary) -> void:
	records.append({ "round": r.round, "kills": r.kills, "day": r.day })
	records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.round > b.round or (a.round == b.round and a.kills > b.kills))
	while records.size() > TOP:
		records.pop_back()
	_save()


func _on_said(ev: Dictionary) -> void:
	hud.on(ev)
	if ev.k == "nota" and not notes.has(int(ev.i)):
		notes.append(int(ev.i))
		_save()
	if ev.k == "fin":
		_over_t = 2.2


func _process(dt: float) -> void:
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			make_play()
	if playing:
		_read(dt)
		if _over_t >= 0.0:
			_over_t -= dt
			if _over_t < 0.0:
				finish()


# ════════ Mandos ════════

func _read(dt: float) -> void:
	var p := play.player
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var look := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	pad = pad if pad.length() > 0.2 else Vector2.ZERO
	look = look if look.length() > 0.14 else Vector2.ZERO
	var k := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var cap := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var w := p.want
	w.move = (k + pad + hud.stick).limit_length(1.0)
	w.fire = (cap and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4 or _touch.fire
	w.ads = (cap and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4 or _touch.ads
	w.run = Input.is_physical_key_pressed(KEY_SHIFT) or pad.length() > 0.97 or hud.stick.length() > 0.95
	w.use = Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, JOY_BUTTON_A) or _touch.use
	if look != Vector2.ZERO:
		var v := look * look.length() * PAD_LOOK * dt * float(opts.sens)
		_turn(Vector2(v.x, v.y * 0.75))
		p.assist = true
		hud.keys = false


func _turn(v: Vector2) -> void:
	var p := play.player
	v *= lerpf(1.0, p.cam.fov / p.fov * 0.8, p.arms.ads)
	p.look(Vector2(v.x, -v.y if bool(opts.invert) else v.y))


func _input(e: InputEvent) -> void:
	if not playing or not is_visible_in_tree():
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_turn((e as InputEventMouseMotion).relative * MOUSE * float(opts.sens))
		play.player.assist = false
		hud.keys = true
	elif e is InputEventScreenTouch:
		_finger(e.index, get_global_transform().affine_inverse() * e.position, e.pressed)
	elif e is InputEventScreenDrag:
		_drag(e.index, get_global_transform().affine_inverse() * e.position, e.relative)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			play.player.swap()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				pause()
			KEY_R:
				play.player.reload()
			KEY_Q:
				play.player.swap()
			KEY_1:
				play.player.swap(0)
			KEY_2:
				play.player.swap(1)
			KEY_V:
				play.player.knife()
			KEY_G:
				play.player.grenade()
			KEY_3:
				play.player.swap(2)
			KEY_F:
				play.player.chew()
			_:
				return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_START:
				pause()
			JOY_BUTTON_X:
				play.player.reload()
			JOY_BUTTON_Y:
				play.player.swap()
			JOY_BUTTON_B:
				play.player.knife()
			JOY_BUTTON_LEFT_SHOULDER:
				play.player.grenade()
			JOY_BUTTON_RIGHT_SHOULDER:
				play.player.chew()
	else:
		return
	get_viewport().set_input_as_handled()


func _finger(i: int, p: Vector2, down: bool) -> void:
	if down:
		if not hud.touch:
			hud.touch = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		play.player.assist = true
		hud.layout_pads()
		var id := hud.pad_at(p)
		if id != "":
			_pads[i] = id
			_tap(id)
		elif p.x < size.x * 0.45 and _stick_id < 0:
			_stick_id = i
			hud.stick_at = p
		elif _look_id < 0:
			_look_id = i
		return
	if _pads.has(i):
		if _touch.has(_pads[i]) and _pads[i] != "ads":
			_touch[_pads[i]] = false
		_pads.erase(i)
	if i == _stick_id:
		_stick_id = -1
		hud.stick = Vector2.ZERO
		hud.stick_at = Vector2.INF
	if i == _look_id:
		_look_id = -1


func _tap(id: String) -> void:
	match id:
		"fire", "use":
			_touch[id] = true
		"ads":
			_touch.ads = not _touch.ads
		"reload":
			play.player.reload()
		"swap":
			play.player.swap()
		"knife":
			play.player.knife()
		"nade":
			play.player.grenade()
		"gum":
			play.player.chew()
		"pause":
			pause()


func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	if i == _stick_id:
		hud.stick = ((p - hud.stick_at) / 58.0).limit_length(1.0)
	elif i == _look_id or _pads.get(i, "") == "fire":
		_turn(rel * TOUCH_LOOK * float(opts.sens))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and playing:
		pause()


# ════════ Ajustes y récords ════════

func _on_setting(key: String, v: Variant) -> void:
	if opts.get(key) == v:
		return
	opts[key] = v
	_save()
	if play == null:
		return
	if key == "fov":
		play.player.fov = float(v)
	elif key == "quality":
		menu.loading = true
		menu.show_mode("inicio")
		_wait = 2


func _load() -> void:
	if settings_path == "":
		return
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	opts.sens = clampf(float(cfg.get_value(FILE_SECTION, "sens", opts.sens)), 0.2, 3.0)
	opts.fov = clampf(float(cfg.get_value(FILE_SECTION, "fov", opts.fov)), 60.0, 100.0)
	opts.invert = bool(cfg.get_value(FILE_SECTION, "invert", false))
	opts.quality = clampi(int(cfg.get_value(FILE_SECTION, "quality", opts.quality)), 0, 2)
	var found: Variant = cfg.get_value(FILE_SECTION, "notes", [])
	if found is Array:
		for x: Variant in found:
			if x is int and int(x) >= 0 and int(x) < Menu.D.NOTES.size() and not notes.has(x):
				notes.append(x)
	var r: Variant = cfg.get_value(FILE_SECTION, "records", [])
	if r is Array:
		for x: Variant in r:
			if x is Dictionary and (x as Dictionary).has_all(["round", "kills", "day"]):
				records.append(x)


func _save() -> void:
	if settings_path == "":
		return
	var cfg := SettingsFile.open_or_new(settings_path)
	for k: String in ["sens", "fov", "invert", "quality"]:
		cfg.set_value(FILE_SECTION, k, opts[k])
	cfg.set_value(FILE_SECTION, "records", records)
	cfg.set_value(FILE_SECTION, "notes", notes)
	SettingsFile.store(cfg, settings_path)
