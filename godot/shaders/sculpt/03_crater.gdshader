shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/03_crater.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * 1.5;
    CraterFieldSpec field = craterFieldSpec();
    field.octaves = 3;
    Crater small = craterField(p * 2., field);
    Crater basin = crater(p - vec2(.08,.04), .72, .14, 7., craterSpec());
    float h = craterStamp(.5 * small.h + .05*fbm(p*5.), basin);
    vec3 dust = vec3(.53,.51,.48) * (.86 + .13*small.fresh + .16*basin.rays);
    COLOR = vec4(lightRelief(p, h, dust, .12), 1.);
}
