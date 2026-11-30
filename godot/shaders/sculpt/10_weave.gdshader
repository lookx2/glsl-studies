shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/10_weave.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = rot2(.37) * uv * 15.;
    Weave r = weave(p, weaveSpec());
    vec3 yarn = mix(vec3(.72,.70,.59),vec3(.16,.26,.44), r.warp);
    COLOR = vec4(lightRelief(p, r.h, yarn*(.65+.35*r.occ), .25), 1.);
}
