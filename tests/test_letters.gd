extends "res://tests/test_suite.gd"
## Cartas de José Bell: variantes base, contexto real del turno, estabilidad
## al releer y limpieza al reintentar.

const ASSESSMENTS := ["recognition", "warning", "dismissal"]
const STRATEGIES := ["perfect", "wrong", "allow_all", "block_all", "random"]


## Juega un turno completo. "postpones" aplazamientos al principio, si se puede.
func _play(session: RefCounted, strategy: String, rng: RandomNumberGenerator, postpones: int = 0) -> void:
	session.start()
	for i in postpones:
		session.postpone()
	var guard := 0
	while session.running and guard < 2000:
		guard += 1
		var should_allow: bool = session.evaluate(session.current_request())["should_allow"]
		match strategy:
			"perfect":
				session.decide(should_allow)
			"wrong":
				session.decide(not should_allow)
			"allow_all":
				session.decide(true)
			"block_all":
				session.decide(false)
			_:
				session.decide(should_allow if rng.randf() < 0.8 else not should_allow)


func _context_keys(letter: Dictionary) -> Array:
	var keys: Array = []
	for line in letter["context"]:
		keys.append(line["key"])
	return keys


func test_base_letters_have_four_variants() -> void:
	var letters: Dictionary = data["config"]["bell_letters"]
	for assessment in ASSESSMENTS:
		var variants: Array = letters.get(assessment, [])
		check(variants.size() >= 4, "Al menos cuatro cartas base de '%s'" % assessment)
		var subjects := {}
		var bodies := {}
		for pair in variants:
			subjects[pair[0]] = true
			bodies[pair[1]] = true
		check_equal(subjects.size(), variants.size(), "Asuntos distintos en '%s'" % assessment)
		check_equal(bodies.size(), variants.size(), "Cuerpos distintos en '%s'" % assessment)
	for day in data["days"]:
		for assessment in ASSESSMENTS:
			check(not str(day.get("letter_closing", {}).get(assessment, "")).is_empty(), "El día %s tiene cierre de carta para '%s'" % [day["id"], assessment])
		for event in day.get("events", []):
			check(event.get("letter", {}).has("ok") and event.get("letter", {}).has("missed"), "El evento '%s' tiene frases para la carta" % event["id"])


func test_letter_matches_assessment_and_day() -> void:
	var rng := RandomNumberGenerator.new()
	for index in data["days"].size():
		for strategy in ["perfect", "wrong"]:
			seed(300 + index)
			var session := GameSession.new(data, index, 0)
			_play(session, strategy, rng)
			var letter: Dictionary = session.summary["letter"]
			var assessment: String = session.summary["assessment"]
			check_equal(letter["assessment"], assessment, "Día %d (%s): la carta corresponde al resultado" % [index + 1, strategy])
			var found := false
			for pair in data["config"]["bell_letters"][assessment]:
				if pair[0] == letter["subject"] and pair[1] == letter["opening"]:
					found = true
			check(found, "Día %d (%s): la apertura sale de las variantes de '%s'" % [index + 1, strategy, assessment])
			check_equal(letter["closing"], data["days"][index]["letter_closing"][assessment], "Día %d (%s): cierre propio del día" % [index + 1, strategy])
			if data["days"][index].get("events", []).is_empty():
				check(letter["context"].is_empty(), "Día %d sin eventos: la carta no menciona eventos" % (index + 1))


## La carta solo nombra eventos y seguimientos que llegaron, y su frase
## (resuelto o no) sale del historial real, no del campo "expected".
func test_letter_context_reflects_real_shift() -> void:
	var rng := RandomNumberGenerator.new()
	var limit := int(data["config"].get("bell_context_limit", 3))
	var seen_missed := false
	var seen_ok := false
	for index in range(4, data["days"].size()):
		var day: Dictionary = data["days"][index]
		for attempt in 40:
			seed(7000 + attempt * 11 + index)
			rng.seed = 51 + attempt
			var strategy: String = STRATEGIES[attempt % STRATEGIES.size()]
			var session := GameSession.new(data, index, 0)
			_play(session, strategy, rng, attempt % 3)
			var tag := "día %d intento %d (%s)" % [index + 1, attempt, strategy]
			var outcome := {}
			for result in session.history:
				outcome[result["request"]["id"]] = result["kind"] == "correct"
			var expected_keys: Array = []
			for group in session.letter_context:
				var group_id: String = group["id"]
				var is_event := false
				for event in day.get("events", []):
					if event["id"] == group_id:
						is_event = true
						check(session.active_events.has(group_id), tag + ": '%s' no fue elegido y aparece en la carta" % group_id)
				check(is_event or group_id.begins_with("BELL_FOLLOW_"), tag + ": grupo de carta desconocido '%s'" % group_id)
				var clean := true
				for request_id in group["requests"]:
					check(outcome.has(request_id), tag + ": '%s' figura en la carta sin haber llegado" % request_id)
					if outcome.has(request_id) and not outcome[request_id]:
						clean = false
				var expected_key: String = group["letter"]["ok" if clean else "missed"]
				if not expected_keys.has(expected_key):
					expected_keys.append(expected_key)
				seen_ok = seen_ok or clean
				seen_missed = seen_missed or not clean
			# Cada evento elegido llegó y quedó anotado.
			for event_id in session.active_events:
				var noted := false
				for group in session.letter_context:
					noted = noted or group["id"] == event_id
				check(noted, tag + ": el evento '%s' llegó y no quedó anotado" % event_id)
			var keys := _context_keys(session.summary["letter"])
			var postponed_lines := 1 if session.postpones_used > 0 and expected_keys.size() < limit else 0
			check_equal(keys.size(), mini(expected_keys.size(), limit) + postponed_lines, tag + ": número de frases de contexto")
			check(keys.size() <= limit, tag + ": la carta respeta el límite de frases")
			for key in keys:
				check(keys.count(key) == 1, tag + ": las frases no se repiten")
			for i in mini(mini(expected_keys.size(), limit), keys.size()):
				check_equal(keys[i], expected_keys[i], tag + ": frase de contexto %d" % i)
	check(seen_ok and seen_missed, "Las pruebas recorren eventos resueltos y no resueltos")


func test_follow_ups_only_when_triggered() -> void:
	var rng := RandomNumberGenerator.new()
	var day_index := 6
	# Con el tope de correos no todas las plantillas salen: se usan semillas
	# cuya bandeja incluye el ataque que insiste (d7_r02).
	var tested := 0
	for attempt in 600:
		if tested >= 10:
			break
		seed(800 + attempt)
		var session := GameSession.new(data, day_index, 0)
		if not session.queue.any(func(request: Dictionary) -> bool: return request["id"] == "d7_r02"):
			continue
		tested += 1
		var expects_complaint := _queue_has_follow_up(session.queue, "BELL_FOLLOW_COMPLAINT_OK")
		_play(session, "allow_all", rng)
		for group in session.letter_context:
			check(not str(group["id"]).begins_with("BELL_FOLLOW_"), "Sin bloqueos no hay reclamos ni reintentos en la carta")
		seed(800 + attempt)
		var blocking := GameSession.new(data, day_index, 0)
		_play(blocking, "block_all", rng)
		var groups := {}
		for group in blocking.letter_context:
			groups[group["id"]] = group
		check(groups.has("BELL_FOLLOW_RETRY_OK"), "Bloquear el primer intento trae la cadena de reintentos")
		check_equal(groups.has("BELL_FOLLOW_COMPLAINT_OK"), expects_complaint, "Bloquear trae reclamos si hay remitentes que reclaman")
		if groups.has("BELL_FOLLOW_RETRY_OK"):
			var chain: Array = groups["BELL_FOLLOW_RETRY_OK"]["requests"]
			check(chain.has("d7_r02") and chain.has("d7_r02_t3"), "La cadena incluye el origen y el último intento")
	check_equal(tested, 10, "Hay bandejas del Día 7 con el ataque que insiste")


func _queue_has_follow_up(queue: Array, letter_key: String) -> bool:
	for request in queue:
		for follow_up in request.get("follow_ups", []):
			if str(follow_up.get("letter", {}).get("ok", "")) == letter_key and str(follow_up.get("when", "any")) != "allowed":
				return true
	return false


func test_postpone_is_mentioned_only_when_used() -> void:
	var rng := RandomNumberGenerator.new()
	seed(42)
	var session := GameSession.new(data, 4, 0)
	_play(session, "perfect", rng, 0)
	check(not _context_keys(session.summary["letter"]).has("BELL_POSTPONED_ONE") and not _context_keys(session.summary["letter"]).has("BELL_POSTPONED_MANY"), "Sin aplazamientos la carta no los menciona")
	seed(42)
	var one := GameSession.new(data, 4, 0)
	_play(one, "perfect", rng, 1)
	check(_context_keys(one.summary["letter"]).has("BELL_POSTPONED_ONE"), "Un aplazamiento se menciona en singular")
	seed(42)
	var two := GameSession.new(data, 4, 0)
	_play(two, "perfect", rng, 2)
	var last: Dictionary = two.summary["letter"]["context"].back()
	check_equal(last["key"], "BELL_POSTPONED_MANY", "Varios aplazamientos se mencionan en plural")
	check_equal(last["args"]["count"], 2, "Se informa el número real de aplazamientos")


## Cambiar el campo de pruebas "expected" no altera la carta: se usa el estado
## real de la sesión.
func test_letter_ignores_expected_field() -> void:
	var rng := RandomNumberGenerator.new()
	var altered := data.duplicate(true)
	var stack: Array = [altered["days"][5]]
	while not stack.is_empty():
		var value: Variant = stack.pop_back()
		if value is Dictionary:
			if value.has("expected"):
				value["expected"] = "allow" if value["expected"] == "block" else "block"
			stack.append_array(value.values())
		elif value is Array:
			stack.append_array(value)
	for attempt in 5:
		seed(900 + attempt)
		rng.seed = attempt
		var original := GameSession.new(data, 5, 0)
		_play(original, "random", rng)
		seed(900 + attempt)
		rng.seed = attempt
		var changed := GameSession.new(altered, 5, 0)
		_play(changed, "random", rng)
		check_equal(changed.summary["letter"], original.summary["letter"], "La carta no depende de 'expected' (intento %d)" % attempt)


## Regresión: tres bloqueos legítimos provocan despido aunque ningún ataque pase.
func test_last_day_dismissal_does_not_invent_attack_success() -> void:
	seed(191119)
	var session := GameSession.new(data, 6, 0)
	session.start()
	while session.running:
		var allowed: bool = session.evaluate(session.current_request())["should_allow"]
		if allowed and session.false_blocks < 3:
			allowed = false
		session.decide(allowed)
	check_equal(session.false_blocks, 3, "El caso reproduce tres bloqueos de correos legítimos")
	check_equal(session.incidents, 0, "Ninguna amenaza fue permitida")
	check(session.summary["game_over"], "Los tres bloqueos erróneos mantienen el despido")
	var translations: Array = preload("res://scripts/core/loc.gd").build_translations("res://i18n/translations.csv")
	var closing: String = translations[0].get_message(session.summary["letter"]["closing"])
	check(not closing.contains("hoy le dio resultado"), "El cierre no debe atribuir éxito al atacante cuando todas sus amenazas fueron bloqueadas")


func test_letter_is_stable_and_retry_resets() -> void:
	var rng := RandomNumberGenerator.new()
	seed(1234)
	var session := GameSession.new(data, 6, 0)
	_play(session, "random", rng, 1)
	var letter: Dictionary = session.summary["letter"].duplicate(true)
	session.decide(true)
	session.postpone()
	check_equal(session.summary["letter"], letter, "La carta guardada no cambia tras el cierre")
	var retry := GameSession.new(data, 6, 0)
	check(retry.letter_context.is_empty() and retry.history.is_empty() and retry.postpones_used == 0 and retry.summary.is_empty(), "Reintentar empieza sin el contexto de la carta anterior")
	_play(retry, "perfect", rng)
	for line in retry.summary["letter"]["context"]:
		check(not str(line["key"]).ends_with("_MISSED") and not str(line["key"]).begins_with("BELL_POSTPONED"), "La carta del reintento solo refleja el reintento")
	var next_day := GameSession.new(data, 0, 0)
	check(next_day.letter_context.is_empty(), "Cambiar de día empieza sin contexto")
