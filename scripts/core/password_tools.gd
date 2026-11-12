extends RefCounted
## Análisis de contraseñas: composición, entropía estimada y política.

const POOL_LOWER := 26
const POOL_UPPER := 26
const POOL_DIGIT := 10
const POOL_SYMBOL := 32


## Devuelve longitud, tipos de caracteres presentes y entropía estimada en bits.
static func analyze(password: String) -> Dictionary:
	var has_lower := false
	var has_upper := false
	var has_digit := false
	var has_symbol := false
	for index in password.length():
		var character := password[index]
		if character >= "0" and character <= "9":
			has_digit = true
		elif character != character.to_upper():
			has_lower = true
		elif character != character.to_lower():
			has_upper = true
		else:
			has_symbol = true
	var pool := 0
	if has_lower:
		pool += POOL_LOWER
	if has_upper:
		pool += POOL_UPPER
	if has_digit:
		pool += POOL_DIGIT
	if has_symbol:
		pool += POOL_SYMBOL
	var entropy := 0.0
	if pool > 0:
		entropy = password.length() * log(pool) / log(2.0)
	return {
		"length": password.length(),
		"has_lower": has_lower,
		"has_upper": has_upper,
		"has_digit": has_digit,
		"has_symbol": has_symbol,
		"entropy_bits": entropy,
	}


## Lista de incumplimientos de la política. Cada uno es {"reason": clave, "args": {}}.
static func policy_failures(password: String, policy: Dictionary) -> Array:
	var failures: Array = []
	var info := analyze(password)
	var min_length := int(policy.get("min_length", 0))
	if password.length() < min_length:
		failures.append({"reason": "REASON_PASSWORD_SHORT", "args": {"length": password.length(), "min_length": min_length}})
	if policy.get("require_upper", false) and not info["has_upper"]:
		failures.append({"reason": "REASON_PASSWORD_NO_UPPER", "args": {}})
	if policy.get("require_lower", false) and not info["has_lower"]:
		failures.append({"reason": "REASON_PASSWORD_NO_LOWER", "args": {}})
	if policy.get("require_digit", false) and not info["has_digit"]:
		failures.append({"reason": "REASON_PASSWORD_NO_DIGIT", "args": {}})
	if policy.get("require_symbol", false) and not info["has_symbol"]:
		failures.append({"reason": "REASON_PASSWORD_NO_SYMBOL", "args": {}})
	return failures


## Clave de traducción que describe la fortaleza según los bits de entropía.
static func strength_key(entropy_bits: float) -> String:
	if entropy_bits < 50.0:
		return "STRENGTH_WEAK"
	if entropy_bits < 70.0:
		return "STRENGTH_FAIR"
	if entropy_bits < 90.0:
		return "STRENGTH_STRONG"
	return "STRENGTH_VERY_STRONG"
