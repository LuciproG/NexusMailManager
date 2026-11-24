extends "res://tests/test_suite.gd"
## Piezas pixel art: lista de art/pieces.json, conversor de Krita y uso de
## las piezas en paneles y botones, con los estilos de siempre si faltan.

const ArtScript := preload("res://scripts/core/art.gd")
const ArtImport := preload("res://scripts/core/art_import.gd")
const Loc := preload("res://scripts/core/loc.gd")
const KINDS := ["icon", "panel", "button", "illustration", "portrait"]
const BUTTON_KINDS := ["allow", "block", "neutral"]
const STATES := ["", "hover", "pressed"]


func _pieces() -> Dictionary:
	return DataLoader.read_dictionary("res://art/pieces.json")


func _solid(size: Vector2i, fill: Color) -> Image:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(fill)
	return image


func test_piece_list_is_consistent() -> void:
	var piece_data := _pieces()
	var pieces: Dictionary = piece_data.get("pieces", {})
	var palette: Dictionary = DataLoader.read_dictionary("res://art/palette.json").get("colors", {})
	check(int(piece_data.get("pixel_scale", 0)) >= 1, "Hay una escala de píxel entera")
	var roles := {}
	var first_batch := 0
	for piece_name in pieces:
		var piece: Dictionary = pieces[piece_name]
		check(piece.get("kind", "") in KINDS, "La pieza '%s' tiene un tipo conocido" % piece_name)
		check(piece.get("size", []).size() == 2 and int(piece["size"][0]) > 0 and int(piece["size"][1]) > 0, "La pieza '%s' tiene tamaño" % piece_name)
		check(not str(piece.get("description", "")).is_empty(), "La pieza '%s' explica qué dibujar" % piece_name)
		if int(piece.get("batch", 0)) == 1:
			first_batch += 1
		if piece.get("kind", "") in ["panel", "button"]:
			var slice := int(piece.get("slice", 0))
			check(slice > 0 and slice * 2 < int(piece["size"][0]) and slice * 2 < int(piece["size"][1]), "La pieza '%s' deja centro para estirar" % piece_name)
		if piece.has("box"):
			check(palette.has(piece["box"]), "La pieza '%s' sustituye un fondo de la paleta" % piece_name)
		if piece.has("button"):
			check(piece["button"] in BUTTON_KINDS and str(piece.get("state", "")) in STATES, "La pieza '%s' es un botón y estado conocidos" % piece_name)
		for role in ["box", "button"]:
			if piece.has(role):
				var key := "%s/%s/%s" % [role, piece[role], piece.get("state", "")]
				check(not roles.has(key), "Solo una pieza cumple el papel '%s'" % key)
				roles[key] = true
		# Los iconos dibujados reemplazan iconos que ya existen en el juego.
		if piece.get("kind", "") == "icon":
			check(ResourceLoader.exists("res://art/%s.svg" % piece_name) or ResourceLoader.exists("res://art/%s.png" % piece_name), "El icono '%s' existe en el juego" % piece_name)
	check_equal(first_batch, 3, "La tanda de prueba tiene tres piezas")


func test_check_piece_reports_problems() -> void:
	var pieces: Dictionary = _pieces()["pieces"]
	var good := _solid(Vector2i(24, 24), Color(0.9, 0.9, 0.8))
	var report := ArtImport.check_piece("panel_paper", good, pieces)
	check(report["errors"].is_empty() and report["warnings"].is_empty(), "Un panel opaco del tamaño correcto pasa sin avisos")
	check(not ArtImport.check_piece("panel_paper", _solid(Vector2i(96, 96), Color.WHITE), pieces)["errors"].is_empty(), "Un lienzo agrandado es un error")
	check(not ArtImport.check_piece("panel_papel", good, pieces)["errors"].is_empty(), "Un nombre que no está en la lista es un error")
	check(not ArtImport.check_piece("icon_email", _solid(Vector2i(32, 20), Color(0, 0, 0, 0)), pieces)["errors"].is_empty(), "Una pieza vacía es un error")
	check(not ArtImport.check_piece("icon_email", null, pieces)["errors"].is_empty(), "Un archivo ilegible es un error")
	var opaque_icon := ArtImport.check_piece("icon_email", _solid(Vector2i(32, 20), Color.WHITE), pieces)
	check(opaque_icon["errors"].is_empty() and opaque_icon["warnings"].size() == 1, "Un icono sin transparencia avisa del fondo visible")
	var scene_report := ArtImport.check_piece("menu_scene", _solid(Vector2i(160, 90), Color(0.1, 0.15, 0.2)), pieces)
	check(scene_report["errors"].is_empty() and scene_report["warnings"].is_empty(), "Una ilustración opaca pasa sin avisos")
	var holed := _solid(Vector2i(160, 90), Color(0.1, 0.15, 0.2))
	holed.set_pixel(10, 10, Color(0, 0, 0, 0))
	check_equal(ArtImport.check_piece("menu_scene", holed, pieces)["warnings"].size(), 1, "Una ilustración con huecos transparentes avisa")
	var soft := _solid(Vector2i(32, 20), Color(0, 0, 0, 0))
	soft.set_pixel(4, 4, Color(1, 1, 1, 1))
	soft.set_pixel(5, 4, Color(1, 1, 1, 0.5))
	var soft_report := ArtImport.check_piece("icon_email", soft, pieces)
	check(soft_report["errors"].is_empty() and soft_report["warnings"].size() == 1, "Los bordes suavizados generan un aviso")


## Un .kra es un ZIP con la imagen combinada en mergedimage.png.
func test_reads_krita_files() -> void:
	var path := "user://prueba_pieza.kra"
	var expected := _solid(Vector2i(16, 16), Color(0, 0, 0, 0))
	expected.set_pixel(3, 7, Color(0.2, 0.6, 0.4, 1))
	var packer := ZIPPacker.new()
	check(packer.open(path) == OK, "Se crea un .kra de prueba")
	packer.start_file("mimetype")
	packer.write_file("application/x-krita".to_utf8_buffer())
	packer.close_file()
	packer.start_file(ArtImport.MERGED_IMAGE)
	packer.write_file(expected.save_png_to_buffer())
	packer.close_file()
	packer.close()
	var image := ArtImport.read_source(path)
	check(image != null and image.get_size() == Vector2i(16, 16), "Se lee la imagen combinada del .kra")
	if image != null:
		check(image.get_pixel(3, 7).is_equal_approx(Color(0.2, 0.6, 0.4, 1)) and image.get_pixel(0, 0).a == 0.0, "La imagen leída conserva colores y transparencia")
	check(ArtImport.read_source("user://no_existe.kra") == null, "Un .kra inexistente devuelve null")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_templates_mark_fixed_zones() -> void:
	var pieces: Dictionary = _pieces()["pieces"]
	var template := ArtImport.make_template(pieces["panel_paper"])
	check_equal(template.get_size(), Vector2i(24, 24), "La plantilla mide lo mismo que la pieza")
	check(template.get_pixel(0, 0).a > 0.0 and template.get_pixel(5, 12).a > 0.0, "Las esquinas y bordes quedan marcados")
	check_equal(template.get_pixel(12, 12).a, 0.0, "El centro que se estira queda libre")
	var icon := ArtImport.make_template(pieces["icon_email"])
	check(icon.get_size() == Vector2i(32, 20) and icon.get_pixel(0, 0).a == 0.0, "La plantilla de un icono es un lienzo vacío")
	check_equal(ArtScript.pixel_icon_size(32, 32), 32, "Un icono de 32 px se ve a tamaño real en la barra lateral")
	check_equal(ArtScript.pixel_icon_size(32, 64), 64, "Junto al remitente se ve al doble")
	check_equal(ArtScript.pixel_icon_size(16, 64), 64, "Un icono de 16 px se agranda cuatro veces")
	check_equal(ArtScript.pixel_icon_size(24, 64), 48, "El tamaño es siempre un múltiplo entero del dibujo")
	check_equal(ArtScript.pixel_icon_size(40, 32), 40, "Un icono más ancho que el hueco se muestra a tamaño real")


func test_piece_styles() -> void:
	var source := ImageTexture.create_from_image(_solid(Vector2i(32, 16), Color(0.1, 0.5, 0.3)))
	var scaled := ArtScript.scale_texture(source, 4)
	check_equal(scaled.get_size(), Vector2(128, 64), "La pieza se agranda cuatro veces")
	var two_tone := _solid(Vector2i(2, 1), Color.BLACK)
	two_tone.set_pixel(1, 0, Color.WHITE)
	var two_scaled := ArtScript.scale_texture(ImageTexture.create_from_image(two_tone), 4).get_image()
	check(two_scaled.get_pixel(3, 2) == Color.BLACK and two_scaled.get_pixel(4, 2) == Color.WHITE, "Agrandar no mezcla colores entre píxeles vecinos")
	var style := ArtScript.make_piece_box(scaled, 16, 10)
	check_equal(style.texture_margin_left, 16.0, "Las esquinas miden lo mismo que el borde dibujado")
	check_equal(style.get_content_margin(SIDE_TOP), 16.0, "El contenido no pisa el borde dibujado")
	check_equal(ArtScript.make_piece_box(scaled, 16, 40).get_content_margin(SIDE_LEFT), 40.0, "Se respeta un relleno mayor que el borde")

	var art: Node = ArtScript.new()
	art._ready()
	check_equal(art.piece_for("box", "paper"), "panel_paper", "El papel del correo usa la pieza panel_paper")
	check_equal(art.piece_for("button", "allow", "hover"), "button_allow_hover", "PERMITIR tiene pieza opcional con el mouse encima")
	check_equal(art.piece_for("box", "accent"), "", "Los fondos sin pieza siguen planos")
	# Sin PNG, todo queda como antes.
	art._textures["button_allow"] = null
	art._textures["panel_paper"] = null
	check(art.button_box("allow", "normal") == null, "Sin dibujo, el botón conserva su estilo")
	check(art.box("paper", "paper_line") is StyleBoxFlat, "Sin dibujo, el panel conserva su estilo plano")
	# Con PNG, el panel y el botón usan la imagen; los estados que faltan se tiñen.
	art._textures["button_allow"] = source
	art._textures["button_allow_hover"] = null
	art._textures["panel_paper"] = ImageTexture.create_from_image(_solid(Vector2i(24, 24), Color(0.9, 0.9, 0.8)))
	var normal: StyleBox = art.button_box("allow", "normal")
	var hover: StyleBox = art.button_box("allow", "hover")
	check(normal is StyleBoxTexture and hover is StyleBoxTexture, "Con dibujo, el botón usa la imagen")
	if hover is StyleBoxTexture:
		check(hover.modulate_color.r > 1.0, "Sin pieza propia, el estado con el mouse encima aclara la normal")
	var paper: StyleBox = art.box("paper", "paper_line", 2, 42)
	check(paper is StyleBoxTexture and paper.texture_margin_top == 24.0, "Con dibujo, el papel usa la imagen con bordes de 6 px agrandados")
	art.free()


## Texto visible de una clave, como Loc.text pero sin el nodo del juego.
func _translator() -> Callable:
	var messages := {}
	for translation in Loc.build_translations(Loc.TRANSLATION_FILE):
		if translation.locale == Loc.DEFAULT_LOCALE:
			for key in translation.get_message_list():
				messages[String(key)] = String(translation.get_message(key))
	return func(key: String) -> String: return messages.get(key, key)


## Reúne los nombres de remitente de un dato (solicitudes, variantes, eventos
## y seguimientos anidados) con el campo "expected" de su solicitud.
func _collect_senders(value: Variant, found: Array, expected: String = "") -> void:
	if value is Dictionary:
		var own_expected := str(value.get("expected", expected))
		var fields: Variant = value.get("fields", null)
		if fields is Dictionary and fields.has("sender_name"):
			found.append({"name": str(fields.sender_name), "address": str(fields.get("sender_address", "")), "expected": own_expected})
		for key in value:
			_collect_senders(value[key], found, own_expected)
	elif value is Array:
		for item in value:
			_collect_senders(item, found, expected)


func test_each_employee_has_one_portrait() -> void:
	var pieces: Dictionary = _pieces().get("pieces", {})
	var owners := {}
	for piece_name in pieces:
		var piece: Dictionary = pieces[piece_name]
		if piece.get("kind", "") != "portrait":
			continue
		var employee_id := str(piece.get("employee", ""))
		check(data.employees.has(employee_id), "El retrato '%s' corresponde a un empleado del directorio" % piece_name)
		check(not owners.has(employee_id), "El empleado %s tiene un solo retrato" % employee_id)
		owners[employee_id] = piece_name
		check(str(piece_name).begins_with("portrait_"), "El retrato '%s' empieza por portrait_" % piece_name)
	for employee in data.employee_list:
		check(owners.has(str(employee.id)), "El empleado %s tiene retrato en pieces.json" % employee.id)


## Si un remitente no tuviera retrato, el sobre delataría que no está en el
## directorio sin que el jugador lo compruebe.
func test_every_sender_has_a_portrait() -> void:
	var translate := _translator()
	var pieces: Dictionary = _pieces().get("pieces", {})
	var senders: Array = []
	_collect_senders(data.days, senders)
	check(senders.size() > 100, "Se revisan los remitentes de todos los días (%d)" % senders.size())
	var missing := {}
	for sender in senders:
		var shown: String = translate.call(sender.name)
		if ArtScript.find_portrait(pieces, data.employee_list, shown, translate).is_empty():
			missing[shown] = true
	check(missing.is_empty(), "Todos los remitentes tienen retrato; faltan: %s" % ", ".join(PackedStringArray(missing.keys())))


## El retrato sigue al nombre que dice el correo, no a su dirección: un ataque
## con el nombre de un empleado muestra la misma cara que sus correos reales.
func test_portrait_follows_claimed_name() -> void:
	var translate := _translator()
	var pieces: Dictionary = _pieces().get("pieces", {})
	var senders: Array = []
	_collect_senders(data.days, senders)
	var spoofs := 0
	for sender in senders:
		var shown: String = translate.call(sender.name)
		for employee in data.employee_list:
			if translate.call(str(employee.name)) != shown:
				continue
			var portrait := ArtScript.find_portrait(pieces, data.employee_list, shown, translate)
			check_equal(str(pieces.get(portrait, {}).get("employee", "")), str(employee.id), "«%s» muestra el retrato de %s" % [shown, employee.id])
			if sender.expected == "block" and sender.address != str(employee.email):
				spoofs += 1
	check(spoofs > 10, "Se revisan ataques que usan el nombre de un empleado (%d)" % spoofs)
	check_equal(ArtScript.find_portrait(pieces, data.employee_list, translate.call("SENDER_SUPPORT"), translate), "portrait_account_support", "«Soporte NEXUS» muestra el símbolo de Soporte")
	check_equal(ArtScript.find_portrait(pieces, data.employee_list, "Nadie Conocido", translate), "", "Un nombre ajeno al juego no tiene retrato")
