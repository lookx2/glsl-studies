shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/04_mudcrack.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * 3.1;
    MudCrack m = mudCrack(p, mudCrackSpec());
    vec3 dry = mix(vec3(.55,.43,.29), vec3(.79,.68,.49), m.plate);
    vec3 silt = mix(dry, vec3(.22,.17,.13), clamp(m.crack,0.,1.));
    COLOR = vec4(lightRelief(p, m.h, silt, .13), 1.);
}
