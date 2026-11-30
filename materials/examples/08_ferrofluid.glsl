// Gallery specimen for 08_ferrofluid.
const vec3 specimenEye = vec3(1.21, 0.98, 1.62), specimenTarget = vec3(0.0, 0.08, 0.0);
const float specimenRadius = 1.13, specimenFloor = -0.055;
const float specimenGloss = 92.0, specimenSpecular = 0.94;
float specimenDistance(vec3 p) {
    FerroPeaks samplePeak;
    return max(ferrofluidDist(p,ferrofluidSpec(),samplePeak),length(p.xz)-.83);
}
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    vec3 r=reflect(-v,n);
    float strip=exp(-22.*abs(r.x+.32*r.z-.45));
    return vec3(.012,.018,.021)+strip*vec3(.30,.32,.35);
}
