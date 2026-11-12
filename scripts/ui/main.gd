extends Control
## Raíz del juego: cambia entre menú, briefing, turno y resumen.

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const GameSession := preload("res://scripts/core/game_session.gd")
const TitleScreen := preload("res://scripts/ui/title_screen.gd")
const BriefingScreen := preload("res://scripts/ui/briefing_screen.gd")
const ShiftScreen := preload("res://scripts/ui/shift_screen.gd")
const SummaryScreen := preload("res://scripts/ui/summary_screen.gd")
const SMOKE_TEST_FLAG := "--smoke-test"
const SMOKE_DRIVER := "res://tests/smoke_driver.gd"

var current_screen: Control
var money := 0
var session: RefCounted


func _ready() -> void:
	theme = UiKit.build_theme()
	var background := ColorRect.new()
	background.color = Art.color("background")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	show_title()
	# Prueba automática de la interfaz: godot --headless --path . -- --smoke-test
	if OS.get_cmdline_user_args().has(SMOKE_TEST_FLAG):
		add_child(load(SMOKE_DRIVER).new())


func _set_screen(screen: Control) -> void:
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
	show_briefing(day_index)


func show_briefing(day_index: int) -> void:
	session = null
	var screen := BriefingScreen.new()
	screen.setup(day_index)
	screen.start_requested.connect(start_shift.bind(day_index))
	screen.back_requested.connect(show_title)
	_set_screen(screen)


func start_shift(day_index: int) -> void:
	session = GameSession.new(GameData.data, day_index, money)
	# Diferido para no destruir la pantalla del turno mientras emite la señal.
	session.finished.connect(_on_shift_finished, CONNECT_DEFERRED)
	var screen := ShiftScreen.new()
	screen.setup(session)
	_set_screen(screen)
	session.start()


func _on_shift_finished(summary: Dictionary) -> void:
	var start_money: int = summary["money_total"] - summary["money_day"]
	var day_index: int = summary["day_index"]
	var screen := SummaryScreen.new()
	screen.setup(summary)
	screen.next_requested.connect(func() -> void:
		money = summary["money_total"]
		show_briefing(day_index + 1))
	screen.retry_requested.connect(func() -> void:
		money = start_money
		show_briefing(day_index))
	screen.menu_requested.connect(show_title)
	_set_screen(screen)
