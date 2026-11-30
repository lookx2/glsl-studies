// Gallery specimen for 13_coral.
const vec3 specimenEye = vec3(1.65, 1.14, 2.35), specimenTarget = vec3(0.0, 0.76, 0.0);
const float specimenRadius = 1.66, specimenFloor = -0.015;
const float specimenGloss = 30.0, specimenSpecular = 0.14;
float specimenDistance(vec3 p) { return coralFork(p,1.,.92).d; }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    CoralFork branch=coralFork(p,1.,.92);
    return coralForkLook(branch,coralForkSpec(),p*10.).albedo;
}
