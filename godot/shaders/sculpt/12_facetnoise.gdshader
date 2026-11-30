shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/12_facetnoise.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * 2.2;
    FacetNoise r = facetNoise(vec3(p,.31),facetNoiseSpec());
    vec3 normal = normalize(vec3(-r.grad.xy*.75,1.));
    vec3 gold = vec3(.96,.72,.29)*(.84+.16*r.id);
    COLOR = vec4(studioColor(normal,gold,.98),1.);
}
