# Exercise on-demand rendering through the live window without forcing a draw.
extends SceneTree

var draws := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func count_draw() -> void:
	draws += 1

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	root.size = Vector2i(360, 320)
	change_scene_to_file("res://studies.tscn")
	await scene_changed
	var ui = current_scene
	ui._set_fps_visible(false)
	RenderingServer.frame_post_draw.connect(count_draw)
	await create_timer(.35).timeout
	var still: PackedByteArray = ui.preview.texture.get_image().get_data()
	draws = 0
	await create_timer(.5).timeout
	check(draws == 0, "Paused window kept rendering")
	ui._set_orbit(Vector2(.46, -.16))
	await create_timer(.25).timeout
	check(draws > 0 and ui.preview.texture.get_image().get_data() != still, "Orbit did not wake the study")

	ui._select_study("01 · Glaciated alpine valley")
	var deadline := Time.get_ticks_msec() + 15000
	while ui.preview.texture != ui.terrain_detail.get_texture() and Time.get_ticks_msec() < deadline:
		await process_frame
	var detail: Texture2D = ui.terrain_detail.get_texture()
	check(ui.preview.texture == detail, "Paused terrain did not finish rendering")
	ui._open_picker(ui.Menu.RESOLUTION)
	await create_timer(.10).timeout
	ui._close_picker()
	await process_frame
	check(ui.preview.texture == detail and not ui.terrain_detail.is_processing(), "Closing the picker restarted settled terrain")

	ui._select_study("09 · Underwater shimmer")
	await create_timer(.30).timeout
	var field: SubViewport = ui.volume_lighting.light
	var light_before := field.get_texture().get_image().get_data()
	var water_before: PackedByteArray = ui.preview.texture.get_image().get_data()
	ui.wind.button_pressed = true
	await create_timer(.35).timeout
	check(ui.animation_time > 1.4 and ui.preview.texture.get_image().get_data() != water_before, "Water did not animate")
	check(field.get_texture().get_image().get_data() == light_before, "Static underwater optical depth changed")
	ui._open_picker(ui.Menu.RESOLUTION)
	await create_timer(.25).timeout
	draws = 0
	await create_timer(.30).timeout
	check(draws == 0, "Animated study continued drawing behind the picker")
	ui._close_picker()
	await create_timer(.2).timeout
	check(draws > 0, "Animation did not resume")
	ui.wind.button_pressed = false
	await create_timer(.2).timeout
	draws = 0
	await create_timer(.3).timeout
	check(draws == 0, "Pausing did not put the window back to sleep")
	print("Idle rendering failures: ", failures)
	quit(1 if failures else 0)
