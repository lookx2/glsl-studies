# Pass an output directory, optional comma-separated path filters and a width after --.
# The optional mode selects fixed-step playback, settled terrain detail or the emission layer.
# Times include a synchronous readback to ensure that the renderer completed each frame.
extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func draw(ui: Control) -> Image:
	ui.render_target.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)
	return ui.render_target.get_texture().get_image()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		quit(1)
		return
	var width := int(args[2]) if args.size() >= 3 else 160
	var filters := args[1].split(",", false) if args.size() >= 2 else PackedStringArray()
	var mode := args[3] if args.size() >= 4 else ""
	var playback := mode == "play"
	var detail := mode == "detail"
	root.size = Vector2i(240, 200)
	change_scene_to_file("res://studies.tscn")
	await scene_changed
	var ui = current_scene
	ui.selected_resolution = ui.RESOLUTIONS.keys()[2]
	for i in 3:
		await process_frame
		RenderingServer.force_draw(false)
	var csv := FileAccess.open(args[0].path_join("frames.csv"), FileAccess.WRITE)
	csv.store_csv_line(["shader", "pose", "median_ms"])
	var count := 0
	for label in ui.study_paths:
		var path: String = ui.study_paths[label]
		if not filters.is_empty() and not Array(filters).any(func(part): return part in path):
			continue
		if detail and not path.begins_with("res://shaders/terrain/"):
			continue
		ui._select_study(label)
		if mode == "emission":
			var emission: int = ui.view_names.find("Emission")
			if emission < 0:
				continue
			ui._set_view(emission)
		if detail:
			ui.study_material.shader = load(ui.terrain_detail.shader_path)
		var slug := path.trim_prefix("res://shaders/").get_basename().replace("/", "-")
		for pose in ["opening", "turned"]:
			var dims := Vector2i(width, width * 3 / 4)
			if pose == "turned":
				dims = Vector2i(dims.y, dims.x)
				ui._set_orbit(Vector2(.42, -.17))
				if ui.gallery_option in ["uOpen", "uPressure", "uDilation"]:
					ui._set_view(1)
				if ui.timed_animation:
					ui.animation_time += 1.4
					ui._set_wind(false)
			ui.terrain_detail.cancel()
			ui.render_target.size = dims
			ui.surface.size = Vector2(dims)
			await process_frame
			ui.study_material.set_shader_parameter("uResolution", Vector2(dims))
			if ui.surface.size != Vector2(dims) or ui.render_target.size != dims:
				push_error("Viewport layout did not reach " + str(dims))
				quit(1)
				return
			draw(ui)
			var times: Array[int] = []
			var image: Image
			for i in 3:
				var start := Time.get_ticks_usec()
				if playback and ui.timed_animation:
					ui._process(1.0 / 60.0)
				image = draw(ui)
				times.append(Time.get_ticks_usec() - start)
			times.sort()
			if image.get_size() != dims or image.save_png(args[0].path_join(slug+"-"+pose+".png")) != OK:
				push_error("Could not capture " + path)
				quit(1)
				return
			csv.store_csv_line([path, pose, "%.3f" % (times[1] / 1000.0)])
			csv.flush()
		count += 1
		print("Measured ", count, " ", path)
	quit(0 if count > 0 else 1)
