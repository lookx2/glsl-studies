float specimenBox(vec3 p, vec3 size) {
    vec3 d=abs(p)-size;
    return length(max(d,0.))+min(max(d.x,max(d.y,d.z)),0.);
}
float specimenCylinder(vec3 p, float r, float h) {
    vec2 d=vec2(length(p.xz)-r,abs(p.y)-h);
    return length(max(d,0.))+min(max(d.x,d.y),0.);
}
