extends Node
## Prueba automática de la interfaz. Recorre el juego completo pulsando los
## botones reales: cada día con decisiones perfectas, un fin del juego por
## errores acumulados y un reintento.
##   godot --headless --path . -- --smoke-test
## Termina con código 0 si todo funciona y 1 si algo falla.

const SCREENSHOT_PREFIX := "--screenshots="
const REFERENCE_SIZE := Vector2i(1920, 1080)

var _main: Control
var _failed := false
var _neutral_samples: Array = []
var _screenshot_dir := ""
var _capture_size := Vector2i.ZERO


func _ready() -> void:
	_main = get_parent()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-size="):
			var dimensions := argument.trim_prefix("--capture-size=").split("x")
			_capture_size = Vector2i(int(dimensions[0]), int(dimensions[1]))
			get_window().mode = Window.MODE_WINDOWED
			get_window().borderless = true
			get_window().size = _capture_size
		if argument.begins_with(SCREENSHOT_PREFIX):
			_screenshot_dir = argument.trim_prefix(SCREENSHOT_PREFIX)
	# Sin ventana, Godot usa una vista cuadrada de 1920x1920 que oculta los
	# desbordamientos verticales. Se fuerza la resolución de referencia.
	if _capture_size == Vector2i.ZERO and DisplayServer.get_name() == "headless":
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = REFERENCE_SIZE
	_run.call_deferred()


func _fail(message: String) -> void:
	_failed = true
	print("FALLA  %s" % message)


func _expect_screen(screen_id: String) -> bool:
	var actual: String = _main.current_screen.get("screen_id")
	if actual != screen_id:
		_fail("Se esperaba la pantalla '%s' y está '%s'" % [screen_id, actual])
		return false
	return true


func _frames(count: int = 2) -> void:
	for i in count:
		await get_tree().process_frame


## Con --screenshots=<carpeta> (y sin --headless) guarda capturas de cada pantalla.
func _screenshot(file_name: String) -> void:
	if _screenshot_dir.is_empty():
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if _capture_size != Vector2i.ZERO and image.get_size() != _capture_size:
		_fail("Resolución de captura inesperada: %s" % image.get_size())
	var error := image.save_png(_screenshot_dir.path_join(file_name + ".png"))
	if error != OK:
		_fail("No se pudo guardar la captura " + file_name)


## Usa coordenadas de la interfaz para detectar botones ocultos o cubiertos.
func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	if not button.is_visible_in_tree() or not get_viewport().get_visible_rect().has_point(point):
		_fail("Botón fuera de alcance: " + button.text)
		return
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event, true)
	await _frames()


## Todas las solicitudes de un día: originales, variantes, eventos y seguimientos.
func _day_requests(day: Dictionary) -> Array:
	var requests: Array = []
	for request in day.requests:
		_collect_request(request, requests)
	for event in day.get("events", []):
		for request in event.requests:
			_collect_request(request, requests)
	return requests


func _collect_request(request: Dictionary, requests: Array) -> void:
	requests.append(request)
	for variant in request.get("variants", []):
		_collect_request(variant, requests)
	for follow_up in request.get("follow_ups", []):
		_collect_request(follow_up.request, requests)


func _visible_text(node: Node) -> PackedStringArray:
	var result := PackedStringArray()
	if node is Control and not node.is_visible_in_tree():
		return result
	if node is Label or node is Button:
		result.append(node.text)
	for child in node.get_children():
		result.append_array(_visible_text(child))
	return result


func _play_shift(strategy: String, screenshot_name: String = "") -> void:
	var shift: Control = _main.current_screen
	var session: RefCounted = shift.session
	if not screenshot_name.is_empty():
		await _screenshot(screenshot_name)
	if session.day_index == 3 and not _screenshot_dir.is_empty():
		shift._reader_scroll.scroll_vertical = int(shift._reader_scroll.get_v_scroll_bar().max_value)
		await _screenshot("attachments_4")
		shift._reader_scroll.scroll_vertical = 0
	await _click(shift.nav_buttons[1])
	if not shift.reference_panel.is_visible_in_tree():
		_fail("El reglamento no se abrió con el mouse")
	if session.day_index == 2:
		await _screenshot("rules")
	await _click(shift.nav_buttons[2])
	shift.reference_panel.employee_list.select(3)
	shift.reference_panel.employee_list.item_selected.emit(3)
	var directory_text := _visible_text(shift.reference_panel)
	var key: String = GameData.data.employee_list[3].mail_key
	if directory_text.has(key) != (session.day_index >= 1):
		_fail("La clave del directorio debe aparecer a partir del día 2")
	if session.day_index == 2:
		await _screenshot("directory")
	await _click(shift.nav_buttons[0])
	await _click(shift.message_buttons[1])
	if shift.allow_button.is_visible_in_tree():
		_fail("La vista previa no debe permitir tramitar otra solicitud")
	await _click(shift.resume_button)
	# Bandeja de pendientes: disponible desde el Día 5.
	if session.postpone_limit() > 0:
		var postponed: String = session.current_request().id
		var uses_left: int = session.postpones_left()
		await _click(shift.postpone_button)
		if session.current_request().id == postponed or session.postpones_left() != uses_left - 1 or session.position != 0:
			_fail("POSPONER debe pasar a otra solicitud sin registrar una decisión")
		if not _visible_text(shift).has(Loc.text("MAIL_POSTPONED")):
			_fail("Falta el aviso de solicitud pospuesta")
	elif shift.postpone_button.is_visible_in_tree():
		_fail("POSPONER no debe aparecer antes del Día 5")
	# Comparación lado a lado: disponible desde el Día 6.
	if session.day.get("compare", false):
		await _click(shift.compare_button)
		await _click(shift.message_buttons[2])
		if not shift._compare_scroll.is_visible_in_tree() or _visible_text(shift.compare_view).size() < 4 or session.position != 0:
			_fail("COMPARAR debe abrir otro correo junto al que está en turno")
		if not shift.allow_button.is_visible_in_tree() or not shift.block_button.is_visible_in_tree():
			_fail("Durante la comparación se debe poder decidir")
		await _screenshot("compare_%d" % (session.day_index + 1))
		# Ningún correo del día debe cortar datos en la vista de comparación.
		for request in _day_requests(session.day):
			shift.compare_view.show_request(request, 1, 1)
			await _frames(2)
			var compare_bar: VScrollBar = shift._compare_scroll.get_v_scroll_bar()
			if compare_bar.max_value - compare_bar.page > 1.0:
				_fail("Comparación: '%s' obliga a desplazar el panel (%d px ocultos)" % [request.id, int(compare_bar.max_value - compare_bar.page)])
			for document in request.get("documents", []):
				for entry in document.fields:
					for label in shift.compare_view.find_children("*", "Label", true, false):
						if label.text == str(entry.value) and label.get_line_count() > 1:
							_fail("Comparación: el archivo '%s' se parte en varias líneas" % entry.value)
		await _click(shift.compare_button)
		if shift._compare_scroll.is_visible_in_tree():
			_fail("La comparación debe poder cerrarse")
	elif shift.compare_button.is_visible_in_tree():
		_fail("COMPARAR no debe aparecer antes del Día 6")
	while session.running:
		var index: int = session.position
		if session.day_index >= 3:
			var displayed := _visible_text(shift.request_view)
			var documents: Array = session.current_request().get("documents", [])
			if displayed.has(Loc.text("REQUEST_DOCUMENTS")) != (not documents.is_empty()):
				_fail("La sección de adjuntos debe corresponder a los archivos del correo")
			for document in documents:
				for entry in document.fields:
					if entry.key == "file_name" and not displayed.has(entry.value):
						_fail("No se muestra el nombre completo del archivo adjunto")
			var reader_bar: VScrollBar = shift._reader_scroll.get_v_scroll_bar()
			if reader_bar.max_value - reader_bar.page > 1.0:
				_fail("El correo '%s' obliga a desplazar el panel para ver los adjuntos" % session.current_request().id)
		var allow: bool = session.evaluate(session.current_request()).should_allow
		if strategy == "mixed" and index < 3:
			allow = not allow
		await _click(shift.allow_button if allow else shift.block_button)
		if session.position != index + 1:
			_fail("El clic no tramitó la solicitud")
			break
		if session.day_index == 0 and index < 3:
			var visible_text := _visible_text(shift)
			visible_text.erase(shift._shift_state.text)
			if strategy == "perfect":
				_neutral_samples.append(visible_text)
			elif _neutral_samples.size() <= index or _neutral_samples[index] != visible_text:
				_fail("El texto del turno revela el resultado de una decisión")
			if not visible_text.has(Loc.text("MAIL_RECEIPT")):
				_fail("Falta la confirmación neutral")
		if strategy == "mixed" and index == 2:
			await _screenshot("receipt")
		if strategy == "mixed" and index == 2 and not session.running:
			_fail("El tercer error interrumpió el turno")


func _check_letter(expected: String) -> void:
	var screen: Control = _main.current_screen
	var visible_text := _visible_text(screen)
	var matches_letter := false
	for pair in GameData.data.config.bell_letters[expected]:
		if visible_text.has(Loc.text(pair[0])) and visible_text.has(Loc.text(pair[1])):
			matches_letter = true
	if not matches_letter or not visible_text.has("jose.bell@nexus-asg.com"):
		_fail("No se leyó la carta correspondiente al desempeño: " + expected)


func _run() -> void:
	await _frames()
	var day_count: int = GameData.day_count()
	if day_count < 4:
		_fail("Se esperaban al menos 4 días y hay %d" % day_count)

	# 1. Campaña completa con decisiones perfectas.
	if _expect_screen("title"):
		await _screenshot("title")
		await _click(_main.current_screen.play_button)
	for day_index in day_count:
		await _frames()
		if not _expect_screen("briefing"):
			break
		await _screenshot("briefing_%d" % (day_index + 1))
		for area in _main.current_screen.find_children("*", "ScrollContainer", true, false):
			var briefing_bar: VScrollBar = area.get_v_scroll_bar()
			if briefing_bar.max_value - briefing_bar.page > 1.0:
				_fail("El briefing del Día %d obliga a desplazar para leerlo completo (%d px ocultos)" % [day_index + 1, int(briefing_bar.max_value - briefing_bar.page)])
		seed(1000 + day_index)
		await _click(_main.current_screen.start_button)
		await _frames()
		if not _expect_screen("shift"):
			break
		await _play_shift("perfect", "shift_%d" % (day_index + 1))
		await _frames()
		if not _expect_screen("summary"):
			break
		_check_letter("recognition")
		await _screenshot("summary_%d" % (day_index + 1))
		var summary: Dictionary = _main.current_screen.summary
		if summary["correct"] != summary["total"] or summary["reason"] != "completed":
			_fail("El día %d no terminó con todas las decisiones correctas: %s" % [day_index + 1, str(summary)])
		print("OK     Día %d jugado de principio a fin: %d/%d correctas, saldo %d" % [day_index + 1, summary["correct"], summary["total"], summary["money_total"]])
		if day_index + 1 < day_count:
			await _click(_main.current_screen.next_button)
		else:
			if _main.current_screen.next_button != null:
				_fail("El último día no debería ofrecer un día siguiente")
			await _click(_main.current_screen.menu_button)

	# 2. Fin del juego por tres errores acumulados, y repetir el día.
	await _frames()
	if _expect_screen("title"):
		await _click(_main.current_screen.day_buttons[0])
		seed(1000)
		await _frames()
		await _click(_main.current_screen.start_button)
		await _frames()
		await _play_shift("mixed")
		await _frames()
		if _expect_screen("summary"):
			_check_letter("dismissal")
			if _main.current_screen.next_button != null or not _main.current_screen.summary["game_over"]:
				_fail("El despido debe impedir el avance")
			else:
				print("OK     Despido comunicado al cierre de la cola")
			_main._continue_shift()
			_expect_screen("summary")
			await _screenshot("game_over")
			await _click(_main.current_screen.retry_button)
			await _frames()
			_expect_screen("briefing")

	# 3. Reintento; la carta llega solo al resolver toda la cola.
	if _expect_screen("briefing"):
		await _click(_main.current_screen.start_button)
		await _frames()
		if _expect_screen("shift"):
			var shift: Control = _main.current_screen
			if shift.session.dismissed or shift.session.position != 0 or not shift.session.history.is_empty():
				_fail("Reintentar debe limpiar el estado del turno")
			if shift.has_method("_process") or shift.session.has_method("tick"):
				_fail("El turno no debe tener una cuenta atrás")
			var correct: bool = shift.session.evaluate(shift.session.current_request()).should_allow
			await _click(shift.block_button if correct else shift.allow_button)
			await _frames(30)
			_expect_screen("shift")
			while shift.session.running:
				correct = shift.session.evaluate(shift.session.current_request()).should_allow
				await _click(shift.allow_button if correct else shift.block_button)
			if _expect_screen("summary"):
				_check_letter("warning")
				await _screenshot("warning")
				await _click(_main.current_screen.menu_button)
				await _frames()
				_expect_screen("title")

	print("RESULTADO  %s" % ("FALLA" if _failed else "PRUEBA DE INTERFAZ SUPERADA"))
	get_tree().quit(1 if _failed else 0)
