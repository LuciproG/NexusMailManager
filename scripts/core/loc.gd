extends Node
## Carga el único archivo de traducción del juego y lo registra en TranslationServer.
## Para añadir otro idioma basta con agregar una columna (por ejemplo "en") al CSV.

const TRANSLATION_FILE := "res://i18n/translations.csv"
const DEFAULT_LOCALE := "es"


func _ready() -> void:
	for translation in build_translations(TRANSLATION_FILE):
		TranslationServer.add_translation(translation)
	TranslationServer.set_locale(DEFAULT_LOCALE)


## Lee el CSV y devuelve un objeto Translation por cada columna de idioma.
static func build_translations(path: String) -> Array:
	var result: Array = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("No se pudo abrir el archivo de traducción: %s" % path)
		return result
	var header: PackedStringArray = file.get_csv_line()
	for column in range(1, header.size()):
		var translation := Translation.new()
		translation.locale = header[column].strip_edges()
		result.append(translation)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2:
			continue
		var key: String = row[0].strip_edges()
		if key.is_empty() or key.begins_with("#"):
			continue
		for column in range(1, mini(row.size(), header.size())):
			var value: String = row[column].replace("\\n", "\n")
			if not value.is_empty():
				result[column - 1].add_message(key, value)
	return result


## Devuelve el texto traducido de una clave y reemplaza los marcadores {nombre}.
## Si la clave no existe se devuelve tal cual, así que también admite texto literal.
func text(key: String, args: Dictionary = {}) -> String:
	var value: String = tr(key)
	if args.is_empty():
		return value
	return value.format(args)
