shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/15_fracture.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = screenChart(UV);
    vec2 p = uv * 1.10;
    float z = sqrt(max(.0001,1.-dot(p,p)));
    vec3 point = specimenPoint(vec3(p,z));
    FractureSpec s = fractureSpec();
    s.levels = 2;
    s.explode = .026;
    s.spin = .045;
    FractureShard shard = fractureShard(point,s);
    vec3 local = fractureLocal(point,shard);
    Fracture f = fractureCut(length(local)-1.,local,shard,s);
    vec3 basalt = vec3(.22,.29,.31)*(.7+.45*f.id);
    float split = 1.-smoothstep(.002,.012,f.wall);
    vec3 col = mix(studioColor(normalize(vec3(p,z)),basalt,.31),vec3(.92,.49,.14)*(.55+.45*z),split);
    COLOR = vec4(mix(col,backdrop(UV),smoothstep(.99,1.,length(p))),1.);
}
