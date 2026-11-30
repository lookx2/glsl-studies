shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://shaders/volumes/common.gdshaderinc"
uniform vec2 uOrbit = vec2(0.0);
#include "res://shaders/volumes/experiment_common.gdshaderinc"
#include "res://shaders/volumes/phase_lookup.gdshaderinc"

// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-volumes-lib-29-cirrus-ice-halo
// Cirrus ice halo
vec3 experiment(vec2 uv) {
    vec2 slope = .58 * (uv - vec2(-.08, .10));
    float angle = scatteringAngle(slope);
    float streak = grain(vec3(uv.x * 2.1 + uv.y * 5., uv.y * 15. - .14 * uTime, .9));
    float cirrus = .09 + 1.15 * billow(vec3(uv * 3., .07 * uTime)) * (.25 + 1.35 * streak);
    return daylight(uv) + cirrus * prismPhase(angle, 0) * vec3(.33, .30, .27) +
           vec3(6., 5.1, 4.2) * bell(angle, .014);
}

#include "res://shaders/volumes/experiment_render.gdshaderinc"
