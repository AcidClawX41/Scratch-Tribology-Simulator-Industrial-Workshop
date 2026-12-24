## La pantalla del aparato: escala de la interfaz, zona segura (muesca, esquinas redondas, barra de gestos), teclado del
## teléfono y consumo. Las cuentas son funciones puras, para probarlas sin pantalla.
extends RefCounted

## Tamaños que ofrece «Ajustes», sobre el automático.
const SIZES := [["0.85", "85 %"], ["1", "100 %"], ["1.25", "125 %"], ["1.5", "150 %"], ["1.75", "175 %"], ["2", "200 %"]]
const SAVE_FPS := 30
## Con la ventana en segundo plano, a pocos fotogramas: lo que se simula sigue, pero gasta mucho menos.
const BACKGROUND_FPS := 15


## Escala automática. screen_scale es la que da Godot (macOS, Wayland y teléfonos); en Windows no la da y se saca de los
## puntos por pulgada (96 = 100 %). En X11 los puntos por pulgada salen del tamaño físico del monitor, no de lo que ha
## elegido quien lo usa: solo se hace caso a GDK_SCALE (gdk).
static func auto_scale(os: String, mobile: bool, screen_scale: float, dpi: float, gdk: String = "") -> float:
	var s := screen_scale
	if s <= 1.0:
		if mobile:
			s = dpi / 160.0
		elif os == "Windows":
			s = snappedf(dpi / 96.0, 0.05)
		elif gdk.is_valid_float():
			s = float(gdk)
	return clampf(s, 1.0, 4.0)


static func current_auto_scale() -> float:
	return auto_scale(OS.get_name(), OS.has_feature("mobile"), DisplayServer.screen_get_scale(), float(DisplayServer.screen_get_dpi()), OS.get_environment("GDK_SCALE"))


## Lo que hay que dejar libre en cada borde (izquierda, arriba, derecha, abajo), en píxeles lógicos: la zona segura y,
## si está abierto, el teclado del teléfono.
static func insets(window: Vector2, safe: Rect2, keyboard_px: float, scale: float) -> Vector4:
	if window.x <= 0.0 or window.y <= 0.0 or scale <= 0.0:
		return Vector4.ZERO
	var out := Vector4.ZERO
	if safe.has_area():
		out = Vector4(maxf(0.0, safe.position.x), maxf(0.0, safe.position.y), maxf(0.0, window.x - safe.end.x), maxf(0.0, window.y - safe.end.y))
	out.w = maxf(out.w, keyboard_px)
	return (out / scale).ceil()


## En escritorio la ventana no tiene muescas: cero.
static func current_insets(scale: float) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	return insets(Vector2(DisplayServer.window_get_size()), Rect2(DisplayServer.get_display_safe_area()), float(DisplayServer.virtual_keyboard_get_height()), scale)


## Fotogramas por segundo que tocan (0 = los de la pantalla).
static func fps_limit(saving: bool, focused: bool) -> int:
	if not focused:
		return BACKGROUND_FPS
	return SAVE_FPS if saving else 0
