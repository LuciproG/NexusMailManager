extends "res://docs/beta_testing_2026_11_19/exploration.gd"
## Regresiones de los seis hallazgos; conserva las capturas originales.
func _run() -> void:
	await frames()
	await start_day(5, 191120)
	var screen: Control = main.current_screen
	await click(screen.postpone_button, true)
	check(main.session.postpones_used == 1, "Un doble clic debe gastar un solo aplazamiento")
	await click(screen.block_button, true)
	check(main.session.decided == 1, "Un doble clic debe decidir un solo correo")
	await click(screen.nav_buttons[2])
	await click(screen.compare_button)
	check(not screen.directory_open and screen._list_frame.visible, "Comparar debe mostrar la lista")
	await capture("fixed_compare_list")
	await click(screen.message_row(screen.ROW_BRIEFING))
	check(not screen._comparing and not screen._compare_scroll.visible, "Las instrucciones deben salir de la comparación")
	check(overflow(screen._reader_scroll) == 0, "Las instrucciones deben caber completas")
	await capture("fixed_briefing")
	for day in [0, 5, 6]:
		await start_day(day, {0:190000, 5:190001, 6:190006}[day])
		screen = main.current_screen
		var session: RefCounted = main.session
		while session.remaining() > 1 or not session._arrivals.is_empty():
			await click(screen.allow_button if session.evaluate(session.current_request()).should_allow else screen.block_button)
		await click(screen.allow_button, true)
		check(main.session == session and screen.screen_id == "summary", "El doble clic final debe conservar el cierre del Día %d" % (day + 1))
		await capture("fixed_last_day_%d" % (day + 1))
	for seed_value in [190000, 191120]:
		await start_day(5, seed_value)
		screen = main.current_screen
		var session: RefCounted = main.session
		while session.running:
			var request: Dictionary = session.current_request()
			var allowed: bool = session.evaluate(request).should_allow
			if seed_value == 190000 and request.id == "d6_e5_h1":
				allowed = false
			await click(screen.allow_button if allowed else screen.block_button)
		var seen := {}
		for line in session.summary.letter.context:
			check(not seen.has(line.key), "La carta no debe repetir frases")
			seen[line.key] = true
		if seed_value == 190000:
			check(session.incidents == 0 and session.false_blocks == 1, "Debe conservarse la evaluación del bloqueo erróneo")
			check(not visible_text(screen.request_view).contains("se coló"), "La carta no debe inventar un incidente")
		await capture("fixed_letter_%d" % seed_value)
	print("REGRESIONES: %d fallos, %d clics" % [failures.size(), clicks])
	get_tree().quit(0 if failures.is_empty() else 1)
