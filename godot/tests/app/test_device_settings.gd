## Ajustes del aparato y del programa: escala automática por sistema, zona segura y teclado del teléfono, botón Atrás de
## Android, volumen, tamaño, ahorro de batería y archivos de ajustes rotos.
extends "res://tests/case.gd"

const Main = preload("res://app/main.tscn")
const Device = preload("res://app/common/device.gd")
const SettingsFile = preload("res://app/common/settings_file.gd")
const CFG := "user://test_ajustes_aparato.cfg"


func before_each() -> void:
	for p in [CFG, CFG + ".roto", CFG + ".nuevo"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _restore_globals() -> void:
	AudioServer.set_bus_mute(0, false)
	AudioServer.set_bus_volume_db(0, 0.0)
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false


func _new_main() -> Control:
	var m: Control = Main.instantiate()
	m.settings_path = CFG
	m.setup()
	return m


func test_escala_automatica() -> void:
	assert_eq(Device.auto_scale("Windows", false, 1.0, 96.0), 1.0, "Windows al 100 %")
	assert_eq(Device.auto_scale("Windows", false, 1.0, 144.0), 1.5, "Windows al 150 %")
	assert_eq(Device.auto_scale("Windows", false, 1.0, 192.0), 2.0, "Windows al 200 %")
	assert_eq(Device.auto_scale("macOS", false, 2.0, 220.0), 2.0, "Retina: la que da el sistema")
	assert_eq(Device.auto_scale("Linux", false, 1.0, 163.0), 1.0, "X11: los puntos por pulgada no son lo que se ha elegido")
	assert_eq(Device.auto_scale("Linux", false, 1.0, 163.0, "2"), 2.0, "X11 con GDK_SCALE")
	assert_eq(Device.auto_scale("Android", true, 1.0, 420.0), 420.0 / 160.0, "Android")


func test_zona_segura_y_teclado() -> void:
	var win := Vector2(1080, 2400)
	assert_eq(Device.insets(win, Rect2(0, 0, 1080, 2400), 0.0, 3.0), Vector4.ZERO, "sin muesca")
	assert_eq(Device.insets(win, Rect2(0, 90, 1080, 2250), 0.0, 3.0), Vector4(0, 30, 0, 20), "muesca arriba y gestos abajo")
	assert_eq(Device.insets(win, Rect2(0, 90, 1080, 2250), 900.0, 3.0).w, 300.0, "con el teclado, lo que ocupa")
	assert_eq(Device.insets(Vector2(2400, 1080), Rect2(90, 0, 2310, 1080), 0.0, 3.0).x, 30.0, "tumbado, la muesca a la izquierda")
	assert_eq(Device.insets(win, Rect2(), 0.0, 3.0), Vector4.ZERO, "sin datos de la zona segura")


func test_la_interfaz_se_aparta_de_la_muesca() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(390, 844)
	add_to_tree(vp)
	var m: Control = Main.instantiate()
	m.remember = false
	m.settings_path = CFG
	m.insets_source = func() -> Vector4: return Vector4(0, 40, 0, 24)
	vp.add_child(m)
	await wait_frames(4)
	assert_true(m.logo_box.get_global_rect().position.y >= 40.0, "la barra, por debajo de la muesca")
	assert_true(m.credits_button.get_global_rect().end.y <= 844.0 - 24.0, "el pie, por encima de la barra de gestos")
	m.show_credits()
	await wait_frames(3)
	var sheet: Rect2 = m.credits_overlay.sheet.get_global_rect()
	assert_true(sheet.position.y >= 40.0 and sheet.end.y <= 820.5, "y las hojas también (%s)" % sheet)
	for w in [390, 360]:
		vp.size.x = w
		await wait_frames(3)
		assert_true(m.graphics_button.visible, "%d px: «Ajustes» en el pie" % w)
		assert_true(m.foot.get_global_rect().end.x <= w + 0.5, "%d px: el pie cabe (%s)" % [w, m.foot.get_global_rect()])
	vp.remove_child(m)
	m.free()
	_restore_globals()


func test_atras_de_android() -> void:
	assert_false(bool(ProjectSettings.get_setting("application/config/quit_on_go_back")), "Godot no cierra el programa por su cuenta")
	var m := _new_main()
	var out := [0]
	m.quitter = func() -> void: out[0] += 1
	m.show_section("taller")
	m.pages["taller"].build()  # fuera del árbol no hay _ready()
	m.pages["taller"].select_machine("afiladora")
	m.show_credits()
	m.go_back()
	assert_false(m.credits_overlay.visible, "primero, la hoja abierta")
	m.pages["taller"].page("afiladora").start_tutorial("b8")
	m.go_back()
	assert_false(m.pages["taller"].page("afiladora").guide.active, "luego, el tutorial")
	assert_eq(m.pages["taller"].current_page(), "afiladora", "sin cambiar de máquina")
	m.go_back()
	assert_eq(m.pages["taller"].current_page(), "torno", "luego, a la primera máquina")
	m.go_back()
	assert_true(m.toast.visible and out[0] == 0, "la primera pulsación avisa")
	m.go_back()
	assert_eq(out[0], 1, "la segunda sale")
	m._process(m.EXIT_WINDOW_S + 0.1)
	assert_false(m.toast.visible, "el aviso se va")
	m.go_back()
	assert_eq(out[0], 1, "y hay que volver a pulsar dos veces")
	m.show_section("bio")
	m.pages["bio"].setup()
	m.pages["bio"].set_page("coche")
	m._process(m.EXIT_WINDOW_S + 0.1)
	m.go_back()
	assert_eq(m.pages["bio"].page, m.pages["bio"].PAGE_BENCH, "del coche, al banco")
	m.free()
	_restore_globals()


func test_volumen_tamano_y_bateria_se_recuerdan() -> void:
	var m := _new_main()
	m.show_graphics()
	m.volume_slider.slider.value_changed.emit(0.5)
	m.volume_slider.slider.drag_ended.emit(true)
	assert_near(AudioServer.get_bus_volume_db(0), linear_to_db(0.5), 1e-3, 0.0, "a la mitad")
	assert_eq(m.volume_slider.display.text, "50 %")
	(m.size_picker.buttons["1.5"] as Button).pressed.emit()
	m.saving_check.toggled.emit(true)
	assert_eq(Engine.max_fps, Device.SAVE_FPS, "ahorro: menos fotogramas")
	assert_true(OS.low_processor_usage_mode, "y ninguno si nada cambia")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(Engine.max_fps, Device.BACKGROUND_FPS, "en segundo plano, a pocos")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	m.free()
	var m2 := _new_main()
	assert_eq([m2.volume, m2.text_size, m2.saving], [0.5, 1.5, true], "recordados")
	m2.set_volume(0.0)
	assert_true(AudioServer.is_bus_mute(0), "a cero, silencio")
	m2.free()
	_restore_globals()


func test_un_archivo_roto_no_se_pisa() -> void:
	var f := FileAccess.open(CFG, FileAccess.WRITE)
	f.store_string("[app\nsection=\"tal")
	f.close()
	var cfg := SettingsFile.open_or_new(CFG)
	cfg.set_value("app", "sound", false)
	assert_eq(SettingsFile.store(cfg, CFG), OK)
	assert_true(FileAccess.file_exists(CFG + ".roto"), "el roto queda aparte")
	assert_eq(SettingsFile.open_or_new(CFG).get_value("app", "sound"), false, "y el nuevo se lee")
	assert_false(FileAccess.file_exists(CFG + ".nuevo"), "sin restos")
