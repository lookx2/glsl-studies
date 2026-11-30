shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/12_facetnoise.gdshaderinc"
#include "lib/18_peellayer.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * .80;
    float exposure = .5+.28*sin(p.y*3.)+.15*fbm(p*4.);
    PeelLayer r = peelLayer(.006,vec3(p.x,.006,p.y),exposure,peelLayerSpec());
    vec3 rust = mix(vec3(.32,.13,.07),vec3(.62,.32,.17),vnoise(p*46.));
    vec3 paint = r.coat>1.5 ? vec3(.18,.52,.52) : vec3(.55,.35,.23);
    vec3 pigment = mix(paint,rust,clamp(r.rust,0.,1.));
    COLOR = vec4(lightRelief(p,r.lift-r.d,pigment,.42),1.);
}
