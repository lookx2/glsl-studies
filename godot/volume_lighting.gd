extends Node

# Render the light transport once per voxel, then interpolate it on the camera rays.
# Nested viewports ensure the sun field is ready before the bounce and camera passes.
const FIELD_SIZE := Vector2i(256, 128)
var light: SubViewport
var bounce: SubViewport
var animated_light := true
var field_time := -INF

func make_pass(parent: Node, source: Shader, define: String) -> SubViewport:
	var target := SubViewport.new()
	target.size = FIELD_SIZE
	target.disable_3d = true
	target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(target)
	var shader := Shader.new()
	shader.code = "#define " + define + "\n" + source.code
	var material := ShaderMaterial.new()
	material.shader = shader
	var surface := ColorRect.new()
	surface.size = FIELD_SIZE
	surface.material = material
	target.add_child(surface)
	return target

func pass_material(target: SubViewport) -> ShaderMaterial:
	return target.get_child(0).material

func configure(material: ShaderMaterial, needs_light: bool, needs_bounce: bool, changes_with_time: bool) -> void:
	animated_light = changes_with_time
	field_time = -INF
	material.set_shader_parameter("lightField", null)
	material.set_shader_parameter("bounceField", null)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	light = null
	bounce = null
	if needs_bounce:
		bounce = make_pass(self, material.shader, "VOLUME_BOUNCE_PASS")
		material.set_shader_parameter("bounceField", bounce.get_texture())
	if needs_light:
		light = make_pass(bounce if bounce else self, material.shader, "VOLUME_LIGHT_PASS")
		material.set_shader_parameter("lightField", light.get_texture())
		if bounce:
			pass_material(bounce).set_shader_parameter("lightField", light.get_texture())

func update_time(seconds: float) -> void:
	if seconds == field_time:
		return
	if light and (animated_light or field_time == -INF):
		pass_material(light).set_shader_parameter("uTime", seconds)
		light.render_target_update_mode = SubViewport.UPDATE_ONCE
	if bounce:
		pass_material(bounce).set_shader_parameter("uTime", seconds)
		bounce.render_target_update_mode = SubViewport.UPDATE_ONCE

	field_time = seconds

func update_camera(orbit: Vector2) -> void:
	if bounce:
		pass_material(bounce).set_shader_parameter("uOrbit", orbit)
		bounce.render_target_update_mode = SubViewport.UPDATE_ONCE
