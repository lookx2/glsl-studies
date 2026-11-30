extends VBoxContainer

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
const MAX_RENDER_EDGE := 480.0

@onready var preview: TextureRect = $Preview
@onready var render_target: SubViewport = $Preview/Viewport
@onready var surface: ColorRect = $Preview/Viewport/Surface
@onready var study: OptionButton = $Panel/Controls/Study
@onready var wind: CheckButton = $Panel/Controls/Wind
@onready var view: OptionButton = $Panel/Controls/View

var study_material := ShaderMaterial.new()

func _ready() -> void:
	preview.texture = render_target.get_texture()
	surface.material = study_material
	study.add_separator("Sculpt")
	for label in SCULPT:
		_add_study(label, SCULPT[label])
	study.add_separator("Mechanical and leaves")
	_add_study("Interleaved hinge", "res://shaders/hinge.gdshader")
	_add_study("Ginkgo leaf", GINKGO)
	for label in ["Gallery", "Grazing", "Cutaway", "Close-up"]:
		view.add_item(label)
	view.item_selected.connect(_set_view)
	study.item_selected.connect(_select_study)
	wind.toggled.connect(_set_wind)
	preview.resized.connect(_resize_preview)
	study.select(1)
	_select_study(study.selected)

func _add_study(label: String, path: String) -> void:
	study.add_item(label)
	study.set_item_metadata(study.item_count - 1, path)

func _set_view(index: int) -> void:
	study_material.set_shader_parameter("uView", index)
	render_target.render_target_update_mode = SubViewport.UPDATE_ONCE

func _select_study(index: int) -> void:
	var path: String = study.get_item_metadata(index)
	var is_ginkgo := path == GINKGO
	study_material.shader = load(path)
	view.visible = study_material.shader.get_shader_uniform_list().any(
		func(parameter: Dictionary) -> bool: return parameter.name == "uView"
	)
	if view.visible:
		_set_view(view.selected)
	wind.visible = is_ginkgo
	_resize_preview()
	_set_wind(is_ginkgo and wind.button_pressed)

func _resize_preview() -> void:
	if preview.size.x < 1.0 or preview.size.y < 1.0:
		return
	var scale_factor := minf(1.0, MAX_RENDER_EDGE / maxf(preview.size.x, preview.size.y))
	render_target.size = Vector2i((preview.size * scale_factor).round()).max(Vector2i.ONE)
	study_material.set_shader_parameter("uResolution", Vector2(render_target.size))
	if render_target.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		render_target.render_target_update_mode = SubViewport.UPDATE_ONCE

func _set_wind(enabled: bool) -> void:
	if wind.visible:
		study_material.set_shader_parameter("uWindStrength", 0.7 if enabled else 0.0)
	render_target.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_ONCE
