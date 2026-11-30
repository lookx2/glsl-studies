# Run with the GLES renderer and the project pack extracted from the release APK.
# godot --main-pack <exported-project.pck> --script tests/godot/terrain_render.gd
extends SceneTree

var ui: Control
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frame() -> void:
	await process_frame
	await RenderingServer.frame_post_draw

func signature() -> String:
	var image: Image = ui.render_target.get_texture().get_image()
	image.resize(32, 32)
	var colors := {}
	for y in 32:
		for x in 32:
			colors[image.get_pixel(x, y).to_rgba32()] = true
	check(colors.size() > 20, "Blank or flat render: " + ui.selected_study)
	return image.get_data().hex_encode().sha256_text()

func run() -> void:
	root.size = Vector2i(945, 2048)
	change_scene_to_file("res://studies.tscn")
	await scene_changed
	ui = current_scene
	await frame()
	for round_index in range(3):
		var resolution: String = ui.RESOLUTIONS.keys()[round_index]
		ui.selected_resolution = resolution
		ui._resize_preview()
		ui._select_study("01 · Glaciated alpine valley")
		await frame()
		check(ui.render_target.size.x == roundi(root.size.x * float(ui.RESOLUTIONS[resolution])), "Unexpected pixel width")
		var views := {}
		for i in 3:
			ui._set_view(i)
			await frame()
			views[signature()] = true
			ui._drag(Vector2(48, -24))
			await frame()
			views[signature()] = true
		check(views.size() == 6, "Terrain 01 orbit/view did not render")
		print("Terrain 01 opened and rotated at ", ui.render_target.size)
		ui._select_study("01 · Terraced terrain")
		await frame()
	root.size = Vector2i(720, 390)
	for label in ui.COLLECTIONS["Terrain · Series I"]:
		ui._select_study(label)
		await frame()
		var a := signature()
		ui._drag(Vector2(32, 16))
		await frame()
		check(signature() != a, "Orbit failed for " + label)
		if ui.water_animated:
			ui._set_view(0)
			await frame()
			var still: PackedByteArray = ui.render_target.get_texture().get_image().get_data()
			ui.wind.button_pressed = true
			await create_timer(0.6).timeout
			await frame()
			var animated: Image = ui.render_target.get_texture().get_image()
			check(ui.water_time > 0. and animated.get_data() != still, "Water animation failed for " + label)
			ui._open_picker(ui.Menu.STUDIES)
			check(ui.render_target.render_target_update_mode == SubViewport.UPDATE_DISABLED, "Terrain redraw behind picker")
			ui._close_picker()
			check(ui.render_target.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Water failed to resume")
			ui.wind.button_pressed = false
	print("Terrain rendering failures: ", failures)
	quit(1 if failures else 0)
