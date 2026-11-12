extends Control
## Resumen del día: aciertos, errores, dinero, consecuencias y qué salió mal.

signal next_requested
signal retry_requested
signal menu_requested

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const MAX_MISTAKES_SHOWN := 6

var screen_id := "summary"
var summary: Dictionary = {}
var next_button: Button
var retry_button: Button
var menu_button: Button


func setup(day_summary: Dictionary) -> void:
	summary = day_summary


func _ready() -> void:
	var args: Dictionary = GameData.text_args()
	var game_over: bool = summary.get("game_over", false)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 260)
	for side in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 60)
	add_child(margin)

	var frame := UiKit.panel("panel", "block" if game_over else "border", 36)
	margin.add_child(frame)
	var box := UiKit.vbox(18)
	frame.add_child(box)

	var title_key := "SUMMARY_GAME_OVER_TITLE" if game_over else "SUMMARY_TITLE"
	box.add_child(UiKit.label(Loc.text(title_key, {"day": summary.get("day_id", 1)}), 56, "block" if game_over else "accent", true))
	var reason_key := "SUMMARY_REASON_%s" % String(summary.get("reason", "completed")).to_upper()
	box.add_child(UiKit.label(Loc.text(reason_key, args), 26, "text_dim", true))

	var content := UiKit.vbox(18)
	box.add_child(UiKit.scroll(content))

	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 48)
	stats.add_theme_constant_override("v_separation", 10)
	content.add_child(stats)
	_add_stat(stats, "SUMMARY_CORRECT", "%d / %d" % [summary.get("correct", 0), summary.get("total", 0)], "allow")
	_add_stat(stats, "SUMMARY_FALSE_BLOCKS", str(summary.get("false_blocks", 0)), "warning" if summary.get("false_blocks", 0) > 0 else "text")
	_add_stat(stats, "SUMMARY_INCIDENTS", str(summary.get("incidents", 0)), "block" if summary.get("incidents", 0) > 0 else "text")
	_add_stat(stats, "SUMMARY_GRAVE", str(summary.get("grave_breaches", 0)), "block" if summary.get("grave_breaches", 0) > 0 else "text")
	_add_stat(stats, "SUMMARY_UNATTENDED", str(summary.get("unattended", 0)), "text")
	_add_stat(stats, "SUMMARY_MONEY_DAY", Loc.text("SUMMARY_CREDITS", {"amount": summary.get("money_day", 0)}), "allow" if summary.get("money_day", 0) >= 0 else "block")
	_add_stat(stats, "SUMMARY_MONEY_TOTAL", Loc.text("SUMMARY_CREDITS", {"amount": summary.get("money_total", 0)}), "accent")

	var consequence_frame := UiKit.panel("document", "border", 18)
	consequence_frame.add_child(UiKit.label(Loc.text(String(summary.get("consequence", "")), args), 28, "text", true))
	content.add_child(consequence_frame)

	var mistakes: Array = summary.get("mistakes", [])
	if not mistakes.is_empty():
		content.add_child(UiKit.label(Loc.text("SUMMARY_MISTAKES"), 26, "warning"))
	for index in mini(mistakes.size(), MAX_MISTAKES_SHOWN):
		content.add_child(UiKit.label(_mistake_text(mistakes[index]), 22, "text", true))

	if not game_over and not summary.get("has_next_day", false):
		content.add_child(UiKit.label(Loc.text("SUMMARY_DEMO_END"), 28, "accent", true))

	var buttons := UiKit.hbox(20)
	box.add_child(buttons)
	menu_button = UiKit.button(Loc.text("SUMMARY_MENU"), Vector2(300, 76))
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	buttons.add_child(menu_button)
	retry_button = UiKit.button(Loc.text("SUMMARY_RETRY"), Vector2(300, 76))
	retry_button.pressed.connect(func() -> void: retry_requested.emit())
	buttons.add_child(retry_button)
	buttons.add_child(UiKit.spacer())
	if summary.get("has_next_day", false):
		next_button = UiKit.button(Loc.text("SUMMARY_NEXT_DAY", {"day": int(summary.get("day_id", 1)) + 1}), Vector2(420, 76), 34)
		next_button.pressed.connect(func() -> void: next_requested.emit())
		buttons.add_child(next_button)


func _add_stat(grid: GridContainer, caption_key: String, value: String, color_name: String) -> void:
	grid.add_child(UiKit.label(Loc.text(caption_key), 28, "text_dim"))
	grid.add_child(UiKit.label(value, 32, color_name))


## Explica un error del turno para que el jugador aprenda de él.
func _mistake_text(result: Dictionary) -> String:
	var request: Dictionary = result.get("request", {})
	var type_info: Dictionary = GameData.data.get("request_types", {}).get(request.get("type", ""), {})
	var subject := str(request.get("fields", {}).get(type_info.get("summary_field", ""), request.get("id", "")))
	var args := {
		"type": Loc.text(String(type_info.get("title", request.get("type", "")))),
		"subject": Loc.text(subject),
		"reason": "",
	}
	if result.get("kind", "") == "incident":
		var failures: Array = result.get("failures", [])
		if not failures.is_empty():
			args["reason"] = Loc.text(String(failures[0]["reason"]), failures[0]["args"])
		return Loc.text("MISTAKE_INCIDENT", args)
	return Loc.text("MISTAKE_FALSE_BLOCK", args)
