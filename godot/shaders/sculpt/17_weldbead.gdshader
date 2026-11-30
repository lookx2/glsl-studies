shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/17_weldbead.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    // View along the bisector of two perpendicular steel plates. Solve for
    // the surface of the fillet along the bisector, keeping the toes in view.
    vec2 p = vec2(uv.x*.59, uv.y*.23);
    float h = abs(p.y)+.17;
    WeldBeadSpec s = weldBeadSpec();
    WeldBead weld;
    for(int i=0;i<18;i++) {
        weld = weldBead((h+p.y)*.7071,(h-p.y)*.7071,p.x,s);
        h -= weld.d;
        if(abs(weld.d)<.00005) break;
    }
    vec3 steel = mix(vec3(.45,.49,.52),vec3(.40,.32,.43),weld.haz);
    vec3 metal = mix(steel,vec3(.70,.66,.56),weld.bead);
    COLOR = vec4(lightRelief(p,h,metal,.88),1.);
}
