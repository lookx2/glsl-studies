shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/16_damgroove.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * 1.08;
    DamGrooveSpec s = damGrooveSpec();
    DamStroke spiral = damSpiral(p,vec2(0.),.10,.19,3.);
    DamGroove r = damGroove(damSurface(0.),spiral,s);
    r = damGroove(r,damArc(p,vec2(0.),.80,0.,TAU),s);
    vec3 brass = vec3(.76,.50,.31)*(.95+.05*vnoise(p*85.));
    vec3 lit = lightRelief(p,r.h,brass*(1.-.23*r.groove),.61);
    COLOR = vec4(mix(lit,backdrop(UV),smoothstep(.90,.91,length(p))),1.);
}
