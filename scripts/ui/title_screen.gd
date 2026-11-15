extends Control
## Menú principal: empezar desde el Día 1 o elegir un día.

signal day_selected(day_index: int)
signal quit_requested

const UiKit := preload("res://scripts/ui/ui_kit.gd")

var screen_id := "title"
var play_button: Button
var day_buttons: Array = []


func _ready() -> void:
	var args: Dictionary = GameData.text_args()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := UiKit.vbox(28)
	box.custom_minimum_size = Vector2(1100, 0)
	center.add_child(box)

	var logo := UiKit.icon("logo", 160)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(logo)

	var title := UiKit.label(Loc.text("GAME_TITLE"), 76, "accent")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var tagline := UiKit.label(Loc.text("GAME_TAGLINE", args), 30, "text", true)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tagline)

	play_button = UiKit.button(Loc.text("TITLE_PLAY"), Vector2(520, 88), 34)
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.pressed.connect(func() -> void: day_selected.emit(0))
	play_button.disabled = GameData.day_count() == 0
	box.add_child(play_button)

	var choose := UiKit.label(Loc.text("TITLE_CHOOSE_DAY"), 24, "text_dim")
	choose.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(choose)

	var days := UiKit.hbox(16)
	days.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(days)
	for index in GameData.day_count():
		var day: Dictionary = GameData.data["days"][index]
		var day_button := UiKit.button(Loc.text("TITLE_DAY_BUTTON", {"day": int(day.get("id", index + 1))}), Vector2(160, 64))
		day_button.pressed.connect(func() -> void: day_selected.emit(index))
		days.add_child(day_button)
		day_buttons.append(day_button)

	var quit_button := UiKit.button(Loc.text("TITLE_QUIT"), Vector2(240, 64))
	quit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_button.pressed.connect(func() -> void: quit_requested.emit())
	box.add_child(quit_button)

	var disclaimer := UiKit.label(Loc.text("GAME_DISCLAIMER"), 20, "text_dim", true)
	disclaimer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(disclaimer)
