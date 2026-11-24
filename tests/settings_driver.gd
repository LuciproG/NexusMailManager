extends "res://tests/smoke_driver.gd"
## Recorrido de preferencias con clics y persistencia aislada del jugador.
## godot --path . -- --settings-test --capture-size=1280x720

const Preferences := preload("res://scripts/core/settings.gd")
const TEST_PATH := "res://.godot/settings_test.cfg"


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _run() -> void:
	await _frames(60)
	# Con bandas, la textura del viewport mide solo el contenido, no la ventana.
	_capture_size = Vector2i.ZERO
	var title: Control = _main.current_screen
	await _click(title.settings_button)
	_check(title.current_section == "settings", "Configuración accesible desde el menú principal")
	var panel: Control = title.sections.settings
	await _click(panel.sans_button)
	_check(Settings.use_sans and _main.theme.default_font == ThemeDB.fallback_font, "La fuente sans se aplica al tema completo")
	await _screenshot("settings_title_sans_wide")
	await _click(panel.tall_button)
	_check(Settings.reference_size() == Vector2i(1920, 1200), "16:10 cambia el tamaño de referencia")
	_check(get_window().content_scale_size == Vector2i(1920, 1200), "16:10 llega a la ventana")
	_check_aspect()
	await _frames(10)
	await _screenshot("settings_title_sans_tall")
	await _click(panel.fullscreen_button)
	await get_tree().create_timer(0.4).timeout
	_check(Settings.fullscreen, "El interruptor activa pantalla completa")
	if DisplayServer.get_name() != "headless":
		_check(get_window().mode == Window.MODE_FULLSCREEN, "Pantalla completa sin modo exclusivo")
		_check(get_window().size == DisplayServer.screen_get_size(get_window().current_screen), "Pantalla completa ocupa el monitor")
	_check_aspect()
	await _screenshot("settings_fullscreen")
	await _click(panel.fullscreen_button)
	await get_tree().create_timer(0.4).timeout
	_check(not Settings.fullscreen, "El interruptor desactiva pantalla completa")
	if DisplayServer.get_name() != "headless":
		_check(get_window().mode == Window.MODE_WINDOWED and not get_window().borderless, "Vuelve a una ventana con bordes")
	_check_aspect()
	_check(Settings.save_preferences(TEST_PATH) == OK, "Se guardan las preferencias")
	var restored := Preferences.new()
	restored.load_preferences(TEST_PATH)
	_check(restored.use_sans and restored.aspect_ratio == Settings.ASPECT_TALL and not restored.fullscreen, "Una instancia nueva recupera todas las preferencias")
	var invalid := ConfigFile.new()
	invalid.set_value("display", "fullscreen", "sí")
	invalid.set_value("display", "aspect_ratio", "4:3")
	invalid.set_value("accessibility", "use_sans", 1)
	invalid.save(TEST_PATH)
	restored.load_preferences(TEST_PATH)
	_check(not restored.fullscreen and not restored.use_sans and restored.aspect_ratio == Settings.ASPECT_WIDE, "Valores inválidos recuperan los predeterminados")
	DirAccess.remove_absolute(TEST_PATH)
	restored.load_preferences(TEST_PATH)
	_check(restored.aspect_ratio == Settings.ASPECT_WIDE, "Un archivo ausente usa valores predeterminados")
	restored.free()
	await _press_escape()
	_check(title.current_section == "home", "Esc cierra la configuración del menú")
	await _click(title.play_button)
	await _frames(5)
	await _click(_main.current_screen.start_button)
	var shift: Control = _main.current_screen
	var session: RefCounted = _main.session
	var position_before: int = session.position
	await _press_escape()
	await _click(_main.pause_menu.settings_button)
	panel = _main.pause_menu.settings_panel
	_check(panel.sans_button.button_pressed and panel.tall_button.button_pressed, "La pausa comparte los valores del menú principal")
	await _screenshot("settings_pause_sans_tall")
	await _click(shift.allow_button)
	_check(session.position == position_before, "La configuración bloquea decisiones detrás del velo")
	await _click(panel.sans_button)
	_check(not Settings.use_sans and _main.theme.default_font != ThemeDB.fallback_font, "Se recupera la fuente pixelada sin reiniciar")
	await _click(panel.wide_button)
	_check_aspect()
	await _frames(10)
	await _screenshot("settings_pause_pixel_wide")
	await _press_escape()
	_check(_main.pause_menu != null and not _main.pause_menu.settings_open, "El primer Esc vuelve a la pausa")
	await _click(_main.pause_menu.settings_button)
	await _click(_main.pause_menu.back_button)
	_check(not _main.pause_menu.settings_open, "Volver regresa a la pausa")
	await _click(_main.pause_menu.continue_button)
	_check(_main.pause_menu == null and _main.current_screen == shift and _main.session == session and session.position == position_before, "Continuar conserva la partida y la selección")
	_main.show_title()
	await _frames(60)
	await _click(_main.current_screen.settings_button)
	panel = _main.current_screen.sections.settings
	_check(not panel.sans_button.button_pressed and panel.wide_button.button_pressed, "El menú principal refleja los cambios de la pausa")
	print("RESULTADO  %s" % ("FALLA" if _failed else "CONFIGURACIÓN SUPERADA"))
	get_tree().quit(1 if _failed else 0)


func _check_aspect() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var expected := Vector2(Settings.reference_size())
	_check(absf(viewport_size.aspect() - expected.aspect()) < 0.005, "El contenido mantiene el formato elegido sin deformarse")
