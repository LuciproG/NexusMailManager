extends Control
## Pantalla del turno: cola de solicitudes, material de consulta,
## reloj y botones PERMITIR / BLOQUEAR.

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const TimeTools := preload("res://scripts/core/time_tools.gd")
const RequestView := preload("res://scripts/ui/request_view.gd")
const ReferencePanel := preload("res://scripts/ui/reference_panel.gd")
const LOW_TIME_SECONDS := 30.0

var screen_id := "shift"
var session: RefCounted
var allow_button: Button
var block_button: Button
var request_view: VBoxContainer
var reference_panel: TabContainer

var _request_scroll: ScrollContainer
var _feedback_frame: PanelContainer
var _feedback_label: Label
var _queue_label: Label
var _breaches_label: Label
var _money_label: Label
var _time_label: Label
var _time_bar: ProgressBar


func setup(game_session: RefCounted) -> void:
	session = game_session


func _ready() -> void:
	_build()
	session.request_changed.connect(_on_request_changed)
	session.decision_resolved.connect(_on_decision_resolved)
	_refresh_status()
	_set_feedback(Loc.text("FEEDBACK_READY"), "border", "text_dim")


func _process(delta: float) -> void:
	if session == null or not session.running:
		return
	session.tick(delta)
	_refresh_clock()


func _build() -> void:
	var day_number := int(session.day.get("id", session.day_index + 1))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 24)
	add_child(margin)
	var root := UiKit.vbox(16)
	margin.add_child(root)

	# Barra superior con el estado del turno.
	var top_frame := UiKit.panel("panel", "border", 14)
	var top := UiKit.hbox(28)
	top_frame.add_child(top)
	root.add_child(top_frame)
	top.add_child(UiKit.icon("logo", 52))
	top.add_child(UiKit.label(String(GameData.data.get("company", {}).get("name", "")), 30, "accent"))
	top.add_child(UiKit.label(Loc.text("HUD_DAY", {"day": day_number}), 28))
	top.add_child(UiKit.spacer())
	_queue_label = UiKit.label("", 26)
	top.add_child(_queue_label)
	_breaches_label = UiKit.label("", 26)
	top.add_child(_breaches_label)
	_money_label = UiKit.label("", 26)
	top.add_child(_money_label)
	_time_label = UiKit.label("", 30, "accent")
	_time_label.custom_minimum_size = Vector2(190, 0)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_time_label)
	_time_bar = ProgressBar.new()
	_time_bar.show_percentage = false
	_time_bar.custom_minimum_size = Vector2(240, 22)
	_time_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_time_bar.max_value = session.time_total
	top.add_child(_time_bar)

	var columns := UiKit.hbox(16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)

	# Columna izquierda: la solicitud y la decisión.
	var left := UiKit.vbox(16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.35
	columns.add_child(left)

	var request_frame := UiKit.panel("panel", "border", 28)
	request_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(request_frame)
	request_view = RequestView.new()
	_request_scroll = UiKit.scroll(request_view)
	request_frame.add_child(_request_scroll)

	_feedback_frame = UiKit.panel("document", "border", 16)
	_feedback_frame.custom_minimum_size = Vector2(0, 112)
	_feedback_label = UiKit.label("", 24, "text", true)
	_feedback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_feedback_frame.add_child(_feedback_label)
	left.add_child(_feedback_frame)

	var decisions := UiKit.hbox(16)
	left.add_child(decisions)
	allow_button = UiKit.decision_button(Loc.text("BUTTON_ALLOW"), "allow")
	allow_button.pressed.connect(func() -> void: session.decide(true))
	decisions.add_child(allow_button)
	block_button = UiKit.decision_button(Loc.text("BUTTON_BLOCK"), "block")
	block_button.pressed.connect(func() -> void: session.decide(false))
	decisions.add_child(block_button)

	# Columna derecha: reglamento, directorio y referencias.
	reference_panel = ReferencePanel.new()
	reference_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reference_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(reference_panel)
	reference_panel.setup(session.active_rules, day_number)


func _on_request_changed(request: Dictionary) -> void:
	request_view.show_request(request, session.position + 1, session.queue.size())
	_request_scroll.scroll_vertical = 0
	_refresh_status()


func _on_decision_resolved(result: Dictionary) -> void:
	var amount: int = absi(int(result["money_delta"]))
	var reason := ""
	if not result["failures"].is_empty():
		var failure: Dictionary = result["failures"][0]
		reason = Loc.text(String(failure["reason"]), failure["args"])
	match String(result["kind"]):
		"correct":
			if result["allowed"]:
				_set_feedback(Loc.text("FEEDBACK_CORRECT_ALLOW", {"amount": amount}), "allow", "text")
			else:
				_set_feedback(Loc.text("FEEDBACK_CORRECT_BLOCK", {"amount": amount, "reason": reason}), "allow", "text")
		"false_block":
			_set_feedback(Loc.text("FEEDBACK_FALSE_BLOCK", {"amount": amount}), "warning", "warning")
		"incident":
			var key := "FEEDBACK_INCIDENT_GRAVE" if result["grave"] else "FEEDBACK_INCIDENT"
			_set_feedback(Loc.text(key, {"amount": amount, "reason": reason}), "block", "block")
	_refresh_status()


func _set_feedback(text: String, border: String, text_color: String) -> void:
	_feedback_label.text = text
	_feedback_label.add_theme_color_override("font_color", Art.color(text_color))
	_feedback_frame.add_theme_stylebox_override("panel", Art.box("document", border, 2, 10, 16))


func _refresh_status() -> void:
	_queue_label.text = Loc.text("HUD_QUEUE", {"count": session.remaining()})
	_breaches_label.text = Loc.text("HUD_BREACHES", {"count": session.grave_breaches, "limit": session.grave_limit()})
	_breaches_label.add_theme_color_override("font_color", Art.color("block" if session.grave_breaches > 0 else "text"))
	_money_label.text = Loc.text("HUD_MONEY", {"money": session.money})
	_refresh_clock()


func _refresh_clock() -> void:
	_time_label.text = Loc.text("HUD_TIME", {"time": TimeTools.format_clock(session.time_left)})
	_time_label.add_theme_color_override("font_color", Art.color("block" if session.time_left <= LOW_TIME_SECONDS else "accent"))
	_time_bar.value = session.time_left
