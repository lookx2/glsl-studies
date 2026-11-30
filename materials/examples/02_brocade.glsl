// Gallery specimen for 02_brocade.
const vec3 specimenEye = vec3(0.85, 1.52, 1.72), specimenTarget = vec3(0.0, 0.0, 0.0);
const float specimenRadius = 1.45, specimenFloor = -0.22;
const float specimenGloss = 34.0, specimenSpecular = 0.13;
vec3 brocadePoint(vec3 p) { p.y-=.09*sin(4.*p.x+.6*p.z); return p; }
float specimenDistance(vec3 p) { return .75*specimenBox(brocadePoint(p),vec3(.94,.023,.71)); }
vec3 specimenAlbedo(vec3 p, vec3 n, vec3 v) {
    Brocade b=silkBrocade(p.xz,.61,.9);
    return silkBrocadeAlbedo(b,silkBrocadeSpec());
}
