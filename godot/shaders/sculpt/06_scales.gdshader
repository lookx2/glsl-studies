shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/06_scales.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * vec2(7., 9.);
    Scales r = scales(p, scalesSpec());
    float marking = fbm(r.anchor * .21);
    vec3 hide = mix(vec3(.24,.20,.14), vec3(.72,.61,.41), smoothstep(.43,.55,marking));
    COLOR = vec4(lightRelief(p, r.h * 1.8, hide * (.85 + .15*r.id), .32), 1.);
}
