extends RefCounted
## Utilidades para horas con formato "HH:MM".


## Convierte "HH:MM" en minutos desde la medianoche. Devuelve -1 si no es válida.
static func parse_minutes(text: String) -> int:
	var parts := text.strip_edges().split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return -1
	var hours := int(parts[0])
	var minutes := int(parts[1])
	if hours < 0 or hours > 23 or minutes < 0 or minutes > 59:
		return -1
	return hours * 60 + minutes


## Indica si una hora está dentro de un horario. Admite turnos que cruzan la medianoche.
static func in_shift(time_minutes: int, start_minutes: int, end_minutes: int) -> bool:
	if start_minutes <= end_minutes:
		return time_minutes >= start_minutes and time_minutes <= end_minutes
	return time_minutes >= start_minutes or time_minutes <= end_minutes


## Formatea segundos como "M:SS" para el reloj del turno.
static func format_clock(seconds: float) -> String:
	var total := int(ceil(maxf(seconds, 0.0)))
	return "%d:%02d" % [total / 60, total % 60]
