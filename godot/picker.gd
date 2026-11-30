extends PanelContainer

signal chosen(label: String)
signal dismissed

@onready var search: LineEdit = %Search
@onready var scroll: ScrollContainer = %Scroll
@onready var rows: VBoxContainer = %Rows
var groups: Dictionary
var current: String

func _ready() -> void:
	# The exported scene can omit the root anchors on this nested instance.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	%Close.pressed.connect(dismissed.emit)
	search.text_changed.connect(_populate)

func open(title: String, options: Dictionary, selection: String, searchable: bool) -> void:
	groups = options
	current = selection
	%Title.text = title
	search.clear()
	search.visible = searchable
	show()
	%Close.grab_focus()
	_populate("")

func _populate(query: String) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var selected_row: Button
	var filter := query.strip_edges().to_lower()
	for group: String in groups:
		var first := true
		for label: String in groups[group]:
			if not filter.is_empty() and filter not in (group + " " + label).to_lower():
				continue
			if first and not group.is_empty():
				var heading := Label.new()
				heading.text = group
				heading.custom_minimum_size.y = 34
				heading.add_theme_color_override("font_color", Color("#a4c7c5"))
				rows.add_child(heading)
				first = false
			var row := Button.new()
			row.text = label
			row.mouse_filter = Control.MOUSE_FILTER_PASS
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.custom_minimum_size.y = 52
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.toggle_mode = true
			row.button_pressed = label == current
			row.add_theme_color_override("font_pressed_color", Color("#9ae3d5"))
			row.pressed.connect(chosen.emit.bind(label))
			rows.add_child(row)
			if label == current:
				selected_row = row
	if rows.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "No matching studies"
		rows.add_child(empty)
	scroll.scroll_vertical = 0
	if selected_row and filter.is_empty():
		await get_tree().process_frame
		if is_instance_valid(selected_row) and selected_row.get_parent() == rows:
			scroll.ensure_control_visible(selected_row)
