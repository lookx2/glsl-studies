shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/11_claystrips.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = screenChart(UV);
    vec2 p = uv * vec2(1.30,1.06);
    float z = sqrt(max(.0001,1.-dot(p,p)));
    vec3 n = specimenPoint(normalize(vec3(p,z)));
    vec3 flow = normalize(cross(vec3(.2,1.,.15),n));
    ClayStrips r = clayStrips(n*8.,flow,n,clayStripsSpec());
    vec3 clay = vec3(.73,.55,.41)*(.84+.16*r.id);
    vec3 lit = lightRelief(p,z+.028*r.h,clay,.20);
    COLOR = vec4(mix(lit,backdrop(UV),smoothstep(.994,1.,length(p))),1.);
}
