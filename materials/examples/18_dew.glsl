// Gallery specimen for 18_dew.
const vec3 specimenEye = vec3(0.56, 1.47, 1.43), specimenTarget = vec3(0.0, 0.0, 0.0);
const float specimenRadius = 1.12, specimenFloor = -0.11;
const float specimenGloss = 88.0, specimenSpecular = 0.52;
vec3 dropPoint(vec3 p) {
    vec2 cell=floor(p.xz/.29);
    vec2 jitter=.035*vec2(sin(dot(cell,vec2(32.,7.))),cos(dot(cell,vec2(16.,52.))));
    vec2 local = p.xz-(cell+.5)*.29-jitter;
    return vec3(local.x,p.y,local.y);
}
float specimenDistance(vec3 p) {
    float leaf=specimenCylinder(p+vec3(0,.035,0),.86,.035);
    DewDrop drop=dewCap(dropPoint(p),.069,1.83,dewSpec());
    return min(leaf,max(drop.d,length(p.xz)-.83));
}
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    float veins=exp(-10.*abs(sin(16.*length(p.xz)+6.*atan(p.z,p.x))));
    vec3 leaf=vec3(.13,.37,.035)*(1.-.26*veins);
    return p.y>.006 ? mix(leaf,vec3(.50,.78,.46),pow(1.-max(0.,dot(n,v)),2.)) : leaf;
}
