# Run against exported resources to catch layout differences introduced by scene packing:
# godot --headless --main-pack <exported-project.pck> --script tests/godot/picker_layout.gd
extends SceneTree

var ui: Control
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func settle() -> void:
	for i in range(4):
		await process_frame

func check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

func tap(control: Control) -> void:
	var position := control.get_global_rect().get_center() * Vector2(root.size) / ui.size
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = position
		event.pressed = pressed
		event.window_id = root.get_window_id()
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await settle()

func swipe(from: Vector2, to: Vector2) -> void:
	var scale_to_screen := Vector2(root.size) / ui.size
	var start := InputEventScreenTouch.new()
	start.position = from * scale_to_screen
	start.pressed = true
	Input.parse_input_event(start)
	for i in range(1, 7):
		var drag := InputEventScreenDrag.new()
		drag.position = from.lerp(to, i / 6.0) * scale_to_screen
		drag.relative = (to - from) * scale_to_screen / 6.0
		Input.parse_input_event(drag)
		Input.flush_buffered_events()
		await process_frame
	var end := InputEventScreenTouch.new()
	end.position = to * scale_to_screen
	Input.parse_input_event(end)
	Input.flush_buffered_events()
	await settle()

func verify_scroll() -> void:
	var selected: String = ui.selected_study
	await tap(ui.study)
	var scroll: ScrollContainer = ui.picker.scroll
	var row: Button = ui.picker.rows.get_child(3)
	scroll.ensure_control_visible(row)
	await settle()
	var start := row.get_global_rect().get_center()
	var initial := scroll.scroll_vertical
	await swipe(start, start - Vector2(0, 88))
	check(scroll.scroll_vertical > initial + 40, "Dragging a study row did not scroll")
	check(ui.picker.visible and ui.selected_study == selected, "Dragging selected a study")
	await tap(ui.picker.get_node("%Close"))

func verify_menu(opener: Button, choice: String, expected_count: int) -> bool:
	await tap(opener)
	var picker: Control = ui.picker
	if not check(picker.is_visible_in_tree(), "Tap failed to open " + opener.text):
		return false
	var scroll: ScrollContainer = picker.scroll
	var buttons: Array = picker.rows.get_children().filter(func(child): return child is Button)
	check(buttons.size() == expected_count, "Unexpected option count in " + opener.text)
	if not check(picker.get_global_rect().is_equal_approx(ui.get_global_rect())
			and scroll.size.y >= 52.0, "Picker list collapsed in " + opener.text):
		return false
	for button: Button in buttons:
		if button.text != choice:
			continue
		scroll.ensure_control_visible(button)
		await settle()
		if not check(scroll.get_global_rect().has_point(button.get_global_rect().get_center()),
				"Row is outside the list: " + choice):
			return false
		await tap(button)
		return check(not picker.visible and opener.text.begins_with(choice.get_slice(" · ", 0)),
				"Row tap failed: " + choice)
	return check(false, "Missing choice: " + choice)

func verify_study_arrows(labels: Array) -> void:
	var previous: Button = ui.get_node("%PreviousStudy")
	var next: Button = ui.get_node("%NextStudy")
	for button in [previous, next]:
		check(ui.get_global_rect().encloses(button.get_global_rect()) and button.size.x >= 48,
				"Study arrow is clipped or too narrow")
	var picked: String = ui.selected_study
	await tap(next)
	check(ui.selected_study == labels[labels.find(picked) + 1] and not ui.picker.visible,
			"Next did not advance from the picker selection")
	await tap(previous)
	check(ui.selected_study == picked, "Previous did not return to the picked study")
	ui._select_study(labels.front())
	await tap(previous)
	check(ui.selected_study == labels.back(), "Previous did not wrap to the last study")
	check(ui.study_material.shader.resource_path == ui.COLLECTIONS.values().back()[labels.back()],
			"Previous changed the title without loading the shader")
	await tap(next)
	check(ui.selected_study == labels.front(), "Next did not wrap to the first study")
	ui._select_study(ui.SCULPT.keys().back())
	await tap(next)
	check(ui.selected_study == ui.COLLECTIONS.values()[1].keys().front(), "Next did not cross collections")

func run() -> void:
	Input.emulate_touch_from_mouse = true
	root.size = Vector2i(945, 2048)
	change_scene_to_file("res://studies.tscn")
	await scene_changed
	ui = current_scene
	await settle()
	if ui.fps_toggle.button_pressed:
		await tap(ui.fps_toggle)
	await tap(ui.fps_toggle)
	check(ui.fps_label.is_visible_in_tree() and ui.fps_label.text.ends_with(" FPS"), "FPS counter is hidden")
	var labels := []
	for collection in ui.COLLECTIONS.values():
		labels.append_array(collection.keys())
	for window_size in [Vector2i(945, 2048), Vector2i(2048, 945)]:
		root.size = window_size
		await settle()
		if not await verify_menu(ui.quality, "Low · Quarter resolution", 3):
			break
		check(ui.selected_resolution == "Low · Quarter resolution", "Wrong resolution after tap")
		await verify_scroll()
		var study_name := "14 · Tropical coral atoll" if window_size.x < window_size.y else "27 · Autumn birch and peat upland"
		if not await verify_menu(ui.study, study_name, labels.size()):
			break
		check(ui.selected_study == study_name, "Wrong study after tap")
		var animation := "Water" if window_size.x < window_size.y else "Wind"
		check(ui.wind.visible and ui.wind.text == animation, "Wrong animation control for " + study_name)
		if not await verify_menu(ui.view, "Reverse", 3):
			break
		check(ui.view_index == 2, "Wrong camera after tap")
		await verify_study_arrows(labels)
		print("PASS study arrows and pickers at ", window_size)
	reload_current_scene()
	await scene_changed
	ui = current_scene
	await settle()
	check(ui.fps_toggle.button_pressed and ui.fps_label.visible, "FPS preference lost after reload")
	check(ui.selected_resolution == "Low · Quarter resolution", "FPS setting overwrote resolution")
	await tap(ui.fps_toggle)
	check(not ui.fps_label.visible and ui.fps_timer.is_stopped(), "FPS counter did not stop")
	quit(1 if failures else 0)
