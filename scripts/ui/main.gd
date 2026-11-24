extends Control
## Raíz del juego: cambia entre el menú y el cliente de correo. Cada día empieza
## en el cliente con el correo urgente de instrucciones de José Bell.

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const GameSession := preload("res://scripts/core/game_session.gd")
const TitleScreen := preload("res://scripts/ui/title_screen.gd")
const ShiftScreen := preload("res://scripts/ui/shift_screen.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const SMOKE_TEST_FLAG := "--smoke-test"
const SMOKE_DRIVER := "res://tests/smoke_driver.gd"

var current_screen: Control
var money := 0
var session: RefCounted
## Menú de pausa abierto con Esc en el cliente de correo, o null.
var pause_menu: Control
var _ignore_double_release := false


## Esc abre y cierra la pausa en el cliente de correo. En el menú principal
## Esc ya cierra sus secciones (title_screen.gd).
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or not current_screen is ShiftScreen:
		return
	get_viewport().set_input_as_handled()
	if pause_menu != null:
		if pause_menu.settings_open:
			pause_menu.show_settings(false)
		else:
			close_pause()
	else:
		open_pause()


func open_pause() -> void:
	if pause_menu != null:
		return
	pause_menu = PauseMenu.new()
	pause_menu.resume_requested.connect(close_pause)
	pause_menu.menu_requested.connect(show_title)
	pause_menu.quit_requested.connect(func() -> void: get_tree().quit())
	add_child(pause_menu)


func close_pause() -> void:
	if pause_menu != null:
		pause_menu.queue_free()
		pause_menu = null


## El segundo clic de un doble clic no debe decidir otro correo ni activar
## los botones de una pantalla que acaba de sustituir a la anterior.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_ignore_double_release = event.double_click
			if _ignore_double_release:
				get_viewport().set_input_as_handled()
		elif _ignore_double_release:
			_ignore_double_release = false
			get_viewport().set_input_as_handled()


func _ready() -> void:
	theme = UiKit.build_theme()
	Settings.changed.connect(_apply_settings)
	var background := ColorRect.new()
	background.color = Art.color("background")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	show_title()
	# Prueba automática de la interfaz: godot --headless --path . -- --smoke-test
	if OS.get_cmdline_user_args().has(SMOKE_TEST_FLAG):
		add_child(load(SMOKE_DRIVER).new())
	if OS.get_cmdline_user_args().has("--settings-test"):
		add_child(load("res://tests/settings_driver.gd").new())


func _apply_settings() -> void:
	# Cambia la fuente heredada sin reconstruir el turno ni perder la selección.
	UiKit.apply_font(theme)


func _set_screen(screen: Control) -> void:
	close_pause()
	if current_screen != null:
		remove_child(current_screen)
		current_screen.queue_free()
	current_screen = screen
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_title() -> void:
	session = null
	money = int(GameData.data.get("config", {}).get("starting_money", 0))
	var screen := TitleScreen.new()
	screen.day_selected.connect(_on_day_selected)
	screen.quit_requested.connect(func() -> void: get_tree().quit())
	_set_screen(screen)


func _on_day_selected(day_index: int) -> void:
	money = int(GameData.data.get("config", {}).get("starting_money", 0))
	start_day(day_index)


## El turno no empieza hasta que el jugador lee las instrucciones y abre la
## bandeja (ShiftScreen llama a session.start()).
func start_day(day_index: int) -> void:
	session = GameSession.new(GameData.data, day_index, money)
	var screen := ShiftScreen.new()
	screen.setup(session)
	screen.next_requested.connect(_continue_shift)
	screen.retry_requested.connect(start_day.bind(day_index))
	screen.menu_requested.connect(show_title)
	_set_screen(screen)


func _continue_shift() -> void:
	if session != null and session.ended and session.summary.has_next_day:
		money = session.money
		start_day(session.day_index + 1)
