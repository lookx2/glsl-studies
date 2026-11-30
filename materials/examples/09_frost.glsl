// Gallery specimen for 09_frost.
const vec3 specimenEye = vec3(0.3, 2.12, 0.67), specimenTarget = vec3(0.0, 0.0, 0.0);
const float specimenRadius = 1.1, specimenFloor = -0.044;
const float specimenGloss = 45.0, specimenSpecular = 0.46;
float specimenDistance(vec3 p) {
    FrostDendrite crystal;
    return frostDendriteSolid(p,.91,7.,frostDendriteSpec(),crystal);
}
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    FrostDendrite crystal=frostDendrite(p.xz,.91,7.);
    return mix(vec3(.18,.34,.45),vec3(.88,.97,1.),clamp(.32+crystal.ridge+.2*crystal.facet,0.,1.));
}
