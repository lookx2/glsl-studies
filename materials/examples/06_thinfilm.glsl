// Gallery specimen for 06_thinfilm.
const vec3 specimenEye = vec3(1.08, 0.86, 1.91), specimenTarget = vec3(0.0, 0.08, 0.0);
const float specimenRadius = 1.16, specimenFloor = -0.41;
const float specimenGloss = 75.0, specimenSpecular = 0.85;
vec3 bubblePoint(vec3 p) {
    vec3 a=p-vec3(-.37,.03,0.), b=p-vec3(.36,.11,.04);
    return length(a)-.44 < length(b)-.51 ? a/.44 : b/.51;
}
float specimenDistance(vec3 p) {
    return min(length(p-vec3(-.37,.03,0.))-.44,length(p-vec3(.36,.11,.04))-.51);
}
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    SoapFilm b=soapFilm(bubblePoint(p),1.,470.);
    vec3 light=soapFilmReflectance(b.nm,max(.02,dot(n,v)),1.33);
    float rim=pow(1.-max(0.,dot(n,v)),2.);
    return vec3(.065,.081,.089)+light*(1.9+2.6*rim);
}
