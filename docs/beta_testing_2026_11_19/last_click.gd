extends "res://docs/beta_testing_2026_11_19/exploration.gd"
## Reproduce el doble clic cuando llega el último correo del turno.

func _run() -> void:
	await frames()
	for day in [0, 5, 6]:
		var chosen := 0
		for candidate in range(190000, 190100):
			seed(candidate)
			var probe := Session.new(GameData.data, day)
			probe.start()
			var last_allowed := false
			while probe.running:
				last_allowed = probe.evaluate(probe.current_request()).should_allow
				probe.decide(last_allowed)
			if last_allowed:
				chosen = candidate
				break
		await start_day(day, chosen)
		var screen: Control = main.current_screen
		var session: RefCounted = main.session
		while session.remaining() > 1 or not session._arrivals.is_empty():
			var allowed: bool = session.evaluate(session.current_request()).should_allow
			await click(screen.allow_button if allowed else screen.block_button)
		await capture("last_click_before_day_%d" % [day + 1])
		var point: Vector2 = screen.allow_button.get_global_rect().get_center()
		await click_point(point, true)
		await capture("last_click_after_day_%d" % [day + 1])
		note("Doble clic al permitir el último correo", {"dia": day + 1, "semilla": chosen, "pantalla_despues": main.current_screen.screen_id, "dia_despues": main.session.day.id if main.session != null else -1, "terminado_original": session.ended, "misma_sesion": main.session == session})
	var file := FileAccess.open(OUTPUT + "last_click_observations.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(observations, "\t"))
	get_tree().quit(0)
