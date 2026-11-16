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
		check_equal(summary["assessment"], "recognition", "Día %d: consecuencia" % (index + 1))
		check_equal(summary["has_next_day"], index + 1 < data["days"].size(), "Día %d: día siguiente" % (index + 1))
		money = summary["money_total"]
	check(money > 0, "El saldo se acumula entre días")


func test_rules_accumulate() -> void:
	check_equal(GameSession.new(data, 0).active_rules.size(), 1, "Día 1: una regla")
	check_equal(GameSession.new(data, 1).active_rules.size(), 2, "Día 2: dos reglas")
	check_equal(GameSession.new(data, 2).active_rules.size(), 3, "Día 3: tres reglas")
	check_equal(GameSession.new(data, 3).active_rules.size(), 4, "Día 4: cuatro reglas")


func test_day_four_attachments_and_previous_rules() -> void:
	var session := GameSession.new(data, 3)
	var categories := {}
	for request in data.days[3].requests:
		var has_files: bool = not request.get("documents", []).is_empty()
		categories[str(has_files) + request.expected] = true
	check_equal(categories.size(), 4, "Hay correos legítimos e intrusivos con y sin archivos")
	var mail: Dictionary = data.days[3].requests[0].duplicate(true)
	check(session.evaluate(mail).should_allow, "Archivo aprobado y remitente válido")
	for key in ["sender_address", "mail_key", "location", "time"]:
		var changed := mail.duplicate(true)
		changed.fields[key] = "incorrecto"
		check(not session.evaluate(changed).should_allow, "Un adjunto aprobado no compensa el fallo de " + key)
	mail.documents[0].fields[0].value = "informe.exe"
	check(not session.evaluate(mail).should_allow, "Día 4 rechaza el archivo malicioso")
	check(GameSession.new(data, 2).evaluate(mail).should_allow, "La regla de adjuntos empieza el Día 4")


func test_mixed_errors_are_latched_until_close() -> void:
	var session := GameSession.new(data, 0)
	session.start()
	for i in 3:
		session.decide(not session.evaluate(session.current_request()).should_allow)
		check_equal(session.dismissed, i == 2, "El despido queda registrado solo al tercer error")
		check(session.running and session.summary.is_empty(), "La decisión no termina el turno")
	check_equal(session.incidents + session.false_blocks, 3, "Se contaron los tres errores")
	while session.running:
		session.decide(session.evaluate(session.current_request()).should_allow)
	check_equal(session.summary.assessment, "dismissal", "Los aciertos posteriores conservan el despido")
	check_equal(session.summary.reason, "completed", "El turno terminó por cola agotada")
	check(not session.summary.has_next_day, "No se ofrece el día siguiente")
	check(session.decide(true).is_empty(), "No se aceptan decisiones después del final")


func test_letters_at_queue_end() -> void:
	for errors in 4:
		var session := GameSession.new(data, 0)
		session.start()
		for i in errors:
			session.decide(not session.evaluate(session.current_request()).should_allow)
		while session.running:
			session.decide(session.evaluate(session.current_request()).should_allow)
		check_equal(session.summary.reason, "completed", "Solo cerrar la cola termina el turno")
		check_equal(session.summary.assessment, ["recognition", "warning", "warning", "dismissal"][errors], "Carta según los errores del día")
		check_equal(session.summary.has_next_day, errors < 3, "El avance depende del despido")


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
	for index in penalties.size():
		check_equal(penalties[index], -base * (index + 1), "Cada incidente cuesta más que el anterior")


func test_false_blocks_cost_productivity() -> void:
	var session := GameSession.new(data, 0)
	_play(session, "block_all")
	var summary: Dictionary = session.summary
	check_equal(summary["reason"], "completed", "Bloquear todo no termina el juego")
	check_equal(summary["incidents"], 0, "Bloquear todo no causa incidentes")
	check(summary["false_blocks"] > 0, "Hay bloqueos por error")
	var expected: int = summary["correct"] * int(data["config"]["reward_correct"]) - summary["false_blocks"] * int(data["config"]["penalty_false_block"])
	check_equal(summary["money_day"], expected, "El saldo descuenta la productividad perdida")
	check_equal(summary["assessment"], "dismissal", "Los bloqueos erróneos también implican despido")
	check_equal(summary["mistakes"].size(), summary["false_blocks"], "El resumen lista los errores")


func test_mail_rules_apply_together() -> void:
	var employee: Dictionary = data.employees["BL-1003"]
	var mail := {"type": "email", "fields": {
		"sender_address": employee.email, "employee_id": employee.id,
		"mail_key": employee.mail_key, "location": "Barranquilla", "time": "10:00"}}
	var session := GameSession.new(data, 2)
	check(session.evaluate(mail).should_allow, "Correo con las tres políticas correctas")
	for key in ["sender_address", "mail_key", "location", "time", "employee_id"]:
		var changed := mail.duplicate(true)
		changed.fields[key] = "incorrecto"
		check(not session.evaluate(changed).should_allow, "Se bloquea al fallar " + key)
		changed.fields.erase(key)
		check(not session.evaluate(changed).should_allow, "Se bloquea si falta " + key)
	mail.fields.mail_key = "incorrecta"
	check(GameSession.new(data, 0).evaluate(mail).should_allow, "El día 1 solo exige dominio")
	check(not GameSession.new(data, 1).evaluate(mail).should_allow, "El día 2 ya exige clave")
	mail.fields.mail_key = employee.mail_key
	mail.fields.location = "Puerto Niebla"
	check(GameSession.new(data, 1).evaluate(mail).should_allow, "La ubicación empieza a exigirse el día 3")


func test_variants_change_content_without_mutating_data() -> void:
	for day_index in data.days.size():
		var before := JSON.stringify(data.days[day_index])
		var seen := {}
		for attempt in 20:
			seed(attempt + 50)
			var session := GameSession.new(data, day_index)
			var ids: Array = []
			for request in session.queue:
				check(not ids.has(request.id), "No se repite un correo en la bandeja")
				ids.append(request.id)
			ids.sort()
			seen[str(ids)] = true
			check_equal(session.queue.size(), data.days[day_index].requests.size(), "La cantidad de correos se mantiene")
		check(seen.size() > 1, "Cambia el contenido, no solo el orden")
		check_equal(JSON.stringify(data.days[day_index]), before, "La selección no modifica el banco de datos")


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


func test_subjects_do_not_repeat_within_a_day() -> void:
	for index in data["days"].size():
		for attempt in 40:
			seed(7000 + attempt)
			var session := GameSession.new(data, index)
			var subjects := {}
			var repeated := ""
			for request in session.queue:
				var subject := str(request.get("fields", {}).get("subject", ""))
				if subjects.has(subject):
					repeated = subject
				subjects[subject] = true
			check(repeated.is_empty(), "Día %d, semilla %d: se repite el asunto '%s'" % [index + 1, attempt, repeated])
			check_equal(session.queue.size(), data["days"][index]["requests"].size(), "Día %d: una solicitud por plantilla" % (index + 1))


func test_every_variant_can_be_selected() -> void:
	for index in data["days"].size():
		var seen := {}
		for attempt in 300:
			seed(9000 + attempt)
			for request in GameSession.build_queue(data["days"][index]["requests"]):
				seen[request["id"]] = true
		for template in data["days"][index]["requests"]:
			check(seen.has(template["id"]), "La solicitud base '%s' puede salir" % template["id"])
			for variant in template.get("variants", []):
				check(seen.has(variant["id"]), "La variante '%s' puede salir" % variant["id"])
