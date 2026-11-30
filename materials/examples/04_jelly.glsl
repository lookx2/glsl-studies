// Gallery specimen for 04_jelly.
const vec3 specimenEye = vec3(1.55, 1.35, 1.92), specimenTarget = vec3(0.0, 0.42, 0.0);
const float specimenRadius = 1.26, specimenFloor = -0.04;
const float specimenGloss = 65.0, specimenSpecular = 0.64;
float specimenDistance(vec3 p) { return gelatinDist(p,vec3(.8,.88,.055),12.,.14,gelatinSpec()); }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    Gelatin g=gelatinMould(p,vec3(.8,.88,.055),12.,.14);
    float path=.28+1.2*max(0.,1.-length(p.xz)/.85);
    return vec3(.76,.063,.019)*exp(-vec3(.32,2.7,3.1)*path)+vec3(.085,.012,.008)*g.flute;
}
