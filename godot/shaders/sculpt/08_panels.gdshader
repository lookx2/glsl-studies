shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/08_panels.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = rot2(.16) * uv * .93 + vec2(.62,.4);
    Panels r = panels(p, panelsSpec());
    vec3 sheet = mix(vec3(.37,.41,.45),vec3(.69,.74,.77),r.id);
    sheet *= 1.0 - .53*r.gap - .22*r.cavity;
    COLOR = vec4(lightRelief(p, r.h, sheet, .54), 1.);
}
