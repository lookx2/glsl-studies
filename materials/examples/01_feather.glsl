// Gallery specimen for 01_feather.
const vec3 specimenEye = vec3(1.08, 2.31, 1.05), specimenTarget = vec3(0.0, 0.0, 0.0);
const float specimenRadius = 1.39, specimenFloor = -0.12;
const float specimenGloss = 42.0, specimenSpecular = 0.12;
float specimenDistance(vec3 p) {
    return featherVane(p, vec2(.32,1.), .017, .85).d;
}
vec3 specimenAlbedo(vec3 p, vec3 n, vec3 v) {
    FeatherVane b=featherVane(p,vec2(.32,1.),.017,.85);
    float bar=smoothstep(.45,.65,sin(24.*b.origin+1.4*b.across));
    vec3 blue=mix(vec3(.012,.023,.04),vec3(.065,.22,.46),bar);
    return mix(blue*(.68+.42*b.ridge),vec3(.40,.32,.22),b.rachis);
}
