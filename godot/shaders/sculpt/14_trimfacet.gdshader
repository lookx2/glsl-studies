shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/14_trimfacet.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = screenChart(UV);
    vec2 p = uv * 1.1;
    vec3 col = backdrop(UV);
    float t = 1.2;
    bool found = false;
    if(dot(p,p)<1.) {
        t = sqrt(1.0-dot(p,p));
        TrimFacetSpec s = trimFacetSpec();
        s.angle = .47;
        for(int i=0;i<64;i++) {
            vec3 point = specimenPoint(vec3(p,t));
            TrimFacet r = trimFacet(length(point)-1.,point,normalize(point),s);
            if(r.d < .0003) {
                found = true;
                break;
            }
            t -= max(.0002,r.d*.9);
            if(t < -1.) break;
        }
    }
    vec3 stone = vec3(.58,.58,.55)*(.94+.06*vnoise(specimenPoint(vec3(p,t))*70.));
    vec3 lit = lightRelief(p,t,stone,.25);
    if(found) col = lit;
    COLOR = vec4(col,1.);
}
