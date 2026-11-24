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
	if OS.get_cmdline_user_args().has("--sans-font"):
		Settings.set_use_sans(true)
	if OS.get_cmdline_user_args().has("--aspect-tall"):
		Settings.set_aspect_ratio(Settings.ASPECT_TALL)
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
## Recorre las secciones del menú principal: cada botón muestra su panel, todo cabe
## sin desplazar y Esc vuelve a la pantalla de inicio.
func _check_title_menu() -> void:
	var title: Control = _main.current_screen
	if title.scene_motion != null and (title.scene_motion.window_count() == 0 or title.scene_motion.cloud_count() == 0 or title.scene_motion.stamp_count() != 2 or not title.scene_motion.has_alert()):
		_fail("La animación del menú no encontró las ventanas, las nubes, los sellos o el aviso del dibujo")
	var checks := [[title.choose_day_button, "days"], [title.how_to_button, "how_to"], [title.credits_button, "credits"], [title.settings_button, "settings"]]
	for check in checks:
		await _click(check[0])
		if title.current_section != check[1] or not title.sections[check[1]].visible:
			_fail("El menú no muestra la sección '%s'" % check[1])
		await _screenshot("title_" + check[1])
		for area in title.sections[check[1]].find_children("*", "ScrollContainer", true, false):
			var bar: VScrollBar = area.get_v_scroll_bar()
			if bar.max_value - bar.page > 1.0:
				_fail("La sección '%s' del menú obliga a desplazar (%d px ocultos)" % [check[1], int(bar.max_value - bar.page)])
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	get_viewport().push_input(escape)
	await _frames()
	if title.current_section != "home":
		_fail("Esc no devuelve el menú a la pantalla de inicio")
	print("OK     Menú principal: secciones Elegir día, Cómo jugar, Créditos y Configuración")


func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	if not button.is_visible_in_tree() or not get_viewport().get_visible_rect().has_point(point):
		_fail("Botón fuera de alcance: '%s' en %s (visible: %s)" % [button.text, button.get_global_rect(), button.is_visible_in_tree()])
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
	# Con las reglas actuales ningún día necesita la pestaña de referencias.
	if shift.reference_panel.get_tab_count() != 2 or shift.nav_buttons.size() != 3:
		_fail("Referencias aparece sin una regla activa que la necesite (día %d)" % (session.day_index + 1))
	await _click(shift.nav_buttons[2])
	await _check_directory_beside_mail(shift, "día %d" % (session.day_index + 1))
	shift.reference_panel.employee_list.select(3)
	shift.reference_panel.employee_list.item_selected.emit(3)
	var directory_text := _visible_text(shift.reference_panel)
	var key: String = GameData.data.employee_list[3].mail_key
	if directory_text.has(key) != (session.day_index >= 1):
		_fail("La clave del directorio debe aparecer a partir del día 2")
	if not directory_text.has(GameData.data.employee_list[3].id) or not GameData.data.employee_list[3].id.begins_with("NX-"):
		_fail("El directorio debe mostrar el código NX- del empleado")
	for account_index in GameData.data.employee_list.size():
		var account: Dictionary = GameData.data.employee_list[account_index]
		if account.get("role", "") != "ROLE_BUSINESS_ACCOUNT":
			continue
		shift.reference_panel.employee_list.select(account_index)
		shift.reference_panel.employee_list.item_selected.emit(account_index)
		var account_text := _visible_text(shift.reference_panel)
		if not account_text.has(Loc.text(account.name)) or not account_text.has(account.email):
			_fail("El directorio debe mostrar nombre traducido y dirección de la cuenta empresarial")
		if not shift.reference_panel.employee_list.get_item_text(account_index).contains(Loc.text(account.name)):
			_fail("La lista del directorio debe traducir las cuentas empresariales")
		if account_text.has(account.mail_key) != (session.day_index >= 1):
			_fail("La clave empresarial debe aparecer desde el Día 2")
	if session.day_index == 2:
		await _screenshot("directory")
	await _click(shift.reference_panel.directory_close_button)
	if shift.directory_open or shift.reference_panel.is_visible_in_tree() or not shift._list_frame.is_visible_in_tree():
		_fail("Cerrar el directorio debe devolver la lista de mensajes")
	if shift._selected != session.position or session.history.size() != 0:
		_fail("Abrir y cerrar el directorio no debe cambiar el correo ni decidir")
	# La bandeja también cierra el directorio.
	await _click(shift.nav_buttons[2])
	await _click(shift.nav_buttons[0])
	if shift.directory_open:
		_fail("La bandeja debe cerrar el directorio")
	await _click(shift.message_row(1))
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
		await _click(shift.message_row(2))
		if not shift._compare_scroll.is_visible_in_tree() or _visible_text(shift.compare_view).size() < 4 or session.position != 0:
			_fail("COMPARAR debe abrir otro correo junto al que está en turno")
		if not shift.allow_button.is_visible_in_tree() or not shift.block_button.is_visible_in_tree():
			_fail("Durante la comparación se debe poder decidir")
		await _screenshot("compare_%d" % (session.day_index + 1))
		# El directorio convive con la comparación sin perder los dos correos.
		var compared := _visible_text(shift.compare_view)
		await _click(shift.nav_buttons[2])
		await _check_directory_beside_mail(shift, "comparación día %d" % (session.day_index + 1))
		if not shift._compare_scroll.is_visible_in_tree() or _visible_text(shift.compare_view) != compared:
			_fail("Con el directorio abierto debe seguir visible el correo comparado")
		await _screenshot("compare_directory_%d" % (session.day_index + 1))
		await _click(shift.reference_panel.directory_close_button)
		if not shift._comparing or _visible_text(shift.compare_view) != compared or shift._selected != session.position:
			_fail("Cerrar el directorio debe conservar la comparación")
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


## Con el directorio abierto el correo en turno sigue legible y decidible:
## remitente, clave, ubicación, hora, adjuntos y botones dentro de la pantalla
## y sin quedar debajo del panel lateral.
func _check_directory_beside_mail(shift: Control, tag: String) -> void:
	var session: RefCounted = shift.session
	if not shift.directory_open or not shift.reference_panel.is_visible_in_tree() or not shift.request_view.is_visible_in_tree():
		_fail(tag + ": el directorio debe abrirse junto al correo")
		return
	if shift._selected != session.position:
		_fail(tag + ": abrir el directorio cambió el correo seleccionado")
	var shown := _visible_text(shift.request_view)
	var fields: Dictionary = session.current_request().fields
	for key in ["sender_address", "mail_key", "location", "time"]:
		if fields.has(key) and not shown.has(str(fields[key])):
			_fail(tag + ": con el directorio abierto no se ve '%s'" % key)
	for document in session.current_request().get("documents", []):
		for entry in document.fields:
			if not shown.has(Loc.text(str(entry.value))):
				_fail(tag + ": con el directorio abierto no se ve el adjunto '%s'" % entry.value)
	var panel_rect: Rect2 = shift.reference_panel.get_global_rect()
	var screen_rect: Rect2 = get_viewport().get_visible_rect()
	if not screen_rect.encloses(panel_rect.grow(-1)):
		_fail(tag + ": el directorio se sale de la pantalla")
	for control in [shift._reader_scroll, shift.allow_button, shift.block_button, shift.compare_button, shift.postpone_button]:
		if control.is_visible_in_tree():
			var rect: Rect2 = control.get_global_rect()
			if rect.grow(-1).intersects(panel_rect) or not screen_rect.encloses(rect):
				_fail(tag + ": el directorio tapa o empuja fuera de pantalla un control del correo")
	var reader_bar: VScrollBar = shift._reader_scroll.get_v_scroll_bar()
	if session.day_index >= 3 and not shift._comparing and reader_bar.max_value - reader_bar.page > 1.0:
		_fail(tag + ": con el directorio abierto el correo obliga a desplazar (%d px)" % int(reader_bar.max_value - reader_bar.page))


## La carta más larga posible para un resultado (apertura, frases de contexto
## y cierre más largos) debe leerse sin desplazar el panel. Al terminar se
## vuelve a mostrar la carta real.
func _check_longest_letter(screen: Control, assessment: String) -> void:
	var config: Dictionary = GameData.data.config
	var longest := func(keys: Array) -> String:
		var best := ""
		for key in keys:
			var text := Loc.text(key, {"count": 2})
			if text.length() > best.length():
				best = text
		return best
	var openings: Array = []
	for pair in config.bell_letters[assessment]:
		openings.append(pair[1])
	var context_keys: Array = [config.bell_postponed.many]
	var closings: Array = []
	for day in GameData.data.days:
		closings.append(day.letter_closing[assessment])
		for event in day.get("events", []):
			context_keys.append_array([event.letter.ok, event.letter.missed])
		for request in _day_requests(day):
			for follow_up in request.get("follow_ups", []):
				if follow_up.has("letter"):
					context_keys.append_array([follow_up.letter.ok, follow_up.letter.missed])
	context_keys.sort_custom(func(a: String, b: String) -> bool: return Loc.text(a).length() > Loc.text(b).length())
	var context := PackedStringArray()
	for i in mini(int(config.bell_context_limit), context_keys.size()):
		context.append(Loc.text(context_keys[i], {"count": 2}))
	var letter := {"type": "email", "fields": {"subject": "BELL_DISMISSAL_C_SUBJECT", "sender_name": "José Bell", "sender_address": "jose.bell@nexus-asg.com",
		"body": "\n\n".join([longest.call(openings), " ".join(context), longest.call(closings)])}}
	screen.request_view.body_font_size = screen.LETTER_BODY_SIZE
	screen.request_view.show_request(letter, 0, 1)
	screen.request_view.add_child(UiKit_label(Loc.text("MAIL_SIGNATURE", {"name": "José Bell"})))
	await _frames(3)
	var bar: VScrollBar = screen._reader_scroll.get_v_scroll_bar()
	if bar.max_value - bar.page > 1.0:
		_fail("La carta más larga de '%s' obliga a desplazar (%d px ocultos)" % [assessment, int(bar.max_value - bar.page)])
	screen._show_message(-1)
	await _frames(2)


## El día empieza con el correo urgente de José Bell: es el único de la lista,
## no se puede decidir sobre él, se lee sin desplazar y nombra las reglas nuevas.
func _check_briefing_mail(day_index: int) -> void:
	var screen: Control = _main.current_screen
	var day: Dictionary = GameData.data["days"][day_index]
	var texts := _visible_text(screen)
	if screen.message_buttons.size() != 1 or screen.allow_button.is_visible_in_tree() or not screen.start_button.is_visible_in_tree():
		_fail("Antes de abrir la bandeja del Día %d solo debe verse el correo de instrucciones" % (day_index + 1))
	if screen.session.running or not texts.has("jose.bell@nexus-asg.com"):
		_fail("El correo de instrucciones del Día %d debe venir de José Bell sin empezar el turno" % (day_index + 1))
	var body := ""
	for text in texts:
		if text.begins_with(Loc.text(String(day.briefing), GameData.text_args())):
			body = text
	if body.is_empty():
		_fail("El correo del Día %d no incluye el texto del día" % (day_index + 1))
	for rule_id in day.get("new_rules", []):
		if not body.contains(Loc.text(String(GameData.data.rules[rule_id].title))):
			_fail("El correo del Día %d no explica la regla nueva %s" % [day_index + 1, rule_id])
	var bar: VScrollBar = screen._reader_scroll.get_v_scroll_bar()
	if bar.max_value - bar.page > 1.0:
		_fail("El correo de instrucciones del Día %d obliga a desplazar (%d px ocultos)" % [day_index + 1, int(bar.max_value - bar.page)])


## Con la bandeja abierta el correo de instrucciones sigue en la lista y se
## puede releer sin perder la solicitud en turno.
func _check_briefing_reread() -> void:
	var shift: Control = _main.current_screen
	var row: Button = shift.message_row(shift.ROW_BRIEFING)
	if row == null or shift.message_buttons.size() != shift.session.queue.size() + 1:
		_fail("El correo de instrucciones debe seguir en la bandeja durante el turno")
		return
	await _click(row)
	if shift.allow_button.is_visible_in_tree() or not shift.resume_button.is_visible_in_tree():
		_fail("Releer las instrucciones no debe permitir decidir")
	await _click(shift.resume_button)
	if shift._selected != shift.session.position or not shift.allow_button.is_visible_in_tree():
		_fail("Volver desde las instrucciones debe abrir la solicitud en turno")
	print("OK     Correo urgente de instrucciones: se lee antes del turno y se puede releer")


## Esc abre la pausa con Continuar, Menú principal y Salir; el velo impide
## decidir, y Continuar o Esc la cierran sin tocar el turno.
func _check_pause_menu() -> void:
	var shift: Control = _main.current_screen
	var position_before: int = shift.session.position
	await _press_escape()
	var pause: Control = _main.pause_menu
	if pause == null:
		_fail("Esc no abre el menú de pausa en el turno")
		return
	for button in [pause.continue_button, pause.menu_button, pause.quit_button]:
		if not button.is_visible_in_tree() or not get_viewport().get_visible_rect().encloses(button.get_global_rect()):
			_fail("El botón de pausa '%s' no se ve entero" % button.text)
	await _screenshot("pause")
	var allow_button: Button = shift.allow_button
	var allow_point := allow_button.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = allow_point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event, true)
	await _frames()
	if shift.session.position != position_before:
		_fail("Con la pausa abierta no se debe poder decidir")
	await _click(pause.continue_button)
	await _frames()
	if _main.pause_menu != null:
		_fail("Continuar no cierra el menú de pausa")
	await _press_escape()
	await _press_escape()
	await _frames()
	if _main.pause_menu != null or shift.session.position != position_before or not _expect_screen("shift"):
		_fail("Esc debe cerrar la pausa y dejar el turno como estaba")
	print("OK     Menú de pausa: Esc lo abre y lo cierra, Continuar vuelve al turno")


func _press_escape() -> void:
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	get_viewport().push_input(escape)
	await _frames()


func UiKit_label(text: String) -> Label:
	return preload("res://scripts/ui/ui_kit.gd").label(text, 25, "ink", true)


## La carta se compone de una apertura base, el contexto del turno y el
## cierre del día; aquí se comprueba que lo mostrado sea lo guardado al cierre.
func _check_letter(expected: String) -> void:
	var screen: Control = _main.current_screen
	var visible_text := _visible_text(screen)
	var letter: Dictionary = screen.summary.letter
	var matches_letter: bool = letter.assessment == expected and GameData.data.config.bell_letters[expected].any(
		func(pair: Array) -> bool: return pair[0] == letter.subject and pair[1] == letter.opening)
	var body := ""
	for text in visible_text:
		if text.begins_with(Loc.text(letter.opening)):
			body = text
	if not matches_letter or not visible_text.has(Loc.text(letter.subject)) or body.is_empty() or not body.ends_with(Loc.text(letter.closing)) or not visible_text.has("jose.bell@nexus-asg.com"):
		_fail("No se leyó la carta correspondiente al desempeño: " + expected)
		return
	for line in letter.context:
		if not body.contains(Loc.text(line.key, line.args)):
			_fail("La carta no incluye el contexto guardado: " + line.key)
	await _check_longest_letter(screen, expected)
	# Releer la carta desde la lista no cambia su contenido. Como haría un
	# jugador, se desplaza la lista hasta la fila antes de pulsarla.
	for row in [screen.message_buttons[min(1, screen.message_buttons.size() - 1)], screen.message_buttons[0]]:
		await _frames(3)
		screen._list_scroll.ensure_control_visible(row)
		await _frames(2)
		await _click(row)
	if not _visible_text(screen).has(body):
		_fail("Releer la carta cambió su contenido")


func _run() -> void:
	await _frames()
	var day_count: int = GameData.day_count()
	if day_count < 4:
		_fail("Se esperaban al menos 4 días y hay %d" % day_count)

	# 1. Campaña completa con decisiones perfectas.
	if _expect_screen("title"):
		await _screenshot("title")
		await _check_title_menu()
		# La sesión (y sus variantes al azar) se crea al abrir el día, antes
		# del correo de instrucciones: la semilla va antes de cada apertura.
		seed(1000)
		await _click(_main.current_screen.play_button)
	for day_index in day_count:
		await _frames()
		if not _expect_screen("briefing"):
			break
		await _screenshot("briefing_%d" % (day_index + 1))
		await _check_briefing_mail(day_index)
		await _click(_main.current_screen.start_button)
		await _frames()
		if not _expect_screen("shift"):
			break
		if day_index == 0:
			await _check_briefing_reread()
			await _check_pause_menu()
		await _play_shift("perfect", "shift_%d" % (day_index + 1))
		await _frames()
		if not _expect_screen("summary"):
			break
		await _check_letter("recognition")
		await _screenshot("summary_%d" % (day_index + 1))
		var summary: Dictionary = _main.current_screen.summary
		if summary["correct"] != summary["total"] or summary["reason"] != "completed":
			_fail("El día %d no terminó con todas las decisiones correctas: %s" % [day_index + 1, str(summary)])
		print("OK     Día %d jugado de principio a fin: %d/%d correctas, saldo %d" % [day_index + 1, summary["correct"], summary["total"], summary["money_total"]])
		if day_index + 1 < day_count:
			seed(1000 + day_index + 1)
			await _click(_main.current_screen.next_button)
		else:
			if _main.current_screen.next_button != null:
				_fail("El último día no debería ofrecer un día siguiente")
			await _click(_main.current_screen.menu_button)

	# 2. Fin del juego por tres errores acumulados, y repetir el día.
	await _frames()
	if _expect_screen("title"):
		await _click(_main.current_screen.choose_day_button)
		seed(1000)
		await _click(_main.current_screen.day_buttons[0])
		await _frames()
		await _click(_main.current_screen.start_button)
		await _frames()
		await _play_shift("mixed")
		await _frames()
		if _expect_screen("summary"):
			await _check_letter("dismissal")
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
				await _check_letter("warning")
				await _screenshot("warning")
				await _click(_main.current_screen.menu_button)
				await _frames()
				_expect_screen("title")

	print("RESULTADO  %s" % ("FALLA" if _failed else "PRUEBA DE INTERFAZ SUPERADA"))
	get_tree().quit(1 if _failed else 0)
