extends "res://tests/test_suite.gd"
## Casos válidos e inválidos de cada validador de reglas.

const PasswordTools := preload("res://scripts/core/password_tools.gd")
const TimeTools := preload("res://scripts/core/time_tools.gd")


func _email(address: String) -> Dictionary:
	return {"type": "email", "fields": {"sender_address": address}}


func _password(password: String) -> Dictionary:
	return {"type": "password_change", "fields": {"employee_id": "NX-1003", "new_password": password}}


func _login(employee_id: String, location: String, time: String) -> Dictionary:
	return {"type": "login", "fields": {"employee_id": employee_id, "location": location, "time": time}}


func _download(software: String, file_hash: String) -> Dictionary:
	return {"type": "download", "fields": {"software_name": software, "file_hash": file_hash}}


func _website(site: String, issued_to: String, issuer: String, valid_from: String, valid_to: String) -> Dictionary:
	return {"type": "website", "fields": {
		"site_domain": site, "cert_issued_to": issued_to, "cert_issuer": issuer,
		"cert_valid_from": valid_from, "cert_valid_to": valid_to,
	}}


func _two_factor(code: String, device_code: String) -> Dictionary:
	return {
		"type": "two_factor",
		"fields": {"twofa_code": code},
		"documents": [{"id": "device_panel", "fields": [{"key": "code", "value": device_code}]}],
	}


func _call(confirms: bool) -> Dictionary:
	return {"type": "call", "fields": {}, "verifications": [{"id": "callback", "confirms": confirms}]}


# --- Regla 1: dominio del remitente ---

func test_sender_domain_valid() -> void:
	expect_pass("sender_domain", _email("luisa.donado@nexus-asg.com"), "Dominio oficial")
	expect_pass("sender_domain", _email("Luisa.Donado@Nexus-Asg.Com"), "Dominio oficial con mayúsculas")
	expect_pass("sender_domain", _email("  soporte@nexus-asg.com  "), "Dirección con espacios alrededor")


func test_sender_domain_invalid() -> void:
	for address in [
		"soporte@nexvs-asg.com",
		"ti@nexus-a5g.com",
		"nomina@nexus.asg.com",
		"rrhh@nexuss-asg.com",
		"gerencia@nexus-asg.com.co",
		"seguridad@nexus-asg.com.cuenta-segura.example",
		"luis.gutierrez@nexus.soporte.example",
		"x@correo.nexus-asg.com",
	]:
		expect_fail("sender_domain", _email(address), "REASON_SENDER_DOMAIN", address)


func test_sender_domain_malformed() -> void:
	for address in ["", "nexus-asg.com", "@nexus-asg.com", "luisa@", "a@b@nexus-asg.com"]:
		expect_fail("sender_domain", _email(address), "REASON_SENDER_INVALID", "Dirección '%s'" % address)


func test_sender_domain_applies_only_to_email() -> void:
	var validator := validator_for("sender_domain")
	check(validator.applies_to(_email("a@b")), "Se aplica a correos")
	check(not validator.applies_to(_login("NX-1003", "Barranquilla", "10:00")), "No se aplica a inicios de sesión")


# --- Regla 2: política de contraseñas ---

func test_password_policy_valid() -> void:
	for password in ["Marea-Azul-2026!", "C0rdillera#Verde9", "Tr3s.Tigres.Tristes", "Brisa+Caribe=2026", "Aa1!Aa1!Aa1!"]:
		expect_pass("password_policy", _password(password), password)


func test_password_policy_invalid() -> void:
	expect_fail("password_policy", _password("Clave2026!"), "REASON_PASSWORD_SHORT", "Contraseña corta")
	expect_fail("password_policy", _password("Aa1!Aa1!Aa1"), "REASON_PASSWORD_SHORT", "Once caracteres")
	expect_fail("password_policy", _password("barranquilla2026!"), "REASON_PASSWORD_NO_UPPER", "Sin mayúsculas")
	expect_fail("password_policy", _password("ARENOSA2026##"), "REASON_PASSWORD_NO_LOWER", "Sin minúsculas")
	expect_fail("password_policy", _password("JuniorCampeon!"), "REASON_PASSWORD_NO_DIGIT", "Sin números")
	expect_fail("password_policy", _password("Servidor2026"), "REASON_PASSWORD_NO_SYMBOL", "Sin símbolos")
	expect_fail("password_policy", _password(""), "REASON_PASSWORD_SHORT", "Contraseña vacía")


func test_password_analysis() -> void:
	var info := PasswordTools.analyze("Añb1!")
	check_equal(info["length"], 5, "Longitud")
	check(info["has_upper"] and info["has_lower"] and info["has_digit"] and info["has_symbol"], "Detecta los cuatro tipos, incluida la ñ")
	var lower_only := PasswordTools.analyze("barranquilla")
	check(not lower_only["has_upper"] and not lower_only["has_digit"] and not lower_only["has_symbol"], "Solo minúsculas")
	check(absf(lower_only["entropy_bits"] - 12.0 * log(26.0) / log(2.0)) < 0.001, "Entropía = longitud x log2(alfabeto)")
	check_equal(PasswordTools.analyze("")["entropy_bits"], 0.0, "Entropía de la contraseña vacía")
	check(PasswordTools.analyze("Marea-Azul-2026!")["entropy_bits"] > lower_only["entropy_bits"], "Más variedad y longitud dan más entropía")
	check_equal(PasswordTools.strength_key(10.0), "STRENGTH_WEAK", "Fortaleza débil")
	check_equal(PasswordTools.strength_key(100.0), "STRENGTH_VERY_STRONG", "Fortaleza muy fuerte")


# --- Regla 3: perfil de inicio de sesión ---

func test_login_profile_valid() -> void:
	expect_pass("login_profile", _login("NX-1003", "Barranquilla", "10:15"), "Ubicación y hora correctas")
	expect_pass("login_profile", _login("NX-1003", "Barranquilla", "08:00"), "Inicio exacto del horario")
	expect_pass("login_profile", _login("NX-1003", "Barranquilla", "17:00"), "Fin exacto del horario")
	expect_pass("login_profile", _login("NX-1002", "Bogotá", "07:45"), "Segunda ubicación autorizada")
	expect_pass("login_profile", _login("NX-1004", "Barranquilla", "23:40"), "Turno nocturno antes de medianoche")
	expect_pass("login_profile", _login("NX-1004", "Barranquilla", "02:30"), "Turno nocturno después de medianoche")


func test_login_profile_invalid() -> void:
	expect_fail("login_profile", _login("NX-1006", "Barranquilla", "11:00"), "REASON_LOGIN_LOCATION", "Ciudad no autorizada")
	expect_fail("login_profile", _login("NX-1001", "Puerto Niebla", "03:12"), "REASON_LOGIN_LOCATION", "Ciudad desconocida")
	expect_fail("login_profile", _login("NX-1008", "Cartagena", "21:30"), "REASON_LOGIN_TIME", "Fuera de horario")
	expect_fail("login_profile", _login("NX-1003", "Barranquilla", "17:01"), "REASON_LOGIN_TIME", "Un minuto tarde")
	expect_fail("login_profile", _login("NX-1004", "Barranquilla", "14:00"), "REASON_LOGIN_TIME", "Turno nocturno a media tarde")
	expect_fail("login_profile", _login("NX-1042", "Barranquilla", "10:30"), "REASON_UNKNOWN_EMPLOYEE", "Empleado inexistente")
	expect_fail("login_profile", _login("NX-1003", "Barranquilla", "25:99"), "REASON_LOGIN_TIME_INVALID", "Hora imposible")


func test_time_tools() -> void:
	check_equal(TimeTools.parse_minutes("00:00"), 0, "Medianoche")
	check_equal(TimeTools.parse_minutes("23:59"), 1439, "Último minuto")
	check_equal(TimeTools.parse_minutes("7:05"), 425, "Hora de un dígito")
	check_equal(TimeTools.parse_minutes("24:00"), -1, "Hora fuera de rango")
	check_equal(TimeTools.parse_minutes("hola"), -1, "Texto que no es hora")
	check(TimeTools.in_shift(600, 480, 1020), "Dentro de un turno diurno")
	check(not TimeTools.in_shift(1200, 480, 1020), "Fuera de un turno diurno")
	check(TimeTools.in_shift(60, 1320, 360), "Dentro de un turno nocturno")
	check(not TimeTools.in_shift(720, 1320, 360), "Fuera de un turno nocturno")
	check_equal(TimeTools.format_clock(180.0), "3:00", "Reloj con tres minutos")
	check_equal(TimeTools.format_clock(9.2), "0:10", "Reloj redondea hacia arriba")


# --- Regla opcional: hash de software aprobado ---

func test_file_hash_valid() -> void:
	expect_pass("file_hash", _download("EditorNube", "9f2c41aa07d3e5b86c1f0e4d7a9b3c5e"), "Hash aprobado")
	expect_pass("file_hash", _download("EditorNube", "9F2C41AA07D3E5B86C1F0E4D7A9B3C5E"), "Hash aprobado en mayúsculas")


func test_file_hash_invalid() -> void:
	expect_fail("file_hash", _download("EditorNube", "9f2c41aa07d3e5b86c1f0e4d7a9b3c5f"), "REASON_HASH_MISMATCH", "Hash con un carácter distinto")
	expect_fail("file_hash", _download("EditorNube", "4b7e09d1c3a85f6e2d0b9a7c1e3f5d82"), "REASON_HASH_MISMATCH", "Hash de otro programa")
	expect_fail("file_hash", _download("JuegoGratis", "9f2c41aa07d3e5b86c1f0e4d7a9b3c5e"), "REASON_SOFTWARE_NOT_APPROVED", "Programa no aprobado")


# --- Regla 5: certificados ---

func test_certificate_valid() -> void:
	expect_pass("certificate", _website("portal.example", "portal.example", "CertiAndes", "2026-01-01", "2027-01-01"), "Certificado vigente")
	expect_pass("certificate", _website("portal.example", "portal.example", "CertiAndes", "2026-11-26", "2026-11-26"), "Vigente justo hoy")
	expect_pass("certificate", _website("tienda.portal.example", "*.portal.example", "CertiAndes", "2026-01-01", "2027-01-01"), "Comodín de un nivel")


func test_certificate_invalid() -> void:
	expect_fail("certificate", _website("portal.example", "portal.example", "CertiGratis", "2026-01-01", "2027-01-01"), "REASON_CERT_ISSUER", "Emisor desconocido")
	expect_fail("certificate", _website("portal.example", "portal.example", "CertiAndes", "2025-01-01", "2026-11-25"), "REASON_CERT_EXPIRED", "Vencido ayer")
	expect_fail("certificate", _website("portal.example", "portal.example", "CertiAndes", "2026-11-27", "2027-11-27"), "REASON_CERT_NOT_YET", "Empieza mañana")
	expect_fail("certificate", _website("portal.example", "p0rtal.example", "CertiAndes", "2026-01-01", "2027-01-01"), "REASON_CERT_DOMAIN", "Dominio parecido")
	expect_fail("certificate", _website("a.b.portal.example", "*.portal.example", "CertiAndes", "2026-01-01", "2027-01-01"), "REASON_CERT_DOMAIN", "Comodín de dos niveles")
	expect_fail("certificate", _website("portal.example", "*.portal.example", "CertiAndes", "2026-01-01", "2027-01-01"), "REASON_CERT_DOMAIN", "Comodín sin subdominio")


# --- Regla 6: código 2FA ---

func test_two_factor_valid() -> void:
	expect_pass("two_factor", _two_factor("482913", "482913"), "Códigos iguales")


func test_two_factor_invalid() -> void:
	expect_fail("two_factor", _two_factor("482913", "482931"), "REASON_TWOFA_MISMATCH", "Dígitos intercambiados")
	expect_fail("two_factor", _two_factor("", ""), "REASON_TWOFA_MISMATCH", "Sin código")
	expect_fail("two_factor", {"type": "two_factor", "fields": {"twofa_code": "482913"}}, "REASON_TWOFA_MISMATCH", "Sin panel del dispositivo")


# --- Regla 7: verificación de llamadas ---

func test_callback_valid() -> void:
	expect_pass("callback", _call(true), "La persona confirma la solicitud")


func test_callback_invalid() -> void:
	expect_fail("callback", _call(false), "REASON_CALLBACK_DENIED", "La persona niega la solicitud")
	expect_fail("callback", {"type": "call", "fields": {}}, "REASON_CALLBACK_DENIED", "Llamada sin verificación")


func test_mail_key_matches_sender_directory() -> void:
	var employee: Dictionary = data.employees["NX-1003"]
	var mail := {"type": "email", "fields": {"employee_id": employee.id,
		"sender_address": employee.email, "mail_key": employee.mail_key}}
	expect_pass("mail_key", mail, "Clave de la ficha del remitente")
	mail.fields.mail_key = ""
	expect_fail("mail_key", mail, "REASON_MAIL_KEY", "No acepta clave vacía")
	mail.fields.mail_key = employee.mail_key.to_lower()
	expect_fail("mail_key", mail, "REASON_MAIL_KEY", "Distingue mayúsculas")
	mail.fields.mail_key = data.employees["NX-1002"].mail_key
	expect_fail("mail_key", mail, "REASON_MAIL_KEY", "No acepta la clave de otro empleado")
	mail.fields.mail_key = employee.mail_key
	mail.fields.sender_address = data.employees["NX-1002"].email
	expect_fail("mail_key", mail, "REASON_MAIL_IDENTITY", "El código no puede pertenecer a otro remitente")
	mail.fields.employee_id = "desconocido"
	expect_fail("mail_key", mail, "REASON_UNKNOWN_EMPLOYEE", "Empleado inexistente")


func _attachments(names: Array) -> Dictionary:
	var documents: Array = []
	for file_name in names:
		documents.append({"fields": [{"key": "file_name", "value": file_name}]})
	return {"type": "email", "documents": documents}


func test_file_extensions() -> void:
	expect_pass("file_extension", {"type": "email"}, "Correo sin archivos")
	expect_pass("file_extension", _attachments([]), "Lista vacía")
	for extension in ["pdf", "docx", "xlsx", "pptx", "png", "jpg", "txt"]:
		expect_pass("file_extension", _attachments(["informe." + extension]), extension)
		expect_pass("file_extension", _attachments(["informe." + extension.to_upper()]), "Mayúsculas: " + extension)
	for name in ["archivo.exe", "archivo.cmd", "archivo.py", "archivo.bat", "archivo.scr", "archivo.js", "archivo.vbs", "informe.pdf.exe", "imagen.jpg.JS", "archivo.zip", "archivo", "archivo.", "", ".pdf", "archivo.pdf "]:
		expect_fail("file_extension", _attachments([name]), "REASON_FILE_EXTENSION", "Archivo rechazado: " + name)
	expect_pass("file_extension", _attachments(["informe.pdf", "datos.xlsx"]), "Varios archivos aprobados")
	expect_fail("file_extension", _attachments(["informe.pdf", "datos.exe"]), "REASON_FILE_EXTENSION", "Un adjunto malicioso entre archivos aprobados")
	expect_fail("file_extension", {"type": "email", "documents": [{"fields": []}]}, "REASON_FILE_EXTENSION", "Documento sin nombre")


func test_sender_identity_from_day_one() -> void:
	for employee in data.employee_list:
		expect_pass("sender_identity", _email(employee.email), "Dirección registrada")
		expect_pass("sender_identity", _email("  " + employee.email.to_upper() + "  "), "Mayúsculas y espacios exteriores")
	for address in ["BellJosé@nexus-asg.com", "luisa_donado@nexus-asg.com", "luisa.donado+interno@nexus-asg.com"]:
		expect_fail("sender_identity", _email(address), "REASON_SENDER_IDENTITY", "Dirección ausente o alterada")

	expect_fail("sender_identity", _email(""), "REASON_SENDER_INVALID", "Dirección vacía")
	expect_fail("sender_identity", _email("rrhh@nexus-a5g.com"), "REASON_SENDER_DOMAIN", "La regla única rechaza el dominio falso")
	var custom_context := context()
	custom_context.employees = {"NX-2001": {"email": "rrhh@otro.example"}}
	check(not validator_for("sender_identity").validate(_email("rrhh@otro.example"), custom_context).ok, "Estar registrado no permite usar un dominio ajeno")
