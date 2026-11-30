// Gallery specimen for 10_opal.
const vec3 specimenEye = vec3(0.93, 1.25, 1.53), specimenTarget = vec3(0.0, 0.01, 0.0);
const float specimenRadius = 1.11, specimenFloor = -0.17;
const float specimenGloss = 88.0, specimenSpecular = 0.52;
float specimenDistance(vec3 p) {
    return max((length(p/vec3(.84,.41,.63))-1.)*.41,-p.y-.16);
}
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    OpalDomain stone=opalDomains(p,n,v,.17,normalize(vec3(-.6,.9,.5)),opalSpec());
    return stone.color;
}
