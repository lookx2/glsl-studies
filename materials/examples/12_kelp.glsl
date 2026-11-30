// Gallery specimen for 12_kelp.
const vec3 specimenEye = vec3(0.66, 2.19, 1.32), specimenTarget = vec3(0.0, 0.0, 0.0);
const float specimenRadius = 1.47, specimenFloor = -0.27;
const float specimenGloss = 46.0, specimenSpecular = 0.34;
float specimenDistance(vec3 p) { return kelpRibbon(p,vec2(.29,1.12),.64,.32).d; }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    KelpRibbon blade=kelpRibbon(p,vec2(.29,1.12),.64,.32);
    return kelpTissueAlbedo(blade,kelpSpec());
}
