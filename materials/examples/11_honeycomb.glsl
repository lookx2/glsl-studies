// Gallery specimen for 11_honeycomb.
const vec3 specimenEye = vec3(1.19, 1.11, 1.57), specimenTarget = vec3(0.0, 0.1, 0.0);
const float specimenRadius = 1.18, specimenFloor = -0.06;
const float specimenGloss = 24.0, specimenSpecular = 0.1;
float specimenDistance(vec3 p) { return paperCell(p,paperCellSpec()).d; }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    PaperCell c=paperCell(p,paperCellSpec());
    return mix(vec3(.46,.29,.13),vec3(.80,.62,.35),clamp(.5+.4*c.fibre-.2*c.glue,0.,1.));
}
