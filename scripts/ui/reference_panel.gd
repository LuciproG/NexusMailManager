extends TabContainer
## Material de consulta del turno: reglamento vigente, directorio de empleados
## y listas de referencia (references.json) disponibles según el día.

const UiKit := preload("res://scripts/ui/ui_kit.gd")

var employee_list: ItemList
var employee_details: VBoxContainer

var _employees: Array = []
var _day_number := 1


func setup(active_rules: Array, day_number: int) -> void:
	_day_number = day_number
	_add_tab(_build_rules(active_rules), "TAB_RULES")
	_add_tab(_build_directory(), "TAB_DIRECTORY")
	var references := _build_references(day_number)
	if references != null:
		_add_tab(references, "TAB_REFERENCES")
	current_tab = 0


func _add_tab(content: Control, title_key: String) -> void:
	add_child(content)
	set_tab_title(get_tab_count() - 1, Loc.text(title_key))


func _build_rules(active_rules: Array) -> Control:
	var args: Dictionary = GameData.text_args()
	var box := UiKit.vbox(16)
	for index in active_rules.size():
		var rule: Dictionary = active_rules[index]
		var frame := UiKit.panel("document", "border", 18)
		var rule_box := UiKit.vbox(6)
		frame.add_child(rule_box)
		rule_box.add_child(UiKit.label(Loc.text("RULE_NUMBER", {"number": index + 1}), 20, "text_dim"))
		rule_box.add_child(UiKit.label(Loc.text(String(rule.get("title", ""))), 28, "accent", true))
		rule_box.add_child(UiKit.label(Loc.text(String(rule.get("text", "")), args), 24, "text", true))
		box.add_child(frame)
	return UiKit.scroll(box)


func _build_directory() -> Control:
	_employees = GameData.data.get("employee_list", [])
	var box := UiKit.vbox(14)
	employee_list = ItemList.new()
	employee_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	employee_list.custom_minimum_size = Vector2(0, 260)
	employee_list.focus_mode = Control.FOCUS_NONE
	for employee in _employees:
		employee_list.add_item("%s  ·  %s" % [employee.get("name", ""), employee.get("id", "")])
	employee_list.item_selected.connect(_show_employee)
	box.add_child(employee_list)

	var frame := UiKit.panel("document", "border", 18)
	frame.custom_minimum_size = Vector2(0, 430)
	employee_details = UiKit.vbox(10)
	frame.add_child(UiKit.scroll(employee_details))
	box.add_child(frame)
	employee_details.add_child(UiKit.label(Loc.text("DIRECTORY_HINT"), 24, "text_dim", true))
	return box


func _show_employee(index: int) -> void:
	UiKit.clear(employee_details)
	if index < 0 or index >= _employees.size():
		return
	var employee: Dictionary = _employees[index]
	employee_details.add_child(UiKit.label(String(employee.get("name", "")), 32, "accent", true))
	var rows := [
		["DIR_ID", String(employee.get("id", ""))],
		["DIR_ROLE", Loc.text(String(employee.get("role", "")))],
		["DIR_DEPARTMENT", Loc.text(String(employee.get("department", "")))],
		["DIR_EMAIL", String(employee.get("email", ""))],
		["DIR_PHONE", String(employee.get("phone", ""))],
		["DIR_LOCATIONS", ", ".join(PackedStringArray(employee.get("locations", [])))],
		["DIR_SHIFT", "%s - %s" % [employee.get("shift_start", ""), employee.get("shift_end", "")]],
	]
	if _day_number >= 2:
		rows.insert(4, ["FIELD_MAIL_KEY", String(employee.get("mail_key", ""))])
	for row in rows:
		var line := UiKit.hbox(12)
		var caption := UiKit.label(Loc.text(row[0]), 22, "text_dim")
		caption.custom_minimum_size = Vector2(290, 0)
		line.add_child(caption)
		line.add_child(UiKit.label(row[1], 24, "text", true))
		employee_details.add_child(line)


## Secciones de references.json visibles desde su "min_day".
func _build_references(day_number: int) -> Control:
	var references: Dictionary = GameData.data.get("references", {})
	var box := UiKit.vbox(16)
	for section in references.get("sections", []):
		if day_number < int(section.get("min_day", 1)):
			continue
		var frame := UiKit.panel("document", "border", 18)
		var section_box := UiKit.vbox(8)
		frame.add_child(section_box)
		section_box.add_child(UiKit.label(Loc.text(String(section.get("title", ""))), 28, "accent", true))
		for item in references.get(String(section.get("source", "")), []):
			section_box.add_child(UiKit.label(_reference_line(item, section.get("columns", [])), 24, "text", true))
		box.add_child(frame)
	if box.get_child_count() == 0:
		box.free()
		return null
	return UiKit.scroll(box)


func _reference_line(item: Variant, columns: Array) -> String:
	if item is Dictionary:
		var parts := PackedStringArray()
		for column in columns:
			parts.append(str(item.get(column, "")))
		return "  ·  ".join(parts)
	return Loc.text(str(item))
