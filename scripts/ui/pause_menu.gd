extends Control
## Menú de pausa que abre Esc en el cliente de correo: Continuar, Configuración,
## Menú principal y Salir sobre la pantalla oscurecida. Usa el panel y los botones
## dibujados de siempre. Esc o Continuar lo cierran. El turno no tiene cuenta
## atrás, así que no hace falta detener nada.

signal resume_requested
signal menu_requested
signal quit_requested

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const MenuButtonFx := preload("res://scripts/ui/menu_button_fx.gd")
const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const BUTTON_SIZE := Vector2(380, 76)
const VEIL_ALPHA := 0.7

var continue_button: Button
var menu_button: Button
var quit_button: Button
var settings_button: Button
var back_button: Button
var settings_panel: Control
var settings_open := false
var _menu_frame: PanelContainer
var _settings_frame: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# El velo detiene los clics: con el menú abierto no se decide ningún correo.
	var veil := ColorRect.new()
	veil.color = Color(Art.color("background"), VEIL_ALPHA)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var frame := UiKit.panel("panel", "border", 36)
	_menu_frame = frame
	center.add_child(frame)
	var box := UiKit.vbox(16)
	frame.add_child(box)
	var title := UiKit.label(Loc.text("PAUSE_TITLE"), 40, "accent")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	continue_button = _button("PAUSE_CONTINUE", resume_requested)
	settings_button = UiKit.button(Loc.text("SETTINGS_TITLE"), BUTTON_SIZE, 30)
	settings_button.pressed.connect(func() -> void: show_settings(true))
	menu_button = _button("SUMMARY_MENU", menu_requested)
	quit_button = _button("TITLE_QUIT", quit_requested)
	for button in [continue_button, settings_button, menu_button, quit_button]:
		box.add_child(button)
	_settings_frame = UiKit.panel("panel", "border", 36)
	_settings_frame.custom_minimum_size = Vector2(1240, 820)
	center.add_child(_settings_frame)
	var settings_box := UiKit.vbox(16)
	_settings_frame.add_child(settings_box)
	settings_panel = SettingsPanel.new()
	settings_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings_box.add_child(settings_panel)
	back_button = UiKit.button(Loc.text("TITLE_BACK"), Vector2(220, 60), 24)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	back_button.pressed.connect(func() -> void: show_settings(false))
	settings_box.add_child(back_button)
	show_settings(false)


func show_settings(open: bool) -> void:
	settings_open = open
	_menu_frame.visible = not open
	_settings_frame.visible = open


func _button(key: String, request: Signal) -> Button:
	var button := UiKit.button(Loc.text(key), BUTTON_SIZE, 30)
	var fx := MenuButtonFx.new()
	button.add_child(fx)
	fx.setup(button, false)
	button.pressed.connect(func() -> void: request.emit())
	return button
