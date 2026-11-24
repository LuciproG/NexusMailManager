extends Control
## Menú principal sobre la ilustración del escritorio del analista (art/menu_scene.png),
## que ocupa toda la pantalla y se anima sin arte extra (menu_scene_motion.gd). Arriba,
## el logo con una línea de terminal que se escribe sola;
## abajo, la fila de opciones. Elegir día, Cómo jugar, Créditos y Configuración se abren en un panel central
## sobre la escena oscurecida. Sin ilustración se usa un fondo de cuadrícula.

signal day_selected(day_index: int)
signal quit_requested

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const MenuSceneMotion := preload("res://scripts/ui/menu_scene_motion.gd")
const MenuButtonFx := preload("res://scripts/ui/menu_button_fx.gd")
const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const SCENE_ART := "menu_scene"
const SCREEN_MARGIN := 40
## La cabecera empieza a la derecha de la planta de la ilustración para no taparla.
const HEADER_LEFT := 264
const MENU_BUTTON_SIZE := Vector2(250, 76)
## Entrada de la fila de opciones: cuánto suben, desfase entre botones y duración.
const ENTRANCE_RISE := 36.0
const ENTRANCE_STAGGER := 0.07
const ENTRANCE_TIME := 0.32
const SECTION_PANEL_SIZE := Vector2(1240, 820)
## Caracteres por segundo al escribir la línea de terminal y pausa entre líneas.
const TYPE_SPEED := 45.0
const LINE_PAUSE := 1.8
const CURSOR_BLINK := 0.5
const BOOT_LINES := ["TITLE_BOOT_1", "TITLE_BOOT_2", "TITLE_BOOT_3", "TITLE_BOOT_4"]
const HOW_TO_STEPS := ["TITLE_HOW_1", "TITLE_HOW_2", "TITLE_HOW_3", "TITLE_HOW_4", "TITLE_HOW_5"]
const CREDIT_LINES := [
	["TITLE_CREDITS_EVENT_CAPTION", "TITLE_CREDITS_EVENT"],
	["TITLE_CREDITS_ENGINE_CAPTION", "TITLE_CREDITS_ENGINE"],
	["TITLE_CREDITS_ART_CAPTION", "TITLE_CREDITS_ART"],
	["TITLE_CREDITS_SOUND_CAPTION", "TITLE_CREDITS_SOUND"],
	["TITLE_CREDITS_FONT_CAPTION", "TITLE_CREDITS_FONT"],
]

var screen_id := "title"
## Animación sobre la ilustración (null sin ilustración).
var scene_motion: Control
var play_button: Button
var choose_day_button: Button
var how_to_button: Button
var credits_button: Button
var settings_button: Button
var quit_button: Button
var back_button: Button
var day_buttons: Array = []
## Secciones del panel central: "days", "how_to", "credits" y "settings". "home" es la escena sin panel.
var sections := {}
var current_section := "home"

var _menu_group := ButtonGroup.new()
var _section_buttons := {}
var _menu_buttons: Array[Button] = []
var _overlay: Control
var _terminal: Label
var _boot_lines := PackedStringArray()
var _line_index := 0
var _typed := 0.0
var _pause := 0.0
var _blink := 0.0


func _ready() -> void:
	var args: Dictionary = GameData.text_args()
	for key in BOOT_LINES:
		_boot_lines.append("> " + Loc.text(key, args))
	_add_background()
	_add_header(args)
	_add_overlay(args)
	_add_menu_row()
	show_section("home")
	_play_entrance()


func _add_background() -> void:
	var texture := Art.find_texture(SCENE_ART)
	if texture == null:
		var backdrop := _Backdrop.new()
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(backdrop)
		return
	# 160x90 a 1920x1080 es exactamente x12: cada píxel del dibujo ocupa 12x12.
	var scene := TextureRect.new()
	scene.texture = texture
	scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scene)
	scene_motion = MenuSceneMotion.new()
	scene_motion.setup(texture)
	scene_motion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scene_motion)


## Logo, título y la línea de terminal, sobre una placa translúcida.
func _add_header(args: Dictionary) -> void:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _glass(0.72, 22))
	plate.position = Vector2(HEADER_LEFT, SCREEN_MARGIN)
	add_child(plate)
	var row := UiKit.hbox(22)
	plate.add_child(row)
	row.add_child(UiKit.icon("logo", Art.icon_size("logo", 96, 96)))
	var names := UiKit.vbox(4)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(names)
	names.add_child(_outlined(UiKit.label(Loc.text("GAME_TITLE"), 60, "accent")))
	names.add_child(_outlined(UiKit.label(Loc.text("TITLE_SUBTITLE", args), 22, "text_dim")))
	_terminal = _outlined(UiKit.label("", 24, "accent"))
	_terminal.custom_minimum_size = Vector2(980, 0)
	names.add_child(_terminal)

	var tag := _outlined(UiKit.label(Loc.text("TITLE_EVENT_TAG"), 20, "accent"))
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tag.position += Vector2(-SCREEN_MARGIN, SCREEN_MARGIN)
	add_child(tag)


## Fila de opciones centrada sobre el borde de la mesa.
func _add_menu_row() -> void:
	var row := UiKit.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -SCREEN_MARGIN
	row.offset_top = -SCREEN_MARGIN - MENU_BUTTON_SIZE.y
	add_child(row)
	play_button = _menu_button("TITLE_PLAY", true)
	play_button.pressed.connect(func() -> void: day_selected.emit(0))
	play_button.disabled = GameData.day_count() == 0
	row.add_child(play_button)
	choose_day_button = _section_button("TITLE_CHOOSE_DAY", "days")
	row.add_child(choose_day_button)
	how_to_button = _section_button("TITLE_HOW_TO", "how_to")
	row.add_child(how_to_button)
	credits_button = _section_button("TITLE_CREDITS", "credits")
	row.add_child(credits_button)
	settings_button = _section_button("SETTINGS_TITLE", "settings")
	settings_button.custom_minimum_size.x = 290
	row.add_child(settings_button)
	quit_button = _menu_button("TITLE_QUIT")
	quit_button.pressed.connect(func() -> void: quit_requested.emit())
	row.add_child(quit_button)


## "invite" hace latir el borde para que se note por dónde empezar.
func _menu_button(key: String, invite: bool = false) -> Button:
	var button := UiKit.button(Loc.text(key), MENU_BUTTON_SIZE, 30)
	var fx := MenuButtonFx.new()
	button.add_child(fx)
	fx.setup(button, invite)
	_menu_buttons.append(button)
	return button


## Los botones suben a su sitio y aparecen uno tras otro. Espera un cuadro para
## que la fila ya haya colocado los botones.
func _play_entrance() -> void:
	for button in _menu_buttons:
		button.modulate.a = 0.0
	await get_tree().process_frame
	if not is_inside_tree():
		return
	for index in _menu_buttons.size():
		var button := _menu_buttons[index]
		var resting_y := button.position.y
		button.position.y = resting_y + ENTRANCE_RISE
		var tween := button.create_tween().set_parallel()
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(button, "position:y", resting_y, ENTRANCE_TIME).set_delay(index * ENTRANCE_STAGGER)
		tween.tween_property(button, "modulate:a", 1.0, ENTRANCE_TIME).set_delay(index * ENTRANCE_STAGGER)


func _section_button(key: String, section: String) -> Button:
	var button := _menu_button(key)
	button.toggle_mode = true
	button.button_group = _menu_group
	button.pressed.connect(func() -> void: show_section(section))
	_section_buttons[section] = button
	return button


## Panel central de las secciones. El velo no captura clics: la fila de
## opciones queda encima y sigue disponible para cambiar de sección.
func _add_overlay(args: Dictionary) -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	var veil := ColorRect.new()
	veil.color = Color(Art.color("background"), 0.6)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -SCREEN_MARGIN - MENU_BUTTON_SIZE.y
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	var frame := UiKit.panel("panel", "border", 36)
	frame.custom_minimum_size = SECTION_PANEL_SIZE
	center.add_child(frame)
	var box := UiKit.vbox(16)
	frame.add_child(box)
	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(stack)
	sections["days"] = _build_days()
	sections["how_to"] = _build_how_to(args)
	sections["credits"] = _build_credits()
	sections["settings"] = SettingsPanel.new()
	for section in sections.values():
		section.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(section)
	var bottom := UiKit.hbox(12)
	box.add_child(bottom)
	bottom.add_child(UiKit.spacer())
	back_button = UiKit.button(Loc.text("TITLE_BACK"), Vector2(220, 60), 24)
	back_button.pressed.connect(func() -> void: show_section("home"))
	bottom.add_child(back_button)


func _build_days() -> Control:
	var box := UiKit.vbox(22)
	box.add_child(UiKit.label(Loc.text("TITLE_CHOOSE_DAY"), 44, "accent"))
	box.add_child(UiKit.label(Loc.text("TITLE_DAYS_HINT"), 24, "text_dim", true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	box.add_child(UiKit.scroll(grid))
	for index in GameData.day_count():
		var day: Dictionary = GameData.data["days"][index]
		var label_text := "%s\n%s" % [
			Loc.text("TITLE_DAY_BUTTON", {"day": int(day.get("id", index + 1))}),
			Loc.text(String(day.get("title", ""))),
		]
		var day_button := UiKit.button(label_text, Vector2(0, 112), 26)
		day_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		day_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		day_button.pressed.connect(func() -> void: day_selected.emit(index))
		grid.add_child(day_button)
		day_buttons.append(day_button)
	return box


func _build_how_to(args: Dictionary) -> Control:
	var box := UiKit.vbox(20)
	box.add_child(UiKit.label(Loc.text("TITLE_HOW_TO"), 44, "accent"))
	box.add_child(UiKit.label(Loc.text("GAME_TAGLINE", args), 27, "text_dim", true))
	for index in HOW_TO_STEPS.size():
		var row := UiKit.hbox(22)
		var number := UiKit.label(str(index + 1), 40, "warning")
		number.custom_minimum_size = Vector2(48, 0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(number)
		row.add_child(UiKit.label(Loc.text(HOW_TO_STEPS[index], args), 27, "text", true))
		box.add_child(row)
	return box


func _build_credits() -> Control:
	var box := UiKit.vbox(22)
	box.add_child(UiKit.label(Loc.text("TITLE_CREDITS"), 44, "accent"))
	box.add_child(UiKit.label(Loc.text("GAME_TITLE"), 32, "text"))
	for pair in CREDIT_LINES:
		var entry := UiKit.vbox(4)
		entry.add_child(UiKit.label(Loc.text(pair[0]), 21, "text_dim"))
		entry.add_child(UiKit.label(Loc.text(pair[1]), 27, "text", true))
		box.add_child(entry)
	box.add_child(UiKit.spacer())
	box.add_child(UiKit.label(Loc.text("GAME_DISCLAIMER"), 21, "text_dim", true))
	return box


func show_section(section: String) -> void:
	if section != "home" and not sections.has(section):
		return
	current_section = section
	_overlay.visible = section != "home"
	for key in sections:
		sections[key].visible = key == section
	if _section_buttons.has(section):
		_section_buttons[section].set_pressed_no_signal(true)
	else:
		for button in _section_buttons.values():
			button.set_pressed_no_signal(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and current_section != "home":
		show_section("home")
		get_viewport().set_input_as_handled()


## Escribe las líneas de arranque una tras otra, con pausa, y vuelve a empezar.
func _process(delta: float) -> void:
	if _terminal == null or _boot_lines.is_empty():
		return
	var line := _boot_lines[_line_index]
	if _typed < line.length():
		_typed = minf(_typed + delta * TYPE_SPEED, line.length())
	else:
		_pause += delta
		if _pause >= LINE_PAUSE:
			_pause = 0.0
			_typed = 0.0
			_line_index = (_line_index + 1) % _boot_lines.size()
			line = _boot_lines[_line_index]
	_blink = fmod(_blink + delta, CURSOR_BLINK * 2.0)
	_terminal.text = line.substr(0, int(_typed)) + ("_" if _blink < CURSOR_BLINK else " ")


## Fondo translúcido con borde para placas sobre la ilustración.
func _glass(alpha: float, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Art.color("background"), alpha)
	style.border_color = Art.color("border")
	style.set_border_width_all(2)
	style.set_content_margin_all(padding)
	return style


## Contorno oscuro para que el texto se lea sobre cualquier parte del dibujo.
func _outlined(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Art.color("background"))
	return label


## Fondo de reserva sin ilustración: cuadrícula tenue y una franja de barrido.
class _Backdrop extends Control:
	const CELL := 48
	const SWEEP_SPEED := 90.0
	const SWEEP_HEIGHT := 160.0
	var _sweep := 0.0

	func _process(delta: float) -> void:
		_sweep = fmod(_sweep + delta * SWEEP_SPEED, size.y + SWEEP_HEIGHT)
		queue_redraw()

	func _draw() -> void:
		var line := Art.color("border")
		line.a = 0.22
		for x in range(0, int(size.x) + 1, CELL):
			draw_line(Vector2(x, 0), Vector2(x, size.y), line, 1.0)
		for y in range(0, int(size.y) + 1, CELL):
			draw_line(Vector2(0, y), Vector2(size.x, y), line, 1.0)
		var glow := Art.color("accent")
		var top := _sweep - SWEEP_HEIGHT
		for step in 8:
			glow.a = 0.006 * (step + 1)
			var band_top := top + step * SWEEP_HEIGHT / 8.0
			draw_rect(Rect2(0, band_top, size.x, SWEEP_HEIGHT / 8.0), glow)
