# Run with an output directory after -- and optional collection names.
extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func frame() -> void:
	await process_frame
	await RenderingServer.frame_post_draw

func capture() -> void:
	var args := OS.get_cmdline_user_args()
	var phone := "--phone" in args
	if phone:
		args.remove_at(args.find("--phone"))
	if args.is_empty() or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		push_error("Pass a writable output directory after --")
		quit(1)
		return
	root.size = Vector2i(240, 160)
	change_scene_to_file("res://studies.tscn")
	await scene_changed
	var ui = current_scene
	ui.selected_resolution = ui.RESOLUTIONS.keys()[2]
	await frame()
	await frame()
	var seen := {}
	var count := 0
	for group in ui.COLLECTIONS.values():
		for label in group:
			var path: String = group[label]
			if seen.has(label):
				push_error("Duplicate picker label " + label)
				quit(1)
				return
			seen[label] = true
			var family := path.get_base_dir().get_file()
			if not path.begins_with("res://shaders/gallery/"):
				continue
			if phone and family + path.get_file().left(2) not in ["fibres02", "interfaces04", "optics01"]:
				continue
			if args.size() > 1 and family not in args.slice(1):
				continue
			ui._select_study(label)
			if ui.study_material.shader == null or ui.study_material.shader.get_shader_uniform_list().is_empty():
				push_error("Cannot load " + label)
				quit(1)
				return
			var poses := ["phone"] if phone else ["gallery", "turned"]
			for pose in poses:
				var dims := Vector2i(540, 960) if phone else Vector2i(256, 192)
				if pose == "turned":
					dims = Vector2i(144, 256)
					var sensitivity: float = PI / minf(ui.preview.size.x, ui.preview.size.y)
					ui._drag(Vector2(-0.42, -0.17) / sensitivity)
					if ui.gallery_option in ["uOpen", "uPressure", "uDilation"]:
						ui._set_view(1)
					if family == "fibres":
						ui._set_view(2)
					if ui.timed_animation and family not in ["fibres", "leaves", "fur"]:
						ui.study_material.set_shader_parameter("uTime", 1.4)
				ui.render_target.size = dims
				ui.study_material.set_shader_parameter("uResolution", Vector2(dims))
				ui._redraw()
				await frame()
				var image: Image = ui.preview.texture.get_image()
				var file := "%s-%s-%s.png" % [family, path.get_file().left(2), pose]
				if image.get_size() != dims or image.save_png(args[0].path_join(file)) != OK:
					push_error("Capture failed for " + file)
					quit(1)
					return
			count += 1
			print("Rendered ", label)
	print("Rendered %d new studies from %d picker entries" % [count, seen.size()])
	var complete := count == 3 if phone else (args.size() > 1 or count == 207)
	quit(0 if complete and count > 0 and seen.size() == 307 else 1)
