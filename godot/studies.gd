extends Control

const SCULPT := {
	"01 · Terraced terrain": "res://shaders/sculpt/01_terrace.gdshader",
	"02 · Polished terrazzo": "res://shaders/sculpt/02_polish.gdshader",
	"03 · Impact crater": "res://shaders/sculpt/03_crater.gdshader",
	"04 · Mud cracks": "res://shaders/sculpt/04_mudcrack.gdshader",
	"05 · Hammered copper": "res://shaders/sculpt/05_hammered.gdshader",
	"06 · Overlapping scales": "res://shaders/sculpt/06_scales.gdshader",
	"07 · Diamond knurling": "res://shaders/sculpt/07_knurl.gdshader",
	"08 · Panel seams": "res://shaders/sculpt/08_panels.gdshader",
	"09 · Layered stone": "res://shaders/sculpt/09_strata.gdshader",
	"10 · Woven denim": "res://shaders/sculpt/10_weave.gdshader",
	"11 · Clay strips": "res://shaders/sculpt/11_claystrips.gdshader",
	"12 · Faceted gold": "res://shaders/sculpt/12_facetnoise.gdshader",
	"13 · Chiseled edges": "res://shaders/sculpt/13_chiseledge.gdshader",
	"14 · Trimmed facets": "res://shaders/sculpt/14_trimfacet.gdshader",
	"15 · Fracture": "res://shaders/sculpt/15_fracture.gdshader",
	"16 · Engraved grooves": "res://shaders/sculpt/16_damgroove.gdshader",
	"17 · Weld bead": "res://shaders/sculpt/17_weldbead.gdshader",
	"18 · Peeling paint": "res://shaders/sculpt/18_peellayer.gdshader",
	"19 · Gyroid infill": "res://shaders/sculpt/19_gyroidinfill.gdshader",
	"20 · Gathered satin": "res://shaders/sculpt/20_wrinkle.gdshader",
	"21 · Selected-edge chamfer and fillet": "res://shaders/sculpt/21_edge_finish.gdshader",
	"22 · Local planar scrape": "res://shaders/sculpt/22_local_scrape.gdshader",
	"23 · Profiled engraving": "res://shaders/sculpt/23_profile_engrave.gdshader",
	"24 · Outline emboss and deboss": "res://shaders/sculpt/24_outline_stamp.gdshader",
	"25 · Stepped pocket": "res://shaders/sculpt/25_stepped_pocket.gdshader",
	"26 · Fitted inlay": "res://shaders/sculpt/26_fitted_inlay.gdshader",
	"27 · Pinch and crease": "res://shaders/sculpt/27_pinch_crease.gdshader",
	"28 · Directional scallop gouge": "res://shaders/sculpt/28_scallop_gouge.gdshader",
}
const GINKGO := "res://shaders/ginkgo.gdshader"
const COLLECTIONS := {
	"Sculpt": SCULPT,
	"Terrain · Series I": {
		"01 · Glaciated alpine valley": "res://shaders/terrain/01_glacial_trough.gdshader",
		"02 · Wind-shaped dune sea": "res://shaders/terrain/02_dune_sea.gdshader",
		"03 · Layered sandstone canyon": "res://shaders/terrain/03_bedded_canyon.gdshader",
		"04 · Clay badlands": "res://shaders/terrain/04_clay_badlands.gdshader",
		"05 · Volcanic basalt coast": "res://shaders/terrain/05_basalt_headland.gdshader",
		"06 · Tropical tower karst": "res://shaders/terrain/06_tower_karst.gdshader",
		"07 · Braided glacial outwash": "res://shaders/terrain/07_braided_outwash.gdshader",
		"08 · Tidal salt marsh": "res://shaders/terrain/08_tidal_marsh.gdshader",
		"09 · Deglaciated granite slab and tarn": "res://shaders/terrain/09_granite_tarn.gdshader",
		"10 · Periglacial tundra": "res://shaders/terrain/10_polygon_tundra.gdshader",
	},
	"Terrain · Series II": {
		"11 · Meteorite impact crater": "res://shaders/terrain/11_impact_crater.gdshader",
		"12 · Folded sedimentary hogbacks": "res://shaders/terrain/12_folded_hogbacks.gdshader",
		"13 · Breached cinder cone and lava field": "res://shaders/terrain/13_scoria_breach.gdshader",
		"14 · Tropical coral atoll": "res://shaders/terrain/14_reef_pass.gdshader",
		"15 · Evaporite salar": "res://shaders/terrain/15_evaporite_salar.gdshader",
		"16 · Wind-eroded yardangs": "res://shaders/terrain/16_yardang_corridor.gdshader",
		"17 · Geothermal sinter terraces": "res://shaders/terrain/17_sinter_steps.gdshader",
		"18 · Submarine hydrothermal vents": "res://shaders/terrain/18_sulfide_vents.gdshader",
		"19 · Faulted rift escarpment": "res://shaders/terrain/19_rift_front.gdshader",
		"20 · Rock-avalanche runout": "res://shaders/terrain/20_avalanche_runout.gdshader",
	},
	"Terrain · Series III · Four seasons": {
		"21 · Spring chalk downs": "res://shaders/terrain/21_chalk_coombes.gdshader",
		"22 · Spring prairie potholes": "res://shaders/terrain/22_prairie_potholes.gdshader",
		"23 · Summer coastal redwood ravine": "res://shaders/terrain/23_redwood_ravine.gdshader",
		"24 · Summer tepui cloud forest": "res://shaders/terrain/24_tepui_cloud_forest.gdshader",
		"25 · Summer lateritic savanna": "res://shaders/terrain/25_lateritic_savanna.gdshader",
		"26 · Autumn drumlin country": "res://shaders/terrain/26_autumn_drumlins.gdshader",
		"27 · Autumn birch and peat upland": "res://shaders/terrain/27_birch_peat_upland.gdshader",
		"28 · Winter corniced ridge": "res://shaders/terrain/28_corniced_ridge.gdshader",
		"29 · Winter spruce basin and frozen lake": "res://shaders/terrain/29_spruce_ice_lake.gdshader",
		"30 · Winter sea-ice pressure ridge": "res://shaders/terrain/30_pressure_ice.gdshader",
	},
	"Volume · Series I": {
		"01 · Backlit cumulus": "res://shaders/volumes/01_backlit_cumulus.gdshader",
		"02 · Self shadowed plume": "res://shaders/volumes/02_self_shadowed_plume.gdshader",
		"03 · Moving oculus": "res://shaders/volumes/03_moving_oculus.gdshader",
		"04 · Valley inversion": "res://shaders/volumes/04_valley_inversion.gdshader",
		"05 · Vortex ring": "res://shaders/volumes/05_vortex_ring.gdshader",
		"06 · Slatted window": "res://shaders/volumes/06_slatted_window.gdshader",
		"07 · Sweeping searchlight": "res://shaders/volumes/07_sweeping_searchlight.gdshader",
		"08 · Dust devil": "res://shaders/volumes/08_dust_devil.gdshader",
		"09 · Underwater shimmer": "res://shaders/volumes/09_underwater_shimmer.gdshader",
		"10 · Eclipse shadow": "res://shaders/volumes/10_eclipse_shadow.gdshader",
	},
	"Volume · Series II": {
		"11 · Crossed aerosol beams": "res://shaders/volumes/11_crossed_aerosol_beams.gdshader",
		"12 · Chromatic extinction cells": "res://shaders/volumes/12_chromatic_extinction_cells.gdshader",
		"13 · Auroral curtain": "res://shaders/volumes/13_auroral_curtain.gdshader",
		"14 · Soot flame": "res://shaders/volumes/14_soot_flame.gdshader",
		"15 · Twilight limb": "res://shaders/volumes/15_twilight_limb.gdshader",
		"16 · Laser sheet billows": "res://shaders/volumes/16_laser_sheet_billows.gdshader",
		"17 · Embedded lantern": "res://shaders/volumes/17_embedded_lantern.gdshader",
		"18 · Mist against backdrop": "res://shaders/volumes/18_mist_against_backdrop.gdshader",
		"19 · Shock cells": "res://shaders/volumes/19_shock_cells.gdshader",
		"20 · Second scatter cloud": "res://shaders/volumes/20_second_scatter_cloud.gdshader",
	},
	"Volume · Series III": {
		"21 · Dust sheet echo": "res://shaders/volumes/21_dust_sheet_echo.gdshader",
		"22 · Two deck lidar": "res://shaders/volumes/22_two_deck_lidar.gdshader",
		"23 · Range gated fog": "res://shaders/volumes/23_range_gated_fog.gdshader",
		"24 · Pulsating dust cavity": "res://shaders/volumes/24_pulsating_dust_cavity.gdshader",
		"25 · Fluorescent dye": "res://shaders/volumes/25_fluorescent_dye.gdshader",
		"26 · Bioluminescent wake": "res://shaders/volumes/26_bioluminescent_wake.gdshader",
		"27 · Diver colour chart": "res://shaders/volumes/27_diver_colour_chart.gdshader",
		"28 · Off axis strobe": "res://shaders/volumes/28_off_axis_strobe.gdshader",
		"29 · Cirrus ice halo": "res://shaders/volumes/29_cirrus_ice_halo.gdshader",
		"30 · Plate crystal sundogs": "res://shaders/volumes/30_plate_crystal_sundogs.gdshader",
		"31 · Ice plate light pillar": "res://shaders/volumes/31_ice_plate_light_pillar.gdshader",
		"32 · Lunar corona": "res://shaders/volumes/32_lunar_corona.gdshader",
		"33 · Aircraft glory": "res://shaders/volumes/33_aircraft_glory.gdshader",
		"34 · Fogbow to rainbow": "res://shaders/volumes/34_fogbow_to_rainbow.gdshader",
		"35 · Polarized skylight": "res://shaders/volumes/35_polarized_skylight.gdshader",
		"36 · Milk pencil beam": "res://shaders/volumes/36_milk_pencil_beam.gdshader",
		"37 · Marble relief": "res://shaders/volumes/37_marble_relief.gdshader",
		"38 · Nebula pair": "res://shaders/volumes/38_nebula_pair.gdshader",
		"39 · Zodiacal dust disk": "res://shaders/volumes/39_zodiacal_dust_disk.gdshader",
		"40 · Night limb airglow": "res://shaders/volumes/40_night_limb_airglow.gdshader",
	},
	"Mechanical": {"Interleaved hinge": "res://shaders/hinge.gdshader"},
	"Leaves": {"Ginkgo leaf": GINKGO},
}
const TOOL_VIEWS := ["Gallery", "Grazing", "Cutaway", "Close-up"]
const TERRAIN_VIEWS := ["Gallery", "Close-up", "Reverse"]
const COMPONENT_IDS := {"Combined": 0, "Transmission": 1, "Scattering": 2, "Emission": 3, "Second scattering": 4}
const RESOLUTIONS := {"High · Full resolution": 1.0, "Mid · Half resolution": 0.5, "Low · Quarter resolution": 0.25}
const SETTINGS_PATH := "user://viewer.cfg"
enum Menu { STUDIES, VIEWS, RESOLUTION }

@onready var viewer: VBoxContainer = $Viewer
@onready var controls: BoxContainer = $Viewer/Panel/Controls
@onready var preview: TextureRect = %Preview
@onready var render_target: SubViewport = %Viewport
@onready var surface: ColorRect = %Surface
@onready var study: Button = %Study
@onready var wind: CheckButton = %Wind
@onready var view: Button = %View
@onready var reset: Button = %Reset
@onready var quality: Button = %Quality
@onready var fps_toggle: Button = %FpsToggle
@onready var fps_label: Label = %FpsLabel
@onready var fps_timer: Timer = %FpsTimer
@onready var volume_lighting = %VolumeLighting
@onready var terrain_detail = %TerrainDetail
@onready var picker = $Picker

var settings := ConfigFile.new()
var study_material := ShaderMaterial.new()
var selected_study: String
var view_index := 0
var view_names := TOOL_VIEWS
var selected_resolution := "High · Full resolution"
var component_view := false
var plane_view := false
var timed_animation := false
var has_wind := false
var animation_time := 0.0
var orbit := Vector2.ZERO
var active_finger := -1
var mouse_dragging := false
var menu := Menu.STUDIES

func _ready() -> void:
	preview.texture = render_target.get_texture()
	surface.material = study_material
	study.pressed.connect(_open_picker.bind(Menu.STUDIES))
	view.pressed.connect(_open_picker.bind(Menu.VIEWS))
	quality.pressed.connect(_open_picker.bind(Menu.RESOLUTION))
	picker.chosen.connect(_choose)
	picker.dismissed.connect(_close_picker)
	reset.pressed.connect(_set_orbit.bind(Vector2.ZERO))
	wind.toggled.connect(_set_wind)
	preview.gui_input.connect(_on_preview_input)
	preview.resized.connect(_resize_preview)
	get_window().size_changed.connect(_resize_preview.call_deferred)
	fps_timer.timeout.connect(_update_fps)
	if settings.load(SETTINGS_PATH) == OK:
		var saved = settings.get_value("display", "resolution", selected_resolution)
		if saved in RESOLUTIONS:
			selected_resolution = saved
	fps_toggle.button_pressed = settings.get_value("display", "show_fps", false) == true
	_set_fps_visible(fps_toggle.button_pressed)
	fps_toggle.toggled.connect(_toggle_fps)
	quality.text = selected_resolution.get_slice(" · ", 0) + " res  ▾"
	_select_study(SCULPT.keys()[0])

func _toggle_fps(enabled: bool) -> void:
	settings.set_value("display", "show_fps", enabled)
	settings.save(SETTINGS_PATH)
	_set_fps_visible(enabled)

func _set_fps_visible(enabled: bool) -> void:
	fps_label.visible = enabled
	if enabled:
		_update_fps()
		fps_timer.start()
	else:
		fps_timer.stop()

func _update_fps() -> void:
	fps_label.text = "%d FPS" % Engine.get_frames_per_second()

func _open_picker(which: Menu) -> void:
	terrain_detail.cancel()
	active_finger = -1
	mouse_dragging = false
	menu = which
	viewer.hide()
	render_target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if menu == Menu.VIEWS:
		picker.open("Light component" if component_view else "Camera view", {"": view_names}, view_names[view_index], false)
	elif menu == Menu.RESOLUTION:
		picker.open("Render resolution", {"": RESOLUTIONS.keys()}, selected_resolution, false)
	else:
		var groups := {}
		for group in COLLECTIONS:
			groups[group] = COLLECTIONS[group].keys()
		picker.open("Choose a study", groups, selected_study, true)

func _close_picker() -> void:
	picker.hide()
	viewer.show()
	if wind.visible and wind.button_pressed:
		render_target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if menu == Menu.VIEWS:
		view.grab_focus()
	elif menu == Menu.RESOLUTION:
		quality.grab_focus()
	else:
		study.grab_focus()
	_resize_preview()

func _choose(label: String) -> void:
	_close_picker()
	if menu == Menu.VIEWS:
		_set_view(view_names.find(label))
	elif menu == Menu.RESOLUTION:
		selected_resolution = label
		quality.text = label.get_slice(" · ", 0) + " res  ▾"
		settings.set_value("display", "resolution", label)
		settings.save(SETTINGS_PATH)
		_resize_preview()
	else:
		_select_study(label)

func _set_view(index: int) -> void:
	view_index = index
	if component_view:
		view.text = "Layers  ▾"
		view.tooltip_text = view_names[index]
		study_material.set_shader_parameter("uComponent", COMPONENT_IDS[view_names[index]])
		_redraw()
	else:
		view.text = "%s  ▾" % view_names[index]
		view.tooltip_text = "Camera view"
		study_material.set_shader_parameter("uView", index)
		_set_orbit(Vector2.ZERO)

func _select_study(label: String) -> void:
	var path: String
	for group in COLLECTIONS.values():
		if group.has(label):
			path = group[label]
			break
	selected_study = label
	study.text = "%s  ▾" % label
	study_material.shader = load(path)
	var is_terrain := path.begins_with("res://shaders/terrain/")
	terrain_detail.select(path.get_base_dir().path_join("original").path_join(path.get_file()) if is_terrain else "", study_material)
	if is_terrain:
		var field_path := path.get_base_dir().path_join("maps").path_join(path.get_file().get_basename() + ".res")
		var elevations: Image = load(field_path)
		var bounds: Image = load(field_path.get_basename() + "_bounds.res")
		study_material.set_shader_parameter("height_field", ImageTexture.create_from_image(elevations))
		study_material.set_shader_parameter("height_bounds", ImageTexture.create_from_image(bounds))
	else:
		study_material.set_shader_parameter("height_field", null)
		study_material.set_shader_parameter("height_bounds", null)
	var is_volume := path.begins_with("res://shaders/volumes/")
	var volume_number := path.get_file().left(2).to_int() if is_volume else 0
	plane_view = volume_number > 20
	var uniform_names := []
	for uniform_info in study_material.shader.get_shader_uniform_list():
		uniform_names.append(String(uniform_info.name))
	if "plant_roots" in uniform_names:
		var root_path := path.get_base_dir().path_join("maps").path_join(path.get_file().get_basename() + "_roots.res")
		study_material.set_shader_parameter("plant_roots", ImageTexture.create_from_image(load(root_path)))
	else:
		study_material.set_shader_parameter("plant_roots", null)
	if "phaseTable" in uniform_names:
		var table: Image = load("res://shaders/volumes/phase_table.res")
		study_material.set_shader_parameter("phaseTable", ImageTexture.create_from_image(table))
	else:
		study_material.set_shader_parameter("phaseTable", null)
	volume_lighting.configure(study_material, "lightField" in uniform_names, "bounceField" in uniform_names)
	component_view = "uComponent" in uniform_names
	var next_views := TERRAIN_VIEWS if is_terrain else TOOL_VIEWS
	if component_view:
		next_views = volume_components(volume_number)
	if component_view or next_views != view_names:
		view_index = 0
	view_names = next_views
	view.visible = component_view or "uView" in uniform_names
	if view.visible:
		_set_view(view_index)
	timed_animation = (is_terrain or is_volume) and "uTime" in uniform_names
	has_wind = "uWindStrength" in uniform_names
	wind.visible = has_wind or timed_animation
	wind.text = "Play" if is_volume else ("Wind" if has_wind else "Water")
	wind.set_pressed_no_signal(false)
	animation_time = 1.4 if is_volume else 0.0
	_set_orbit(Vector2.ZERO)
	_resize_preview()
	_set_wind(wind.visible and wind.button_pressed)

func volume_components(number: int) -> Array:
	var names := ["Combined"]
	if number <= 20:
		names.append("Transmission")
	if (number > 10 and number <= 20 and number not in [13, 19]) or number == 38:
		names.append("Scattering")
	if number in [13, 14, 19, 38]:
		names.append("Emission")
	if number == 20:
		names.append("Second scattering")
	return names

func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and active_finger == -1:
			active_finger = event.index
		elif not event.pressed and active_finger == event.index:
			active_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == active_finger:
			_drag(event.relative)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_dragging = event.pressed
	elif event is InputEventMouseMotion and mouse_dragging and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag(event.relative)
		else:
			mouse_dragging = false

func _drag(delta: Vector2) -> void:
	var sensitivity := PI / maxf(1.0, minf(preview.size.x, preview.size.y))
	_set_orbit(orbit + Vector2(-delta.x, delta.y) * sensitivity)

func _set_orbit(value: Vector2) -> void:
	if plane_view:
		orbit = value.clamp(Vector2(-1.5, -1.25), Vector2(1.5, 1.25))
	else:
		orbit = Vector2(wrapf(value.x, -PI, PI), clampf(value.y, -1.25, 1.25))
	volume_lighting.update_camera(orbit)
	study_material.set_shader_parameter("uOrbit", orbit)
	reset.disabled = orbit.is_zero_approx()
	_redraw()

func _resize_preview() -> void:
	controls.vertical = size.x < 520.0
	if preview.size.x < 1.0 or preview.size.y < 1.0:
		return
	# The root fills the window in logical canvas units. Its client size is
	# the drawable pixel size, including the stretch applied on high-DPI phones.
	var scale_to_screen := Vector2(get_window().size) / size.max(Vector2.ONE)
	var pixels := preview.size * scale_to_screen * float(RESOLUTIONS[selected_resolution])
	render_target.size = Vector2i(pixels.round()).max(Vector2i(2, 2))
	study_material.set_shader_parameter("uResolution", Vector2(render_target.size))
	_redraw()

func _redraw() -> void:
	if viewer.visible and not (wind.visible and wind.button_pressed):
		terrain_detail.restart()
	if render_target.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		render_target.render_target_update_mode = SubViewport.UPDATE_ONCE

func _set_wind(enabled: bool) -> void:
	if has_wind:
		study_material.set_shader_parameter("uWindStrength", 0.7 if enabled else 0.0)
	if timed_animation:
		study_material.set_shader_parameter("uTime", animation_time)
		volume_lighting.update_time(animation_time)
	set_process(enabled and timed_animation)
	render_target.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_ONCE
	if enabled:
		terrain_detail.cancel()
	elif viewer.visible:
		terrain_detail.restart()

func _process(delta: float) -> void:
	if picker.visible:
		return
	animation_time += delta
	volume_lighting.update_time(animation_time)
	study_material.set_shader_parameter("uTime", animation_time)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		active_finger = -1
		mouse_dragging = false
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(picker) and picker.visible:
			_close_picker()
		else:
			get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if picker.visible and event.is_action_pressed("ui_cancel"):
		_close_picker()
		get_viewport().set_input_as_handled()
