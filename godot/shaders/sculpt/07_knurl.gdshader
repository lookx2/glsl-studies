shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/07_knurl.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = screenChart(UV);
    // Intersect the camera ray with the turned stock in cylinder-local coordinates.
    const float radius = .67;
    vec3 origin = specimenPoint(vec3(uv, 0.0));
    vec3 axis = specimenPoint(vec3(0.0, 0.0, 1.0));
    float a = dot(axis.xz, axis.xz);
    float b = dot(origin.xz, axis.xz);
    float det = b*b - a*(dot(origin.xz, origin.xz) - radius*radius);
    float depth = (-b + sqrt(max(det, 0.0))) / a;
    vec3 hit = origin + depth*axis;
    vec2 chart = vec2(atan(hit.x,hit.z)*.48, .5 + hit.y*.64);
    Knurl k = knurl(chart, knurlSpec());
    vec3 steel = vec3(.67,.71,.74) * (.79 + .21*k.crest);
    vec3 color = lightRelief(uv, depth + k.h*1.4, steel, .95);
    COLOR = vec4(mix(backdrop(UV), color, smoothstep(0., fwidth(det) + .00001, det)), 1.);
}
