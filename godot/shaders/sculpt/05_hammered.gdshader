shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/05_hammered.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = screenChart(UV);
    vec2 p = uv * 1.10;
    float z = sqrt(max(.0001, 1.0 - dot(p,p)));
    vec3 dome = normalize(vec3(p.x, p.y, z));
    Hammered h = hammered(specimenPoint(dome), hammeredSpec());
    vec3 copper = vec3(.80,.43,.29) * (.88 + .12*h.id);
    vec3 metal = lightRelief(p, z + .032*h.h, copper, .96);
    COLOR = vec4(mix(metal, backdrop(UV), smoothstep(.995,1.0,length(p))), 1.);
}
