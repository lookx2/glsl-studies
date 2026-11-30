# Run with the GLES renderer. Pass the repository's previews/volumes directory
# after -- to compare every gallery image against its published GLSL reference.
extends SceneTree

const SIZE := Vector2i(160, 120)
var ui: Control
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func draw() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return ui.render_target.get_texture().get_image()

func error_rgb(a: Image, b: Image) -> float:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var first := a.get_data()
	var second := b.get_data()
	if first.size() != second.size():
		return INF
	var error := 0
	for i in first.size():
		error += absi(first[i] - second[i])
	return float(error) / first.size()

func run() -> void:
	root.size = Vector2i(360, 640)
	change_scene_to_file("res://studies.tscn")
	await scene_changed
	ui = current_scene
	await draw()
	var args := OS.get_cmdline_user_args()
	var count := 0
	var distinct := {}
	for series in ui.COLLECTIONS:
		if not series.begins_with("Volume"):
			continue
		for label in ui.COLLECTIONS[series]:
			count += 1
			ui._select_study(label)
			ui.render_target.size = SIZE
			ui.study_material.set_shader_parameter("uResolution", Vector2(SIZE))
			var combined := await draw()
			distinct[combined.get_data().hex_encode().sha256_text()] = true
			check(ui.wind.visible and ui.wind.text == "Play" and not ui.wind.button_pressed, "Playback control: " + label)
			if not args.is_empty():
				var shader_path: String = ui.COLLECTIONS[series][label]
				var path := args[0].path_join(shader_path.get_file().get_basename() + ".jpg")
				var reference := Image.load_from_file(path)
				if reference:
					reference.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
					var error := error_rgb(combined.duplicate(), reference)
					check(error < 3.0, "%s differs from the reference by %.2f / 255" % [label, error])
				else:
					check(false, "Cannot load " + path)
			if ui.component_view:
				for mode in range(1, ui.view_names.size()):
					ui._set_view(mode)
					var layer := await draw()
					check(layer.get_data() != combined.get_data(), "Unchanged component: " + label)
					layer.resize(16, 12, Image.INTERPOLATE_BILINEAR)
					check(layer.get_data().count(0) < 16 * 12 * 3, "Empty component: " + label)
				ui._set_view(0)
			ui._drag(Vector2(36, 20))
			var moved := await draw()
			check(moved.get_data() != combined.get_data(), "Drag: " + label)
			ui._set_orbit(Vector2.ZERO)
			ui.wind.button_pressed = true
			ui._process(1.8)
			var animated := await draw()
			check(animated.get_data() != combined.get_data(), "Animation: " + label)
			ui.wind.button_pressed = false
			var paused_time: float = ui.animation_time
			await draw()
			check(ui.animation_time == paused_time, "Pause: " + label)
	check(count == 40 and distinct.size() == 40, "Expected forty distinct volume renders")
	print("Checked ", count, " volume studies. Failures: ", failures)
	quit(1 if failures else 0)
