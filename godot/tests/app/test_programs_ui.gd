## Programas CNC propios en la página del torno: los cambios se guardan solos y vuelven, «Restaurar» los borra, se guardan
## con nombre, se abren, se borran, van y vienen de un archivo, y un bucle larguísimo no congela la pantalla.
extends "res://tests/case.gd"

const Page = preload("res://app/taller/ui/lathe_page.gd")
const WorkshopState = preload("res://core/taller/workshop_state.gd")
const Library = preload("res://core/taller/program_library.gd")
const Programs = preload("res://core/taller/gcode_programs.gd")
const LIB := "user://test_taller.cfg"
const FILE := "user://test_programa.nc"


func before_each() -> void:
	for p in [LIB, LIB + ".roto", FILE]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _page(last := "") -> Control:
	var p: Control = Page.new()
	var st := WorkshopState.new()
	p.call("build", st)
	st.changed.connect(func() -> void: p.call("refresh"))  # como la sección
	p.call("open_library", LIB, last)
	return p


func _type(p: Control, text: String) -> void:
	(p.get("editor") as TextEdit).text = text
	p.call("_on_text_changed")


func test_los_cambios_se_guardan_solos() -> void:
	var p := _page()
	var st: WorkshopState = p.get("state")
	var mine := st.program_text.replace("S180", "S150")
	_type(p, mine)
	p.call("tick", 1.0)
	assert_eq(st.program_text, mine)
	assert_true((p.get("draft_label") as Label).visible, "se dice que hay cambios guardados")
	(p.get("program_chips")["pieza_c"] as Button).pressed.emit()
	assert_eq(st.program_id, "pieza_c")
	assert_false((p.get("draft_label") as Label).visible)
	(p.get("program_chips")["pieza_a"] as Button).pressed.emit()
	assert_eq(st.program_text, mine, "al volver, siguen ahí")
	assert_eq((p.get("editor") as TextEdit).text, mine)
	# se escribe y se cierra el programa enseguida
	_type(p, mine + "; casi")
	p.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	p.free()
	var q := _page("pieza_a")
	assert_eq((q.get("state") as WorkshopState).program_text, mine + "; casi", "ni lo último que se escribió se pierde")
	q.call("restore_example")
	assert_eq((q.get("state") as WorkshopState).program_text, Programs.EXAMPLE_PROGRAMS["pieza_a"]["text"], "restaurar vuelve al ejemplo")
	q.free()
	var r := _page()
	assert_true((r.get("library") as Library).drafts.is_empty(), "y borra los cambios")
	r.free()


func test_guardar_abrir_y_borrar() -> void:
	var p := _page("pieza_b")
	var st: WorkshopState = p.get("state")
	var mine := st.program_text + "\n; mío"
	_type(p, mine)
	p.call("save_as", "  ")
	assert_true((p.get("library") as Library).saved.is_empty(), "sin nombre no se guarda")
	p.call("save_as", " Bulón \"nuevo\" = 1 ")
	p.free()
	p = _page()
	st = p.get("state")
	assert_eq((p.get("library") as Library).names(), ["Bulón \"nuevo\" = 1"], "el nombre, limpio y entero")
	# hay cambios sin guardar en ese mismo ejemplo: abrir el guardado no los pierde
	p.call("open_program", "pieza_b")
	_type(p, st.program_text + "\n; otro cambio")
	p.call("open_saved", "Bulón \"nuevo\" = 1")
	assert_eq([st.program_id, st.program_text], ["pieza_b", mine], "con su pieza y su torreta")
	var lib: Library = p.get("library")
	assert_eq(lib.saved.size(), 2, "lo que estaba sin guardar, aparte")
	assert_true((p.get("file_note") as Label).text.contains("Cambios en"), "y se dice dónde")
	p.call("delete_saved", "Bulón \"nuevo\" = 1")
	assert_eq(lib.saved.size(), 1)
	assert_eq(st.program_text, mine, "borrarlo no lo quita del editor")
	p.free()


func test_a_un_archivo_y_de_vuelta() -> void:
	var p := _page()
	var text: String = (p.get("editor") as TextEdit).text
	p.call("export_to", FILE)
	assert_eq(FileAccess.get_file_as_string(FILE), text, "el texto, tal cual")
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_buffer(PackedByteArray([0x3B, 0x20, 0xD8, 0x33, 0x30, 0x0D, 0x0A]) + "N10 M30\r\n".to_ascii_buffer())  # «; Ø30» en Latin-1
	f.close()
	p.call("import_from", FILE)
	assert_eq((p.get("editor") as TextEdit).text, "; Ø30\nN10 M30\n", "de un control antiguo: Latin-1 y saltos de Windows")
	f = FileAccess.open(FILE, FileAccess.WRITE)
	f.store_buffer(PackedByteArray([0x50, 0x4B, 0, 0, 1]))
	f.close()
	p.call("import_from", FILE)
	assert_true((p.get("file_note") as Label).text.contains("no es un archivo de texto"), "un binario no entra")
	assert_eq((p.get("editor") as TextEdit).text, "; Ø30\nN10 M30\n")
	p.free()


func test_un_archivo_guardado_raro_no_rompe_nada() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("borradores", "no_existe", "x")
	cfg.set_value("borradores", "pieza_a", 12)
	cfg.set_value("guardados", "lista", [["a"], 3, ["Uno", "no_existe", "M30"], [1, 2, 3]])
	var lib := Library.new()
	lib.from_config(cfg, Programs.EXAMPLE_PROGRAMS.keys())
	assert_true(lib.drafts.is_empty())
	assert_eq(lib.names(), ["Uno"])
	assert_eq(lib.saved["Uno"]["base"], "pieza_a", "con un ejemplo que existe")


## (RPT …) N9999: antes congelaba la pantalla varios segundos. Ahora se lee en otro hilo y se puede dejar a medias.
func test_un_bucle_larguisimo_no_congela() -> void:
	var p := _page("pieza_b_g42")
	add_to_tree(p)
	var st: WorkshopState = p.get("state")
	var fine := st.program_text
	_type(p, fine.replace("(RPT N200, N260)", "(RPT N200, N260) N9999"))
	var t := Time.get_ticks_msec()
	p.call("tick", 1.0)
	p.call("tick", 0.01)
	assert_true(Time.get_ticks_msec() - t < 500, "la pantalla sigue (%d ms)" % (Time.get_ticks_msec() - t))
	assert_true(p.call("is_reading"), "leyendo el programa")
	assert_true((p.get("btn_play") as Button).disabled, "sin Marcha hasta que acabe")
	t = Time.get_ticks_msec()
	_type(p, fine + "\n; corregido")
	p.call("tick", 1.0)
	assert_true(Time.get_ticks_msec() - t < 500, "corregirlo no espera a que acabe (%d ms)" % (Time.get_ticks_msec() - t))
	var guard := 0
	while p.call("is_reading") and guard < 300:
		await wait_frames(1)
		p.call("tick", 0.01)
		guard += 1
	assert_eq(st.program_text, fine + "\n; corregido")
	assert_eq(st.errors().size(), 0)
	assert_false((p.get("btn_play") as Button).disabled, "con Marcha otra vez")
	p.get_parent().remove_child(p)
	p.free()
