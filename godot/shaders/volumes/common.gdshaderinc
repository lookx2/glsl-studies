// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-volumes-lib-00-common
// Volume scene coordinates: floor y=-1, medium bounded by an ellipsoid.
// Light direction points from the sample toward the source.
uniform float uTime = 1.4;
uniform vec2 uResolution = vec2(640.0, 480.0);

struct Lamp {
    vec3 dir;
    float reach;
    vec3 irradiance;
};
Lamp distant(vec3 direction, vec3 power) {
    return Lamp(normalize(direction), 8., power);
}
float segmentTransmission(float extinctionCoefficient, float distance) {
    return exp(-extinctionCoefficient * distance);
}
float phaseHG(float mu, float g) {
    float d = 1. + g * g - 2. * g * clamp(mu, -1., 1.);
    return (1. - g * g) / (12.5663706 * d * sqrt(d));
}
uint latticeKey(vec3 cell) {
    uvec3 c = uvec3(ivec3(cell));
    return c.x * 1597334677u + c.y * 3812015801u + c.z * 2798796415u;
}
float latticeHash(uint h) {
    h = (h ^ (h >> 16u)) * 2246822519u;
    return float((h ^ (h >> 13u)) >> 8u) / 16777216.;
}
float lattice(vec3 cell) {
    return latticeHash(latticeKey(cell));
}
vec4 latticeFace(uint h) {
    return vec4(latticeHash(h), latticeHash(h + 3812015801u),
                latticeHash(h + 2798796415u), latticeHash(h + 3812015801u + 2798796415u));
}
float grain(vec3 p) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    uint h = latticeKey(i);
    vec4 a = latticeFace(h), b = latticeFace(h + 1597334677u);
    vec4 v = mix(a, b, f.x);
    return mix(mix(v.x, v.y, f.y), mix(v.z, v.w, f.y), f.z);
}
float billow(vec3 p) {
    return .56 * grain(p) + .29 * grain(p * 2.07 + 3.1) + .15 * grain(p * 4.19 - 2.8);
}
// Coefficients per unit length for the component-resolved studies.
struct Medium {
    vec3 extinction;
    vec3 scattering;
    vec3 emission;
    float g;
};
// Integral of exp(-sigma*x) over a constant segment, including the vacuum limit.
vec3 segmentWeight(vec3 sigma, float ds) {
    vec3 x = sigma * ds;
    vec3 exact = (1. - exp(-x)) / max(sigma, vec3(1.e-20));
    return mix(exact, ds * (1. - .5 * x + x * x / 6.), lessThan(x, vec3(.002)));
}

float gaussianProfile(float offset) {
    return exp(-offset * offset);
}

// Preserve the reference composition on a narrow display.
vec2 volumeCoordinates(vec2 uv) {
    return (vec2(uv.x, 1.0 - uv.y) * 2.0 - 1.0) * uResolution
        / min(uResolution.y, 0.75 * uResolution.x);
}
