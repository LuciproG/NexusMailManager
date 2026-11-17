extends SceneTree
## Convierte los dibujos de art_source/ en piezas PNG de art/.
##   godot --headless --path . --script res://tools/import_art.gd
## Después hay que reimportar el proyecto para que el juego vea los PNG:
##   godot --headless --path . --import
## Con "-- --plantillas" crea en art_source/plantillas/ una plantilla PNG
## vacía por pieza (con "-- --plantillas --tanda=1", solo las de esa tanda).
## Termina con código 1 si alguna pieza tiene errores.

const ArtImport := preload("res://scripts/core/art_import.gd")
const DataLoader := preload("res://scripts/core/data_loader.gd")
const SOURCE_DIR := "res://art_source/"
const TEMPLATE_DIR := "res://art_source/plantillas/"
const ART_DIR := "res://art/"


func _init() -> void:
	var piece_data := DataLoader.read_dictionary("res://art/pieces.json")
	var pieces: Dictionary = piece_data.get("pieces", {})
	var args := OS.get_cmdline_user_args()
	if args.has("--plantillas"):
		var batch := 0
		for argument in args:
			if argument.begins_with("--tanda="):
				batch = int(argument.trim_prefix("--tanda="))
		quit(_write_templates(pieces, batch))
		return
	quit(_convert(pieces))


func _convert(pieces: Dictionary) -> int:
	if not DirAccess.dir_exists_absolute(SOURCE_DIR):
		print("No existe la carpeta art_source/. Crea la carpeta y guarda ahí tus .kra.")
		return 1
	var failures := 0
	var converted := 0
	for file_name in DirAccess.get_files_at(SOURCE_DIR):
		if not file_name.get_extension().to_lower() in ArtImport.SOURCE_EXTENSIONS:
			continue
		var piece_name := file_name.get_basename()
		var image := ArtImport.read_source(SOURCE_DIR + file_name)
		var report := ArtImport.check_piece(piece_name, image, pieces)
		for warning in report["warnings"]:
			print("AVISO  %s: %s" % [file_name, warning])
		if not report["errors"].is_empty():
			failures += 1
			for error in report["errors"]:
				print("ERROR  %s: %s" % [file_name, error])
			continue
		var target := ProjectSettings.globalize_path(ART_DIR + piece_name + ".png")
		if image.save_png(target) != OK:
			failures += 1
			print("ERROR  %s: no se pudo guardar %s" % [file_name, target])
			continue
		converted += 1
		print("OK     %s -> art/%s.png" % [file_name, piece_name])
	print("Piezas convertidas: %d, con errores: %d" % [converted, failures])
	if converted > 0:
		print("Ahora reimporta el proyecto: godot --headless --path . --import")
	return 1 if failures > 0 else 0


func _write_templates(pieces: Dictionary, batch: int) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMPLATE_DIR))
	var written := 0
	for piece_name in pieces:
		var piece: Dictionary = pieces[piece_name]
		if batch > 0 and int(piece.get("batch", 0)) != batch:
			continue
		var path := ProjectSettings.globalize_path(TEMPLATE_DIR + piece_name + ".png")
		if FileAccess.file_exists(path):
			continue
		ArtImport.make_template(piece).save_png(path)
		written += 1
		print("Plantilla: art_source/plantillas/%s.png (%dx%d)" % [piece_name, piece["size"][0], piece["size"][1]])
	print("Plantillas nuevas: %d" % written)
	return 0
