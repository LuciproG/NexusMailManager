extends VBoxContainer
## Muestra una solicitud de forma genérica a partir de request_types.json:
## campos, documentos adjuntos, verificaciones y el medidor de entropía.

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const PasswordTools := preload("res://scripts/core/password_tools.gd")
const WIDGET_ENTROPY := "entropy"
const ENTROPY_METER_MAX := 120.0
const COMPACT_RECORD_FIELDS := 4
## Retrato del remitente: alto máximo (un retrato de 16 px se ve a ×3) y
## relleno del sello. Más grande, la cabecera crece y los correos largos de
## José Bell dejan de caber a 1280×720.
const PORTRAIT_BOX := 48
const PORTRAIT_PADDING := 2

var verification_buttons: Array = []
## Vista reducida para comparar dos correos lado a lado.
var compact := false
## Tamaño del cuerpo cuando no es 0 (la carta de cierre usa uno algo menor).
var body_font_size := 0


func _init() -> void:
	add_theme_constant_override("separation", 14)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func show_request(request: Dictionary, number: int, total: int) -> void:
	UiKit.clear(self)
	add_theme_constant_override("separation", 10 if compact else 14)
	verification_buttons.clear()
	if request.is_empty():
		add_child(UiKit.label(Loc.text("QUEUE_EMPTY"), 30, "text_dim", true))
		return
	var type_info: Dictionary = GameData.data.get("request_types", {}).get(request.get("type", ""), {})
	var fields: Dictionary = request.get("fields", {})

	var subject := Loc.text(str(fields.get("subject", type_info.title)))
	var sender := Loc.text(str(fields.get("sender_name", fields.get("employee_name", fields.get("caller_name", type_info.title)))))
	var info := UiKit.label(Loc.text("REQUEST_COUNTER", {"position": number, "total": total}) if number > 0 else Loc.text("MAIL_END_NOTE"), 22, "muted_ink")
	add_child(info)
	add_child(UiKit.label(subject, 28 if compact else 40, "ink", true))
	var header := UiKit.hbox(18)
	# El retrato de quien dice enviar el correo reemplaza al sobre; sin retrato
	# dibujado se usa el icono del tipo. Un icono dibujado se ve más grande
	# (hasta 64 px) y el sello reduce su relleno para no superar el alto de la
	# cabecera.
	var portrait := Art.portrait_for(sender)
	var stamp_art := str(type_info.icon) if portrait.is_empty() else portrait
	var icon_size: int = Art.icon_size(stamp_art, 64, 36) if portrait.is_empty() else Art.icon_size(portrait, PORTRAIT_BOX, PORTRAIT_BOX)
	var padding := 12 if icon_size <= 36 else 4
	if not portrait.is_empty():
		padding = PORTRAIT_PADDING
	var stamp := UiKit.panel("panel", "border", padding)
	if icon_size > 36:
		# El marco dibujado de panel_panel pide 16 px de relleno y la cabecera
		# crecería; con tan poco relleno el icono lo taparía igual, así que va liso.
		var flat := StyleBoxFlat.new()
		flat.bg_color = Art.color("panel")
		flat.border_color = Art.color("border")
		flat.set_border_width_all(2)
		flat.anti_aliasing = false
		flat.set_content_margin_all(padding)
		stamp.add_theme_stylebox_override("panel", flat)
	stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamp.add_child(UiKit.icon(stamp_art, icon_size))
	header.add_child(stamp)
	var contact := UiKit.vbox(2)
	contact.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contact.add_child(UiKit.label(sender, 24 if compact else 28, "ink", true))
	if fields.has("sender_address"):
		contact.add_child(UiKit.label(fields.sender_address, 22 if compact else 25, "muted_ink", true))
	header.add_child(contact)
	var recipient := UiKit.label(Loc.text("MAIL_TO"), 22, "muted_ink")
	recipient.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	recipient.visible = not compact
	header.add_child(recipient)
	add_child(header)
	add_child(HSeparator.new())

	if fields.has("body"):
		var body_size := body_font_size if body_font_size > 0 else (22 if compact else 28)
		add_child(UiKit.label(Loc.text(fields.body), body_size, "ink", true))
	if request.type != "email" or fields.has("employee_id"):
		var shown: Array = []
		var has_widget := false
		for field_info in type_info.get("fields", []):
			var key := String(field_info.key)
			if fields.has(key) and (request.type != "email" or key not in ["sender_name", "sender_address", "subject", "body"]):
				shown.append(field_info)
				has_widget = has_widget or field_info.get("widget", "") != ""
		var attachment := UiKit.panel("document", "border", 16)
		var record := UiKit.vbox(8)
		attachment.add_child(record)
		add_child(attachment)
		record.add_child(UiKit.label(Loc.text("MAIL_ATTACHMENT"), 22, "accent"))
		# Con cuatro datos o más la ficha usa dos columnas para que los
		# adjuntos queden a la vista sin desplazar el panel.
		var rows: Container = record
		if shown.size() >= COMPACT_RECORD_FIELDS and not has_widget and not compact:
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 28)
			grid.add_theme_constant_override("v_separation", 8)
			record.add_child(grid)
			rows = grid
		for field_info in shown:
			var value := str(fields[String(field_info.key)])
			var row := UiKit.labeled_value(Loc.text(field_info.label), Loc.text(value), field_info.get("highlight", false), 1.0 if compact else 0.55)
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rows.add_child(row)
			if field_info.get("widget", "") == WIDGET_ENTROPY:
				rows.add_child(_entropy_meter(value))

	_add_documents(request.get("documents", []))

	for verification in request.get("verifications", []):
		add_child(_verification(verification))


## Los documentos de un solo dato (por ejemplo, un archivo adjunto) se listan
## juntos en una tarjeta compacta; los demás conservan su tarjeta propia.
func _add_documents(documents: Array) -> void:
	if documents.is_empty():
		return
	var frame := UiKit.panel("document", "border", 16)
	var box := UiKit.vbox(8)
	frame.add_child(box)
	box.add_child(UiKit.label(Loc.text("REQUEST_DOCUMENTS"), 22, "accent"))
	add_child(frame)
	for document in documents:
		var entries: Array = document.get("fields", [])
		if entries.size() == 1 and compact:
			# En la comparación el nombre ocupa todo el ancho para que la
			# extensión no se parta en dos líneas.
			box.add_child(UiKit.label(Loc.text(str(entries[0].get("value", ""))), 26, "accent", true))
		elif entries.size() == 1:
			box.add_child(UiKit.labeled_value(Loc.text(String(document.get("title", ""))), Loc.text(str(entries[0].get("value", ""))), true))
		else:
			add_child(_document(document))

## Medidor educativo: longitud y entropía estimada de la contraseña.
func _entropy_meter(password: String) -> Control:
	var info := PasswordTools.analyze(password)
	var bits: float = info["entropy_bits"]
	var box := UiKit.vbox(8)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = ENTROPY_METER_MAX
	bar.value = minf(bits, ENTROPY_METER_MAX)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 26)
	box.add_child(bar)
	var summary := {
		"length": info["length"],
		"bits": int(round(bits)),
		"strength": Loc.text(PasswordTools.strength_key(bits)),
	}
	box.add_child(UiKit.label(Loc.text("ENTROPY_LABEL", summary), 24, "text", true))
	box.add_child(UiKit.label(Loc.text("ENTROPY_NOTE"), 20, "text_dim", true))
	return box


## Documento adjunto: {"id", "title", "fields": [{"key", "label", "value"}]}.
func _document(document: Dictionary) -> Control:
	var frame := UiKit.panel("document", "border", 18)
	var box := UiKit.vbox(10)
	frame.add_child(box)
	box.add_child(UiKit.label(Loc.text(String(document.get("title", ""))), 26, "accent", true))
	for entry in document.get("fields", []):
		box.add_child(UiKit.labeled_value(Loc.text(String(entry.get("label", entry.get("key", "")))), Loc.text(str(entry.get("value", "")))))
	return frame


## Verificación: un botón que revela el resultado de una comprobación,
## por ejemplo devolver una llamada. {"id", "label", "result", "confirms"}.
func _verification(verification: Dictionary) -> Control:
	var box := UiKit.vbox(8)
	var action := UiKit.button(Loc.text(String(verification.get("label", ""))), Vector2(0, 68))
	var result := UiKit.label(Loc.text(String(verification.get("result", ""))), 26, "ink", true)
	result.visible = false
	action.pressed.connect(func() -> void:
		action.disabled = true
		result.visible = true)
	box.add_child(action)
	box.add_child(result)
	verification_buttons.append(action)
	return box
