## Archivos de ajustes del programa (ConfigFile) sin perder nada por el camino:
## - open_or_new(path): el archivo, o uno vacío si no existe. Si existe pero no se puede leer (se cortó la luz a mitad de
##   una escritura…), se aparta como path + «.roto» antes de empezar otro: guardar encima lo borraba sin avisar.
## - store(cfg, path): escribe en un archivo aparte y lo cambia por el bueno al final, así un corte no lo deja a medias.
extends RefCounted

const BROKEN := ".roto"
const PARTIAL := ".nuevo"


static func open_or_new(path: String) -> ConfigFile:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(path) and cfg.load(path) != OK:
		DirAccess.rename_absolute(path, path + BROKEN)
		cfg = ConfigFile.new()
	return cfg


static func store(cfg: ConfigFile, path: String) -> int:
	var err := cfg.save(path + PARTIAL)
	if err != OK:
		return err
	return DirAccess.rename_absolute(path + PARTIAL, path)
