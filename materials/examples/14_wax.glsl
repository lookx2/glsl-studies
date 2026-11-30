// Gallery specimen for 14_wax.
const vec3 specimenEye = vec3(1.24, 1.18, 1.69), specimenTarget = vec3(0.0, 0.56, 0.0);
const float specimenRadius = 1.13, specimenFloor = -0.014;
const float specimenGloss = 52.0, specimenSpecular = 0.36;
float specimenDistance(vec3 p) { return waxRunoffSolid(p,.36,1.15,.82,waxRunoffSpec()); }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    WaxRunoff wax=waxRunoff(p,.36,1.15,.82);
    vec3 amber=mix(vec3(.67,.32,.085),vec3(.98,.71,.31),clamp(.3+.53*p.y+.2*wax.drip,0.,1.));
    return mix(amber,vec3(.07,.042,.025),wax.wick);
}
