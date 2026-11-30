# Run from the repository with godot --headless --path godot --script ../tools/bake_volume_tables.gd
extends SceneTree

const WIDTH := 2048
const OUTPUT := "res://shaders/volumes/phase_table.res"
const SOURCE := "../volumes/lib/"
const INDICES := [1.307, 1.311, 1.317]

func transmission(cos_i: float, cos_t: float, index: float) -> float:
	var rs := (cos_i - index * cos_t) / maxf(cos_i + index * cos_t, 1e-8)
	var rp := (index * cos_i - cos_t) / maxf(index * cos_i + cos_t, 1e-8)
	return 1.0 - 0.5 * (rs * rs + rp * rp)

# The two ice studies use fixed prism widths. Integrate the source's 256 incident
# directions at each table angle once, preserving separate RGB refractive indices.
func prism_row(image: Image, row: int, blur: float) -> void:
	var profile := PackedFloat32Array()
	profile.resize(3 * WIDTH)
	for sample_index in 256:
		var incidence := asin((float(sample_index) + .5) / 256.0)
		for channel in 3:
			var index: float = INDICES[channel]
			var entry := asin(sin(incidence) / index)
			var exit_angle := PI / 3.0 - entry
			var exit_sine := index * sin(exit_angle)
			if exit_sine >= 1.0:
				continue
			var deviation := incidence + asin(exit_sine) - PI / 3.0
			var weight := transmission(cos(incidence), cos(entry), index)
			weight *= transmission(cos(exit_angle), sqrt(1.0 - exit_sine * exit_sine), 1.0 / index)
			for x in WIDTH:
				var angle := (PI * .5) * x / (WIDTH - 1.0)
				var distance := (angle - deviation) / blur
				profile[3 * x + channel] += weight * exp(-distance * distance) / (256.0 * blur)
	for x in WIDTH:
		image.set_pixel(x, row, Color(profile[3 * x], profile[3 * x + 1], profile[3 * x + 2]))

func copy_droplet_table(image: Image, row: int, source: String, table: String, count: int) -> bool:
	var start := source.find("const vec3 " + table + "[")
	if start < 0:
		return false
	var end := source.find(";", start)
	var entries := RegEx.create_from_string("vec3\\(([^()]+)\\)").search_all(source.substr(start, end - start))
	if entries.size() != count:
		return false
	for x in count:
		var channels := entries[x].get_string(1).split(",")
		image.set_pixel(x, row, Color(channels[0].to_float(), channels[1].to_float(), channels[2].to_float()))
	return true

func _initialize() -> void:
	var image := Image.create_empty(WIDTH, 5, false, Image.FORMAT_RGBH)
	prism_row(image, 0, .012)
	prism_row(image, 1, .008)
	var base := ProjectSettings.globalize_path("res://").path_join(SOURCE)
	var glory := FileAccess.get_file_as_string(base.path_join("33_aircraft_glory.glsl"))
	var bow := FileAccess.get_file_as_string(base.path_join("34_fogbow_to_rainbow.glsl"))
	var valid := copy_droplet_table(image, 2, glory, "gloryPhase", 151)
	valid = copy_droplet_table(image, 3, bow, "smallDrops", 241) and valid
	valid = copy_droplet_table(image, 4, bow, "largeDrops", 241) and valid
	if not valid or ResourceSaver.save(image, OUTPUT, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Could not bake the volume phase functions")
		quit(1)
		return
	quit()
