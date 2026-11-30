// Gallery specimen for 07_endgrain.
const vec3 specimenEye = vec3(1.37, 1.31, 1.81), specimenTarget = vec3(0.0, 0.0, 0.0);
const float specimenRadius = 1.18, specimenFloor = -0.42;
const float specimenGloss = 32.0, specimenSpecular = 0.1;
float specimenDistance(vec3 p) { return specimenBox(p,vec3(.68,.39,.63))-.018; }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    Endgrain wood=woodEndgrainVolume(p.xzy,.0018,woodEndgrainSpec());
    return woodEndgrainLook(wood,n.xzy).albedo;
}
