uniform vec2 uOrbit;
varying flat vec4 galleryRotation;

// All samples in the canvas quad use the same yaw and pitch.
void vertex() {
    galleryRotation = vec4(cos(uOrbit.x), sin(uOrbit.x), cos(uOrbit.y), sin(uOrbit.y));
}
vec3 galleryEye(vec3 eye, vec3 target) {
    if (uOrbit == vec2(0.)) return eye;
    vec3 d = eye-target;
    float a = atan(d.x,d.z)+uOrbit.x;
    float b = clamp(atan(d.y,length(d.xz))+uOrbit.y,-1.52,1.52);
    return target+length(d)*vec3(sin(a)*cos(b),sin(b),cos(a)*cos(b));
}
vec3 galleryEyeZ(vec3 eye) { return galleryEye(eye.xzy,vec3(0.)).xzy; }
vec3 galleryLook(vec3 ray) {
    if (uOrbit == vec2(0.)) return ray;
    float cy=galleryRotation.x, sy=galleryRotation.y, cp=galleryRotation.z, sp=galleryRotation.w;
    vec3 pitched=vec3(ray.x,cp*ray.y+sp*ray.z,cp*ray.z-sp*ray.y);
    return vec3(cy*pitched.x+sy*pitched.z,pitched.y,cy*pitched.z-sy*pitched.x);
}
vec2 galleryPlane(vec2 pixel, vec2 size) {
    if (uOrbit == vec2(0.)) return pixel;
    float c=galleryRotation.x, s=galleryRotation.y;
    vec2 p=mat2(vec2(c,-s),vec2(s,c))*(pixel-.5*size);
    p.y/=max(.32,galleryRotation.z);
    return .5*size+p;
}
// Canvas Y increases downward; the original GLSL derivative increases upward.
float galleryDy(float x) { return -dFdy(x); }
vec2 galleryDy(vec2 x) { return -dFdy(x); }
vec3 galleryDy(vec3 x) { return -dFdy(x); }
vec4 galleryDy(vec4 x) { return -dFdy(x); }
