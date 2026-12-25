## Modo asedio · la sección sin ventana: menú, ajustes, récords y pantalla completa.
extends "res://tests/case.gd"

const Section = preload("res://app/siege/siege_section.gd")
const Main = preload("res://app/main.tscn")

const CFG := "user://test_asedio.cfg"


func _section(w := 1240.0, h := 800.0) -> Section:
	var s := Section.new()
	s.settings_path = CFG
	s.use_3d = false
	add_to_tree(s)
	s.size = Vector2(w, h)
	return s


func before_each() -> void:
	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(CFG)


func test_el_menu_cabe_en_el_telefono_y_todas_sus_paginas_se_abren() -> void:
	for sz in [Vector2(360, 640), Vector2(844, 390), Vector2(1240, 800)]:
		var s := _section(sz.x, sz.y)
		await wait_frames(2)
		for p: Array in s.menu.PAGES:
			s.menu.show_page(p[0])
			await wait_frames(2)
			assert_true(s.menu.body.get_child_count() > 1, "%s con contenido" % p[0])
			for c: Control in s.menu.find_children("*", "Control", true, false):
				if c.is_visible_in_tree() and not c.get_class().begins_with("VScroll"):
					assert_true(c.get_global_rect().end.x <= sz.x + 1.0, "%s (%s) cabe a %d px" % [c.get_class(), p[0], int(sz.x)])
		s.queue_free()


func test_los_ajustes_y_los_records_se_recuerdan() -> void:
	var s := _section()
	s._on_setting("sens", 1.7)
	s._on_setting("invert", true)
	for r in [3, 9, 5, 7, 2, 11, 6]:
		s.add_record({ "round": r, "kills": r * 4, "day": "2026-12-25" })
	var o := _section()
	assert_near(float(o.opts.sens), 1.7, 1e-9)
	assert_true(o.opts.invert)
	assert_eq(o.records.map(func(r: Dictionary) -> int: return r.round), [11, 9, 7, 6, 5])


func test_las_hojas_del_cuaderno_se_guardan() -> void:
	var s := _section()
	s._on_said({ "k": "nota", "i": 2, "n": 1, "all": false })
	s._on_said({ "k": "nota", "i": 2, "n": 1, "all": false })
	s._on_said({ "k": "nota", "i": 5, "n": 2, "all": false })
	var o := _section()
	assert_eq(o.notes, [2, 5], "una vez cada una, y se recuerdan al volver")
	o.menu.show_page("cuaderno")
	var texts: Array = o.menu.body.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.any(func(t: String) -> bool: return t.contains(String(o.menu.D.NOTES[2].title))), "y se pueden releer")
	assert_true(texts.has("Hoja 1"), "las que faltan, sin destripar")


func test_en_la_app_va_a_pantalla_completa_mientras_se_juega() -> void:
	var m: Control = Main.instantiate()
	m.settings_path = CFG
	add_to_tree(m)
	m.show_section("asedio")
	var s: Section = m.pages["asedio"]
	assert_eq(m.selector.value, "asedio")
	s.immersive.emit(true)
	assert_false(m.bar_pad.visible or m.foot_pad.visible)
	s.immersive.emit(false)
	assert_true(m.bar_pad.visible and m.foot_pad.visible)
