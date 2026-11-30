shader_type canvas_item;
render_mode unshaded;

#include "lib/00_common.gdshaderinc"
#include "lib/07_knurl.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    float x = uv.x / .67;
    float z = sqrt(max(.0001, 1. - x*x));
    vec2 chart = vec2(atan(x,z)*.48, .5 + uv.y*.64);
    Knurl k = knurl(chart, knurlSpec());
    vec3 steel = vec3(.67,.71,.74) * (.79 + .21*k.crest);
    vec3 color = lightRelief(uv, z*.67 + k.h*1.4, steel, .95);
    COLOR = vec4(mix(color, backdrop(UV), smoothstep(.993,1.,abs(x))), 1.);
}
