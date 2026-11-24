extends Control
## El turno y el correo de cierre comparten la bandeja y el panel de lectura.

signal next_requested
signal retry_requested
signal menu_requested

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const RequestView := preload("res://scripts/ui/request_view.gd")
const ReferencePanel := preload("res://scripts/ui/reference_panel.gd")
const DecisionStamp := preload("res://scripts/ui/decision_stamp.gd")
## Variación del tono del sello para que no suene siempre igual.
const STAMP_PITCH := Vector2(0.92, 1.08)
## Hueco de los iconos dibujados en la barra lateral: 64 px muestra al doble
## un dibujo de 32 px de ancho y a cuatro veces uno de 16.
const NAV_PIXEL_ICON_BOX := 64
const NAV_ICONS := ["icon_email", "icon_rules", "icon_directory"]
## Ancho de la barra lateral cuando lleva iconos dibujados (antes 286 px).
const COMPACT_RAIL_WIDTH := 180
## Proporción del ancho que ocupa el directorio junto al panel de lectura.
const DIRECTORY_RATIO := 0.55
## Tamaño del cuerpo de la carta de José Bell, para que quepa sin desplazar.
const LETTER_BODY_SIZE := 25
## Las instrucciones del día traen reglas completas: cuerpo algo menor para leerlas sin desplazar.
const BRIEFING_BODY_SIZE := 23

## Índices de las filas especiales de la lista: la carta de cierre y el
## correo urgente de instrucciones con el que empieza cada día.
const ROW_LETTER := -1
const ROW_BRIEFING := -2

## "briefing" mientras se lee el correo urgente de José Bell; "shift" con la
## bandeja abierta; "summary" al cerrar el turno.
var screen_id := "briefing"
var session: RefCounted
var summary: Dictionary = {}
var allow_button: Button
var block_button: Button
var resume_button: Button
## Abre la bandeja tras leer las instrucciones del día.
var start_button: Button
var briefing_back_button: Button
var postpone_button: Button
var compare_button: Button
var compare_view: VBoxContainer
var next_button: Button
var retry_button: Button
var menu_button: Button
var request_view: VBoxContainer
var reference_panel: TabContainer
var nav_buttons: Array[Button] = []
var message_buttons: Array[Button] = []

var directory_open := false

var _mail_columns: HBoxContainer
var _list_frame: PanelContainer
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _reader_scroll: ScrollContainer
var _actions: HBoxContainer
var _status: Label
var _shift_state: Label
var _selected := 0
var _comparing := false
var _compare_scroll: ScrollContainer
var _bell: Dictionary = {}
var _briefing: Dictionary = {}
## Generador propio: el tono del sello no altera el azar del juego.
var _sound_rng := RandomNumberGenerator.new()
var _active_stamp: Control


func setup(game_session: RefCounted) -> void:
	session = game_session


func _ready() -> void:
	var root := UiKit.vbox(0)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var bar := UiKit.panel("panel", "border", 20)
	root.add_child(bar)
	var top := UiKit.hbox(22)
	bar.add_child(top)
	top.add_child(UiKit.icon("logo", Art.icon_size("logo", 52, 52)))
	top.add_child(UiKit.label(GameData.data.company.name, 32, "accent"))
	top.add_child(VSeparator.new())
	top.add_child(UiKit.label(Loc.text("MAIL_APP"), 26))
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.label(Loc.text("HUD_DAY", {"day": int(session.day.id)}), 26))
	_shift_state = UiKit.label("", 28, "accent")
	top.add_child(_shift_state)
	_refresh_shift_state()

	var workspace := UiKit.hbox(0)
	workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(workspace)
	var compact_rail := _nav_icons_drawn()
	var rail := UiKit.panel("document", "border", 14 if compact_rail else 18)
	# Con iconos dibujados la barra es estrecha (icono encima, texto debajo)
	# para dejar más ancho al correo.
	rail.custom_minimum_size.x = COMPACT_RAIL_WIDTH if compact_rail else 286
	workspace.add_child(rail)
	var nav := UiKit.vbox(12)
	rail.add_child(nav)
	reference_panel = ReferencePanel.new()
	reference_panel.tabs_visible = false
	reference_panel.setup(session.active_rules, session.day.id)
	_add_nav(nav, Loc.text("MAIL_INBOX"), "icon_email")
	for tab in reference_panel.get_tab_count():
		var icon_name := "icon_directory" if tab == 1 else "icon_rules"
		_add_nav(nav, reference_panel.get_tab_title(tab), icon_name)
	nav.add_child(UiKit.spacer())
	nav.add_child(HSeparator.new())
	nav.add_child(UiKit.label(Loc.text("MAIL_ACCOUNT"), 18 if compact_rail else 22, "text", compact_rail))
	nav.add_child(UiKit.label(GameData.data.company.domain, 17 if compact_rail else 21, "accent", compact_rail))

	_mail_columns = UiKit.hbox(0)
	_mail_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace.add_child(_mail_columns)
	_list_frame = UiKit.panel("panel", "border", 16)
	_list_frame.custom_minimum_size.x = 440
	_mail_columns.add_child(_list_frame)
	var list_box := UiKit.vbox(14)
	_list_frame.add_child(list_box)
	list_box.add_child(UiKit.label(Loc.text("MAIL_DAY_FOLDER", {"day": int(session.day.id)}), 26, "accent"))
	_list = UiKit.vbox(6)
	_list_scroll = UiKit.scroll(_list)
	list_box.add_child(_list_scroll)

	var paper := UiKit.panel("paper", "paper_line", 42)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mail_columns.add_child(paper)
	var reader := UiKit.vbox(18)
	paper.add_child(reader)
	var panes := UiKit.hbox(24)
	panes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reader.add_child(panes)
	request_view = RequestView.new()
	_reader_scroll = UiKit.scroll(request_view)
	panes.add_child(_reader_scroll)
	# Segundo panel para comparar el correo en turno con otro de la lista.
	compare_view = RequestView.new()
	compare_view.compact = true
	_compare_scroll = UiKit.scroll(compare_view)
	_compare_scroll.visible = false
	panes.add_child(_compare_scroll)
	reader.add_child(HSeparator.new())
	_status = UiKit.label("", 23, "muted_ink", true)
	reader.add_child(_status)
	_actions = UiKit.hbox(12)
	reader.add_child(_actions)
	allow_button = UiKit.decision_button(Loc.text("BUTTON_ALLOW"), "allow")
	block_button = UiKit.decision_button(Loc.text("BUTTON_BLOCK"), "block")
	allow_button.pressed.connect(_decide.bind(true))
	block_button.pressed.connect(_decide.bind(false))
	_actions.add_child(allow_button)
	_actions.add_child(block_button)
	postpone_button = UiKit.button("", Vector2(250, 104), 24)
	postpone_button.pressed.connect(_postpone)
	_actions.add_child(postpone_button)
	compare_button = UiKit.button(Loc.text("BUTTON_COMPARE"), Vector2(230, 104), 24)
	compare_button.pressed.connect(_toggle_compare)
	_actions.add_child(compare_button)
	resume_button = UiKit.button(Loc.text("MAIL_RETURN"))
	resume_button.pressed.connect(_open_current)
	_actions.add_child(resume_button)
	briefing_back_button = UiKit.button(Loc.text("BRIEFING_BACK"), Vector2(280, 104), 24)
	briefing_back_button.pressed.connect(func() -> void: menu_requested.emit())
	_actions.add_child(briefing_back_button)
	start_button = UiKit.decision_button(Loc.text("MAIL_BRIEFING_START"), "allow")
	start_button.pressed.connect(_begin_shift)
	_actions.add_child(start_button)
	reference_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reference_panel.directory_close_button.pressed.connect(close_directory)
	workspace.add_child(reference_panel)
	_open_folder(0)
	session.request_changed.connect(_on_request_changed)
	session.finished.connect(_on_finished)
	session.mail_arrived.connect(_on_mail_arrived)
	_briefing = _build_briefing()
	if session.running or session.ended:
		_open_current()
	else:
		_refresh_list()
		_show_message(ROW_BRIEFING)


## Correo urgente de José Bell con las instrucciones del día: el texto del
## día, las reglas nuevas, las novedades y lo que se juega en el turno.
func _build_briefing() -> Dictionary:
	var day: Dictionary = session.day
	var args: Dictionary = GameData.text_args()
	var paragraphs := PackedStringArray([Loc.text(String(day.get("briefing", "")), args)])
	var new_rules: Array = day.get("new_rules", [])
	for rule_id in new_rules:
		var rule: Dictionary = GameData.data["rules"].get(rule_id, {})
		paragraphs.append(Loc.text("MAIL_BRIEFING_RULE", {
			"title": Loc.text(String(rule.get("title", ""))),
			"text": Loc.text(String(rule.get("text", "")), args)}))
	for note in day.get("notes", []):
		paragraphs.append(Loc.text("MAIL_BRIEFING_NOTE", {
			"title": Loc.text(String(note.get("title", ""))),
			"text": Loc.text(String(note.get("text", "")), args)}))
	var previous_rules: int = session.active_rules.size() - new_rules.size()
	if previous_rules > 0:
		paragraphs.append(Loc.text("MAIL_BRIEFING_ACTIVE", {"count": previous_rules}))
	paragraphs.append(Loc.text("MAIL_BRIEFING_SHIFT", {"count": session.queue.size(), "limit": session.error_limit()}))
	var boss: Dictionary = GameData.data.employees[GameData.data.company.supervisor_id]
	var subject := Loc.text("MAIL_BRIEFING_SUBJECT", {"day": int(day.id), "title": Loc.text(String(day.get("title", "")))})
	return {"type": "email", "fields": {"subject": subject, "body": "\n\n".join(paragraphs),
		"sender_name": boss.name, "sender_address": boss.email}}


## Abre la bandeja: empieza el turno con la primera solicitud de la cola.
func _begin_shift() -> void:
	if session.running or session.ended:
		return
	screen_id = "shift"
	_status.text = Loc.text("MAIL_QUEUE_OPENED", {"count": session.queue.size()})
	session.start()


## Fila de la lista para un índice de la cola (o ROW_LETTER / ROW_BRIEFING).
func message_row(index: int) -> Button:
	for row in message_buttons:
		if row.get_meta("index") == index:
			return row
	return null


func _add_nav(nav: VBoxContainer, caption: String, icon_name: String) -> void:
	var button := UiKit.button(caption, Vector2(0, 68), 23)
	button.icon = Art.icon_texture(icon_name)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var icon_size: int = Art.icon_size(icon_name, NAV_PIXEL_ICON_BOX, 30)
	button.add_theme_constant_override("icon_max_width", icon_size)
	button.add_theme_constant_override("h_separation", 12)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Con iconos dibujados, el icono va encima del texto: así se muestra al
	# doble (64 px) sin ensanchar la barra lateral ni estrechar el correo.
	if _nav_icons_drawn():
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("h_separation", 6)
		button.add_theme_font_size_override("font_size", 19)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = NAV_PIXEL_ICON_BOX + 80
	button.pressed.connect(_open_folder.bind(nav_buttons.size()))
	nav_buttons.append(button)
	nav.add_child(button)


## Si algún icono de la barra lateral está dibujado, todos los botones usan
## la disposición con el icono encima, para que la barra se vea uniforme.
func _nav_icons_drawn() -> bool:
	for icon_name in NAV_ICONS:
		if Art.icon_size(icon_name, NAV_PIXEL_ICON_BOX, 0) > 0:
			return true
	return false


## 0 es la bandeja; los demás índices son pestañas del material de consulta.
## El directorio no reemplaza la bandeja: se abre como panel lateral en el
## lugar de la lista de mensajes, con el correo (o los dos comparados) a la
## vista. Pulsar de nuevo el directorio, la bandeja o "Cerrar" lo cierra sin
## tocar el correo seleccionado ni la cola.
func _open_folder(index: int) -> void:
	var directory_nav := ReferencePanel.TAB_DIRECTORY_INDEX + 1
	if index == directory_nav:
		directory_open = not (directory_open and _mail_columns.visible)
	else:
		directory_open = false
	var full_reference := index > 0 and index != directory_nav
	_mail_columns.visible = not full_reference
	_list_frame.visible = not directory_open
	reference_panel.visible = full_reference or directory_open
	reference_panel.directory_close_button.visible = directory_open
	# Junto al correo, el directorio comparte el ancho con el panel de lectura
	# (proporción DIRECTORY_RATIO) sin quitarle el mínimo que necesitan sus botones.
	reference_panel.size_flags_stretch_ratio = DIRECTORY_RATIO if directory_open else 1.0
	if directory_open:
		reference_panel.current_tab = ReferencePanel.TAB_DIRECTORY_INDEX
	elif full_reference:
		reference_panel.current_tab = index - 1
	for i in nav_buttons.size():
		var active := i == index if not directory_open else (i == 0 or i == directory_nav)
		nav_buttons[i].add_theme_stylebox_override("normal", Art.box("panel_alt" if active else "document", "accent" if active else "border", 2, 12))


func close_directory() -> void:
	if directory_open:
		_open_folder(ReferencePanel.TAB_DIRECTORY_INDEX + 1)


func _refresh_shift_state() -> void:
	if session.ended:
		_shift_state.text = Loc.text("MAIL_CLOSED")
	else:
		_shift_state.text = ""


func _decide(allow: bool) -> void:
	if session.running and _selected == session.position:
		_status.text = Loc.text("MAIL_RECEIPT")
		_stamp(allow)
		session.decide(allow)


## Sello y sonido sobre una foto del correo decidido (ver decision_stamp.gd).
func _stamp(allow: bool) -> void:
	var area := (_reader_scroll.get_parent() as Control).get_global_rect()
	# Con decisiones rápidas, la pantalla todavía muestra el sello anterior:
	# se quita y el nuevo cae sin foto, directamente sobre el correo siguiente.
	var snapshot: Texture2D = null
	if is_instance_valid(_active_stamp):
		_active_stamp.queue_free()
	else:
		snapshot = _capture(area)
	var stamp := DecisionStamp.new()
	stamp.setup(snapshot, area, allow)
	add_child(stamp)
	_active_stamp = stamp
	Sfx.play("stamp_allow" if allow else "stamp_block", _sound_rng.randf_range(STAMP_PITCH.x, STAMP_PITCH.y))


## Imagen de la pantalla dentro de "area", o null si no se puede leer.
func _capture(area: Rect2) -> Texture2D:
	# Sin pantalla (pruebas en modo headless) no hay imagen que leer.
	if DisplayServer.get_name() == "headless":
		return null
	var screen := get_viewport().get_texture()
	if screen == null:
		return null
	var image := screen.get_image()
	if image == null or image.is_empty():
		return null
	var ratio := Vector2(image.get_size()) / get_viewport().get_visible_rect().size
	var region := Rect2i(Rect2(area.position * ratio, area.size * ratio)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if region.size.x <= 0 or region.size.y <= 0:
		return null
	return ImageTexture.create_from_image(image.get_region(region))


func _on_request_changed(_request: Dictionary) -> void:
	_open_current()


## Aviso neutral de correos nuevos; no indica si la decisión fue acertada.
func _on_mail_arrived(count: int, notice: String) -> void:
	var key := notice
	if key.is_empty():
		key = "MAIL_ARRIVED_ONE" if count == 1 else "MAIL_ARRIVED_MANY"
	_status.text = Loc.text("MAIL_RECEIPT") + " " + Loc.text(key, {"count": count})
	Sfx.play("mail")


## Deja la solicitud en turno para el final de la cola.
func _postpone() -> void:
	if session.running and _selected == session.position and session.postpone():
		_status.text = Loc.text("MAIL_POSTPONED")
		_refresh_actions()


func _toggle_compare() -> void:
	if not _comparing and directory_open:
		close_directory()
	_set_comparing(not _comparing)
	_show_message(session.position)


func _set_comparing(enabled: bool) -> void:
	_comparing = enabled
	request_view.compact = enabled
	_compare_scroll.visible = enabled
	compare_button.text = Loc.text("BUTTON_COMPARE_CLOSE" if enabled else "BUTTON_COMPARE")
	if enabled:
		UiKit.clear(compare_view)
		compare_view.add_child(UiKit.label(Loc.text("COMPARE_HINT"), 24, "muted_ink", true))


func _open_current() -> void:
	_set_comparing(false)
	_refresh_list()
	_show_message(ROW_LETTER if session.ended else session.position)
	# Si el directorio estaba abierto junto al correo, sigue abierto.
	if not directory_open:
		_open_folder(0)
	_reveal_current()


func _reveal_current() -> void:
	var row := message_row(ROW_LETTER if session.ended else int(session.position))
	if row == null:
		return
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame
	if is_instance_valid(row) and row.is_inside_tree():
		# Al principio de la cola se ve también el correo de instrucciones.
		if session.ended or session.position == 0:
			_list_scroll.scroll_vertical = 0
		else:
			_list_scroll.ensure_control_visible(row)


func _on_finished(result: Dictionary) -> void:
	summary = result
	screen_id = "summary"
	# La carta ya viene elegida en el resumen: releerla siempre muestra lo mismo.
	var letter: Dictionary = result.letter
	var paragraphs := PackedStringArray([Loc.text(letter.opening)])
	var context_lines := PackedStringArray()
	for line in letter.context:
		context_lines.append(Loc.text(line.key, line.args))
	if not context_lines.is_empty():
		paragraphs.append(" ".join(context_lines))
	if not str(letter.closing).is_empty():
		paragraphs.append(Loc.text(letter.closing))
	var boss: Dictionary = GameData.data.employees[GameData.data.company.supervisor_id]
	_bell = {"type": "email", "fields": {"subject": letter.subject, "body": "\n\n".join(paragraphs),
		"sender_name": boss.name, "sender_address": boss.email}}
	_refresh_shift_state()
	_open_current()
	# El despido ya está decidido y la carta lo comunica: el sonido no adelanta nada.
	Sfx.play("dismissed" if session.dismissed else "day_end")


func _show_message(index: int) -> void:
	if index < 0 and _comparing:
		_set_comparing(false)
	# En modo comparación, otro correo de la lista se abre en el segundo panel.
	if _comparing and session.running and index >= 0 and index != session.position:
		_compare_scroll.scroll_vertical = 0
		compare_view.show_request(session.queue[index], index + 1, session.queue.size())
		return
	_selected = index
	_reader_scroll.scroll_vertical = 0
	var request: Dictionary
	match index:
		ROW_LETTER:
			request = _bell
		ROW_BRIEFING:
			request = _briefing
		_:
			request = session.queue[index]
	var from_bell := index < 0
	request_view.body_font_size = (BRIEFING_BODY_SIZE if index == ROW_BRIEFING else LETTER_BODY_SIZE) if from_bell else 0
	request_view.show_request(request, maxi(index + 1, 0), session.queue.size())
	if from_bell:
		request_view.add_child(UiKit.label(Loc.text("MAIL_SIGNATURE", {"name": request.fields.sender_name}), 25, "ink", true))
	_refresh_actions()
	for row in message_buttons:
		var selected: bool = row.get_meta("index") == index
		row.add_theme_stylebox_override("normal", Art.box("panel_alt" if selected else "document", "accent" if selected else "border", 2, 0))


func _refresh_actions() -> void:
	var current: bool = session.running and _selected == session.position
	allow_button.visible = current
	block_button.visible = current
	var reading_briefing: bool = not session.running and not session.ended
	resume_button.visible = not current and session.running
	start_button.visible = reading_briefing
	briefing_back_button.visible = reading_briefing
	postpone_button.visible = current and session.postpone_limit() > 0
	postpone_button.disabled = not session.can_postpone()
	postpone_button.text = Loc.text("BUTTON_POSTPONE", {"count": session.postpones_left()})
	compare_button.visible = current and bool(session.day.get("compare", false))
	if session.ended and retry_button == null:
		if summary.has_next_day:
			next_button = UiKit.button(Loc.text("SUMMARY_NEXT_DAY", {"day": int(session.day.id) + 1}))
			next_button.pressed.connect(func() -> void: next_requested.emit())
			_actions.add_child(next_button)
		retry_button = UiKit.button(Loc.text("SUMMARY_RETRY"))
		retry_button.pressed.connect(func() -> void: retry_requested.emit())
		_actions.add_child(retry_button)
		menu_button = UiKit.button(Loc.text("SUMMARY_MENU"))
		menu_button.pressed.connect(func() -> void: menu_requested.emit())
		_actions.add_child(menu_button)
	_status.visible = not session.ended and not _status.text.is_empty()


func _refresh_list() -> void:
	UiKit.clear(_list)
	message_buttons.clear()
	if session.ended:
		_add_row(ROW_LETTER, _bell, "MAIL_END_NOTE")
	# El correo de instrucciones sigue en la bandeja para releerlo durante el turno.
	var reading_briefing: bool = not session.running and not session.ended
	_add_row(ROW_BRIEFING, _briefing, "MAIL_URGENT" if reading_briefing else "MAIL_BRIEFING_READ", "warning" if reading_briefing else "accent")
	if reading_briefing:
		return
	var count: int = session.position if session.ended else session.queue.size()
	for i in count:
		var state := "MAIL_WAITING"
		if i < session.position:
			state = "MAIL_FILED"
		elif i == session.position:
			state = "MAIL_OPEN"
		_add_row(i, session.queue[i], state)


func _add_row(index: int, request: Dictionary, state: String, state_color: String = "accent") -> void:
	var fields: Dictionary = request.fields
	var info: Dictionary = GameData.data.request_types[request.type]
	var row := UiKit.button("", Vector2(0, 0))
	var pad := UiKit.vbox(3)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sender := UiKit.label(Loc.text(str(fields.get("sender_name", fields.get("employee_name", info.title)))), 24, "text", true)
	pad.add_child(sender)
	pad.add_child(UiKit.label(Loc.text(str(fields.get("subject", info.title))), 21, "text_dim", true))
	pad.add_child(UiKit.label(Loc.text(state), 18, state_color))
	var frame := MarginContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		frame.add_theme_constant_override(side, 12)
	frame.add_child(pad)
	var item := PanelContainer.new()
	item.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	item.add_child(row)
	item.add_child(frame)
	row.set_meta("index", index)
	row.pressed.connect(_show_message.bind(index))
	row.accessibility_name = sender.text + " " + Loc.text(str(fields.get("subject", info.title)))
	message_buttons.append(row)
	_list.add_child(item)
