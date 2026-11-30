# Regenerate terrain height and sunlight textures with Godot's GLES renderer.
# godot --path godot --rendering-driver opengl3_es --script ../tools/bake_terrain.gd
extends SceneTree

const TERRAIN := "res://shaders/terrain/"
const MAP_SIZE := Vector2i(1024, 1024)
const FIELD_INCLUDE := '#include "heightfield.gdshaderinc"'
const HEIGHT_PASS := """
void fragment() {
  float h = proceduralHeight(fieldPosition(UV));
  uint bits = packHalf2x16(vec2(h, 0.));
  COLOR = vec4(float(bits & 255u), float((bits >> 8u) & 255u), 0., 255.) / 255.;
}
"""
const SUN_PASS := """
void fragment() {
  vec2 p = fieldPosition(UV);
  float visibility = traceShadow(vec3(p.x, height(p), p.y), normalize(SUN));
  COLOR = vec4(vec3(visibility), 1.);
}
"""

const ROOT_SIZE := Vector2i(128, 256)
const ROOT_PASS := """
void fragment() {
  vec2 cell = floor(UV * vec2(float(ROOT_GRID_SIDE), float(2 * ROOT_GRID_SIDE)));
  bool tree = cell.y >= float(ROOT_GRID_SIDE);
  if (tree) cell.y -= float(ROOT_GRID_SIDE);
  uint bits = packHalf2x16(vec2(plantElevation(ROOT_GRID_ORIGIN + cell, tree), 0.0));
  COLOR = vec4(float(bits & 255u), float((bits >> 8u) & 255u), 0.0, 255.0) / 255.0;
}
"""

func _initialize() -> void:
	call_deferred("bake")

func draw_map(viewport: SubViewport, material: ShaderMaterial, code: String) -> Image:
	var shader := Shader.new()
	shader.code = code
	material.shader = shader
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	await RenderingServer.frame_post_draw
	return viewport.get_texture().get_image()

# A level-zero bound encloses four terrain cells per axis, including the
# shared corner on the far edge. Every coarser texel encloses four children.
static func save_bounds(heights: Image, path: String) -> Error:
	var size := heights.get_width() / 4
	var bounds := Image.create_empty(size, size, false, Image.FORMAT_RH)
	for y in size:
		for x in size:
			var peak := -INF
			for j in range(y * 4, mini(y * 4 + 5, heights.get_height())):
				for i in range(x * 4, mini(x * 4 + 5, heights.get_width())):
					peak = maxf(peak, heights.get_pixel(i, j).r)
			bounds.set_pixel(x, y, Color(peak, 0., 0.))
	var chain := bounds.get_data()
	while bounds.get_width() > 1:
		var side := bounds.get_width() / 2
		var next := Image.create_empty(side, side, false, Image.FORMAT_RH)
		for y in side:
			for x in side:
				var left := 2 * x
				var top := 2 * y
				var upper := maxf(bounds.get_pixel(left, top).r, bounds.get_pixel(left + 1, top).r)
				var lower := maxf(bounds.get_pixel(left, top + 1).r, bounds.get_pixel(left + 1, top + 1).r)
				next.set_pixel(x, y, Color(maxf(upper, lower), 0., 0.))
		chain.append_array(next.get_data())
		bounds = next
	var pyramid := Image.create_from_data(size, size, true, Image.FORMAT_RH, chain)
	return ResourceSaver.save(pyramid, path, ResourceSaver.FLAG_COMPRESS)

func bake() -> void:
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.size = MAP_SIZE
	root.add_child(viewport)
	var canvas := ColorRect.new()
	canvas.size = MAP_SIZE
	var material := ShaderMaterial.new()
	canvas.material = material
	viewport.add_child(canvas)
	var paths := OS.get_cmdline_user_args()
	if paths.is_empty():
		paths = DirAccess.get_files_at(TERRAIN)
	for file in paths:
		if not file.ends_with(".gdshader"):
			continue
		var code := FileAccess.get_file_as_string(TERRAIN + file)
		code = code.left(code.find(FIELD_INCLUDE) + FIELD_INCLUDE.length())
		code = code.replace("render_mode unshaded;", "render_mode unshaded;\n#define BAKE_TERRAIN")
		code = code.replace('#include "', '#include "' + TERRAIN)
		var elevations := await draw_map(viewport, material, code + HEIGHT_PASS)
		# GLES renders to RGBA8. Reinterpret the packed half-float bits so the GPU
		# can interpolate signed elevations directly, including across byte boundaries.
		elevations.convert(Image.FORMAT_RG8)
		var heights := Image.create_from_data(MAP_SIZE.x, MAP_SIZE.y, false, Image.FORMAT_RH, elevations.get_data())
		var field := ImageTexture.create_from_image(heights)
		material.set_shader_parameter("height_field", field)
		var shadows := await draw_map(viewport, material, code + SUN_PASS)
		var result := Image.create_empty(MAP_SIZE.x, MAP_SIZE.y, false, Image.FORMAT_RGH)
		var lowest := INF
		var highest := -INF
		for y in MAP_SIZE.y:
			for x in MAP_SIZE.x:
				var elevation := heights.get_pixel(x, y).r
				lowest = minf(lowest, elevation)
				highest = maxf(highest, elevation)
				result.set_pixel(x, y, Color(elevation, shadows.get_pixel(x, y).r, 0.))
		var path := TERRAIN + "maps/" + file.get_basename() + ".res"
		if not (is_finite(lowest) and is_finite(highest) and lowest < highest) or ResourceSaver.save(result, path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Heightfield bake failed for " + file)
			quit(1)
			return
		if save_bounds(result, path.get_basename() + "_bounds.res") != OK:
			push_error("Could not save terrain bounds for " + file)
			quit(1)
			return
		if "#define BAKE_PLANT_ROOTS" in code:
			viewport.size = ROOT_SIZE
			canvas.size = ROOT_SIZE
			var packed := await draw_map(viewport, material, code + ROOT_PASS)
			packed.convert(Image.FORMAT_RG8)
			var roots := Image.create_from_data(ROOT_SIZE.x, ROOT_SIZE.y, false, Image.FORMAT_RH, packed.get_data())
			var limits := Vector2(INF, -INF)
			for y in ROOT_SIZE.y:
				for x in ROOT_SIZE.x:
					var h := roots.get_pixel(x, y).r
					if not is_finite(h):
						push_error("Non-finite plant elevation for " + file)
						quit(1)
						return
					limits = Vector2(minf(limits.x, h), maxf(limits.y, h))
			if limits.x >= limits.y:
				push_error("Invalid plant elevations for " + file)
				quit(1)
				return
			if ResourceSaver.save(roots, path.get_basename() + "_roots.res", ResourceSaver.FLAG_COMPRESS) != OK:
				push_error("Could not save vegetation roots for " + file)
				quit(1)
				return
			viewport.size = MAP_SIZE
			canvas.size = MAP_SIZE
		print("Baked ", file)
	quit()
