## Taller industrial · los programas CNC de quien usa el simulador, en un archivo de texto (ConfigFile). Sin nodos.
## - Borradores: lo que se ha cambiado de cada programa de ejemplo. Se guarda solo y vuelve al abrir el programa, hasta
##   que se restaura el ejemplo.
## - Guardados: programas con nombre. Cada uno recuerda el ejemplo del que salió (base), que pone el bruto, el plano y la
##   torreta.
extends RefCounted

const DRAFTS := "borradores"
const SAVED := "guardados"
const NAME_MAX := 40
## Un programa mayor no se abre: el control tampoco lo lee (gcode.gd, MAX_LINES).
const MAX_CHARS := 2_000_000

var drafts := {}  # id del ejemplo → texto
var saved := {}  # nombre → { base, text }


## Nombre admisible: sin espacios a los lados ni saltos, con NAME_MAX letras como mucho («» si no queda nada).
static func clean_name(name: String) -> String:
	return name.replace("\n", " ").replace("\t", " ").strip_edges().left(NAME_MAX).strip_edges()


func set_draft(id: String, text: String, original: String) -> void:
	if text == original:
		drafts.erase(id)
	else:
		drafts[id] = text


## Guarda (o cambia) un programa. Devuelve el nombre con el que queda, o «» si no vale.
func put(name: String, base: String, text: String) -> String:
	var n := clean_name(name)
	if n != "":
		saved[n] = { "base": base, "text": text }
	return n


func remove(name: String) -> void:
	saved.erase(name)


func names() -> Array:
	var out := saved.keys()
	out.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return out


func to_config() -> ConfigFile:
	var cfg := ConfigFile.new()
	for id: String in drafts:
		cfg.set_value(DRAFTS, id, drafts[id])
	# el nombre va dentro del valor: como clave, unas comillas o un «=» lo romperían
	var list: Array = []
	for n: String in names():
		list.append([n, saved[n]["base"], saved[n]["text"]])
	cfg.set_value(SAVED, "lista", list)
	return cfg


## Lee lo guardado; lo que no tenga la forma esperada se salta. bases: los ejemplos que existen.
func from_config(cfg: ConfigFile, bases: Array) -> void:
	drafts = {}
	saved = {}
	if cfg.has_section(DRAFTS):
		for id in cfg.get_section_keys(DRAFTS):
			var t: Variant = cfg.get_value(DRAFTS, id)
			if id in bases and t is String and (t as String).length() <= MAX_CHARS:
				drafts[id] = t
	var list: Variant = cfg.get_value(SAVED, "lista", [])
	if list is Array:
		for e: Variant in list:
			if e is Array and (e as Array).size() == 3 and e[0] is String and e[2] is String and (e[2] as String).length() <= MAX_CHARS:
				put(e[0], str(e[1]) if str(e[1]) in bases else str(bases[0]), e[2])
