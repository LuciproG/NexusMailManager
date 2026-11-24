extends RefCounted
## Utilidades para construir la interfaz por código con el tema de consola oscura.
## Todos los colores e imágenes salen del autoload Art (res://art/).


## Tema base aplicado a toda la interfaz.
static func build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 24
	apply_font(theme)

	theme.set_color("font_color", "Label", Art.color("text"))

	theme.set_stylebox("normal", "Button", _button_style("neutral", "normal", Art.box("panel_alt", "border", 2, 14)))
	theme.set_stylebox("hover", "Button", _button_style("neutral", "hover", Art.box("border", "accent", 2, 14)))
	theme.set_stylebox("pressed", "Button", _button_style("neutral", "pressed", Art.box("background", "accent", 2, 14)))
	theme.set_stylebox("disabled", "Button", _button_style("neutral", "disabled", Art.box("panel", "border", 2, 14)))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", Art.color("text"))
	theme.set_color("font_hover_color", "Button", Art.color("text"))
	theme.set_color("font_pressed_color", "Button", Art.color("accent"))
	theme.set_color("font_disabled_color", "Button", Art.color("text_dim"))
	theme.set_font_size("font_size", "Button", 26)

	theme.set_stylebox("panel", "PanelContainer", Art.box("panel", "border", 2, 20))

	theme.set_stylebox("panel", "TabContainer", Art.box("panel", "border", 2, 16))
	theme.set_stylebox("tab_selected", "TabContainer", Art.box("panel", "accent", 2, 14))
	theme.set_stylebox("tab_unselected", "TabContainer", Art.box("background", "border", 2, 14))
	theme.set_stylebox("tab_hovered", "TabContainer", Art.box("panel_alt", "border", 2, 14))
	theme.set_stylebox("tab_focus", "TabContainer", StyleBoxEmpty.new())
	theme.set_color("font_selected_color", "TabContainer", Art.color("accent"))
	theme.set_color("font_unselected_color", "TabContainer", Art.color("text_dim"))
	theme.set_color("font_hovered_color", "TabContainer", Art.color("text"))
	theme.set_font_size("font_size", "TabContainer", 24)

	theme.set_stylebox("background", "ProgressBar", Art.box("background", "border", 2, 0))
	theme.set_stylebox("fill", "ProgressBar", Art.box("accent", "", 0, 0))

	theme.set_stylebox("panel", "ItemList", Art.box("document", "border", 2, 8))
	theme.set_stylebox("selected", "ItemList", Art.box("border", "", 0, 4))
	theme.set_stylebox("selected_focus", "ItemList", Art.box("border", "", 0, 4))
	theme.set_stylebox("hovered", "ItemList", Art.box("panel_alt", "", 0, 4))
	theme.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	theme.set_color("font_color", "ItemList", Art.color("text"))
	theme.set_color("font_selected_color", "ItemList", Art.color("accent"))
	theme.set_color("font_hovered_color", "ItemList", Art.color("text"))
	theme.set_font_size("font_size", "ItemList", 24)
	theme.set_constant("v_separation", "ItemList", 10)
	return theme


## La fuente sans integrada en Godot también está disponible al exportar.
static func interface_font() -> Font:
	if Settings.use_sans:
		return ThemeDB.fallback_font
	var pixel_font := Art.font()
	return pixel_font if pixel_font != null else ThemeDB.fallback_font


static func apply_font(theme: Theme) -> void:
	theme.default_font = interface_font()
	# La sans tiene más espacio vertical propio; evita sumarle el de la pixelada.
	theme.set_constant("line_spacing", "Label", -2 if Settings.use_sans else 3)


## Pieza dibujada del botón si existe; si no, el estilo plano de siempre.
static func _button_style(button_kind: String, state: String, fallback: StyleBox, padding: int = 14) -> StyleBox:
	var drawn: StyleBox = Art.button_box(button_kind, state, padding)
	return drawn if drawn != null else fallback


## Etiqueta de texto. Con wrap, el texto se ajusta al ancho disponible.
static func label(text: String, size: int = 24, color_name: String = "text", wrap: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", Art.color(color_name))
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func button(text: String, min_size: Vector2 = Vector2(0, 64), font_size: int = 26) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = min_size
	node.add_theme_font_size_override("font_size", font_size)
	node.focus_mode = Control.FOCUS_NONE
	# Las piezas pixel art se ven nítidas solo sin filtrado.
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return node


## Botón grande de decisión con color propio (por ejemplo "allow" o "block").
static func decision_button(text: String, color_name: String) -> Button:
	var node := button(text, Vector2(0, 104), 40)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_theme_stylebox_override("normal", _button_style(color_name, "normal", Art.box(color_name + "_dark", color_name, 3, 16), 16))
	node.add_theme_stylebox_override("hover", _button_style(color_name, "hover", Art.box(color_name, color_name, 3, 16), 16))
	node.add_theme_stylebox_override("pressed", _button_style(color_name, "pressed", Art.box(color_name + "_dark", "text", 3, 16), 16))
	node.add_theme_stylebox_override("disabled", _button_style(color_name, "disabled", Art.box("panel", "border", 3, 16), 16))
	node.add_theme_color_override("font_color", Art.color("text"))
	node.add_theme_color_override("font_hover_color", Art.color("background"))
	node.add_theme_color_override("font_pressed_color", Art.color("text"))
	return node


static func panel(background: String = "panel", border: String = "border", padding: int = 20) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", Art.box(background, border, 2, padding))
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return node


static func vbox(separation: int = 12) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


static func hbox(separation: int = 12) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


static func icon(art_name: String, size: int = 56) -> TextureRect:
	var node := TextureRect.new()
	node.texture = Art.texture(art_name)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.custom_minimum_size = Vector2(size, size)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return node


static func spacer() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Contenedor con desplazamiento vertical para contenido largo.
static func scroll(content: Control) -> ScrollContainer:
	var node := ScrollContainer.new()
	node.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_child(content)
	return node


## Fila de evidencia: la etiqueta y el valor se ajustan dentro de la ficha.
static func labeled_value(caption: String, value: String, highlight: bool = false, caption_ratio: float = 0.55) -> HBoxContainer:
	var row := hbox(18)
	var label_node := label(caption, 22, "text_dim", true)
	label_node.size_flags_stretch_ratio = caption_ratio
	row.add_child(label_node)
	row.add_child(label(value, 27, "accent" if highlight else "text", true))
	return row


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
