extends Node
## Autoload que mantiene en memoria los datos cargados desde res://data/.

const DataLoader := preload("res://scripts/core/data_loader.gd")

var data: Dictionary = {}


func _ready() -> void:
	reload()


func reload() -> void:
	data = DataLoader.load_all()


func day_count() -> int:
	return data.get("days", []).size()


## Valores disponibles como marcadores {nombre} en los textos del juego.
func text_args() -> Dictionary:
	var company: Dictionary = data.get("company", {})
	var config: Dictionary = data.get("config", {})
	return {
		"company": company.get("name", ""),
		"domain": company.get("domain", ""),
		"min_length": int(company.get("password_policy", {}).get("min_length", 0)),
		"limit": int(config.get("dismissal_error_limit", 3)),
	}
