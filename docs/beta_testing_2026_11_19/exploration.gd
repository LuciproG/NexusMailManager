extends Node
## Instrumento de exploración separado del juego. No corrige código ni altera datos.
## Reproduce entradas de ratón en los controles reales y guarda observaciones.

const Session := preload("res://scripts/core/game_session.gd")
const OUTPUT := "res://docs/beta_testing_2026_11_19/"
var main: Control
var observations: Array = []
var failures: Array = []
var clicks := 0
var rendered := false

func _ready() -> void:
	rendered = DisplayServer.get_name() != "headless"
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().size = Vector2i(1280, 720)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()

func frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame

func note(name: String, details: Dictionary) -> void:
	observations.append({"caso": name, "datos": details})
	print(name + ": " + JSON.stringify(details))

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		print("FALLO: " + message)

func capture(name: String) -> void:
	if not rendered:
		return
	await frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUTPUT + name + ".png")

func click_point(point: Vector2, twice: bool = false) -> void:
	for index in (2 if twice else 1):
		for down in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = point
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.double_click = twice and index == 1 and down
			get_viewport().push_input(event, true)
		clicks += 1
		await frames(3)

func click(button: Control, twice: bool = false) -> void:
	if not button.is_visible_in_tree():
		check(false, "Control no visible: " + str(button))
		return
	await click_point(button.get_global_rect().get_center(), twice)

func open_day(index: int, seed_value: int) -> void:
	main.show_title()
	await frames()
	await click(main.current_screen.choose_day_button)
	seed(seed_value)
	await click(main.current_screen.day_buttons[index])
	await frames()

func start_day(index: int, seed_value: int) -> void:
	await open_day(index, seed_value)
	await click(main.current_screen.start_button)

func visible_text(node: Node) -> String:
	var parts := PackedStringArray()
	for label in node.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			parts.append(label.text)
	return "\n".join(parts)

func overflow(scroll: ScrollContainer) -> float:
	var bar := scroll.get_v_scroll_bar()
	return maxf(0, bar.max_value - bar.page)

func _run() -> void:
	await frames()
	if OS.get_cmdline_user_args().has("--visual"):
		await visual_cases()
	else:
		logic_cases()
		await targeted_cases()
		await random_ui()
	var suffix := "visual" if rendered else "headless"
	var file := FileAccess.open(OUTPUT + "observations_" + suffix + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"observaciones": observations, "fallos_invariantes": failures, "clics": clicks}, "\t"))
	print("FIN: %d clics, %d fallos de invariantes" % [clicks, failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)

func logic_cases() -> void:
	var decisions := 0
	var postpones := 0
	for day in 7:
		for run in 100:
			seed(190000 + day * 1000 + run)
			var session := Session.new(GameData.data, day)
			session.start()
			var seen := {}
			var balance := 0
			var errors := 0
			while session.running:
				if session.can_postpone() and randf() < 0.3:
					var current_id: String = session.current_request().id
					var count: int = session.decided
					session.postpone()
					postpones += 1
					check(session.queue[-1].id == current_id and session.decided == count, "Posponer pierde el correo o cuenta como decisión")
				var request: Dictionary = session.current_request()
				check(not seen.has(request.id), "Un correo se decide dos veces: " + request.id)
				seen[request.id] = true
				var result: Dictionary = session.decide(randf() < 0.5)
				decisions += 1
				balance += int(result.money_delta)
				errors += int(result.kind != "correct")
				check(session.money == balance, "Saldo incoherente")
				check(session.dismissed == (errors >= session.error_limit()), "Despido incoherente")
			check(session.remaining() == 0 and session.summary.unattended == 0, "Turno cerrado con pendientes")
			check(session.history.size() == seen.size() and session.decided == session.queue.size(), "Cola e historial divergen")
			check(not session.summary.has_next_day or not session.dismissed, "Avance tras despido")
			check(session.decide(true).is_empty() and not session.postpone(), "Se puede actuar tras terminar")
	note("700 turnos aleatorios del motor", {"decisiones": decisions, "aplazamientos": postpones})

func targeted_cases() -> void:
	await start_day(5, 191119)
	var screen: Control = main.current_screen
	var session: RefCounted = main.session
	await capture("target_double_before")
	var before: int = session.decided
	await click(screen.block_button, true)
	note("Doble clic en BLOQUEAR", {"antes": before, "despues": session.decided, "historial": session.history})
	await capture("target_double_after")
	await start_day(5, 191120)
	screen = main.current_screen
	session = main.session
	await click(screen.postpone_button, true)
	note("Doble clic en POSPONER", {"consumidos": session.postpones_used, "restantes": session.postpones_left()})
	await click(screen.compare_button)
	var row: Button = screen.message_row(1)
	var labels: Array = row.get_parent().find_children("*", "Label", true, false)
	for label in labels:
		await click_point(label.get_global_rect().get_center())
		note("Clic sobre texto de fila comparada", {"texto": label.text, "comparado": visible_text(screen.compare_view)})
	await click_point(Vector2(row.get_global_rect().end.x - 2, row.get_global_rect().get_center().y))
	note("Clic en margen de fila comparada", {"comparado": visible_text(screen.compare_view)})
	await click(screen.message_row(screen.ROW_BRIEFING))
	note("Instrucciones durante comparación", {"comparando": screen._comparing, "cerrar_visible": screen.compare_button.is_visible_in_tree(), "desplazamiento": overflow(screen._reader_scroll)})
	await capture("target_briefing_compare")
	await click(screen.resume_button)
	await click(screen.nav_buttons[2])
	await click(screen.compare_button)
	note("Comparación con directorio abierto", {"lista_visible": screen._list_frame.is_visible_in_tree(), "mensaje": visible_text(screen.compare_view)})
	await capture("target_hidden_list")
	await click(screen.compare_button)
	while session.running:
		var allow: bool = session.evaluate(session.current_request()).should_allow
		await click(screen.allow_button if allow else screen.block_button)
	check(session.ended, "No finaliza turno con directorio abierto")
	note("Cierre y reintento con directorio", {"directorio_abierto": screen.directory_open, "resultado": session.summary.assessment})
	await capture("target_summary_directory")
	await click(screen.retry_button)
	check(not main.session.running and main.session.history.is_empty() and main.session.postpones_used == 0, "Reintento hereda estado")
	await capture("target_retry")

func random_ui() -> void:
	var turns := 0
	for day in 7:
		for run in 3:
			await start_day(day, 8000 + day * 100 + run)
			var screen: Control = main.current_screen
			var session: RefCounted = main.session
			var actions := 0
			while session.running and actions < 400:
				actions += 1
				var action := randi_range(0, 9)
				if action < 3:
					await click(screen.nav_buttons[action])
				elif action == 3 and screen.start_button.is_visible_in_tree():
					await click(screen.start_button)
				elif action == 4 and screen.compare_button.is_visible_in_tree():
					await click(screen.compare_button)
				elif action == 5 and screen.postpone_button.is_visible_in_tree() and not screen.postpone_button.disabled:
					await click(screen.postpone_button)
				elif action == 6 and screen._list_frame.is_visible_in_tree():
					var candidates: Array = []
					for row in screen.message_buttons:
						if screen._list_scroll.get_global_rect().has_point(row.get_global_rect().get_center()):
							candidates.append(row)
					if not candidates.is_empty():
						await click(candidates.pick_random())
				elif screen.resume_button.is_visible_in_tree():
					await click(screen.resume_button)
				elif screen.allow_button.is_visible_in_tree():
					await click(screen.allow_button if randf() < 0.5 else screen.block_button)
				else:
					await click(screen.nav_buttons[0])
				check(session.decided == session.history.size(), "Historial divergente en interfaz")
			check(session.ended, "Secuencia de interfaz no acaba en 400 acciones")
			turns += 1
	note("Interfaz con acciones mezcladas", {"turnos_completados": turns, "clics_acumulados": clicks})

func visual_cases() -> void:
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1024, 768)]:
		get_window().size = resolution
		await frames(8)
		var tag := "%dx%d" % [resolution.x, resolution.y]
		for day in 7:
			await open_day(day, 191119 + day)
			var screen: Control = main.current_screen
			await capture("briefing_%s_day_%d" % [tag, day + 1])
			note("Instrucciones", {"resolucion": tag, "dia": day + 1, "desplazamiento": overflow(screen._reader_scroll)})
			await click(screen.start_button)
			await click(screen.nav_buttons[2])
			var list: ItemList = screen.reference_panel.employee_list
			list.ensure_current_is_visible()
			await click_point(list.global_position + list.get_item_rect(7).get_center())
			await capture("directory_%s_day_%d" % [tag, day + 1])
			note("Directorio con correo", {"resolucion": tag, "dia": day + 1, "correo_oculto": overflow(screen._reader_scroll)})
			if day >= 5:
				await click(screen.reference_panel.directory_close_button)
				await click(screen.compare_button)
				await click(screen.message_row(1))
				await click(screen.nav_buttons[2])
				await capture("compare_%s_day_%d" % [tag, day + 1])
				note("Comparación y directorio", {"resolucion": tag, "dia": day + 1, "izquierda": overflow(screen._reader_scroll), "derecha": overflow(screen._compare_scroll)})
	get_window().size = Vector2i(1280, 720)
	await targeted_cases()
