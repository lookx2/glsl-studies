shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/20_wrinkle.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * 4.2;
    WrinkleSpec s = wrinkleSpec();
    s.gather[0] = vec4(.1,-.08,1.,12.);
    s.swirl = .55;
    Wrinkle r = wrinkle(p,s);
    vec3 n = normalize(vec3(-r.grad,1.0));
    vec3 satin = vec3(.63,.23,.31)*(.85+.15*r.warp);
    COLOR = vec4(studioColor(n,satin,.8),1.);
}
