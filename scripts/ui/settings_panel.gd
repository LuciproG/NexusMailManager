extends VBoxContainer
## El mismo panel de preferencias en el menú principal y en la pausa.

const UiKit := preload("res://scripts/ui/ui_kit.gd")

var fullscreen_button: Button
var wide_button: Button
var tall_button: Button
var sans_button: Button
var _status: Label


func _ready() -> void:
	add_theme_constant_override("separation", 22)
	add_child(UiKit.label(Loc.text("SETTINGS_TITLE"), 44, "accent"))
	add_child(UiKit.label(Loc.text("SETTINGS_DISPLAY"), 28, "text_dim"))
	fullscreen_button = _toggle_row("SETTINGS_FULLSCREEN")
	fullscreen_button.toggled.connect(Settings.set_fullscreen)
	var row := _row("SETTINGS_ASPECT")
	var group := ButtonGroup.new()
	wide_button = _aspect_button("SETTINGS_ASPECT_WIDE", Settings.ASPECT_WIDE, group)
	tall_button = _aspect_button("SETTINGS_ASPECT_TALL", Settings.ASPECT_TALL, group)
	row.add_child(wide_button)
	row.add_child(tall_button)
	add_child(UiKit.label(Loc.text("SETTINGS_ASPECT_HINT"), 22, "text_dim", true))
	add_child(UiKit.label(Loc.text("SETTINGS_ACCESSIBILITY"), 28, "text_dim"))
	sans_button = _toggle_row("SETTINGS_SANS")
	sans_button.toggled.connect(Settings.set_use_sans)
	add_child(UiKit.label(Loc.text("SETTINGS_FONT_PREVIEW"), 28, "text", true))
	add_child(UiKit.spacer())
	_status = UiKit.label("", 22, "text_dim", true)
	add_child(_status)
	Settings.changed.connect(_refresh)
	_refresh()


func _row(key: String) -> HBoxContainer:
	var row := UiKit.hbox(16)
	var caption := UiKit.label(Loc.text(key), 26, "text", true)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(caption)
	add_child(row)
	return row


func _toggle_row(key: String) -> Button:
	var button := UiKit.button("", Vector2(300, 68), 26)
	button.toggle_mode = true
	_row(key).add_child(button)
	return button


func _aspect_button(key: String, value: String, group: ButtonGroup) -> Button:
	var button := UiKit.button(Loc.text(key), Vector2(142, 68), 26)
	button.toggle_mode = true
	button.button_group = group
	button.pressed.connect(func() -> void: Settings.set_aspect_ratio(value))
	return button


func _refresh() -> void:
	fullscreen_button.set_pressed_no_signal(Settings.fullscreen)
	fullscreen_button.text = Loc.text("SETTINGS_ON" if Settings.fullscreen else "SETTINGS_OFF")
	wide_button.set_pressed_no_signal(Settings.aspect_ratio == Settings.ASPECT_WIDE)
	tall_button.set_pressed_no_signal(Settings.aspect_ratio == Settings.ASPECT_TALL)
	sans_button.set_pressed_no_signal(Settings.use_sans)
	sans_button.text = Loc.text("SETTINGS_ON" if Settings.use_sans else "SETTINGS_OFF")
	_status.text = Loc.text("SETTINGS_SAVED" if Settings.save_error == OK else "SETTINGS_SAVE_ERROR")
