extends Node
## Preferencias locales, independientes del progreso de la partida.

signal changed

const SAVE_PATH := "user://settings.cfg"
const ASPECT_WIDE := "16:9"
const ASPECT_TALL := "16:10"

var fullscreen := false
var aspect_ratio := ASPECT_WIDE
var use_sans := false
var save_error := OK
var _windowed_width := 1280
var _test_mode := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_test_mode = args.has("--smoke-test") or args.has("--settings-test")
	if not _test_mode:
		load_preferences()
	apply_aspect()
	if not _test_mode and DisplayServer.get_name() != "headless":
		_apply_window_mode()


## Ignora valores desconocidos o de otro tipo para recuperar un archivo dañado.
func load_preferences(path: String = SAVE_PATH) -> void:
	var config := ConfigFile.new()
	fullscreen = false
	aspect_ratio = ASPECT_WIDE
	use_sans = false
	if config.load(path) != OK:
		return
	var saved_fullscreen: Variant = config.get_value("display", "fullscreen", false)
	var saved_aspect: Variant = config.get_value("display", "aspect_ratio", ASPECT_WIDE)
	var saved_sans: Variant = config.get_value("accessibility", "use_sans", false)
	if saved_fullscreen is bool:
		fullscreen = saved_fullscreen
	if saved_aspect in [ASPECT_WIDE, ASPECT_TALL]:
		aspect_ratio = saved_aspect
	if saved_sans is bool:
		use_sans = saved_sans


func save_preferences(path: String = SAVE_PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "aspect_ratio", aspect_ratio)
	config.set_value("accessibility", "use_sans", use_sans)
	return config.save(path)


func set_fullscreen(enabled: bool) -> void:
	if fullscreen == enabled:
		return
	if enabled:
		_windowed_width = get_window().size.x
	fullscreen = enabled
	_apply_window_mode()
	_commit()


func set_aspect_ratio(value: String) -> void:
	if value not in [ASPECT_WIDE, ASPECT_TALL] or aspect_ratio == value:
		return
	aspect_ratio = value
	apply_aspect()
	if not fullscreen and DisplayServer.get_name() != "headless":
		_windowed_width = get_window().size.x
		_resize_window()
	_commit()


func set_use_sans(enabled: bool) -> void:
	if use_sans == enabled:
		return
	use_sans = enabled
	_commit()


func reference_size() -> Vector2i:
	return Vector2i(1920, 1200 if aspect_ratio == ASPECT_TALL else 1080)


func apply_aspect() -> void:
	get_window().content_scale_size = reference_size()
	# Mantiene el formato elegido, con bandas si la pantalla tiene otro formato.
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


func _apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	if fullscreen:
		# FULLSCREEN es sin bordes y no exclusivo; no cambia el modo del monitor.
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		window.borderless = false
		_resize_window()


func _resize_window() -> void:
	var window := get_window()
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	var reference := Vector2(reference_size())
	var available := Vector2(usable.size) - Vector2(64, 96)
	var scale := minf(float(_windowed_width) / reference.x, minf(available.x / reference.x, available.y / reference.y))
	window.size = Vector2i(reference * maxf(scale, 0.1))
	window.position = usable.position + (usable.size - window.size) / 2


func _commit() -> void:
	# Los recorridos automáticos nunca sobrescriben las preferencias del jugador.
	save_error = OK if _test_mode else save_preferences()
	changed.emit()
