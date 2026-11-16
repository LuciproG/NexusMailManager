extends Control
## Briefing del día: presenta el contexto y las reglas nuevas antes del turno.

signal start_requested
signal back_requested

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const GameSession := preload("res://scripts/core/game_session.gd")

var screen_id := "briefing"
var day_index := 0
var start_button: Button
var back_button: Button


func setup(index: int) -> void:
	day_index = index


func _ready() -> void:
	var day: Dictionary = GameData.data["days"][day_index]
	var args: Dictionary = GameData.text_args()
	var day_number := int(day.get("id", day_index + 1))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 260)
	for side in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 36)
	add_child(margin)

	var frame := UiKit.panel("panel", "border", 36)
	margin.add_child(frame)
	var box := UiKit.vbox(16)
	frame.add_child(box)

	box.add_child(UiKit.label(Loc.text("BRIEFING_HEADING", {"day": day_number}), 28, "text_dim"))
	box.add_child(UiKit.label(Loc.text(String(day.get("title", ""))), 56, "accent", true))

	var content := UiKit.vbox(14)
	box.add_child(UiKit.scroll(content))
	content.add_child(UiKit.label(Loc.text(String(day.get("briefing", "")), args), 30, "text", true))

	var new_rules: Array = day.get("new_rules", [])
	if not new_rules.is_empty():
		content.add_child(UiKit.label(Loc.text("BRIEFING_NEW_RULES"), 28, "warning"))
	for rule_id in new_rules:
		var rule: Dictionary = GameData.data["rules"].get(rule_id, {})
		var rule_frame := UiKit.panel("document", "border", 18)
		var rule_box := UiKit.vbox(8)
		rule_frame.add_child(rule_box)
		rule_box.add_child(UiKit.label(Loc.text(String(rule.get("title", ""))), 30, "accent", true))
		rule_box.add_child(UiKit.label(Loc.text(String(rule.get("text", "")), args), 26, "text", true))
		content.add_child(rule_frame)

	# Novedades que no son reglas: mecánicas o avisos del día ("notes" en el JSON).
	var notes: Array = day.get("notes", [])
	if not notes.is_empty():
		content.add_child(UiKit.label(Loc.text("BRIEFING_NOTES"), 28, "warning"))
	for note in notes:
		var note_frame := UiKit.panel("document", "border", 18)
		var note_box := UiKit.vbox(8)
		note_frame.add_child(note_box)
		note_box.add_child(UiKit.label(Loc.text(String(note.get("title", ""))), 30, "accent", true))
		note_box.add_child(UiKit.label(Loc.text(String(note.get("text", "")), args), 26, "text", true))
		content.add_child(note_frame)

	var previous_rules: int = GameSession.collect_active_rules(GameData.data, day_index).size() - new_rules.size()
	if previous_rules > 0:
		content.add_child(UiKit.label(Loc.text("BRIEFING_ACTIVE_RULES", {"count": previous_rules}), 24, "text_dim", true))

	var shift_info := {"count": day.get("requests", []).size()}
	content.add_child(UiKit.label(Loc.text("BRIEFING_SHIFT_INFO", shift_info), 24, "text_dim", true))

	var buttons := UiKit.hbox(20)
	box.add_child(buttons)
	back_button = UiKit.button(Loc.text("BRIEFING_BACK"), Vector2(280, 76))
	back_button.pressed.connect(func() -> void: back_requested.emit())
	buttons.add_child(back_button)
	buttons.add_child(UiKit.spacer())
	start_button = UiKit.button(Loc.text("BRIEFING_START"), Vector2(420, 76), 34)
	start_button.pressed.connect(func() -> void: start_requested.emit())
	buttons.add_child(start_button)
