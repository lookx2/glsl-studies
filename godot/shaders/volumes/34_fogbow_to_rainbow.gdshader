shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://shaders/volumes/common.gdshaderinc"
uniform vec2 uOrbit = vec2(0.0);
#include "res://shaders/volumes/experiment_common.gdshaderinc"
#include "res://shaders/volumes/phase_lookup.gdshaderinc"

// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-volumes-lib-34-fogbow-to-rainbow
// Two drop populations. Interpolate scattering density by optical fraction.
vec3 dropletPhase(float angle) {
    float index = (angle - 26.) * 10.;
    float i = clamp(index, 0., 240.);
    float largeFraction = .5 - .5 * cos(.69 * uTime);
    return mix(phaseSample(i, 3),
               phaseSample(i, 4), largeFraction);
}
vec3 experiment(vec2 uv) {
    vec2 slope = vec2(uv.x * .47, uv.y * .30 + .78);
    float angle = degrees(scatteringAngle(slope));
    vec3 p = vec3(0.);
    for (int j = 0; j < 5; j++) {
        float sampleAngle = degrees(diskSampleAngle(slope, j, .00465));
        p += dropletPhase(sampleAngle) * .2;
    }
    float range = smoothstep(26., 27., angle) * (1. - smoothstep(49., 50., angle));
    float rain = .6 + .65 * billow(vec3(uv * 3., 1.));
    return vec3(.055, .080, .10) * rain + 4.3 * p * range * rain;
}
#include "res://shaders/volumes/experiment_render.gdshaderinc"
