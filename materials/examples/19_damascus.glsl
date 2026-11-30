// Gallery specimen for 19_damascus.
const vec3 specimenEye = vec3(0.74, 1.53, 1.35), specimenTarget = vec3(0.0, 0.0, 0.0);
const float specimenRadius = 1.23, specimenFloor = -0.09;
const float specimenGloss = 50.0, specimenSpecular = 0.48;
float specimenDistance(vec3 p) {
    float blade=specimenBox(p,vec3(.91,.035,.27))-.023;
    return max(blade,.53*p.z-.35*p.x-.36);
}
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    DamascusEtchSpec spec=damascusEtchSpec();
    DamascusEtch steel=damascusEtchVolume(p.xzy,n.xzy,v.xzy,.0017,spec);
    return damascusEtchFinish(steel,spec).albedo;
}
