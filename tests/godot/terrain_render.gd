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

# With this camera the valley is a continuous heightfield below the skyline.
# The old distance-based stride left bands of sky below its first visible peak.
func check_valley_skyline() -> void:
	ui._set_view(0)
	ui.study_material.set_shader_parameter("uDebug", 2)
	for yaw in [0., PI / 8., PI]:
		ui._set_orbit(Vector2(yaw, .23))
		await frame()
		var image: Image = ui.render_target.get_texture().get_image()
		var holes := 0
		var ground_pixels := 0
		for x in image.get_width():
			var below_ridge := false
			for y in image.get_height():
				var pixel := image.get_pixel(x, y)
				var ground := pixel.b > 0. and not (pixel.r == 1. and pixel.b == 1.)
				if ground:
					below_ridge = true
					ground_pixels += 1
				elif below_ridge:
					holes += 1
		var coverage := float(ground_pixels) / (image.get_width() * image.get_height())
		check(coverage > .25 and coverage < .85, "Valley skyline is missing")
		check(holes == 0, "%d sky pixels inside the valley ridge at yaw %.2f" % [holes, yaw])
	ui.study_material.set_shader_parameter("uDebug", 0)

# A tight crop of the untouched GLSL, rendered with its Gallery camera at
# 480 x 900. The old bilinear normals produced alternating teeth along this edge.
func check_ice_edge() -> void:
	ui._select_study("30 · Winter sea-ice pressure ridge")
	ui._set_view(0)
	ui.render_target.size = Vector2i(480, 900)
	ui.study_material.set_shader_parameter("uResolution", Vector2(480, 900))
	await frame()
	var frame_image: Image = ui.render_target.get_texture().get_image()
	var edge := frame_image.get_region(Rect2i(40, 530, 400, 58))
	compare_reference(edge, "pressure_ice_edge.png", 2.5)

func compare_reference(image: Image, file_name: String, tolerance: float) -> void:
	var path: String = get_script().resource_path.get_base_dir().path_join("reference").path_join(file_name)
	var reference := Image.load_from_file(path)
	if not reference or reference.get_size() != image.get_size():
		check(false, "Missing or incorrectly sized reference for " + file_name)
		return
	image.convert(Image.FORMAT_RGB8)
	reference.convert(Image.FORMAT_RGB8)
	var actual := image.get_data()
	var expected := reference.get_data()
	var difference := 0
	for i in actual.size():
		difference += absi(actual[i] - expected[i])
	var error := float(difference) / actual.size()
	check(error < tolerance, "%s differs from the original by %.2f / 255" % [file_name, error])

# Looking across the close camera reveals the nearest lava plate and the ferns
# anchored to the ravine floor. These features are small in the gallery view.
func check_side_views() -> void:
	var scenes := {
		"13 · Breached cinder cone and lava field": "scoria_side.png",
		"23 · Summer coastal redwood ravine": "redwood_side.png",
	}
	for label in scenes:
		ui._select_study(label)
		ui._set_view(1)
		ui._set_orbit(Vector2(deg_to_rad(100.), deg_to_rad(-16.)))
		ui.render_target.size = Vector2i(180, 320)
		ui.study_material.set_shader_parameter("uResolution", Vector2(180, 320))
		await frame()
		compare_reference(ui.render_target.get_texture().get_image(), scenes[label], 3.5)

# These crops include the small right-hand slab and the full snow/water
# boundary. The 1.4.1 frame mean was only 1.25, despite a seven-pixel edge error.
func check_ice_close_up() -> void:
	ui._select_study("30 · Winter sea-ice pressure ridge")
	ui._set_view(1)
	ui.render_target.size = Vector2i(480, 854)
	ui.study_material.set_shader_parameter("uResolution", Vector2(480, 854))
	ui._redraw()
	await frame()
	var crops := {
		"ice_upright.png": Rect2i(341, 350, 54, 77),
		"ice_right.png": Rect2i(450, 485, 30, 40),
		"ice_shore.png": Rect2i(0, 817, 480, 37)
	}
	var live: Image = ui.render_target.get_texture().get_image()
	for file_name in crops:
		compare_reference(live.get_region(crops[file_name]), file_name, 2.0)
	await wait_for_detail()
	var still: Image = ui.preview.texture.get_image()
	for file_name in crops:
		compare_reference(still.get_region(crops[file_name]), file_name, 0.75)
	var shore := still.get_region(crops["ice_shore.png"])
	var original := Image.load_from_file(get_script().resource_path.get_base_dir().path_join("reference/ice_shore.png"))
	if original:
		for x in shore.get_width():
			check(absi(shore_row(shore, x) - shore_row(original, x)) <= 1, "Ice contour moved at column %d" % x)
	ui._drag(Vector2(35, -16))
	check(ui.preview.texture == ui.render_target.get_texture(), "Drag kept the previous camera image")
	await frame()
	ui._open_picker(ui.Menu.STUDIES)
	check(not ui.terrain_detail.is_processing(), "Terrain detail continued behind the picker")
	ui._close_picker()
	ui._select_study("01 · Terraced terrain")
	check(not ui.terrain_detail.is_processing(), "A previous terrain can overwrite the selected study")

func shore_row(image: Image, x: int) -> int:
	for y in image.get_height():
		var pixel := image.get_pixel(x, y)
		if (pixel.r + pixel.g + pixel.b) / 3.0 > 100.0 / 255.0:
			return y
	return image.get_height()

func wait_for_detail() -> void:
	var end := Time.get_ticks_msec() + 120000
	while ui.preview.texture != ui.terrain_detail.get_texture() and Time.get_ticks_msec() < end:
		await frame()
	check(ui.preview.texture == ui.terrain_detail.get_texture(), "Terrain detail did not finish")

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
		if round_index == 1:
			await check_valley_skyline()
		print("Terrain 01 opened and rotated at ", ui.render_target.size)
		ui._select_study("01 · Terraced terrain")
		await frame()
	root.size = Vector2i(720, 390)
	for series in ["Terrain · Series I", "Terrain · Series II", "Terrain · Series III · Four seasons"]:
		check(ui.COLLECTIONS[series].size() == 10, "Incomplete series: " + series)
		for label in ui.COLLECTIONS[series]:
			ui._select_study(label)
			var views := {}
			for i in 3:
				ui._set_view(i)
				await frame()
				views[signature()] = true
			check(views.size() == 3, "Camera presets failed for " + label)
			ui._set_view(0)
			await frame()
			var a := signature()
			ui._drag(Vector2(32, 16))
			await frame()
			check(signature() != a, "Orbit failed for " + label)
			if ui.timed_animation:
				ui._set_view(0)
				await frame()
				var still: PackedByteArray = ui.render_target.get_texture().get_image().get_data()
				ui.wind.button_pressed = true
				await create_timer(0.6).timeout
				await frame()
				var animated: Image = ui.render_target.get_texture().get_image()
				check(ui.animation_time > 0. and animated.get_data() != still, "Animation failed for " + label)
				ui._open_picker(ui.Menu.STUDIES)
				check(ui.render_target.render_target_update_mode == SubViewport.UPDATE_DISABLED, "Terrain redraw behind picker")
				ui._close_picker()
				check(ui.render_target.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Animation failed to resume")
				ui.wind.button_pressed = false
	await check_ice_edge()
	await check_side_views()
	await check_ice_close_up()
	print("Terrain rendering failures: ", failures)
	quit(1 if failures else 0)
