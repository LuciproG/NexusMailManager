extends "res://tests/test_suite.gd"
## Comprueba el ciclo del turno: puntaje, penalizaciones, tiempo y fin del juego.


func _play(session: RefCounted, strategy: String) -> void:
	session.start()
	var guard := 0
	while session.running and guard < 1000:
		guard += 1
		var should_allow: bool = session.evaluate(session.current_request())["should_allow"]
		match strategy:
			"perfect":
				session.decide(should_allow)
			"allow_all":
				session.decide(true)
			"block_all":
				session.decide(false)
			"wrong":
				session.decide(not should_allow)


func test_every_day_completes_with_perfect_play() -> void:
	var money := 0
	for index in data["days"].size():
		var session := GameSession.new(data, index, money)
		_play(session, "perfect")
		var summary: Dictionary = session.summary
		check(session.ended, "El día %d termina" % (index + 1))
		check_equal(summary["reason"], "completed", "Día %d: motivo de cierre" % (index + 1))
		check_equal(summary["correct"], summary["total"], "Día %d: todas las decisiones correctas" % (index + 1))
		check_equal(summary["incidents"] + summary["false_blocks"] + summary["unattended"], 0, "Día %d: sin errores" % (index + 1))
		check_equal(summary["money_day"], summary["total"] * int(data["config"]["reward_correct"]), "Día %d: ganancia" % (index + 1))
		check_equal(summary["consequence"], "SUMMARY_CONSEQ_PERFECT", "Día %d: consecuencia" % (index + 1))
		check_equal(summary["has_next_day"], index + 1 < data["days"].size(), "Día %d: día siguiente" % (index + 1))
		money = summary["money_total"]
	check(money > 0, "El saldo se acumula entre días")


func test_rules_accumulate() -> void:
	check_equal(GameSession.new(data, 0).active_rules.size(), 1, "Día 1: una regla")
	check_equal(GameSession.new(data, 1).active_rules.size(), 2, "Día 2: dos reglas")
	check_equal(GameSession.new(data, 2).active_rules.size(), 3, "Día 3: tres reglas")


func test_three_grave_breaches_end_the_game() -> void:
	var session := GameSession.new(data, 0)
	_play(session, "allow_all")
	var summary: Dictionary = session.summary
	check_equal(summary["reason"], "game_over", "Permitir todo en el Día 1 termina el juego")
	check(summary["game_over"], "El resumen marca fin del juego")
	check_equal(summary["grave_breaches"], 3, "Se detiene en la tercera brecha grave")
	check(summary["unattended"] > 0, "Quedan solicitudes sin atender")
	check(not summary["has_next_day"], "No se ofrece el día siguiente")
	check_equal(summary["consequence"], "SUMMARY_CONSEQ_GAME_OVER", "Consecuencia de fin del juego")
	check(session.decide(true).is_empty(), "No se aceptan decisiones después del final")


func test_incident_penalties_grow() -> void:
	var session := GameSession.new(data, 0)
	session.start()
	var penalties: Array = []
	while session.running:
		var should_allow: bool = session.evaluate(session.current_request())["should_allow"]
		var result := session.decide(true)
		if not should_allow:
			penalties.append(result["money_delta"])
	var base := int(data["config"]["incident_penalty_base"])
	check_equal(penalties, [-base, -base * 2, -base * 3], "Cada incidente cuesta más que el anterior")


func test_false_blocks_cost_productivity() -> void:
	var session := GameSession.new(data, 0)
	_play(session, "block_all")
	var summary: Dictionary = session.summary
	check_equal(summary["reason"], "completed", "Bloquear todo no termina el juego")
	check_equal(summary["incidents"], 0, "Bloquear todo no causa incidentes")
	check(summary["false_blocks"] > 0, "Hay bloqueos por error")
	var expected: int = summary["correct"] * int(data["config"]["reward_correct"]) - summary["false_blocks"] * int(data["config"]["penalty_false_block"])
	check_equal(summary["money_day"], expected, "El saldo descuenta la productividad perdida")
	check_equal(summary["consequence"], "SUMMARY_CONSEQ_GOOD", "Consecuencia sin incidentes")
	check_equal(summary["mistakes"].size(), summary["false_blocks"], "El resumen lista los errores")


func test_minor_incidents_do_not_count_as_grave() -> void:
	var session := GameSession.new(data, 1)
	session.start()
	while session.running:
		var request: Dictionary = session.current_request()
		var should_allow: bool = session.evaluate(request)["should_allow"]
		# Solo se permite por error una contraseña débil (incidente leve).
		session.decide(true if request["type"] == "password_change" else should_allow)
	var summary: Dictionary = session.summary
	check(summary["incidents"] > 0, "Hay incidentes leves")
	check_equal(summary["grave_breaches"], 0, "Las contraseñas débiles no son brechas graves")
	check_equal(summary["reason"], "completed", "El día termina con normalidad")
	check_equal(summary["consequence"], "SUMMARY_CONSEQ_INCIDENTS", "Consecuencia con incidentes leves")


func test_timeout_ends_the_shift() -> void:
	var session := GameSession.new(data, 0)
	session.start()
	session.decide(session.evaluate(session.current_request())["should_allow"])
	session.tick(session.time_total - 1.0)
	check(session.running, "El turno sigue mientras quede tiempo")
	session.tick(5.0)
	check(session.ended, "El turno termina al agotarse el tiempo")
	check_equal(session.summary["reason"], "timeout", "Motivo: tiempo agotado")
	check_equal(session.summary["unattended"], session.summary["total"] - 1, "Cuenta las solicitudes sin atender")
	check_equal(session.time_left, 0.0, "El reloj no baja de cero")


func test_signals_are_emitted() -> void:
	var session := GameSession.new(data, 0)
	var counters := {"requests": 0, "decisions": 0, "finished": 0}
	session.request_changed.connect(func(_request: Dictionary) -> void: counters["requests"] += 1)
	session.decision_resolved.connect(func(_result: Dictionary) -> void: counters["decisions"] += 1)
	session.finished.connect(func(_summary: Dictionary) -> void: counters["finished"] += 1)
	_play(session, "perfect")
	check_equal(counters["requests"], session.queue.size(), "Una señal por solicitud mostrada")
	check_equal(counters["decisions"], session.queue.size(), "Una señal por decisión")
	check_equal(counters["finished"], 1, "Una sola señal de final")
