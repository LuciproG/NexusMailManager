extends RefCounted
## Utilidades para pasar los dibujos de Krita (.kra) a las piezas PNG de
## res://art/. Un archivo .kra es un ZIP que guarda la imagen combinada de
## todas sus capas en "mergedimage.png", así que no hace falta exportar a mano.
## No depende de autoloads: lo usan tools/import_art.gd y las pruebas.

const MERGED_IMAGE := "mergedimage.png"
const SOURCE_EXTENSIONS := ["kra", "png"]
## Color de las guías de las plantillas: zonas que no se estiran.
const GUIDE_COLOR := Color(1.0, 0.0, 1.0, 0.25)


## Lee la imagen de un .kra (o de un .png, por comodidad). Null si falla.
static func read_source(path: String) -> Image:
	if path.get_extension().to_lower() == "png":
		var png := Image.load_from_file(path)
		return png
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		return null
	var image: Image = null
	if zip.file_exists(MERGED_IMAGE):
		image = Image.new()
		if image.load_png_from_buffer(zip.read_file(MERGED_IMAGE)) != OK:
			image = null
	zip.close()
	return image


## Revisa una pieza contra pieces.json.
## Devuelve {"errors": [...], "warnings": [...]}, textos para el artista.
static func check_piece(piece_name: String, image: Image, pieces: Dictionary) -> Dictionary:
	var errors: Array = []
	var warnings: Array = []
	if not pieces.has(piece_name):
		errors.append("el nombre no está en art/pieces.json")
		return {"errors": errors, "warnings": warnings}
	if image == null:
		errors.append("no se pudo leer la imagen (guarda el archivo en Krita y vuelve a intentarlo)")
		return {"errors": errors, "warnings": warnings}
	var piece: Dictionary = pieces[piece_name]
	var expected := Vector2i(int(piece["size"][0]), int(piece["size"][1]))
	if image.get_size() != expected:
		errors.append("mide %dx%d y debe medir %dx%d (no escales el lienzo)" % [image.get_width(), image.get_height(), expected.x, expected.y])
		return {"errors": errors, "warnings": warnings}
	var transparent := 0
	var partial := 0
	var colors := {}
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.01:
				transparent += 1
			else:
				colors[pixel.to_html(false)] = true
				if pixel.a < 0.99:
					partial += 1
	if piece.get("kind", "") == "icon" and transparent == 0:
		warnings.append("no tiene píxeles transparentes: ¿quedó visible la capa de fondo?")
	# Las ilustraciones son escenas completas: un hueco transparente dejaría ver el panel.
	if piece.get("kind", "") == "illustration" and transparent > 0 and transparent < image.get_width() * image.get_height():
		warnings.append("tiene %d píxeles transparentes: una ilustración debe pintarse entera" % transparent)
	if transparent == image.get_width() * image.get_height():
		errors.append("está vacía (todo transparente)")
	if partial > 0:
		warnings.append("%d píxeles semitransparentes: bordes suavizados o guías de plantilla sin borrar" % partial)
	if colors.size() > 32:
		warnings.append("usa %d colores; el pixel art se ve mejor con una paleta corta" % colors.size())
	return {"errors": errors, "warnings": warnings}


## Plantilla vacía del tamaño de la pieza. En paneles y botones las zonas
## que no se estiran (esquinas y bordes) se marcan en magenta translúcido.
static func make_template(piece: Dictionary) -> Image:
	var size := Vector2i(int(piece["size"][0]), int(piece["size"][1]))
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var slice := int(piece.get("slice", 0))
	if slice > 0:
		for y in size.y:
			for x in size.x:
				var edge_x := x < slice or x >= size.x - slice
				var edge_y := y < slice or y >= size.y - slice
				if edge_x or edge_y:
					image.set_pixel(x, y, GUIDE_COLOR)
	return image
