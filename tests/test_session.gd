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
	check_equal(GameSession.new(data, 0).active_rules.size(), 1, "Día 1: 1 regla")
	check_equal(GameSession.new(data, 1).active_rules.size(), 2, "Día 2: 2 reglas")
	check_equal(GameSession.new(data, 2).active_rules.size(), 3, "Día 3: 3 reglas")
	check_equal(GameSession.new(data, 3).active_rules.size(), 4, "Día 4: 4 reglas")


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
	var employee: Dictionary = data.employees["NX-1003"]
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
	check(GameSession.new(data, 0).evaluate(mail).should_allow, "El día 1 exige dirección completa, pero todavía no clave")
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
			var events: Array = session.active_events.duplicate()
			events.sort()
			seen[str(ids) + str(events)] = true
			check(session.queue.size() <= session.mail_limit(), "La bandeja inicial respeta el tope de correos")
		check(seen.size() > 1, "Cambia el contenido (variantes o eventos), no solo el orden")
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
			var templates: Array = data["days"][index]["requests"]
			check(session.queue.size() <= templates.size(), "Día %d: como mucho una solicitud por plantilla" % (index + 1))


## Todos los días caben en 10 correos (15 con avalancha), contando eventos y
## los seguimientos que lleguen, decida lo que decida el jugador.
func test_daily_mail_limit() -> void:
	for index in data["days"].size():
		var largest := 0
		for strategy in ["perfect", "allow_all", "block_all", "wrong"]:
			for attempt in 25:
				seed(12000 + attempt)
				var session := GameSession.new(data, index)
				var limit := session.mail_limit()
				check(limit == 10 or (limit == 15 and _has_avalanche(session)), "Día %d: tope de 10, o 15 con avalancha" % (index + 1))
				_play(session, strategy)
				largest = maxi(largest, int(session.summary["total"]))
				check(int(session.summary["total"]) <= limit, "Día %d (%s, semilla %d): %d correos superan el tope de %d" % [index + 1, strategy, attempt, session.summary["total"], limit])
		check(largest >= 8, "Día %d: el turno no se queda corto (máximo visto %d)" % [index + 1, largest])


## Cada día trae al menos dos fraudes de su regla nueva (en los días sin regla
## nueva, al menos dos fraudes), entre la bandeja inicial y los eventos.
func test_each_day_has_two_frauds_of_its_rule() -> void:
	for index in data["days"].size():
		for attempt in 60:
			seed(13000 + attempt)
			var session := GameSession.new(data, index)
			var frauds := 0
			for request in session.queue:
				if session.is_key_fraud(request):
					frauds += 1
			for arrival in session._arrivals:
				if session.is_key_fraud(arrival["request"]):
					frauds += 1
			check(frauds >= GameSession.MIN_KEY_FRAUDS, "Día %d, semilla %d: solo %d fraudes de la regla del día" % [index + 1, attempt, frauds])


## Primera semilla cuya bandeja inicial del día incluye todos los "ids".
func _seed_with(day_index: int, ids: Array) -> int:
	for attempt in 2000:
		seed(attempt)
		var queue_ids := _queue_ids(GameSession.new(data, day_index))
		if ids.all(func(request_id: String) -> bool: return queue_ids.has(request_id)):
			return attempt
	check(false, "Ninguna bandeja del Día %d incluye %s" % [day_index + 1, str(ids)])
	return 0


func _queue_ids(session: RefCounted) -> Array:
	var ids: Array = []
	for request in session.queue:
		ids.append(request["id"])
	return ids


func _has_avalanche(session: RefCounted) -> bool:
	for event in session.day.get("events", []):
		if event.get("avalanche", false) and session.active_events.has(event["id"]):
			return true
	return false


func test_every_variant_can_be_selected() -> void:
	for index in data["days"].size():
		var seen := {}
		for attempt in 300:
			seed(9000 + attempt)
			for request in GameSession.new(data, index).queue:
				seen[request["id"]] = true
		for template in data["days"][index]["requests"]:
			check(seen.has(template["id"]), "La solicitud base '%s' puede salir" % template["id"])
			for variant in template.get("variants", []):
				check(seen.has(variant["id"]), "La variante '%s' puede salir" % variant["id"])


# --- Eventos especiales, correos de seguimiento y bandeja de pendientes ---

func _event_days() -> Array:
	var result: Array = []
	for index in data["days"].size():
		if not data["days"][index].get("events", []).is_empty():
			result.append(index)
	return result


func _history_ids(session: RefCounted) -> Array:
	var ids: Array = []
	for result in session.history:
		ids.append(result["request"]["id"])
	return ids


func _find(day_index: int, request_id: String) -> Dictionary:
	for request in data["days"][day_index]["requests"]:
		if request["id"] == request_id:
			return request
	return {}


## Juega hasta que la solicitud indicada quede en turno y decide sobre ella.
func _play_until(session: RefCounted, request_id: String, allow: bool) -> void:
	var guard := 0
	while session.running and guard < 500:
		guard += 1
		var current: Dictionary = session.current_request()
		if current["id"] == request_id:
			session.decide(allow)
			return
		session.decide(session.evaluate(current)["should_allow"])


func test_days_five_to_seven_exist_without_new_rules() -> void:
	check_equal(data["days"].size(), 7, "Hay siete días")
	for index in [4, 5, 6]:
		var day: Dictionary = data["days"][index]
		check(day.get("new_rules", []).is_empty(), "El día %d no añade reglas" % (index + 1))
		check_equal(GameSession.new(data, index).active_rules.size(), 4, "El día %d combina las cuatro reglas" % (index + 1))
		check(not day.get("events", []).is_empty(), "El día %d tiene eventos especiales" % (index + 1))
		check(int(day.get("postpone_limit", 0)) > 0, "El día %d permite posponer" % (index + 1))
	check(not data["days"][4].get("compare", false), "Comparar aparece desde el Día 6")
	check(data["days"][5].get("compare", false) and data["days"][6].get("compare", false), "Los Días 6 y 7 permiten comparar")
	check(data["days"][6]["requests"].size() > data["days"][3]["requests"].size() or data["days"][6]["events"].size() > 3, "El último día es el más cargado")


func test_events_are_chosen_at_random_and_fully_delivered() -> void:
	for index in _event_days():
		var day: Dictionary = data["days"][index]
		var seen_events := {}
		for attempt in 40:
			seed(300 + attempt)
			var session := GameSession.new(data, index)
			check_equal(session.active_events.size(), int(day["event_count"]), "Día %d: cantidad de eventos del turno" % (index + 1))
			var expected_mails: int = session.queue.size()
			for event in day["events"]:
				if session.active_events.has(event["id"]):
					expected_mails += event["requests"].size()
					seen_events[event["id"]] = true
			var event_ids := {}
			for event in day["events"]:
				for request in event["requests"]:
					event_ids[request["id"]] = true
			var early := false
			for request in session.queue:
				early = early or event_ids.has(request["id"])
			check(not early, "Día %d: los eventos no están en la bandeja al empezar" % (index + 1))
			_play(session, "perfect")
			check(session.ended and session._arrivals.is_empty(), "Día %d: no quedan correos sin entregar" % (index + 1))
			check(session.summary["total"] >= expected_mails, "Día %d: llegaron todos los correos de los eventos" % (index + 1))
			check_equal(session.summary["correct"], session.summary["total"], "Día %d: partida perfecta con eventos" % (index + 1))
			check_equal(session.history.size(), session.queue.size(), "Día %d: cada correo recibió una decisión" % (index + 1))
			var ids := _history_ids(session)
			for request_id in ids:
				check_equal(ids.count(request_id), 1, "Día %d: '%s' aparece una sola vez" % [index + 1, request_id])
		check_equal(seen_events.size(), day["events"].size(), "Día %d: todos los eventos pueden salir" % (index + 1))


func test_burst_arrives_together_with_a_notice() -> void:
	var day: Dictionary = data["days"][4]
	var burst: Dictionary = {}
	for event in day["events"]:
		if event.get("placement", "burst") == "burst" and event["requests"].size() > 1:
			burst = event
	check(not burst.is_empty(), "El Día 5 tiene una avalancha")
	var found := false
	for attempt in 60:
		seed(500 + attempt)
		var session := GameSession.new(data, 4)
		if not session.active_events.has(burst["id"]):
			continue
		found = true
		var arrivals: Array = []
		session.mail_arrived.connect(func(count: int, notice: String) -> void: arrivals.append([count, notice]))
		_play(session, "perfect")
		var burst_arrival: Array = []
		for arrival in arrivals:
			if arrival[1] == burst.get("notice", ""):
				burst_arrival = arrival
		check(not burst_arrival.is_empty(), "La avalancha anuncia su llegada")
		check(burst_arrival[0] >= burst["requests"].size(), "Llegan todos los correos de la avalancha a la vez")
		var ids := _history_ids(session)
		var first: int = ids.find(burst["requests"][0]["id"])
		for offset in burst["requests"].size():
			check_equal(ids[first + offset], burst["requests"][offset]["id"], "La avalancha se atiende seguida y en orden")
		break
	check(found, "La avalancha sale en alguna partida")


func test_spread_events_keep_their_order() -> void:
	for index in _event_days():
		for attempt in 40:
			seed(700 + attempt)
			var session := GameSession.new(data, index)
			_play(session, "perfect")
			var ids := _history_ids(session)
			for event in data["days"][index]["events"]:
				if event.get("placement", "burst") != "spread" or not session.active_events.has(event["id"]):
					continue
				var previous := -1
				for request in event["requests"]:
					var place: int = ids.find(request["id"])
					check(place > previous, "'%s' llega después del correo anterior de su hilo" % request["id"])
					previous = place


func test_attacker_retries_only_after_a_block() -> void:
	var template := _find(6, "d7_r02")
	check(not template.get("follow_ups", []).is_empty(), "El Día 7 tiene un ataque que insiste")
	var retry_seed := _seed_with(6, ["d7_r02"])
	seed(retry_seed)
	var blocked := GameSession.new(data, 6)
	blocked.start()
	_play_until(blocked, "d7_r02", false)
	check(blocked.running, "Bloquear no termina el turno")
	_play(blocked, "perfect")
	var ids := _history_ids(blocked)
	for retry in ["d7_r02_t1", "d7_r02_t2", "d7_r02_t3"]:
		check(ids.has(retry), "Tras el bloqueo llega el intento '%s'" % retry)
	check(ids.find("d7_r02") < ids.find("d7_r02_t1") and ids.find("d7_r02_t1") < ids.find("d7_r02_t2") and ids.find("d7_r02_t2") < ids.find("d7_r02_t3"), "Los intentos llegan en orden")
	for result in blocked.history:
		if String(result["request"]["id"]).begins_with("d7_r02"):
			check(not result["should_allow"], "Cada intento del atacante sigue incumpliendo una regla")
	seed(retry_seed)
	var allowed := GameSession.new(data, 6)
	allowed.start()
	_play_until(allowed, "d7_r02", true)
	_play(allowed, "perfect")
	check(not _history_ids(allowed).has("d7_r02_t1"), "Si el ataque pasó, no hay reintentos")
	check_equal(allowed.incidents, 1, "Permitir el ataque cuenta como un error")


func test_complaints_follow_blocks_without_revealing_the_result() -> void:
	# Un bloqueo equivocado de un correo legítimo genera un reclamo legítimo.
	var wrong_seed := _seed_with(6, ["d7_r05"])
	seed(wrong_seed)
	var wrong := GameSession.new(data, 6)
	wrong.start()
	_play_until(wrong, "d7_r05", false)
	_play(wrong, "perfect")
	var wrong_ids := _history_ids(wrong)
	check(wrong_ids.has("d7_r05_c1"), "El remitente legítimo reclama tras el bloqueo")
	check_equal(wrong.false_blocks, 1, "El bloqueo equivocado cuenta como un error")
	for result in wrong.history:
		if result["request"]["id"] == "d7_r05_c1":
			check(result["should_allow"], "El reclamo legítimo debe permitirse")
	# Un bloqueo acertado también genera un reclamo, que sigue siendo inválido.
	# Con el tope de correos se buscan bandejas con un ataque que reclama
	# (d7_r08 o d7_r11) y un legítimo que reclamaría si se bloquea (d7_r05 o d7_r13).
	var right_seed := -1
	var attacker := ""
	var legit := ""
	for attempt in 2000:
		seed(attempt)
		var ids := _queue_ids(GameSession.new(data, 6))
		attacker = "d7_r08" if ids.has("d7_r08") else ("d7_r11" if ids.has("d7_r11") else "")
		legit = "d7_r05" if ids.has("d7_r05") else ("d7_r13" if ids.has("d7_r13") else "")
		if not attacker.is_empty() and not legit.is_empty():
			right_seed = attempt
			break
	check(right_seed >= 0, "Hay bandejas del Día 7 con un reclamo de cada tipo")
	seed(right_seed)
	var right := GameSession.new(data, 6)
	_play(right, "perfect")
	var right_ids := _history_ids(right)
	check(right_ids.has(attacker + "_c1"), "Los remitentes bloqueados con razón también reclaman")
	check(not right_ids.has(legit + "_c1"), "Quien no fue bloqueado no reclama")
	for result in right.history:
		if result["request"]["id"] in ["d7_r08_c1", "d7_r11_c1"]:
			check(not result["should_allow"], "El reclamo de un remitente inválido se bloquea")
	check_equal(right.summary["assessment"], "recognition", "La partida perfecta con reclamos recibe reconocimiento")


func test_postpone_moves_the_request_to_the_end() -> void:
	for index in 4:
		var early := GameSession.new(data, index)
		early.start()
		check(not early.can_postpone() and not early.postpone(), "El día %d no permite posponer" % (index + 1))
	seed(31)
	var session := GameSession.new(data, 4)
	session.start()
	var limit: int = session.postpone_limit()
	var first: Dictionary = session.current_request()
	var size: int = session.queue.size()
	check(session.postpone(), "Se puede posponer la solicitud en turno")
	check(session.current_request()["id"] != first["id"], "Pasa a otra solicitud")
	check_equal(session.queue[session.queue.size() - 1]["id"], first["id"], "La pospuesta queda al final de la cola")
	check_equal(session.queue.size(), size, "Posponer no añade ni quita correos")
	check_equal(session.position, 0, "Posponer no cuenta como decisión")
	check(session.history.is_empty() and session.incidents + session.false_blocks == 0, "Posponer no registra aciertos ni errores")
	check_equal(session.postpones_left(), limit - 1, "Se descuenta un uso")
	for i in limit - 1:
		check(session.postpone(), "Quedan usos disponibles")
	check(not session.can_postpone() and not session.postpone(), "Al agotar los usos ya no se puede posponer")
	_play(session, "perfect")
	check(_history_ids(session).has(first["id"]), "La solicitud pospuesta se decide antes de cerrar el día")
	check_equal(session.summary["correct"], session.summary["total"], "Posponer no impide una partida perfecta")
	check_equal(session.summary["unattended"], 0, "Ningún correo queda sin decisión")


func test_last_request_cannot_be_postponed() -> void:
	seed(41)
	var session := GameSession.new(data, 4)
	session.start()
	while session.running and (session.remaining() > 1 or not session._arrivals.is_empty()):
		session.decide(session.evaluate(session.current_request())["should_allow"])
	check(session.running and session.remaining() == 1, "Queda una sola solicitud")
	check(not session.can_postpone(), "La última solicitud no se puede posponer")


func test_dismissal_still_needs_three_errors_with_events() -> void:
	for index in _event_days():
		seed(51 + index)
		var session := GameSession.new(data, index)
		session.start()
		for i in 3:
			session.decide(not session.evaluate(session.current_request())["should_allow"])
			check_equal(session.dismissed, i == 2, "Día %d: el despido se registra al tercer error" % (index + 1))
			check(session.running, "Día %d: el turno continúa" % (index + 1))
		_play(session, "perfect")
		check_equal(session.summary["assessment"], "dismissal", "Día %d: el cierre comunica el despido" % (index + 1))
		check(not session.summary["has_next_day"], "Día %d: no se puede avanzar tras el despido" % (index + 1))
		check(session._arrivals.is_empty(), "Día %d: el turno cierra con la bandeja completa" % (index + 1))
