// Gallery specimen for 15_leather.
const vec3 specimenEye = vec3(0.88, 1.19, 1.45), specimenTarget = vec3(0.0, 0.0, 0.0);
const float specimenRadius = 1.14, specimenFloor = -0.15;
const float specimenGloss = 35.0, specimenSpecular = 0.17;
float specimenDistance(vec3 p) { return specimenBox(p,vec3(.83,.095,.53))-.045; }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    LeatherGrain hide=leatherGrain(p.xz,.036,.22);
    float groove=1.-smoothstep(.003,.011,abs(max(abs(p.x)-.72,abs(p.z)-.42)));
    return vec3(.38,.157,.073)*(.72+.5*hide.grain-.38*groove);
}
