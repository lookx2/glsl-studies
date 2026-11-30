// Gallery specimen for 17_coiling.
const vec3 specimenEye = vec3(1.39, 1.1, 1.72), specimenTarget = vec3(0.0, 0.38, 0.0);
const float specimenRadius = 1.26, specimenFloor = -0.008;
const float specimenGloss = 62.0, specimenSpecular = 0.55;
float specimenDistance(vec3 p) { return ropeCoil(p,.52,.115,.081).d; }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    RopeCoil coil=ropeCoil(p,.52,.115,.081);
    return mix(vec3(.43,.14,.022),vec3(.94,.48,.097),clamp(.35+.4*coil.stripe+.2*n.y,0.,1.));
}
