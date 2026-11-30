// Front-facing material samples use height in the same units as the chart.
// Screen-space derivatives give the relief normal in a single operator evaluation.
#include "res://shaders/view_rotation.gdshaderinc"

uniform vec2 uResolution = vec2(320.0, 240.0);

vec2 screenChart(vec2 uv) {
    return (vec2(uv.x, 1.0 - uv.y) - 0.5) * uResolution / min(uResolution.x, uResolution.y) * 2.0;
}

// Project an orthographic ray onto a planar specimen rotated about its center.
vec2 sampleChart(vec2 uv) {
    vec2 p = screenChart(uv);
    p.y /= cos(uOrbit.y);
    return rot2(uOrbit.x) * p;
}

vec3 studioColor(vec3 normal, vec3 pigment, float gloss) {
    vec3 key = normalize(vec3(-0.46, 0.58, 0.68));
    float diffuse = 0.34 + 0.66 * max(dot(normal, key), 0.0);
    vec3 halfDir = normalize(key + vec3(0.0, 0.0, 1.0));
    float highlight = pow(max(dot(normal, halfDir), 0.0), mix(10.0, 65.0, gloss));
    return pigment * diffuse + mix(vec3(1.0), pigment, 0.45) * gloss * highlight;
}

vec3 lightRelief(vec2 chart, float height, vec3 pigment, float gloss) {
    vec3 point = vec3(chart, height);
    vec3 normal = normalize(cross(dFdx(point), dFdy(point)));
    return studioColor(normal * sign(normal.z), pigment, gloss);
}

vec3 backdrop(vec2 uv) {
    return mix(vec3(0.10, 0.12, 0.14), vec3(0.21, 0.23, 0.24), clamp(uv.y, 0.0, 1.0));
}
