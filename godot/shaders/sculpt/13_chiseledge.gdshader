shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/12_facetnoise.gdshaderinc"
#include "lib/13_chiseledge.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = screenChart(UV);
    vec3 eye = orbitEye(vec3(1.8,1.35,2.6), -1.5);
    vec3 view = normalize(-eye), right = normalize(cross(view,vec3(0.,1.,0.)));
    vec3 up = cross(right,view);
    vec3 origin = eye + (right*uv.x + up*uv.y)*1.23;
    vec3 extent = vec3(.83,.53,.64);
    vec3 a = (-extent-origin)/view, b = (extent-origin)/view;
    vec3 front = min(a,b), back = max(a,b);
    float t = max(front.x,max(front.y,front.z));
    float end = min(back.x,min(back.y,back.z));
    vec3 pigment = vec3(.75,.72,.62);
    bool found = false;
    if (t < end) {
        ChiselEdgeSpec edge = chiselEdgeSpec();
        edge.flake = .11;
        edge.flakeCover = .76;
        ChiselFaceSpec face = chiselFaceSpec();
        for (int i=0; i<56; i++) {
            vec3 p = origin + t*view;
            Chisel r = chiselBox(p,extent,edge,face);
            if (r.d<.0006) {
                found = true;
                pigment *= .88 + .12*r.fresh - .25*r.cavity + .06*r.tool;
                break;
            }
            t += max(.0003,r.d*.78);
            if(t>end) break;
        }
    }
    vec3 point = origin + t*view;
    vec3 normal = normalize(cross(dFdx(point),dFdy(point)));
    normal = faceforward(normal,view,normal);
    float light = .45 + .55*max(dot(normal,normalize(vec3(-.46,.8,.6))),0.);
    COLOR = vec4(found ? pigment * light : backdrop(UV),1.);
}
