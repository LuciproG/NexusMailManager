extends "res://scripts/rules/rule_validator.gd"
## Regla 2: la contraseña nueva debe cumplir la política de la empresa.

const PasswordTools := preload("res://scripts/core/password_tools.gd")


func validate(request: Dictionary, context: Dictionary) -> Dictionary:
	# La contraseña no se recorta: los espacios también cuentan como caracteres.
	var password := str(request.get("fields", {}).get("new_password", ""))
	var policy: Dictionary = context.get("company", {}).get("password_policy", {})
	var failures := PasswordTools.policy_failures(password, policy)
	if failures.is_empty():
		return passed()
	return failed(failures[0]["reason"], failures[0]["args"])
