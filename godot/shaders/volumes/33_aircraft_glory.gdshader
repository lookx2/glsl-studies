shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://shaders/volumes/common.gdshaderinc"
uniform vec2 uOrbit = vec2(0.0);
#include "res://shaders/volumes/experiment_common.gdshaderinc"
#include "res://shaders/volumes/phase_lookup.gdshaderinc"

// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-volumes-lib-33-aircraft-glory
// Unpolarized water-sphere phase density per steradian. See the volume notes.
vec3 dropletPhase(float angle) {
    float index = angle * 10.;
    float i = clamp(index, 0., 150.);
    return phaseSample(i, 2);
}
vec3 experiment(vec2 uv) {
    vec2 center = vec2(.14 * sin(.48 * uTime), .05);
    vec2 q = uv - center;

    vec2 slope = .16 * q;
    vec3 phase = vec3(0.);
    for (int j = 0; j < 5; j++) {
        float sampleAngle = degrees(diskSampleAngle(slope, j, .00465));
        phase += dropletPhase(sampleAngle) * .2;
    }
    float fog = .30 + .85 * billow(vec3(uv * 4. + vec2(.05 * uTime, 0.), 1.));
    vec2 shadow = q - vec2(.025 * sin(uTime), 0.);
    float plane = max(bell(shadow.x, .015) * bell(shadow.y, .105),
                      bell(shadow.x, .11) * bell(shadow.y, .014));
    float tail = bell(shadow.x, .047) * bell(shadow.y + .068, .010);
    plane = max(plane, tail);
    return fog * (vec3(.045, .058, .075) + phase * 6.) * (1. - .79 * plane);
}
#include "res://shaders/volumes/experiment_render.gdshaderinc"
