extends VBoxContainer
## Muestra una solicitud de forma genérica a partir de request_types.json:
## campos, documentos adjuntos, verificaciones y el medidor de entropía.

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const PasswordTools := preload("res://scripts/core/password_tools.gd")
const WIDGET_ENTROPY := "entropy"
const ENTROPY_METER_MAX := 120.0

var verification_buttons: Array = []


func _init() -> void:
	add_theme_constant_override("separation", 18)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func show_request(request: Dictionary, number: int, total: int) -> void:
	UiKit.clear(self)
	verification_buttons.clear()
	if request.is_empty():
		add_child(UiKit.label(Loc.text("QUEUE_EMPTY"), 30, "text_dim", true))
		return
	var type_info: Dictionary = GameData.data.get("request_types", {}).get(request.get("type", ""), {})
	var fields: Dictionary = request.get("fields", {})

	var header := UiKit.hbox(18)
	header.add_child(UiKit.icon(String(type_info.get("icon", "logo")), 72))
	var header_text := UiKit.vbox(2)
	header_text.add_child(UiKit.label(Loc.text(String(type_info.get("title", request.get("type", "")))), 40, "accent"))
	header_text.add_child(UiKit.label(Loc.text("REQUEST_COUNTER", {"position": number, "total": total}), 22, "text_dim"))
	header.add_child(header_text)
	add_child(header)
	add_child(HSeparator.new())

	for field_info in type_info.get("fields", []):
		var key := String(field_info.get("key", ""))
		if not fields.has(key):
			continue
		var value := str(fields[key])
		add_child(UiKit.labeled_value(Loc.text(String(field_info.get("label", key))), Loc.text(value), field_info.get("highlight", false)))
		if field_info.get("widget", "") == WIDGET_ENTROPY:
			add_child(_entropy_meter(value))

	var documents: Array = request.get("documents", [])
	if not documents.is_empty():
		add_child(UiKit.label(Loc.text("REQUEST_DOCUMENTS"), 24, "warning"))
	for document in documents:
		add_child(_document(document))

	for verification in request.get("verifications", []):
		add_child(_verification(verification))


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
	var result := UiKit.label(Loc.text(String(verification.get("result", ""))), 26, "warning", true)
	result.visible = false
	action.pressed.connect(func() -> void:
		action.disabled = true
		result.visible = true)
	box.add_child(action)
	box.add_child(result)
	verification_buttons.append(action)
	return box
