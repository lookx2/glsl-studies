extends SubViewport

# The source shaders trace many samples per pixel. Keep the interactive frame
# visible while drawing the original into a separate viewport in small strips.
const SETTLE_MSEC := 120
const INITIAL_PIXELS := 4096
const MAX_PIXELS := 24576

@onready var tile: ColorRect = $Tile
@onready var preview := get_parent() as TextureRect
@onready var interactive: SubViewport = %Viewport
var shader_path := ""
var fast_material: ShaderMaterial
var tile_material := ShaderMaterial.new()
var start_at_msec := 0
var awaiting_draw := false
var next_row := 0
var pixel_budget := INITIAL_PIXELS

func _ready() -> void:
	tile.material = tile_material
	RenderingServer.frame_post_draw.connect(_frame_drawn)
	set_process(false)

func select(path: String, material: ShaderMaterial) -> void:
	shader_path = path
	fast_material = material
	tile_material.shader = null
	if path.is_empty():
		size = Vector2i(2, 2)

func cancel() -> void:
	set_process(false)
	awaiting_draw = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	if preview.texture != interactive.get_texture():
		preview.texture = interactive.get_texture()

func restart() -> void:
	cancel()
	if not shader_path.is_empty():
		start_at_msec = Time.get_ticks_msec() + SETTLE_MSEC
		next_row = 0
		pixel_budget = INITIAL_PIXELS
		set_process(true)

func _process(delta: float) -> void:
	if awaiting_draw:
		return
	if start_at_msec > 0:
		if Time.get_ticks_msec() < start_at_msec:
			return
		start_at_msec = 0
		size = interactive.size
		if tile_material.shader == null:
			tile_material.shader = load(shader_path)
		if tile_material.shader == null or tile_material.shader.get_shader_uniform_list().is_empty():
			cancel()
			return
		# Carry every camera, animation and lighting uniform supported by the original.
		for uniform_info in tile_material.shader.get_shader_uniform_list():
			var param: StringName = uniform_info.name
			tile_material.set_shader_parameter(param, fast_material.get_shader_parameter(param))
		tile_material.set_shader_parameter("uResolution", Vector2(size))
	elif next_row >= size.y:
		# The previous strip has finished drawing. Publish the complete frame together.
		preview.texture = get_texture()
		set_process(false)
		return
	elif delta > 0.032:
		pixel_budget = maxi(1024, pixel_budget / 2)
	elif delta < 0.020:
		pixel_budget = mini(MAX_PIXELS, pixel_budget + 2048)

	var rows := mini(size.y - next_row, maxi(1, pixel_budget / size.x))
	tile.position = Vector2(0, next_row)
	tile.size = Vector2(size.x, rows)
	next_row += rows
	awaiting_draw = true
	render_target_update_mode = SubViewport.UPDATE_ONCE

func _frame_drawn() -> void:
	awaiting_draw = false
