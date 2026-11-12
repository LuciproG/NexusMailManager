extends Node
## Prueba automática de la interfaz. Recorre el juego completo pulsando los
## botones reales: cada día con decisiones perfectas, un fin del juego por
## brechas graves y un turno que se queda sin tiempo.
##   godot --headless --path . -- --smoke-test
## Termina con código 0 si todo funciona y 1 si algo falla.

const SCREENSHOT_PREFIX := "--screenshots="

var _main: Control
var _failed := false
var _screenshot_dir := ""


func _ready() -> void:
	_main = get_parent()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(SCREENSHOT_PREFIX):
			_screenshot_dir = argument.trim_prefix(SCREENSHOT_PREFIX)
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
	get_viewport().get_texture().get_image().save_png(_screenshot_dir.path_join(file_name + ".png"))


## Juega el turno actual pulsando PERMITIR o BLOQUEAR según la estrategia.
func _play_shift(strategy: String, screenshot_name: String = "") -> void:
	var shift: Control = _main.current_screen
	var session: RefCounted = shift.session
	var guard := 0
	if not screenshot_name.is_empty():
		shift.reference_panel.employee_list.select(3)
		shift.reference_panel.employee_list.item_selected.emit(3)
		shift.reference_panel.current_tab = session.day_index % 2
		await _screenshot(screenshot_name)
	while session.running and guard < 500:
		guard += 1
		for action in shift.request_view.verification_buttons:
			action.pressed.emit()
		# Recorre las pestañas y el directorio como lo haría un jugador.
		shift.reference_panel.current_tab = guard % shift.reference_panel.get_tab_count()
		if shift.reference_panel.employee_list.item_count > 0:
			var employee_index: int = guard % shift.reference_panel.employee_list.item_count
			shift.reference_panel.employee_list.select(employee_index)
			shift.reference_panel.employee_list.item_selected.emit(employee_index)
		var should_allow: bool = session.evaluate(session.current_request())["should_allow"]
		var allow := true if strategy == "allow_all" else should_allow
		(shift.allow_button if allow else shift.block_button).pressed.emit()
		await get_tree().process_frame


func _run() -> void:
	await _frames()
	var day_count: int = GameData.day_count()
	if day_count < 3:
		_fail("Se esperaban al menos 3 días y hay %d" % day_count)

	# 1. Campaña completa con decisiones perfectas.
	if _expect_screen("title"):
		await _screenshot("title")
		_main.current_screen.play_button.pressed.emit()
	for day_index in day_count:
		await _frames()
		if not _expect_screen("briefing"):
			break
		await _screenshot("briefing_%d" % (day_index + 1))
		_main.current_screen.start_button.pressed.emit()
		await _frames()
		if not _expect_screen("shift"):
			break
		await _play_shift("perfect", "shift_%d" % (day_index + 1))
		await _frames()
		if not _expect_screen("summary"):
			break
		await _screenshot("summary_%d" % (day_index + 1))
		var summary: Dictionary = _main.current_screen.summary
		if summary["correct"] != summary["total"] or summary["reason"] != "completed":
			_fail("El día %d no terminó con todas las decisiones correctas: %s" % [day_index + 1, str(summary)])
		print("OK     Día %d jugado de principio a fin: %d/%d correctas, saldo %d" % [day_index + 1, summary["correct"], summary["total"], summary["money_total"]])
		if day_index + 1 < day_count:
			_main.current_screen.next_button.pressed.emit()
		else:
			if _main.current_screen.next_button != null:
				_fail("El último día no debería ofrecer un día siguiente")
			_main.current_screen.menu_button.pressed.emit()

	# 2. Fin del juego por tres brechas graves, y repetir el día.
	await _frames()
	if _expect_screen("title"):
		_main.current_screen.day_buttons[0].pressed.emit()
		await _frames()
		_main.current_screen.start_button.pressed.emit()
		await _frames()
		await _play_shift("allow_all")
		await _frames()
		if _expect_screen("summary"):
			if not _main.current_screen.summary["game_over"]:
				_fail("Permitir todo debería terminar el juego")
			else:
				print("OK     Fin del juego tras %d brechas graves" % _main.current_screen.summary["grave_breaches"])
			await _screenshot("game_over")
			_main.current_screen.retry_button.pressed.emit()
			await _frames()
			_expect_screen("briefing")

	# 3. Turno que se queda sin tiempo.
	if _expect_screen("briefing"):
		_main.current_screen.start_button.pressed.emit()
		await _frames()
		if _expect_screen("shift"):
			_main.current_screen.session.time_left = 0.05
			await _frames(30)
			if _expect_screen("summary"):
				if _main.current_screen.summary["reason"] != "timeout":
					_fail("El turno debería terminar por tiempo")
				else:
					print("OK     El turno termina al agotarse el tiempo")
				_main.current_screen.menu_button.pressed.emit()
				await _frames()
				_expect_screen("title")

	print("RESULTADO  %s" % ("FALLA" if _failed else "PRUEBA DE INTERFAZ SUPERADA"))
	get_tree().quit(1 if _failed else 0)
