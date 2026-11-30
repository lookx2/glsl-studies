shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/09_strata.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * .78;
    Strata r = strata(vec3(p, .18), strataSpec());
    vec3 bed = mix(vec3(.42,.28,.17),vec3(.86,.65,.44),r.bed);
    bed *= .82 + .18*r.lamina;
    COLOR = vec4(lightRelief(p, .08*r.push, bed, .13), 1.);
}
