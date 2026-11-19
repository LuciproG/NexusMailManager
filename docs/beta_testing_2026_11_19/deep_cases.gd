extends "res://docs/beta_testing_2026_11_19/exploration.gd"
## Casos adicionales detectados durante la exploración, sin cambiar el juego.

func _run() -> void:
	await frames()
	await narrative_cases()
	await layout_census()
	var file := FileAccess.open(OUTPUT + "deep_observations.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"observaciones": observations, "fallos_invariantes": failures, "clics": clicks}, "\t"))
	print("FIN CASOS ADICIONALES: %d clics" % clicks)
	get_tree().quit(0)

func narrative_cases() -> void:
	var selected_seed := 0
	for candidate in range(190000, 190100):
		seed(candidate)
		var probe := Session.new(GameData.data, 5)
		if probe.active_events.has("d6_e5"):
			selected_seed = candidate
			break
	await start_day(5, selected_seed)
	var screen: Control = main.current_screen
	var session: RefCounted = main.session
	var transcript: Array = []
	while session.running:
		var request: Dictionary = session.current_request()
		var allowed: bool = session.evaluate(request).should_allow
		if request.id == "d6_e5_h1":
			allowed = false
			await capture("thread_legitimate_blocked")
		if request.id == "d6_e5_h3":
			await capture("thread_threat_blocked")
		transcript.append({"id": request.id, "asunto": Loc.text(request.fields.subject), "decision": "PERMITIR" if allowed else "BLOQUEAR", "debe_permitir": session.evaluate(request).should_allow})
		await click(screen.allow_button if allowed else screen.block_button)
	await capture("thread_false_accusation")
	note("Carta tras bloquear un legítimo y detener todas las amenazas", {"semilla": selected_seed, "incidentes": session.incidents, "bloqueos_erroneos": session.false_blocks, "carta": visible_text(screen.request_view), "recorrido": transcript})
	await start_day(5, 191120)
	screen = main.current_screen
	session = main.session
	while session.running:
		var allowed: bool = session.evaluate(session.current_request()).should_allow
		await click(screen.allow_button if allowed else screen.block_button)
	await capture("letter_duplicate_context")
	note("Párrafo repetido en carta", {"semilla": 191120, "eventos": session.active_events, "carta": visible_text(screen.request_view)})
	await start_day(5, 191121)
	screen = main.current_screen
	session = main.session
	while session.remaining() > 2 or not session._arrivals.is_empty():
		var allowed: bool = session.evaluate(session.current_request()).should_allow
		await click(screen.allow_button if allowed else screen.block_button)
	var first: String = session.current_request().id
	await click(screen.postpone_button)
	await click(screen.postpone_button)
	check(session.current_request().id == first, "No se volvió al mismo correo tras dos aplazamientos con dos pendientes")
	await click(screen.postpone_button)
	while session.running:
		var allowed: bool = session.evaluate(session.current_request()).should_allow
		await click(screen.allow_button if allowed else screen.block_button)
	note("Aplazar repetidamente los mismos dos correos", {"usos": session.postpones_used, "contexto": session.summary.letter.context})

func all_requests(source: Array) -> Array:
	var result: Array = []
	for request in source:
		result.append(request)
		result.append_array(all_requests(request.get("variants", [])))
		for follow in request.get("follow_ups", []):
			result.append_array(all_requests([follow.request]))
	return result

func layout_census() -> void:
	get_window().size = Vector2i(1280, 720)
	for day in range(3, 7):
		await start_day(day, 192000 + day)
		var screen: Control = main.current_screen
		await click(screen.nav_buttons[2])
		if day >= 5:
			await click(screen.compare_button)
		var requests: Array = all_requests(GameData.data.days[day].requests)
		for event in GameData.data.days[day].get("events", []):
			requests.append_array(all_requests(event.requests))
		var overflows: Array = []
		var wrapped_files: Array = []
		var worst: Dictionary = {}
		var maximum := 0.0
		for request in requests:
			# Se mide cada correo real del banco; no se cambia la cola ni su evaluación.
			screen.request_view.show_request(request, 1, requests.size())
			await frames(3)
			var hidden := overflow(screen._reader_scroll)
			if hidden > 0:
				overflows.append({"id": request.id, "alto_oculto": hidden})
			if hidden > maximum:
				maximum = hidden
				worst = request
			for document in request.get("documents", []):
				for field in document.fields:
					for label in screen.request_view.find_children("*", "Label", true, false):
						if label.text == field.value and label.get_line_count() > 1:
							wrapped_files.append({"id": request.id, "archivo": field.value, "lineas": label.get_line_count()})
		if not worst.is_empty():
			screen.request_view.show_request(worst, 1, requests.size())
			await capture("layout_worst_day_%d" % [day + 1])
		note("Barrido de todos los correos con directorio", {"dia": day + 1, "comparando": day >= 5, "correos": requests.size(), "desbordamientos": overflows, "archivos_partidos": wrapped_files, "peor_correo": worst.get("id", ""), "maximo_oculto": maximum})
