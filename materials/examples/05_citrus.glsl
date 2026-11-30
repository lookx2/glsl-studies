// Gallery specimen for 05_citrus.
const vec3 specimenEye = vec3(0.47, 1.85, 1.25), specimenTarget = vec3(0.0, 0.01, 0.0);
const float specimenRadius = 1.12, specimenFloor = -0.29;
const float specimenGloss = 41.0, specimenSpecular = 0.24;
float specimenDistance(vec3 p) { return specimenCylinder(p+vec3(0,.14,0),.93,.14)-.009; }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    CitrusCut c=citrusCut(p.xz,.93,12.,2.);
    CitrusLook look=citrusLook(c,vec3(.72,.075,.085),vec3(.94,.48,.055));
    return n.y>.45 ? look.albedo+.12*look.glow : vec3(.89,.39,.032);
}
